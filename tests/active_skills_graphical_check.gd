extends SceneTree

class CaptureErrors extends Logger:
	var errors: Array[String] = []
	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != Logger.ERROR_TYPE_WARNING: errors.append("%s:%d %s %s" % [file, line, code, rationale])

var failures: int = 0
var assertions: int = 0
var capture_errors := CaptureErrors.new()
var output_path: String

func _initialize() -> void:
	ProfileStore.test_mode = true
	OS.add_logger(capture_errors)
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func capture(name_value: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var ok := root.get_texture().get_image().save_png(output_path.path_join(name_value + ".png")) == OK
	check(ok, "capture " + name_value)

func _step(run_node, ticks: int, dir: Vector2 = Vector2.ZERO, dash: bool = false) -> void:
	for i in range(ticks):
		if run_node.phase != "active": break
		if not run_node.choices.offer.is_empty():
			run_node.choices.confirm(run_node, run_node.choices.offer_id, run_node.choices.offer[0])
		run_node.simulation.advance(run_node, dir, dash and i == 0)

func run() -> void:
	output_path = ProjectSettings.globalize_path("res://docs/validation/active-skills-20261201")
	DirAccess.make_dir_recursive_absolute(output_path)
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var app = load("res://scenes/app/app.tscn").instantiate()
	app.writer = SaveCoordinator.new("user://tests/active-skills-graphical-%d/" % Time.get_ticks_usec())
	root.add_child(app)
	await process_frame

	var all_heroes := ["aren", "brann", "lia", "milo", "neris", "nyra", "sera"]
	var snap := RunStartSnapshot.new(101, &"aren", [], true, all_heroes)
	app.leave_run()
	app.clear_host(app.screen_host)
	app.generation += 1
	app.run = app.catalog.scene("expedition").instantiate()
	app.run.set_physics_process(false)
	app.expedition_host.add_child(app.run)
	app.run.start(app.catalog, snap, app.generation)
	var run_node = app.run
	var hud = run_node.get_node("HUD/CombatHUD")
	var dock_rect: Rect2 = hud.skill_dock.dock_rect()

	# 1. Verify zero HUD overlaps on 640x360.
	check(dock_rect.position.y >= 308.0, "SkillDock sits cleanly below BuildRack (y=285..307)")
	check(dock_rect.end.y <= 337.0, "SkillDock sits cleanly above bottom help line (y=338)")
	check(not dock_rect.intersects(hud.astral_hud.wheel_rect()), "SkillDock does not overlap Astral Wheel")
	check(not dock_rect.intersects(Rect2(452, 284, 180, 66)), "SkillDock does not overlap Corruption panel")
	check(not dock_rect.intersects(Rect2(12, 285, 372, 22)), "SkillDock does not overlap BuildRack")

	# 2. Capture Lv2 mixed Level-Up screen showing guaranteed Active Skill card + 40x40 pixel icon.
	run_node.progression.collect_xp(901, 100)
	run_node.choices.present(run_node)
	check(run_node.choices.offer.any(func(id): return app.catalog.active_skills.has(id)), "graphical Lv2 offer contains an active skill card")
	var modal = app.catalog.scene("level_up").instantiate()
	modal.run = run_node
	modal.identity = run_node.choices.offer_id
	modal.options = run_node.choices.offer.duplicate()
	app.modal_host.add_child(modal)
	await process_frame
	await process_frame
	await capture("01-levelup-skill-draft")
	app.clear_host(app.modal_host)
	run_node.choices.confirm(run_node, run_node.choices.offer_id, run_node.choices.offer[0])
	hud.build_rack.notice = ""

	# 3. Equip 4 Rank 5 Mastery skills + 2 passive upgrades + spawn a dense coast skirmish.
	run_node.hero.health.debug_invincible = true
	run_node.progression.equipped_skills.clear()
	run_node.progression.stacks.clear()
	UpgradeEffects.apply(app.catalog.upgrades[&"might"], run_node.hero, run_node.progression)
	UpgradeEffects.apply(app.catalog.upgrades[&"quick_hands"], run_node.hero, run_node.progression)
	for sid in [&"runeblade_orbit", &"storm_chain", &"glacial_ring", &"astral_meteors"]:
		for _r in range(5):
			UpgradeEffects.apply_level_choice(sid, run_node.hero, run_node.progression, app.catalog)
	hud.build_rack.entries = run_node.progression.stacks.keys()
	hud.build_rack.entries.sort()
	hud.build_rack.queue_redraw()
	for i in range(12):
		var a := TAU * float(i) / 12.0
		run_node.spawn_enemy(&"shellbound_husk", run_node.hero.position + Vector2.from_angle(a) * (62.0 + float(i % 3) * 24.0))
	run_node.active_skills.reset_cooldowns(run_node.clock.tick)
	_step(run_node, 8)
	await capture("02-r5-skills-orbit-chain-nova-meteor")

	# 4. Trigger Space Combat Dash (Whirl Lunge after promoting to Swordmaster) and capture afterimages + cooldown dock.
	CharacterFactory.apply_run_profession(run_node.hero, "swordmaster")
	run_node.dash.reset_cooldown(run_node.clock.tick)
	_step(run_node, 1, Vector2.RIGHT, true)
	_step(run_node, 6, Vector2.RIGHT, false)
	check(run_node.dash.total_dashes == 1 and not run_node.dash.afterimages.is_empty(), "graphical Swordmaster Whirl Lunge rendered afterimages")
	await capture("03-swordmaster-space-dash")

	# 5. Swap to Tide Glaive + Cinder Pyre R5 + Elemental Sage Prism Blink for full visual coverage.
	CharacterFactory.apply_run_profession(run_node.hero, "elemental_sage")
	run_node.progression.equipped_skills.clear()
	run_node.progression.stacks.clear()
	for sid in [&"tide_glaive", &"cinder_pyre", &"runeblade_orbit", &"storm_chain"]:
		for _r in range(5):
			UpgradeEffects.apply_level_choice(sid, run_node.hero, run_node.progression, app.catalog)
	run_node.active_skills.reset_cooldowns(run_node.clock.tick)
	run_node.dash.reset_cooldown(run_node.clock.tick)
	_step(run_node, 1, Vector2.LEFT, true)
	_step(run_node, 14)
	check(not run_node.active_skills.active_glaives.is_empty() or not run_node.active_skills.active_pyres.is_empty(), "graphical Tide Glaive & Cinder Pyre active in combat")
	await capture("04-glaive-pyre-prism-blink")

	app.leave_run()
	app.queue_free()
	await process_frame
	for err in capture_errors.errors:
		check(false, "runtime error: " + err)
	OS.remove_logger(capture_errors)
	print("ACTIVE_SKILLS_GRAPHICAL: %d assertions; %d failures; output=%s" % [assertions, failures, output_path])
	quit(0 if failures == 0 else 1)
