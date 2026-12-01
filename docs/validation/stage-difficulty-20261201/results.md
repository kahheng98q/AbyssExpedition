# Stage Difficulty Tuning — Aetheran Coast (2026-12-01)

## Scope
Tuned all 6 Coast enemy resources (`data/enemies/*.tres`) to raise stage difficulty via higher enemy HP, damage, and movement speed while preserving deterministic runs, solo-clear fairness across all starter archetypes (`aren`, `lia`, `milo`), and the protected `DEV / F9` debug panel.

## Enemy Stat Changes

| Enemy (`data/enemies/*.tres`) | Old HP / DMG / SPD | New HP / DMG / SPD | Delta |
| --- | --- | --- | --- |
| `saltbound_thrall` | 35 / 3 / 30 | **38 / 3.5 / 32** | +9% HP (2-hit at Lv1, 1-hit after 1× Might), +17% DMG, +7% SPD |
| `skittering_brinejaw` | 30 / 5 / 34 | **38 / 6 / 38** | +27% HP (2-hit at Lv1), +20% DMG, +12% SPD |
| `lantern_cantor` | 30 / 3 / 28 | **36 / 3.2 / 29** | +20% HP, +7% DMG, +4% SPD |
| `shellbound_husk` (`damage_reduction=0.65`) | 70 / 5 / 22 | **90 / 6.5 / 25** | +29% HP (eff. ~138 HP), +30% DMG, +14% SPD |
| `reef_broodmother` | 70 / 4 / 20 | **95 / 5.5 / 23** | +36% HP, +38% DMG, +15% SPD |
| `broodling` | 15 / 2 / 45 | **22 / 3 / 52** | +47% HP, +50% DMG, +16% SPD |

### Test Maintenance
- Updated `tests/integration/test_m2_party.gd` and `tests/unit/test_combat_feedback.gd` to compare against the loaded enemy/boss resource `max_health` instead of hardcoded `35` / `1200` literals, preserving the exact progression-invariance and non-overkill feedback assertions.

## Automated Validation Executed (Pinned Godot `4.5.stable.official.876b29033`, Headless `--audio-driver Dummy`)

- `tests/validate_content.gd`: **PASS** (`54 root Resources; 27 scenes; 136 scripts; valid=true; digest=8c13fda63b6225e83cd66c2ad7eba49b50b00ae5e188d209ccd1fcbf625d8779`)
- 14 headless test suites (**10,192 assertions, 0 failures, 0 skipped**):
  - `unit`: 751/751
  - `integration_m1`: 135/135
  - `integration_m2`: 97/97
  - `integration_m3`: 196/196
  - `integration_m4`: 6,926/6,926
  - `abilities`: 849/849
  - `combat_feedback`: 37/37
  - `combat_audio`: 235/235
  - `recruitment`: 299/299
  - `progression`: 7/7
  - `persistence`: 343/343
  - `run_promotion`: 163/163
  - `expedition_loading`: 14/14
  - `debug_panel` (protected): 140/140
- `pacing`: 422/428 passed (`test_pacing.gd` incl. `check_us2_legacy_opening`, `test_waves.gd`, `test_choice_pause.gd`, live replay all passed; only the 6 pre-existing `007 frozen offers/ordered decisions/RNG trace unchanged` frozen-catalog checks fail).
- Full-run autoplay calibration (`seed=101`, using `test_full_run.gd` AI logic across all 3 starters):
  - `aren` (melee): **victory**, `ticks=33226` (9m13s), `kills=500`, `level=10`, `HP=4.2` (baseline `HP=50.4`)
  - `lia` (ranged): **victory**, `ticks=33078` (9m11s), `kills=515`, `level=10`, `HP=112.1` (baseline `HP=128.2`)
  - `milo` (homing): **victory**, `ticks=33091` (9m11s), `kills=510`, `level=11`, `HP=131.7` (baseline `HP=136.6`)

## Limitations / Pending Human Acceptance
- No graphical test suite or new Windows EXE export was run for this data-only balance update (`Play Debug.cmd` runs current source directly).
- `test_full_run.gd` was validated via a per-hero headless probe because the combined 3-hero loop exceeded the 55-second sandbox watchdog under `--fixed-fps 60`.
- Human playtest feel across early/mid/late waves and melee vs. ranged builds remains open (`待人工验收`).
