# Validation Guide: Level Up & Class Promotion Experience

**Status:** Future implementation guide. No commands below were executed for this planning task. Current fixtures do not yet cover all 007 requirements. Use the [contract](contracts/presentation.md) and [spec success criteria](spec.md#success-criteria-mandatory) as the oracle.

## Prerequisites and baseline freeze

Use repository root, pinned `tools/godot-4.5/`, matching export templates and a graphical Windows session. Never use the historical content-generation script. Tests must use isolated test profiles/runtime data; developer interactions use the existing sandbox. Real profiles and permanent progression must remain untouched.

Before changing implementation, preserve a read-only copy of current `project.godot`, bus layout, source, scenes, data, assets, relevant fixtures and validation tools, plus source SHA-256 inventory and debug/release exports. Record engine version, executable/pack hashes, seed/decisions, host CPU/GPU/RAM/OS/driver, renderer, power mode, viewport, VSync and capture duration. Freeze baseline screenshots/audio and human stimuli/order. No baseline was captured by this plan; missing baseline blocks paired acceptance, not an invitation to invent results.

Fix validation-only adapters on the baseline copy as necessary to drive identical real speed controls, required window sizes and measurements; log their hashes and demonstrate that they do not alter gameplay/presentation. Apply the same measurement adapters to both versions. Retain historical evidence separately.

## Automated checkpoints

The following existing wrapper syntax is runnable from the repository root. Use a fresh suffix each time to retain evidence; commands shown assume these output directories do not exist.

```powershell
./tools/run_validation.ps1 -OnlySuites progression_polish,run_promotion,abilities,integration_m2,combat_audio,combat_feedback,pacing,replay,persistence,unit -DummyAudio -EvidenceDirectory docs/validation/level-promotion-experience-logic-v1

./tools/run_validation.ps1 -M4 -Graphical -Export -DummyAudio -BuildDirectory builds/windows/level-promotion-experience-v1 -EvidenceDirectory docs/validation/level-promotion-experience-final-v1
```

The wrapper always includes `debug_panel`, import/parse and content checks. During implementation register projection tests in `progression_polish` and the script manifest. Extend the graphical fixture to 1371×777 while retaining useful old coverage, exercise the production speed service, and wire its external harness into **both exported debug and actual release** probes; current export probes alone do not establish full 007 coverage. Missing fixture integration, blocked exports and watchdog failures are not passes.

| Evidence | Required cases / expected result |
|---|---|
| Projection parity (SC-002/009) | Every upgrade and all six heroes/both branches; solo/mixed, base/promoted, modifiers, full/partial HP/caps. Display matches actual result at displayed precision; inspecting preserves RNG, HP, stats, class, counters, saves and offers |
| Input/layout (SC-004/007) | 1280×720, 1920×1080, 1371×777; mouse-only and keyboard-only, details/return focus, 1–3, branch 1/2, Confirm/Later/HUD. No clipping/scrolling/DEV obstruction; measured contrast, line count and timing; identical valid inputs add zero waits/steps |
| Queue/speed (SC-005) | Ten queued upgrades plus three promotions, one pickup crossing Lv15, actual normal/1×/2×/4×; assert world tick, motion, damage and cooldown stay fixed through reading and pause transfer |
| Rejection/lifecycle (SC-005/009) | Lv14/15, downed/removed/already-promoted/foreign branch, duplicate/invalid option IDs, click+key and held key, stale callback after restart with reused offer ID, Later/reopen, accepted attack in flight; no duplicate mutation/success or lost choice |
| Audio (SC-006) | Promotion interrupts upgrade/entry; upgrade cannot interrupt promotion; entry cannot overlap success; mute/manual/focus/DEV/event/rescue discard; resume/restart never replays. Combat slots 1–7 retain all old tests; update only superseded entry-FIFO assertions |
| Pause/DEV/export (SC-005/009) | Stack manual/focus/event/rescue/DEV over choices; release separately. F9 and corner DEV remain accessible across menus, combat, choices, results/retry; same singleton/sandbox. Actual release rejects initialization and every debug action |

Record accepted choices and state digests with seeds 101/202/303; baseline/new runs with the same ordered decisions must retain offers and gameplay results. Preview loops and audio on/off must not change digests. Restore speed through its production service after every case. Dummy audio validates lifecycle only, never audibility or preference.

## Performance protocol (SC-008)

Use the declared reference machine in [plan.md](plan.md); other machines remain diagnostic. Same host, power/driver, renderer, resolution and audio state for each paired capture; VSync off, uncapped rendering. Freeze measurement code and workload before implementation. Never compare a new source run to an old unrelated executable.

1. **Sustained actual-release captures:** Seeds 101/202/303; 100 normals + boss, ≥30 effects, ≥100 moving projectiles, 500 XP objects, two companions and existing maximum-corruption/warning workload. Thirty active seconds warmup, 120 active seconds sampling per seed. Retain workload-floor assertions, raw samples and p95/p99. Short smoke runs do not count.
2. **Separate dense reward captures:** Extend `tests/performance/progression_presentation_check.gd` and run paired pinned-source graphical captures at 1920×1080, each seed 101/202/303, 300 stationary enemies/three members, separately holding accepted upgrade and promotion presentation. Keep the current two-second settling plus 150-frame capture/discard-first-30 protocol identically on both versions. Exercise actual accepted presentation subscriptions and record bounded counts; do not infer full simulation performance from this paused diagnostic. Verify cleanup afterward through the integration fixture.
3. For **each** seed and corresponding mode, calculate `new p95 − baseline p95 ≤1ms`; no averaging away a failing seed. Report global sustained p95 ≤16.67ms/p99 ≤25ms independently. Save images only outside timed sampling. Record runs as source or actual release explicitly.

The current benchmark wrapper hardcodes `builds/windows/m4/AbyssExpedition.exe`. Implementation must add a validated optional `-BuildDirectory` to `run_benchmarks.ps1`, forward it from `run_m4_benchmarks.ps1`, and record the selected binary/pack hashes while preserving its default. **After that extension**, use:

```powershell
./tools/run_m4_benchmarks.ps1 -Release -BuildDirectory builds/windows/level-promotion-experience-v1 -EvidenceDirectory docs/validation/level-promotion-experience-perf-v1
```

Run the same command against the archived baseline build with a separate output. The new parameter is planned, not currently supported. The dense source fixture already accepts `--output`; extend its internal three-seed/capture reporting without inventing another gameplay mode, then run pinned Godot with `--path . --script res://tests/performance/progression_presentation_check.gd -- --output <fresh-existing-evidence-directory>`. Record limitations if reference hardware is unavailable.

## Human acceptance

Launch current source using `Play Debug.cmd` for controlled tasks; repeat visible/audio checks without Dummy audio. Five participants may perform all tasks; freeze tasks, answer keys, stimulus order and counterbalanced baseline/new comparisons before evaluation. Keep first responses and failures, not only selected examples.

- **SC-001:** Each of stat, mixed-weapon Echo and status/recovery tasks: ≥4/5 explain benefit, recipients and limit within ten seconds.
- **SC-003:** Per class family, ≥4/5 distinguish branches after a ≤6s cycle in color and grayscale; all five identify run-only lifetime; ≥4/5 prefer promotion significance.
- **SC-006:** ≥4/5 listeners score ≥8/10 randomized upgrade/promotion cues and prefer revised feedback; all five identify accepted results muted.
- **SC-010:** Record at least one human natural expedition reaching Lv15 with no XP injection or altered rules, including choice→promotion→combat. Separately ≥4/5 identify danger/active-character cues in ≥8/10 dense images. If natural Lv15 is unreachable, leave that gate pending/blocked and raise balance separately.

## Evidence and completion

At every implementation checkpoint record command, build/source hashes, seed, actual result and unexecuted checks. Update `docs/game-development-dashboard.html`, Chinese `docs/IMPLEMENTATION_OVERVIEW.md`, README links, `docs/development.md`, relevant validation/art/provenance records and later `tasks.md`. Preserve previous evidence and open gates. Headless, graphical, exported, performance and human statuses stay distinct; no gameplay test pass is claimed by these planning documents.
