# Placeholder provenance

All visuals introduced in Milestone 1 are original geometric/pixel drawings authored by Codex for this project on 2026-10-14. Source: scripts/combat/actor_presentation.gd, scripts/combat/projectile.gd, scripts/combat/melee_arc.gd, scripts/combat/telegraph.gd, scripts/progression/xp_pickup.gd, scripts/world/coast_field.gd and scripts/ui/*.gd. No external/franchise art, fonts or audio were copied. Godot's built-in UI font is supplied by the engine.

| Asset | Creator/source | License | Placeholder | Replacement |
| --- | --- | --- | --- | --- |
| Three hero silhouettes | Codex/original procedural drawing | Project-owned original | Yes | Original 32×32 sheets |
| Six enemy silhouettes | Codex/original procedural drawing | Project-owned original | Yes | Original 32×32 sheets |
| Hierophant silhouette | Codex/original procedural drawing | Project-owned original | Yes | Original 64×64 sheet |
| Arc, arrow, star, bolt | Codex/original procedural drawing | Project-owned original | Yes | Original attack sprites |
| Warnings, hit flash, immunity outline, death pose | Codex/original procedural drawing | Project-owned original | Yes | Original effect frames |
| Coast tiles, gems and interface | Codex/original procedural drawing | Project-owned original | Yes | Original tiles/UI/icons |

## Milestone 2 original procedural placeholders
Creator/source: Abyss Expedition project / locally authored Godot drawing code and VisualSet Resources. Project-owned; no third-party or franchise assets. Six promoted identities and effects are detailed in assets/effects/m2-branches.md. Placeholder status: replace with original pixel animation sheets at the established scale. Runtime drawings only consume simulation state.

## Milestone 3 original placeholders — 2026-10-15

Sera, Brann and Nyra reuse the existing Mage/Swordsman/Archer procedural class silhouettes, including promotion presentations. Identity is shown by names, collection routes and distinct passives. Replacement: original 32×32 character sheets in the established art direction. The green rescue radius/cross and red failure boundary are original project-owned geometry in `scripts/collection/rescue_zone.gd`; replacement: original pixel zone/effect frames preserving the same exact gameplay radius. Guild, recruitment and rescue UI use locally authored Godot layouts and the engine font. No external images, licenses or copied franchise assets were introduced.


## M4 original procedural additions — 2026-10-15

Creator/source: project-authored GDScript drawing, no external asset source. Permission: original project content under the project's existing asset terms. Placeholder status: yes. scripts/world/coast_field.gd draws walkable tidal shelves, shell arcs, driftwood/cult stones and corruption-tinted edge lines; scripts/combat/actor_presentation.gd adds violet corrupted rings/crests and original boss eye/tentacles. scripts/ui/event_choice.gd and corruption_summary.gd provide original text/panel layouts. These use existing 16-pixel terrain, 32-pixel ordinary actor and 64-pixel boss conventions. Replacement: original coastal pixel tiles and sprite-sheet poses matching current silhouettes, warning contrast and simulation-independent timing. No copied franchise or external horror artwork was used.


## Promotion preview reuse - 2026-10-16

Promotion screens reuse project-authored ActorPresentation and profession VisualSet Resources at integer 2x. No external art or gameplay rules in UI. Original procedural placeholders remain replaceable by the planned original animation sheets. Actual release captures: screenshots/convergence-exe-m2-promotion-aren-1280.png and corresponding Lia/Milo screens.

## Q1 original procedural presentation — 2026-10-18

Original 2D drawing code in actor_presentation.gd, melee_arc.gd, projectile.gd, combat_feedback.gd and coast_field.gd creates armor/cloaks/weapons, drowned cult silhouettes, bone-crown single-eyed boss, hit sparks, trails and ruined coastal stonework. No downloaded/copied art, fonts or sounds added; Godot fallback font remains. Authoring: Codex for this project under the user's design authorization. Keep source attribution to this project; formal sprite sheets/animation production and audio are future replacement work. Design articles are references only; no art from those articles is distributed. Real before/v1/after engine captures are retained in screenshots/quality-20261018/ and are labeled controlled diagnostics.


Q1性能修正：海岸原始程序图形由tools/bake_coast_art.gd通过Godot自己的2D渲染烘焙为assets/world/coast-0.png、coast-100.png。运行时按腐化比例混合，不改变碰撞。draw_field保留为可编辑来源；替换地形美术时重新烘焙并核对前后截图。这两张图是本项目原创生成资产，不来自参考游戏或第三方网站。


Q1 enemy-atlas.png is a documentation-traceable, locally baked original sprite atlas: 7 current enemy silhouettes by 8 visual states (two motion poses, normal/hurt, uncorrupted/corrupted), generated only from this project's actor_presentation.gd by tools/bake_enemy_art.gd. Each 64x80 cell includes the original-size body plus decorative rings/shadow; hitboxes are unchanged. It is a performance atlas, not a claim of hand-authored final animation. Runtime warnings/health bars remain live; hero rendering remains procedural. Re-bake after changing source drawing or enemy VisualSet palettes.

<!-- combat-audio-generated:start -->
## Original combat audio — 2026-10-19

Generated by tools/generate_combat_audio.py using only math/random/struct/wave. No external samples or downloads. Private synthesis seed 20261019; runtime never synthesizes or consumes gameplay RNG. Mono 44.1kHz/16-bit PCM, nonlooping; source peak target0.48 (budget0.5). Manifest stores measured lengths/peaks. Listening and real mix acceptance pending.

- attack_arc: 0.090000s; SHA256 036efd04087659a0ed95f88a1a8b52dd7c43ee3855c20353c6ea543994995a49
- attack_straight: 0.100000s; SHA256 851f5ec7735ec0f94e888820a0bcdb5452877dd746f9d000e4436fd960a418f0
- attack_homing: 0.120000s; SHA256 33cda6b61142d774ebdc2b0d25d9f2da220758053c8bab3be69a3dd6378b8940
- hit: 0.064989s; SHA256 1d4cf2a1e305a4ee5c916dfef9bd6b10c43a391f85c91e54a00d7adbb9b52833
- kill: 0.130000s; SHA256 f05b19f909d1f4e7bdc9eef99718a0113d3e1f50d6982c6f6dd6b53e30379144
- hero_hurt: 0.114989s; SHA256 bc1eb99d7c6066f41705bb280e1ed2c98bcca7f38944d7e5e1f9755b9c84fab5
- level: 0.155986s; SHA256 5c68cd35644b011e5e8d58eff87c631a3565ad9f0bc7382aa46f03ff0b87c077
<!-- combat-audio-generated:end -->

## 003 US1 sword identity — 2026-10-21

Original procedural drawing authored in scripts/combat/sword_presentation.gd for this project: single/dual/long sword silhouettes and actual-geometry slash/spin accents. Shared with combat, data-driven by profession VisualSet; no copied/downloaded art, sprites, fonts or libraries. Real controlled Godot screenshots are retained under docs/validation/sword-promotion-identity/us1-graphics-20261021-v2/sword-captures; L8 grayscale files derive only from those engine images. These are procedural placeholders, not finished hand-painted sprite sheets or human-readability acceptance.

## 003 US2 实际恢复反馈 — 2026-10-21

原创程序短回流／一位小数浮字，使用SwordPresentation.draw_heal／heal_text共用纯绘制；主角浅青绿、同伴较弱蓝青，跟随当前恢复者，36主动tick、每队员最多一条，不累加恢复量、不覆盖原48条伤害预算。小正数允许+0.0，满血／拒绝／重复不发成功；真实Godot受控图像位于docs/validation/sword-promotion-identity/us2-graphics-20261021-v2/sword-captures，未引入第三方美术／字体／依赖，不代表人类可读性验收通过。

### 003 US3 示例表现 · 2026-10-21

独立程序绘制，无外部素材；复用SwordPresentation，画布明确示例数值／节奏。250HP／2%来自只读职业配置，初始缺10，第五次示例显示5.0。实际逻辑／布局已验，真实播放及人类理解另验。

#### 003 受控人测试材 — 2026-10-21

实际Godot逻辑视口：三窗口／同Aren15／无同伴／seed101，基础／双刃／长刃普通与第五次18段60tick序列，12段分支灰度。完整原图保留；无名版统一隐藏CombatFeedback全部数字和粒子、固定裁切(192,104,224,176)移除HUD／DEV，保留角色及真实武器弧；灰度Godot L8，不重绘／生成假图。10张双同伴／腐化100／首领预警密集原图单独保留。材料不等于人类辨识通过；私有hash／题序／答案与公开首答页分离，无AI代答。

## 006 progression symbols and reward tones · 2026-10-22
`progression_style.gd` supplies twelve original procedural symbols; existing character renderers supply all branch appearances. `progression_chime.gd` synthesizes two original mono PCM note sequences (0.22s / 0.54s, 22050Hz) in memory. No third-party media, fonts, samples or generated replacement screenshots. Actual screenshots are in docs/validation/progression-polish-20261022. These remain programmer-authored art/audio pending human aesthetic/listening acceptance.


## Neris · 2026-11-27

Original project-owned pixel character: assets/actors/neris-atlas.png (704×128, 88 frames) and neris-portrait.png (32×32). Editable source tools/bake_neris_art.gd writes exact integer pixels using 13 opaque colors plus transparency. An initial original character concept used built-in ImageGen; production atlas is rebuilt from original pixel code, not resampled concept art. No third-party/franchise assets copied. Integrated and controlled visual checks passed; human art/balance acceptance pending. See docs/visual-design/neris.md and docs/validation/neris-20261127/results.md.


## Neris reference alignment · 2026-11-27

User-supplied appearance reference retained at assets/references/neris-approved-reference.png for comparison; not used as a runtime texture. Current atlas/portrait rebuilt from original integer pixel source tools/bake_neris_art.gd: 32x48 cells, 704x192 atlas, 18 opaque colors plus transparent, 88 frames. Built-in ImageGen also produced a cleaned transparent visual reference; production is authored from the local pixel source. Preview checkerboard is only a review background, not atlas pixels. Character identity, gameplay and save systems retained. Current evidence: docs/validation/neris-reference-20261127/results.md. Earlier 32px/13-color entry is historical.


## Neris approved Pixel Snapper source integrated · 2026-11-27

User explicitly authorized integration after standalone cleanup. The exact delivered Neris-PixelSnapper-24.png is retained as assets/actors/neris-pixelsnapper-source.png (SHA256 d9c6e533bb83a4204617dbad6c0eee4de5e9422b4bf83c3341a54921901e2e05). Official Sprite Fusion Pixel Snapper produced the 24-color-limit image from the prior high-resolution reference; alpha was then normalized to 0/255 without repainting. The PNG/engine actually contains22 opaque colors (earlier GDI count21 was inaccurate). tools/bake_neris_art.gd repacks exact crops into96px cells and creates integer cutout motions; idle0 source pixels remain exact. Atlas/portrait are runtime textures, while the source PNG is retained for reproducibility. This replaces the previous hand-coded look, not the character mechanics. Evidence: docs/validation/neris-pixelsnapper-20261127/results.md.

## Aren approved redesign · 2026-11-27

User authorized game integration after the standalone Arren preview. Existing identity remains aren/Aren. The source assets/actors/aren-pixelsnapper-source.png is the exact approved307x102 PNG, SHA256 fd56361235fb48d509ab1576752c905a0b5096e88605055d9abecfc65ded83a1,22 measured opaque colors, binary alpha. Built-in ImageGen used the user's old Aren screenshot as identity reference and the skill-bundled project Neris native artwork as style reference. Official Sprite Fusion Pixel Snapper WASM, auto grid,24-color limit; alpha threshold128 preserved RGB/positions. Tool hashes/settings remain in docs/validation/aren-redesign-20261127/pixel-snapper-provenance.json.

tools/bake_aren_art.gd copies the native pixels into96px cells without repainting/resizing the base idle0. It generates three88-frame cutout atlases and a32px portrait; promotion variants reuse the source sword/hand pixels for dual blades or an8px blade extension. The native source and reproducible baker are retained; no third-party character artwork or franchise assets were used. Basic integer cutout animation is not hand-authored frame animation. See docs/visual-design/aren.md and docs/validation/aren-redesign-20261127/results.md for actual verification and remaining human acceptance.

## UI & Font Overhaul (Gilded Dark-Slate & Weathered Brass) · 2026-11-28

User approved dual SIL OFL 1.1 pixel fonts (vendored from official Google Fonts repository) paired with an original deterministic 9-slice pixel-art UI kit baked by `tools/bake_ui_kit.gd`:

- `assets/fonts/Almendra-Bold.ttf` (SIL OFL 1.1, license `assets/fonts/OFL-Almendra.txt`) — SHA256 `5895ef04d0d56c60083ec302e72db99b952b044ab2b440ee12283649b5edc971` (medieval dark-fantasy display headings, active).
- `assets/fonts/Jersey15-Regular.ttf` (SIL OFL 1.1, license `assets/fonts/OFL-Jersey15.txt`) — SHA256 `dbe00479d62bb3b9fcf0d28f88a021ffc4bd7b01d6ad5c6f74b5fa371bb210ed` (native 15px pixel-grid body/buttons/HUD/combat numbers, antialiasing/subpixel disabled, active).
- `assets/fonts/Jersey25-Regular.ttf` (SIL OFL 1.1, license `assets/fonts/OFL-Jersey25.txt`) — SHA256 `4d4acdd89a748e9548041a3046d95536c500e1a7be9197c6aeef7d980f79d370` (retained optional pixel display font).
- `assets/fonts/Jacquard12-Regular.ttf` & `assets/fonts/PixelifySans.ttf` (SIL OFL 1.1) — superseded after readability review; retained only with their `OFL-*.txt` licenses if needed later.
- `assets/ui/*.png` (18 lossless binary-alpha 9-slice pixel-art textures: ornate/alert/abyss/surface/selected panels, normal/primary/focus buttons, input field, bar frame/fill, divider line/diamond) — 100% original project-owned art deterministically generated by `tools/bake_ui_kit.gd` and wired via `scripts/ui/ui_theme.gd`. Real Godot captures retained under `docs/validation/ui-overhaul-20261128/`. Human aesthetic acceptance pending.

## Full 7-Hero Roster Pixel Snapper Upgrade (Lia, Milo, Sera, Brann, Nyra) · 2026-11-28

User approved standalone Pixel Snapper previews before integration. All five remaining procedural heroes were generated with `neris-style-native.png` and `aren-pixelsnapper-source.png` as visual references, cleaned with the official **Sprite Fusion Pixel Snapper WASM** (`--colors 24`, worker SHA256 `c9d904afbd7f5c710f8c4104b702a4dcacad4c1f15f19d4cc3bb7166465fc488`, WASM SHA256 `f8533cecd6eaa8dd45d489d77a9502ba90403bd14f6154c41900666cb656798d`), binary-alpha normalized (`threshold 128` + enclosed pure-white `>=0.965` pocket cleanup), and deterministically baked into 88-frame 4-direction atlases + `32×32` portraits by `tools/bake_roster_art.gd` (`idle0` 1:1 pixel-identical):

- `assets/actors/lia-pixelsnapper-source.png` (`226×90`, 23 opaque colors, `96×96` cells) — SHA256 `a5ad4e6e814a9cf45333d5feddcca88120a290b54b78b6c4d81518fbb6e542d7`
- `assets/actors/milo-pixelsnapper-source.png` (`233×104`, 23 opaque colors, `112×112` cells) — SHA256 `b7199fe3086ad511b98319be4ce2f4b623c598c46fbd58d3bf5d90aa84cfca73`
- `assets/actors/sera-pixelsnapper-source.png` (`232×114`, 23 opaque colors, `112×120` cells) — SHA256 `7fe174fc1bc7afe0a42dd999e8d90e24dcbaca704ed0a83995a11f9bfe102edd`
- `assets/actors/brann-pixelsnapper-source.png` (`235×105`, 24 opaque colors, `112×112` cells) — SHA256 `fb0f4253a398d1bb9f5ca7d7e2c400e10837d4b171f52c9e0c6da594d0020f8d` (plus deterministic Swordmaster `brann-dual-atlas.png` and Abyss Swordsman `brann-long-atlas.png` baked by `tools/bake_roster_art.gd`)
- `assets/actors/nyra-pixelsnapper-source.png` (`230×108`, 23 opaque colors, `112×112` cells) — SHA256 `15ca441ac644191bfcee756c5e95458065444f8ce477adf1809ab3ccd268409a`

Real Godot captures retained in `docs/validation/roster-pixel-art-20261128/`. Gameplay stats, passives, hitboxes, and save schemas unchanged. Human aesthetic/playtest acceptance pending.

## Aetheran Coast Stage Art Overhaul (Neris Pixel-Snapper Alignment) · 2026-11-28

User approved the Phase 1 standalone `1×`/`2×` stage previews (alongside Lia & Neris) before integration. The modular coastal tileset was generated referencing `neris-style-native.png` and `lia-pixelsnapper-source.png`, cleaned with the official **Sprite Fusion Pixel Snapper WASM** (`--colors 24 --pixel-size 11`, worker SHA256 `c9d904afbd7f5c710f8c4104b702a4dcacad4c1f15f19d4cc3bb7166465fc488`, WASM SHA256 `f8533cecd6eaa8dd45d489d77a9502ba90403bd14f6154c41900666cb656798d`, report archived at `docs/validation/stage-art-20261128/pixel-snapper-provenance.json`), and deterministically composed into `960×540` lossless nearest-neighbor stage textures by `tools/bake_coast_art.gd`:

- `assets/world/coast-tiles-pixelsnapper-source.png` (`146×98`, 21 non-white opaque colors, untouched official Pixel Snapper output) — SHA256 `616818e6bfdea19528a8354fe1dca50ab039a34e5a83228b84c2c7ef41570581`
- `assets/world/coast-0.png` (`960×540`, 0% corruption Weathered Coastal Causeway & Tidal Ruins) — SHA256 `12419dbf64e11ad49bb849d331a4581b4fe91e082690517d81392069efbdc3db`
- `assets/world/coast-100.png` (`960×540`, 100% Abyssal Corruption plum-violet shoreline, creeping veins & glowing sigils) — SHA256 `007572ab146fb42733a95b163a381b6e9ce0066a25e22a2a6b5f604e310b2c46`

Runtime rendering in `scripts/world/coast_field.gd` remains 1–2 baked `draw_texture` calls; `FieldDefinition` bounds (`960×540`), `hero_footprint` (`16px`), perimeter `StaticBody2D` walls, and walkable interior contract are unchanged. Real Godot captures retained in `docs/validation/stage-art-20261128/`. Human aesthetic/playtest acceptance pending.

## All 7 Enemies & Boss Pixel Snapper Redesign · 2026-11-28

User approved Phase 1 standalone `1×`/`2×` Neris scale-lineup and full-turnaround previews before integration. All 7 enemies (6 regular/elite 2-direction enemies + 4-direction Tidebound Hierophant Boss) were generated in Gemini web with `neris-style-native.png` in context, cleaned with the official **Sprite Fusion Pixel Snapper WASM** (worker SHA256 `c9d904afbd7f5c710f8c4104b702a4dcacad4c1f15f19d4cc3bb7166465fc488`, WASM SHA256 `f8533cecd6eaa8dd45d489d77a9502ba90403bd14f6154c41900666cb656798d`), binary-alpha normalized (`threshold 128`, `0` partial-alpha pixels; plus enclosed white staff-crook pocket cleanup on `lantern_cantor`), and deterministically baked into 14 lossless nearest-neighbor 22-column sprite sheets (7 normal + 7 luminance-preserving abyssal-violet corrupted sheets) by `tools/bake_enemy_art.gd` (`idle0` 1:1 pixel-identical):

- `assets/enemies/broodling-pixelsnapper-source.png` (`141×42`, 17 opaque colors, `--colors 24 --pixel-size 5`, `64×48` 2-dir cells) — SHA256 `6d43c1fa912a2ce50b9e344b193e370a75d9cee063fc4321783ae25ade5bf498`
- `assets/enemies/skittering_brinejaw-pixelsnapper-source.png` (`148×49`, 22 opaque colors, `--colors 24 --pixel-size 6`, `80×64` 2-dir cells) — SHA256 `96ea03dd8c6cb3e596f344ffb6061d9d50e28aef211f8a368625e44db13d7c0b`
- `assets/enemies/saltbound_thrall-pixelsnapper-source.png` (`123×65`, 24 opaque colors, `--colors 24 --pixel-size 6`, `80×80` 2-dir cells) — SHA256 `155afbb2758814ee7bf575f3b771aa3f68748af972066315dc0a9ced5e913c9e`
- `assets/enemies/lantern_cantor-pixelsnapper-source.png` (`111×64`, 24 opaque colors, `--colors 24 --pixel-size 6`, `80×80` 2-dir cells) — SHA256 `26880fa2fbd48f2bc1dae86452d4958cc745dd4dae1f4d91880a373222599518`
- `assets/enemies/shellbound_husk-pixelsnapper-source.png` (`147×81`, 24 opaque colors, `--colors 24 --pixel-size 6`, `96×96` 2-dir cells) — SHA256 `38367ae5931fc32bcf971cee2490f86fec4910afd8574f033b65de5b1877e327`
- `assets/enemies/reef_broodmother-pixelsnapper-source.png` (`209×115`, 24 opaque colors, `--colors 24 --pixel-size 4.5`, `128×128` 2-dir cells) — SHA256 `b666f010092605093094ce796bf462e436c95a85ac3aecbc8aa0ed680c05c1ed`
- `assets/enemies/tidebound_hierophant-pixelsnapper-source.png` (`348×153`, 32 opaque colors, `--colors 32 --pixel-size 2.5`, `128×160` 4-dir cells) — SHA256 `774393c31cde51e845a2069f5ed2cfb7aa8b79d29d643acd5f7edda6300bf77d`

Presentation-only integration via `VisualSet` (`sprite_directions`, `corrupted_sprite_sheet`), `PixelActorPresentation.draw_enemy`, and `ActorPresentation`; gameplay stats, collision radii, contact distances, AI timers, and deterministic RNG unchanged. All 14 sheets passed `validate_pixel_sheet.gd`. Real `640×360` Godot captures retained under `docs/validation/enemies-redesign-20261128/`. Human aesthetic and combat playtest acceptance pending.

## Power Awakens Upgrade Icons, Medallions & Build Rack Mini-Icons (Neris Pixel Snapper) · 2026-11-28

User approved the Phase 1 standalone `1×`/`2×` Neris comparison and real-font WYSIWYG card preview before integration. All 12 upgrade icons (`might`, `quick_hands`, `reach`, `echo_strike`, `ironhide`, `vitality`, `swift_boots`, `magnet`, `force`, `ember_touch`, `frost_mark`, `battle_mend`) were user-generated in two `3×2` sheets referencing `neris-style-native.png`, background-removed cleanly, and snapped with the official **Sprite Fusion Pixel Snapper WASM** (`--colors 32`, auto grid, worker SHA256 `c9d904afbd7f5c710f8c4104b702a4dcacad4c1f15f19d4cc3bb7166465fc488`, WASM SHA256 `f8533cecd6eaa8dd45d489d77a9502ba90403bd14f6154c41900666cb656798d`, archived at `docs/validation/upgrade-icons-20261128/pixel-snapper-provenance.json`):

- `assets/ui/upgrades/upgrade-icons-a-pixelsnapper-source.png` (`120×80`, 30 opaque colors across 6 Combat/Offense icons, `0` partial-alpha pixels) — SHA256 `69f137cab5640825798a94f31b2e09283ad3d0dfdadab706b96ac6adc0175926`
- `assets/ui/upgrades/upgrade-icons-b-pixelsnapper-source.png` (`90×60`, 29 opaque colors across 6 Defense/Utility/Element icons, `0` partial-alpha pixels) — SHA256 `f7b39bf693a4a8b641e5d40383b6ca6631eaa516ebe38f0be10d080e5d3e9cd6`

Deterministic baker `tools/bake_upgrade_icons.gd` verifies both source SHA256 hashes and generates 6 lossless binary-alpha textures (`0` partial-alpha pixels, `compress/mode=0`, `mipmaps/generate=false`): `upgrade_icons_40.png` (`480×40`, 12 × `40×40` 1:1 pixel-identical card icons), `upgrade_icons_16.png` (`192×16`, 12 × `16×16` silhouette-preserving HUD mini-icons), `medallion_normal.png` (`54×54`), `medallion_focus.png` (`54×54`), `medallion_ring.png` (`54×54`), and `keycap_badge.png` (`20×16`). Wired purely into presentation via `scripts/ui/progression_style.gd`, `scripts/ui/upgrade_card.gd`, and `scripts/ui/build_rack.gd`; upgrade effects, pool weights, projection logic, and saves are unchanged. Real `640×360` captures and logs are retained under `docs/validation/upgrade-icons-20261128/`. Human aesthetic acceptance pending.

## Aren Promoted Avatars (Swordmaster & Abyss Swordsman) & Ascension Reveal · 2026-11-29

User approved Stage 1 standalone `1×`/`2×` Neris + Base Aren scale-lineup and 4-view previews before integration. Both promoted forms of Aren were user-generated referencing `aren-pixelsnapper-source.png` (identity/proportions) and `neris-style-native.png` (style/pixel density), background-cleaned, snapped with the official **Sprite Fusion Pixel Snapper WASM** (`--colors 24 --pixel-size 4`, worker SHA256 `c9d904afbd7f5c710f8c4104b702a4dcacad4c1f15f19d4cc3bb7166465fc488`, WASM SHA256 `f8533cecd6eaa8dd45d489d77a9502ba90403bd14f6154c41900666cb656798d`), and binary-alpha normalized (`threshold 128`, `0` partial-alpha pixels):

- `assets/actors/aren-swordmaster-pixelsnapper-source.png` (`251×88`, 24 opaque colors, binary alpha) — SHA256 `eb74d7b03211c7ed85c7e7115b75cb1df0515c8aa7920b9000378226368215cd`
- `assets/actors/aren-abyss-pixelsnapper-source.png` (`266×84`, 24 opaque colors, binary alpha) — SHA256 `9c58628d5759aae9ecbb1f7ca992093b65d68a5710d70d6388629a3ab0902721`
- `assets/actors/aren-pixelsnapper-source.png` (`307×102`, 22 opaque colors) — unchanged SHA256 `fd56361235fb48d509ab1576752c905a0b5096e88605055d9abecfc65ded83a1`

Deterministic baker `tools/bake_aren_art.gd` verifies all three source SHA256 hashes, isolates 4 turnaround views via 8-connected components, bakes 88-frame `2112×384` (`96×96` cells, `idle0` 1:1 pixel-identical) atlases (`aren-atlas.png`, `aren-dual-atlas.png`, `aren-long-atlas.png`), and extracts centered `32×32` promoted portraits (`aren-swordmaster-portrait.png`, `aren-abyss-portrait.png`) wired via `VisualSet.profession_portraits` in `data/characters/aren.tres`. `scripts/ui/ascension_reveal.gd` synthesizes two original mono 22050Hz 16-bit PCM ascension fanfares (`heroic` and `abyssal`, ~0.92s) in memory without external audio assets. Real `640×360` captures and validation logs are retained under `docs/validation/aren-promotion-ascension-20261129/`. Human aesthetic, pacing, and listening acceptance pending.

## Flexible Character Movement & Aren 8-Direction Diagonal Views · 2026-11-29

Shared color-block articulated pixel rig baker (`tools/pixel_rig_animator.gd`) upgraded all 7 playable heroes' 11 atlases while keeping every existing approved `*-pixelsnapper-source.png` SHA256, exact source palette, binary alpha, and `idle0` pixels unchanged. Following standalone Preview-First approval of `aren_8dir_preview.md`, base Aren's new diagonal views (`SE` front-right 3/4 + `NE` back-right 3/4, user-generated referencing `aren-pixelsnapper-source.png` and `neris-style-native.png`, exterior white flood-fill cleaned, snapped with official **Sprite Fusion Pixel Snapper WASM** `--pixel-size 6 --palette <Aren 22-color hex>`, worker SHA256 `c9d904afbd7f5c710f8c4104b702a4dcacad4c1f15f19d4cc3bb7166465fc488`, WASM SHA256 `f8533cecd6eaa8dd45d489d77a9502ba90403bd14f6154c41900666cb656798d`, binary-alpha normalized `threshold 128`, `0` partial-alpha pixels) were integrated:

- `assets/actors/aren-diag-pixelsnapper-source.png` (`177×92`, 17 opaque RGB colors — 100% subset of Aren's approved 22-color palette, `0` outside-palette colors, binary alpha) — SHA256 `2a607c5def4cf7c3ef9423f186246eaa4267bcc228efc282af26b2f6eab7e042`
- `assets/actors/aren-atlas.png` (`2112×768`, 8 rows × 22 columns = 176 `96×96` cells: rows `0..3` unchanged `S/E/N/W`, rows `4..7` `SE/NE` + exact horizontal flips `NW/SW`; `22` colors, `0` partial alpha, `validate_pixel_sheet.gd` `valid: true`), wired via `sprite_directions = 8` in `data/characters/aren.tres`.

Real `640×360` diagonal runtime captures (`SE`, `NE`, `NW`), 2× 8-direction turnaround & color-block walk strips, and validation evidence are retained under `docs/validation/movement-flexibility-20261129/`. Human playtest feel and aesthetic acceptance remain open.


## Active Skills & Combat Dash pixel icons & synthesized SFX — 2026-12-01

Original 1:1 native pixel-art icons deterministically baked by `tools/bake_skill_icons.gd` (no external/third-party art, binary alpha 0/255, dark `#0b1420` outlines, semantic-color-locked palettes):
- `assets/ui/skills/skill_icons_40.png` (240×40, 6× `40×40` card icons): SHA256 `f2e05de2bfcf73ac35c57d8bf559e3a8fd39056b281e82454d611269fd6ef3ad`
- `assets/ui/skills/skill_icons_16.png` (96×16, 6× `16×16` HUD icons): SHA256 `cd61a2ebc938343a3c543022a29789b049e89ecddba3b7b607ba71305f84bfcb`
- `assets/ui/skills/dash_icons_16.png` (48×16, 3× `16×16` class dash icons): SHA256 `71596c69501c7f4f1060caea4e53566948517ca040ef8f2858aec30d3e94ce2b`

Combat VFX (`scripts/combat/combat_skill_vfx.gd`) and synthesized active-only WAV cues (`scripts/audio/skill_audio.gd`) are original project-authored code using zero external samples or third-party assets.


## Playable Abyss Enemy 32×32 Portraits (Normal & Corrupted) — 2026-12-01

Deterministically baked by `tools/bake_enemy_art.gd` via exact 1:1 integer crops of view `0` (`idle0`) from the existing SHA256-verified Neris Pixel Snapper enemy sources (`assets/enemies/*-pixelsnapper-source.png`, zero resampling, binary alpha):
- `assets/enemies/{broodling,skittering_brinejaw,saltbound_thrall,lantern_cantor,shellbound_husk,reef_broodmother,tidebound_hierophant}-portrait.png` (`32×32` lossless PNG, native 1:1 crop)
- `assets/enemies/{broodling,skittering_brinejaw,saltbound_thrall,lantern_cantor,shellbound_husk,reef_broodmother,tidebound_hierophant}-corrupted-portrait.png` (`32×32` lossless PNG, outline-preserving `corrupt_color()` transform matching `*-corrupted-sheet.png`)
