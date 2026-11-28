extends RefCounted
const Fixture = preload("res://tests/fixtures/run_fixture.gd")

func run(t) -> void:
	var f = Fixture.create(t)
	var r = f.run
	var feedback = r.get_node("CombatWorld/CombatFeedback")
	var chime = r.get_node("ProgressionChime")
	var rack = r.get_node("HUD/CombatHUD").build_rack
	var accepted: Array = []
	r.progression_applied.connect(func(kind,id,actor): accepted.append([kind,id,actor]))
	r.progression.collect_xp(1,100)
	r.choices.present(r)
	var offered = r.choices.offer.duplicate()
	var identity = r.choices.offer_id
	t.check(not r.choices.confirm(r,identity+1,offered[0]) and accepted.is_empty(), "stale offer produces no success feedback")
	var page = f.catalog.scene("level_up").instantiate()
	page.run = r
	page.identity = identity
	page.options = offered
	page.confirmed.connect(func(nonce,id): r.choices.confirm(r,nonce,id))
	t.root.add_child(page)
	page.armed_at = 0
	page.choose(1)
	page.choose(0)
	t.check(accepted.size()==1 and r.progression.stacks.get(offered[1],0)==1, "card double submission applies exactly one offered upgrade")
	t.check(chime.played==1 and feedback.progression_records.size()==1 and rack.entries==[offered[1]], "accepted upgrade updates bounded feedback and build rack")
	t.check(page.cards.all(func(card): return card.disabled), "submitting disables all cards")
	page.free()
	var manual = r.pause.acquire("manual","polish-test")
	var born = feedback.progression_records[0].born
	r.simulation.advance(r,Vector2.ZERO)
	t.check(r.clock.tick==born, "reward world animation shares paused active clock")
	r.progression.pending = 1
	r.choices.present(r)
	r.choices.confirm(r,r.choices.offer_id,r.choices.offer[0])
	t.check(chime.played==1, "manual overlay suppresses new reward sound")
	r.pause.release(manual,"polish-test")
	t.check(chime.played==1, "suppressed cue never replays after resume")
	r.combat_audio.enabled = false
	r.progression.pending = 1
	r.choices.present(r)
	r.choices.confirm(r,r.choices.offer_id,r.choices.offer[0])
	t.check(chime.played==1, "existing mute also suppresses reward sounds")
	r.combat_audio.enabled = true
	r.clock.tick = 45
	feedback._process(0)
	t.check(feedback.progression_records.is_empty(), "world success effect expires after 42 active ticks")
	r.progression.level = 14
	r.choices.present(r)
	t.check(r.choices.promotion_token<0, "polish does not promote at 14")
	r.progression.level = 15
	r.choices.present(r)
	var nonce = r.choices.promotion_id
	t.check(r.choices.confirm_promotion(r,nonce,"aren","swordmaster"), "existing level-15 promotion applies")
	t.check(accepted.back()==[&"promotion",&"swordmaster",0] and feedback.progression_records[0].major, "promotion has distinct accepted actor feedback")
	var plays = chime.played
	t.check(not r.choices.confirm_promotion(r,nonce,"aren","swordmaster") and chime.played==plays, "duplicate promotion produces no success cue")
	for i in 50: feedback.on_progression(&"upgrade",&"might",0)
	t.check(feedback.progression_records.size()==1 and chime.get_child_count()==1, "repeated effects bounded by actors and one voice")
	for definition in f.catalog.upgrades.values():
		t.check(not ProgressionStyle.effect_lines(definition,true).is_empty(), "configured concise effects "+String(definition.id))
	var changed = f.catalog.upgrades[&"might"].duplicate(true)
	changed.effects[0].amount = 0.25
	t.check(ProgressionStyle.effect_lines(changed,true)[0].contains("25%"), "card amounts follow Resource changes")
	t.check(ProgressionStyle.effect_lines(f.catalog.upgrades[&"echo_strike"],true)[0].contains("arc") and ProgressionStyle.effect_lines(f.catalog.upgrades[&"echo_strike"],false)[0].contains("shot"), "echo description matches actual weapon mode")
	for stream in chime.streams.values():
		t.check(stream.data.size()>0 and stream.get_length()<=0.55, "short original PCM reward cues")
	r.clock.tick = rack.born + 104
	rack._process(0)
	t.check(rack.notice.is_empty(), "fast clock crossing expiry clears the last reward banner")
	Fixture.dispose(f)
	t.paused = false
	await t.process_frame
	await identity_regressions(t)
	await details_regressions(t)

func push_key(t, code: int, echo: bool = false) -> void:
	for down in [true, false]:
		var event = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		event.echo = echo
		t.root.push_input(event, true)
	await t.process_frame
	await t.process_frame

