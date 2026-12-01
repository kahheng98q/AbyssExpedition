# Abyss Expedition — Canonical Art Direction & Rules

> **Status**: Active project-wide art policy (ratified 2026-11-28). Enforced alongside [`.agents/rules/art-rules.md`](../.agents/rules/art-rules.md), [`.specify/memory/constitution.md`](../.specify/memory/constitution.md) (Principle V), and [`.agents/skills/create-pixel-character/SKILL.md`](../.agents/skills/create-pixel-character/SKILL.md). Historical placeholder and milestone logs are preserved verbatim in the archive section below.

## 1. Viewport, Sampling & Presentation Law

- **Logical Viewport**: `640×360` with integer keep-aspect stretch (`1280×720` default 2× window) and `TEXTURE_FILTER_NEAREST`.
- **1:1 Native Texel Density**: `1` source sprite pixel equals `1` logical pixel in the `640×360` world. Never rescale, anti-alias, or arbitrarily rotate pixel-art sprites at runtime.
- **Import Settings**: Lossless PNG compression, nearest-neighbor sampling, mipmaps disabled.
- **Simulation Separation**: Physics coordinates remain continuous and collision shapes remain gameplay-owned (`16px` hero collision diameter unless changed by an approved gameplay spec). Only visual drawing and camera coordinates round to integer pixels. Presentation reads the active simulation clock and never owns damage, cooldowns, hitboxes, or RNG.

## 2. World & Entity Scale Hierarchy

All entities share the same native pixel density while maintaining a deliberate size hierarchy so playable heroes stay readable inside dense `640×360` survivor waves and bosses command the screen:

| Category | Visible Body Height | Standard Atlas Cell | Examples & Notes |
| --- | --- | --- | --- |
| **Playable Heroes** | `~80–85px` | `96×96` | Neris (`83–85px`), Aren (`83px`), plus future hero redesigns/additions. Preserves `+14px` ground/foot anchor. |
| **Swarm / Small Enemies** | `28–40px` | `48×48` or `64×64` | Broodling, Skittering Brinejaw. Low profile keeps floor space readable. |
| **Standard Enemies** | `52–68px` | `80×80` or `96×96` | Saltbound Thrall, Lantern Cantor, Shellbound Husk. Slightly hunched/compact so `80–85px` heroes stand clearly above crowds. |
| **Elite / Large Enemies** | `76–92px` | `96×96` or `112×112` | Reef Broodmother and heavy elite threats. |
| **Bosses** | `112–136px` | `144×144` or `160×160` | Tidebound Hierophant and chapter bosses; visibly towers over playable heroes. |
| **World Terrain & Props** | `16×16` base grid | Baked / tiled | Walkable flagstones, tidal shelves, low-profile ruins; props must never mimic solid walls unless collidable. |

## 3. Unified Neris Pixel Snapper Visual Style

- **Canonical Visual Reference**: [`.agents/skills/create-pixel-character/references/images/neris-style-native.png`](../.agents/skills/create-pixel-character/references/images/neris-style-native.png) (`278×94`, 22 measured opaque colors from a 24-color setting, binary alpha, SHA256 `d9c6e533bb83a4204617dbad6c0eee4de5e9422b4bf83c3341a54921901e2e05`). Always inspect and pass this native image as the style reference when generating new character or creature art.
- **Stylized Proportions**: Compact dark-fantasy adventurer anatomy — prominent head/headwear, short sturdy limbs, broad readable torso, clear silhouette features that survive in grayscale. Reject tall, slender anime/realistic proportions.
- **Outlines & Shading**: Crisp `1–2px` dark navy/near-black outer contours; `2–3` flat color clusters per material; consistent upper-left light direction; minimal purposeful face and hair clusters (never individually painted hair strands, airbrushed gradients, dithering noise, or mixed pixel sizes/"mixels").
- **Transparency**: Binary alpha (`0` or `255`) for all solid character, creature, and prop sprites. Intentional translucent VFX/shadows must be authored explicitly, never left as Accidental anti-aliased edge fringe.
- **Palette Budgets**:
  - **Playable Heroes & Standard/Elite Enemies**: `~16–24` measured opaque colors (`24`-color Pixel Snapper target by default).
  - **Bosses**: Up to `32` measured opaque colors.
