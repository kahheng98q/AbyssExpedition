extends Node

@onready var catalog: ContentCatalog = $ContentCatalog
@onready var screen_host: Control = $ScreenLayer/ScreenHost
@onready var expedition_host: Node = $ExpeditionHost
@onready var modal_host: Control = $ModalHost/Container
@onready var reveal_host: Control = $RevealLayer/RevealHost
var run
var last_snapshot: RunStartSnapshot
var generation: int = 0
var writer: SaveCoordinator = SaveCoordinator.new()
var save_continuation: Callable
var settled_generations: Dictionary = {}
var debug_panel
var focus_token: int = -1
var reveal_pause_token: int = -1
var window_focused: bool = true
var focus_synced: bool = false
var loading_page
var launch_serial: int = 0
var loading_pause: int = -1
var music: MusicDirector
var settings_modal: Control

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	# Headless has no physical window; graphical sessions track actual window + app focus.
	var win = get_window()
	window_focused = DisplayServer.get_name() == "headless" or (win != null and win.has_focus())
	if DisplayServer.get_name() != "headless" and win != null:
		win.focus_entered.connect(_on_window_focus_entered)
		win.focus_exited.connect(_on_window_focus_exited)
	configure_input()
	configure_theme()
	if not catalog.load_all():
		printerr("Content validation failed: " + "\n".join(catalog.errors))
		var error = Label.new()
		error.text = "Content validation failed.\n" + "\n".join(catalog.errors)
		screen_host.add_child(error)
		return
	# Apply user audio/display preferences strictly after catalog.load_all() validates default 0 dB buses.
	UserSettings.load_settings()
	UserSettings.apply_audio()
	UserSettings.apply_display(win)
	music = MusicDirector.new()
	add_child(music)
	music.set_focused(window_focused)
	print("Profile storage: " + ProjectSettings.globalize_path(writer.store.root))
	if writer.open(): show_menu()
	else:
		save_continuation = show_menu
		show_save_error()
	initialize_debug_ui()

func initialize_debug_ui() -> void:
	# App survives every implemented screen/run transition. Keep the existing
	# panel outside the replaceable screen, modal and expedition hosts.
	if not OS.has_feature("debug") or is_instance_valid(debug_panel): return
	get_window().title = "Abyss Expedition — Developer Build · F9 / DEV"
	debug_panel = load("res://scenes/debug/debug_panel.tscn").instantiate()
	debug_panel.app = self
	add_child(debug_panel)

func configure_theme() -> void:
	var theme := UITheme.make_game_theme()
	screen_host.theme = theme
	modal_host.theme = theme
	reveal_host.theme = theme

func configure_input() -> void:
	if OS.has_feature("debug"):
		if not InputMap.has_action("debug_panel_toggle"): InputMap.add_action("debug_panel_toggle")
		var shortcut = InputEventKey.new()
		shortcut.physical_keycode = KEY_F9
		if not InputMap.action_has_event("debug_panel_toggle", shortcut):
			InputMap.action_add_event("debug_panel_toggle", shortcut)
	for entry in [["move_left", KEY_A, KEY_LEFT], ["move_right", KEY_D, KEY_RIGHT], ["move_up", KEY_W, KEY_UP], ["move_down", KEY_S, KEY_DOWN], ["combat_dash", KEY_SPACE]]:
		if not InputMap.has_action(entry[0]): InputMap.add_action(entry[0])
		for code in entry.slice(1):
			var event = InputEventKey.new()
			event.physical_keycode = code
			InputMap.action_add_event(entry[0], event)
	for entry in [["ui_left", KEY_A], ["ui_right", KEY_D], ["ui_up", KEY_W], ["ui_down", KEY_S]]:
		var event = InputEventKey.new()
		event.physical_keycode = entry[1]
		if not InputMap.action_has_event(entry[0], event):
			InputMap.action_add_event(entry[0], event)
	_configure_gamepad_input()

