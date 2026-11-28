# Implementation Plan: Level Up & Class Promotion Experience Polish

**Feature identifier**: `007-level-promotion-experience` | **Date**: 2026-10-26 | **Spec**: [spec.md](spec.md)

**Branch**: No Git branch created or switched; Spec Kit resolves the saved feature directory.

**Input**: [Primary design brief](../../docs/polish/level-up-promotion/RESEARCH_BRIEF.md). **Status**: Planning complete; implementation and acceptance unexecuted.

## Summary

Deliver three MVP improvements: contextual upgrade cards, comparable promotion branches, and coordinated reward feedback. Reuse current services and UI; add a read-only projection adapter and one run-owned acknowledgment presenter. Preserve progression rules, Lv15 eligibility, choices, effects, saves and combat balance. Optional decoration follows MVP acceptance; no new gameplay systems or engine migration.

## Technical Context

| Area | Decision |
|---|---|
| Language/version | GDScript; pinned Godot 4.5 stable, Compatibility renderer |
| Dependencies | Existing Controls, runtime Theme, CanvasItem, Tween, AudioStreamPlayer; no packages |
| Storage | Existing local schema-4 profile; no new fields, writes or migration |
| Platform/type | Offline Windows desktop 2D game; mouse and keyboard |
| Testing | Godot suites, real-input graphical fixtures, source/export checks, paired benchmarks, five-person tasks |
| Performance | Incremental p95 ≤1ms per seed; global p95 ≤16.67ms/p99 ≤25ms reported separately |
| Constraints | Existing 180ms guard; focus/acknowledgment ≤100ms; transitions ≤300ms; previews ≤6s; ≤3 world reward records |
| Scale/art | 3 cards, ≤3 members, 6 heroes/6 branches; 640×360 logical view, nearest integer scaling, 32px actors/64px boss |

Reference acceptance machine: Windows 11, i5-8400, GTX 1050 Ti 4GB, 16GB RAM, SSD, 1920×1080/60Hz; capture uncapped, VSync off, fixed power/driver conditions. Other hardware is diagnostic only. Before the first implementation edit, archive current source/content and export with hashes, pinned engine, fixtures, seeds and host metadata. Retain this baseline for timing, gameplay, performance and human comparisons; do not depend on Git. Capture protocol: [quickstart.md](quickstart.md).

## Constitution Check

Checks against constitution v1.0.0:

| Principle | Pre-research / Post-design | Basis |
|---|---|---|
| I Gameplay First | Compliant / Compliant | Improve existing loop; no roster/content expansion |
| II Modular Architecture | Compliant / Compliant | Services commit; projections read; UI consumes accepted facts |
| III Original IP | Compliant / Compliant | Reuse project art/synthesis; no copied layouts/assets |
| IV Testable Development | Compliant / Compliant | All success criteria mapped; human evidence separate |
| V Pixel Art | Compliant / Compliant | Existing scale/poses; all sizes and grayscale checked |
| VI Performance | Compliant / Compliant | Fixed budgets, reference machine, paired seeds, bounded records |
| VII Scope Control | Compliant / Compliant | No balance/persistence/unlock changes; explicit reward-audio supersession |
| VIII Incremental Delivery | Compliant / Compliant | Three checkpoints with validation and documentation |

Design gates pass; runtime/player acceptance remains open. No constitutional exception.

## Project Structure

### Documentation (this feature)

`specs/007-level-promotion-experience/`: existing `spec.md` and `checklists/requirements.md`; this plan, [research.md](research.md), [data-model.md](data-model.md), [contracts/presentation.md](contracts/presentation.md), [quickstart.md](quickstart.md). `tasks.md` belongs to a later command.

### Source Code and affected files

All changes below are proposed.

| Files | Change |
|---|---|
| `scripts/progression/upgrade_effects.gd`; new `progression_projection.gd` beside it | Pure stat calculation preserving order; per-member display projections |
| `scripts/ui/upgrade_card.gd`, `level_up.gd`, `promotion.gd`, `promotion_preview.gd`; `scenes/ui/level_up.tscn`, `promotion.tscn` | Reusable cards/details, effective stats, six branch examples, compact layout |
| New `scripts/ui/progression_presenter.gd`; `scripts/ui/build_rack.gd` | One acknowledgment ribbon; retain rack icons without competing notices |
| `scripts/core/run_manager.gd`, `app_router.gd` | Bind/dispose presenter and Theme; guarded callbacks; idempotent mounting |
| `scripts/audio/progression_chime.gd`, `combat_audio.gd` | One reward player; priority and discard-on-suppression |
| Existing progression/promotion/audio tests; new `tests/unit/test_progression_projection.gd`; `tests/run_tests.gd`, `script_manifest.gd` | Register projection tests in `progression_polish`; parity, invalid input and lifecycle coverage |
| `tests/progression_polish_graphical_check.gd`, `tests/performance/progression_presentation_check.gd`; `tools/run_validation.ps1`, `run_benchmarks.ps1`, `run_m4_benchmarks.ps1` | Actual speeds/resolutions, exported UI probe, paired captures with explicit build path |
| Dashboard, overview, README, development/validation and art/provenance docs; `specs/002-combat-pacing-audio/contracts/audio.md` | Update checkpoint evidence; annotate entry-audio supersession without rewriting history |

