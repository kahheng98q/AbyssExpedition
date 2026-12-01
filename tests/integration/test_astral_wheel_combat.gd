extends RefCounted

func _step_ticks(run, count: int, accept_choices: bool = true) -> void:
	for _i in range(count):
		if run.phase != "active": break
		if accept_choices and not run.choices.offer.is_empty():
			run.choices.confirm(run, run.choices.offer_id, run.choices.offer[0])
		run.simulation.advance(run, Vector2.ZERO)

func run(t) -> void:
	var content := ContentCatalog.new()
	t.root.add_child(content)
	t.check(content.load_all(), "content loads for Astral Wheel combat integration")
	# 1. Start an expedition with all 7 owned heroes and verify owned roster flows into wheel.
	var all_heroes := ["aren", "brann", "lia", "milo", "neris", "nyra", "sera"]
	var run = content.scene("expedition").instantiate()
	run.set_physics_process(false)
	t.root.add_child(run)
	run.start(content, RunStartSnapshot.new(303, &"aren", [], true, all_heroes), 1)
	t.check(run.astral_wheel != null and run.astral_wheel.owned_heroes.size() == 7, "Astral Wheel receives all 7 owned heroes")
	t.check(run.get_node("HUD/CombatHUD").astral_hud != null, "CombatHUD mounts AstralWheelHUD")
	# 2. Spawn enemies around hero and verify kill charge -> automatic spin -> lock Left -> Right -> Center.
	for i in range(6):
		var angle := TAU * float(i) / 6.0
		run.spawn_enemy(&"saltbound_thrall", run.hero.position + Vector2.from_angle(angle) * 65.0)
	var lock_order: Array[int] = []
	run.astral_wheel.reel_locked.connect(func(idx: int, _mod: bool): lock_order.append(idx))
	run.astral_wheel.force_spin(run)
	t.check(run.astral_wheel.state == "spinning", "force_spin enters spinning state")
	# Verify pause freezes wheel completely.
	var token: int = run.pause.acquire("manual", "test_pause")
	var tick_before: int = run.clock.tick
	var state_before: String = run.astral_wheel.state
	_step_ticks(run, 60, false)
	t.check(run.clock.tick == tick_before and run.astral_wheel.state == state_before, "pause completely freezes Astral Wheel")
	run.pause.release(token, "test_pause")
	_step_ticks(run, 180)
	t.check(lock_order.size() >= 3 and lock_order[0] == 0 and lock_order[1] == 2 and lock_order[2] == 1, "reels lock in Crisis Core Left -> Right -> Center order")
	t.check(run.astral_wheel.spins_completed >= 1, "completed spin increments spins_completed")
	# 3. Test all 7 Hero Limit Breaks + Hero Relic drops & collection + Supply Orb upgrade on repeat!
	for hid in [&"aren", &"lia", &"milo", &"sera", &"brann", &"nyra", &"neris"]:
		# Ensure enemies exist for bursts.
		if run.enemies.size() < 4:
			for i in range(4):
				run.spawn_enemy(&"saltbound_thrall", run.hero.position + Vector2.from_angle(TAU * i / 4.0) * 68.0)
		var limits_before: int = run.astral_wheel.limits_triggered
		run.astral_wheel.force_limit_break(run, hid)
		var saw_modulating := false
		for _s in range(220):
			if not run.choices.offer.is_empty():
				run.choices.confirm(run, run.choices.offer_id, run.choices.offer[0])
			if run.astral_wheel.state == "modulating": saw_modulating = true
			run.simulation.advance(run, Vector2.ZERO)
			if run.astral_wheel.limits_triggered > limits_before: break
		t.check(saw_modulating, String(hid) + " Limit Break passes through Modulating Phase")
		t.check(run.astral_wheel.limits_triggered == limits_before + 1, String(hid) + " Limit Break resolves")
		# Find dropped relic and move hero onto it to collect.
		var found_relic: AstralPickup = null
		for child in run.pickups.get_children():
			if child is AstralPickup and not child.collected and child.kind == &"relic" and child.hero_id == hid:
				found_relic = child
				break
		t.check(found_relic != null, String(hid) + " Limit Break drops Hero Relic pickup")
		if found_relic != null:
			t.check(found_relic.position.x >= 28.0 and found_relic.position.x <= 932.0 and found_relic.position.y >= 28.0 and found_relic.position.y <= 512.0, "relic spawns inside stage bounds")
			found_relic.position = run.hero.position
			_step_ticks(run, 2)
			t.check(run.astral_wheel.relics.has(hid), String(hid) + " Hero Relic equips when collected")
	t.check(run.astral_wheel.relics.size() == 7, "all 7 Hero Relics collected and stacked")
	var mods: Dictionary = run.astral_wheel.stat_modifiers(run.clock.tick)
	t.check(mods.damage_mult > 1.14 and mods.speed_mult > 1.11 and mods.frequency_mult > 1.30 and mods.flat_defense >= 4.0 and mods.grant_frost and mods.xp_mult > 1.14, "all 7 Hero Relic passive bonuses combine cleanly")
	# 4. Repeat Limit Break for an already-held relic drops a Supply Orb (Elixir or Magnet).
	run.hero.health.current = run.hero.health.maximum * 0.5
	var coins_before: int = run.coins
	run.astral_wheel.force_limit_break(run, &"aren")
	_step_ticks(run, 180)
	var supply: AstralPickup = null
	for child in run.pickups.get_children():
		if child is AstralPickup and not child.collected and child.kind in [&"elixir", &"magnet"]:
			supply = child
			break
	t.check(supply != null, "repeat Limit Break upgrades reward into Supply Orb")
	if supply != null:
		supply.position = run.hero.position
		_step_ticks(run, 2)
		if supply.kind == &"elixir":
			t.check(run.coins >= coins_before + 10, "Elixir Orb grants bonus coins and heal")
	# 5. Test 777 Jackpot invincibility blocks incoming hero damage & drops Magnet Orb.
	run.astral_wheel.force_jackpot(run)
	_step_ticks(run, 150)
	t.check(bool(run.astral_wheel.stat_modifiers(run.clock.tick).invincible), "777 Jackpot activates hero invincibility")
	var hp_before: float = run.hero.health.current
	run.hero.health.invulnerable_until = -1
	run.queue_hit(run.hero, 50.0, Vector2.RIGHT, 0.0, false, false)
	_step_ticks(run, 2)
	t.check(is_equal_approx(run.hero.health.current, hp_before), "777 invincibility blocks hostile damage")
	# 6. Test Abyssal Overdrive mode.
	run.astral_wheel.force_abyssal_spin(run)
	t.check(run.astral_wheel.abyssal_mode, "Abyssal Overdrive activates violet spin state")
	# 7. Test RunSummary includes Astral Wheel metrics.
	var frozen := RunSummary.freeze(run, "victory")
	t.check(int(frozen.get("astral_spins", 0)) >= 8 and int(frozen.get("astral_limits", 0)) >= 8 and frozen.get("astral_relics", []).size() == 7, "RunSummary captures Astral Wheel stats")
	run.queue_free()
	await t.process_frame
	# 8. Test F9 Debug Panel Astral Wheel controls inside real App sandbox.
	var app = load("res://scenes/app/app.tscn").instantiate()
	app.writer = SaveCoordinator.new("user://tests/astral-debug-%d/" % Time.get_ticks_usec())
	t.root.add_child(app)
	app.mount_run(RunStartSnapshot.new(404, &"aren"))
	app.run.set_physics_process(false)
	var panel = app.debug_panel
	t.check(panel.open_panel(), "F9 panel opens in debug")
	t.check(panel.service.execute("wheel_spin", {}).ok, "debug wheel_spin succeeds")
	t.check(panel.service.execute("wheel_limit", {"character_id": "nyra"}).ok, "debug wheel_limit succeeds")
	t.check(panel.service.execute("wheel_jackpot", {}).ok, "debug wheel_jackpot succeeds")
	t.check(panel.service.execute("wheel_relic", {"character_id": "sera"}).ok, "debug wheel_relic succeeds")
	t.check(panel.service.execute("wheel_abyssal", {}).ok, "debug wheel_abyssal succeeds")
	panel.service.execute("end_sandbox", {})
	app.queue_free()
	content.free()
	await t.process_frame
