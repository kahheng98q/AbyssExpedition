# Tasks: Level Up & Class Promotion Experience Polish

**Input**: `specs/007-level-promotion-experience/` — `spec.md`, `plan.md`, `research.md`, `data-model.md`, `contracts/presentation.md`, `quickstart.md`; `.specify/memory/constitution.md` v1.0.0.
**Generated**: 2026-10-26. **Status**: Foundation complete; T001–T012 checked. US1–US3 and full 007 acceptance remain open; see `docs/validation/level-promotion-experience/foundation-v2/results.md`. Existing 001–006 task/evidence records remain unchanged.

## Format and paths

`- [ ] Tnnn [P?] [USn?] Action with exact repository-relative file paths`.
`[P]` permits only the explicitly described same-stage, different-file work after prerequisites finish; it does not authorize concurrent shared-file edits or concurrent game/export/capture processes. New paths are explicitly identified below. This is the existing offline Godot 4.5/GDScript project, not a new project scaffold. No packages, new progression rules, balance changes, permanent levels, save fields or engine migration.

**Tests are required here** by FR-021, SC-002/004/005/007–009 and constitution IV. Add regression assertions before the corresponding change; demonstrate the missing behavior fails, while retaining passing baseline cases. A test that cannot run remains unverified. UI tests use real input, not direct invocation as a substitute for mouse/keyboard acceptance.

## Phase 1: Setup (baseline and reproducible evidence)

**Purpose**: Freeze the actual current game before the first implementation edit. No gameplay or presentation edits in this phase. New evidence root: `docs/validation/level-promotion-experience/`; use fresh subdirectories for each execution.

- [X] T001 Audit the current interfaces in `scripts/progression/upgrade_effects.gd`, `scripts/core/choice_coordinator.gd`, `scripts/core/app_router.gd`, `scripts/audio/combat_audio.gd` and `scripts/audio/progression_chime.gd`; record authoritative methods/signals, schema-4 invariants, existing fixture gaps, engine-marker mismatch and FR-001–021/SC-001–010 evidence destinations in new `docs/validation/level-promotion-experience/acceptance.md` without changing source.
- [X] T002 Before any implementation edit, archive `project.godot`, `default_bus_layout.tres`, `scripts/`, `scenes/`, `data/`, `assets/`, `tests/`, relevant `tools/` and matching pinned engine/export-template identities under new `builds/baselines/007-level-promotion-experience/`; create current debug/release exports using `tools/run_validation.ps1`, retain SHA-256 source/executable/pack inventories and freeze seed/decision inputs 101/202/303 in new `docs/validation/level-promotion-experience/baseline/manifest.json`. Check actual bus filename before archiving; record failures, do not substitute an old milestone executable or real profile.
- [X] T003 Freeze paired capture protocol in new `docs/validation/level-promotion-experience/baseline/protocol.md`: retain baseline screenshots/audio, identical valid-input traces and state digests for 10 upgrades/3 promotions; specify reference Windows 11/i5-8400/GTX 1050 Ti 4GB/16GB/SSD/1080p60, host/driver/power/renderer/audio metadata, VSync off, uncapped rendering, workload floors, 30s active warmup/120s sampling and dense 2s settling/150 frames/discard first 30. Hash any validation-only adapters, prove they do not change gameplay/presentation and apply identical adapters to both versions before paired captures; missing reference hardware stays pending.
- [X] T004 [P] Freeze the five-player task script, answer keys, first-response/timing fields, randomized 10-cue listening order, color/grayscale branch stimuli, 10 danger images and counterbalanced baseline/new comparison order in new `docs/validation/level-promotion-experience/human/protocol.md`; preserve actual baseline stimuli from T002, and define natural Lv15 recording with no XP injection, coaching or rule changes (SC-001/003/006/010).
- [X] T005 Run the pinned import/parse/content and affected-suite baseline command from `specs/007-level-promotion-experience/quickstart.md` via `tools/run_validation.ps1`, including automatic `debug_panel`, and current source graphical checks; record actual command/results/limits in new `docs/validation/level-promotion-experience/baseline/results.md`. Update `docs/development.md`, `docs/game-development-dashboard.html`, `docs/IMPLEMENTATION_OVERVIEW.md` and `README.md` to link the planned feature/baseline without implying 007 implementation or human/performance acceptance.

**Checkpoint**: Immutable source/export identities and comparison protocol exist; import/parse/runtime blockers must be resolved before implementation. Missing paired baseline blocks comparison acceptance. Unavailable human/reference-machine evidence remains explicitly pending and does not become a pass.

## Phase 2: Foundational (shared read-only seams and choice identity)

**Purpose**: Share actual calculation rules and secure mounted identities without changing gameplay outcomes. All stories depend on this phase.

