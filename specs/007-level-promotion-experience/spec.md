# Feature Specification: Level Up & Class Promotion Experience Polish

**Feature Directory**: `specs/007-level-promotion-experience`

**Feature Branch**: No branch created or switched; feature discovery uses the saved directory.

**Created**: 2026-10-26

**Status**: Draft — specification only; implementation and acceptance unexecuted.

**Input**: Create a focused presentation polish feature from the [primary research brief](../../docs/polish/level-up-promotion/RESEARCH_BRIEF.md), covering upgrade choices, clear descriptions, selection feedback, class promotion, branch identity, original fantasy art, accessibility and responsive input.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Understand and claim a useful upgrade (Priority: P1)

As a player choosing an upgrade, I can quickly understand what changes in my current build, who benefits and any important limits, then claim it using mouse or keyboard.

**Why this priority**: Frequent choices need understandable value to create anticipation and build ownership. Existing cards already have icons, ranks and incremental descriptions; the improvement is contextual understanding, not replacing functioning choices.

**Independent Test**: Present the existing upgrade catalog to solo and mixed-weapon parties, with and without promotions and prior upgrades. Compare the explanation with the resulting gameplay values; complete the same choices with mouse only and keyboard only.

**Acceptance Scenarios**:

1. **Given** an existing three-choice offer, **When** it appears, **Then** each card identifies the effect, a short gameplay role, current/next rank and cap or repeatability, affected recipients, and one meaningful current-to-next comparison. A new status or extra attack may compare absence/count to the granted effect instead of inventing a damage-per-second estimate.
2. **Given** a party containing melee and projectile users, **When** inspecting Echo Strike or another contextual effect, **Then** the main card remains concise, the affected members are identifiable, and mouse- and keyboard-accessible detail explains each applicable weapon behavior and recipient exception.
3. **Given** existing percentage bonuses, a capped effect, refresh-only status or partially missing HP, **When** inspecting an applicable offered effect, **Then** its explanation matches the current rules, including additive baselines, cap/refresh limits and clamped recovery where relevant. Inspection changes no health, stats or offer eligibility.
4. **Given** an armed choice, **When** clicking, pressing 1–3, or navigating with arrows and Enter, **Then** visible focus and the selected card agree, one valid input commits exactly one choice, and only an accepted choice produces success feedback.
5. **Given** unavailable or already capped effects, **When** offers are generated, **Then** the same choices, probabilities and exclusions as the existing game apply; decoration never implies random rarity or a new synergy bonus.

---

### User Story 2 - Choose and feel a new class identity (Priority: P1)

As a player reaching shared Run Lv15, I can compare both existing branches for each eligible party member, understand how they fight differently and immediately feel the accepted transformation during this expedition.

**Why this priority**: Promotion is the major growth milestone. Bow and mage branches need understandable behavior examples alongside the existing sword examples; confirmation needs a recognizable payoff distinct from ordinary upgrades.

**Independent Test**: At Lv14, Lv15 and above, inspect all six existing heroes and both branches of each base class. Exercise selection, confirmation, Later/HUD reopening and a three-member queue. Compare previews and outcomes with current combat behavior.

**Acceptance Scenarios**:

1. **Given** Run Lv14 or a read-only preview outside an expedition, **When** viewing class paths, **Then** no promotion can be committed and eligibility is explained. **Given** Run Lv15 or higher, **When** eligible members are offered promotion, **Then** each receives its two existing branches in existing party order, once per run.
2. **Given** a branch comparison, **When** viewing either branch, **Then** the player sees an original recognizable silhouette, a short role description and an explicitly labeled isolated behavior example. Each example demonstrates ordinary and existing fifth-attack behavior within a cycle of at most six seconds; sword examples retain their existing content and timing. Color is supplementary, not the sole distinction.
3. **Given** acquired upgrades and a branch selected in combat, **When** comparing outcomes, **Then** displayed HP capacity, damage and reach compare the member's current effective values with its prospective effective values, including retained modifiers. The page states that passives/upgrades remain and promotion preserves current HP proportion; it never suggests a full heal or permanent growth. Outside a run, any values are explicitly class baselines.
4. **Given** a valid confirmation, **When** it is accepted, **Then** the existing class change applies immediately, with a concise base-to-branch visual reveal, branch-name acknowledgment and distinct promotion sound when audio is permitted. The reveal adds no confirmation step, extra modal or mandatory wait. The selected identity remains available while the next queued choice is displayed.
5. **Given** Later is selected, **When** subsequent outstanding choices finish, **Then** combat resumes only if no other pause remains and the HUD can reopen deferred promotions. Viewing examples or reopening consumes nothing and cannot reapply a promotion.
6. **Given** a valid promoted member, **When** it next attacks or a new expedition starts, **Then** current branch behavior is used in the same run, while the next expedition starts with the normal base class and Run Lv1. Existing committed attacks/effects retain their prior behavior.

