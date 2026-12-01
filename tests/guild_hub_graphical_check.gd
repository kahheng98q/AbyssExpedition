extends SceneTree

var failures: int = 0
var assertions: int = 0
var errors = preload("res://tests/error_capture.gd").new()
var captures: String
var app

func _initialize() -> void:
	ProfileStore.test_mode = true
	OS.add_logger(errors)
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	assertions += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + message)

func page():
	return app.screen_host.get_child(0)

func settle() -> void:
	await process_frame
	await process_frame

func button(prefix: String) -> Button:
	for item in page().find_children("*", "Button", true, false):
		if item.text.begins_with(prefix): return item
	check(false, "button exists: " + prefix)
	return null

func click_control(control: Control) -> void:
	if control == null: return
	await settle()
	if page().get("content_scroll") != null and page().body.is_ancestor_of(control):
		page().content_scroll.ensure_control_visible(control)
		await settle()
	while Time.get_ticks_msec() < page().armed_at: await process_frame
	check(control.is_visible_in_tree(), "control visible: " + control.name)
	var point = control.get_global_rect().get_center()
	var motion = InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	for down in [true, false]:
		var event = InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
	await settle()

func press(prefix: String) -> void:
	var control = button(prefix)
	if control == null: return
	check(not control.disabled, "action enabled: " + prefix)
	await click_control(control)

func key(code: int) -> void:
	for down in [true, false]:
		var event = InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event, true)
	await settle()

func capture(label_value: String) -> void:
	await create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	check(Rect2(0, 0, 640, 360).encloses(page().panel.get_global_rect()), "page fits: " + label_value)
	check(root.get_texture().get_image().save_png(captures.path_join(label_value + ".png")) == OK, "capture: " + label_value)

func hero(id: String) -> Control:
	return page().find_child("Hero_" + id, true, false)