func _configure_gamepad_input() -> void:
	for axis_entry in [
		["move_left", JOY_AXIS_LEFT_X, -1.0],
		["move_right", JOY_AXIS_LEFT_X, 1.0],
		["move_up", JOY_AXIS_LEFT_Y, -1.0],
		["move_down", JOY_AXIS_LEFT_Y, 1.0],
		["ui_left", JOY_AXIS_LEFT_X, -1.0],
		["ui_right", JOY_AXIS_LEFT_X, 1.0],
		["ui_up", JOY_AXIS_LEFT_Y, -1.0],
		["ui_down", JOY_AXIS_LEFT_Y, 1.0],
	]:
		InputMap.action_set_deadzone(axis_entry[0], 0.22)
		var axis := InputEventJoypadMotion.new()
		axis.axis = axis_entry[1]
		axis.axis_value = axis_entry[2]
		if not InputMap.action_has_event(axis_entry[0], axis):
			InputMap.action_add_event(axis_entry[0], axis)
	for btn_entry in [
		["move_left", JOY_BUTTON_DPAD_LEFT],
		["move_right", JOY_BUTTON_DPAD_RIGHT],
		["move_up", JOY_BUTTON_DPAD_UP],
		["move_down", JOY_BUTTON_DPAD_DOWN],
		["ui_left", JOY_BUTTON_DPAD_LEFT],
		["ui_right", JOY_BUTTON_DPAD_RIGHT],
		["ui_up", JOY_BUTTON_DPAD_UP],
		["ui_down", JOY_BUTTON_DPAD_DOWN],
		["combat_dash", JOY_BUTTON_A],
		["combat_dash", JOY_BUTTON_RIGHT_SHOULDER],
		["ui_accept", JOY_BUTTON_A],
		["ui_cancel", JOY_BUTTON_B],
	]:
		var btn := InputEventJoypadButton.new()
		btn.button_index = btn_entry[1]
		if not InputMap.action_has_event(btn_entry[0], btn):
			InputMap.action_add_event(btn_entry[0], btn)

func clear_host(host: Node) -> void:
	for child in host.get_children():
		host.remove_child(child)
		child.queue_free()

func leave_run(preserve_loading: bool = false) -> void:
	if not preserve_loading: cancel_launch()
	# Disconnect audio before debug cleanup can release a token and drain its FIFO.
	if is_instance_valid(run) and is_instance_valid(run.combat_audio): run.combat_audio.shutdown()
	if is_instance_valid(debug_panel): debug_panel.on_run_exit()
	get_tree().paused = false
	clear_ascension_reveal()
	clear_host(modal_host)
	settings_modal = null
	if is_instance_valid(run):
		run.spawns.terminate(run)
		run.phase = "disposed"
		run.pause.cancel_all()
		expedition_host.remove_child(run)
		run.queue_free()
	run = null
	focus_token = -1

func show_menu() -> void:
	show_guild()

func show_guild() -> void:
	if writer.state != "ready": return
	if not RecruitmentHistory.awaiting(writer.payload).is_empty():
		show_recruitment()
		return
	leave_run()
	clear_host(screen_host)
	var screen = catalog.scene("guild").instantiate()
	screen.catalog = catalog
	screen.payload = writer.payload.duplicate(true)
	screen.expedition_requested.connect(func(): call_deferred("show_selection"))
	screen.roster_requested.connect(func(): call_deferred("show_roster"))
	screen.collection_requested.connect(func(): call_deferred("show_roster", true))
	screen.recruitment_requested.connect(func(): call_deferred("show_recruitment"))
	if screen.has_signal("settings_requested"):
		screen.settings_requested.connect(func(): open_settings(func():
			if is_instance_valid(screen) and screen.is_inside_tree():
				var btn = screen.find_child("SettingsButton", true, false)
				if btn != null: btn.grab_focus()))
	screen.quit_requested.connect(quit_game)
	screen_host.add_child(screen)
	if is_instance_valid(music):
		music.set_ducked(false)
		music.set_mode(&"guild")

