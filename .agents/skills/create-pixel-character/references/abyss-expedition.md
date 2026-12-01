# Abyss Expedition: project-specific source map

Use only for the established local game, normally `C:/Users/kahhe/Desktop/Project/new-game-project`, or a verified copy. Re-read its `AGENTS.md` and current source. This records the current state through the 2026-11-29 flexible movement & 8-direction Aren upgrade, not permanent constraints on future features.

## Current user preference

All 7 playable heroes (`Aren`, `Neris`, `Lia`, `Milo`, `Sera`, `Brann`, `Nyra`), Aren's two promotions (`Swordmaster`, `Abyss Swordsman`), and all 7 enemies/boss now use approved Neris Pixel Snapper assets. Historical integration approvals do not grant new game-edit scope to an artwork-only request; always deliver standalone previews first unless integration is explicitly requested. New characters and diagonal/promotion upgrades must follow the bundled [Neris style](neris-style.md).

## Contracts to preserve

- Offline Godot survivor game: fantasy guild, Aetheran coast and abyss invasion. Validation engine: `tools/godot-4.5/Godot_v4.5-stable_win64_console.exe`; confirm the pin in `tools/run_validation.ps1`. When invoking Godot directly in a sandboxed shell, isolate APPDATA inside the workspace (`$env:APPDATA = (Resolve-Path 'tools/runtime-appdata').Path`).
- `project.godot` / `docs/art-direction.md`: 640×360 viewport, integer stretch, nearest filtering, 16px tiles, 96×96 / 112×112 / 112×120 native hero cells (`~80–85px` visible body height, `+14px` ground anchor); continuous physics and rounded presentation. WASD/arrows, automatic attacks.
- App-owned DEV/F9 panel is protected: launcher, paused input, sandbox isolation, singleton ownership and release restrictions. Validation automatically includes `debug_panel` (and `tests/debug_graphical_check.gd` for graphical checks); preserve that gate.
- Read `.specify/memory/constitution.md` and the active spec. A character/art request does not authorize finishing unrelated roadmap work.

## Integration source map

| Concern | Current source |
| --- | --- |
| Character/profession/passive | `scripts/characters/*_definition.gd`; `data/characters/`, `data/professions/`, `data/skills/` |
| Registration | `scripts/data/content_catalog.gd` |
| Ownership | `scripts/persistence/profile_data.gd`, `profile_validator.gd`, `profile_loader.gd`, `profile_migrations.gd` |
| Factory/snapshot | `scripts/characters/character_factory.gd`, `roster_service.gd`; `scripts/core/run_start_snapshot.gd` |
| Progression | `scripts/characters/passive_executor.gd`; `scripts/progression/promotion_service.gd` |
| Combat | `scripts/combat/actor.gd`, `player_controller.gd`, `attack_executor.gd`; `scripts/core/simulation_coordinator.gd` |
| Art & Presentation | `scripts/data/visual_set.gd`; `scripts/combat/actor_presentation.gd`, `pixel_actor_presentation.gd`, `sword_presentation.gd` |
| Articulated Bakers | `tools/pixel_rig_animator.gd`, `tools/bake_aren_art.gd`, `tools/bake_neris_art.gd`, `tools/bake_roster_art.gd`, `tools/bake_enemy_art.gd` |
| UI & Previews | `scripts/ui/character_selection.gd`, `roster.gd`, `guild.gd`, `hero_card.gd`, `promotion_preview.gd`, `branch_preview.gd`, `ascension_reveal.gd` |
| Startup | `Play Debug.cmd`, `scripts/core/app_router.gd`, `scenes/app/app.tscn` |

## Current Hero Atlas, Rig & 8-Direction Standard (Aren & Neris Reference)