---

### User Story 3 - Enjoy responsive rewards without losing combat flow (Priority: P2; required MVP)

As a player, I get a clear, satisfying reward acknowledgment while keeping control over choices, reading time, pauses and the return to battle.

**Why this priority**: Rhythm and reliable input make the first two journeys feel rewarding repeatedly. More elaborate decoration is optional; correct feedback, accessibility and safe transitions are required.

**Independent Test**: Exercise one upgrade, ten queued upgrades, and three queued promotions followed by upgrades at normal speed and every existing speed setting. Repeat with manual pause, lost focus, DEV overlay, mute, cancellation and restart.

**Acceptance Scenarios**:

1. **Given** a newly presented choice, **When** its reveal plays, **Then** options remain readable without waiting for a loop or cinematic, the existing 180ms protection against accidental carryover input is not lengthened, and hover/focus response is visible within 100ms after eligible input.
2. **Given** consecutive accepted choices, **When** their acknowledgments overlap, **Then** cosmetic feedback may coalesce, but every gameplay decision remains separate and ordered. Promotion feedback has priority over ordinary upgrade audio; its accepted identity remains identifiable until active play resumes, when the normal brief combat acknowledgment may expire.
3. **Given** a choice, **When** a second offer or another pause follows, **Then** world time, movement, damage and cooldowns do not briefly resume between them. UI feedback can proceed while reading; world feedback uses active gameplay time. Changing battle speed cannot accelerate input guards or make the UI unreadable.
4. **Given** mute, focus loss, manual pause or DEV coverage, **When** audio would play, **Then** existing suppression rules apply, suppressed sounds are discarded and nothing stale plays on return. Rejected, canceled or read-only actions never sound or look like a committed success.
5. **Given** any supported window size or dense combat background, **When** making or completing a choice, **Then** essential controls remain visible, focus is distinguishable without color, effects do not hide danger warnings, and essential information remains available with audio disabled.

### Edge Cases

- One pickup crosses Lv15 and several levels: preserve existing promotion priority, member order and outstanding upgrade count without extra world advancement.
- Duplicate clicks, held keys, simultaneous mouse/key submission, stale offers and callbacks after restart: no second commit, reward, sound or alteration of a new run.
- Downed/removed/already promoted members or foreign branches: retain existing rejection and no-revival rules; descriptions must not promise benefits to excluded recipients.
- Late joins or remove/readd operations supported by existing rules: display current shared upgrades and eligibility honestly without enabling another promotion.
- Manual, event, rescue, focus and DEV pauses overlap: closing one choice never clears another pause or loses its active offer.
- Closing, covering or switching a preview: examples stop or suspend safely; they never damage actors, consume randomness or progress the expedition.
- Mixed weapon modes, large values, full HP, maximum ranks and grayscale: comparisons remain truthful and unclipped; details stay reachable using either input method.
- Rapid rewards, speed changes and leaving results: feedback stays bounded and pending audio/animations cannot leak into the next expedition.

## Requirements *(mandatory)*

### Functional Requirements

All FR items below are required MVP. Existing behavior listed for preservation is a regression obligation, not new gameplay scope.