- [X] T006 Add pure-derivation parity tests in `tests/unit/test_configured_upgrades.gd` and `tests/unit/test_run_upgrades.gd`: retain numeric operation/stack iteration order, percent-on-baseline then flat/contract bonuses, hero-only exclusions and detached return values; compare the proposed pure seam with frozen authoritative fixtures before extracting it from `scripts/progression/upgrade_effects.gd`.
- [X] T007 [P] Add mount/submit regression tests in `tests/integration/test_progression_polish.gd`: same identity is mounted once; context refresh preserves armed time; a new offer starts one 180ms guard; stale run/generation, reused offer ID, duplicate/foreign IDs and repeated submission cannot commit or emit success; rejection retains choice/pause and restores usable focus.
- [X] T008 Extract a pure stat-returning calculation in `scripts/progression/upgrade_effects.gd` taking copied baseline/stacks, catalog, companion flag and contract bonuses; keep existing `derive(actor, progression)` as the mutation wrapper with identical order and health-maximum behavior, and no changed live effects or RNG calls (T006).
- [X] T009 Introduce new `scripts/progression/progression_projection.gd` with shared ChoiceIdentity/MemberGrowthSnapshot value records, copied mutable fields and read-only Resource references; enforce data-model constraints verbatim: "Existing run identity; both must still match before submission", "Upgrade or promotion", "Existing authoritative choice identity, not a new gameplay counter", "Required for promotion; checked against current coordinator ownership", and "Copy of current authoritative options; never sampled by presentation". Capture on mount/member/accepted-state changes, exclude dead/removed recipients, never invoke live derivation/activation callbacks, and never own actors, RNG, pauses or profile writes.
- [X] T010 Harden `scripts/core/app_router.gd` choice callbacks to capture the mounted run, generation, offer/revision, member/token and copied options; reuse unchanged screens and refresh context without resetting their guard. Enforce "Invalid/duplicate option IDs are not silently repaired or rerolled: retain the active pause, disable unsafe submission and report the invalid view for diagnosis" from `specs/007-level-promotion-experience/data-model.md`; coordinator/service validation remains authoritative (T007, T009).
- [X] T011 Register new runtime projection script in `tests/script_manifest.gd`; create new `tests/unit/test_progression_projection.gd` and register it in the `progression_polish` suite in `tests/run_tests.gd`, initially covering snapshot copying and invariance of RNG, offers, ranks, HP/stats/class, cooldown/activation counters, pause tokens and profile bytes.
- [X] T012 Run pinned `tools/run_validation.ps1` with `-OnlySuites progression_polish,run_promotion,abilities,integration_m2,combat_audio,combat_feedback,pacing,replay,persistence,unit -Graphical -DummyAudio` and a fresh `docs/validation/level-promotion-experience/foundation-v1/` evidence directory; record actual results and update `docs/development.md`, `docs/game-development-dashboard.html`, `docs/IMPLEMENTATION_OVERVIEW.md`, `README.md` and this `specs/007-level-promotion-experience/tasks.md`. Check offline links and preserve App-owned DEV singleton/source launcher.

**Checkpoint**: Pure derivation and identity regressions pass, current game remains playable. Do not proceed past import/parse/runtime/integration failures. Dummy audio establishes lifecycle only.

## Phase 3: User Story 1 — Understand and claim a useful upgrade (P1)

**Goal**: Truthful contextual cards and accessible details, with unchanged choices and controls.
**Independent test**: Every catalog upgrade in solo/mixed parties, base/promoted members, prior modifiers, full/partial HP and caps; compare displayed precision with a separately committed fixture and complete the same choices using mouse only and keyboard only.

### Tests first

- [ ] T013 [P] [US1] Extend `tests/unit/test_progression_projection.gd` with every-upgrade before/after parity and inspection-immutability cases: leader nonapplicability, living/companion recipients, additive baselines, ordered healing/clamp/no revival, maximum ranks, burn/frost caps/refresh and melee/projectile Echo. Compare character-stat damage only, never hypothetical hit damage/DPS (SC-002/009).
- [ ] T014 [P] [US1] Extend `tests/integration/test_progression_polish.gd` for mouse/keyboard details open-close with focus restoration, no additional pause/choice consumption, blocked underlying 1–3/Enter while details open, hover/focus agreement, held-key/click-key double-submit and rejected submission recovery (SC-004/005).

### Implementation

