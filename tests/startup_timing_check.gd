extends SceneTree

# Isolated diagnostic: never opens the player's profile.
func _initialize() -> void:
	call_deferred("measure")

func measure() -> void:
	ProfileStore.test_mode = true
	var app = load("res://scenes/app/app.tscn").instantiate()
	app.writer = SaveCoordinator.new("user://tests/startup-timing-%d/" % Time.get_ticks_usec())
	var started = Time.get_ticks_usec()
	root.add_child(app)
	print("TIMING app_ready_ms=", (Time.get_ticks_usec() - started) / 1000.0)
	for attempt in 3:
		app.show_selection()
		await process_frame
		if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
		var candidate = RosterService.selection(app.writer.payload, "aren", ["lia", "milo"], 101)
		started = Time.get_ticks_usec()
		var saved = app.writer.mutate(candidate, app.writer.revision(), app.writer.operation_id(), {"kind": "selection"})
		print("TIMING attempt=", attempt, " save_ms=", (Time.get_ticks_usec() - started) / 1000.0, " saved=", saved)
		started = Time.get_ticks_usec()
		app.mount_saved_run(101)
		print("TIMING attempt=", attempt, " mount_ms=", (Time.get_ticks_usec() - started) / 1000.0)
		app.run.set_physics_process(false)
		await process_frame
		if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
		print("TIMING attempt=", attempt, " through_first_draw_ms=", (Time.get_ticks_usec() - started) / 1000.0)
	app.free()
	await process_frame
	quit()