- **Shared Color-Block Articulated Rig (`tools/pixel_rig_animator.gd`)**:
  - Powers `bake_aren_art.gd`, `bake_neris_art.gd`, and `bake_roster_art.gd` across all 7 heroes (11 atlases).
  - Segments approved `idle0` crops into cohesive head/hood, un-sliced central torso, trailing cloak, isolated off-side weapon/staff (automatically excluding narrow ground-touching staffs like Sera's from boots), and boots (duplicating intact side-view boots into opposing full-width scissor legs).
  - Bakes `22` columns per direction (`idle 4`, `move 6` with 6/6 distinct Contact/Down/Passing poses, `attack 4`, `hurt 2`, `death 6`), keeping `idle0` 100% pixel-identical, `0` partial-alpha pixels, and strictly approved source palette colors.
  - Exposes `PixelRigAnimator.render_debug_sketch()` to generate Video-3 style Color-Block Sketch vs. Final 2× visual inspection strips before shipping.
- **Backward-Compatible 4/8-Direction Atlas Layout**:
  - Row order: `0=S, 1=E, 2=N, 3=W` (4-dir), plus `4=SE, 5=NE, 6=NW, 7=SW` (8-dir, where `NW`/`SW` are exact horizontal `flip_x()` copies of `NE`/`SE`). Keeping cardinals in rows `0..3` preserves all UI previews (`PromotionPreview`, `BranchPreview`, `AscensionReveal`) and 4-dir heroes seamlessly.
  - **Aren 8-dir reference (`tools/bake_aren_art.gd`, `data/characters/aren.tres`)**: keeps `assets/actors/aren-pixelsnapper-source.png` (`307×102`, 22 colors) unchanged for rows `0..3` and adds `assets/actors/aren-diag-pixelsnapper-source.png` (`177×92`, 17 colors locked to Aren's exact 22-color palette, SHA256 verified) for rows `4..7` -> `assets/actors/aren-atlas.png` (`2112×768`, 176 frames, `sprite_directions = 8`). Promoted sheets (`aren-dual-atlas.png`, `aren-long-atlas.png`) remain valid at `4` directions (`2112×384`) until their own diagonal sources are authored.
- **Runtime Facing, Smooth Kiting & Footstep Dust (`pixel_actor_presentation.gd` / `actor_presentation.gd`)**:
  - `sheet_directions(sheet, cell)` auto-detects `2`, `4`, or `8` rows per active sheet (supporting mixed 8-dir base + 4-dir promoted sheets).
  - `direction_for_8()` and `direction_for()` use `HYSTERESIS_RAD = 0.105` (`±6°`) to prevent diagonal boundary flicker.
  - Clock-driven `motion_state` (`walk_ticks`, `12 FPS` walk cycle) keeps stride continuous and freezes strictly on pause. During move-while-attacking (kiting), facing snaps to `actor.aim` only during the 6-tick strike peak (`age < 6`) with step lift, then flows immediately back to movement facing & stride; standing attacks retain full 12-tick aim facing.
  - Spawns subtle neutral `1:1` pixel footstep dust puffs (`#9da9a8`/`#7b8b91`, avoiding semantic colors) on foot-plant columns `4` and `7`.
- **`VisualSet` Metadata**:
  - `sprite_directions` accepts `2`, `4`, or `8`; `profession_sprite_sheets` validates `22×4` or `22×8` cells; `profession_portraits` wires `32×32` promoted portraits; `sprite_top_padding`, `projectile_visual_offset`, and `melee_visual_offset` are presentation-only anchors.
- **Entitlements & Guild Shelf**:
  - `BONUS_STARTERS` adds current free entitlements; `with_starter_content` persists additive access via `SaveCoordinator`. Preserve historical schemas/receipts and Brann/Nyra draw odds. Inspect real guild shelf bounds if adding an eighth hero card.

## Verification and documentation

Useful fixtures & tests: `tests/fixtures/run_fixture.gd`, `tests/integration/test_pixel_character.gd`, `tests/integration/test_aren_pixel_art.gd`, `tests/debug_graphical_check.gd`; suite registration in `tests/run_tests.gd`. Historical results never verify a new implementation.

Run `tools/run_validation.ps1 -DummyAudio -OnlySuites <affected-suites> -EvidenceDirectory <new-evidence-directory>` (or isolated `APPDATA` direct Godot runs for `validate_content.gd`, `aren_pixel_art`, `pixel_character`, `debug_panel`, `debug_graphical_check.gd`, and `validate_pixel_sheet.gd`). Distinguish headless tests from actual OpenGL graphics and pending human playtest acceptance.

Required in-task docs (only when game assets/code change): `docs/game-development-dashboard.html`, `docs/IMPLEMENTATION_OVERVIEW.md` (concise Simplified Chinese), `README.md` links, `docs/art-direction.md`, `assets/provenance.md`, and `docs/validation/<slice>/results.md`. Prior 8-dir/movement example: `docs/validation/movement-flexibility-20261129/results.md`.