- [ ] T015 [US1] Implement UpgradeCardView/MemberEffectComparison in `scripts/progression/progression_projection.gd` using T008 and hypothetical copied stacks; enforce "at most three short primary effect lines", "numeric before/after plus unit/precision, or a nonnumeric status/count comparison" and "Healing simulates configured effects sequentially on detached HP values with actual clamp/no-revival behavior." Show exclusion reasons and affected recipients when the leader cannot benefit; derive no offer eligibility, rarity or synergy rules (T013).
- [ ] T016 [US1] Consume projected identity/role, original existing icon, rank/cap/repeatability, recipients and meaningful before→after benefit in `scripts/ui/upgrade_card.gd`; keep Button semantics and noncolor focus, retain ≤3 primary effect lines beyond labels, format bounded/large values without clipping, and retain 180ms reveal/≤45ms stagger and ≤100ms focus response.
- [ ] T017 [US1] Add mouse/keyboard-reachable per-member Details in `scripts/ui/level_up.gd` and `scenes/ui/level_up.tscn` using projected conditions; closing restores initiating focus, Details owns no gameplay pause, underlying shortcuts cannot submit, and no extra confirmation is introduced. Preserve three cards/1–3/arrows/Enter and reserve the contract's compact bottom acknowledgment space within 640×360 (T014–T016).
- [ ] T018 [US1] Integrate refreshed card snapshots and service rejection reasons into `scripts/core/app_router.gd` and `scripts/ui/level_up.gd`; refresh live context without remounting/resetting the guard, and produce no accepted feedback until authoritative `progression_applied` (T010, T017).
- [ ] T019 [US1] Extend `tests/progression_polish_graphical_check.gd` with actual mouse-only/keyboard-only card/detail tasks at 1280×720, 1920×1080 and 1371×777 while retaining useful 1371×813 coverage; measure line count, unclipped bounds, DEV clearance, ≥4.5:1 text/≥3:1 focus boundaries, focus ≤100ms and last card reveal ≤270ms (SC-004).
- [ ] T020 [P] [US1] Extend `tests/integration/test_replay.gd` to compare fixed seed 101/202/303 offer lists, ordered accepted upgrade decisions and gameplay digests against T002 baseline inputs with previews/details/audio enabled and disabled; inspection must not alter sampling, caps, exclusions or effects (FR-001/019).
- [ ] T021 [US1] Run T012's affected suites plus the extended source graphical fixture through `tools/run_validation.ps1`, saving fresh `docs/validation/level-promotion-experience/us1-v1/` logs/captures; verify real mouse/keyboard controls and source DEV/F9 at all required sizes, distinguish Dummy-audio coverage from listening and retain failures (SC-002/004/009).
- [ ] T022 [US1] Record the US1 SC-001 task results using `docs/validation/level-promotion-experience/human/protocol.md` in new `docs/validation/level-promotion-experience/human/us1.md`: five uncoached players, stat/Echo/status-or-recovery, ≥4/5 explain effect/recipients/limit within 10s for every task; absent participants remain pending, never inferred from projection tests.
- [ ] T023 [US1] Document card/detail design, original asset reuse and screenshot provenance in `docs/visual-design/progression-polish.md` and `docs/art-direction.md`, and record actual commands/results, failed/unexecuted cases and remaining SC-001 gaps in new `docs/validation/level-promotion-experience/us1-v1/results.md`.
- [ ] T024 [US1] Update `docs/game-development-dashboard.html`, `docs/IMPLEMENTATION_OVERVIEW.md`, `README.md`, `docs/development.md` and this `specs/007-level-promotion-experience/tasks.md` for the US1 checkpoint; keep restrained offline styling, a short dated What's New, real screenshots/relative paths and distinct implemented/verified/human-pending statuses.
- [ ] T025 [US1] Close the US1 checkpoint in `docs/validation/level-promotion-experience/acceptance.md`: map FR-001–004/014–017/019 and SC-001/002/004/009 to T013–T024 evidence; repair blocking logic/graphical regressions before US2 while preserving honest pending human status.

## Phase 4: User Story 2 — Choose and feel a new class identity (P1)

**Goal**: Effective branch comparisons, all six illustrated branches and an immediate accepted transformation, with existing Lv15/Later/run-only rules.
**Independent test**: All six heroes at Lv14/Lv15/above, each existing branch, solo/three-member mixed parties, promoted/prior-upgrade contexts and read-only roster paths; inspect/confirm/defer/reopen, verify combat behavior/HP/counters and fresh-run reset. Exercise identity retention through subsequent upgrades.

### Tests first

- [ ] T026 [P] [US2] Extend `tests/unit/test_progression_projection.gd` for all heroes/two branches with retained modifiers, prospective effective HP capacity/damage/reach and detached HP-ratio explanation; assert outside-run baselines have no commit identity, and projection never instantiates an actor, applies a class, resets counters or writes health/profile (SC-002/009).
- [ ] T027 [P] [US2] Extend `tests/integration/test_promotion_preview.gd` for sword geometry/timing preservation, bow/mage normal-plus-fifth Resource-driven examples, ≤6s cycles, grayscale shape/text identity, maximum two visible examples and hidden-stop/reset; snapshot expedition/RNG/counter invariants (FR-006).
- [ ] T028 [P] [US2] Extend `tests/integration/test_run_promotion.gd` for all six heroes, Lv14 rejection/Lv15 availability, current member/token ownership, party order, Later/HUD, late-join/remove-readd and downed/foreign/already-promoted rejection; preserve HP ratio/passives/upgrades/cooldown/activation state, in-flight committed effects and BASE/Run Lv1 next-run reset.
- [ ] T029 [US2] Extend `tests/integration/test_progression_polish.gd` for accepted-only transformation and branch identity persistence through the next choice, fallback when pre-submit identity is absent, no success for rejection/Later/read-only, and no additional wait/pause/confirm step (SC-003/005/007).

