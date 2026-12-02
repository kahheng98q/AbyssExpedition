extends RefCounted

const Fixture = preload("res://tests/fixtures/run_fixture.gd")
const PixelPresentation = preload("res://scripts/combat/pixel_actor_presentation.gd")

func run(t) -> void:
	var catalog := ContentCatalog.new()
	t.root.add_child(catalog)
	t.check(catalog.load_all(), "catalog loads with all 14 playable characters (7 heroes + 7 enemies)")
	t.check(catalog.characters.size() == 14, "14 total playable characters")
	t.check(ContentCatalog.HERO_CHARACTERS.size() == 7 and ContentCatalog.ENEMY_CHARACTERS.size() == 7, "7 heroes and 7 playable enemies")
	t.check(catalog.astral_wheel.hero_entries.size() == 7, "AstralWheel retains 7 Guild hero entries")
	t.check(catalog.astral_wheel.abyss_entries.size() == 7, "AstralWheel defines all 7 Abyss enemy entries")

	# 1. Verify all 7 enemy CharacterDefinitions, 32x32 binary-alpha portraits, and corrupted swaps.
	for id in ContentCatalog.ENEMY_CHARACTERS:
		var sn := StringName(id)
		var ch: CharacterDefinition = catalog.characters.get(sn)
		t.check(ch != null and ch.faction == &"abyss", "Abyss character registered: " + id)
		t.check(ch.portrait != null and ch.portrait.get_size() == Vector2(32, 32), "32x32 normal portrait exists: " + id)
		t.check(_is_binary_alpha(ch.portrait.get_image()), "32x32 normal portrait is binary alpha: " + id)
		t.check(not ch.visual_set.profession_sprite_sheets.is_empty(), "corrupted promotion sheet mapped: " + id)
		t.check(not ch.visual_set.profession_portraits.is_empty(), "corrupted promotion portrait mapped: " + id)
		for branch_id in ch.visual_set.profession_portraits:
			var ptex: Texture2D = ch.visual_set.profession_portraits[branch_id]
			t.check(ptex != null and ptex.get_size() == Vector2(32, 32) and _is_binary_alpha(ptex.get_image()), "32x32 corrupted portrait binary alpha: " + id)
		var entry: Dictionary = catalog.astral_wheel.hero_entry(sn)
		t.check(not entry.is_empty() and String(entry.hero_id) == id, "Abyss Astral Wheel entry exists: " + id)

	# 2. Additive v4 save compatibility: stripping BONUS_STARTERS and running with_starter_content restores all 7 enemies.
	var base_profile := ProfileData.fresh()
	for id in ProfileData.PLAYABLE_ENEMIES:
		base_profile.owned.erase(id)
	t.check(base_profile.owned.size() == 4, "pre-Abyss v4 save has 4 owned heroes")
	var upgraded := ProfileData.with_starter_content(base_profile)
	t.check(upgraded.owned.size() == 11 and ProfileValidator.payload_error(upgraded) == "", "with_starter_content unlocks all 7 enemies cleanly on existing v4 save")
	t.check(upgraded.active == "aren" and upgraded.tickets == 0, "additive unlock preserves existing active hero and balances")

	# 3. 2-direction facing helper & hysteresis check.
	t.check(PixelPresentation.right_row_for(catalog.characters[&"saltbound_thrall"].visual_set) == 0, "2-dir enemy faces right on row 0")
	t.check(PixelPresentation.right_row_for(catalog.characters[&"tidebound_hierophant"].visual_set) == 1, "4-dir boss faces right on row 1")
	t.check(PixelPresentation.direction_for_sheet(Vector2(1, 0), 2, 1) == 0, "2-dir moves right -> row 0")
	t.check(PixelPresentation.direction_for_sheet(Vector2(-1, 0), 2, 0) == 1, "2-dir moves left -> row 1")
	t.check(PixelPresentation.direction_for_sheet(Vector2(0, 1), 2, 1) == 1, "2-dir vertical move preserves previous facing")

	# 4. Faction-matched Astral Wheel pool: Hero run rolls only Guild Heroes; Abyss run rolls all 7 Abyss Enemies.
	var hero_snap := RosterService.snapshot(ProfileData.fresh(), 101)
	t.check(hero_snap.owned_heroes.size() == 4, "Hero run Astral Wheel pool has only owned Guild Heroes")
	for hid in hero_snap.owned_heroes:
		t.check(not ProfileData.is_abyss(String(hid)), "Hero run wheel excludes Abyss units: " + String(hid))
	var abyss_profile := ProfileData.fresh()
	abyss_profile.active = "tidebound_hierophant"
	var abyss_snap := RosterService.snapshot(abyss_profile, 101)
	t.check(abyss_snap.owned_heroes.size() == 7, "Abyss run Astral Wheel pool contains all 7 Abyss enemies")
	for aid in abyss_snap.owned_heroes:
		t.check(ProfileData.is_abyss(String(aid)), "Abyss run wheel contains only Abyss units: " + String(aid))

	# 5. Combat spawning, adjusted stats, passives, and Lv15 promotion + corrupted sheet swap across all 7 enemies.
	for id in ContentCatalog.ENEMY_CHARACTERS:
		var p := ProfileData.fresh()
		p.active = id
		var f = Fixture.create_party(t, p, 202)
		var run = f.run
		var hero = run.hero
		t.check(String(hero.definition.id) == id, "spawned playable enemy: " + id)
		var expected_stats: StatBlock = CharacterFactory.progression_stats(hero.definition, hero.definition.base_profession, 1)
		t.check(is_equal_approx(hero.stats.max_health, expected_stats.max_health) and is_equal_approx(hero.stats.damage, expected_stats.damage), "adjusted starting stats applied: " + id)
		# Verify stat_adjustments survive level-up upgrade derivation.
		UpgradeEffects.apply(run.catalog.upgrades[&"might"], hero, run.progression)
		t.check(hero.stats.damage > expected_stats.damage, "Might upgrade stacks on adjusted enemy damage: " + id)
		# Verify Lv15 promotion & corrupted sheet swap.
		run.progression.level = 15
		var branch_id: String = String(hero.definition.visual_set.profession_sprite_sheets.keys()[0])
		t.check(PromotionService.apply(run, id, branch_id), "Lv15 promotion succeeds for " + id + " -> " + branch_id)
		var active_sheet: Texture2D = PixelPresentation.sheet_for(hero.visual(), hero.profession.id)
		t.check(active_sheet == hero.definition.visual_set.profession_sprite_sheets[StringName(branch_id)], "corrupted sprite sheet active on promoted branch: " + id)
		Fixture.dispose(f)

	# 6. Verify bespoke enemy passives in live simulation.
	# 6a. Saltbound Thrall: Brine Frenzy (+15% attack frequency).
	var p_thrall := ProfileData.fresh()
	p_thrall.active = "saltbound_thrall"
	var f_thrall = Fixture.create_party(t, p_thrall, 101)
	t.check(f_thrall.run.hero.stats.frequency > 1.35, "Thrall Brine Frenzy boosts starting attack frequency")
	Fixture.dispose(f_thrall)

	# 6b. Shellbound Husk: Carapace Plate (-28% incoming damage).
	var p_husk := ProfileData.fresh()
	p_husk.active = "shellbound_husk"
	var f_husk = Fixture.create_party(t, p_husk, 101)
	var husk_hp_before: float = f_husk.run.hero.health.current
	f_husk.run.queue_hit(f_husk.run.hero, 100.0, Vector2.ZERO, 0.0, false, false)
	f_husk.run.damage.resolve_tick_hits(f_husk.run, 1)
	t.check(is_equal_approx(husk_hp_before - f_husk.run.hero.health.current, 72.0), "Husk Carapace Plate reduces incoming damage by 28%")
	Fixture.dispose(f_husk)

	# 6c. Lantern Cantor: Lantern Hex ignites target on every 3rd shot.
	var p_cantor := ProfileData.fresh()
	p_cantor.active = "lantern_cantor"
	var f_cantor = Fixture.create_party(t, p_cantor, 101)
	var dummy_c = f_cantor.run.spawn_enemy(&"shellbound_husk", f_cantor.run.hero.position + Vector2(60, 0))
	f_cantor.run.hero.passive_activations = 2
	f_cantor.run.clock.tick = 10
	t.check(AttackExecutor.try_activate(f_cantor.run.hero, f_cantor.run, 10), "Cantor fires 3rd hexed shot")
	var fired_burn := false
	for proj in f_cantor.run.projectiles.get_children():
		if proj.burn: fired_burn = true
	t.check(fired_burn and dummy_c != null, "Cantor Lantern Hex applies Burn on every 3rd attack")
	Fixture.dispose(f_cantor)

	# 6d. Reef Broodmother: Brood Call launches 3 homing brood-bolts every 360 ticks.
	var p_brood := ProfileData.fresh()
	p_brood.active = "reef_broodmother"
	var f_brood = Fixture.create_party(t, p_brood, 101)
	f_brood.run.spawn_enemy(&"saltbound_thrall", f_brood.run.hero.position + Vector2(90, 0))
	var before_proj: int = f_brood.run.projectiles.get_child_count()
	PassiveExecutor.periodic(f_brood.run, 360)
	t.check(f_brood.run.projectiles.get_child_count() == before_proj + 3, "Broodmother Brood Call launches 3 allied homing brood-bolts")
	Fixture.dispose(f_brood)

	# 6e. Tidebound Hierophant: Tide Eruption schedules delayed AoE sigil every 420 ticks.
	var p_hiero := ProfileData.fresh()
	p_hiero.active = "tidebound_hierophant"
	var f_hiero = Fixture.create_party(t, p_hiero, 101)
	f_hiero.run.spawn_enemy(&"saltbound_thrall", f_hiero.run.hero.position + Vector2(100, 0))
	var before_impacts: int = f_hiero.run.delayed_impacts.size()
	PassiveExecutor.periodic(f_hiero.run, 420)
	t.check(f_hiero.run.delayed_impacts.size() == before_impacts + 1, "Hierophant Tide Eruption queues delayed AoE eruption")
	# Also verify Abyss Astral Wheel Limit Break + Brood Heart periodic heal relic!
	f_hiero.run.astral_wheel.force_limit_break(f_hiero.run, &"reef_broodmother")
	for step in range(260):
		f_hiero.run.clock.tick += 1
		f_hiero.run.astral_wheel.simulate(f_hiero.run, f_hiero.run.clock.tick)
	t.check(f_hiero.run.astral_wheel.limits_triggered >= 1, "Abyss Astral Wheel triggers Reef Broodmother Limit Break")
	var relic_pickup = f_hiero.run.astral_wheel.spawn_hero_relic(f_hiero.run, &"reef_broodmother")
	t.check(relic_pickup != null and relic_pickup.title == "Brood Heart", "Brood Heart Abyss Relic drops cleanly")
	relic_pickup.position = f_hiero.run.hero.position
	f_hiero.run.astral_wheel._collect_pickups(f_hiero.run, f_hiero.run.clock.tick)
	t.check(f_hiero.run.astral_wheel.relics.has(&"reef_broodmother"), "Brood Heart relic collected")
	f_hiero.run.hero.health.current = f_hiero.run.hero.health.maximum * 0.5
	var before_relic_heal: float = f_hiero.run.hero.health.current
	f_hiero.run.astral_wheel.simulate(f_hiero.run, f_hiero.run.clock.tick + 720)
	t.check(f_hiero.run.hero.health.current > before_relic_heal, "Generalized periodic_heal relic heals player every 12s")
	Fixture.dispose(f_hiero)

	# 7. Protected DEV / F9 panel exposes all 14 characters cleanly.
	var app = load("res://scenes/app/app.tscn").instantiate()
	app.writer = SaveCoordinator.new("user://tests/playable-enemies-dev-%d/" % Time.get_ticks_usec())
	t.root.add_child(app)
	await t.process_frame
	if OS.has_feature("debug"):
		t.check(app.debug_panel != null and app.debug_panel.character_choice.item_count == 14, "DEV / F9 panel lists all 14 characters")
	app.writer.close()
	app.free()
	catalog.free()

func _is_binary_alpha(img: Image) -> bool:
	if img == null: return false
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var a: float = img.get_pixel(x, y).a
			if a > 0.01 and a < 0.99:
				return false
	return true
