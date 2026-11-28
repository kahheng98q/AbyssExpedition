extends SceneTree
var assertions = 0
var failures = 0
var captures: String
var timing_samples: Array = []
var speed_controller = preload("res://scripts/debug/battle_speed_controller.gd").new()
var errors = preload("res://tests/error_capture.gd").new()

func _initialize() -> void:
	ProfileStore.test_mode = true
	OS.add_logger(errors)
	call_deferred("run_check")

func check(value: bool, message: String) -> void:
	assertions += 1
	if not value: failures += 1; printerr("FAIL: " + message)

func settle() -> void:
	var deadline = Time.get_ticks_msec()+310
	while Time.get_ticks_msec()<deadline: await process_frame

func capture(name_value: String) -> void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(captures.path_join(name_value+".png"))==OK,"capture "+name_value)

func click(control: Control) -> void:
	for down in [true,false]:
		var e = InputEventMouseButton.new()
		e.position = control.get_global_rect().get_center()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		root.push_input(e,true)
	await process_frame
	await process_frame

func key(code: int) -> void:
	for down in [true,false]:
		var e = InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e,true)
	await process_frame
	await process_frame

func luminance(color: Color) -> float:
	var channels = [color.r, color.g, color.b]
	for i in 3: channels[i] = channels[i] / 12.92 if channels[i] <= 0.04045 else pow((channels[i] + 0.055) / 1.055, 2.4)
	return channels[0] * 0.2126 + channels[1] * 0.7152 + channels[2] * 0.0722

func contrast(a: Color, b: Color) -> float:
	var x = luminance(a)
	var y = luminance(b)
	return (maxf(x, y) + 0.05) / (minf(x, y) + 0.05)

func inspect_details(page, run, dimensions: Vector2i) -> void:
	var before: int = run.clock.tick
	var offer = run.choices.offer.duplicate()
	var tokens = run.pause.snapshot()
	await click(page.detail_buttons[0])
	check(page.details_open and run.pause.snapshot() == tokens, "mouse details keeps original pause")
	check(page.detail_members.get_child_count() == run.party.size(), "all deployed member details reachable")
	if run.party.size() > 1:
		await click(page.detail_members.get_child(1))
		check(page.detail_member == 1 and page.detail_body.text.contains(run.party[1].definition.display_name), "mouse inspects companion conditions")
	await capture("after-details-%d-%d" % [dimensions.x, dimensions.y])
	check(Rect2(0, 0, 640, 332).encloses(page.detail_panel.get_global_rect()), "detail controls inside ribbon reserve")
	await key(KEY_1)
	check(page.details_open and run.choices.offer == offer and run.clock.tick == before, "detail blocks choice shortcuts/world time")
	await click(page.detail_close)
	check(not page.details_open and page.detail_buttons[0].has_focus(), "mouse close restores detail-button focus")
	page.cards[1].grab_focus()
	await key(KEY_I)
	check(page.details_open and page.detail_index == 1, "keyboard inspects focused second card")
	await key(KEY_ESCAPE)
	check(not page.details_open and page.cards[1].has_focus(), "keyboard close returns to initiating card")
	var started = Time.get_ticks_usec()
	var motion = InputEventMouseMotion.new()
	motion.position = page.cards[2].get_global_rect().get_center()
	root.push_input(motion, true)
	await process_frame
	check(page.cards[2].has_focus() and Time.get_ticks_usec() - started <= 100000, "hover/focus agree within 100ms")
	for card in page.cards:
		check(card.primary_lines.size() <= 3, "at most three primary effect lines")
		for line in card.primary_lines:
			check(card.get_theme_default_font().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x <= card.size.x - 16, "contextual primary line fits " + line)
		var reveal = int(card.get_meta("reveal_end_usec", 0)) - int(card.get_meta("reveal_start_usec", 0))
		timing_samples.append({"window": str(dimensions), "slot": card.slot, "reveal_usec": reveal})
		check(reveal >= 180000 and reveal <= 270000, "actual 180ms reading-time reveal completes within 270ms")
		check(not card.get_global_rect().intersects(Rect2(588, 45, 44, 27)), "card clears DEV corner")
	check(contrast(ProgressionStyle.TEXT, Color("20303b")) >= 4.5 and contrast(ProgressionStyle.MUTED, Color("20303b")) >= 4.5, "card text contrast at least 4.5:1")
	check(contrast(Color("66848f"), Color("20303b")) >= 3.0 and contrast(ProgressionStyle.TEXT, Color("20303b")) >= 3, "shape/focus boundary contrast at least 3:1")

func app_for(hero: String, mixed: bool = false):
	var app = load("res://scenes/app/app.tscn").instantiate()
	app.writer = SaveCoordinator.new("user://tests/progression-polish-graphics-%d/" % Time.get_ticks_usec())
	root.add_child(app)
	var p = app.writer.payload.duplicate(true)
	p.active = hero
	if mixed: p.companions = ["lia", "milo"]
	check(app.writer.mutate(p,app.writer.revision(),app.writer.operation_id()),"isolated fixture selection")
	app.mount_saved_run(101)
	app.run.set_physics_process(false)
	app.set_window_focused(true)
	return app