- **Environment Contrast Rule**: Terrain and floor details use lower-contrast, desaturated coastal slate/stone/brine ramps with `0–1px` muted outlines (never heavy actor-weight dark outlines) so characters, enemies, pickups, and telegraphs separate effortlessly from the ground.

## 4. Animation & Branching Promotion Standards

- **State Priority**: `death > hurt > attack > move > idle`, driven solely by the active simulation clock (respecting pause, focus loss, and `1×/2×/4×` speed).
- **Playable Heroes (Two-Stage Standard)**:
  - Layout: `4 directions (South, East, North, West) × 22 columns` (`2112×384` at `96×96` cells):
    - `idle`: `4` frames @ `6 FPS` (`idle0` must remain 100% pixel-identical to the approved turnaround crop).
    - `move`: `6` frames @ `10 FPS`.
    - `attack`: `4` frames across the real `12` active attack ticks.
    - `hurt`: `2` frames across the real `8` active hurt ticks.
    - `death`: `6` frames @ `8 FPS`, holding the final downed frame.
  - **Stage 1 Baseline**: Deterministic integer-cutout baker (`tools/bake_*_art.gd`) shifting body/limb/weapon regions by whole pixels without resampling or repainting `idle0`.
  - **Stage 2 Optional Upgrade**: True multi-pose keyframe sheets (authored or Pixel-Snapper cleaned) adhering to the exact same cell layout, anchor, and palette rules.
- **Enemies & Bosses**:
  - Regular/elite enemies: `2-direction` (left/right) sheets covering `idle/move`, `windup/attack`, `hurt`, and `death` (plus corruption overlay/state support).
  - Bosses: `4-direction` sheets covering `idle/move`, `windup/attack`, `hurt`, and `death`.
