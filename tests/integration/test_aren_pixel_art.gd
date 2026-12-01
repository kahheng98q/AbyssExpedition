extends RefCounted
const Fixture = preload("res://tests/fixtures/run_fixture.gd")
const Pixel = preload("res://scripts/combat/pixel_actor_presentation.gd")
const Baker = preload("res://tools/bake_aren_art.gd")

func palette(image: Image) -> Dictionary:
	var result = {}
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var c = image.get_pixel(x, y)
			if c.a > 0: result[c.to_rgba32()] = true
	return result

func _load_source(path: String) -> Image:
	var img := Image.new()
	img.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
	return img

func run(t) -> void:
	var sources := {
		&"swordsman": {"path": Baker.SOURCE, "sha": Baker.SOURCE_SHA256, "max_colors": 22},
		&"swordmaster": {"path": Baker.SWORDMASTER_SOURCE, "sha": Baker.SWORDMASTER_SHA256, "max_colors": 24},
		&"abyss_swordsman": {"path": Baker.ABYSS_SOURCE, "sha": Baker.ABYSS_SHA256, "max_colors": 24},
	}
	var approved_palettes := {}
	var loaded_sources := {}
	for branch in sources:
		var info: Dictionary = sources[branch]
		t.check(FileAccess.get_sha256(info.path).to_lower() == info.sha, "Aren approved source byte identity " + String(branch))
		var src := _load_source(info.path)
		loaded_sources[branch] = src
		var pal := palette(src)
		approved_palettes[branch] = pal
		t.check(pal.size() <= info.max_colors and pal.size() >= 12, "approved source palette budget " + String(branch))
	t.check(loaded_sources[&"swordsman"].get_size() == Vector2i(307, 102), "approved base source dimensions")
	t.check(FileAccess.get_sha256(Baker.DIAG_SOURCE).to_lower() == Baker.DIAG_SHA256, "Aren approved diagonal source byte identity")
	var diag_src := _load_source(Baker.DIAG_SOURCE)
	t.check(diag_src.get_size() == Vector2i(177, 92), "approved diagonal source dimensions")
	var diag_pal := palette(diag_src)
	var diag_subset := true
	for c_key in diag_pal:
		if not approved_palettes[&"swordsman"].has(c_key): diag_subset = false
	t.check(diag_subset and diag_pal.size() <= 22 and diag_pal.size() >= 12, "diagonal source stays strictly inside Aren 22-color palette")
	var diag_comps := Baker.find_four_components(diag_src)
	t.check(diag_comps.size() == 2, "two cleanly isolated diagonal views (SE, NE)")

	var character: CharacterDefinition = load("res://data/characters/aren.tres")
	var visual = character.visual_set
	t.check(character.id == &"aren" and character.portrait != null and visual.validate().is_empty(), "existing Aren identity and portrait wired")
	t.check(visual.sprite_directions == 8 and Pixel.sheet_directions(visual.sprite_sheet, visual.sprite_cell_size) == 8, "Aren base visual configured as 8-direction")

	var diag_expected := {}
	if diag_comps.size() == 2:
		var se_frame: Image = Baker.base_pose_from_component(diag_src, diag_comps[0]).image
		var ne_frame: Image = Baker.base_pose_from_component(diag_src, diag_comps[1]).image
		var nw_frame: Image = ne_frame.duplicate()
		nw_frame.flip_x()
		var sw_frame: Image = se_frame.duplicate()
		sw_frame.flip_x()
		diag_expected = {4: se_frame, 5: ne_frame, 6: nw_frame, 7: sw_frame}

	# Validate all three branch sheets & portraits.
	for branch in [&"swordsman", &"swordmaster", &"abyss_swordsman"]:
		var sheet = Pixel.sheet_for(visual, branch)
		var image = sheet.get_image()
		var expected_rows: int = 8 if branch == &"swordsman" else 4
		t.check(image.get_size() == Vector2i(2112, 96 * expected_rows), "96px %d-direction layout %s" % [expected_rows, String(branch)])
		var binary := true
		var allowed := true
		var pal: Dictionary = approved_palettes[branch]
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				var c = image.get_pixel(x, y)
				if c.a not in [0.0, 1.0]: binary = false
				if c.a > 0 and not pal.has(c.to_rgba32()): allowed = false
		t.check(binary and allowed, "binary alpha and approved source colors " + String(branch))
		var src_img: Image = loaded_sources[branch]
		var comps: Array = [] if branch == &"swordsman" else Baker.find_four_components(src_img)
		if branch != &"swordsman":
			t.check(comps.size() == 4, "four cleanly isolated turnaround views " + String(branch))
		for direction in range(expected_rows):
			for column in range(22):
				t.check(image.get_region(Rect2i(column * 96, direction * 96, 96, 96)).get_used_rect().has_area(), "occupied %s %d/%d" % [branch, direction, column])
			var gait = {}
			for column in range(4, 10): gait[image.get_region(Rect2i(column * 96, direction * 96, 96, 96)).get_data()] = true
			t.check(gait.size() == 6, "6 distinct articulated movement poses " + String(branch))
			var atk_poses = {}
			for column in range(10, 14): atk_poses[image.get_region(Rect2i(column * 96, direction * 96, 96, 96)).get_data()] = true
			t.check(atk_poses.size() >= 3, "multi-pose attack choreography " + String(branch))
			if branch == &"swordsman" and direction < 4:
				var crop: Rect2i = Baker.CROPS[direction]
				var actual = image.get_region(Rect2i(Baker.ORIGINS[direction] + Vector2i(0, direction * 96), crop.size))
				var same := true
				for y in range(crop.size.y):
					for x in range(crop.size.x):
						var expected_pixel = src_img.get_pixelv(crop.position + Vector2i(x, y))
						var actual_pixel = actual.get_pixel(x, y)
						if expected_pixel.a != actual_pixel.a or (expected_pixel.a > 0 and expected_pixel != actual_pixel): same = false
				t.check(same, "idle0 preserves approved base pixels direction " + str(direction))
			elif branch == &"swordsman" and diag_expected.has(direction):
				var expected_diag: Image = diag_expected[direction]
				var actual_diag: Image = image.get_region(Rect2i(0, direction * 96, 96, 96))
				var same := true
				for y in range(96):
					for x in range(96):
						var ep = expected_diag.get_pixel(x, y)
						var ap = actual_diag.get_pixel(x, y)
						if ep.a != ap.a or (ep.a > 0 and ep != ap): same = false
				t.check(same, "idle0 preserves approved diagonal pixels direction " + str(direction))
			else:
				var expected_frame: Image = Baker.base_pose_from_component(src_img, comps[direction]).image
				var actual_frame: Image = image.get_region(Rect2i(0, direction * 96, 96, 96))
				var same := true
				for y in range(96):
					for x in range(96):
						var ep = expected_frame.get_pixel(x, y)
						var ap = actual_frame.get_pixel(x, y)
						if ep.a != ap.a or (ep.a > 0 and ep != ap): same = false
				t.check(same, "idle0 preserves approved promoted pixels %s dir %d" % [branch, direction])
		t.check(sheet == visual.sprite_sheet if branch == &"swordsman" else sheet != visual.sprite_sheet, "branch selects configured atlas " + String(branch))
		var port := Pixel.portrait_for(character, branch)
		t.check(port != null and port.get_size() == Vector2(32, 32), "valid 32x32 portrait for " + String(branch))
		if branch != &"swordsman":
			t.check(port != character.portrait, "promoted portrait is distinct from base portrait " + String(branch))
			var pimg := port.get_image()
			var pbin := true
			for py in range(32):
				for px in range(32):
					if pimg.get_pixel(px, py).a not in [0.0, 1.0]: pbin = false
			t.check(pbin and pimg.get_used_rect().has_area(), "promoted portrait binary alpha and occupied " + String(branch))

	var neris: CharacterDefinition = load("res://data/characters/neris.tres")
	t.check(Pixel.sheet_for(neris.visual_set, &"star_hunter") == neris.visual_set.sprite_sheet, "unconfigured character keeps existing atlas")
	t.check(Pixel.portrait_for(neris, &"star_hunter") == neris.portrait, "unconfigured character keeps base portrait")
	for invalid_value in [null, character.portrait]:
		var invalid = visual.duplicate()
		invalid.profession_sprite_sheets = {&"swordmaster": invalid_value}
		t.check(not invalid.validate().is_empty(), "missing or wrong-size override rejected")
	var invalid = visual.duplicate()
	invalid.profession_sprite_sheets = {&"": visual.sprite_sheet}
	t.check(not invalid.validate().is_empty(), "empty profession key rejected")
	invalid = visual.duplicate()
	invalid.profession_portraits = {&"swordmaster": null}
	t.check(not invalid.validate().is_empty(), "null profession portrait rejected")
	invalid = visual.duplicate()
	invalid.profession_portraits = {&"": character.portrait}
	t.check(not invalid.validate().is_empty(), "empty profession portrait key rejected")
	invalid = visual.duplicate()
	invalid.melee_visual_offset = Vector2(NAN, -26)
	t.check(not invalid.validate().is_empty(), "nonfinite melee visual offset rejected")
	t.check(visual.melee_visual_offset == Vector2(0, -26), "Aren melee visual offset anchored at sword height")
	invalid = visual.duplicate()
	invalid.sprite_sheet = null
	t.check(not invalid.validate().is_empty(), "overrides cannot exist without base atlas")

	for branch in ["swordsman", "swordmaster", "abyss_swordsman"]:
		var f = Fixture.create(t, &"aren", 101)
		var hero = f.run.hero
		if branch != "swordsman":
			f.run.progression.level = 15
			t.check(PromotionService.apply(f.run, "aren", branch), "normal branch promotion " + branch)
		t.check(hero.visual() == visual and hero.passive.id == &"resolute", "promotion preserves art and passive " + branch)
		t.check(Pixel.sheet_for(hero.visual(), hero.profession.id) == Pixel.sheet_for(visual, StringName(branch)), "rendered profession follows authoritative state " + branch)
		var victim = f.run.spawn_enemy(&"saltbound_thrall", hero.position + Vector2(24, 0))
		victim.health = ActorHealth.new(1000)
		t.check(AttackExecutor.try_activate(hero, f.run, 0), "real committed sword attack " + branch)
		f.run.damage.resolve_tick_hits(f.run, 0)
		t.check(victim.health.current < 1000 and hero.attack_until == 12, "actual damage and unchanged attack duration " + branch)
		var before: Vector2 = hero.position
		PlayerController.simulate(hero, Vector2(1, 1))
		t.check(hero.position != before and is_equal_approx(hero.velocity.length(), hero.stats.speed), "existing movement " + branch)
		var token = f.run.pause.acquire("manual", "aren-art")
		var tick: int = f.run.clock.tick
		f.run.simulation.advance(f.run, Vector2.RIGHT)
		t.check(f.run.clock.tick == tick, "pause freezes animation clock " + branch)
		f.run.pause.release(token, "aren-art")
		Fixture.dispose(f)
		await t.process_frame

	var profile = ProfileData.fresh()
	profile.active = "lia"
	profile.companions = ["aren"]
	var party = Fixture.create_party(t, profile)
	var companion = party.run.party[1]
	t.check(companion.definition.id == &"aren" and companion.is_companion and companion.visual() == visual, "normal Aren companion retains new art")
	var victim = party.run.spawn_enemy(&"saltbound_thrall", companion.position + Vector2(24, 0))
	victim.health = ActorHealth.new(1000)
	var expected: float = companion.stats.damage * PassiveExecutor.activation_damage(companion) * 0.5
	t.check(AttackExecutor.try_activate(companion, party.run, 0), "companion attacks normally")
	party.run.damage.resolve_tick_hits(party.run, 0)
	t.check(is_equal_approx(1000 - victim.health.current, expected), "unchanged half companion damage")
	Fixture.dispose(party)
	await t.process_frame

	var location = "user://tests/aren-art-%d/" % Time.get_ticks_usec()
	var writer = SaveCoordinator.new(location)
	t.check(writer.open(), "disposable profile opens")
	var saved = writer.payload.duplicate(true)
	saved.active = "aren"
	saved.companions = ["neris"]
	saved.tickets = 17
	saved.seed = 303
	t.check(writer.mutate(saved, writer.revision(), writer.operation_id()), "normal Aren party persists")
	var exact = writer.payload.duplicate(true)
	writer.close()
	writer = SaveCoordinator.new(location)
	t.check(writer.open() and writer.payload == exact, "reopen preserves profile without art migration")
	writer.close()