func run() -> void:
	var args = OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] != "--captures" or DisplayServer.get_name() == "headless":
		quit(2)
		return
	captures = args[1]
	DirAccess.make_dir_recursive_absolute(captures)
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER
	for dimensions in [Vector2i(1280, 720), Vector2i(1371, 813), Vector2i(1920, 1080)]:
		DisplayServer.window_set_size(dimensions)
		var suffix = str(dimensions.x)
		var location = "user://tests/guild-ui-%d/" % Time.get_ticks_usec()
		app = load("res://scenes/app/app.tscn").instantiate()
		app.writer = SaveCoordinator.new(location)
		root.add_child(app)
		current_scene = app
		await settle()
		check(page().find_children("Hero_*", "Button", true, false).size() == 7, "seven collection cards")
		check(hero("aren").owned and not hero("sera").owned, "fresh ownership accurate")
		await capture("after-guild-" + suffix)
		check(page().body.size.y <= page().content_scroll.size.y + 1, "hub fits without vertical scrolling")
		await click_control(hero("sera"))
		check(is_instance_valid(page().modal), "locked hero opens details")
		check(button("Begin Expedition").focus_mode == Control.FOCUS_NONE, "modal excludes underlying keyboard focus")
		await capture("locked-detail-" + suffix)
		check(page().modal.get_child(0).get_child(0).size.y <= 360, "detail fits")
		await key(KEY_ESCAPE)
		check(page().modal == null and root.gui_get_focus_owner() == hero("sera"), "Escape restores card focus")
		await press("Collection")
		check(page().collection_mode, "collection route")
		await click_control(hero("sera"))
		check(button("Save hero") != null and not page().payload.owned.has("sera"), "locked inspection does not grant ownership")
		await press("Cancel")
		await press("Heroes")
		await click_control(hero("lia"))
		var companion_controls = page().find_children("*", "Button", true, false).filter(func(item): return item.text.contains("companion"))
		check(companion_controls.is_empty() and page().companions.is_empty(), "roster exposes no add-companion controls")
		await press("Select hero")
		check(page().active == "lia" and page().companions.is_empty(), "solo active hero selected")
		await capture("party-" + suffix)
		await press("Save hero")
		check(app.writer.payload.active == "lia" and app.writer.payload.companions.is_empty(), "solo hero saved through original service")
		check(page().selected == &"lia" and page().find_child("CompanionSummary", true, false) == null, "selection shows solo hero without companions")
		await press("Expedition seed")
		page().seed_edit.text = "invalid"
		await press("Start Expedition")
		check(app.run == null and not page().error_label.text.is_empty(), "invalid seed blocks launch")
		page().seed_edit.text = "101"
		await capture("selection-" + suffix)
		await press("Start Expedition")
		for _frame in range(120):
			if not is_instance_valid(app.loading_page): break
			await process_frame
		check(app.run != null and app.run.progression.level == 1 and app.run.hero.profession.id == &"archer", "mouse launch starts base class level one")
		check(app.run != null and app.run.party.size() == 1, "launch starts with one character only")
		app.run.set_physics_process(false)
		app.show_guild()
		await settle()
		var original = app.writer.payload.duplicate(true)
		await press("Heroes")
		await click_control(hero("aren"))
		await press("Select hero")
		await press("Cancel")
		check(app.writer.payload == original, "cancel discards draft hero")
		# Controlled funding is isolated to the disposable test profile.
		var funded = app.writer.payload.duplicate(true)
		funded.tickets = 11
		funded.tokens = 5
		funded.draw_rng = DrawRng.initial("20261015")
		check(app.writer.mutate(funded, app.writer.revision(), app.writer.operation_id()), "fund isolated fixture")
		app.show_recruitment()
		await capture("recruitment-" + suffix)
		await press("Recruit Brann")
		await press("Cancel")
		check(app.writer.payload.tokens == 5, "cancel exchange free")
		await press("Recruit Brann")
		await press("Confirm")
		check(app.writer.payload.owned.has("brann") and app.writer.payload.tokens == 0, "exchange exact ownership and cost")
		await press("Single pull")
		await press("Confirm")
		var single = RecruitmentHistory.awaiting(app.writer.payload)
		check(single.results.size() == 1 and app.writer.payload.tickets == 10, "single spends once")
		await press("Reveal all")
		await capture("single-reveal-" + suffix)
		await press("Continue")
		await press("Ten pull")
		await press("Confirm")
		var receipt = RecruitmentHistory.awaiting(app.writer.payload).duplicate(true)
		check(receipt.results.size() == 10 and app.writer.payload.tickets == 0, "ten spends exact cost")
		await press("Reveal all")
		check(page().find_children("Outcome_*", "Button", true, false).size() == 10, "ten visible outcome cards")
		await capture("ten-reveal-" + suffix)
		app.writer.close()
		app.writer = SaveCoordinator.new(location)
		check(app.writer.open(), "save reopens")
		app.show_guild()
		await settle()
		check(RecruitmentHistory.awaiting(app.writer.payload) == receipt, "reopened receipt never rerolls")
		await press("Reveal all")
		await press("Continue")
		var revision = app.writer.revision()
		await press("View saved history")
		check(app.writer.revision() == revision and app.writer.payload.tickets == 0, "history cannot spend")
		await capture("history-" + suffix)
		await press("Back to recruitment")
		check(button("Single pull").disabled and button("Ten pull").disabled, "empty balance disables both")
		await press("Back to guild")
		await press("Heroes")
		await click_control(hero("brann"))
		check(button("Select hero") != null and page().companions.is_empty(), "newly recruited hero is selectable solo")
		await press("Cancel")
		await settle()
		while Time.get_ticks_msec() < page().armed_at: await process_frame
		button("Begin Expedition").grab_focus()
		await key(KEY_TAB)
		check(root.gui_get_focus_owner() != button("Begin Expedition"), "Tab moves focus")
		button("Begin Expedition").grab_focus()
		await key(KEY_ENTER)
		check(page().get("seed_edit") != null, "keyboard activates expedition navigation")
		app.show_guild()
		if OS.has_feature("debug"):
			var panel = app.debug_panel
			await click_control(panel.launcher)
			check(panel.overlay.visible and paused, "mouse DEV stays accessible")
			await key(KEY_F9)
			check(not panel.overlay.visible and not paused, "F9 closes DEV")
		app.writer.close()
		app.free()
		await settle()
		paused = false
	for error in errors.snapshot(): check(false, "runtime: " + error)
	OS.remove_logger(errors)
	print("GUILD GRAPHICAL: assertions=%d failures=%d" % [assertions, failures])
	quit(0 if failures == 0 else 1)
