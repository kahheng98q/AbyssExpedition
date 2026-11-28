extends SceneTree
# Bounded presentation diagnostic, not the full active-simulation reference gate.
var errors = preload("res://tests/error_capture.gd").new()
var output: String

func _initialize() -> void:
	ProfileStore.test_mode = true
	OS.add_logger(errors)
	call_deferred("measure")

func sample(mode: String, run) -> Dictionary:
	var frames: Array[float] = []
	var processes: Array[float] = []
	# Let one-second engine monitors retire the previous phase/PNG save cost.
	var warm_until = Time.get_ticks_usec() + 2000000
	while Time.get_ticks_usec() < warm_until:
		await process_frame
		await RenderingServer.frame_post_draw
	var previous: int = Time.get_ticks_usec()
	for i in 150:
		await process_frame
		await RenderingServer.frame_post_draw
		var now = Time.get_ticks_usec()
		if i>=30:
			frames.append((now-previous)/1000.0)
			processes.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.0)
		previous=now
	frames.sort()
	processes.sort()
	var image = root.get_texture().get_image()
	var saved = image.save_png(output.path_join("dense-"+mode+".png"))
	return {"mode":mode,"samples":frames.size(),"wall_frame_median_ms":frames[60],"wall_frame_p95_ms":frames[113],"process_p95_ms":processes[113],"enemy_count":run.enemies.size(),"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"image_saved":saved==OK,"effects":run.get_node("CombatWorld/CombatFeedback").progression_records.size()}

func measure() -> void:
	var args=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0]!="--output" or DisplayServer.get_name()=="headless": quit(2); return
	output=args[1]
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	DisplayServer.window_set_size(Vector2i(1280,720))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var profile=ProfileData.fresh()
	profile.companions=["lia","milo"]
	var f=preload("res://tests/fixtures/run_fixture.gd").create_party(self,profile,101)
	var r=f.run
	r.combat_audio.enabled=false
	for i in 300:
		var point=r.hero.position+Vector2((i%25-12)*21,(i/25-6)*20)
		r.spawn_enemy(&"saltbound_thrall",point)
	for id in r.catalog.upgrades: UpgradeEffects.apply(r.catalog.upgrades[id],r.hero,r.progression)
	r.clock.tick=8
	for member in r.party: member.attack_until=20
	var feedback=r.get_node("CombatWorld/CombatFeedback")
	var rack=r.get_node("HUD/CombatHUD").build_rack
	var results=[]
	results.append(await sample("quiet",r))
	feedback.on_progression(&"upgrade",&"frost_mark",0)
	rack.on_applied(&"upgrade",&"frost_mark",0)
	results.append(await sample("upgrade",r))
	for member in r.party: feedback.on_progression(&"promotion",&"swordmaster",member.actor_id)
	results.append(await sample("promotion",r))
	var evidence={"engine":Engine.get_version_info().string,"seed":101,"renderer":RenderingServer.get_video_adapter_name(),"vsync":"disabled requested","workload":"300 stationary enemies, 3 actors, all upgrade types, real renderer; simulation stopped; synthetic feedback held at born tick", "reference_acceptance":false,"results":results,"errors":errors.snapshot()}
	var file=FileAccess.open(output.path_join("presentation-cost.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(evidence,"\t"))
	file.close()
	print("PRESENTATION DIAGNOSTIC: "+JSON.stringify(results))
	var failed=not errors.snapshot().is_empty() or results.any(func(row): return not row.image_saved or row.effects>3 or row.enemy_count!=300)
	preload("res://tests/fixtures/run_fixture.gd").dispose(f)
	await process_frame
	OS.remove_logger(errors)
	quit(1 if failed else 0)
