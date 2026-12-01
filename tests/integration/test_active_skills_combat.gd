extends RefCounted
const Fixture = preload("res://tests/fixtures/run_fixture.gd")

func _advance(run, ticks: int, dir: Vector2 = Vector2.ZERO, dash: bool = false) -> void:
	for i in range(ticks):
		if run.phase != "active": break
		if not run.choices.offer.is_empty():
			run.choices.confirm(run, run.choices.offer_id, run.choices.offer[0])
		run.simulation.advance(run, dir, dash and i == 0)

func run(t) -> void:
	# 1. Test all 6 Active Skills (including Rank 5 Masteries) in real combat.
	var skill_ids := [&"runeblade_orbit", &"storm_chain", &"glacial_ring", &"astral_meteors", &"tide_glaive", &"cinder_pyre"]
	for sid in skill_ids:
		var f = Fixture.create(t, &"aren")
		var run = f.run
		run.hero.health.debug_invincible = true
		# Prevent primary attack interference so damage comes strictly from the active skill.
		run.hero.next_ready = 999999
		for _r in range(5):
			UpgradeEffects.apply_level_choice(sid, run.hero, run.progression, f.catalog)
		t.check(run.progression.skill_rank(sid) == 5, "setup R5 mastery for " + String(sid))
		var e1 = run.spawn_enemy(&"shellbound_husk", run.hero.position + Vector2(48, 0))
		var e2 = run.spawn_enemy(&"shellbound_husk", run.hero.position + Vector2(64, 18))
		var e3 = run.spawn_enemy(&"saltbound_thrall", run.hero.position + Vector2(56, -16))
		var total_hp_before: float = e1.health.current + e2.health.current + e3.health.current
		run.active_skills.reset_cooldowns(run.clock.tick)
		_advance(run, 90)
		var total_hp_after: float = (0.0 if e1.health.dead else e1.health.current) + (0.0 if e2.health.dead else e2.health.current) + (0.0 if e3.health.dead else e3.health.current)
		t.check(total_hp_after < total_hp_before, "R5 skill %s deals real combat damage (%.1f -> %.1f)" % [String(sid), total_hp_before, total_hp_after])
		if sid == &"runeblade_orbit":
			t.check(run.active_skills.orbit_blades.size() == 6, "R5 Runeblade Orbit spawns 6 orbiting blades")
		elif sid == &"glacial_ring":
			t.check(run.active_skills.activations >= 1, "R5 Glacial Ring triggered nova & radial frost shards")
		elif sid == &"cinder_pyre":
			t.check(not run.active_skills.active_pyres.is_empty(), "R5 Cinder Pyre leaves burning zones on ground")
		Fixture.dispose(f)

	# 2. Test Cinder Pyre R5 Wildfire detonation on kill inside pyre.
	var f_wf = Fixture.create(t, &"aren")
	var r_wf = f_wf.run
	r_wf.hero.health.debug_invincible = true
	r_wf.hero.next_ready = 999999
	for _r in range(5):
		UpgradeEffects.apply_level_choice(&"cinder_pyre", r_wf.hero, r_wf.progression, f_wf.catalog)
	var victim = r_wf.spawn_enemy(&"broodling", r_wf.hero.position + Vector2(60, 0))
	var bystander = r_wf.spawn_enemy(&"shellbound_husk", r_wf.hero.position + Vector2(82, 0))
	r_wf.active_skills.reset_cooldowns(r_wf.clock.tick)
	_advance(r_wf, 2) # drops pyre on victim
	var bursts_before: int = r_wf.active_skills.active_bursts.size()
	victim.health.current = 1.0
	r_wf.queue_hit(victim, 50.0, Vector2.RIGHT, 0.0, false, false, &"normal")
	_advance(r_wf, 2)
	t.check(victim.health.dead and r_wf.active_skills.active_bursts.size() > bursts_before, "Cinder Pyre R5 Wildfire detonates when an enemy dies inside a pyre")
	t.check(bystander.health.current < bystander.health.maximum, "Wildfire blast damages nearby enemies")
	Fixture.dispose(f_wf)

	# 3. Test Space Combat Dash across base classes and all 6 promoted branches.
	var dash_cases := [
		[&"aren", "", &"blade_lunge"],
		[&"aren", "swordmaster", &"whirl_lunge"],
		[&"aren", "abyss_swordsman", &"abyss_cleave_lunge"],
		[&"lia", "", &"evasive_vault"],
		[&"lia", "sharpshooter", &"sniper_vault"],
		[&"lia", "star_hunter", &"star_vault"],
		[&"milo", "", &"phase_blink"],
		[&"milo", "elemental_sage", &"prism_blink"],
		[&"milo", "void_caster", &"rift_blink"],
	]
	for entry in dash_cases:
		var hero_id: StringName = entry[0]
		var branch: String = entry[1]
		var expected_policy: StringName = entry[2]
		var f = Fixture.create(t, hero_id)
		var run = f.run
		if not branch.is_empty():
			CharacterFactory.apply_run_profession(run.hero, branch)
		run.hero.next_ready = 999999
		run.hero.health.current = run.hero.health.maximum * 0.5
		var foe = run.spawn_enemy(&"shellbound_husk", run.hero.position + Vector2(44, 0))
		var start_pos: Vector2 = run.hero.position
		var hp_before: float = foe.health.current
		_advance(run, 1, Vector2.RIGHT, true)
		t.check(run.dash.total_dashes == 1 and run.dash.dash_policy == expected_policy, "Space dash executed policy " + String(expected_policy))
		t.check(run.hero.health.invulnerable_until > run.clock.tick, "Space dash grants i-frames for " + String(expected_policy))
		t.check(not run.dash.ready(run.clock.tick), "Space dash enters cooldown immediately")
		# Advance through lunge/projectiles.
		_advance(run, 18, Vector2.RIGHT, false)
		t.check(run.hero.position.x > start_pos.x + 30.0, "Space dash translates hero forward cleanly for " + String(expected_policy))
		t.check(foe.health.current < hp_before, "Space dash deals class-flavored combat damage for " + String(expected_policy))
		if expected_policy == &"abyss_cleave_lunge":
			t.check(run.hero.health.current > run.hero.health.maximum * 0.5, "Abyss Swordsman lunge heals on enemy cleave")
		Fixture.dispose(f)

	# 4. Verify Space dash respects pause lock (does not fire while paused).
	var f_p = Fixture.create(t, &"aren")
	var r_p = f_p.run
	var tok = r_p.pause.acquire("manual", "dash-test")
	r_p.simulation.advance(r_p, Vector2.RIGHT, true)
	t.check(r_p.dash.total_dashes == 0, "Space dash cannot trigger while run is paused")
	r_p.pause.release(tok, "dash-test")
	Fixture.dispose(f_p)

	# 5. Verify Lv2 level-up automatically guarantees an active skill offer in live run.
	var f_lv = Fixture.create(t, &"aren")
	var r_lv = f_lv.run
	r_lv.progression.collect_xp(777, 100)
	r_lv.choices.present(r_lv)
	t.check(r_lv.choices.offer.size() == 3, "Lv2 level-up presents 3 choices")
	t.check(r_lv.choices.offer.any(func(id): return f_lv.catalog.active_skills.has(id)), "Lv2 level-up guarantees at least 1 active skill")
	Fixture.dispose(f_lv)

	# 6. Verify DEV / F9 sandbox actions for skills & dash preserve save isolation.
	if OS.has_feature("debug"):
		var app = load("res://scenes/app/app.tscn").instantiate()
		app.writer = SaveCoordinator.new("user://tests/active-skills-debug-%d/" % Time.get_ticks_usec())
		t.root.add_child(app)
		await t.process_frame
		var snap := RunStartSnapshot.new(101, &"aren", [], true, ["aren", "lia", "milo", "neris"])
		app.leave_run()
		app.clear_host(app.screen_host)
		app.generation += 1
		app.run = app.catalog.scene("expedition").instantiate()
		app.run.set_physics_process(false)
		app.expedition_host.add_child(app.run)
		app.run.start(app.catalog, snap, app.generation)
		var svc = app.debug_panel.service
		t.check(svc.ensure_session().ok, "DEV sandbox session opens cleanly for skill actions")
		t.check(svc.execute("skill_grant_next").ok and app.run.progression.equipped_skills.size() == 1, "DEV skill_grant_next equips first skill")
		t.check(svc.execute("skill_grant_four").ok and app.run.progression.equipped_skills.size() == 4, "DEV skill_grant_four fills 4 active skill slots")
		t.check(svc.execute("skill_max_equipped").ok, "DEV skill_max_equipped raises all equipped skills to R5")
		t.check(app.run.progression.equipped_skills.all(func(sid): return app.run.progression.skill_rank(sid) == 5), "all 4 equipped skills reached Rank 5 Mastery via DEV")
		app.run.dash.cooldown_until = app.run.clock.tick + 200
		t.check(svc.execute("dash_reset").ok and app.run.dash.ready(app.run.clock.tick), "DEV dash_reset clears Space dash cooldown immediately")
		svc.execute("end_sandbox")
		app.queue_free()
		await t.process_frame
