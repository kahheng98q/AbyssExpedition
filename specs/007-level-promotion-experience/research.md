# Technical Research: Level Up & Class Promotion Experience

**Date**: 2026-10-26 | **Status**: Design decisions; no implementation or runtime validation.

The [design brief](../../docs/polish/level-up-promotion/RESEARCH_BRIEF.md) supplies the player-experience priorities and game/player-feedback sources. This document resolves implementation questions against the current source. Recommendations below are project decisions, not claims that reference games use this architecture.

## 1. Truthful comparisons without a second rules engine

**Decision:** Extract the calculation in `scripts/progression/upgrade_effects.gd::derive` into a pure function returning a fresh StatBlock. Keep the existing mutation wrapper and operation order. A small `progression_projection.gd` adapter supplies immutable display snapshots using that function. Promotion baselines come from `CharacterFactory.progression_stats(definition, target_profession, 1)`.

**Rationale:** Live `derive` also writes health maximum. Applying/reverting upgrades or promotions for a preview would mutate gameplay. Shared stacks apply only to living members, and individual effects can exclude companions. Healing must preserve effect order and clamping. Damage labels mean character-stat damage, not DPS: live attack execution also applies companion scaling and activation passives; querying the latter can increment a counter.

**Alternatives:** Reject UI-owned arithmetic, temporary live mutations, and spawning combat actors for scalar comparisons. Keep effect/count/condition descriptions for Echo, burn and frost rather than inventing damage estimates. Preserve the offer service's existing leader-capability eligibility, sorted IDs and sampling without replacement.

## 2. Reuse the existing selection boundary

**Decision:** Retain `ChoiceCoordinator`, `PromotionService` and pause ownership. Capture mounted run plus generation in upgrade callbacks, matching the existing promotion callback. Make repeated mounts of the same live choice idempotent.

**Rationale:** `app_router.gd::show_choice` currently closes over mutable `app.run`; a new run can reuse offer IDs. Duplicate deferred presentation can also rebuild an unchanged screen and restart its guard. The coordinator already commits before emitting `progression_applied`, prioritizes eligible promotions in party order, and transfers pause ownership without an unpaused gap.

**Alternatives:** Reject a new queue, screen-owned pause tokens and an animation-controlled commit. Unavailable branches use existing service reasons: inactive run, absent/downed/already-promoted member, below Lv15 or foreign branch; no new branch unlock mechanic.

## 3. Bounded illustrations and a durable acknowledgment

**Decision:** Extend `promotion_preview.gd` with isolated bow/mage drawings driven by read-only profession data. Preserve the sword example's geometry and six-second timing. Add one run-owned, noninteractive `ProgressionPresenter` at CanvasLayer 21, above ModalHost 20 and below loading 50 / DEV 100; reserve its compact ribbon in choice layouts.

**Rationale:** Existing build-rack notices sit behind the opaque modal and are overwritten by any accepted upgrade. A run-owned presenter survives replacement of choice screens without becoming a second gameplay controller. Existing sword preview is already independent of actors/RNG; its 156px drawing height must not be cropped again. Bow examples must include the ordinary shot alongside Sharpshooter's fifth volley; Star Hunter shows ricochet/delayed impact. Mage examples show alternating fire/frost versus impact/pull zones.

**Alternatives:** Reject live attack simulation, per-card SubViewports, a new fullscreen cinematic and shrinking the sword canvas. Native Control drawing supports cached draw commands with explicit redraw; this supports a small bounded illustration without many effect nodes. [Godot 4.5 custom drawing](https://docs.godotengine.org/en/4.5/tutorials/2d/custom_drawing_in_2d.html).

## 4. Reading time, pause and one reward voice

**Decision:** UI uses monotonic wall time and node-bound, pause-processing Tweens with time-scale ignored. World feedback keeps existing active-tick expiry. Extend `ProgressionChime` into the single reward player, including the existing level-entry cue delegated by `CombatAudio.present_level`; retain generation/offer deduplication there. Promotion outranks upgrade, which outranks entry. Suppressed cues are discarded.

**Rationale:** Production speed changes both `Engine.time_scale` and physics ticks, so changing time scale alone is not a sufficient test. Godot supports independent Tween pause/time-scale behavior; process modes alone do not implement the project's token policy. [Tween](https://docs.godotengine.org/en/4.5/classes/class_tween.html), [pause/process modes](https://docs.godotengine.org/en/4.5/tutorials/scripting/pausing_games.html).

**Compatibility decision:** FR-011 explicitly supersedes only the level-entry FIFO, non-interruption and pause/resume-tail behavior in [002 audio contract](../002-combat-pacing-audio/contracts/audio.md). Remove deferred entry playback; keep combat allocator slots 1–7 and their rules unchanged, leaving legacy slot 0 reserved/inactive. Update the affected FIFO assertions with no-stale/one-voice tests; do not rewrite historical evidence. This is presentation behavior, not balance.

**Alternatives:** Two independently playing entry/success voices violate the new cap; buffering success violates no-stale playback. Reuse cached original synthesized success streams and existing entry stream/buses. Explicit stop/cleanup is required because interrupted AudioStreamPlayer playback does not emit `finished`. [Godot 4.5 AudioStreamPlayer](https://docs.godotengine.org/en/4.5/classes/class_audiostreamplayer.html).

## 5. Verification gaps and fixed limits

**Decision:** Extend existing fixtures, add projection parity coverage, and freeze a paired source/build baseline before implementation. Test real speed actions, all three specified window sizes and source/debug-export/release UI. Keep performance and human acceptance separate.

**Evidence:** `progression_polish_graphical_check.gd` currently uses 1371×813, not the required 1371×777, and sets time scale directly. `run_validation.ps1` does not currently export the complete progression-polish fixture. `run_benchmarks.ps1` hardcodes the old M4 executable; add an explicit benchmark build path with hash evidence. Existing [006 evidence](../../docs/validation/progression-polish-20261022/results.md) does not close human/performance gates, and [004 evidence](../../docs/validation/run-level-promotion/results.md) does not establish natural Lv15 reachability.

**Alternatives:** Source-only screenshots, a shorter smoke capture or XP injection cannot establish export, sustained performance or natural-run acceptance. Pinned Godot 4.5 remains authoritative despite the current `project.godot` 4.7 feature marker; run the pinned import gate and report any incompatibility rather than silently migrating the engine.

All design questions are resolved. Hardware measurements, listening and human playtests remain future execution gates, not claimed results.
