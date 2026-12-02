# Player Experience (UX) Polish Validation — 2026-12-01

## Scope Delivered
- **Separate Local Storage (`ProfileData` v4 untouched)**:
  - `scripts/persistence/user_settings.gd` (`user://settings.json`, isolated to `user://tests/` in test mode): Master/Music/SFX volume, Mute (Master-only), Display Scale (`1x/2x/3x/Fullscreen`), and 4 combat readability toggles (`Damage Numbers`, `Off-Screen Pointers`, `Milestone Banners`, `Hero Dash Indicator`).
  - `scripts/persistence/run_records.gd` (`user://records.json`, isolated in test mode): total runs, victories, best victory time, best kills, best level, cleared heroes, and per-hero bests (excluding abandonments).
- **Audio Atmosphere & Settings Modal**:
  - `default_bus_layout.tres`: appended `Music` bus (index 3 -> `Master`), keeping `Master`/`CombatSFX`/`ChoiceSFX` at indices `0..2`.
  - `scripts/audio/music_director.gd`: original offline-synthesized looping dark-fantasy tracks (`guild`, `expedition`, `boss`) with automatic pause/modal ducking and focus-loss pause.
  - `scripts/audio/ui_alert_audio.gd`: active-only synthesized cues for Corruption tier crossings, Boss arrival, and Space Dash ready.
  - `scripts/ui/settings_modal.gd`: dark-slate/aged-gold modal accessible from both Guild Hub (`Settings`) and Pause Menu (`Settings…`).
- **Gamepad Support & Deterministic Dash Input Buffer**:
  - `scripts/core/app_router.gd`: mapped Left Stick, D-Pad, `A`/`RB` (`combat_dash`), `Start` (pause), `Back` (Abyss summary), and `B` (`ui_cancel`).
  - `scripts/skills/dash_executor.gd` & `scripts/core/simulation_coordinator.gd`: deterministic 6-tick Space-dash input buffer (`DASH_BUFFER_TICKS := 6`) with zero effect when Dash is not pressed early.
- **In-Run Spatial Readability & Comfort**:
  - `scripts/ui/combat_overlay_hud.gd`: off-screen directional chevrons for Rescue Zone (`R`), Astral Pickups (`★`/`M`/`+`), and Boss (`B`) clamped clear of HUD & Astral Wheel; non-blocking Corruption/Boss/Rescue banners (`y=204`, below hero feet); focus-lost pause badge.
  - `scripts/ui/combat_hud.gd`: subtle localized coral pulse strictly on the top-left HP panel when HP ≤ 30% (zero full-screen flash).
  - `scripts/combat/actor_presentation.gd`: compact 1:1 pixel Dash recharge bar + ready glint under the hero's foot ring.
  - `scripts/combat/combat_feedback.gd`: respects `UserSettings.show_damage_numbers`.
- **Read-Only Telemetry, Pause Build Inspector & Upgraded UI**:
  - `scripts/core/run_telemetry.gd` & `scripts/core/run_summary.gd`: per-source damage attribution (`Primary Weapon`, `Combat Dash`, each Active Skill, `Astral Limit`, `Ember Burn`) without altering `damage_accepted` facts or RNG.
  - `scripts/ui/pause_menu.gd`: two-column live Build Inspector (portrait, stats, 4 Active Skill slots, upgrades, Astral Relics, controls legend, Settings button).
  - `scripts/ui/run_results.gd`: per-source horizontal pixel Damage Breakdown bars, Final Build & Rewards summary, and `★ NEW BEST TIME` / `★ FIRST HERO CLEAR` / `★ NEW KILL RECORD` badge clear of the `DEV` corner.
  - `scripts/ui/guild.gd`, `scripts/ui/character_selection.gd`, `scripts/ui/guild_screen.gd`: Guild Personal Best strip & Settings button, enriched Hero Select (weapon style, passive, Space Dash blurb, 1-click `Randomize` seed), and refreshed `?` Help modal.

## Executed Verification (Pinned Godot `4.5.stable.official.876b29033`, Dummy Audio, Isolated `APPDATA`)

| Check | Result | Assertions / Failures | Notes |
| --- | --- | --- | --- |
| `tests/validate_content.gd` | PASS | 61 Resources / 28 scenes / 155 scripts (`valid=true`) | `digest=bacfa269c869577db797fbada71ddfef919a3dddd60288fe06f27afd3d4cae62` (unchanged) |
| `ux_polish` (unit + integration) | PASS | 46 assertions, 0 failures | Settings, Records, MusicDirector, 6-tick Dash buffer, Telemetry, Pointers, Pause/Results/Hero Select |
| `active_skills` | PASS | 140 assertions, 0 failures | Regression |
| `astral_wheel` | PASS | 75 assertions, 0 failures | Regression |
| `combat_audio` | PASS | 235 assertions, 0 failures | Verifies bus layout & 8-voice combat audio contract |
| `combat_feedback` | PASS | 37 assertions, 0 failures | Regression |
| `unit` | PASS | 771 assertions, 0 failures | Regression |
| `integration_m1` | PASS | 135 assertions, 0 failures | Regression |
| `integration_m2` | PASS | 97 assertions, 0 failures | Regression (including Run Results reset disclosure) |
| `integration_m4` | PASS | 6,926 assertions, 0 failures | Regression |
| `progression_polish` | PASS | 15,407 assertions, 0 failures | Regression |
| `debug_panel` | PASS | 149 assertions, 0 failures | Protected F9 / DEV panel regression |
| `scene_smoke` | Baseline 1 fail | 189 assertions, 1 pre-existing fail (`exactly three level buttons`) | Unrelated historical `Details / I` button count baseline |
| `ux_polish_graphical_check.gd` | PASS | 12 assertions, 0 failures | 5 `640×360` screenshots verified |
| `guild_hub_graphical_check.gd` | PASS | 336 assertions, 0 failures | 3 window sizes (`1280×720`, `1371×813`, `1920×1080`), zero vertical scroll |
| `debug_graphical_check.gd` | PASS | 116 assertions, 0 failures | Protected `DEV / F9` across 3 window sizes |

**Total passing assertions (excluding baseline `scene_smoke`)**: 24,018 headless + 464 windowed graphical = **24,482 assertions, 0 failures**.

## Captured `640×360` Screenshots
- [01-guild-settings-modal.png](01-guild-settings-modal.png) — Guild Hub with Personal Best strip & Settings Modal open
- [02-hero-select-prep.png](02-hero-select-prep.png) — Enriched Hero Selection with Weapon, Passive, Space Dash & 1-click Randomize Seed
- [03-combat-spatial-cues.png](03-combat-spatial-cues.png) — Live combat showing off-screen `R` (Rescue), `★` (Relic), `B` (Boss) pointers and near-hero Dash bar
- [04-pause-build-inspector.png](04-pause-build-inspector.png) — Two-column Pause Build Inspector with live stats, Active Skills & Astral Relics
- [05-run-results-breakdown.png](05-run-results-breakdown.png) — Upgraded Run Results with Damage Breakdown bars, Final Build & `★ NEW BEST TIME`

## Remaining Manual / Unexecuted Scope
- No fresh Windows Debug/Release `.exe` export was run (per plan scope).
- Live human evaluation via `Play Debug.cmd` remains pending for: synthesized Guild/Coast/Boss BGM mix and pleasantness, physical gamepad ergonomics, Space-dash 6-tick buffer feel, and real-time combat readability.