### Implementation

- [ ] T030 [US2] Implement PromotionComparisonView in `scripts/progression/progression_projection.gd`: "exactly two existing branch IDs" and "Outside a run, omit commit identity and explicitly label values as baselines." Use `CharacterFactory.progression_stats(..., branch, 1)` plus the shared pure seam, service availability reasons and retained-upgrades/passives/HP-ratio/expedition-only wording; snapshot eligibility never authorizes commitment (T026).
- [ ] T031 [US2] Extend isolated `scripts/ui/promotion_preview.gd` drawings with copied visual/weapon/ability parameters for bow normal/fifth volley/ricochet-delayed impact and mage alternating fire-frost/impact-pull zones; retain existing sword 156px canvas/content/timing. Enforce "cycle ≤6s", "Maximum two visible branch illustrations; hidden examples stop and reset safely" and no expedition actor/damage/RNG/audio reference (T027).
- [ ] T032 [US2] Replace non-sword actor-based presentation in `scripts/ui/promotion.gd` with T031 illustrations and T030 comparisons; keep both branches, selected-member effective values, Confirm/Later and reserved acknowledgment ribbon visible within `scenes/ui/promotion.tscn`'s 640×360 layout. Preserve branch 1/2 selection, keyboard navigation and inspectable unavailable/read-only branches with disabled Confirm.
- [ ] T033 [US2] Create new `scripts/ui/progression_presenter.gd` as one run-owned CanvasLayer 21/input-ignoring ribbon inheriting runtime Theme, with a bounded latest-promotion slot and copied pre-submit visual identity. Enforce "populated only after accepted `progression_applied(kind, id, actor_id)`", "A newer promotion replaces the latest promotion slot" and "Presentation serials are never saved or used for gameplay ordering." Reveal base→branch within 300ms, retain branch/member across queued choices and show authoritative accepted identity if before-state is unavailable (T029).
- [ ] T034 [US2] Bind/dispose the presenter once in `scripts/core/run_manager.gd`, capture pre-submit comparison and Theme in `scripts/core/app_router.gd`, and register it in `tests/script_manifest.gd`; leave authoritative commit/coordinator pauses intact, keep layer below loading 50/DEV 100, cancel Tweens/disconnect on finish/restart/generation mismatch, and do not mount a DEV copy (T033).
- [ ] T035 [US2] Extend `tests/progression_polish_graphical_check.gd` with all-family branch selection/normal-fifth examples, effective comparison text, disabled read-only Confirm, Later/HUD reopening, retained identity through a subsequent upgrade, muted operation and full sword canvas at all required windows; measure reveal ≤300ms and confirmation available after existing guard without waiting for example completion.
- [ ] T036 [US2] Run affected suites, existing sword preview checks and extended source graphical checks using `tools/run_validation.ps1` with fresh `docs/validation/level-promotion-experience/us2-v1/` evidence; compare actual post-promotion stats/HP/counters to projections and baseline digests, checking DEV/F9 over branch UI (SC-002/004/009).
- [ ] T037 [US2] Execute the fixed five-player color/grayscale branch and counterbalanced significance tasks from `docs/validation/level-promotion-experience/human/protocol.md`, recording new `docs/validation/level-promotion-experience/human/us2.md`: ≥4/5 distinguish each family after a ≤6s cycle, all five know run-only lifetime and ≥4/5 rate revised promotion more significant; unavailable evidence remains pending (SC-003).
- [ ] T038 [US2] Update `docs/visual-design/progression-polish.md` and `docs/art-direction.md` with original silhouette/example/reveal conventions, scale/timing, real screenshots and provenance, preserving sword design and labeling illustrations separately from live damage.
- [ ] T039 [US2] Record US2 commands/build identity/seeds, actual projection/preview/input results and pending player checks in new `docs/validation/level-promotion-experience/us2-v1/results.md`; update the FR-005–009/015–017/019 and SC-002/003/004/007/009 mappings in `docs/validation/level-promotion-experience/acceptance.md`.
- [ ] T040 [US2] Update `docs/game-development-dashboard.html`, `docs/IMPLEMENTATION_OVERVIEW.md`, `README.md`, `docs/development.md` and this `specs/007-level-promotion-experience/tasks.md` for the US2 checkpoint, keeping actual promotion tree/gallery and historical evidence; verify offline links/assets.
- [ ] T041 [US2] Close the US2 runtime checkpoint in `docs/validation/level-promotion-experience/acceptance.md` only after affected logic/source graphics and no-wait/lifecycle assertions pass; record any missing human/reference checks separately and fix blocking regressions before coordinated-feedback integration.

