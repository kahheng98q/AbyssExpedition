# Attack Animation & Combat VFX Validation — 2026-11-29

## Scope & Changes Verified
- **Weapon-height 1:1 pixel-art melee crescents**: `VisualSet.melee_visual_offset` (`aren.tres` `(0, -26)`, `brann.tres` `(0, -30)`), batched `RenderingServer.canvas_item_add_triangle_array` tapered multi-band crescent renderer in `scripts/combat/sword_presentation.gd` + `scripts/combat/melee_arc.gd` + `scripts/ui/promotion_preview.gd` (dark-navy ink outline, ivory razor edge, alternating swing direction, true-reach initial rim glint, distinct Base / Swordmaster twin criss-cross + 360° cyclone / Abyss Swordsman heavy violet cleave / Echo Strike afterimage, integrated Ember amber & Frost shards, ~72% AI companion attenuation).
- **Upgraded 4-frame hero attack choreography (all 11 hero atlases)**: Deterministic rebake via `tools/bake_aren_art.gd`, `tools/bake_neris_art.gd`, and `tools/bake_roster_art.gd` preserving SHA256 sources, exact `idle0` pixels, binary alpha, and approved palettes, paired with `PixelActorPresentation.draw_attack_flourish` weapon-hand bursts and weapon-height `actor_presentation.gd` build signatures.
- **Ranged, Mage, Void Zones & Friendly AoEs**: Dark-outlined 1:1 pixel arrows/piercing bolts/star-arrows/elemental & void orbs (`projectile.gd`), animated runic void zones/singularities (`damage_zone.gd`), and friendly `telegraph.style` (`&"starfall"`, `&"ember_burst"`) fixing the enemy-orange/red semantic overlap on Star Hunter and Elemental Sage.
- **Torso-height Hit Feedback**: `combat_feedback.gd` torso-anchored dark-outlined pixel slash-cuts, diamond starflashes, and elemental impact pops within the existing 48-record cap, preserving Visual Comfort Lock (zero screen flash, camera shake, or hitstop).

## Executed Automated & Graphical Checks (Godot `4.5.stable.official.876b29033`)

| Check | Result | Notes |
| --- | --- | --- |
| Deterministic Bakers (`bake_aren_art.gd`, `bake_neris_art.gd`, `bake_roster_art.gd`) | **PASS (exit 0)** | All 11 hero atlases rebaked cleanly from SHA256-verified sources |
| `validate_pixel_sheet.gd` (all 11 hero atlases) | **PASS (11/11 `valid: true`)** | `empty_cells: 0`, `partial_alpha_pixels: 0`, `issues: []` |
| `validate_content.gd` | **PASS** | 54 Resources, 27 scenes, 136 scripts, `valid=true` |
| `aren_pixel_art` | **PASS** | 362 assertions, 0 failures (includes multi-pose attack & `melee_visual_offset` checks) |
| `pixel_character` | **PASS** | 789 assertions, 0 failures |
| `abilities` | **PASS** | 849 assertions, 0 failures (includes weapon-height `sword_visual` & friendly `telegraph.style` checks) |
| `combat_feedback` | **PASS** | 37 assertions, 0 failures |
| `unit` | **PASS** | 751 assertions, 0 failures |
| `integration_m2` | **PASS** | 97 assertions, 0 failures (includes `PromotionPreview`) |
| `progression_polish` | **PASS** | 15,407 assertions, 0 failures |
| `run_promotion` | **PASS** | 163 assertions, 0 failures |
| `ascension_reveal` | **PASS** | 29 assertions, 0 failures |
| `debug_panel` (protected) | **PASS** | 140 assertions, 0 failures |
| `integration_m3` | **PASS** | 196 assertions, 0 failures |
| `integration_m4` | **PASS** | 6,926 assertions, 0 failures |
| `combat_audio` | **PASS** | 235 assertions, 0 failures |
| `sword_identity_graphical_check.gd` | **PASS** | 720 assertions, 0 failures (3 window sizes, Aren/Brann, 3 branches, 7 states, 10 dense scenes) |
| `debug_graphical_check.gd` (protected) | **PASS** | 116 assertions, 0 failures (3 window sizes, 4 tabs, paused input) |
| `aren_pixel_graphical_check.gd` | **PASS** | 37 assertions, 0 failures |
| `pixel_character_graphical_check.gd` | **PASS** | 25 assertions, 0 failures |
| `run_promotion_graphical_check.gd` | **PASS** | 36 assertions, 0 failures |
| Custom 10-shot `640×360` visual proof capture | **PASS (exit 0, 0 errors)** | Saved under `captures/01`–`10` and visually inspected |

### Known Limitations & Open Items
- `pacing`: 428 assertions, 6 pre-existing failures (`007 frozen offers/ordered decisions/RNG trace unchanged` — documented historical baseline).
- `progression_polish_graphical_check.gd`: 516 assertions, 24 pre-existing failures (`branch applies and choice pause releases` across 6 branches × 4 window sizes due to the prior `AscensionReveal` pause hold).
- `full_run`: Aren (`33,313` ticks, 512 kills) and Lia (`32,870` ticks, 510 kills) both completed victory cleanly with 0 engine errors; Milo hit the 55s `TestWatchdog` wall-clock cap on this host during the third consecutive 10-minute run.
- No new Windows EXE exported in this pass; run current source via `Play Debug.cmd`.
- Human gameplay feel, dense-combat readability, and aesthetic acceptance remain **待人工验收**.