func run_check() -> void:
	var args = OS.get_cmdline_user_args()
	if args.size()!=2 or args[0]!="--captures" or DisplayServer.get_name()=="headless": quit(2); return
	captures = args[1]
	root.content_scale_size = Vector2i(640,360)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER
	for dimensions in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(1371,777),Vector2i(1371,813)]:
		DisplayServer.window_set_size(dimensions)
		var app = app_for("aren", true)
		var r = app.run
		for slot in 3:
			r.progression.collect_xp(slot+1,r.progression.level*100-r.progression.xp)
			r.choices.present(r)
			await settle()
			var page = app.modal_host.get_child(0)
			check(page.cards.size()==3 and page.panel.size.x<=640 and page.panel.size.y<=360,"three complete cards within viewport")
			for card in page.cards:
				check(Rect2(0,0,640,360).encloses(card.get_global_rect()),"card fully visible")
				for line in ProgressionStyle.effect_lines(card.definition,card.melee):
					check(card.get_theme_default_font().get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x<=card.size.x-16,"effect line fits card "+line)
			if slot==0:
				await capture("after-level-%d-%d" % [dimensions.x, dimensions.y])
				await inspect_details(page, r, dimensions)
			var before: int = r.clock.tick
			var offered = r.choices.offer[slot]
			var rank = r.progression.stacks.get(offered,0)
			if OS.has_feature("debug"):
				check(speed_controller.set_speed([1, 2, 4][slot]), "production speed control accepts setting")
				check(Engine.physics_ticks_per_second == 60 * [1, 2, 4][slot], "production speed also sets physics tick rate")
			await process_frame
			check(paused and r.clock.tick==before,"selection paused at speed "+str(Engine.time_scale))
			if slot==0: await click(page.cards[slot])
			elif slot==1:
				page.cards[0].grab_focus()
				await key(KEY_RIGHT)
				check(page.cards[1].has_focus(),"right arrow moves to second card")
				await key(KEY_ENTER)
			else: await key(KEY_3)
			check(r.progression.stacks.get(offered,0)==rank+1 and r.choices.offer.is_empty(),"mouse/arrows/number applies requested card exactly once")
			speed_controller.reset()
		await settle()
		await capture("after-upgrade-feedback-%d-%d" % [dimensions.x, dimensions.y])
		# Catalog-wide controlled card samples, using the actual reusable UI.
		var ids = r.catalog.upgrades.keys()
		ids.sort()
		for group in 4:
			app.clear_host(app.modal_host)
			var sample = r.catalog.scene("level_up").instantiate()
			sample.run=r
			sample.identity=-1
			sample.options=ids.slice(group*3,group*3+3)
			app.modal_host.add_child(sample)
			await settle()
			for card in sample.cards:
				for line in ProgressionStyle.effect_lines(card.definition,true):
					check(card.get_theme_default_font().get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x<=card.size.x-16,"all catalog text fits "+line)
			await capture("catalog-%d-%d-%d" % [group, dimensions.x, dimensions.y])
		app.free()
		paused=false
		for hero in ["aren","lia","milo"]:
			for branch_index in 2:
				app = app_for(hero)
				r = app.run
				r.progression.level=15
				r.choices.present(r)
				await settle()
				var page=app.modal_host.get_child(0)
				var branches=r.hero.profession.promotion_ids
				var branch=branches[branch_index]
				await key(KEY_1+branch_index)
				await settle()
				check(page.selected==String(branch) and not page.confirm_button.disabled,"number previews branch without auto-confirm")
				check(page.confirm_button.get_global_rect().end.y<340,"confirm visible without scrolling")
				check(page.column.get_combined_minimum_size().y<=294,"whole promotion fits scrolling region")
				await capture("after-promotion-%s-%d-%d" % [branch, dimensions.x, dimensions.y])
				await click(page.confirm_button)
				check(r.hero.profession.id==branch and not r.pause.is_blocked(),"branch applies and choice pause releases "+String(branch))
				await settle()
				await capture("after-ascended-%s-%d-%d" % [branch, dimensions.x, dimensions.y])
				app.free()
				paused=false
				await process_frame
	await settle()
	for error in errors.snapshot(): check(false,error)
	OS.remove_logger(errors)
	var timing_file = FileAccess.open(captures.path_join("progression-timings.json"), FileAccess.WRITE)
	timing_file.store_string(JSON.stringify(timing_samples, "\t"))
	timing_file.close()
	print("PROGRESSION POLISH GRAPHICAL: %d assertions; %d failures; controlled input, four sizes, six branches" % [assertions,failures])
	quit(0 if failures==0 else 1)