## Phase 5: User Story 3 — Enjoy responsive rewards without losing combat flow (P2; required MVP)

**Goal**: Bounded accepted feedback, one reward voice, safe queues/pauses/speeds and reliable cleanup.
**Independent test**: One and ten upgrades, three queued promotions then upgrades and one pickup crossing Lv15 at normal and actual DEV 1×/2×/4×; manual/focus/event/rescue/DEV cover, mute, held/duplicate input, stale callback/restart and return to play. Assert no gameplay progress between choices.

### Tests first

- [ ] T042 [P] [US3] Extend `tests/integration/test_progression_polish.gd` with separate bounded upgrade/promotion slots, promotion retention, covered static restore without reveal replay, acknowledgment ≤100ms, 42 active-tick expiry after play resumes, no old-run tails, no extra pause/speed writes and bounded world records (SC-005/007).
- [ ] T043 [P] [US3] Extend `tests/integration/test_combat_audio.gd` for single physical reward voice, promotion>upgrade>entry interruption/discard rules, stale finished callback, mute/manual/focus/DEV/event/rescue suppression, no replay on resume/rebind/exit, original cached ≤0.55s success streams and entry Resource/gain/bus. Replace only superseded entry-FIFO/noninterruption/resumed-tail assertions; retain combat slot 1–7 priorities/merge/pause regressions (FR-011).
- [ ] T044 [P] [US3] Extend `tests/integration/test_choice_pause.gd` with ten upgrades/three member promotions, active-choice-first then existing promotion priority/party order, single pickup crossing Lv15 and overlapping manual/focus/event/rescue/DEV tokens; invoke `scripts/debug/battle_speed_controller.gd` production actions for actual 1×/2×/4× and restore through the same service, asserting frozen tick/motion/damage/cooldowns across every pause transfer.

### Implementation

- [ ] T045 [US3] Complete `scripts/ui/progression_presenter.gd` with separate fixed-size latest-upgrade/promotion slots and immediate accepted acknowledgment: "Ordinary upgrades can replace the upgrade slot but not the promotion slot." Hide/suspend on manual/focus/DEV cover; return to static identity without replay; expire at 42 active ticks after resumption, stop/reset on disposal and leave world records at one/member, three total (T042).
- [ ] T046 [US3] Adjust `scripts/ui/build_rack.gd`, `scripts/core/run_manager.gd` and `scripts/core/app_router.gd` to retain actual stack-sourced icons while removing competing notices; keep presenter binding idempotent, accepted facts separate from requests, choice layouts' reserved ribbon clear, and callbacks inert after leave/results/retry/new-run generation change.
- [ ] T047 [US3] Extend `scripts/audio/progression_chime.gd` as the only reward AudioStreamPlayer with `max_polyphony = 1`, priority/serial/permitted state and "no pending queue"; accepted promotion replaces any reward, upgrade replaces entry/upgrade but is discarded during promotion, entry is discarded during success. Stop/discard on every suppression and disposal; stale completion cannot clear replacement state; cache original PCM once and keep success ≤0.55s (T043).
- [ ] T048 [US3] Delegate mounted-offer/generation-deduplicated entry requests from `scripts/audio/combat_audio.gd` to T047; leave legacy slot 0 reserved/inactive and slots 1–7 unchanged. Add a narrow FR-011 supersession note in `specs/002-combat-pacing-audio/contracts/audio.md` identifying entry FIFO/noninterruption/resumed tails only; preserve historical reports and all unrelated audio assertions.
- [ ] T049 [US3] Audit/correct screen-bound wall-time and cleanup behavior in `scripts/ui/progression_style.gd`, `scripts/ui/upgrade_card.gd`, `scripts/ui/level_up.gd`, `scripts/ui/promotion.gd` and `scripts/ui/promotion_preview.gd`; use node-bound time-scale-independent Tweens/monotonic time, stop hidden preview work, keep 180ms guard/≤45ms stagger/≤100ms focus/≤300ms transitions and do not acquire gameplay pauses or change speed.
- [ ] T050 [US3] Extend `tests/progression_polish_graphical_check.gd` for real-input queued/overlapping pause/restart tests and actual speed actions, all three required windows, danger-warning visibility and muted accepted identity. Compare identical T003 valid-input traces to baseline for zero added mandatory waits/confirm steps, frozen world state, ≤100ms acknowledgment and noncolor focus; restore speed with the production service (SC-004/005/007).
- [ ] T051 [US3] Extend `tools/run_validation.ps1` to run the complete progression graphical fixture through an external harness in both new exported debug and actual release builds, retaining source coverage, watchdog/error capture and existing release debug-action denial. Release probes use normal legal gameplay fixtures and assert denial rather than invoking DEV to manufacture eligibility; debug-only speed cases are explicitly separated.
- [ ] T052 [US3] Extend `tests/performance/progression_presentation_check.gd` for paired seeds 101/202/303, 1920×1080, 300 stationary enemies/three members and separate quiet/accepted-upgrade/accepted-promotion modes through actual subscriptions. Retain identical 2s settling/150 frames/discard first 30, raw sample/count output, bounded records/cleanup, no screenshots during timed frames and explicit paused-source diagnostic labeling; apply frozen measurement adapters identically to archived baseline (T003).
- [ ] T053 [P] [US3] Add validated optional `-BuildDirectory` to `tools/run_benchmarks.ps1`, forward from `tools/run_m4_benchmarks.ps1` and cover path selection/rejection/default compatibility in `tests/unit/test_benchmark_contract.gd`; retain the default M4 path but record the chosen executable/pack hashes, source/build kind and workload-floor assertions so final captures cannot silently measure an old binary.
- [ ] T054 [US3] Run affected suites/source graphical coverage through `tools/run_validation.ps1` into fresh `docs/validation/level-promotion-experience/us3-v1/`; verify queue ordering/active ticks, reward priorities/suppression, cleanup, warning visibility and existing App-owned DEV/F9 on paused choices, menus, guild, selection, combat, results and restarts. Record Dummy-audio limits and current unexecuted export/performance/human checks.
- [ ] T055 [US3] Update `docs/game-development-dashboard.html`, `docs/IMPLEMENTATION_OVERVIEW.md`, `README.md`, `docs/development.md`, `docs/developer-debug-panel.md` where affected and this `specs/007-level-promotion-experience/tasks.md`; create `docs/validation/level-promotion-experience/us3-v1/results.md`, verify offline assets/links and preserve the manual DEV smoke checklist/current-source `Play Debug.cmd` launcher.
- [ ] T056 [US3] Close the US3 runtime checkpoint in `docs/validation/level-promotion-experience/acceptance.md`, mapping FR-008/010–021 and SC-004–009 to actual evidence and resolving blocking failures; list paired performance, exported probes and human listening/natural-run gates still required by Phase 6.

