extends RefCounted

func finish_loading(t, app) -> void:
	for frame in 60:
		if not is_instance_valid(app.loading_page): return
		await t.process_frame
	t.check(false, "launch finishes within bounded frames")

func run(t) -> void:
	var fault = preload("res://tests/fixtures/fault_file_store.gd").new()
	fault.remaining = 0
	var app = load("res://scenes/app/app.tscn").instantiate()
	app.writer = SaveCoordinator.new("user://tests/loading-%d/" % Time.get_ticks_usec(), fault)
	t.root.add_child(app)
	app.show_selection()
	var revision = app.writer.revision()
	var selection = app.screen_host.get_child(0)
	selection.request_start()
	selection.request_start()
	t.check(is_instance_valid(app.loading_page) and app.run == null and app.writer.revision() == revision, "loading appears before persistence or mounting; repeated Start coalesces")
	await finish_loading(t, app)
	app.run.set_physics_process(false)
	t.check(app.generation == 1 and app.writer.revision() == revision + 1 and app.run.snapshot.seed_value == 101, "one saved selection and one seeded run")
	t.check(app.run.clock.tick == 0 and app.loading_pause == -1, "no simulation until first prepared frame; loading token released")
	t.check(app.debug_panel.launcher.is_visible_in_tree(), "DEV survives launch")
	app.run.finish("abandonment")
	await t.process_frame
	var results = app.screen_host.get_child(0)
	results.retry_requested.emit()
	results.retry_requested.emit()
	await finish_loading(t, app)
	app.run.set_physics_process(false)
	t.check(app.generation == 2 and app.run.snapshot.seed_value == 101, "results same-seed retry uses one loading transition")
	app.show_selection()
	revision = app.writer.revision()
	app.request_run(RunStartSnapshot.new(202, &"lia"))
	app.show_guild()
	for frame in 8: await t.process_frame
	t.check(app.run == null and not is_instance_valid(app.loading_page) and app.writer.revision() == revision, "navigation invalidates deferred launch without saving")
	app.show_selection()
	fault.stage = "readback"
	fault.remaining = 1
	app.request_run(RunStartSnapshot.new(303, &"milo"))
	await finish_loading(t, app)
	t.check(app.run == null and app.writer.state == "save-blocked" and app.screen_host.get_child(0).writer == app.writer, "save failure removes loading and exposes recovery")
	app.screen_host.get_child(0).retry_requested.emit()
	await finish_loading(t, app)
	app.run.set_physics_process(false)
	t.check(app.writer.revision() == revision + 1 and app.run.snapshot.seed_value == 303 and app.run.snapshot.hero_id == &"milo", "Retry completes original transaction once then loads requested party")
	app.show_selection()
	app.set_window_focused(false)
	app.request_run(RunStartSnapshot.new(202, &"aren"))
	await finish_loading(t, app)
	t.check(app.run.clock.tick == 0 and app.run.pause.tokens.size() == 1 and app.focus_token >= 0, "unfocused start retains independent focus pause")
	app.set_window_focused(true)
	app.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	t.check(not app.window_focused and app.focus_token >= 0 and app.run.pause.is_blocked(), "WM window focus out pauses active run")
	app.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	t.check(app.window_focused and app.focus_token == -1 and not app.run.pause.is_blocked(), "WM window focus in resumes active run")
	app.show_selection()
	var normal = app.writer
	revision = normal.revision()
	app.request_run(RunStartSnapshot.new(303, &"aren"))
	t.check(app.debug_panel.open_panel(), "DEV opens during loading")
	for frame in 8: await t.process_frame
	t.check(app.run == null and not is_instance_valid(app.loading_page) and normal.revision() == revision and app.writer != normal, "DEV cancels stale launch and keeps normal profile isolated")
	t.check(app.debug_panel.overlay.visible and app.find_children("DeveloperDebug", "CanvasLayer", true, false).size() == 1, "single debug panel remains visible above loading")
	app.debug_panel.service.execute("end_sandbox")
	app.free()
	await t.process_frame
	t.paused = false