- **FR-001**: Preserve the existing three-choice upgrade pool, effects, weights, exclusions, caps, shared upgrade behavior and progression curve. No combat balance, XP or drop changes are authorized by this feature.
- **FR-002**: Each upgrade MUST present a distinct original icon, short role, truthful rank/limit, concise effect, recipient indication and relevant current-to-next benefit, with detailed conditions available by mouse and keyboard (US1.1–3).
- **FR-003**: Explanations and comparisons MUST reflect the actual current party, weapon modes, modifiers and effect rules. Do not invent rarity, multiplicative scaling, guaranteed damage output or mechanical synergies (US1.2–3,5).
- **FR-004**: Preserve the existing offer selection controls: mouse, arrows/Enter and 1–3. Every accepted offer MUST resolve once; stale, invalid or repeated inputs MUST produce no success presentation (US1.4; edge cases).
- **FR-005**: Preserve base-class/Run Lv1 starts and Run Lv15 eligibility, exactly two existing branches per base class, one promotion per eligible living member per run, current party order and late-join behavior. No permanent XP, leveling, saved class or promotion cost is introduced (US2.1,6).
- **FR-006**: Promotion MUST let the player compare both branches' appearance, roles and isolated normal/fifth-attack examples for all three class families. Each labeled illustrative cycle MUST finish within six seconds; existing sword examples MUST remain intact. Previewing MUST never change the expedition or block confirmation (US2.2; edge cases).
- **FR-007**: In-run promotion comparisons MUST show effective before/after HP capacity, damage and reach with current modifiers retained. Baseline previews outside combat MUST be labeled as such. HP-ratio preservation and retained passives/upgrades MUST be clear (US2.3).
- **FR-008**: Accepted promotion MUST have a short original transformation reveal, branch-name acknowledgment and a distinguishable permitted audio accent. The identity MUST survive subsequent queued choices without postponing class application or adding a mandatory wait (US2.4, US3.2).
- **FR-009**: Preserve Later/HUD reopening, invalid-action rejection, HP ratio, cooldown/activation continuity, no revival, committed-effect behavior and fresh-run reset (US2.5–6; edge cases).
- **FR-010**: Upgrade success MUST have a distinct visual acknowledgment and permitted sound, and update the existing build display. Ordinary feedback MUST NOT immediately erase the latest accepted promotion identity during a choice sequence (US1.4, US3.2).
- **FR-011**: Cosmetic coalescing MUST NOT merge, reorder, auto-select or drop gameplay choices. Reward audio MUST prioritize promotion, use no more than one simultaneous reward voice, and discard suppressed/stale cues rather than buffer playback (US3.2,4).
- **FR-012**: Preserve current pause ownership and choice priority across upgrades, promotions, events and rescue. Return to combat MUST occur only after every required pause is released; no movement, damage, cooldown or world-time advancement may occur during a paused choice sequence (US3.3).
- **FR-013**: Preserve all existing battle speed controls. UI interaction timing MUST use reading time independent of battle speed, while world reward feedback follows active gameplay time; no effect may alter gameplay timing (US3.1,3).
- **FR-014**: UI transitions MUST finish within 300ms, hover/focus feedback within 100ms, and accepted eligible input MUST visibly acknowledge within 100ms under the declared test conditions. Keep the existing 180ms carryover-input protection; add no new mandatory wait or extra confirmation step (US3.1).
- **FR-015**: Every required action and detail MUST be reachable using mouse only or keyboard only. Selection/focus, effect roles and branch identity MUST use shape/text cues as well as color; sound MUST NOT carry unique required information. Essential text and focus/control boundaries MUST meet at least 4.5:1 and 3:1 contrast respectively against their immediate backgrounds (US1.2,4; US3.5).
- **FR-016**: At existing 1280×720, 1920×1080 and 1371×777 windows, all three cards, both branch choices, comparison summary, Confirm and Later MUST be visible without scrolling or clipping. Primary card copy MUST use at most three short effect lines beyond identity/rank/recipient labels; longer conditions belong in accessible detail (US1.1–3; US3.5).
- **FR-017**: Use the established original 2D dark-fantasy pixel direction, consistent scale and crisp rendering. New visual/audio work MUST be original; no copied assets, distinctive reference layouts, fullscreen flash, camera shake or additional gameplay slowdown. Combat reward decoration MUST preserve enemy warning visibility (US2.2,4; US3.5).
- **FR-018**: World reward effects MUST remain bounded to at most one per party member, three total; their count must not grow with enemy count or queued choices. Presentation MUST meet SC-008's measured incremental performance budget, with no accumulated effects after cleanup (US3; edge cases).
- **FR-019**: Reuse existing progression, combat, pause, preview, audio and persistence responsibilities; presentation MUST read authoritative facts and accepted outcomes without owning progression rules, consuming gameplay randomness or writing saves. Equivalent seeds and ordered decisions MUST retain equivalent gameplay results (US1.3,5; US2.5; edge cases).
- **FR-020**: Preserve the single existing DEV/F9 panel, visible corner entry, controls, isolated sandbox and accessibility above paused choice UI throughout screens/restarts. Release builds MUST reject its initialization and all debug actions (US3.4–5; regression).
- **FR-021**: Implementation acceptance MUST include affected functional, deterministic, input, graphical, exported-debug and actual-release checks, plus separate human understanding/listening/readability evidence and performance measurements. Reports MUST distinguish implemented, verified, unverified and pending human acceptance; update the project dashboard, Chinese overview, README and applicable development/validation records when implementation occurs.