func show_recruitment() -> void:
	if writer.state != "ready": return
	leave_run()
	clear_host(screen_host)
	var screen = catalog.scene("recruitment").instantiate()
	screen.catalog = catalog
	screen.payload = writer.payload.duplicate(true)
	var revision = writer.revision()
	var operation = writer.operation_id()
	screen.draw_requested.connect(func(count):
		save_continuation = show_recruitment
		if RecruitmentService.confirm(writer, count, revision, operation): call_deferred("show_recruitment")
		elif writer.state == "save-blocked": call_deferred("show_save_error")
		else: call_deferred("show_recruitment"))
	screen.exchange_requested.connect(func(hero_id):
		save_continuation = show_recruitment
		if TokenExchangeService.confirm(writer, hero_id, revision, operation): call_deferred("show_recruitment")
		elif writer.state == "save-blocked": call_deferred("show_save_error")
		else: call_deferred("show_recruitment"))
	screen.acknowledged.connect(func(draw):
		save_continuation = show_recruitment
		if RecruitmentHistory.acknowledge(writer, draw, revision, operation): call_deferred("show_recruitment")
		elif writer.state == "save-blocked": call_deferred("show_save_error")
		else: call_deferred("show_recruitment"))
	screen.back_requested.connect(func(): call_deferred("show_guild"))
	screen_host.add_child(screen)

func show_selection() -> void:
	if writer.state != "ready": return
	if not RecruitmentHistory.awaiting(writer.payload).is_empty():
		show_recruitment()
		return
	leave_run()
	clear_host(screen_host)
	var screen = catalog.scene("character_selection").instantiate()
	screen.catalog = catalog
	screen.profile = writer.payload.duplicate(true)
	screen.selected = StringName(writer.payload.active)
	screen.saved_seed = int(writer.payload.seed)
	screen.roster_requested.connect(func(): call_deferred("show_roster"))
	screen.start_requested.connect(func(hero_id, seed_value): request_run(RunStartSnapshot.new(seed_value, hero_id)))
	screen.back_requested.connect(func(): call_deferred("show_menu"))
	screen_host.add_child(screen)

func mount_run(snapshot: RunStartSnapshot) -> void:
	if writer.state != "ready": return
	if not RecruitmentHistory.awaiting(writer.payload).is_empty():
		show_recruitment()
		return
	var selection = RosterService.selection(writer.payload, String(snapshot.hero_id), [], snapshot.seed_value)
	commit_action(selection, {"kind": "selection"}, func(): mount_saved_run(snapshot.seed_value))

func cancel_launch() -> void:
	launch_serial += 1
	if loading_pause >= 0 and is_instance_valid(run): run.pause.release(loading_pause, "app-loading")
	loading_pause = -1
	if is_instance_valid(loading_page):
		remove_child(loading_page)
		loading_page.queue_free()
	loading_page = null

func launch_is_current(serial: int) -> bool:
	return is_inside_tree() and serial == launch_serial and is_instance_valid(loading_page)

func show_loading_frame() -> void:
	# process_frame alone runs before drawing. Guarantee a submitted loading frame
	# before synchronous durable I/O / scene setup; headless has no render signal.
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	await get_tree().process_frame

func request_run(snapshot: RunStartSnapshot) -> void:
	if is_instance_valid(loading_page) or writer.state != "ready": return
	if not RecruitmentHistory.awaiting(writer.payload).is_empty():
		show_recruitment()
		return
	loading_page = preload("res://scripts/ui/expedition_loading.gd").new()
	add_child(loading_page)
	launch_serial += 1
	var serial = launch_serial
	await show_loading_frame()
	if not launch_is_current(serial): return
	var selection = RosterService.selection(writer.payload, String(snapshot.hero_id), [], snapshot.seed_value)
	# The durable transaction and its frozen retry remain owned by SaveCoordinator.
	commit_action(selection, {"kind": "selection"}, func(): prepare_saved_run(snapshot.seed_value))

