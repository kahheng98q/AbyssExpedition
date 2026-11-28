# Power Awakens Pixel-Art Upgrade Icons & Card Polish — Validation Results (2026-11-28)

## Scope & Provenance
- **Untouched Pixel Snapper Native Sources** (Official Sprite Fusion Pixel Snapper WASM, worker SHA256 `c9d904afbd7f5c710f8c4104b702a4dcacad4c1f15f19d4cc3bb7166465fc488`, WASM SHA256 `f8533cecd6eaa8dd45d489d77a9502ba90403bd14f6154c41900666cb656798d`):
  - `assets/ui/upgrades/upgrade-icons-a-pixelsnapper-source.png` (`120×80`, 30 opaque colors, `0` partial alpha) — SHA256 `69f137cab5640825798a94f31b2e09283ad3d0dfdadab706b96ac6adc0175926`
  - `assets/ui/upgrades/upgrade-icons-b-pixelsnapper-source.png` (`90×60`, 29 opaque colors, `0` partial alpha) — SHA256 `f7b39bf693a4a8b641e5d40383b6ca6631eaa516ebe38f0be10d080e5d3e9cd6`
- **Deterministic Baker**: `tools/bake_upgrade_icons.gd` verified both SHA256s and produced 6 binary-alpha lossless PNGs (`compress/mode=0`, `mipmaps/generate=false`, `0` partial-alpha pixels):
  - `upgrade_icons_40.png` (`480×40`, `12×1` cells, `valid=true`, `0` empty cells)
  - `upgrade_icons_16.png` (`192×16`, `12×1` cells, `valid=true`, `0` empty cells)
  - `medallion_normal.png` (`54×54`), `medallion_focus.png` (`54×54`), `medallion_ring.png` (`54×54`), `keycap_badge.png` (`20×16`)
- **Presentation-Only Code Changes**: `scripts/ui/progression_style.gd`, `scripts/ui/upgrade_card.gd`, `scripts/ui/build_rack.gd`. Zero changes to upgrade definitions, probabilities, projection math, RNG, saves, or the protected `DEV/F9` panel.

## Executed Checks (Pinned Godot `4.5.stable.official.876b29033`, Dummy Audio)

| Check | Result | Evidence |
| --- | --- | --- |
| `tools/bake_upgrade_icons.gd` | **PASS** (6 assets, 0 partial alpha) | SHA256 verified |
| `validate_pixel_sheet.gd` (`40×40` & `16×16`) | **PASS** (`valid=true`, 0 issues) | `480×40` & `192×16` |
| `parse-runner` (`--check-only`) | **PASS** (`exit 0`) | — |
| `validate_content.gd` | **PASS** (`54` Resources, `27` scenes, `136` scripts, `valid=true`) | — |
| `SUITE progression_polish` | **PASS** (`15,407` assertions, `0` failures, `0` skipped) | [progression_polish.log](progression_polish.log) |
| `SUITE unit` | **PASS** (`751` assertions, `0` failures, `0` skipped) | [unit.log](unit.log) |
| `SUITE debug_panel` (protected) | **PASS** (`140` assertions, `0` failures, `0` skipped) | [debug_panel.log](debug_panel.log) |
| `progression_polish_graphical_check.gd` | **PASS** (`516` assertions, `0` failures; 4 window sizes, all 12 catalog cards, 6 branches, hover/focus <=100ms, contrast >=4.5:1) | [progression-polish-graphical.log](progression-polish-graphical.log) |
| `debug_graphical_check.gd` (protected) | **PASS** (`116` assertions, `0` failures; 3 window sizes) | [debug-graphical.log](debug-graphical.log) |

## Real Engine Captures Inspected (`640×360` Logical Viewport)
- All 12 upgrade cards across 4 catalog screens (`gameplay-captures/catalog-0..3-1280-720.png`) — 1-line and 2-line dynamic stat pills, beveled keycaps, framed category tags, `54×54` medallions with focus crown, zero overlap with `DEV` button.
- Live combat HUD Build Rack (`gameplay-captures/after-upgrade-feedback-1280-720.png`) — `16×16` 1:1 native mini-icons rendered cleanly above companion HP readouts.

## Limitations & Pending Acceptance
- Windows sandbox `--editor --import` logged a benign `SHGetKnownFolderPath` (`get_system_dir`) warning despite exiting `0` and importing all 8 PNGs cleanly (`compress/mode=0`, `mipmaps/generate=false`).
- Export build was not regenerated in this UI-art slice; use `Play Debug.cmd` to run current source.
- Human aesthetic acceptance and full live playtest review remain **待人工验收** (pending).