## Phase 6: Polish & Cross-Cutting Acceptance

**Purpose**: Validate the complete required MVP without expanding scope. Optional icon relationship highlighting/anticipation/timbre decoration is deferred until all required MVP criteria pass; no optional implementation task is authorized by this list.

- [ ] T057 Run `tools/run_validation.ps1` from repository root after T051 with `-M4 -Graphical -Export -DummyAudio -BuildDirectory builds/windows/level-promotion-experience-final-v1 -EvidenceDirectory docs/validation/level-promotion-experience/final-v1`; retain pinned import/content/full regression, all-source graphics, extended progression graphics in both fresh exports, exported DEV accessibility and actual-release initialization/action denial. Failures/watchdogs/blocked export are not passes; preserve real-profile isolation.
- [ ] T058 Run the documented non-Dummy source/debug-export/release visual/audio smoke using `Play Debug.cmd` and T057 builds; preserve current-source launcher, execute `docs/developer-debug-panel.md` checklist and record actual scope in new `docs/validation/level-promotion-experience/manual-smoke.md`. Check audible distinction, silence for rejection/Later/read-only and suppression/no-replay; scripted or Dummy output cannot count as human listening.
- [ ] T059 Execute paired actual-release sustained captures through `tools/run_m4_benchmarks.ps1 -Release -BuildDirectory <archived-baseline-or-T057-build> -EvidenceDirectory <fresh-evidence-path>` for both versions, per `specs/007-level-promotion-experience/quickstart.md`; retain seeds 101/202/303, 100 enemies+boss, ≥30 effects/100 moving projectiles/500 XP objects, two companions and maximum-corruption warnings, 30s active warmup/120s active sampling, raw samples/hashes/host metadata in `docs/validation/level-promotion-experience/performance/`. Reference-machine absence is diagnostic/pending, never reference acceptance.
- [ ] T060 Run paired dense source captures with pinned Godot and `tests/performance/progression_presentation_check.gd`, passing `-- --output <fresh-existing-evidence-directory>`, against archived/current source for every seed/mode; record in `docs/validation/level-promotion-experience/performance/dense/` actual accepted subscriptions, one/member/three total bounded records and cleanup, 1920×1080 and unchanged sampling. Keep these paused diagnostics separate from sustained actual-release results.
- [ ] T061 Compare each paired seed/mode's `new p95 − baseline p95 ≤1ms`, retain all first results and separately report global sustained p95 ≤16.67ms/p99 ≤25ms in new `docs/validation/level-promotion-experience/performance/results.md`; do not average away failures, substitute short smokes or claim overall performance from incremental success (SC-008).
- [ ] T062 Execute final SC-001/003 five-player understanding/branch tasks using `docs/validation/level-promotion-experience/human/protocol.md`, retaining T022/T037 evidence only if final stimuli/behavior still match; record per-task thresholds, color/grayscale results, run-only understanding and counterbalanced significance in new `docs/validation/level-promotion-experience/human/final-understanding.md`, or explicitly leave missing evidence pending.
- [ ] T063 Execute SC-006 randomized ten-cue and counterbalanced feedback tests, with ≥4/5 listeners scoring ≥8/10 and preferring revised feedback, plus all five identifying accepted outcomes muted; record first responses, audio conditions and failures in new `docs/validation/level-promotion-experience/human/listening.md`. No success on rejected/canceled actions and no suppressed replay must also have automated evidence.
- [ ] T064 Record at least one human natural expedition reaching Lv15 without XP injection/rule changes, showing upgrade→promotion→combat, plus five-player dense danger/active-character recognition (≥4/5 score ≥8/10) in new `docs/validation/level-promotion-experience/human/natural-run.md`; if Lv15 cannot be reached, leave SC-010 pending/blocked and raise balance separately without changing XP/drops/thresholds.
- [ ] T065 Recheck seed 101/202/303 baseline/new gameplay equivalence and schema-4 profile bytes/round trips using `tests/integration/test_replay.gd`, `tests/integration/test_run_promotion.gd` and persistence suites via `tools/run_validation.ps1`; record exact commands and digest/profile outcomes in new `docs/validation/level-promotion-experience/final-equivalence/results.md`, confirming next run BASE/Run Lv1 and no new saved fields.
- [ ] T066 Assemble the FR/SC evidence matrix and final limitations in `docs/validation/level-promotion-experience/acceptance.md` and new `docs/validation/level-promotion-experience/results.md`; distinguish headless/source graphics/export debug/actual release/incremental performance/global performance/human outcomes, preserve old failed evidence and never close a criterion based solely on checked tasks.
- [ ] T067 Update `docs/game-development-dashboard.html`, `docs/IMPLEMENTATION_OVERVIEW.md`, `README.md`, `docs/development.md`, `docs/art-direction.md`, `docs/visual-design/progression-polish.md` and this `specs/007-level-promotion-experience/tasks.md` with final actual status, short dated What's New, real screenshots/provenance, play/test instructions and outstanding human/performance gates; keep overview concise Simplified Chinese and dashboard layout/assets fully offline.
- [ ] T068 Audit `specs/007-level-promotion-experience/tasks.md` against `spec.md`, `plan.md`, `data-model.md`, `contracts/presentation.md`, `quickstart.md` and `.specify/memory/constitution.md`; validate sequential IDs/story labels/paths/evidence links, dashboard/README relative links/assets and protected DEV/source launcher. Record remaining unchecked/unexecuted requirements in `docs/validation/level-promotion-experience/results.md`; report implementation versus acceptance separately.

