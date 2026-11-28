# Abyss Expedition · 实现概览

[离线开发图鉴](game-development-dashboard.html) · [Spec Kit](../specs/001-abyss-expedition-mvp/spec.md) · [开发记录](development.md)

**更新 · 2026-11-28 Power Awakens 12 种升级像素图标与卡片精修**：在 Phase 1 独立 `1×/2×` 预览确认后，将全部 12 种局内升级图标由旧单色折线升级为全彩 **Neris Pixel Snapper** 暗黑奇幻像素图标（官方 WASM 清理、`0` 半透明），由 `tools/bake_upgrade_icons.gd` 校验 SHA256 确定性烘焙 1:1 原生 `40×40` 卡片图集、保轮廓 `16×16` 战斗 HUD 构筑栏图集、`54×54` 八角黄铜勋章（普通/聚焦态+分类色内环）与 `20×16` 斜角键帽；纯表现接入 `progression_style.gd`、`upgrade_card.gd`（分类标签框、标题黄铜分割线与动态高度数值变化胶囊）及 `build_rack.gd`，数值/概率/存档不变。自动与受控图形全过（`progression_polish` 15,407、`unit` 751、`debug_panel` 140、`progression-polish-graphical` 516、`debug-graphical` 116，全 0 失败）。实机截图与记录见 [upgrade-icons-20261128](validation/upgrade-icons-20261128/results.md)；人工审美待验。

**更新 · 2026-11-28 全 7 种敌人与首领像素重制（Neris Pixel Snapper）**：在 Phase 1 比例对照与全视角预览确认后，将全部 6 种常规/精英敌人（Broodling、Skittering Brinejaw、Saltbound Thrall、Lantern Cantor、Shellbound Husk、Reef Broodmother）与 `Tidebound Hierophant` 首领升级为与全 7 名英雄及海岸舞台统一的 Neris Pixel Snapper 原生 1:1 像素风。7 份原稿经官方 Sprite Fusion Pixel Snapper WASM 清理（常规 ≤24 色、首领 32 色、0 半透明），由 `tools/bake_enemy_art.gd` 确定性烘焙 14 张 22 列图集（常规 2 向 / 首领 4 向，含保轮廓暗紫腐化变体）；通过 `VisualSet` / `PixelActorPresentation.draw_enemy` 纯表现接入，碰撞半径、接触距离、属性与随机流零改动。14 张图集全部通过 `validate_pixel_sheet.gd`；自动与受控图形回归通过（`unit` 751、`integration_m1` 135、`combat_feedback` 37、`integration_m4` 6,926、`debug_panel` 140、`debug-graphical` 116、`graphical`/`m2–m4-graphical`/`sword-graphical` 等全过；既有 `scene_smoke` 1 项与 `replay` 6 项基线失败不变，`sword-realtime` 受后台窗口焦点影响）。实机截图见 [enemies-redesign-20261128](validation/enemies-redesign-20261128/)；人工审美与手感待验。

**更新 · 2026-11-28 海岸舞台像素对齐（Aetheran Coast）**：在 Phase 1 预览确认后，将 `assets/world/coast-0.png` / `coast-100.png`（`960×540`）升级为与全 7 名 Neris Pixel Snapper 英雄一致的**风化海岸石道与潮汐遗迹**；经官方 Sprite Fusion Pixel Snapper WASM 清理的模块化源图（`coast-tiles-pixelsnapper-source.png`，21 色）由 `tools/bake_coast_art.gd` 1:1 确定性烘焙，包含英雄比例风化石板大道、中央罗盘圣所、4 座低矮可通行符文台、分层浅潮与 100% 暗紫腐化潮线/蔓延裂纹。保留 `coast_field.gd` 1–2 次绘制与原碰撞。自动与受控图形回归通过（`unit` 751、`integration_m1` 135、`integration_m4` 6,926、`debug_panel` 140、`debug-graphical` 116、`graphical`/`m2–m4-graphical` 与 4 组 `sword-realtime` 全过；注：全量运行中 `scene_smoke` 存在 1 项与本次无关的既有 UI 按钮断言失败）。实机截图见 [stage-art-20261128](validation/stage-art-20261128/)；人工审美待验。

**更新 · 2026-11-28 转职界面与分支视觉升级**：修复弓/法系新像素角色在转职页按旧 2× 缩放导致溢出遮挡标题与按钮的问题；新增 `BranchPreview` 裁切 1× 实时演示（精准穿透齐射 / 星轨弹射印记 / 火冰双爆发 / 虚空牵引环），保留剑系 `PromotionPreview` 契约不变；新增 6 分支实战像素标志（含 Brann 双剑/长剑图集与环绕星/火冰/虚空符文）。截图见 [promotion-update-20261128](validation/promotion-update-20261128/)。

