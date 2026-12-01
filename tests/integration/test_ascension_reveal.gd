extends RefCounted

func _bytes(writer) -> Dictionary:
	var result := {}
	for record in writer.store.generations():
		result[record.path] = writer.store.read(record.path)
	return result

func _create_app(t, companions: Array = []):
	var app = load("res://scenes/app/app.tscn").instantiate()
	app.writer = SaveCoordinator.new("user://tests/ascension-reveal-%d/" % Time.get_ticks_usec())
	t.root.add_child(app)
	var profile = ProfileData.fresh()
	profile.active = "aren"
	profile.companions = companions.duplicate()
	t.check(app.writer.mutate(profile, app.writer.revision(), "reveal-fixture"), "isolated reveal profile")
	app.mount_saved_run(101)
	app.run.set_physics_process(false)
	app.set_window_focused(true)
	return app

func run(t) -> void:
	await phase_and_skip_contract(t)
	await app_pause_companion_and_dev_contract(t)

func phase_and_skip_contract(t) -> void:
	var app = _create_app(t)
	var run = app.run
	var clock := [0]
	var saved_before := _bytes(app.writer)
	var unblocked: Array = []
	run.pause.changed.connect(func(state): unblocked.append(state.is_empty()))

	run.progression.level = 15
	run.choices.present(run)
	await t.process_frame
	await t.process_frame

	var page = app.modal_host.get_child(0)
	t.check(page.hero_id == "aren" and page.branch_previews[&"swordmaster"].hero_def == app.catalog.characters[&"aren"], "promotion preview receives real CharacterDefinition")
	page.select_branch("swordmaster")
	page.submit()
	await t.process_frame
	await t.process_frame

	t.check(app.reveal_host.get_child_count() == 1, "confirming promotion mounts AscensionReveal in RevealLayer")
	t.check(run.hero.profession.id == &"swordmaster" and run.pause.is_blocked() and not unblocked.has(true), "reveal holds pause with zero false resume")
	var reveal: AscensionReveal = app.reveal_host.get_child(0)
	t.check(reveal.fanfare_played, "heroic fanfare plays when audio enabled")
	t.check(AscensionReveal._fanfare_streams.has(&"heroic") and AscensionReveal._fanfare_streams.has(&"abyssal"), "both heroic and abyssal PCM fanfare streams synthesized")
	for stream in AscensionReveal._fanfare_streams.values():
		t.check(stream.data.size() > 0 and stream.get_length() > 0.8 and stream.get_length() < 1.1, "synthesized fanfare duration within ~0.92s budget")

	# Inject monotonic microsecond clock independent of Engine.time_scale.
	reveal.now_usec = func(): return clock[0]
	reveal._last_usec = 0
	reveal.elapsed_usec = 0
	t.check(not reveal.dismiss(), "anti-double-click guard blocks skip below 200ms")
	t.check(reveal.phase_name == "charge", "starts in charge phase")

	var prior_scale = Engine.time_scale
	Engine.time_scale = 4.0
	clock[0] += 500000
	reveal._process(0.0)
	t.check(reveal.phase_name == "morph", "advances to morph phase at 0.50s regardless of time_scale")
	clock[0] += 400000
	reveal._process(0.0)
	t.check(reveal.phase_name == "showcase", "advances to showcase phase at 0.90s")
	clock[0] += 450000
	reveal._process(0.0)
	t.check(reveal.phase_name == "hold", "advances to celebration hold at 1.35s")
	clock[0] += 750000
	reveal._process(0.0)
	Engine.time_scale = prior_scale
	await t.process_frame

	t.check(app.reveal_host.get_child_count() == 0 and app.reveal_pause_token < 0, "auto-finish clears reveal and releases pause token")
	t.check(not run.pause.is_blocked(), "combat resumes cleanly after reveal auto-finishes")
	t.check(_bytes(app.writer) == saved_before, "reveal leaves profile save bytes untouched")

	app.leave_run()
	app.free()
	t.paused = false
	await t.process_frame

func app_pause_companion_and_dev_contract(t) -> void:
	var app = _create_app(t, ["lia"])
	var run = app.run
	run.combat_audio.enabled = false # verify muted audio suppresses fanfare
	run.progression.level = 15
	run.choices.present(run)
	await t.process_frame
	await t.process_frame

	var page = app.modal_host.get_child(0)
	page.select_branch("abyss_swordsman")
	page.submit()
	await t.process_frame
	await t.process_frame

	t.check(app.reveal_host.get_child_count() == 1 and app.modal_host.get_child_count() == 1, "reveal mounts above queued companion promotion modal")
	var reveal: AscensionReveal = app.reveal_host.get_child(0)
	var next_page = app.modal_host.get_child(0)
	t.check(next_page.hero_id == "lia" and not reveal.fanfare_played, "muted run suppresses fanfare and queues Lia cleanly")
	t.check(app.debug_panel.layer > app.get_node("RevealLayer").layer, "protected DEV layer strictly above RevealLayer")

	var clock := [0]
	reveal.now_usec = func(): return clock[0]
	reveal._last_usec = 0
	reveal.elapsed_usec = 0

	# Opening DEV freezes reveal clock and blocks dismissal behind DEV.
	t.check(app.debug_panel.open_panel(), "DEV opens above AscensionReveal")
	t.check(reveal.host_occluded, "DEV overlay occludes AscensionReveal")
	clock[0] += 1500000
	reveal._process(0.0)
	t.check(reveal.elapsed_usec == 0 and app.reveal_host.get_child_count() == 1, "DEV freezes reveal timer without catch-up")
	t.check(app.debug_panel.close_panel(), "DEV closes cleanly")
	t.check(not reveal.host_occluded, "closing DEV un-occludes AscensionReveal")

	# Advance past 200ms guard and skip with Escape without cancelling Lia's queued promotion.
	clock[0] += 300000
	reveal._process(0.0)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	t.root.push_input(esc, true)
	await t.process_frame
	await t.process_frame

	t.check(app.reveal_host.get_child_count() == 0, "Escape skips AscensionReveal after guard")
	t.check(run.choices.promotion_hero == "lia" and app.modal_host.get_child_count() == 1, "Escape skip never cancels underlying queued companion promotion")

	# Confirm Lia, then verify leave_run / restart cleans up active reveal and pause token cleanly.
	next_page.select_branch("star_hunter")
	next_page.submit()
	await t.process_frame
	await t.process_frame
	t.check(app.reveal_host.get_child_count() == 1, "companion promotion also displays AscensionReveal")
	app.leave_run()
	await t.process_frame
	t.check(app.reveal_host.get_child_count() == 0 and app.reveal_pause_token < 0, "leave_run clears active reveal and pause token")

	app.free()
	t.paused = false
	await t.process_frame