## Dependencies & Execution Order

```text
Setup T001–T005 (freeze current source/export before edits)
  → Foundation T006–T012
    → US1 T013–T025
      → US2 T026–T041
        → US3 T042–T056
          → Final acceptance T057–T068
```

- Setup: T001→T002→T003; T004 can run beside baseline validation after T003; T005 closes setup. Source/export archive precedes all implementation edits. Baseline comparison adapters are validation-only, separately hashed and shared by both versions.
- Foundation: T006/T007 may proceed together; T008→T009→T010→T011→T012. T007 must precede the router change; T006 must precede pure extraction.
- US1 uses foundation projection/identity and can be tested without US2/US3. T013/T014 are independent; T015→T016→T017→T018→T019. T020 may proceed beside T019. T021→T022→T023→T024→T025; human absence is recorded, not an invented pass.
- US2's scalar/preview tests are independently exercisable from fixtures. Delivery follows US1 because both edit the same projection/router/graphics/integration files. T026/T027/T028 may proceed together; T029 then T030→T031→T032→T033→T034→T035→T036→T037→T038→T039→T040→T041. Presenter basic identity/reveal belongs here to make US2 acceptance testable before US3's coordination extension.
- US3 consumes US2's presenter; its tests use controlled real service commits without requiring human acceptance. T042/T043/T044 may proceed together; T045→T046→T047→T048→T049→T050→T051. T052/T053 may proceed together, then T054→T055→T056.
- Phase 6 depends on all three runtime checkpoints. T057 builds precede T058/T059; T052/T053 precede paired captures; T059/T060→T061. Freeze final stimuli before T062–T064. T065 must reflect final code; T066→T067→T068 close the report. Runtime processes, audio captures and performance runs execute serially to avoid interference.
- At each checkpoint fix available import/parse/runtime/test/graphical blockers before continuing. Human availability and reference hardware can remain explicitly pending while independent engineering proceeds; full MVP acceptance requires their actual evidence. Do not check tasks whose required execution has not occurred.

