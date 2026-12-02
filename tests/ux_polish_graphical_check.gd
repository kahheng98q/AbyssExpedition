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

func run() -> void:
	output_path = ProjectSettings.globalize_path("res://docs/validation/ux-polish-20261201")
	DirAccess.make_dir_recursive_absolute(output_path)
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	DisplayServer.window_set_size(Vector2i(1280, 720))

	# Seed a clean test record so Guild Hub displays the Personal Best summary.
	RunRecords.reset("", true)
	RunRecords.record_run({"outcome": "victory", "hero": &"aren", "ticks": 32820, "kills": 342, "level": 15})
	UserSettings.reset_defaults(true)

	var app = load("res://scenes/app/app.tscn").instantiate()
	app.writer = SaveCoordinator.new("user://tests/ux-graphical-%d/" % Time.get_ticks_usec())
	root.add_child(app)
	await process_frame
	await process_frame

	# 1. Guild Hub + Settings modal capture
	var guild_page = app.screen_host.get_child(0)
	check(Rect2(0, 0, 640, 360).encloses(guild_page.panel.get_global_rect()), "Guild Hub fits inside 640x360")
	check(guild_page.body.size.y <= guild_page.content_scroll.size.y + 1, "Guild Hub fits without vertical scrolling")
	app.open_settings()
	await process_frame
	await process_frame
	check(is_instance_valid(app.settings_modal) and Rect2(0, 0, 640, 360).encloses(app.settings_modal.panel.get_global_rect()), "SettingsModal fits inside 640x360")
	await capture("01-guild-settings-modal")
	app.settings_modal.closed.emit()
	await process_frame

	# 2. Enriched Hero Selection capture
	app.show_selection()
	await process_frame
	await process_frame
	var sel_page = app.screen_host.get_child(0)
	sel_page._randomize_seed()
	await process_frame
	check(Rect2(0, 0, 640, 360).encloses(sel_page.panel.get_global_rect()), "Hero Selection fits inside 640x360")
	await capture("02-hero-select-prep")

	# 3. Live combat with off-screen pointers, milestone banner & near-hero Dash indicator
	var all_heroes := ["aren", "brann", "lia", "milo", "neris", "nyra", "sera"]
	var snap := RunStartSnapshot.new(101, &"aren", [], true, all_heroes)
	app.leave_run()
	app.clear_host(app.screen_host)
	app.generation += 1
	app.run = app.catalog.scene("expedition").instantiate()
	app.expedition_host.add_child(app.run)
	app.run.set_physics_process(false)
	app.run.start(app.catalog, snap, app.generation)
	var run_node = app.run
	run_node.hero.health.debug_invincible = true
	run_node.progression.grant_skill(&"runeblade_orbit", 5)
	run_node.progression.grant_skill(&"storm_chain", 5)
	run_node.progression.grant_skill(&"storm_chain", 5)
	run_node.progression.grant_skill(&"storm_chain", 5)
	run_node.progression.grant_skill(&"storm_chain", 5)
	run_node.progression.grant_skill(&"storm_chain", 5)
	UpgradeEffects.apply(app.catalog.upgrades[&"might"], run_node.hero, run_node.progression)
	UpgradeEffects.apply(app.catalog.upgrades[&"quick_hands"], run_node.hero, run_node.progression)
	# Trigger dash so near-hero cooldown bar is visible, place off-screen Boss + Relic + Rescue, cross Corruption 50.
	run_node.simulation.advance(run_node, Vector2.RIGHT, true)
	for i in range(18):
		run_node.simulation.advance(run_node, Vector2.RIGHT, false)
	run_node.spawn_enemy(&"saltbound_thrall", Vector2(920, 490), -1, true)
	var relic = app.catalog.scene("astral_pickup").instantiate()
	relic.run = run_node
	relic.hero_id = &"aren"
	relic.kind = &"relic"
	relic.title = "Knight's Crest"
	relic.summary = "ATK +10%"
	relic.accent = Color("f3dc9e")
	relic.born_tick = run_node.clock.tick
	relic.position = Vector2(40, 490)
	run_node.pickups.add_child(relic)
	run_node.rescue.definition = app.catalog.rescue
	run_node.rescue.center = Vector2(900, 70)
	run_node.rescue.state = "defending"
	run_node.rescue_zone = app.catalog.scene("rescue_zone").instantiate()
	run_node.rescue_zone.objective = run_node.rescue
	run_node.rescue_zone.position = Vector2(900, 70)
	run_node.add_child(run_node.rescue_zone)
	run_node.corruption.add(50)
	run_node.camera.position = run_node.hero.position.round()
	run_node.state_changed.emit()
	await process_frame
	await process_frame
	var overlay = run_node.get_node("HUD/CombatHUD").overlay_hud
	check(overlay.compute_pointers().size() >= 3, "three off-screen pointers active (Boss, Relic, Rescue)")
	await capture("03-combat-spatial-cues")

	# 4. Pause Menu Build Inspector capture
	run_node.astral_wheel.relics.append(&"aren")
	run_node.astral_wheel.relics.append(&"lia")
	run_node.toggle_manual_pause()
	app.refresh_modal()
	await process_frame
	await process_frame
	var pause_modal = app.modal_host.get_child(0)
	check(Rect2(0, 0, 640, 360).encloses(pause_modal.panel.get_global_rect()), "Pause Build Inspector fits inside 640x360")
	await capture("04-pause-build-inspector")
	run_node.toggle_manual_pause()
	app.refresh_modal()

	# 5. Run Results Damage Breakdown capture
	var fake_summary := RunSummary.freeze(run_node, "victory")
	fake_summary["kills"] = 365
	fake_summary["level"] = 15
	fake_summary["time"] = "08:52"
	fake_summary["ticks"] = 31920
	fake_summary["astral_spins"] = 9
	fake_summary["astral_limits"] = 3
	fake_summary["telemetry"] = {
		"total_damage": 24800.0,
		"damage_taken": 140.0,
		"peak_corruption": 50,
		"sources": {
			"primary": 9600.0,
			"storm_chain": 7400.0,
			"runeblade_orbit": 4200.0,
			"astral_limit": 2300.0,
			"dash": 1300.0,
		},
	}
	fake_summary["rewards"] = {"tickets": 3, "sera": false}
	fake_summary["record_flags"] = {"new_best_time": true, "new_best_kills": true, "first_hero_clear": false}
	app.leave_run()
	app.display_results(fake_summary)
	await process_frame
	await process_frame
	var res_page = app.screen_host.get_child(0)
	check(Rect2(0, 0, 640, 360).encloses(res_page.panel.get_global_rect()), "Run Results Breakdown fits inside 640x360")
	await capture("05-run-results-breakdown")

	app.queue_free()
	await process_frame
	RunRecords.reset("", true)
	for err in capture_errors.errors:
		check(false, "engine/script error: " + err)
	OS.remove_logger(capture_errors)
	print("UX_POLISH_GRAPHICAL: %d assertions; %d failures" % [assertions, failures])
	quit(0 if failures == 0 else 1)
