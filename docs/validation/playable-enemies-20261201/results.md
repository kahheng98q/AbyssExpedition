# Playable Abyss Enemies Validation Report — 2026-12-01

## Scope Verified
- All 7 Coast enemies (`saltbound_thrall`, `skittering_brinejaw`, `lantern_cantor`, `shellbound_husk`, `reef_broodmother`, `broodling`, `tidebound_hierophant`) added as an additive `abyss` faction playable roster (`ProfileData.PLAYABLE_ENEMIES` / `BONUS_STARTERS`, keeping `ProfileData.SCHEMA = 4` compatible with existing saves).
- 14 deterministically baked `32×32` normal + corrupted enemy portraits from approved Neris Pixel Snapper `idle0` sources (`tools/bake_enemy_art.gd`).
- 7 bespoke enemy passives (`brine_frenzy`, `lunge_snap`, `carapace_plate`, `swarm_reflex`, `lantern_hex`, `brood_call`, `tide_eruption`) + balanced Coast stat profiles + Lv15 corrupted sprite/portrait swaps.
- Faction-matched Abyss Astral Wheel (`coast_astral_wheel.tres` `abyss_entries[7]`, generalized `periodic_heal` relic, Guild Hero runs unchanged).
- 2-direction hero rendering support (`PixelActorPresentation.right_row_for` / `direction_for_sheet`) and Guild / Roster / Selection `Guild Heroes | Abyss Enemies` faction tabs (`4`-column zero-scroll grid on `640×360`).

## Automated Checks Executed (Pinned Godot 4.5.stable.official.876b29033)
- `tools/bake_enemy_art.gd`: PASS (all 7 enemy SHA256 hashes verified; 14 sheets + 14 `32×32` portraits baked)
- `tests/validate_content.gd`: PASS (`75 root Resources; 28 scenes; 157 scripts; valid=true; digest=fdd5897cc33a8de055960406c594b1fbbf987057d4bd3984d2d36212faa6afda`)
- **14 Headless Suites (10,372 assertions, 0 failures, 0 skipped)**:
  - `playable_enemies`: 121 / 0 fail
  - `unit`: 771 / 0 fail
  - `astral_wheel`: 75 / 0 fail
  - `active_skills`: 140 / 0 fail
  - `ux_polish`: 46 / 0 fail
  - `integration_m2`: 97 / 0 fail
  - `integration_m3`: 196 / 0 fail
  - `integration_m4`: 6,926 / 0 fail
  - `run_promotion`: 205 / 0 fail
  - `ascension_reveal`: 29 / 0 fail
  - `recruitment`: 299 / 0 fail
  - `persistence`: 343 / 0 fail
  - `abilities`: 975 / 0 fail
  - `debug_panel`: 149 / 0 fail
- **3 Windowed Graphical Checks (468 assertions, 0 failures)**:
  - `tests/playable_enemies_graphical_check.gd`: 16 / 0 fail (`1280×720`)
  - `tests/guild_hub_graphical_check.gd`: 336 / 0 fail (`1280×720`, `1371×813`, `1920×1080`)
  - `tests/debug_graphical_check.gd`: 116 / 0 fail (`1280×720`, `1371×813`, `1920×1080`)

## Captured 640×360 Evidence
- [01-guild-abyss-tab.png](01-guild-abyss-tab.png) — Guild Hub `Abyss` tab (`7 / 7 abyss`, zero scroll)
- [02-selection-hierophant.png](02-selection-hierophant.png) — Character Selection `Abyss Enemies` tab (4-column zero-scroll grid, `Hierophant` selected)
- [03-combat-hierophant-astral.png](03-combat-hierophant-astral.png) — Live combat as `Tidebound Hierophant` with Abyss Astral Wheel Limit Break (`HIEROPHANT · ABYSSAL ERUPTION`)
- [04-combat-brinejaw.png](04-combat-brinejaw.png) — Live combat as 2-direction `Skittering Brinejaw` with Abyss Astral Wheel portraits
- [05-ascension-brinejaw-corrupted.png](05-ascension-brinejaw-corrupted.png) — Lv15 Corrupted `AscensionReveal` (`Abyss Swordsman`, `HP 205`, corrupted sprite + portrait)

## Known Limitations / Open Human Acceptance
- No new standalone Windows `.exe` export was built in this iteration (`Play Debug.cmd` runs current source directly via pinned Godot 4.5).
- Human playtest feel, 9-minute balance tuning across all 7 playable enemies, and dense-crowd visual readability remain pending human acceptance.
