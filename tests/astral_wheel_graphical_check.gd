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

func _step(run_node, ticks: int) -> void:
	for _i in range(ticks):
		if run_node.phase != "active": break
		if not run_node.choices.offer.is_empty():
			run_node.choices.confirm(run_node, run_node.choices.offer_id, run_node.choices.offer[0])
		run_node.simulation.advance(run_node, Vector2.ZERO)

func run() -> void:
	output_path = ProjectSettings.globalize_path("res://docs/validation/astral-wheel-20261201")
	DirAccess.make_dir_recursive_absolute(output_path)
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var app = load("res://scenes/app/app.tscn").instantiate()
	app.writer = SaveCoordinator.new("user://tests/astral-graphical-%d/" % Time.get_ticks_usec())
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
	var wheel_rect: Rect2 = hud.astral_hud.wheel_rect()
	# Verify zero HUD collisions on 640x360.
	check(wheel_rect.position.y >= 52.0, "Astral Wheel sits cleanly below HP panel")
	check(not wheel_rect.intersects(Rect2(8, 7, 206, 44)), "Astral Wheel does not overlap HP panel")
	check(not wheel_rect.intersects(Rect2(170, 58, 300, 32)), "Astral Wheel does not overlap Boss bar")
	check(not wheel_rect.intersects(Rect2(242, 92, 156, 26)), "Astral Wheel does not overlap Promotion button")
	check(not wheel_rect.intersects(Rect2(12, 285, 372, 22)), "Astral Wheel does not overlap Build Rack")
	check(not wheel_rect.intersects(Rect2(588, 45, 44, 24)), "Astral Wheel does not overlap DEV button")
	# Spawn a lively ring of enemies for screenshots.
	for i in range(8):
		var a := TAU * float(i) / 8.0
		run_node.spawn_enemy(&"saltbound_thrall", run_node.hero.position + Vector2.from_angle(a) * 82.0)
	_step(run_node, 15)
	# 1. Capture spinning state.
	run_node.astral_wheel.charge = 68.0
	run_node.astral_wheel.force_spin(run_node)
	_step(run_node, 18)
	await capture("01-astral-spinning")
	# 2. Capture Modulating Phase (2 matching Aren portraits, glowing border).
	run_node.astral_wheel.force_limit_break(run_node, &"aren")
	for _s in range(120):
		_step(run_node, 1)
		if run_node.astral_wheel.state == "modulating":
			_step(run_node, 16)
			break
	check(run_node.astral_wheel.state == "modulating", "graphical check reached Modulating Phase")
	await capture("02-astral-modulating")
	# 3. Advance to Limit Break trigger + Banner + Hero Relic on ground.
	var lim_before: int = run_node.astral_wheel.limits_triggered
	for _s in range(120):
		_step(run_node, 1)
		if run_node.astral_wheel.limits_triggered > lim_before:
			_step(run_node, 6)
			break
	check(run_node.astral_wheel.limits_triggered == lim_before + 1, "graphical check triggered Aren Radiant Cross Limit Break")
	await capture("03-astral-limit-and-relic")
	# 4. Collect relic, equip 2 more relics, raise corruption to 65, trigger 777 Jackpot + Abyssal Overdrive!
	for child in run_node.pickups.get_children():
		if child is AstralPickup and not child.collected:
			child.position = run_node.hero.position
	_step(run_node, 2)
	for extra in [&"sera", &"nyra"]:
		var p = run_node.astral_wheel.spawn_hero_relic(run_node, extra)
		p.position = run_node.hero.position
		_step(run_node, 2)
	run_node.corruption.add(65)
	run_node.astral_wheel.force_jackpot(run_node)
	_step(run_node, 120)
	run_node.astral_wheel.force_abyssal_spin(run_node)
	_step(run_node, 20)
	check(run_node.astral_wheel.abyssal_mode and run_node.astral_wheel.relics.size() == 3, "graphical check shows Abyssal Overdrive + 777 buff + 3 relics")
	await capture("04-astral-abyssal-777-relics")
	app.leave_run()
	if app.writer != null: app.writer.close()
	app.queue_free()
	await process_frame
	await process_frame
	for error in capture_errors.errors: check(false, "engine/script error: " + error)
	OS.remove_logger(capture_errors)
	print("ASTRAL GRAPHICAL: %d assertions; %d failures" % [assertions, failures])
	quit(0 if failures == 0 else 1)