- **Branching Promotions (Aren Model)**:
  - Promoted heroes must preserve their recognizable character face, hair, and personal color identity while differentiating branches via `VisualSet.profession_sprite_sheets` with **distinct weapon/equipment silhouettes** readable at `1×` and in grayscale (e.g., Aren's single blade vs. dual blades vs. extended greatsword).
  - Tiny procedural accent rectangles are permitted only as temporary fallbacks before branch sheets are baked.

## 5. Color Language, Factions & Combat Readability

### Strictly Reserved Gameplay Semantic Colors
Never dilute these colors on ordinary hero clothing, neutral props, or walkable floor textures:
- **Bright Orange (`#ffc240`) -> Bright Red**: Enemy attack telegraphs, warning cones/rings, and hazard impacts **only**.
- **Bright Cyan**: XP diamonds, collectible pickups, and neutral UI information **only**.
- **Mint / Seafoam Green**: Actual HP recovery (`+X.X` heal feedback) and Rescue Zone safe circle **only**.
- **Party Ownership & Player Damage**:
  - Active Leader: Pale gold (`#f3dc9e`) overhead triangle + mint-teal (`#a9e8d2`) ground ring.
  - AI Companions: Muted slate-teal (`#8aa9b1`) ground ring (visually subordinate to leader).
  - Player Hurt: Coral floating numbers + controlled invulnerability alpha blink.

### Faction Palette Separation
- **Guild Heroes**: Grounded fantasy materials — warm bone/ivory highlights, rich brown leather, forged steel/aged brass, and varied muted cloth (coastal teal, deep indigo, weathered crimson, ochre). Abyss-aligned promotions (`Abyss Swordsman`, `Void Caster`) restrict violet to weapon blades, runes, or small trim accents — never full corrupted-enemy purple silhouettes.
- **Abyss Enemies & Corruption**: Drowned chitin, wet kelp, salt-bleached bone, and abyssal slate, paired with high-chroma **violet/magenta crests and rings** (`#b866f2` / `#cc8aff`) reserved for Abyssal Corruption (`#3b304d` shoreline shift).

### Visual Comfort Lock
- **Prohibited Effects**: No full-screen white/red flashes, no camera shake, and no hitstop/time-scale distortion. Keep floating damage/heal text within strict active-tick and count budgets.

## 6. UI Portraits, Cards & Interface Aesthetics

- **Standard Hero Card Portrait**: `32×32` integer head/upper-body crop extracted directly from the approved front `idle0` sprite, rendered with `TEXTURE_FILTER_NEAREST` at integer multiples (`1×` inside `88×94` Guild cards with `40px` portrait slots; `2×` = `64×64` inside `72px` detail headers).
- **Optional High-Detail Portraits**: Dedicated `64×64` Pixel Snapper bust portraits in the same Neris cluster/palette style may be added later for major inspect, summon reveal, or story screens without breaking card layouts.
- **Interface Surfaces & Icons**: Restrained dark-slate panels (`#14232e` / `#263c40`), aged gold (`Style.GOLD`) primary actions and selected borders, coastal teal (`Style.TEAL`) ownership/stat text, crisp `12–16px` / `32px` pixel/clean line symbols, compact minimal copy, and original project-owned assets (no third-party copyrighted fonts or franchise UI art).

## 7. Production Pipeline, Preview Gate & Legacy Placeholders

1. **Preview-First Gate**: Any ambiguous or standalone art request defaults to **preview-only** in an isolated scratch/output directory. Deliver native-scale PNGs plus labeled nearest-neighbor integer-zoom comparisons side-by-side with the bundled Neris native reference first. Touch game files (`assets/`, `data/`, `tools/`, `docs/`) **only** when the user explicitly requests integration upfront or approves the preview.
2. **Sprite Fusion Pixel Snapper Cleanup**: Clean AI-generated or off-grid artwork with the official **Sprite Fusion Pixel Snapper** CLI or verified official WASM (`scripts/run_pixel_snapper.mjs` in `create-pixel-character`), followed by a documented binary alpha pass (`threshold 128`, mapping `<128 -> 0` and `>=128 -> 255` without altering RGB or pixel positions) for solid sprites. Never claim simple nearest-neighbor downscaling/quantization is Pixel Snapper.
3. **Provenance & Reproducibility**: Every integrated sprite asset must retain:
   - Untouched approved Pixel Snapper native source PNG (`assets/.../*-pixelsnapper-source.png`) verified by **SHA256**.
   - Reproducible integer baker script (`tools/bake_*_art.gd`) and atlas check (`validate_pixel_sheet.gd`).
   - Updated attribution/hash entry in [`assets/provenance.md`](../assets/provenance.md) and required project docs (`docs/game-development-dashboard.html`, `docs/IMPLEMENTATION_OVERVIEW.md`, `README.md`) when game assets change.
4. **Incremental Legacy Placeholder Policy**: Existing procedural placeholders (remaining 5 heroes — Lia, Milo, Sera, Brann, Nyra — plus current procedural enemy/coast/VFX assets) remain valid runtime fallbacks until replaced one-by-one upon explicit request. Never silently bulk-replace working placeholders, and never add new assets that revert to outdated placeholder conventions.

---

## Historical Milestones & Implementation Log (Archive)

# Original placeholder conventions

640×360 logical viewport, integer keep-aspect viewport stretch, nearest sampling. World tiles 16×16, actor canvases 32×32, boss 64×64; hero collision diameter 16 pixels. Continuous physics; round only drawing and camera presentation.

Original procedural pixel silhouettes: swordsman with blade, archer with bow, mage with star; thrall diamond, brinejaw crab, cantor lantern, husk shell, broodmother tentacles, broodling small triangle, boss crowned cult silhouette. White hero ring and dark outlines keep ownership clear. Orange outlined warnings precede red impacts. Cyan diamond XP.

Presentation state priority: death > hurt > attack > move > idle. Placeholder states use procedural poses/flash rather than finished sprite sheets; target replacement timing idle 4/6 FPS, move 6/10 FPS, attack 4/12 FPS, hurt 2/12 FPS, death 6/8 FPS. Nothing in presentation changes damage or cooldowns. Replace silhouettes with original sprite sheets at the same canvas size.


M4: Aetheran shallow tidal shelves remain safely walkable; decorative cult stones have muted outlines. Corruption changes shoreline tint, never safe-ground collision or warning colors. Corrupted normals keep the existing behavior silhouette plus a violet forked crest/ring; the Hierophant adds original tentacles and a pale single eye within its 64-pixel canvas. Orange warnings remain distinct from violet ambient feedback. All additions are original procedural placeholders with replacement records in assets/provenance.md.

## Q1 表现约定 — 2026-10-18

沿用640×360、最近邻、32px常规角色与64px首领。新增原创程序披风/装甲/武器朝向、分段触须与独眼骨冠；主角头顶浅金标记和地面椭圆，同伴保留较弱识别环。攻击是快速扫斩并在真实命中tick显示完整范围边缘；细亮刃沿弧扫过后收势。伤害数字取实际扣血，敌方为青/击杀浅金，玩家受伤为珊瑚色；48条上限/36tick，不用全屏闪光、镜头抖动或时间缩放。静态低对比破碎石路与潮汐浅滩均可走，场景装饰不可伪装为障碍。

第一版HUD文字重叠已通过截图发现并修正。仍属于程序像素美术，正式精灵表、原创音效和真人密集画面辨识未完成；不能称为最终商业美术。所有素材和样式由本项目原创绘制，设计参考见Q1报告。

Q1密集敌人已从同源程序绘图生成8状态图集，主体原比例不变，图集单元额外包含阴影与腐化外环。运行时选择对应动作/受击/腐化帧；预警与血条继续实时绘制。图集缓存中的敌人阴影跟随1px步态，原程序绘图与烘焙脚本保留供修改。现有敌人图集是性能用原创资产，正式手工角色动画仍待制作。

## 003 US1 剑系身份 — 2026-10-21

原创程序像素：VisualSet.sword_identity配置single／dual／long，由sword_presentation.gd共享绘制，保留32px主体／nearest／整数绘制位置。单刃17px、双刃两组17px、长刃26px仅是武器装饰尺度，不定义判定；动作12tick，death > hurt > attack > move > idle，主角浅金／同伴较弱标记最后绘制。真实剑弧读取原几何，0°／+20°同时可见，第五次360°，10主动tick，色彩辅助身份，不用敌方橙／红危险语义。逻辑与真实受控图形已验，五人灰度／密集辨识尚待验。

## 003 US2 实际恢复反馈 — 2026-10-21

原创程序短回流／一位小数浮字，使用SwordPresentation.draw_heal／heal_text共用纯绘制；主角浅青绿、同伴较弱蓝青，跟随当前恢复者，36主动tick、每队员最多一条，不累加恢复量、不覆盖原48条伤害预算。小正数允许+0.0，满血／拒绝／重复不发成功；真实Godot受控图像位于docs/validation/sword-promotion-identity/us2-graphics-20261021-v2/sword-captures，未引入第三方美术／字体／依赖，不代表人类可读性验收通过。

### 003 US3 示例表现 · 2026-10-21

独立程序绘制，无外部素材；复用SwordPresentation，画布明确示例数值／节奏。250HP／2%来自只读职业配置，初始缺10，第五次示例显示5.0。实际逻辑／布局已验，真实播放及人类理解另验。

#### 003 受控人测试材 — 2026-10-21

实际Godot逻辑视口：三窗口／同Aren15／无同伴／seed101，基础／双刃／长刃普通与第五次18段60tick序列，12段分支灰度。完整原图保留；无名版统一隐藏CombatFeedback全部数字和粒子、固定裁切(192,104,224,176)移除HUD／DEV，保留角色及真实武器弧；灰度Godot L8，不重绘／生成假图。10张双同伴／腐化100／首领预警密集原图单独保留。材料不等于人类辨识通过；私有hash／题序／答案与公开首答页分离，无AI代答。

## 005 Guild presentation · 2026-10-22
沿用640×360／nearest／整数窗口缩放。旧金色为主行动和选中状态，青色为归属与信息。
原创程序石厅、月窗、暖灯；复用coast-0.png与实际hero场景，角色整数1×／2×显示。
短淡入和10Hz灯光仅装饰，不读写游戏随机数。正式人物立绘与精修背景仍待制作。
设计来源与限制见 [Guild Hub](visual-design/guild-hub.md)。

## 006 成长表现 · 2026-10-22
原有640×360/nearest像素风；12种原创线条符号，以类别颜色与阶数区分成长，不虚构随机稀有度。金色觉醒、180ms淡入/45ms错开、100ms焦点；无全屏闪光/镜头震动/强制停顿。转职保留原剑系真实几何示例，完整画布156px；合并标题与横排操作腾出空间，弓法使用真实角色2倍外观。新增42主动tick、每队员一条的成功放射线；火/霜/回响攻击签名最多6笔，12项构筑栏固定空间。原合成奖励音两/四音阶，单声部，非第三方资产。设计与素材出处见[006报告](visual-design/progression-polish.md)，人工审美/听感待验。


## 008 潮灯游侠 · 2026-11-27

Neris使用原创32×32四方向图集，13色、二值alpha；88帧涵盖idle/move/attack/hurt/death。保持nearest、脚底锚点、整数位置与UI整数倍率；优先级death > hurt > attack > move > idle。主动时钟驱动动画，真实攻击仍为12tick、受伤8tick；idle6fps、move10fps、death8fps末帧保持。角色图集独立于职业，转职保留身份并加职业标记。其他六人仍为程序美术。详见[设计](visual-design/neris.md)及[受控验证](validation/neris-20261127/results.md)。


## 008 Neris参考对齐 · 当前规格 · 2026-11-27

用户参考要求更修长的尖帽/长衣比例：Neris单独采用32×48原生单元，18种不透明材料色、透明背景、四向88帧；其他角色沿用原规格。世界1源像素对应1逻辑像素，不缩放回32×32；脚底仍+14px，碰撞/物理不变。头像是32×32上身裁切。VisualSet.sprite_cell_size明示尺寸，绘制与头顶归属标记读取该值。保留深蓝披风、青色帽沿、骨白双肩甲与金青灯的材质分区。[受控验证](validation/neris-reference-20261127/results.md)。


## 008 Pixel Snapper原图接入 · 当前 · 2026-11-27

替换此前程序重画：Neris使用已交付24色设置版的原始像素（PNG/Godot实际22种不透明色），96×96透明帧格容纳54×85等四方向主体，不缩放、不重新描脸。人物显示更高，碰撞与世界网格不变；idle0必须与源裁片逐像素相同。88帧基础切片动作采用整数位移/抬脚/衣摆与倒地。可选sprite_top_padding与projectile_visual_offset分别控制标记/箭矢绘制，其他角色默认0；不把高度改动写入伤害或物理路径。[当前图像和检查](validation/neris-pixelsnapper-20261127/results.md)。

## 009 Aren 原稿接入 · 2026-11-27

Aren沿用Neris原生像素比例：83px主体、96×96透明帧格、22种实际材料色、二值alpha；青色头带与短衣、棕发、骨白肩甲、短披肩及直剑。确认原稿按1:1复制，基础切片动画88帧；同源武器派生双剑／长剑，职业贴图只影响表现。保留原脚底／碰撞、状态优先级与主动时钟；头像整数倍率。其余五名角色沿用职业程序美术。[设计与来源](visual-design/aren.md) · [实际验证](validation/aren-redesign-20261127/results.md)。人工审美与密集辨识仍待验。

## UI 与字体重制（Gilded Dark-Slate & Weathered Brass）· 2026-11-28

统一 `scripts/ui/ui_theme.gd`（`UITheme`）与 `tools/bake_ui_kit.gd` 烘焙的 18 张原创二值 alpha 9-slice 像素框（`assets/ui/*.png`），搭配经批准的 SIL OFL 1.1 字体组合：`Almendra Bold`（中世纪暗黑奇幻衬线标题，高辨识度）+ `Jersey 15`（原生 15px 像素网格正文/按钮/HUD/浮字，禁用抗锯齿与亚像素定位，保持 640×360 数字与文字锐利清晰）。覆盖所有菜单、弹窗（普通金铜 / 告警铜红 / 深渊紫）、公会界面、英雄/升级卡与战斗 HUD 进度条；受保护 DEV/F9 面板独立使用 `UITheme.make_dev_theme()` 保持简洁开发风格与清晰像素字体。来源与校验见 `assets/provenance.md` 与 `docs/validation/ui-overhaul-20261128/`；人工审美待验。

## 海岸舞台像素对齐（Aetheran Coast · Neris Pixel Snapper）· 2026-11-28

在 Phase 1 独立 `1×/2×` 预览确认后，将 `assets/world/coast-0.png` 与 `coast-100.png`（`960×540`）由旧程序矩形占位升级为与全 7 名 `~80–85px` 英雄同风格的**风化海岸石道与潮汐遗迹**。原生模块化像素源 `assets/world/coast-tiles-pixelsnapper-source.png`（`146×98`，21 种非白不透明色，官方 Sprite Fusion Pixel Snapper WASM `--colors 24 --pixel-size 11` 清理）由 `tools/bake_coast_art.gd` 确定性 1:1 烘焙为无缝海岸苔砾地表、英雄比例风化/裂苔石板大道、中央嵌入罗盘圣所、四座低矮可通行符文石台、南部分层浅潮与石砌边界墙；`100%` 腐化态叠加暗紫潮线、蔓延深渊裂纹与柔和紫光符文，严格保留橙红预警/亮青经验/薄荷恢复语义色与 `coast_field.gd` 1–2 次绘制及原碰撞契约。实机截图见 `docs/validation/stage-art-20261128/`；人工审美与手感待验。


## 全 7 种敌人与首领像素重制（Neris Pixel Snapper）· 2026-11-28

在 Phase 1 独立 `1×/2×` 比例对照与全视角预览确认后，将全部 6 种常规/精英敌人（`broodling`、`skittering_brinejaw`、`saltbound_thrall`、`lantern_cantor`、`shellbound_husk`、`reef_broodmother`）与 `Tidebound Hierophant` 首领由旧程序占位图集升级为与全 7 名英雄及海岸舞台统一的 **Neris Pixel Snapper** 原生 1:1 像素风。7 份原稿均以 `neris-style-native.png` 为视觉参考生成并经官方 Sprite Fusion Pixel Snapper WASM 清理与二值 alpha 归一化（常规/精英 ≤24 色、首领 32 色、0 半透明像素）；`tools/bake_enemy_art.gd` 按 SHA256 校验确定性烘焙 14 张 22 列图集（常规 2 向 / 首领 4 向，含保轮廓暗紫腐化变体，`idle0` 与原稿逐像素一致）。Brinejaw（风化褐甲骨钳）与 Lantern Cantor（苍白海沫幽光灯）严格避开橙红预警语义色；经 `VisualSet` / `PixelActorPresentation.draw_enemy` / `ActorPresentation` 纯表现接入，碰撞半径、接触距离、数值与随机流零改动。实机 `640×360` 截图与验证日志见 `docs/validation/enemies-redesign-20261128/`；人工审美与手感待验。

## Power Awakens 12 种升级像素图标与卡片精修（Neris Pixel Snapper）· 2026-11-28

在 Phase 1 独立 `1×/2×` Neris 比例对照与真字体卡片预览确认后，将全部 12 种局内升级图标由旧单色程序折线升级为全彩 **Neris Pixel Snapper** 暗黑奇幻像素道具图标（`assets/ui/upgrades/upgrade-icons-a/b-pixelsnapper-source.png`，官方 WASM `--colors 32` 自动网格、`0` 半透明像素；`Ember Touch` 使用暖琥珀火盆避开敌方预警红）。`tools/bake_upgrade_icons.gd` 校验原稿 SHA256 后确定性烘焙 1:1 原生 `40×40` 卡片图集（`upgrade_icons_40.png`）、保轮廓 `16×16` 战斗 HUD 构筑栏迷你图集（`upgrade_icons_16.png`）、`54×54` 八角做旧黄铜勋章（普通/聚焦态+分类色内环）及 `20×16` 斜角键帽。纯表现接入 `progression_style.gd`、`upgrade_card.gd`（顶栏分类标签框、标题分割线与动态高度数值变化胶囊）及 `build_rack.gd`（1:1 整数绘制，取代旧 `0.75×` 缩放），不改任何升级数值、概率或存档。实机 `640×360` 全部 12 张卡与战斗 HUD 截图见 `docs/validation/upgrade-icons-20261128/`；人工审美待验。

## Aren 转职专属像素形象与火纹风晋阶演出（Ascension Reveal）· 2026-11-29

在 Stage 1 独立 `1×/2×` Neris 与原版 Aren 比例对照预览确认后，将 Aren 的两条 `RUN Lv15` 转职分支（`Swordmaster` 金饰双剑装束与 `Abyss Swordsman` 高领暗铁符文巨剑装束）由旧武器贴片升级为两套完整 **Neris Pixel Snapper** 原生 1:1 四方向像素原稿（官方 WASM `--colors 24 --pixel-size 4`、二值 alpha、保留 Aren 蓬松棕发/面容与紧凑头身比，深渊紫严格限定于巨剑符文刃与披风底缘）。`tools/bake_aren_art.gd` 校验三份原稿 SHA256 后确定性烘焙 3 张 88 帧 `2112×384` 图集与 `32×32` 转职头像（经 `VisualSet.profession_portraits` 接入）。同步升级剑系 `PromotionPreview` 与弓/法 `BranchPreview` 直接渲染真实转职像素精灵，并在 `RevealLayer`（`layer=25`，严守受保护 `DEV / F9` `layer=100` 之下）新增火纹 GBA 风格纯表现晋阶演出 `AscensionReveal`（局域化光柱变身 + `2×` 整数转职形象与头像徽章 + 原创合成英雄/深渊双色号角音效，全程零全屏闪光/零震屏/零顿帧、支持 200ms 防误触后随时跳过）。实机 `640×360` 截图与验证日志见 `docs/validation/aren-promotion-ascension-20261129/`；人工审美、节奏与听感待验。

## 全角色攻击动画与战斗特效像素升级（Attack Animation & Combat VFX）· 2026-11-29

全面升级全部 7 名可玩角色与 6 条转职分支的攻击表现（敌人保持不变），严格恪守 `640×360` 整数像素、零全屏闪光/零震屏/零顿帧与语义色锁（零碰撞/伤害/冷却/随机流改动）：
- **剑系主视角弧斩（`SwordPresentation.draw_arc` / `melee_arc.gd` / `PromotionPreview`）**：新增 `VisualSet.melee_visual_offset`（Aren `-26px` / Brann `-30px`）将弧斩锚点由脚底抬升至武器/胸口高度（地面判定不变）；以无三角化错误风险的 `draw_primitive` 渐变月牙带取代旧细线多边形，具备 `#09131e` 暗蓝外轮廓、象牙白锋刃、奇偶交替挥砍方向、首 3 帧真实射程外缘闪光与火花消散。全分支形态区分：基础海钢青弧、`Swordmaster` 金银对向双剑交叉斩与第 5 击 `360°` 双刃黄金旋风、`Abyss Swordsman` 宽幅暗铁紫纹重劈、`Echo Strike` 幽影残像弧，并内置 `Ember Touch`（暖琥珀火点，严避敌方预警红）与 `Frost Mark`（冰蓝菱晶）。
- **11 张英雄图集 4 帧出招重构与手部光效**：升级 `tools/bake_aren_art.gd`、`bake_neris_art.gd`、`bake_roster_art.gd` 的 `col 10–13` 攻击帧（剑系蓄力下蹲→前踏纵劈+披风甩动+武器突刺→收势；弓系拉弓蓄势→放弦后坐；法系举杖聚能→前推施法），100% 保留源 PNG SHA256、`idle0` 逐像素一致、二值 alpha 与原色调板；在 `PixelActorPresentation.draw_attack_flourish` 补充武器手部剑芒/弦闪/法阵环，并将 `actor_presentation.gd` 构筑徽记抬升至武器高度。
- **弓/法投射物、虚空领域与友方 AoE 修复**：`projectile.gd` 升级为暗描边像素羽箭/翡翠穿透弩箭/星光箭/暖琥珀火球/冰晶/虚空符文弹；`damage_zone.gd` 升级为时钟驱动旋转符文裂隙与向心引力流；`telegraph.gd` 新增友好样式 `&"starfall"`（星穹金青光柱）与 `&"ember_burst"`（暖琥珀爆环），消除友方技能复用敌方红橙预警的语义冲突。
- **胸口命中反馈与同伴层级**：`combat_feedback.gd` 将命中火花抬升至敌人胸口（`-18px`）并升级为暗描边斜向像素斩痕、星闪与元素爆点（严守 48 条预算）；AI 同伴攻击特效采用约 `72%–74%` 柔和透明度以突出主角主视觉。实机 `640×360` 全职业 10 组截图与验证记录见 `docs/validation/attack-animation-20261129/`；人工手感与密集画面辨识待验。

## 角色移动流畅度与八方向骨骼管线（Phase A + Phase B · 2026-11-29）

在保持确定性物理、碰撞、判定与随机流零改动的前提下，升级全 7 名英雄（11 张图集）的移动动画与运行时朝向流畅度，并完成基础 Aren 8 方向垂直切片：
- **色块分段像素骨骼烘焙器（`tools/pixel_rig_animator.gd`）**：将批准的 Pixel Snapper 原稿按解剖部位自动分段（完整头部、连贯胸腹、后披风、外置武器/法杖、双靴），以 6 帧全幅跨步（侧向双靴 `±5px` 剪刀步与抬膝过步、正面交替抬膝）、身体前倾弹跳、头颈 1 帧滞后随动、披风波浪拖尾与同调色板接缝修补取代旧 1–2px 切片；严格保留原稿 SHA256、`idle0` 逐像素一致、二值 alpha 与原色调板。
- **向后兼容 8 方向契约与流畅走A（`VisualSet` / `PixelActorPresentation`）**：`VisualSet.sprite_directions` 支持 `2/4/8`（行序 `0=S, 1=E, 2=N, 3=W, 4=SE, 5=NE, 6=NW, 7=SW`，允许转职图集独立采用 4/8 向）；新增 `direction_for_8`、`±6°` 角度滞回防抖、模拟时钟步幅连贯性、走A 6 tick 短暂转向回正与中性石尘脚步微尘。
- **Aren 8 方向对角原稿接入（Phase B）**：在独立 `1×/2×` 8 向预览确认后，将经官方 Sprite Fusion Pixel Snapper WASM（`--pixel-size 6`，锁定 Aren 22 色调色板，实测 17 色、`0` 调色板外杂色、`0` 半透明）清理的 `assets/actors/aren-diag-pixelsnapper-source.png` 接入 `tools/bake_aren_art.gd` 与 `data/characters/aren.tres`（`sprite_directions = 8`），确定性烘焙 `2112×768`（176 帧）8 向图集（`SE/NE` + 镜像 `NW/SW`），转职分支保持兼容 4 向。色块对照条、实机 `640×360` 斜向移动截图与验证记录见 `docs/validation/movement-flexibility-20261129/results.md`；人工手感待验。

## 攻击武器挥动与出招表现升级（Weapon Attack Motion · 2026-11-30）

在保持 1:1 原生像素、零抗锯齿、原稿调色板与零数值改动的前提下，升级全部 7 名英雄（11 张图集）攻击时的武器动态：
- **握柄枢轴反向映射像素挥动（`tools/pixel_rig_animator.gd`）**：将 `col 10–13` 的武器由平移升级为绕手部握柄枢轴的无空洞整数旋转（剑系 `-34°` 高举蓄力 → `+62°` 横劈冲击+同调色板刀影残像 → `+86°` 低扫收势 → `+20°` 回正，Swordmaster 双剑独立交叉斩、Aren 8 向对角独立挥砍；弓系 `-14°` 拉弦 → `+20°` 放弦后坐弹跳；法系 `-16°` 举杖聚能 → `+28°` 前探直指施法，含 Sera 整杖与水晶球独立区域），严格保留源 SHA256、`idle0` 与二值 alpha。
- **动态出招刀芒与走A打击停留（`pixel_actor_presentation.gd`）**：走A 打击窗口细调为 7 tick（3 tick 水平劈砍峰值停留），升级 `draw_attack_flourish` 为 3 段弧形剑尖疾影（剑圣双刃交叉闪弧）、拉弦回弹+双层气浪折线及随杖尖前推展开的施法符文星芒。2× 4 帧出招条与实机 `640×360` 截图见 `docs/validation/weapon-attack-20261130/results.md`；人工手感待验。
