# Presentation Data Model

**Status:** Proposed transient records; no save schema or gameplay Resource changes.

Use small typed value records or typed arrays/dictionaries following existing GDScript conventions. The names below describe interfaces, not a requirement to create one script per record. Resource references are read-only; mutable values are copied. No UI record owns actors, progression, RNG or profile writes.

## ChoiceIdentity

| Field | Meaning |
|---|---|
| `generation`, mounted run reference | Existing run identity; both must still match before submission |
| `kind` | Upgrade or promotion |
| `offer_id` / promotion revision | Existing authoritative choice identity, not a new gameplay counter |
| `member_id`, promotion token | Required for promotion; checked against current coordinator ownership |
| option IDs | Copy of current authoritative options; never sampled by presentation |

Router uses this identity to avoid rebuilding an unchanged live screen. A changed member/context refreshes its snapshot without restarting the 180ms guard. A new offer gets the existing guard. Invalid/duplicate option IDs are not silently repaired or rerolled: retain the active pause, disable unsafe submission and report the invalid view for diagnosis; normal offers remain the service's existing three distinct options.

## MemberGrowthSnapshot

Fields: actor ID, display name/icon, living/companion flags, base/current profession IDs, weapon mode, shared Run Lv, current HP/maximum, effective stats, copied starting baseline, passives, shared upgrade ranks and contract bonuses.

**Validation:** Capture at mount, member selection or relevant accepted state change, not every frame. Never invoke activation-passive callbacks or live derivation. Dead/removed recipients are identified as excluded. The run/member must still be current before a snapshot is used to submit; snapshot eligibility never authorizes the commit.

## UpgradeCardView

Fields: ChoiceIdentity, upgrade ID, existing icon, role label, current/next rank, cap/repeatability label, recipient IDs/names, leader comparison, at most three short primary effect lines, detailed per-member effect conditions.

`MemberEffectComparison` contains applicable/exclusion reason, numeric before/after plus unit/precision, or a nonnumeric status/count comparison. Shared pure stat derivation uses copied stacks with one hypothetical increment, preserving existing calculation order. Healing simulates configured effects sequentially on detached HP values with actual clamp/no-revival behavior. “Damage” is labeled character-stat damage; do not imply hit damage/DPS. Echo distinguishes delayed secondary arcs from additional shots; burn/frost explain actual limits. A nonapplicable leader comparison must say so and direct the player to affected recipients, never show an invented increase.

## PromotionComparisonView

Fields: ChoiceIdentity, member identity, current profession, exactly two existing branch IDs; each branch has display identity/role, availability reason, prospective effective HP capacity/damage/reach, and `IllustrationDescriptor`. Include retained-upgrades/passives, HP-ratio and expedition-only wording. Outside a run, omit commit identity and explicitly label values as baselines.

Projection uses `CharacterFactory.progression_stats(..., branch, 1)` and the same pure derivation used by live upgrades. No class application, actor instantiation, cooldown reset, health write or save operation occurs. Existing `PromotionService.reason` and coordinator validation remain the only eligibility authorities; no branch-specific unlock state is added.

## IllustrationDescriptor

Fields: profession ID, existing visual set, weapon/ability parameters copied from Resources, normal/fifth-attack labels, bounded local drawing state and elapsed visible wall time (cycle ≤6s). It has no expedition actor, damage service, RNG or audio reference. Sword uses the existing geometry/timing. Bow/mage demonstrate the actual ordinary-plus-fifth patterns without computing or promising live damage. Maximum two visible branch illustrations; hidden examples stop and reset safely.

## RewardPresentationState

Owned once by the run's presenter; populated only after accepted `progression_applied(kind, id, actor_id)`:

- Current run generation and monotonically increasing **presentation-only** sequence.
- Latest upgrade identity, latest promoted member/branch identity, copied before/after visual identity from the mounted comparison.
- Wall-clock reveal age, whether a choice sequence remains, active-tick expiry after play resumes, visibility/suppression state.

Ordinary upgrades can replace the upgrade slot but not the promotion slot. A newer promotion replaces the latest promotion slot. Existing build-rack state remains sourced from actual shared stacks; world feedback retains its current bounded record per member. Presentation serials are never saved or used for gameplay ordering.

`RewardAudioState` is owned separately and solely by the run's existing ProgressionChime: one priority (`entry < upgrade < promotion`), current playback serial and permitted/playing state, with no pending queue. The visual presenter does not copy or arbitrate this state. CombatAudio retains only existing mounted-offer deduplication for entry requests; it does not own a second reward player or queue.

## Lifecycle and persistence

`unbound → active/reading → covered → active/reading → active/play → expired → disposed` describes presentation only. Covered state hides/suspends visual work and discards audio; returning restores static identity without replay. Choice closure never releases another owner's pause. End, leave, restart or generation mismatch cancels Tweens, stops players, clears records and disconnects signals before any old-run callback can act.

Profile schema 4, `RunStartSnapshot` base class/Run Lv1, recruitment data and existing save round trips remain unchanged. No new persistence, migration or permanent leveling.