func prepare_saved_run(seed_value: int) -> void:
	# Also used after Save Error -> Retry; don't repeat the committed transaction.
	if not is_instance_valid(loading_page):
		loading_page = preload("res://scripts/ui/expedition_loading.gd").new()
		add_child(loading_page)
		launch_serial += 1
	var serial = launch_serial
	loading_page.set_stage(1)
	await show_loading_frame()
	if not launch_is_current(serial): return
	mount_saved_run(seed_value, true)
	if not launch_is_current(serial): return
	if not is_instance_valid(run):
		cancel_launch()
		return
	loading_pause = run.pause.acquire("loading", "app-loading")
	loading_page.set_stage(2)
	await show_loading_frame()
	if launch_is_current(serial): cancel_launch()

func show_roster(collection_mode: bool = false) -> void:
	if writer.state != "ready": return
	if not RecruitmentHistory.awaiting(writer.payload).is_empty():
		show_recruitment()
		return
	leave_run()
	clear_host(screen_host)
	var screen = catalog.scene("roster").instantiate()
	screen.collection_mode = collection_mode
	screen.catalog = catalog
	screen.payload = writer.payload.duplicate(true)
	screen.confirmed.connect(func(active, _companions):
		commit_action(RosterService.selection(writer.payload, active, [], int(writer.payload.seed)), {"kind": "party"}, show_selection))
	screen.promotion_requested.connect(func(hero_id): call_deferred("show_promotion", hero_id))
	screen.back_requested.connect(func(): call_deferred("show_guild"))
	screen_host.add_child(screen)

func show_promotion(hero_id: String) -> void:
	if writer.state != "ready": return
	if not RecruitmentHistory.awaiting(writer.payload).is_empty():
		show_recruitment()
		return
	clear_host(screen_host)
	var screen = catalog.scene("promotion").instantiate()
	if is_instance_valid(debug_panel): screen.host_overlay = debug_panel.overlay
	screen.catalog = catalog
	screen.payload = writer.payload.duplicate(true)
	screen.hero_id = hero_id
	screen.revision = writer.revision()

	screen.canceled.connect(func(): call_deferred("show_roster"))
	screen_host.add_child(screen)

func mount_saved_run(seed_value: int, preserve_loading: bool = false) -> void:
	if writer.state != "ready": return
	if not RecruitmentHistory.awaiting(writer.payload).is_empty():
		show_recruitment()
		return
	var snapshot = RosterService.snapshot(writer.payload, seed_value)
	leave_run(preserve_loading)
	clear_host(screen_host)
	generation += 1
	last_snapshot = snapshot
	run = catalog.scene("expedition").instantiate()
	var mounted_generation = generation
	run.process_mode = Node.PROCESS_MODE_PAUSABLE
	expedition_host.add_child(run)
	run.choice_presented.connect(func(identity, options): call_deferred("show_choice", identity, options, mounted_generation))
	run.promotion_presented.connect(func(identity, hero_id): call_deferred("show_run_promotion", identity, hero_id, mounted_generation))
	run.choice_closed.connect(func(): call_deferred("refresh_modal", mounted_generation))
	run.rescue_presented.connect(func(): call_deferred("show_rescue", mounted_generation))
	run.event_presented.connect(func(): call_deferred("show_event", mounted_generation))
	run.run_finished.connect(func(summary): call_deferred("show_results", summary, mounted_generation))
	run.start(catalog, snapshot, generation)
	set_window_focused(window_focused)
	if is_instance_valid(music):
		music.set_ducked(false)
		music.set_mode(&"expedition")

func _process(_delta: float) -> void:
	if not focus_synced and DisplayServer.get_name() != "headless":
		var win = get_window()
		if win != null and win.has_focus():
			set_window_focused(true)
	if is_instance_valid(run):
		var paused_now: bool = run.phase != "active" or run.pause.is_blocked()
		get_tree().paused = paused_now
		if is_instance_valid(music):
			var want_mode: StringName = &"boss" if (run.boss_actor != null or run.clock.tick >= 32400) else &"expedition"
			music.set_mode(want_mode)
			music.set_ducked(paused_now or is_instance_valid(settings_modal))
	elif is_instance_valid(music):
		music.set_ducked(is_instance_valid(settings_modal))