### Scope Boundaries

**Required MVP improvements**:

1. Contextual upgrade value and recipient clarity on the existing cards, with accessible details and responsive selection (FR-001–004).
2. Comparable behavior examples for all six existing promotion branches, truthful effective-value comparison and a concise transformation acknowledgment (FR-005–009).
3. Coordinated upgrade/promotion feedback through rapid queues, with input/pause/speed, accessibility, art, performance and developer-tool protections (FR-010–021).

**Optional polish**, only after required MVP criteria pass and within the same performance/accessibility limits:

- Focus highlighting of already owned build icons that have a verified relationship to the offered effect; no recommendation score or new bonus.
- A soft anticipation sound during the existing reveal/input guard, distinguishable from accepted-success audio; no longer guard or new audio channel requirement.
- Additional original decorative seal detail or branch-specific timbre variations. These may not add information, waiting time, controls or mechanical effects.

Optional items are not MVP acceptance gates and do not authorize new systems. Required branch examples, basic reveal and distinct success cues are not optional.

**Out of scope**:

- Permanent character levels/XP/stats, new currencies, paid gacha, backend, multiplayer or online dependencies.
- XP/drop tuning, lowering Lv15, combat/stat/skill balancing, new upgrades, classes, branches, synergy rules or party behavior. Any later balance change requires a separately documented and approved requirement.
- Long/mandatory cinematics, extra confirmation dialogs, automatic choice selection, new queue scheduling rules, global slow motion or generalized settings/remapping/localization frameworks.
- Whole-game art replacement, unrelated UI/HUD redesign, new controller/touch support, generalized performance rewrites or an assertion that inherited performance and natural-Lv15 gaps are solved by cosmetic work.

### Key Entities *(include if feature involves data)*

