# Level Up & Class Promotion Experience

2026-10-26 · Game Direction / Senior Game UX · Research only; proposals unimplemented.

## Current problems and evidence

Existing [006 polish](../../visual-design/progression-polish.md) provides icon cards, ranks, fades, branch comparison, chimes and a build rack. Reviewed source, Resources/scenes, tests and saved screenshots; no new gameplay/listening test.

- **Value needs context.** [Cards](../../../scripts/ui/upgrade_card.gd) show incremental effects and ranks, not resulting current-build values or affected party members. Echo wording uses only the leader’s weapon mode, although upgrades apply across living members. This is a comprehension risk, not measured player confusion.
- **Uneven class identity.** [Promotion](../../../scripts/ui/promotion.gd) animates sword examples; bow/mage panels show appearance. Stats compare class baselines, not the upgraded build. A larger number cannot alone explain piercing versus ricochet.
- **Feedback can lose continuity.** [Chime](../../../scripts/audio/progression_chime.gd) restarts one voice on each success; [HUD notice](../../../scripts/ui/build_rack.gd) overwrites the previous result. Rapid choices could obscure a promotion’s payoff; listening remains unverified.
- [004 evidence](../../validation/run-level-promotion/results.md) records automated victories around Lv10–11, leaving natural Lv15 reachability unaccepted. [006 evidence](../../validation/progression-polish-20261022/results.md) leaves enjoyment, listening and sustained performance open. [Later validation](../../validation/expedition-loading-20261024/results.md) passed exported DEV/release-denial checks; the earlier export blockage is historical.

## Research findings

Official sources establish mechanics/intent, not proof of enjoyment. Player feedback is anecdotal and version-specific.

- **Hades / Hades II:** [Supergiant’s Hades description](https://store.steampowered.com/app/1145360/Hades/) connects identifiable gods with ability choices and varied builds. [Hades II patch notes](https://steamcommunity.com/app/1145350/announcements/) refine upgrade-selection feedback and reward-collection sounds. **Inference:** recognizable reward identity plus clear confirmation strengthens anticipation and ownership.
- **Vampire Survivors:** [poncle](https://store.steampowered.com/app/1794680/Vampire_Survivors/) recommends concentrating upgrades weapon by weapon. A [2023 player thread](https://steamcommunity.com/app/1794680/discussions/0/6169410450160729416/) reports excessive queued levels obstructing menus. **Inference:** visible cumulative progress rewards commitment, but repeated interruptions can reverse that pleasure; this is not a claim about current bugs.
- **Death Must Die:** [Realm Archive](https://store.steampowered.com/app/2334730/Death_Must_Die/) explicitly emphasizes varied, synergistic blessing builds. **Inference:** communicate how an offered effect serves the current build; decorative rarity alone cannot explain its value.
- **Fire Emblem:** Nintendo’s [Shadow Dragon manual, p.16](https://www.nintendo.com/eu/media/downloads/games_8/emanuals/nintendo_ds_21/Manual_NintendoDS_FireEmblemShadowDragon_EN.pdf#page=9) separates promotion from ordinary leveling and ties class to weapons/strengths. The [Engage interview](https://www.nintendo.com/en-za/News/2023/January/Ask-the-Developer-Vol-8-Fire-Emblem-Engage-Chapter-3-2329633.html) links appearance changes and combinations with pride—Engaging is not promotion. [Players discussing GBA animation](https://www.reddit.com/r/fireemblem/comments/1h4waqa/gba_attacks_and_sprites/) praise poses and synchronized impacts, while criticizing slow spells. **Inference:** make a class change recognizable through silhouette, behavior and a concise audiovisual accent. No reference animation timings were measured.

## Three prioritized proposals

### 1. Make each choice explain “my build gets better”

**Highest frequency impact; low–medium cost.** Keep existing cards. Add one Resource-derived current→next value, affected-member indication and a plain-language role such as “Control” or “Extra attack.” On focus, highlight relevant owned icons; only describe mechanically verified interactions. Explain refresh/caps and weapon-specific Echo effects without claiming universal DPS gains. Preserve category/rank badges; introduce no rarity or new synergies.

**Acceptance:** five new players; at least four correctly explain an offered effect, its recipients and a cap/refresh condition within ten seconds. Displayed values match runtime derivation across base/promoted mixed parties.

### 2. Make promotion a visible change of identity

**Highest milestone impact; medium cost.** Extend isolated examples to bow/mage: piercing/ricochet, elemental control/void zones, including existing fifth attacks. Preserve sword demonstrations. Use a compact original base→branch silhouette reveal and branch-name seal after accepted confirmation; keep the selected identity visible beside subsequent queued choices. Show acquired upgrades/passives as retained. Preview loops never delay confirmation; no extra modal ceremony.

**Acceptance:** four of five players distinguish each class’s two branches after viewing examples, including grayscale; all understand the change lasts this expedition only. Six branches retain correct behaviors, HP ratio and immediate application.

### 3. Give rewards rhythm without extra waiting

**High flow impact; low–medium cost.** During the existing 180ms input guard, pair a restrained border reveal with a soft original anticipation cue. Success alone triggers the brighter accent; promotion gets the richer cadence. Target ≤300ms UI transitions, no added input lock. For rapid queues, coalesce cosmetic acknowledgments and prioritize promotion audio without buffering stale sounds. Preserve every gameplay choice and its order.

**Acceptance:** mouse/keyboard, ten queued upgrades and three promotions produce no duplicates, lost choices or false resume; muted/paused cues never replay. Four of five listeners distinguish upgrade/promotion and prefer the revised feedback; mandatory waiting does not increase.

## Delivery boundaries and risks

Affected: level-up/promotion scenes, ProgressionStyle, previews, CombatHUD/build rack, chime and combat feedback; progression services/Resources supply read-only facts. Use Godot 4.5 [Tween](https://docs.godotengine.org/en/4.5/classes/class_tween.html) and [cached custom drawing](https://docs.godotengine.org/en/4.5/tutorials/2d/custom_drawing_in_2d.html), nearest sampling and original assets/layouts; no fullscreen flashes, shake or enemy-scaled nodes. Keep one reward voice and ≤3 actor effects. Proposed incremental p95 budget: ≤1ms in paired fixed-workload measurements; existing performance misses remain unresolved.

Preserve BASE/Lv1 starts, no permanent leveling, Run Lv15 eligibility, existing branches/XP/RNG/save rules, Later/HUD reopening, pause ownership and protected DEV/F9/release restrictions. Validate three existing window sizes and affected regression/graphical/export suites before implementation acceptance. Natural Lv15 access and human enjoyment remain gates; presentation work cannot silently rebalance them. No code or Spec Kit feature created.
