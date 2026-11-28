# Abyss Expedition: project-specific source map

Use only for the established local game, normally `C:/Users/kahhe/Desktop/Project/new-game-project`, or a verified copy. Re-read its `AGENTS.md` and current source. This records the state after Neris's 2026-11-27 integration, not permanent constraints on future features.

## Current user preference

The user resumed integration with "proceed apply to code" and the 24-color-setting Pixel Snapper Neris was installed on 2026-11-27. This historical action does not grant new game-edit scope to an artwork-only request. New characters should follow the bundled [Neris style](neris-style.md); the earlier coarse procedural redraw and later slender swordsman are not style authorities.

## Contracts to preserve

- Offline Godot survivor game: fantasy guild, Aetheran coast and abyss invasion. Validation engine: `tools/godot-4.5/Godot_v4.5-stable_win64_console.exe`; confirm the pin in `tools/run_validation.ps1`, rather than using the global editor or project feature tag.
- `project.godot` / `docs/art-direction.md`: 640×360 viewport, integer stretch, nearest filtering, 16px tiles, 32px default actor cells and 96×96 native Neris cells; continuous physics and rounded presentation. WASD/arrows, automatic attacks.
- App-owned DEV/F9 panel is protected: launcher, paused input, sandbox isolation, singleton ownership and release restrictions. Validation automatically includes `debug_panel`; preserve that gate in focused checks.
- Read `.specify/memory/constitution.md` and the active spec. A character request does not authorize finishing unrelated 007 work. Record a bounded new slice as the repository requires.

## Integration source map

| Concern | Current source |
| --- | --- |
| Character/profession/passive | `scripts/characters/*_definition.gd`; `data/characters/`, `data/professions/`, `data/skills/` |
| Registration | `scripts/data/content_catalog.gd` |
| Ownership | `scripts/persistence/profile_data.gd`, `profile_validator.gd`, `profile_loader.gd`, `profile_migrations.gd` |
| Factory/snapshot | `scripts/characters/character_factory.gd`, `roster_service.gd`; `scripts/core/run_start_snapshot.gd` |
| Progression | `scripts/characters/passive_executor.gd`; `scripts/progression/promotion_service.gd` |
| Combat | `scripts/combat/actor.gd`, `player_controller.gd`, `attack_executor.gd`; `scripts/core/simulation_coordinator.gd` |
| Art | `scripts/data/visual_set.gd`; `scripts/combat/actor_presentation.gd`, `pixel_actor_presentation.gd` |
| UI | `scripts/ui/character_selection.gd`, `roster.gd`, `guild.gd`, `hero_card.gd` |
| Startup | `Play Debug.cmd`, `scripts/core/app_router.gd`, `scenes/app/app.tscn` |

## Neris as an example

- `data/characters/neris.tres`, `data/skills/tide_stride.tres`: archer, starting_speed +15%, custom VisualSet/portrait. Choose a different concept and capability for new work; do not overwrite this character.
- `assets/actors/neris-pixelsnapper-source.png`: approved 278×94 four-view source (22 opaque colors, 24-color setting). `tools/bake_neris_art.gd` repacks its pixels without repainting/resizing and generates basic cutout motions. `assets/actors/neris-atlas.png`: 2112×384 (96×96 cells), four direction rows, 22 columns each: idle4, move6, attack4, hurt2, death6.
- `pixel_actor_presentation.gd`: idle6fps, move10fps; four attack frames over the real12 active ticks, two hurt frames over real8 ticks, death8fps with held last frame. It reads gameplay state only.
- `VisualSet.sprite_cell_size` configures dimensions; `sprite_top_padding` aligns markers and `projectile_visual_offset` affects visual launch height only; `sprite_sheet` validates 22×4 configured cells. Draw coordinates preserve the original foot anchor. Confirm current metadata before formatting approved art; do not change it during art-only cleanup.
- Custom character art survives archer promotion; normal companions deal half outgoing damage. Other characters keep procedural presentation.
- `BONUS_STARTERS` adds current free entitlements; historical `STARTERS` remains the original three. `with_starter_content` persists additive access through `SaveCoordinator`. Extend only if free access fits the new character. Preserve historical schemas and receipts; do not change Brann/Nyra draw odds just to add a character.
- The guild shelf was compacted for seven cards. An eighth may need a responsive layout or scrolling; inspect real bounds instead of endlessly shrinking cards.

## Verification and documentation

Useful fixtures: `tests/fixtures/run_fixture.gd`, `tests/integration/test_pixel_character.gd`, `tests/pixel_character_graphical_check.gd`, `tests/debug_graphical_check.gd`; suite registration in `tests/run_tests.gd`. Historical Neris results do not verify a new implementation.

Use `tools/run_validation.ps1 -DummyAudio -OnlySuites <affected-suites> -EvidenceDirectory <new-evidence-directory>`. It isolates APPDATA and includes import/content/protected debug checks. Direct graphical runs likewise need disposable `user://tests/` profiles and isolated APPDATA. Create capture directories when required by a harness. Distinguish headless tests from actual graphics.

Historical caveat: Neris work reproduced a `scene_smoke` failure on an unmodified copy: `tests/scenes/test_m1_ui.gd` counted all buttons as three, while the upgrade page included Details buttons. Recheck current status; do not assume the failure remains, weaken the check, or repair unrelated gameplay merely to repeat that report.

Required in-task docs: `docs/game-development-dashboard.html`, `docs/IMPLEMENTATION_OVERVIEW.md` (concise Simplified Chinese), README links, relevant `docs/development.md`, art/provenance, validation and spec tasks. Use actual art/captures, preserve history, distinguish verified work from pending human acceptance. Prior example: `docs/validation/neris-pixelsnapper-20261127/results.md`, `specs/008-tide-lantern-ranger/`.
