extends SceneTree

# External validation adapter only. Never alter this file between paired captures.
const Observer = preload("res://tests/fixtures/pacing_observer.gd")
var destination: String
var failures: Array = []
var records: Array = []
var danger_images: Array = []
var errors = preload("res://tests/error_capture.gd").new()

func _initialize() -> void:
	ProfileStore.test_mode = true
	OS.add_logger(errors)
	call_deferred("capture_all")

func save_json(path: String, value) -> void:
	var file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(value, "\t", true, true))
	file.close()

func state(run) -> Dictionary:
	var observer = Observer.new()
	observer.run = run
	return observer.final_state()

func keyboard(code: int) -> void:
	for down in [true, false]:
		var event = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event, true)
	await process_frame
	await process_frame

func mounted_page(app):
	var deadline = Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if app.modal_host.get_child_count() == 0: continue
		var page = app.modal_host.get_child(0)
		if Time.get_ticks_msec() >= page.armed_at: return page
	failures.append("mounted page/180ms guard timeout")
	return null

func screenshot(name_value: String) -> void:
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(destination.path_join(name_value + ".png")) != OK:
		failures.append("screenshot " + name_value)

func frozen_derivation() -> void:
	var cases: Array = []
	var fixture = preload("res://tests/fixtures/run_fixture.gd")
	for hero_id in [&"aren", &"lia", &"milo", &"brann", &"nyra", &"sera"]:
		var f = fixture.create(self, hero_id, 101)
		for companion in [false, true]:
			f.run.hero.is_companion = companion
			f.run.hero.contract_bonuses = {&"damage": 0.17, &"max_health": 0.13}
			for order in [false, true]:
				var ids = f.catalog.upgrades.keys()
				ids.sort()
				if order: ids.reverse()
				f.run.progression.stacks.clear()
				for id in ids: f.run.progression.stacks[id] = 2 if f.catalog.upgrades[id].max_stacks != 1 else 1
				UpgradeEffects.derive(f.run.hero, f.run.progression)
				cases.append({"hero": hero_id, "companion": companion, "reverse": order, "stacks": f.run.progression.stacks.duplicate(true), "bonuses": f.run.hero.contract_bonuses.duplicate(true), "stats": Observer.values(f.run.hero.stats, EffectDefinition.STATS)})
		fixture.dispose(f)
		paused = false
		await process_frame
	save_json(destination.path_join("frozen-derivation.json"), {"origin": "authoritative UpgradeEffects.derive before extraction; isolated fixture; no new calculation", "cases": cases})