**更新 · 2026-11-28 全角色像素升级（Lia / Milo / Sera / Brann / Nyra）**：在预览确认后，其余 5 名角色全部按 Neris Pixel Snapper 24 色标准经官方 WASM 清理，并由 `tools/bake_roster_art.gd` 确定性烘焙为 88 帧四方向图集与 `32×32` 头像接入 `data/characters/*.tres`。至此全 7 名可玩角色均具备统一像素画风与实机立绘；属性、判定与存档不变。实机 7 人公会与战斗截图见 [roster-pixel-art-20261128](validation/roster-pixel-art-20261128/)。

**更新 · 2026-11-28 UI 与字体重制**：接入 SIL OFL 1.1 双字体（`Almendra Bold` 中世纪暗黑奇幻标题 + `Jersey 15` 原生像素网格正文/HUD/战斗浮字，保证 `640×360` 下字母与数字清晰锐利）与 `tools/bake_ui_kit.gd` 原创烘焙的 18 张暗石板/做旧黄铜 9-slice 像素框；统一升级弹窗（含 `save_error` 告警框、深渊事件紫框）、公会页、英雄/升级卡与带外框的战斗 HUD 血条/经验条/腐化条；受保护 `DEV / F9` 面板独立使用简洁像素开发主题。自动测试 9 套件共 23,829 项断言 0 失败（含 `debug_panel` 140 项），实机截图见 [UI 截图](validation/ui-overhaul-20261128/)；人工审美与 `Play Debug.cmd` 实机体验待验。

**更新 · 2026-11-28 启动焦点卡住修复**：修复 Windows 启动时 `App` 仅在 `_ready()` 读取一次 `has_focus()` 且仅监听 `NOTIFICATION_APPLICATION_FOCUS_IN/OUT` 导致 `window_focused` 滞留为 `false`、开局卡在 `00:00` 需切后台再切回才开始的问题。改为同时订阅 `Window.focus_entered/exited`、处理 `NOTIFICATION_WM_WINDOW_FOCUS_IN/OUT`，并在首次图形同步前对齐窗口真实焦点。headless 回归通过（`expedition_loading` 14项 / `integration_m2` 97项 / `debug_panel` 140项）；Windows 实机双击 `Play Debug.cmd` 人工复测待验。

**更新 · 2026-11-28 战斗爽感**：方向性命中火花（刀/箭/火/冰/虚空）、分级抛物线伤害字、主角受击闪白与HP面板描边脉冲、敌人受击颤动与延迟白血条、击杀碎屑、经验飞入光尾、攻击/命中变调与连杀升调、独立经验拾取音、脚步微尘；Aren/Neris出招与受击位移加强（idle0不变）。保持零震屏／零顿帧／零全屏闪光，不改伤害与随机流。自动验证已跑（headless 7套件+debug_panel，图形套件含sword-realtime），[日志](validation/combat-feel-20261128-graphical/)；人工手感、听感与密集画面待验。

**更新 · 2026-11-27**：Aren接入确认的四向像素原稿、头像与五状态基础切片动画；剑圣／深渊剑士保留身份及双剑／长剑。初始可选，属性、判定与存档不变。[009规格](../specs/009-aren-pixel-redesign/spec.md) · [本次验证](validation/aren-redesign-20261127/results.md) · [设计](visual-design/aren.md)。人工审美与密集辨识待验。

可玩：公会编队、七名角色、自动战斗、三选一构筑、RUN Lv15六分支、双同伴、Sera救援、票券招募、腐化与事件。每局重置等级／分支，收藏与章节保留。Aren与Neris有独立像素图集，其他角色仍为程序美术。

| 范围 | 状态／证据 |
| --- | --- |
| Aren重设计 | 已实现并验证；自动与受控图形结果见[本次记录](validation/aren-redesign-20261127/results.md)；未新导出EXE |
| Neris原稿 | 已实现并验证；[008证据](validation/neris-pixelsnapper-20261127/results.md) |
| 007基础层 | 已实现并验证；[基础层](validation/level-promotion-experience/foundation-v2/results.md)，US1–US3待实现 |
| 加载／006成长表现 | 已实现并验证；[加载](validation/expedition-loading-20261024/results.md)／[成长](validation/progression-polish-20261022/results.md) |
| 旧007回放 | 冻结trace比较6失败；本次改动前复现，详见009记录 |
| 人工／性能 | 自然Lv15、完整流程、审美／听感和参考机性能待验；[历史性能限制](validation/progression-polish-20261022/results.md)保留 |

双击根目录 **Play Debug.cmd** → **Begin Expedition** → **Aren** → **Start Expedition**。WASD／方向键移动、自动攻击；1/2/3升级，Esc暂停，DEV／F9打开开发沙盒。旧导出不含本次美术。

[009任务](../specs/009-aren-pixel-redesign/tasks.md) · [DEV人工清单](developer-debug-panel.md) · [004证据](validation/run-level-promotion/results.md)