**Structure decision:** Extend current directories. `ChoiceCoordinator`, `PromotionService`, `CharacterFactory`, attacks, pause/speed services, HUD reopening, `CombatFeedback` and profile services remain authoritative reuse/regression dependencies. No combat/data rebalance or debug-panel scene change.

## Components and interaction flow

1. **Contextual choices:** Snapshots combine offered ID/rank, living recipients and effective values using shared pure derivation. Preserve healing/status/Echo semantics. Cards show leader benefit plus recipients; mouse/keyboard Details exposes conditions, consumes no choice, adds no pause token and restores focus on close. Retain arrows/Enter and 1–3.
2. **Branch comparison:** Both branches, selected-member comparison, Confirm and Later remain visible. Preserve the full-height sword canvas; extend isolated bow/mage drawings. Use existing service reasons plus token/member identity; unavailable branches are inspectable with disabled commitment. Keep Later/HUD flow.
3. **Accepted feedback:** Only `progression_applied` triggers success. A run-owned CanvasLayer 21 ribbon uses reserved layout space, ignores input and stays below DEV/loading. Retain the latest promotion identity across choices; ordinary success uses a separate compact slot. Expire after 42 active ticks on return to play. Covered UI hides it without replaying its reveal. Existing world feedback stays one/member, three maximum.

The coordinator alone commits and transfers pause tokens. Finish the active choice; then retain existing promotion priority and party order. Callbacks carry mounted run/generation/offer identity; stale or repeated inputs produce no success. UI never sets battle speed, releases another owner's token or waits for animation/audio completion.

## Animation and audio approach

Reuse the runtime Theme from `app_router.configure_theme`, current symbols/silhouettes and sword helpers. Keep 180ms card reveal plus existing 45ms stagger (last completion 270ms), focus ≤100ms and transformation ≤300ms. Use monotonic wall time / time-scale-independent node-bound Tweens; cancel on replacement/disposal. Preview loops ≤6s stop while hidden. Preserve nearest sampling, integer drawing and existing pose conventions; no fullscreen flash, shake, slow motion or new shader/particle pipeline.

Reuse cached original chimes and existing entry stream in one physical reward voice: promotion > upgrade > entry. No deferred queue; mute/focus/manual/DEV interruption discards playback. FR-011 supersedes the older **entry-cue FIFO only**; combat slots 1–7 retain their rules. See [presentation contract](contracts/presentation.md).

## Delivery and test strategy

| Increment | Checkpoint before proceeding |
|---|---|
| 1. Projections + cards | Catalog parity/immutability, seeded offers; both input methods/all windows (SC-001/002/004/009) |
| 2. Branch comparison + reveal | All heroes/branches, Lv14/15, Later, retained HP/counters; examples/grayscale/significance (SC-002/003/004/009) |
| 3. Coordinated feedback + lifecycle | Ten upgrades/three promotions at actual 1×/2×/4×; overlapping pauses, restarts, one voice, no added wait; exports/performance/listening/natural run (SC-005–010) |

Each increment requires pinned import/parse, affected suites including `debug_panel`, playable graphics and documentation updates. Final gate includes `-M4 -Graphical -Export`, actual-release debug denial and the expanded progression fixture in both exports. Human and sustained-performance gates cannot be replaced by headless assertions. Procedures: [quickstart.md](quickstart.md).

## Risks and limitations

- Compact layout can clip details or sword geometry; verify all windows before decoration.
- Pure derivation extraction needs parity and seed/decision equivalence before UI integration.
- Replace only the explicitly superseded entry-FIFO assertions; protect combat mixing.
- `project.godot` advertises 4.7 while tooling pins 4.5: validate with 4.5 and report incompatibility; do not migrate implicitly.
- Whole-game performance and natural Lv15 reachability remain open. Missing reference hardware/player evidence stays pending; no XP tuning is authorized.

## Complexity Tracking

No violations. Two small new runtime components address required behavior; other work extends existing systems.