func capture_all() -> void:
	var args = OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] != "--output" or DisplayServer.get_name() == "headless": quit(2); return
	destination = args[1]
	root.content_scale_size = Vector2i(640, 360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await frozen_derivation()
	for seed_value in [101, 202, 303]:
		var app = load("res://scenes/app/app.tscn").instantiate()
		app.writer = SaveCoordinator.new("user://tests/007-baseline-%d-%d/" % [seed_value, Time.get_ticks_usec()])
		root.add_child(app)
		var profile = app.writer.payload.duplicate(true)
		profile.companions = ["lia", "milo"]
		if not app.writer.mutate(profile, app.writer.revision(), app.writer.operation_id()):
			failures.append("isolated profile fixture failed")
			app.free(); continue
		app.mount_saved_run(seed_value)
		var run = app.run
		run.set_physics_process(false)
		app.set_window_focused(true)
		var before_setup = state(run)
		var observer = Observer.new()
		observer.run = run
		if state(run) != before_setup: failures.append("observer attachment mutates gameplay")
		var initial = state(run)
		var profile_before = app.writer.payload.duplicate(true)
		var revision_before = app.writer.revision()
		var steps: Array = []
		run.progression.pending = 10 # Identical controlled fixture, never natural-run evidence.
		run.progression.level = 2
		run.choices.present(run)
		for index in 10:
			var page = await mounted_page(app)
			if page == null: break
			var step = {"kind": "upgrade", "identity": run.choices.offer_id, "options": run.choices.offer.duplicate(), "before": state(run)}
			if index == 0: await screenshot("seed-%d-first-upgrade" % seed_value)
			step["input_usec"] = Time.get_ticks_usec()
			await keyboard(KEY_1)
			step["after_usec"] = Time.get_ticks_usec()
			step["after"] = state(run)
			step["decision"] = run.trace.decisions.back()
			if step.after.pending != 9 - index: failures.append("upgrade input did not commit exactly once")
			steps.append(step)
		run.progression.level = 15
		run.choices.present(run)
		for index in 3:
			var page = await mounted_page(app)
			if page == null: break
			var step = {"kind": "promotion", "identity": run.choices.promotion_id, "hero": run.choices.promotion_hero, "before": state(run)}
			step["input_usec"] = Time.get_ticks_usec()
			await keyboard(KEY_1)
			await screenshot("seed-%d-branch-%d" % [seed_value, index])
			await keyboard(KEY_ENTER)
			step["after_usec"] = Time.get_ticks_usec()
			step["after"] = state(run)
			step["decision"] = run.trace.decisions.back()
			if run.progression.branches.size() != index + 1: failures.append("promotion input did not commit exactly once")
			steps.append(step)
		await screenshot("seed-%d-accepted" % seed_value)
		var audio = run.get_node("ProgressionChime")
		for kind in audio.streams:
			if audio.streams[kind].save_to_wav(destination.path_join("source-pcm-" + String(kind) + ".wav")) != OK: failures.append("PCM save failed")
		var entry = run.catalog.combat_audio.cues.level.stream
		if entry is AudioStreamWAV: entry.save_to_wav(destination.path_join("source-pcm-entry.wav"))
		records.append({"seed": seed_value, "initial": initial, "steps": steps, "trace": run.trace.snapshot(), "final": state(run), "final_digest": JSON.stringify(state(run), "", true, true).sha256_text()})
		if profile_before != app.writer.payload or revision_before != app.writer.revision(): failures.append("presentation inputs wrote profile")
		# Real project enemies and warnings in a controlled stationary dense scene.
		# Capture is outside paired timing/state measurements; never a natural run.
		for index in 300:
			run.spawn_enemy(&"saltbound_thrall", run.hero.position + Vector2((index % 25 - 12) * 21, (index / 25 - 6) * 20))
		for index in (4 if seed_value == 101 else 3):
			var point = run.hero.position + Vector2(70 + index * 12, -25 + index * 20)
			run.create_warning(point, "circle" if index % 2 == 0 else "cone", 32, Vector2.LEFT, 70, 28875)
			await process_frame
			var name_value = "danger-%d-%d" % [seed_value, index]
			await screenshot(name_value)
			var hero_point = run.hero.get_global_transform_with_canvas().origin
			danger_images.append({"file": name_value + ".png", "seed": seed_value, "hero_screen": [hero_point.x, hero_point.y], "warning_world": Observer.portable(point), "warning_shapes": "all visible gold circle/cone outlines; earlier outlines intentionally retained", "enemies": run.enemies.size(), "controlled": true})
		app.free()
		paused = false
		await process_frame
	for error in errors.snapshot(): failures.append(error)
	OS.remove_logger(errors)
	save_json(destination.path_join("paired-input.json"), {"engine": Engine.get_version_info().string, "renderer": RenderingServer.get_video_adapter_name(), "os": OS.get_distribution_name(), "records": records, "danger_images": danger_images, "failures": failures, "audio": "source PCM, not output-device loopback; DummyAudio lifecycle only", "input": "real InputEventKey via Viewport; controlled XP/level fixture, not human play", "reference_acceptance": false})
	print("007 BASELINE INPUT: seeds=%d failures=%s" % [records.size(), failures])
	quit(0 if failures.is_empty() else 1)
