extends SceneTree
const Pixel = preload("res://scripts/combat/pixel_actor_presentation.gd")
var failures: int = 0
var assertions: int = 0
var errors = preload("res://tests/error_capture.gd").new()
var output: String = "res://docs/validation/neris-pixelsnapper-20261127/captures"
var app

class AtlasGallery extends Node2D:
	var atlas: Texture2D
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1280, 720), Color("101e29"))
		var font = ThemeDB.fallback_font
		draw_string(font, Vector2(20, 24), "NERIS / TIDE LANTERN RANGER", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("d9d4bb"))
		draw_string(font, Vector2(20, 44), "Pixel Snapper 24-color setting / 88 cutout animation frames / no repaint", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("65d5cf"))
		for column in range(5):
			var state: String = ["idle", "move", "attack", "hurt", "death"][column]
			draw_string(font, Vector2(140 + column * 220, 68), state.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("d9d4bb"))
			for row in range(4):
				var phase: int = (Time.get_ticks_msec() / 150) % Pixel.COUNTS[state]
				if state == "death": phase = 5
				draw_texture_rect_region(atlas, Rect2(140 + column * 220, 95 + row * 145, 96, 96), Rect2((Pixel.OFFSETS[state] + phase) * 96, row * 96, 96, 96))
		for row in range(4): draw_string(font, Vector2(20, 150 + row * 145), ["SOUTH", "EAST", "NORTH", "WEST"][row], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("4c9698"))
	func _process(_delta: float) -> void: queue_redraw()

func _initialize() -> void:
	ProfileStore.test_mode = true
	OS.add_logger(errors)
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func settle() -> void:
	for frame in range(4): await process_frame

func capture(label: String) -> void:
	await settle()
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(label + ".png")) == OK, "screenshot " + label)

func click(control: Control) -> void:
	await settle()
	await create_timer(0.2).timeout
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
		await process_frame
	await settle()

func button(label: String) -> Button:
	for item in app.screen_host.find_children("*", "Button", true, false):
		if item.text == label: return item
	return null

func run() -> void:
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DirAccess.make_dir_recursive_absolute(output)
	app = load("res://scenes/app/app.tscn").instantiate()
	app.writer = SaveCoordinator.new("user://tests/neris-graphics-%d/" % Time.get_ticks_usec())
	root.add_child(app)
	current_scene = app
	await settle()
	app.show_guild()
	await settle()
	var guild = app.screen_host.get_child(0)
	var neris_card = guild.find_child("Hero_neris", true, false)
	check(neris_card != null and Rect2(0, 0, 640, 360).encloses(neris_card.get_global_rect()), "seventh guild card fully visible")
	await capture("guild")
	await click(neris_card)
	check(guild.modal != null, "Neris card opens normal hero details")
	guild.close_modal()
	app.show_selection()
	await settle()
	var selection = app.screen_host.get_child(0)
	check(selection.hero_buttons.has(&"neris"), "Neris visible and owned in normal selection")
	await click(selection.hero_buttons[&"neris"])
	check(selection.selected == &"neris", "mouse selects actual Neris card")
	await capture("selection")
	await click(button("Start Expedition"))
	var deadline = Time.get_ticks_msec() + 10000
	while app.run == null and Time.get_ticks_msec() < deadline: await process_frame
	check(app.run != null, "normal Start Expedition loads Neris")
	if app.run == null:
		quit(1)
		return
	var run_value = app.run
	app.set_window_focused(true)
	check(run_value.hero.definition.id == &"neris" and app.writer.payload.active == "neris", "selection saved and normal factory spawned Neris")
	var before: Vector2 = run_value.hero.position
	Input.action_press("move_right")
	for frame in range(18): await physics_frame
	Input.action_release("move_right")
	check(run_value.hero.position.x > before.x + 10, "held input moves Neris through production physics")
	run_value.set_physics_process(false)
	run_value.hero.velocity = Vector2.ZERO
	var target = run_value.spawn_enemy(&"saltbound_thrall", run_value.hero.position + Vector2(90, 0))
	target.health = ActorHealth.new(1000)
	check(AttackExecutor.try_activate(run_value.hero, run_value, run_value.clock.tick), "real auto attack commits")
	await capture("combat-attack")
	check(app.debug_panel.launcher.is_visible_in_tree(), "DEV entry above Neris combat")
	await click(app.debug_panel.launcher)
	check(app.debug_panel.overlay.visible and paused, "DEV opens and pauses with new character")
	await capture("dev")
	app.debug_panel.close_panel()
	await settle()
	var token = run_value.pause.acquire("manual", "neris-graphics")
	var tick: int = run_value.clock.tick
	await settle()
	check(run_value.clock.tick == tick, "manual pause freezes active animation clock")
	run_value.pause.release(token, "neris-graphics")
	for branch in ["sharpshooter", "star_hunter"]:
		app.mount_run(RunStartSnapshot.new(101, &"neris"))
		await settle()
		app.run.set_physics_process(false)
		app.set_window_focused(true)
		app.run.progression.level = 15
		check(PromotionService.apply(app.run, "neris", branch), "Neris promotes in graphical runtime " + branch)
		await capture(branch)
	var profile = app.writer.payload.duplicate(true)
	profile.active = "aren"
	profile.companions = ["neris"]
	check(app.writer.mutate(profile, app.writer.revision(), app.writer.operation_id()), "normal companion selection saved")
	app.mount_run(RunStartSnapshot.new(101, &"aren"))
	await settle()
	app.run.set_physics_process(false)
	check(app.run.party[1].definition.id == &"neris", "Neris companion in graphical run")
	await capture("companion")
	var companion = app.run.party[1]
	companion.health.receive(10, app.run.clock.tick, true)
	await capture("hurt")
	companion.health.dead = true
	companion.health.current = 0
	companion.dead_at = app.run.clock.tick - 50
	await capture("downed")
	app.free()
	await settle()
	root.content_scale_size = Vector2i(1280, 720)
	var gallery = AtlasGallery.new()
	gallery.atlas = load("res://assets/actors/neris-atlas.png")
	root.add_child(gallery)
	await capture("animation-gallery")
	gallery.free()
	for error in errors.snapshot(): check(false, "runtime error " + error)
	OS.remove_logger(errors)
	print("NERIS GRAPHICAL: %d assertions; %d failures; actual Godot 4.5 rendering" % [assertions, failures])
	quit(0 if failures == 0 else 1)
