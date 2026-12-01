# Astral Wheel — In-Stage Slot Machine Validation (2026-12-01)

## Scope Implemented
- **Data & Deterministic RNG**: Added `scripts/data/astral_wheel_definition.gd` and `data/astral_wheel/coast_astral_wheel.tres` (validated via `ContentCatalog`), dedicated `"astral_wheel"` stream in `scripts/core/seed_streams.gd`, and immutable sorted `owned_heroes` propagation via `RunStartSnapshot` / `RosterService`.
- **Simulation, Limit Breaks & Pickups**: Implemented `scripts/astral/astral_wheel_service.gd`, `scripts/astral/astral_limit_executor.gd` (all 7 heroes: Aren, Lia, Milo, Sera, Brann, Nyra, Neris + Digit 111 Void Shockwave), and `scripts/astral/astral_pickup.gd` + `scenes/pickups/astral_pickup.tscn` (Hero Relics, Map XP Magnet Orbs, Healing Elixirs).
- **Combat & HUD Integration**: Wired dynamic run-only modifiers in `AttackExecutor`, `DamageService`, `PlayerController`, `SimulationCoordinator`, `RunManager`, and `RunSummary`; mounted 1:1 native pixel `scripts/ui/astral_wheel_hud.gd` (`116×66px` at `x=8, y=55`, exact `32×32` hero portraits, color-coded `1–7` digits, buff pill, relic badges, non-blocking lower-center Limit Break banner); added isolated synth cues in `scripts/audio/astral_wheel_audio.gd` and world callouts in `scripts/combat/combat_feedback.gd`.
- **Protected F9 Debug Panel**: Added 5 sandbox test controls (`wheel_spin`, `wheel_limit`, `wheel_jackpot`, `wheel_relic`, `wheel_abyssal`) under Combat tab in `scripts/debug/debug_panel.gd` and `scripts/debug/debug_action_service.gd`.

## Executed Commands & Results (Godot 4.5.stable.official.876b29033)

1. **Content & Scene Validation**:
   - Command: `$env:APPDATA = (Resolve-Path tools/runtime-appdata).Path; & "tools/godot-4.5/Godot_v4.5-stable_win64_console.exe" --headless --audio-driver Dummy --path . --script res://tests/validate_content.gd`
   - Result: **PASS** — `CONTENT: 55 root Resources; 28 scenes; 136 scripts; valid=true; digest=44fe9c8938e131a65581bc2ee5dfb97a58667ff343319c1262bcdf5f40fd3b7d`

2. **Headless Test Suites (14 Suites — 10,101 Assertions, 0 Failures, 0 Skipped)**:
   - Command: `$env:APPDATA = (Resolve-Path tools/runtime-appdata).Path; foreach ($s in @("astral_wheel","unit","integration_m1","integration_m2","integration_m4","combat_feedback","combat_audio","abilities","recruitment","progression","persistence","run_promotion","ascension_reveal","debug_panel")) { & "tools/godot-4.5/Godot_v4.5-stable_win64_console.exe" --headless --audio-driver Dummy --path . --script res://tests/run_tests.gd -- --suite $s }`
   - Results:
     - `astral_wheel`: **75 assertions; 0 failures**
     - `unit`: **761 assertions; 0 failures**
     - `integration_m1`: **135 assertions; 0 failures**
     - `integration_m2`: **97 assertions; 0 failures**
     - `integration_m4`: **6,926 assertions; 0 failures**
     - `combat_feedback`: **37 assertions; 0 failures**
     - `combat_audio`: **235 assertions; 0 failures**
     - `abilities`: **849 assertions; 0 failures**
     - `recruitment`: **299 assertions; 0 failures**
     - `progression`: **7 assertions; 0 failures**
     - `persistence`: **343 assertions; 0 failures**
     - `run_promotion`: **163 assertions; 0 failures**
     - `ascension_reveal`: **29 assertions; 0 failures**
     - `debug_panel`: **145 assertions; 0 failures**

3. **Graphical Checks & Real Captures (`640×360` Viewport, NVIDIA GTX 1650)**:
   - `tests/astral_wheel_graphical_check.gd`: **13 assertions; 0 failures** (0 warnings/leaks; verified zero HUD overlap with HP bar, Boss bar, Promotion button, Build Rack, and DEV button).
   - `tests/debug_graphical_check.gd`: **116 assertions; 0 failures** across `1280×720`, `1920×1080`, and `1371×813`.

## Real Screenshots (`640×360` Logical Viewport)
- `01-astral-spinning.png` — Astral Wheel spinning in `CALM` state below top-left HP bar with 1:1 native `32×32` hero portraits and color-coded digits.
- `02-astral-modulating.png` — Modulating Phase (`MODULATE!`) with matching outer Aren portraits and glowing gold frame.
- `03-astral-limit-and-relic.png` — `SURGING` 3× Aren **Radiant Cross** 360° burst, unobstructed center combat view, `77* LUCKY SEVEN` buff pill, and non-blocking lower-center Limit Break banner announcing `DROPPED: VANGUARD CREST`.
- `04-astral-abyssal-777-relics.png` — `ABYSSAL` Overdrive violet wheel at Corruption 65, `777 INVINCIBLE 10s` buff pill, 3 collected `16×16` Hero Relic badges (`A`, `S`, `N`), and cyan Astral Magnet Orb on the coast stage.

## Open / Unexecuted Checks
- No new Windows `.exe` export was built in this task; launch current source via `Play Debug.cmd`.
- Real-time human playtesting (pacing feel, audio balance with real speaker output, full 9-minute natural run feel, and dense-wave frame-time performance) remains pending human acceptance.
- Note: `tools/run_validation.ps1`'s editor `--import` step emits a Windows sandbox `get_system_dir` `HRESULT` error when run inside the restricted terminal sandbox, though class cache registration succeeded (`exit 0`); all headless and graphical suites above were executed directly against the pinned Godot 4.5 console binary with `APPDATA` pointed to `tools/runtime-appdata`.