func show_choice(identity: int, options: Array, expected_generation: int = -1) -> void:
	if expected_generation >= 0 and expected_generation != generation: return
	if not is_instance_valid(run) or run.phase != "active": return
	if identity != run.choices.offer_id or options != run.choices.offer or options.is_empty(): return
	var mounted_identity = ProgressionProjection.choice_identity(run, &"upgrade")
	if modal_host.get_child_count() == 1:
		var current_screen = modal_host.get_child(0)
		if current_screen.get_meta("choice_identity", {}) == mounted_identity:
			current_screen.refresh_context()
			return
	clear_host(modal_host)
	var screen = catalog.scene("level_up").instantiate()
	screen.run = run
	screen.identity = identity
	screen.options = options.duplicate()
	screen.view_identity = mounted_identity.duplicate(true)
	screen.set_meta("choice_identity", mounted_identity)
	var mounted_run = run
	var mounted_generation = generation
	screen.confirmed.connect(func(offer_id, upgrade_id):
		if generation != mounted_generation or not is_instance_valid(mounted_run) or run != mounted_run: return
		if not ProgressionProjection.current(mounted_identity, mounted_run) or offer_id != mounted_identity.offer_id or not mounted_identity.options.has(upgrade_id):
			screen.reject_submission("Choice changed / inspect the current offer.")
			return
		if not mounted_run.choices.confirm(mounted_run, offer_id, upgrade_id): screen.reject_submission("Choice rejected / try the current offer."))
	modal_host.add_child(screen)
	run.combat_audio.present_level(run.generation, identity)
	if is_instance_valid(debug_panel): debug_panel.capture_focus()

func show_run_promotion(identity: int, hero_id: String, expected_generation: int = -1) -> void:
	if expected_generation >= 0 and expected_generation != generation: return
	if not is_instance_valid(run) or run.phase != "active": return
	if run.choices.promotion_token < 0 or identity != run.choices.promotion_id or hero_id != run.choices.promotion_hero: return
	var mounted_identity = ProgressionProjection.choice_identity(run, &"promotion")
	if modal_host.get_child_count() == 1:
		var current_screen = modal_host.get_child(0)
		if current_screen.get_meta("choice_identity", {}) == mounted_identity:
			if current_screen.selected != "": current_screen.select_branch(current_screen.selected)
			return
	clear_host(modal_host)
	var screen = catalog.scene("promotion").instantiate()
	screen.catalog = catalog
	screen.run = run
	screen.hero_id = hero_id
	screen.revision = identity
	screen.set_meta("choice_identity", mounted_identity)
	if is_instance_valid(debug_panel): screen.host_overlay = debug_panel.overlay
	var mounted_run = run
	var mounted_generation = generation
	screen.confirmed.connect(func(id, branch, nonce):
		if generation == mounted_generation and is_instance_valid(mounted_run) and run == mounted_run:
			if not ProgressionProjection.current(mounted_identity, mounted_run) or nonce != mounted_identity.offer_id or id != mounted_identity.member_id or not mounted_identity.options.has(StringName(branch)): return
			var token: int = mounted_run.pause.acquire("promotion", "ascension-reveal")
			if not mounted_run.choices.confirm_promotion(mounted_run, nonce, id, branch):
				mounted_run.pause.release(token, "ascension-reveal")
				screen.submitted = false
				screen.select_branch(branch)
				return
			show_ascension_reveal(id, branch, token, mounted_generation))
	screen.canceled.connect(func():
		if generation == mounted_generation and is_instance_valid(mounted_run) and run == mounted_run and ProgressionProjection.current(mounted_identity, mounted_run):
			mounted_run.choices.cancel_promotion(mounted_run, identity))
	modal_host.add_child(screen)
	if reveal_host.get_child_count() > 0:
		_sync_modal_reveal_occlusion(true)
	if is_instance_valid(debug_panel): debug_panel.capture_focus()

