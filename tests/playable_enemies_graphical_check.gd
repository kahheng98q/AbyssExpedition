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

func click_control(control: Control) -> void:
	if control == null: return
	await settle()
	if page().get("content_scroll") != null and page().body.is_ancestor_of(control):
		page().content_scroll.ensure_control_visible(control)
		await settle()
	while Time.get_ticks_msec() < page().armed_at: await process_frame
	check(control.is_visible_in_tree(), "control visible: " + control.name)
	var point := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
	await settle()

func capture(label_value: String) -> void:
	await create_timer(0.18).timeout
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(captures.path_join(label_value + ".png")) == OK, "capture: " + label_value)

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
	DisplayServer.window_set_size(Vector2i(1280, 720))

	var location = "user://tests/playable-enemies-gfx-%d/" % Time.get_ticks_usec()
	app = load("res://scenes/app/app.tscn").instantiate()
	app.writer = SaveCoordinator.new(location)
	root.add_child(app)
	current_scene = app
	await settle()

	# 1. Guild Hub -> Abyss tab shows all 7 playable enemies cleanly without scrolling.
	var tab_abyss: Button = page().find_child("TabAbyss", true, false)
	check(tab_abyss != null, "Guild Hub exposes TabAbyss")
	await click_control(tab_abyss)
	check(page().find_children("Hero_*", "Button", true, false).size() == 7, "Guild Abyss tab displays 7 enemy cards")
	check(page().body.size.y <= page().content_scroll.size.y + 1, "Guild Abyss tab fits without vertical scroll")
	await capture("01-guild-abyss-tab")

	# 2. Character Selection -> Abyss Enemies tab, pick Tidebound Hierophant.
	app.show_selection()
	await settle()
	var sel_abyss: Button = page().find_child("TabAbyss", true, false)
	check(sel_abyss != null, "Selection exposes TabAbyss")
	await click_control(sel_abyss)
	check(page().hero_buttons.size() == 7, "Selection Abyss tab displays all 7 enemies")
	var hiero_card: Control = page().find_child("Hero_tidebound_hierophant", true, false)
	await click_control(hiero_card)
	check(page().selected == &"tidebound_hierophant", "Hierophant selected on Abyss tab")
	await capture("02-selection-hierophant")

	# 3. Launch combat as Tidebound Hierophant + trigger Tide Eruption & Abyss Astral Wheel Limit Break!
	var snap := RosterService.snapshot(ProfileData.fresh(), 101)
	var p := ProfileData.fresh()
	p.active = "tidebound_hierophant"
	snap = RosterService.snapshot(p, 101)
	app.mount_run(snap)
	app.run.set_physics_process(false)
	await settle()
	check(app.run.hero.definition.id == &"tidebound_hierophant", "Hierophant mounted in live combat")
	for pos in [Vector2(95, -24), Vector2(115, 22), Vector2(-95, -18), Vector2(-108, 30)]:
		app.run.spawn_enemy(&"saltbound_thrall", app.run.hero.position + pos)
	# Advance to trigger Tide Eruption passive & Abyss Astral Limit Break banner!
	app.run.astral_wheel.force_limit_break(app.run, &"tidebound_hierophant")
	for step in range(210):
		app.run.simulation.advance(app.run, Vector2(0.4, 0.1))
	PassiveExecutor.periodic(app.run, 420)
	await settle()
	await capture("03-combat-hierophant-astral")

	# 4. Live combat as 2-dir Skittering Brinejaw + melee cleave + Lv15 Corrupted Ascension Reveal!
	p = ProfileData.fresh()
	p.active = "skittering_brinejaw"
	app.mount_run(RosterService.snapshot(p, 202))
	app.run.set_physics_process(false)
	await settle()
	for pos in [Vector2(42, -10), Vector2(54, 14), Vector2(-46, 6)]:
		app.run.spawn_enemy(&"skittering_brinejaw", app.run.hero.position + pos)
	for step in range(25):
		app.run.simulation.advance(app.run, Vector2(1.0, 0.0))
	await settle()
	await capture("04-combat-brinejaw")

	# 5. Trigger Lv15 Corrupted Ascension Reveal for Brinejaw -> Abyss Swordsman!
	app.run.progression.level = 15
	var ok_promo: bool = PromotionService.apply(app.run, "skittering_brinejaw", "abyss_swordsman")
	check(ok_promo, "Brinejaw Lv15 promotion to Abyss Swordsman applied")
	var reveal := AscensionReveal.new()
	reveal.setup(app.catalog.characters[&"skittering_brinejaw"], app.catalog.professions[&"swordsman"], app.catalog.professions[&"abyss_swordsman"], app.run)
	reveal.elapsed_usec = 1050000 # showcase phase showing corrupted sprite & portrait
	reveal._update_phase()
	app.reveal_host.add_child(reveal)
	await settle()
	await capture("05-ascension-brinejaw-corrupted")
	reveal.stop()
	reveal.queue_free()

	app.writer.close()
	app.free()
	await settle()
	for error in errors.snapshot(): check(false, "runtime: " + error)
	OS.remove_logger(errors)
	print("PLAYABLE ENEMIES GRAPHICAL: assertions=%d failures=%d" % [assertions, failures])
	quit(0 if failures == 0 else 1)
