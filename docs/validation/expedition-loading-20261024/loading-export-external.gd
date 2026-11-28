extends SceneTree

class ErrorCapture:
	extends Logger
	
	var mutex: Mutex = Mutex.new()
	var errors: Array[String] = []
	
	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == Logger.ERROR_TYPE_WARNING: return
		mutex.lock()
		errors.append("%s:%d %s %s" % [file, line, code, rationale])
		mutex.unlock()
	
	func snapshot() -> Array[String]:
		mutex.lock()
		var result = errors.duplicate()
		mutex.unlock()
		return result
	

var failures: int = 0
var assertions: int = 0
var errors = ErrorCapture.new()
var output: String = "res://docs/validation/expedition-loading-20261024/graphics"

func _initialize() -> void:
	ProfileStore.test_mode = true
	OS.add_logger(errors)
	var args = OS.get_cmdline_user_args()
	var index = args.find("--captures")
	if index >= 0: output = args[index + 1]
	DirAccess.make_dir_recursive_absolute(output)
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func click(button: Control) -> void:
	for down in [true, false]:
		var event = InputEventMouseButton.new()
		event.position = button.get_global_rect().get_center()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)

func key(code: int) -> void:
	for down in [true, false]:
		var event = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func finish_loading(app) -> void:
	for frame in 120:
		if not is_instance_valid(app.loading_page): return
		if is_instance_valid(app.run): check(app.run.clock.tick == 0, "combat remains paused behind loading")
		await process_frame
	check(false, "loading timeout")

func run() -> void:
	create_timer(30, true, false, true).timeout.connect(func(): printerr("FAIL: graphical watchdog"); quit(2))
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER
	var app = load("res://scenes/app/app.tscn").instantiate()
	app.writer = SaveCoordinator.new("user://tests/loading-graphics-%d/" % Time.get_ticks_usec())
	root.add_child(app)
	current_scene = app
	for dimensions in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1371, 777)]:
		root.size = dimensions
		app.show_selection()
		# Respect the production screen's 180ms click-through guard.
		while Time.get_ticks_msec() < app.screen_host.get_child(0).armed_at:
			await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var button: Button
		for item in app.screen_host.find_children("*", "Button", true, false):
			if item.text == "Start Expedition": button = item
		check(button != null, "real Start button found")
		var revision = app.writer.revision()
		var generation = app.generation
		var started = Time.get_ticks_usec()
		click(button)
		click(button)
		key(KEY_ENTER)
		check(is_instance_valid(app.loading_page) and app.run == null, "mouse Start immediately displays loading; repeat inputs blocked")
		if not is_instance_valid(app.loading_page):
			quit(1)
			return
		await RenderingServer.frame_post_draw
		var first_draw_ms = (Time.get_ticks_usec() - started) / 1000.0
		check(app.writer.revision() == revision and app.run == null, "loading frame is drawn before save and setup")
		check(Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(app.loading_page.status.get_global_rect()), "loading text fits viewport")
		if OS.has_feature("debug"):
			check(app.loading_page.layer < app.debug_panel.layer and app.debug_panel.launcher.is_visible_in_tree(), "DEV stays above loading")
		else:
			check(app.debug_panel == null, "release loading does not create DEV")
		check(root.get_texture().get_image().save_png(output.path_join("loading-%d.png" % dimensions.x)) == OK, "loading screenshot")
		await finish_loading(app)
		app.run.set_physics_process(false)
		check(app.generation == generation + 1 and app.writer.revision() == revision + 1, "one run per real mouse request")
		check(app.loading_pause == -1, "loading token released after prepared frame")
		print("LOADING window=", dimensions, " first_feedback_ms=", first_draw_ms, " total_with_capture_ms=", (Time.get_ticks_usec() - started) / 1000.0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(output.path_join("ready-%d.png" % dimensions.x)) == OK, "ready screenshot")
	if OS.has_feature("debug"): await verify_debug_input(app)
	for frame in 4: await process_frame
	app.free()
	await process_frame
	check(errors.errors.is_empty(), "no engine/script errors: " + str(errors.errors))
	print("LOADING GRAPHICAL: %d assertions; %d failures" % [assertions, failures])
	quit(0 if failures == 0 else 1)

func verify_debug_input(app) -> void:
	# Real F9 input interrupts before disk writes and keeps the existing sandbox.
	app.show_selection()
	var normal = app.writer
	var revision = normal.revision()
	app.request_run(RunStartSnapshot.new(202, &"aren"))
	key(KEY_F9)
	await finish_loading(app)
	for frame in 8: await process_frame
	check(app.debug_panel.overlay.visible and app.run == null and normal.revision() == revision, "F9 cancels pending normal launch and opens isolated DEV")
	key(KEY_F9)
	app.debug_panel.service.execute("end_sandbox")
	# Mouse DEV works during loading as well.
	app.show_selection()
	app.request_run(RunStartSnapshot.new(303, &"aren"))
	click(app.debug_panel.launcher)
	await process_frame
	check(app.debug_panel.overlay.visible and not is_instance_valid(app.loading_page), "mouse DEV stays accessible during loading")
	app.debug_panel.service.execute("end_sandbox")
