extends RefCounted

func run(t) -> void:
	var uid: int = Time.get_ticks_usec()
	# --- 1. UserSettings isolation, sanitize, save/load, and Master-only mute ---
	var spath := "user://tests/ux-settings-%d.json" % uid
	var loaded := UserSettings.load_settings(spath)
	t.check(is_equal_approx(float(loaded.master_volume), 1.0) and is_equal_approx(float(loaded.music_volume), 0.70), "UserSettings loads clean defaults")
	t.check(bool(loaded.show_damage_numbers) and bool(loaded.show_offscreen_pointers) and bool(loaded.show_milestone_banners) and bool(loaded.show_dash_indicator), "all HUD readability flags default true")
	UserSettings.set_value("master_volume", 0.6, true, spath)
	UserSettings.set_value("music_volume", 0.3, true, spath)
	UserSettings.set_value("sfx_volume", 0.8, true, spath)
	UserSettings.set_value("muted", true, true, spath)
	UserSettings.set_value("display_mode", "fullscreen", true, spath)
	UserSettings.set_value("show_damage_numbers", false, true, spath)
	var reloaded := UserSettings.load_settings(spath)
	t.check(is_equal_approx(float(reloaded.master_volume), 0.6) and is_equal_approx(float(reloaded.music_volume), 0.3) and bool(reloaded.muted) and String(reloaded.display_mode) == "fullscreen" and not bool(reloaded.show_damage_numbers), "UserSettings persists and reloads accurately")
	var clamped := UserSettings.sanitize({"master_volume": 9.0, "music_volume": -4.0, "display_mode": "invalid_mode", "muted": "bad"})
	t.check(is_equal_approx(float(clamped.master_volume), 1.0) and is_equal_approx(float(clamped.music_volume), 0.0) and String(clamped.display_mode) == "windowed_2x" and not bool(clamped.muted), "UserSettings sanitizes invalid/out-of-range fields")

	# Verify Music bus exists, apply_audio routes Master mute cleanly, and reset restores 0 dB validation.
	t.check(AudioServer.get_bus_index("Music") >= 0, "Music bus exists in default_bus_layout.tres")
	UserSettings.apply_audio()
	t.check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "apply_audio mutes Master bus when muted=true")
	t.check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("ChoiceSFX")), "apply_audio keeps ChoiceSFX unmuted")
	UserSettings.reset_defaults(true, spath)
	UserSettings.apply_audio()
	var audio_def = load("res://data/audio/combat_audio.tres")
	t.check(audio_def.validate() == "", "default audio bus state passes CombatAudioDefinition validation")
	t.check(not UserSettings.flag("muted", true) and is_equal_approx(UserSettings.volume("master_volume"), 1.0), "UserSettings reset_defaults restores clean defaults")

	# --- 2. RunRecords tracking, hero clears, abandonment exclusion ---
	var rpath := "user://tests/ux-records-%d.json" % uid
	RunRecords.reset(rpath, true)
	var ab_flags := RunRecords.record_run({"outcome": "abandonment", "hero": &"aren", "ticks": 6000, "kills": 999, "level": 12}, rpath)
	t.check(int(RunRecords.current(rpath).total_runs) == 0 and not ab_flags.new_best_kills, "abandonment does not pollute RunRecords")
	var d_flags := RunRecords.record_run({"outcome": "defeat", "hero": &"lia", "ticks": 18000, "kills": 120, "level": 8}, rpath)
	t.check(int(RunRecords.current(rpath).total_runs) == 1 and int(RunRecords.current(rpath).best_kills) == 120 and not d_flags.first_hero_clear, "defeat records run count and kills")
	var v1 := RunRecords.record_run({"outcome": "victory", "hero": &"aren", "ticks": 33000, "kills": 260, "level": 14}, rpath)
	t.check(v1.first_hero_clear and v1.new_best_kills and not v1.new_best_time and RunRecords.current(rpath).cleared_heroes.has("aren"), "first victory marks hero clear and kill record")
	var v2 := RunRecords.record_run({"outcome": "victory", "hero": &"aren", "ticks": 31000, "kills": 240, "level": 15}, rpath)
	t.check(v2.new_best_time and not v2.first_hero_clear and int(RunRecords.current(rpath).best_victory_ticks) == 31000, "faster victory triggers new_best_time")
	t.check(RunRecords.format_ticks(31000) == "08:36", "format_ticks formats MM:SS accurately")
	t.check(RunRecords.summary_line(7, rpath).contains("Best 08:36") and RunRecords.summary_line(7, rpath).contains("1/7 cleared"), "summary_line includes best time and hero clear count")

	# --- 3. MusicDirector loop track synthesis ---
	for track_id in [&"guild", &"expedition", &"boss"]:
		var stream := MusicDirector.build_track(track_id)
		t.check(stream != null and stream.data.size() > 32000 and stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "MusicDirector synthesizes seamless looping track: " + String(track_id))

	# --- 4. RunTelemetry ranked sorting & formatting ---
	var snap := {"total_damage": 1000.0, "damage_taken": 45.0, "peak_corruption": 50, "sources": {"primary": 450.0, "storm_chain": 350.0, "dash": 150.0, "astral_limit": 50.0}}
	var ranked := RunTelemetry.ranked_entries(snap)
	t.check(ranked.size() == 4 and ranked[0].id == "primary" and ranked[1].id == "storm_chain" and ranked[2].id == "dash", "RunTelemetry ranks damage sources descending")
	t.check(is_equal_approx(float(ranked[0].share), 0.45), "RunTelemetry computes exact damage share")

	# --- 5. DashExecutor 6-tick deterministic buffer unit check ---
	var dash := DashExecutor.new()
	dash.cooldown_until = 100
	dash.cooldown_total = 100
	dash.buffer_press(Vector2.RIGHT, 95)
	t.check(dash.has_buffered(100) and dash.has_buffered(101) and not dash.has_buffered(102), "DashExecutor buffer expires cleanly after DASH_BUFFER_TICKS (6)")
	dash.clear_buffer()
	t.check(not dash.has_buffered(96), "DashExecutor clear_buffer resets queued press")