- **Upgrade choice**: An existing offer and its authoritative options, current ranks, limits, recipients and current-to-next effects.
- **Party growth context**: Current run level, living members, weapon modes, upgrades, passives, modifiers and effective values used to explain a choice.
- **Promotion comparison**: An eligible member, its two existing branches, illustrative behaviors, prospective values and run-only lifetime.
- **Reward acknowledgment**: An accepted upgrade or promotion identity, affected member and bounded visual/audio lifetime; it carries no progression authority.
- **Choice sequence**: The existing ordered outstanding choices and pauses, across which accepted promotion identity remains recognizable.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001 — Upgrade comprehension**: In an uncoached test with five new players, at least four correctly explain an offered effect, its recipients and its relevant cap/refresh/repeatability condition within ten seconds per task. Include one stat increase, mixed-weapon Echo and one status/recovery choice; every task must meet the threshold (FR-002–003).
- **SC-002 — Truthful comparisons**: Every existing upgrade and every branch passes before/after comparison checks for solo and mixed parties, base/promoted members, prior modifiers, full/partial HP and applicable caps. Numerical displays match the resulting authoritative values at their displayed precision, with no false recipient, full-heal or permanent-growth claim (FR-001–003,005,007,009,019).
- **SC-003 — Branch identity and ownership**: At least four of five new players correctly distinguish each class family's two branches after viewing a full example cycle, in both normal color and grayscale tasks; all five correctly state that promotion lasts only this expedition. At least four rate the revised promotion as more significant than the current version in a counterbalanced comparison (FR-006–008,015,017).
- **SC-004 — Inputs and layout**: At all three specified window sizes, mouse-only and keyboard-only tasks can inspect and claim each upgrade, inspect both branches, confirm, defer and reopen. Zero essential controls/text are clipped, unreachable or hidden behind the DEV entry. Focus, acknowledgment and transition timings meet FR-014; contrast and copy length meet FR-015–016.
- **SC-005 — Sequence safety**: At normal speed and every existing speed setting, ten queued upgrades plus three eligible member promotions produce the expected number and order of choices, zero double commits, lost choices, false resumes or input carryover. Manual/focus/event/rescue/DEV interruptions and restart leave no old acknowledgment or pause behind (FR-004–005,009–014,019–020).
- **SC-006 — Reward clarity and preference**: At least four of five listeners correctly identify upgrade versus promotion in a randomized ten-cue test with at least eight correct answers each, and prefer the revised feedback in a counterbalanced gameplay comparison. With audio muted, all five can identify accepted choices and their results. No success is played for rejection/cancellation; suppressed sounds never replay (FR-008,010–011,015).
- **SC-007 — No added waiting**: With identical scripted valid inputs, ten queued upgrades and a three-member promotion sequence add zero mandatory waiting or confirmation steps compared with the frozen current version. All previews are immediately skippable by selecting/confirming once the existing input guard permits it. No cosmetic wait advances world time (FR-006,008,012–014).
- **SC-008 — Bounded combat cost**: In paired before/after measurements on the same declared reference environment, each seed 101/202/303 adds at most 1ms to p95 frame time under the existing sustained stress workload: 100 enemies plus one boss, at least 30 effects/100 projectiles and 500 XP objects, 30 seconds active warmup and 120 seconds active sampling. Exercise upgrade and promotion feedback in separate controlled dense scenes with 300 enemies and three members, within the same incremental budget. Effects remain within FR-018 and clear at expiry/exit. Planning must freeze the baseline and reference conditions before implementation. The inherited whole-game targets of p95 ≤16.67ms/p99 ≤25ms remain separately reported; incremental acceptance cannot establish an overall performance pass (FR-017–018).
- **SC-009 — Gameplay and developer regression**: All six heroes retain correct Lv14 rejection/Lv15 availability, both branches, HP ratio, passives, modifiers and fresh-run reset; equivalent seed/decisions preserve gameplay outcomes. Existing debug actions remain accessible across affected screens and pauses, isolated from real saves, and all are denied in an actual release build (FR-001,005,009,012–013,019–021).
- **SC-010 — Natural experience and honest status**: Record at least one human expedition reaching Lv15 without XP injection or altered rules, including an upgrade choice, promotion and return to combat. At least four of five players identify active-character/enemy danger cues correctly in ten dense-combat images at least eight times each. Controlled tests cannot substitute for the natural run, listening or understanding gates; absent evidence leaves the corresponding criterion pending (FR-015,017,021).

## Assumptions

- The primary brief supplies the three priorities. This feature extends the existing [006 presentation](../006-progression-polish/spec.md), while [004 run-level rules](../004-run-level-promotion/spec.md) remain authoritative over older permanent-growth wording. No earlier feature is marked newly complete by this specification.
- Current scope is the existing desktop mouse/keyboard game with up to three party members, six heroes, three base class families and six promotion branches. Normal gameplay speed is retained alongside existing developer speed controls; no new speed setting is requested.
- Contextual numerical summaries use the inspected member's effective values, with the leader as the default upgrade comparison and member-specific differences available in detail. Status/extra-attack effects use truthful effect/count comparisons instead of hypothetical DPS. This is a presentation choice, not a rule change.
- Human comprehension, preference, listening, grayscale and dense-combat tasks use five participants; the same group may perform them. Their results are formative acceptance evidence, not a statistical claim about all players. Task order, stimuli and paired baseline must be fixed before evaluation.
- Dependencies are the current upgrade/progression, class/ability, choice/pause, battle-speed, HUD, audio, preview and developer systems. Reuse their authoritative behavior; implementation design belongs to the planning phase. Art must follow the existing [art direction](../../docs/art-direction.md).
- [Prior evidence](../../docs/validation/run-level-promotion/results.md) does not establish natural Lv15 reachability: automated victories around Lv10–11 are a known risk. Preserve the curve; if the required natural run cannot reach Lv15, record SC-010 as blocked/pending and pursue any balance decision separately.
- [006 evidence](../../docs/validation/progression-polish-20261022/results.md) leaves human and sustained-performance acceptance open. [Later export validation](../../docs/validation/expedition-loading-20261024/results.md) resolves the earlier exported DEV/release probe blockage for that tested version only. Fresh implementation needs its own evidence; no historical failure is erased.
- All success criteria are future requirements. This command creates the specification and quality checklist only; no implementation plan, tasks, code, assets or gameplay test result is produced.
