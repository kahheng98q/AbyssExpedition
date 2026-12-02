extends RefCounted

const RunFixture = preload("res://tests/fixtures/run_fixture.gd")

func run(t) -> void:
	var fixture: Dictionary = RunFixture.create(t, &"aren", 101)
	var catalog: ContentCatalog = fixture.catalog
	var run = fixture.run
	run.hero.health.debug_invincible = true

	# --- 1. DashExecutor 6-tick input buffer in live simulation ---
	run.simulation.advance(run, Vector2.RIGHT, true)
	t.check(run.dash.total_dashes == 1, "initial Space dash executes on tick 0")
	var ready_tick: int = run.dash.cooldown_until
	# Advance to 4 ticks before ready and press dash early (within 6-tick buffer).
	while run.clock.tick < ready_tick - 4:
		run.simulation.advance(run, Vector2.RIGHT, false)
	run.simulation.advance(run, Vector2.DOWN, true) # buffered!
	t.check(run.dash.total_dashes == 1 and run.dash.has_buffered(run.clock.tick), "early dash press buffers cleanly")
	while run.clock.tick <= ready_tick:
		run.simulation.advance(run, Vector2.ZERO, false)
	t.check(run.dash.total_dashes == 2 and run.dash.dash_direction.is_equal_approx(Vector2.DOWN), "buffered dash auto-fires on exact ready tick preserving buffered direction")

	# --- 2. Read-only RunTelemetry source attribution across weapon, dash, skill, limit, burn ---
	var foe1 = run.spawn_enemy(&"saltbound_thrall", run.hero.position + Vector2(28, 0))
	var foe2 = run.spawn_enemy(&"shellbound_husk", run.hero.position + Vector2(40, 0))
	run.queue_hit(foe1, 12.0, Vector2.RIGHT, 0.0, false, false, &"arc")
	run.queue_hit(foe2, 15.0, Vector2.RIGHT, 0.0, false, false, &"heavy", &"dash")
	run.queue_hit(foe2, 18.0, Vector2.RIGHT, 0.0, false, false, &"homing", &"storm_chain")
	run.queue_hit(foe2, 22.0, Vector2.RIGHT, 0.0, false, false, &"heavy", &"astral_limit")
	run.queue_hit(foe2, 8.0, Vector2.ZERO, 0.0, false, false, &"burn", &"burn")
	run.damage.resolve_tick_hits(run, run.clock.tick)
	var tsnap: Dictionary = run.telemetry.snapshot()
	t.check(float(tsnap.sources.get("primary", 0.0)) > 0.0, "RunTelemetry attributes primary weapon damage")
	t.check(float(tsnap.sources.get("dash", 0.0)) > 0.0, "RunTelemetry attributes Combat Dash damage")
	t.check(float(tsnap.sources.get("storm_chain", 0.0)) > 0.0, "RunTelemetry attributes Active Skill damage")
	t.check(float(tsnap.sources.get("astral_limit", 0.0)) > 0.0, "RunTelemetry attributes Astral Limit Break damage")
	t.check(float(tsnap.sources.get("burn", 0.0)) > 0.0, "RunTelemetry attributes Ember Burn damage")

	# --- 3. CombatOverlayHUD off-screen pointer clamping & milestone banner ---
	var hud = run.get_node("HUD/CombatHUD")
	var overlay = hud.overlay_hud
	t.check(overlay != null, "CombatHUD mounts CombatOverlayHUD")
	# Place a boss and an AstralPickup far off-screen.
	var boss = run.spawn_enemy(&"saltbound_thrall", Vector2(920, 510), -1, true)
	var pickup = catalog.scene("astral_pickup").instantiate()
	pickup.run = run
	pickup.hero_id = &"aren"
	pickup.kind = &"relic"
	pickup.title = "Knight's Crest"
	pickup.summary = "ATK +10%"
	pickup.accent = Color("f3dc9e")
	pickup.born_tick = run.clock.tick
	pickup.position = Vector2(30, 500)
	run.pickups.add_child(pickup)
	run.camera.position = Vector2(480, 200)
	var ptrs: Array = overlay.compute_pointers()
	t.check(ptrs.size() >= 2, "CombatOverlayHUD generates off-screen pointers for boss and relic")
	for p in ptrs:
		t.check(Rect2(0, 0, 640, 360).has_point(p.pos), "pointer stays strictly inside 640x360 viewport")
	run.corruption.add(30)
	run.state_changed.emit()
	t.check(overlay.banner_text.contains("25") or overlay.banner_text.contains("HIEROPHANT"), "CombatOverlayHUD triggers milestone banner on boss/corruption")
	if is_instance_valid(boss): boss.queue_free()

	# --- 4. Pause Menu live build inspector & SettingsModal integration ---
	run.progression.grant_skill(&"storm_chain", 5)
	run.progression.grant_skill(&"storm_chain", 5)
	var pause_screen = catalog.scene("pause_menu").instantiate()
	pause_screen.run = run
	t.root.add_child(pause_screen)
	await t.process_frame
	var pause_labels := pause_screen.find_children("*", "Label", true, false)
	var has_skill_text := pause_labels.any(func(lbl): return lbl.text.contains("Storm Chain") and lbl.text.contains("R2"))
	var has_settings_btn := pause_screen.find_children("*", "Button", true, false).any(func(b): return b.text.begins_with("Settings"))
	t.check(has_skill_text, "Pause Menu displays equipped Active Skill and rank")
	t.check(has_settings_btn, "Pause Menu exposes Settings button")
	pause_screen.queue_free()

	# --- 5. RunSummary & RunResults rich breakdown + minimal fallback ---
	var rich_summary := RunSummary.freeze(run, "victory")
	t.check(rich_summary.has("telemetry") and rich_summary.has("equipped_skills") and rich_summary.has("profession_id"), "RunSummary includes additive telemetry & skill fields")
	var results_screen = catalog.scene("run_results").instantiate()
	results_screen.catalog = catalog
	results_screen.summary = rich_summary
	t.root.add_child(results_screen)
	await t.process_frame
	var res_labels := results_screen.find_children("*", "Label", true, false)
	t.check(res_labels.any(func(lbl): return lbl.text.contains("DAMAGE BREAKDOWN")), "RunResults renders Damage Breakdown section")
	t.check(res_labels.any(func(lbl): return lbl.text.contains("Storm Chain")), "RunResults lists Storm Chain in breakdown/skills")
	results_screen.queue_free()

	# --- 6. AppRouter gamepad bindings, SettingsModal & Hero Select Randomize ---
	var app = load("res://scenes/app/app.tscn").instantiate()
	app.writer = SaveCoordinator.new("user://tests/ux-app-%d/" % Time.get_ticks_usec())
	t.root.add_child(app)
	await t.process_frame
	t.check(is_instance_valid(app.music), "AppRouter mounts persistent MusicDirector")
	var dash_events := InputMap.action_get_events("combat_dash")
	t.check(dash_events.any(func(ev): return ev is InputEventJoypadButton), "combat_dash includes gamepad button binding")
	app.open_settings()
	await t.process_frame
	t.check(is_instance_valid(app.settings_modal), "AppRouter opens SettingsModal cleanly")
	app.settings_modal.closed.emit()
	await t.process_frame
	t.check(app.settings_modal == null, "SettingsModal closes cleanly")

	app.show_selection()
	await t.process_frame
	var sel = app.screen_host.get_child(0)
	var before_seed: String = sel.seed_edit.text
	sel._randomize_seed()
	t.check(SeedStreams.valid_seed(sel.seed_edit.text) and sel.dash_label.text.contains("Space Dash"), "Hero Selection exposes dash info and 1-click valid seed randomization")
	t.check(sel.seed_edit.text != before_seed or sel.error_label.text.contains("New seed ready"), "Randomize updates seed status message")
	app.queue_free()
	RunFixture.dispose(fixture)
	await t.process_frame
