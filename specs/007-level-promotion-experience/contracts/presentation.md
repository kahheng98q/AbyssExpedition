# Level-up and Promotion Presentation Contract

**Applies to:** 007 required MVP; extends existing 004 progression and 006 presentation. No external API. All methods/records below are proposed integration contracts.

## Authority and projection

`UpgradeEffects` exposes one pure derivation taking baseline, stacks, catalog, companion flag and contract bonuses, returning a fresh StatBlock. Existing `derive(actor, progression)` remains the mutation wrapper and preserves numeric operation order. `ProgressionProjection` uses this seam plus existing CharacterFactory baselines to build the [view records](../data-model.md).

Projection must preserve RNG states, offers, stacks, stats/health, class, cooldown/activation counters, profile bytes and pause tokens. Compare projected values to a separately committed fixture at displayed precision. UI may format/illustrate data but cannot sample offers, decide eligibility, grant effects or persist anything.

## Screen input and routing

| State/action | Required behavior |
|---|---|
| Mount | Validate run/generation and live offer/options; reuse unchanged mounted identity; start 180ms guard once per new choice |
| Navigate/inspect | Mouse and keyboard focus agree; 1–3 choose upgrades, arrows/Enter remain native; Details button/keyboard action opens conditions, close restores focus |
| Detail open | Parent choice stays paused; close details does not close/choose parent; underlying selection shortcuts cannot submit through details |
| Select branch | Mouse or 1/2 selects existing branch; Confirm remains the only promotion commit; Later stays reachable |
| Submit | Capture mounted run/generation/choice identity; reject held-key echo and double submission; coordinator revalidates; no success on request alone |
| Rejected submit | Show concise authoritative reason, restore valid controls/focus or refresh current offer; never lose the choice or release pause |
| Later | Existing deferral only; no cost/reward; HUD reopening preserves eligibility and consumes no RNG |
| Cover/leave | Stop previews, cancel screen Tweens; no invisible input. DEV remains the single App-owned instance above the UI |

No extra confirmation, automatic choice or animation wait. Context refresh cannot reset the input guard. Input submitted before armed time is ignored without promising success. Old-run callbacks are inert even when new offer IDs match. Duplicate/foreign IDs cannot be committed via a stale screen.

Both legitimate branches become available under the same existing member eligibility at Run Lv15. Inspectable unavailable/read-only choices show the actual service reason and disabled Confirm. Do not invent currency, unlock prerequisites or alternate thresholds.

## Queue, pause and speed

The existing coordinator owns gameplay order: finish current choice, then eligible promotions in existing party order, then outstanding upgrades before the next event as currently scheduled. Transfer the next pause before releasing the previous one. UI/presenter/audio neither acquire gameplay pauses nor clear unrelated tokens. Existing manual/focus/event/rescue/DEV ownership remains intact.

At normal/1×, 2× and 4×, world time, movement, damage and cooldowns remain frozen through a paused sequence. UI guard/reveal/preview timing uses wall time; world effects use active ticks. Tests must invoke production battle-speed actions (both engine time scale and physics tick rate), then restore via the same service. No cosmetic code changes speed or introduces a new speed control.

## Accepted outcome and visual lifetime

Existing `progression_applied(kind, id, actor_id)` is the accepted-outcome boundary: it is emitted after gameplay mutation and before the next choice presentation. Bind each run once; listeners cannot reapply the choice. The presenter retains a pre-submit comparison for the reveal; if unavailable, show the authoritative accepted branch without fabricating a previous identity.

Run-owned CanvasLayer 21 / input-ignoring Control inherits the existing runtime Theme. Reserve a compact bottom ribbon above the viewport edge in both choice layouts, outside essential controls; stay below loading 50 and DEV 100. Preview drawing may not overlap this reserve. The UI remains within 640×360 at each required window size.

Upgrade acknowledgment starts within 100ms of accepted input and updates the build rack. Promotion reveals base→branch within 300ms, retaining the latest member/branch name across subsequent upgrades/promotions until replaced by a newer promotion or active-play expiry. Use separate fixed-size upgrade/promotion slots, never an accumulating toast list. Hide on manual/focus/DEV coverage; restore static identity, not replayed animation. On play resumption expire after 42 active ticks. World feedback remains the existing ≤3 records, one/member, without new world particles.

## Reward audio and explicit legacy supersession

Extend the existing ProgressionChime player (`max_polyphony = 1`) as the **only physical reward voice**. CombatAudio retains mounted-offer/generation deduplication and delegates its existing entry cue. Legacy combat allocator slot 0 remains reserved/inactive; slots 1–7, combat priorities, merge windows and combat pause behavior are unchanged.

| Request/condition | Outcome |
|---|---|
| Entry while idle and current level offer visible | Existing short entry cue; never an accepted-success signal |
| Entry while success plays | Discard |
| Accepted upgrade while entry/upgrade plays | Replace with latest upgrade cue |
| Accepted upgrade while promotion plays | Keep promotion audio; show upgrade visually; discard upgrade audio |
| Accepted promotion | Replace lower priority or older promotion with current promotion cue |
| Muted, inactive, generation mismatch, manual/focus/DEV/event/rescue cover | Stop current reward; discard request; never queue or replay |
| Only level/promotion pauses, or active unpaused play | Accepted-success cues permitted; entry additionally requires its visible current level offer |
| Finish/leave/rebind | Explicit stop, clear current serial/state, disconnect; no cross-run tail |

Cache original success PCM once, reuse existing entry Resource/gain/bus, keep success cues ≤0.55s and distinct from anticipation. Playback completion is never a commit or resume signal; stale completion cannot clear replacement state. Audio permission follows existing enable/mute state.

007 FR-011 replaces the level-entry FIFO, non-interruptibility and resumed tails described in [002 audio contract](../../002-combat-pacing-audio/contracts/audio.md), not its combat rules. During implementation add a narrow supersession note there and revise only those FIFO tests. Preserve historical reports and all unrelated assertions. No new pending-queue capacity or audio scheduler.

## Layout, art and measurable checks

- All three cards, both branch choices, selected comparison, Confirm and Later visible without scrolling at 1280×720, 1920×1080 and 1371×777. Long conditions use accessible detail; primary effect text ≤3 lines beyond labels.
- Text ≥4.5:1 and focus/control boundaries ≥3:1 contrast; shape/text convey identity without color or sound. No fullscreen flash/shake; existing danger warnings retain priority.
- Card reveal 180ms with ≤45ms stagger; last of three completes by 270ms. Focus ≤100ms, accepted acknowledgment ≤100ms, any transition ≤300ms. No extra guard; previews complete normal/fifth example within six seconds.
- Preserve sword's full 156px drawing canvas and existing timing; bow/mage use bounded illustrated marks and ≤2 live previews. Stop hidden processing; no per-frame catalog projections, scene-tree searches, sound generation or unbounded allocations.
- SC-001–010 remain the acceptance authority; automated checks do not establish enjoyment, listening, natural reachability or reference-hardware performance.