func push_click(t, target: Control) -> void:
	for down in [true, false]:
		var event = InputEventMouseButton.new()
		event.position = target.get_global_rect().get_center()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		t.root.push_input(event, true)
	await t.process_frame
	await t.process_frame

func details_regressions(t) -> void:
	var app = load("res://scenes/app/app.tscn").instantiate()
	app.writer = SaveCoordinator.new("user://tests/007-details-%d/" % Time.get_ticks_usec())
	t.root.add_child(app)
	app.mount_saved_run(101)
	app.run.set_physics_process(false)
	app.set_window_focused(true)
	var r = app.run
	r.progression.pending = 2
	r.choices.present(r)
	await t.process_frame
	await t.process_frame
	var page = app.modal_host.get_child(0)
	t.check(page.has_method("open_details"), "007 upgrade details supports real mouse/keyboard input")
	if page.has_method("open_details"):
		page.armed_at = 0
		var pauses = r.pause.snapshot()
		var offered = r.choices.offer.duplicate()
		await push_click(t, page.detail_buttons[0])
		t.check(page.details_open and r.pause.snapshot() == pauses, "007 mouse details opens without owning an extra pause")
		await push_key(t, KEY_1)
		t.check(page.details_open and r.choices.offer == offered, "007 number shortcut cannot submit through details")
		await push_key(t, KEY_ESCAPE)
		t.check(not page.details_open and page.detail_buttons[0].has_focus(), "007 close restores initiating mouse focus")
		page.cards[1].grab_focus()
		await push_key(t, KEY_I)
		t.check(page.details_open and page.detail_index == 1, "007 keyboard details inspects focused card")
		await push_key(t, KEY_ESCAPE)
		t.check(page.cards[1].has_focus(), "007 keyboard close restores initiating card")
		await push_key(t, KEY_2, true)
		t.check(r.choices.offer == offered, "007 held-key echo cannot submit")
		await push_click(t, page.cards[0])
		await push_key(t, KEY_1)
		t.check(r.progression.pending == 1 and r.progression.stacks.get(offered[0], 0) == 1, "007 click plus key commits once; next choice guard blocks carryover")
	app.leave_run()
	app.free()
	t.paused = false
	await t.process_frame

func identity_regressions(t) -> void:
	var app = load("res://scenes/app/app.tscn").instantiate()
	app.writer = SaveCoordinator.new("user://tests/007-mount-%d/" % Time.get_ticks_usec())
	t.root.add_child(app)
	app.mount_saved_run(101)
	app.run.set_physics_process(false)
	app.set_window_focused(true)
	var r = app.run
	r.progression.pending = 2
	r.choices.present(r)
	await t.process_frame
	await t.process_frame
	var page = app.modal_host.get_child(0)
	var guard = page.armed_at
	var bytes_before = {}
	for record in app.writer.store.generations(): bytes_before[record.path] = app.writer.store.read(record.path)
	ProgressionProjection.party_snapshots(r)
	var bytes_after = {}
	for record in app.writer.store.generations(): bytes_after[record.path] = app.writer.store.read(record.path)
	t.check(bytes_before == bytes_after, "007 snapshot inspection preserves exact profile bytes")
	app.show_choice(r.choices.offer_id, r.choices.offer.duplicate(), app.generation)
	t.check(app.modal_host.get_child(0) == page and page.armed_at == guard, "007 same choice mounts once and retains guard")
	page = app.modal_host.get_child(0)
	var unchanged = r.progression.stacks.duplicate(true)
	page.confirmed.emit(r.choices.offer_id, &"foreign-upgrade")
	t.check(r.progression.stacks == unchanged and page.can_submit() and r.pause.is_blocked(), "007 foreign submit rejects without success and restores usable controls/pause")
	var callback = page.confirmed.get_connections()[0].callable
	var old_id = r.choices.offer_id
	var old_option = r.choices.offer[0]
	app.mount_saved_run(101)
	app.run.set_physics_process(false)
	app.set_window_focused(true)
	r = app.run
	r.progression.pending = 1
	r.choices.present(r)
	var before = r.progression.stacks.duplicate(true)
	callback.call(old_id, old_option)
	t.check(r.progression.stacks == before and r.progression.pending == 1, "007 old run callback cannot commit reused offer ID in new run")
	await t.process_frame
	await t.process_frame
	# Invalid authoritative views stay paused and cannot offer a dangerous submit.
	r.choices.offer.assign([&"might", &"might", &"vitality"])
	app.show_choice(r.choices.offer_id, r.choices.offer.duplicate(), app.generation)
	page = app.modal_host.get_child(0)
	t.check(page.has_method("can_submit"), "007 mounted UI exposes guarded submission state")
	if page.has_method("can_submit"):
		t.check(not page.can_submit() and r.pause.is_blocked(), "007 duplicate options disable submit and retain choice pause")
	app.leave_run()
	app.free()
	t.paused = false
	await t.process_frame