func show_ascension_reveal(hero_id: String, branch: String, pause_token: int, expected_generation: int = -1) -> void:
	if expected_generation >= 0 and expected_generation != generation:
		if is_instance_valid(run) and pause_token >= 0: run.pause.release(pause_token, "ascension-reveal")
		return
	if not is_instance_valid(run) or run.phase != "active":
		if is_instance_valid(run) and pause_token >= 0: run.pause.release(pause_token, "ascension-reveal")
		return
	clear_ascension_reveal()
	var hero_key := StringName(hero_id)
	var branch_key := StringName(branch)
	if not catalog.characters.has(hero_key) or not catalog.professions.has(branch_key):
		if pause_token >= 0: run.pause.release(pause_token, "ascension-reveal")
		return
	reveal_pause_token = pause_token
	var hero_def: CharacterDefinition = catalog.characters[hero_key]
	var reveal := AscensionReveal.new()
	reveal.setup(hero_def, hero_def.base_profession, catalog.professions[branch_key], run)
	if is_instance_valid(debug_panel): reveal.host_overlay = debug_panel.overlay
	var mounted_generation: int = generation
	reveal.finished.connect(func(): clear_ascension_reveal(mounted_generation))
	reveal_host.add_child(reveal)
	_sync_modal_reveal_occlusion(true)
	if is_instance_valid(debug_panel): debug_panel.capture_focus()

func clear_ascension_reveal(expected_generation: int = -1) -> void:
	if expected_generation >= 0 and expected_generation != generation: return
	clear_host(reveal_host)
	if is_instance_valid(run) and reveal_pause_token >= 0:
		run.pause.release(reveal_pause_token, "ascension-reveal")
	reveal_pause_token = -1
	_sync_modal_reveal_occlusion(false)
	if modal_host.get_child_count() > 0 and not (is_instance_valid(debug_panel) and debug_panel.overlay.visible):
		var modal = modal_host.get_child(0)
		if modal.has_method("update_occlusion"): modal.update_occlusion()
		if modal.get("branch_buttons") is Dictionary and not modal.branch_buttons.is_empty():
			modal.branch_buttons.values()[0].grab_focus()

func _sync_modal_reveal_occlusion(occluded: bool) -> void:
	var dev_open: bool = is_instance_valid(debug_panel) and debug_panel.overlay.visible
	for child in modal_host.get_children():
		if child.get("branch_previews") is Dictionary:
			for visual in child.branch_previews.values():
				if visual.has_method("set_occluded"): visual.set_occluded(occluded or dev_open)

func show_event(expected_generation: int = -1) -> void:
	if expected_generation >= 0 and expected_generation != generation: return
	if not is_instance_valid(run) or run.phase != "active" or run.choices.event_token < 0: return
	clear_host(modal_host)
	var screen = catalog.scene("event_choice").instantiate()
	screen.run = run
	screen.offer = run.events.current.duplicate(true)
	screen.confirmed.connect(func(identity, choice):
		if is_instance_valid(run): run.choices.resolve_event(run, identity, choice))
	modal_host.add_child(screen)
	if is_instance_valid(debug_panel): debug_panel.capture_focus()

func show_rescue(expected_generation: int = -1) -> void:
	if expected_generation >= 0 and expected_generation != generation: return
	if not is_instance_valid(run) or run.phase != "active" or run.rescue.state != "offered": return
	clear_host(modal_host)
	var screen = catalog.scene("rescue_prompt").instantiate()
	screen.owned = run.rescue.owned_at_start
	screen.resolved.connect(func(accepted):
		if is_instance_valid(run): run.choices.resolve_rescue(run, accepted))
	modal_host.add_child(screen)
	if is_instance_valid(debug_panel): debug_panel.capture_focus()

func refresh_modal(expected_generation: int = -1) -> void:
	if expected_generation >= 0 and expected_generation != generation: return
	if not is_instance_valid(run) or run.phase != "active": return
	if run.choices.promotion_token >= 0:
		show_run_promotion(run.choices.promotion_id, run.choices.promotion_hero, expected_generation)
		return
	if not run.choices.offer.is_empty():
		show_choice(run.choices.offer_id, run.choices.offer.duplicate())
		return
	if run.choices.event_token >= 0:
		show_event(expected_generation)
		return
	if run.rescue.state == "offered":
		show_rescue(expected_generation)
		return
	clear_host(modal_host)
	if run.manual_token < 0: return
	var screen = catalog.scene("pause_menu").instantiate()
	screen.run = run
	screen.resume_requested.connect(func():
		run.toggle_manual_pause()
		call_deferred("refresh_modal"))
	if screen.has_signal("settings_requested"):
		screen.settings_requested.connect(func(): open_settings(func():
			if is_instance_valid(screen) and screen.is_inside_tree():
				screen.visible = true
				screen.focus_primary()))
	screen.abandon_requested.connect(func(): run.finish("abandonment"))
	screen.quit_requested.connect(quit_game)
	modal_host.add_child(screen)
	if is_instance_valid(debug_panel): debug_panel.capture_focus()

