# Plan
1. Research official game pages; inspect rules, scripts, Resources, scenes and tests; capture existing source.
2. Shared read-only presentation helpers for symbols, category colors and configured compact effect text; cards own only navigation/animation.
3. Preserve original PromotionPreview at full 156px size (compact canvas rejected by full-arc regression); gain space with combined header and horizontal actions. Other classes reuse actual hero visuals. Existing service remains authoritative.
4. Emit an accepted progression signal at successful coordinator mutation. HUD, bounded world feedback and a run-owned single-voice chime consume it. Cosmetic time never changes simulation/time_scale. Chime honors mute/focus/manual/DEV pause.
5. Regression and graphical checks, review actual images, fix issues, document evidence and limitations.

Constitution I–VIII: observable player choices; separate presentation; original geometry/audio; affected automated tests; existing pixel grid; O(party+upgrade types) feedback with <=3 bursts and one extra voice; authorized presentation-only scope; import/regression/graphics checkpoints. Save and RNG formats unchanged.

Performance: fixed three-party effect cap, 12 build symbols, one chime voice; no per-enemy new work. Measure presentation-only dense-scene difference using identical paused controlled workload, plus existing pacing/feedback regression. This cannot certify the historical full-game 16.67ms p95 target or reference hardware.
