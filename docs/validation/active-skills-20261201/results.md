# Active Skills & Space Combat Dash Validation — 2026-12-01

## Scope
- **6 Draftable Auto-Cast Skills** (`data/active_skills/*.tres`, `ActiveSkillDefinition`, `ContentCatalog.active_skills`):
  - `runeblade_orbit` (R5 Mastery: **Aegis Surge**)
  - `storm_chain` (R5 Mastery: **Thunderclap**)
  - `glacial_ring` (R5 Mastery: **Shatter Volley**)
  - `astral_meteors` (R5 Mastery: **Constellation**)
  - `tide_glaive` (R5 Mastery: **Riptide Saw**)
  - `cinder_pyre` (R5 Mastery: **Wildfire**)
- **Drafting & Synergy**: Mixed 3-card `Power Awakens` pool with 4 equipped skill slot cap, guaranteed skill discovery at RUN Lv2, full synergy with `Might` / `Quick Hands` / `Reach` / `Ember Touch` / `Frost Mark` / Astral Wheel, while preserving the 12-item `catalog.upgrades` golden parity contract.
- **Manual Active Skill (`Space` Combat Dash)**: Data-driven `dash_policy` across all 9 base and Lv15 promoted professions (`blade_lunge`, `whirl_lunge`, `abyss_cleave_lunge`, `evasive_vault`, `sniper_vault`, `star_vault`, `phase_blink`, `prism_blink`, `rift_blink`), brief i-frames, pixel afterimages, and pause-safe input.
- **Icons, VFX, SFX, HUD & DEV/F9**: Deterministic pixel icon baker (`tools/bake_skill_icons.gd`), `CombatSkillVFX`, `SkillAudio`, bottom-left `SkillDockHUD` (non-overlapping on `640×360`), and 4 sandbox actions in `DEV / F9` Combat tab.

## Executed Commands & Results

### 1. Deterministic Pixel Icon Baker
```powershell
$env:APPDATA = (Resolve-Path tools\runtime-appdata).Path
.\tools\godot-4.5\Godot_v4.5-stable_win64_console.exe --headless --audio-driver Dummy --path . --script tools/bake_skill_icons.gd
```
- `assets/ui/skills/skill_icons_40.png` (`240×40`): SHA256 `f2e05de2bfcf73ac35c57d8bf559e3a8fd39056b281e82454d611269fd6ef3ad` (0 semi-transparent pixels)
- `assets/ui/skills/skill_icons_16.png` (`96×16`): SHA256 `cd61a2ebc938343a3c543022a29789b049e89ecddba3b7b607ba71305f84bfcb` (0 semi-transparent pixels)
- `assets/ui/skills/dash_icons_16.png` (`48×16`): SHA256 `71596c69501c7f4f1060caea4e53566948517ca040ef8f2858aec30d3e94ce2b` (0 semi-transparent pixels)

### 2. Content & Headless Regression Suites (Godot 4.5.stable.official.876b29033)
- `tests/validate_content.gd`: `61 root Resources; 28 scenes; 145 scripts; valid=true`
- `active_skills`: **140 assertions, 0 failures** (unit + combat + R5 Masteries + 9 class dashes + Lv2 guarantee + `DEV / F9` sandbox)
- `unit`: **771 assertions, 0 failures** (12-upgrade golden parity intact)
- `progression_polish`: **15,407 assertions, 0 failures**
- `abilities`: **849 assertions, 0 failures**
- `astral_wheel`: **75 assertions, 0 failures**
- `combat_feedback`: **37 assertions, 0 failures**
- `combat_audio`: **235 assertions, 0 failures**
- `integration_m1`: **135 assertions, 0 failures**
- `integration_m2`: **97 assertions, 0 failures**
- `integration_m4`: **6,926 assertions, 0 failures**
- `debug_panel`: **149 assertions, 0 failures**
- **Combined headless total**: **24,821 assertions, 0 failures, 0 skipped**

### 3. Windowed Graphical Verification (GTX 1650, OpenGL Compatibility)
- `tests/active_skills_graphical_check.gd`: **12 assertions, 0 failures**
- `tests/debug_graphical_check.gd`: **116 assertions, 0 failures** (across `1280×720`, `1920×1080`, `1371×813`)

## Captured `640×360` Screenshots
- `01-levelup-skill-draft.png`: RUN Lv2 `Power Awakens` with guaranteed Auto-Skill cards (`Storm Chain`, `Glacial Ring`) + `40×40` pixel icons + `SLOT 1/4 · CAP 5`.
- `02-r5-skills-orbit-chain-nova-meteor.png`: Aren surrounded by R5 `Runeblade Orbit` (Aegis Surge), `Storm Chain`, `Glacial Ring`, and `Astral Meteors`; bottom-left `BuildRack` (top row) cleanly separated from `SkillDockHUD` (`SPC RDY` + 4 `M` slots).
- `03-swordmaster-space-dash.png`: Swordmaster `Space` `Whirl Lunge` dash afterimages, active cooldown sweep (`3.3s`), and cleave burst.
- `04-glaive-pyre-prism-blink.png`: `Tide Glaive` R5 + `Cinder Pyre` R5 + Elemental Sage `Prism Blink` with Mage dash icon on Skill Dock.

## Known Limitations / Open Checks
- No new Windows EXE exported; test via `Play Debug.cmd`.
- Human gameplay feel, late-wave visual readability under full build chaos, audio mix listening, and reference-hardware frame-time acceptance remain pending human playtest.