func open_settings(on_closed: Callable = Callable()) -> void:
	if is_instance_valid(settings_modal): return
	var hidden_modals: Array[Control] = []
	for child in modal_host.get_children():
		if child is Control and child.visible:
			child.visible = false
			hidden_modals.append(child)
	var modal := SettingsModal.new()
	settings_modal = modal
	modal.settings_changed.connect(func():
		if is_instance_valid(music): music._sync_playback())
	modal.closed.connect(func():
		if is_instance_valid(modal):
			modal.queue_free()
		settings_modal = null
		for prev in hidden_modals:
			if is_instance_valid(prev): prev.visible = true
		if on_closed.is_valid():
			on_closed.call())
	modal_host.add_child(modal)
	if is_instance_valid(debug_panel): debug_panel.capture_focus()

func show_results(summary: Dictionary, expected_generation: int = -1) -> void:
	if expected_generation >= 0 and expected_generation != generation: return
	if settled_generations.has(generation): return
	settled_generations[generation] = true
	leave_run()
	var result = summary.duplicate(true)
	result["record_flags"] = RunRecords.record_run(result)
	result["rewards"] = PermanentProgression.preview(result.outcome, result.ticks, result.get("rescue", {}))
	var candidate = PermanentProgression.settle(writer.payload, result)
	result["starting_changed"] = false
	if not candidate.is_empty():
		var next_snapshot = RosterService.snapshot(candidate, int(result.seed))
		result["starting_changed"] = next_snapshot.members != last_snapshot.members or next_snapshot.sera_owned != last_snapshot.sera_owned
	commit_action(candidate, PermanentProgression.settlement_receipt(result), func(): display_results(result))

func display_results(summary: Dictionary) -> void:
	clear_host(screen_host)
	var screen = catalog.scene("run_results").instantiate()
	screen.catalog = catalog
	screen.summary = summary
	screen.retry_requested.connect(func(): request_run(RunStartSnapshot.new(last_snapshot.seed_value, last_snapshot.hero_id)))
	screen.new_requested.connect(func(): request_run(RunStartSnapshot.new(randi_range(0, 2147483647), last_snapshot.hero_id)))
	screen.selection_requested.connect(func(): call_deferred("show_guild"))
	screen_host.add_child(screen)
	if is_instance_valid(music):
		music.set_ducked(false)
		music.set_mode(&"guild")

func commit_action(candidate: Dictionary, result: Dictionary, continuation: Callable) -> void:
	save_continuation = continuation
	if writer.mutate(candidate, writer.revision(), writer.operation_id(), result):
		continuation.call()
	else: show_save_error()

func show_save_error() -> void:
	leave_run()
	clear_host(screen_host)
	var screen = load("res://scenes/ui/save_error.tscn").instantiate()
	screen.writer = writer
	screen.retry_requested.connect(func():
		var ok = writer.retry() if not writer.pending_bytes.is_empty() else writer.open()
		if ok: save_continuation.call()
		else: show_save_error())
	screen.recovery_requested.connect(func(fresh):
		if ProfileLoader.recover(writer, true, fresh): save_continuation.call()
		else: show_save_error())
	screen.stale_lock_requested.connect(func():
		writer.error = writer.lock.recover_stale(writer.store.root, true)
		if writer.error == "" and writer.open(): save_continuation.call()
		else: show_save_error())
	screen.close_requested.connect(quit_game)
	screen_host.add_child(screen)

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(loading_page) or is_instance_valid(settings_modal): return
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_START and is_instance_valid(run) and run.phase == "active":
			if run.choices.offer.is_empty() and run.choices.event_token < 0 and run.choices.promotion_token < 0 and run.rescue.state != "offered":
				run.toggle_manual_pause()
				call_deferred("refresh_modal")
				get_viewport().set_input_as_handled()
		elif event.button_index == JOY_BUTTON_BACK and is_instance_valid(run) and run.phase == "active" and not run.pause.is_blocked():
			_open_corruption_summary()
			get_viewport().set_input_as_handled()