## Parallel Execution Examples

These are task scheduling examples, not instructions to spawn agents or run competing Godot sessions.

| Stage/story | Safe independent pair/group | Prerequisite and boundary |
| --- | --- | --- |
| Foundation | T006 derivation tests + T007 identity tests | Frozen baseline; different test files |
| US1 | T013 projection tests + T014 detail/input tests | T012; distinct unit/integration files |
| US1 | T019 graphical fixture authoring + T020 replay fixture authoring | T018; different files; run fixtures serially |
| US2 | T026 projection + T027 isolated previews + T028 promotion service tests | T025; three separate files; T029 follows |
| US3 | T042 presenter + T043 audio + T044 pause tests | T041; three separate files |
| US3 | T052 dense fixture + T053 benchmark build-path support/tests | T051 and frozen protocol; separate files |

No story-wide concurrent implementation is claimed: projection, router, presenter, graphical fixture and documentation are shared. Within each story tests precede models/adapters, then presentation/services, integration, validation and evidence updates.

## Coverage and Independent Acceptance

| Scope | Requirement mapping | Independent oracle / evidence tasks |
| --- | --- | --- |
| US1 | FR-001–004; shared FR-014–017/019 | Every-upgrade projection/commit parity, no inspection mutation; both input methods/details; T013–T021, T020 seed equivalence |
| US1 human | SC-001 | ≥4/5 per stat/Echo/status-or-recovery task within 10s; T022/T062 |
| US2 | FR-005–009; shared FR-015–017/019 | All heroes/branches at Lv14/15, effective values/HP ratio/counters, ≤6s isolated examples, Later/reset and accepted reveal; T026–T036 |
| US2 human | SC-003 | Per-family color/grayscale ≥4/5; run-only 5/5; significance ≥4/5; T037/T062 |
| US3 | FR-010–014/018; shared FR-008/015–021 | Queue/order/no gap/no carryover at actual speeds, one voice/discard/cleanup, retained identity/42 active ticks; T042–T054 |
| Comparison / regression | SC-002/009 | Projection precision and all heroes/modifiers, same seeds/decisions, profile safety and DEV denial; T013/T020/T026/T028/T036/T057/T065 |
| Input / flow | SC-004/005/007 | Three windows, actual mouse/keyboard/speeds, timings/contrast, frozen baseline trace zero added wait; T019/T029/T035/T044/T050/T057 |
| Audio human | SC-006 | ≥4/5 score ≥8/10 and prefer revised; 5/5 muted; T043/T058/T063 |
| Performance | SC-008 | Each seed/mode delta ≤1ms; global budgets separately; T002/T003/T052/T053/T059–T061 |
| Natural / danger / honesty | SC-010; FR-020/021 | Natural unmodified Lv15 and ≥4/5 danger score ≥8/10; distinct pending gates and fresh exports; T057/T064/T066–T068 |

All transient data-model constraints are assigned to T009/T010 (ChoiceIdentity and snapshots), T015 (UpgradeCardView/effect comparison), T030 (PromotionComparisonView), T031 (IllustrationDescriptor), T033–T034/T045–T046 (RewardPresentationState/lifecycle) and T047–T048 (separate RewardAudioState). Schema 4 and RunStartSnapshot invariants are verified by T011/T028/T065; no record becomes persisted state.

## Implementation Strategy

1. **First playable slice**: Setup + Foundation + US1. Validate contextual choices independently before expanding the UI. This is the first delivery checkpoint, not full 007 acceptance.
2. **Second slice**: US2 effective comparisons and all-family examples, basic accepted reveal/identity and cleanup. Revalidate US1 and the original sword presentation.
3. **Required MVP**: Complete US3 coordination and Phase 6. The spec explicitly requires all three stories; US1 alone cannot be reported as the complete MVP.
4. **Evidence-first delivery**: Every implementation checkpoint includes pinned Godot validation, protected debug checks and documentation. Headless, graphical, exported, human and performance status remain separate. Retain history; use fresh evidence directories and actual source/build hashes.
5. **Defer optional polish**: Do not add decoration until required criteria pass. Pending natural Lv15 or whole-game performance does not authorize balance changes, another renderer/engine, a new audio scheduler or speculative infrastructure.

## Task Summary

| Phase | Count | Range |
| --- | ---: | --- |
| Setup | 5 | T001–T005 |
| Foundation | 7 | T006–T012 |
| US1 (P1) | 13 | T013–T025 |
| US2 (P1) | 16 | T026–T041 |
| US3 (P2, required MVP) | 15 | T042–T056 |
| Cross-cutting acceptance | 12 | T057–T068 |
| **Total** | **68** | **12 checked / 56 unchecked; foundation complete** |

12 tasks carry `[P]`; safe execution groups are listed above. These statuses describe planned work only, not completed tests or implementation.
