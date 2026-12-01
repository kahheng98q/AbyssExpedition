# Solo-Hero Only / Remove Add Companion Validation — 2026-11-30

## Scope
- Removed the **Add companion** / **Remove companion** UI controls and companion badges/summaries from player-facing screens (`scripts/ui/roster.gd`, `scripts/ui/character_selection.gd`, `scripts/ui/guild.gd`, `scripts/ui/guild_screen.gd`, `scripts/ui/expedition_loading.gd`, `scripts/ui/event_choice.gd`, `scripts/ui/run_results.gd`, `scripts/ui/guild_style.gd`).
- Updated `scripts/core/app_router.gd` (`show_roster`, `mount_run`, `request_run`) to always persist `companions = []` so every normal expedition launches with **1 character only** (`run.party.size() == 1`), even when loading an older save profile that previously stored companions.
- Preserved save-file schema compatibility (existing v1–v4 saves open without corruption/recovery errors) and preserved the protected Developer Debug Panel (`DEV / F9`) sandbox and controls.

## Executed Automated Validation (Godot `4.5.stable.official.876b29033`)

| Check | Result | Assertions / Summary |
| --- | --- | --- |
| `tests/validate_content.gd` | PASS | 54 root Resources; 27 scenes; 136 scripts; `valid=true` |
| `unit` | PASS | 751 assertions; 0 failures |
| `integration_m1` | PASS | 135 assertions; 0 failures |
| `integration_m2` | PASS | 97 assertions; 0 failures (includes solo-hero roster & legacy-companion clearing assertions) |
| `integration_m3` | PASS | 196 assertions; 0 failures |
| `integration_m4` | PASS | 6,926 assertions; 0 failures |
| `expedition_loading` | PASS | 14 assertions; 0 failures |
| `persistence` | PASS | 343 assertions; 0 failures |
| `run_promotion` | PASS | 163 assertions; 0 failures |
| `progression_polish` | PASS | 15,407 assertions; 0 failures |
| `debug_panel` | PASS | 140 assertions; 0 failures (protected DEV/F9 gate) |
| `guild_hub_graphical_check.gd` | PASS | 336 assertions; 0 failures across `1280×720`, `1371×813`, `1920×1080` |
| `debug_graphical_check.gd` | PASS | 116 assertions; 0 failures across `1280×720`, `1920×1080`, `1371×813` |
| `expedition_loading_graphical_check.gd` | PASS | 36 assertions; 0 failures across `1280×720`, `1920×1080`, `1371×777` |

## Real Captured Screenshots (`640×360` logical viewport)
- Guild Hub (single active hero): `guild-captures/after-guild-1280.png`
- Your Heroes (no Add companion button): `guild-captures/party-1280.png`
- Expedition Preparation (no CompanionSummary): `guild-captures/selection-1280.png`

## Notes & Limitations
- Headless `--editor --import` inside the sandbox hit Windows `get_system_dir` `HRESULT` errors; runtime validation was run directly against pinned `tools/godot-4.5/Godot_v4.5-stable_win64_console.exe` with isolated `tools/runtime-appdata` and `--audio-driver Dummy`.
- No new Release/Debug `.exe` was exported in this pass; launch current source via `Play Debug.cmd`.
- Human manual playtest verification remains open.