func _open_corruption_summary() -> void:
	if not is_instance_valid(run) or run.phase != "active" or run.pause.is_blocked(): return
	var token = run.pause.acquire("summary", "abyss-summary")
	clear_host(modal_host)
	var screen = catalog.scene("corruption_summary").instantiate()
	screen.run = run
	screen.closed.connect(func(): run.pause.release(token, "abyss-summary"); refresh_modal())
	modal_host.add_child(screen)

func _unhandled_key_input(event: InputEvent) -> void:
	if is_instance_valid(loading_page) or is_instance_valid(settings_modal): return
	if reveal_host.get_child_count() > 0 and not (is_instance_valid(debug_panel) and debug_panel.overlay.visible):
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			var active_reveal = reveal_host.get_child(0)
			if active_reveal.has_method("dismiss"): active_reveal.dismiss()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C:
		if is_instance_valid(run) and run.phase == "active" and not run.pause.is_blocked():
			_open_corruption_summary()
			get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if is_instance_valid(run) and run.phase == "active":
			if run.choices.promotion_token >= 0:
				run.choices.cancel_promotion(run, run.choices.promotion_id)
				get_viewport().set_input_as_handled()
				return
			if run.choices.event_token >= 0: return # Event UI owns Escape and its input guard.
			if run.rescue.state == "offered":
				run.choices.resolve_rescue(run, false)
			elif run.choices.offer.is_empty():
				run.toggle_manual_pause()
				call_deferred("refresh_modal")
			get_viewport().set_input_as_handled()

func settle_before_close() -> void:
	# Terminal routing is deferred; a window-close event can arrive before it.
	if is_instance_valid(run) and run.phase == "results" and not settled_generations.has(generation):
		show_results(run.summary, generation)

func quit_game() -> void:
	cancel_launch()
	settle_before_close()
	if not writer.pending_bytes.is_empty():
		var dialog = ConfirmationDialog.new()
		dialog.dialog_text = "Saving failed. Closing may lose this pending progress. Close anyway?"
		dialog.confirmed.connect(func(): writer.close(); get_tree().quit())
		dialog.canceled.connect(func(): dialog.queue_free())
		add_child(dialog)
		dialog.popup_centered()
		return
	if is_instance_valid(run) and run.phase == "active": run.finish("abandonment")
	get_tree().paused = false
	writer.close()
	get_tree().quit()

func _exit_tree() -> void:
	var win = get_window()
	if win != null:
		if win.focus_entered.is_connected(_on_window_focus_entered):
			win.focus_entered.disconnect(_on_window_focus_entered)
		if win.focus_exited.is_connected(_on_window_focus_exited):
			win.focus_exited.disconnect(_on_window_focus_exited)
	if is_instance_valid(debug_panel): debug_panel.shutdown()
	if is_instance_valid(music): music.shutdown()
	writer.close()

func set_window_focused(focused: bool) -> void:
	focus_synced = true
	window_focused = focused
	if is_instance_valid(music): music.set_focused(focused)
	if not is_instance_valid(run) or run.phase != "active":
		focus_token = -1
		return
	if not focused and focus_token < 0:
		focus_token = run.pause.acquire("focus", "app-focus")
	elif focused and focus_token >= 0:
		run.pause.release(focus_token, "app-focus")
		focus_token = -1

func _on_window_focus_entered() -> void:
	set_window_focused(true)

func _on_window_focus_exited() -> void:
	set_window_focused(false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		set_window_focused(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		set_window_focused(true)
	if what == NOTIFICATION_WM_CLOSE_REQUEST: quit_game()
