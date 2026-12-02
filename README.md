# Abyss Expedition — Milestone 4 — Abyss and Aetheran Coast

> 2026-11-27：**Neris已接入Pixel Snapper处理稿**，保留四方向原生像素，补齐88帧基础切片动画与头像；人物比旧版更高，碰撞/属性不变。双击 **Play Debug.cmd** → Begin Expedition → Neris。6组2,708项、角色图形25项通过；DEV图形最终116项通过，首次不稳定与原有replay 6项失败均保留。未导出新EXE。[当前设计](docs/visual-design/neris.md) · [验证](docs/validation/neris-pixelsnapper-20261127/results.md) · [范围](specs/008-tide-lantern-ranger/pixelsnapper-integration.md)。

> 2026-10-24 startup feedback: Start / Retry / New Expedition now render a loading page before saving and preparing combat; repeated clicks are coalesced. Related regression, full source graphical checks and three-window loading checks in new Debug/Release exports passed. The reported multi-second stall was not reproduced. [Screenshots, timings and limits](docs/validation/expedition-loading-20261024/results.md).

> Current enhancement: [006 In-run Progression Polish](specs/006-progression-polish/spec.md) — visual upgrade cards, compact class paths, accepted-choice feedback and build icons. [Game Polish report](docs/visual-design/progression-polish.md) · [Evidence](docs/validation/progression-polish-20261022/results.md). Run current source with Play Debug.cmd.

006 initial verification: 18 regression suites passed (10,188 assertions); new UI checks 297 and original sword checks 720 passed. That export attempt was blocked by Windows4551. The 2026-10-24 repair builds now pass exported DEV graphics and actual Release denial; [current evidence](docs/validation/expedition-loading-20261024/results.md). Human listening, natural Lv15 and reference performance acceptance remain open.

> Previous hub enhancement: [005 Guild Hub](specs/005-guild-hub/spec.md) — visual collection, party editing, expedition preparation and recruitment. [Design and sources](docs/visual-design/guild-hub.md) · [Validation](docs/validation/guild-hub-20261022/results.md). Run current source with Play Debug.cmd.

> Retained gameplay: [004 Run Level Promotion](specs/004-run-level-promotion/spec.md). Every expedition starts BASE / RUN Lv1; at RUN Lv15 each living member chooses a run-only branch. No permanent levels, XP, saved branches or promotion materials. 17 native suites (10,152 assertions across incremental runs), source/export graphics and actual release denial passed. Native-focus long checks and human/natural-Lv15 acceptance remain open. [Current evidence](docs/validation/run-level-promotion/results.md).

Offline Godot 4.5 survivor-style combat prototype with a guild hub, seven collectible heroes, Sera's story rescue, earned-ticket recruitment, duplicate-token exchange and permanent collection progress. Six promotion branches and up to two AI companions remain available. Corruption brings XP rewards and tougher future waves; seeded contracts and three event types shape each coastal expedition. Original procedural placeholders; fully offline.


## Documentation / 开发文档

- 2026-12-01 全 7 种海岸敌人可玩化（Playable Abyss Enemies）：[验证与实机截图](docs/validation/playable-enemies-20261201/results.md) · [深渊敌人数据](data/characters/tidebound_hierophant.tres) · [被动执行器](scripts/characters/passive_executor.gd) · [阵营星轮](data/astral_wheel/coast_astral_wheel.tres)。将全部 7 种海岸敌人（`Thrall` / `Brinejaw` / `Cantor` / `Husk` / `Broodmother` / `Broodling` / 首领 `Hierophant`）以增量 `abyss` 阵营接入标准远征（v4 存档自动解锁），确定性烘焙 14 张 `32×32` 常态/腐化头像、新增 7 个敌人专属被动、2 向主角渲染与 RUN Lv15 腐化形态切换、阵营匹配深渊星轮（7 项 Limit Break + 7 枚深渊遗物）及公会/名册/选角 `Guild | Abyss` 页签；14 组 headless（10,372 项）与 3 组图形检查（468 项，含 `guild_hub` 与 `debug_graphical`）均 0 失败，通过 `Play Debug.cmd` 体验，未新导出 EXE。

- 2026-12-01 全方位游玩体验打磨（UX Polish：BGM / 设置 / 手柄 / 空间指引 / 暂停构筑与伤害结算）：[验证与实机截图](docs/validation/ux-polish-20261201/results.md) · [设置弹窗](scripts/ui/settings_modal.gd) · [BGM 合成导演](scripts/audio/music_director.gd) · [空间指引 HUD](scripts/ui/combat_overlay_hud.gd) · [只读伤害统计](scripts/core/run_telemetry.gd)。新增独立 `user://settings.json` 与 `user://records.json`（不改存档结构与随机流）、`Music` 总线与三轨暗黑奇幻合成循环 BGM、手柄绑定与 6 tick 确定性 `Space` 冲刺缓冲、救援/遗物/首领离屏箭头、脚下冲刺条、低血量血条脉冲、失焦暂停徽章、双栏暂停构筑检查面板、分源伤害柱状结算页、丰富选角卡（含一键随机种子）与新版帮助页；11 组 headless（24,018 项）与 3 组窗口图形检查（464 项，含 `guild_hub` 与 `debug_graphical`）均 0 失败，通过 `Play Debug.cmd` 体验，未新导出 EXE。

- 2026-12-01 混合技能与职业冲刺系统（Active Skills + Space Combat Dash）：[验证与实机截图](docs/validation/active-skills-20261201/results.md) · [技能执行器](scripts/skills/active_skill_executor.gd) · [职业冲刺](scripts/skills/dash_executor.gd) · [技能槽 HUD](scripts/ui/skill_dock_hud.gd) · [技能目录](data/active_skills/)。新增 6 种 1–5 级可选自动技能（`Runeblade Orbit` / `Storm Chain` / `Glacial Ring` / `Astral Meteors` / `Tide Glaive` / `Cinder Pyre`，5 级解锁 Mastery 质变，最多 4 槽、RUN Lv2 保底出新技能、全属性联动）与 9 套职业/转职专属 `Space` 主动冲刺（无敌帧 + 残影 + 职业爆发），配套确定性像素图标、`CombatSkillVFX`、`SkillAudio` 与 `DEV / F9` 4 项沙盒测试按钮；11 组 headless（24,821 项）与 2 组图形检查（128 项）均 0 失败，通过 `Play Debug.cmd` 体验，未新导出 EXE。

- 2026-12-01 局内星轮系统（Astral Wheel / 类 FF7 Crisis Core DMW）：[验证与实机截图](docs/validation/astral-wheel-20261201/results.md) · [星轮状态机](scripts/astral/astral_wheel_service.gd) · [星轮 HUD](scripts/ui/astral_wheel_hud.gd) · [数据配置](data/astral_wheel/coast_astral_wheel.tres)。局内左上新增 1:1 原生像素双层三轮（已拥有公会英雄 `32×32` 头像 + 1–7 分色数字），击杀充能自动按“左→右→中”停轮，支持金框 Modulating Phase 慢滚、7 英雄即时 Limit Break 爆发与实体 Hero Relic / Supply Orb 掉落、共鸣阶梯与腐化 ≥50 紫框 Abyssal Overdrive，并在 `DEV / F9` 战斗页提供 5 项沙盒测试按钮；14 组 headless 套件（10,101 项）与 2 组图形检查（129 项）均 0 失败，通过 `Play Debug.cmd` 体验，未新导出 EXE。

- 2026-12-01 海岸关卡难度上调：[验证记录](docs/validation/stage-difficulty-20261201/results.md) · [敌人数值目录](data/enemies/)。数据驱动上调全部 6 种海岸敌人血量（+9%–47%）、伤害（+7%–50%）与移速（+4%–16%），三名初始英雄自动通关探测全部胜出，14 组 headless 套件（10,192 项，含 `debug_panel`）0 失败；通过 `Play Debug.cmd` 体验，未新导出 EXE。

- 2026-11-30 移除同伴编队 / 强制单英雄出战：[验证与实机截图](docs/validation/solo-hero-20261130/results.md) · [英雄选择界面](scripts/ui/roster.gd) · [路由器](scripts/core/app_router.gd)。移除 `Your Heroes` 中的 `Add companion` 按钮及各界面同伴摘要，保存选角与发起/重试远征始终强制单英雄出战（兼容旧存档，保留受保护 `DEV / F9` 开发沙盒）；通过 `Play Debug.cmd` 体验，未新导出 EXE。

- 2026-11-30 攻击武器挥动与出招表现升级：[验证与实机截图](docs/validation/weapon-attack-20261130/results.md) · [枢轴挥剑烘焙器](tools/pixel_rig_animator.gd) · [出招刀芒与走A表现](scripts/combat/pixel_actor_presentation.gd)。全 7 名英雄 11 张图集攻击帧升级为绕握柄枢轴的无空洞像素旋转（剑系高举/横劈残像/收势、Swordmaster 双剑交叉斩、Aren 8 向对角挥砍、弓系拉弦后坐、法系高举前探施法），配套多段弧形刀尖疾影与 7 tick 走A 打击停留；通过 `Play Debug.cmd` 体验，未新导出 EXE。

- 2026-11-29 角色移动流畅度与 Aren 八方向像素升级（Phase A + B）：[验证与实机截图](docs/validation/movement-flexibility-20261129/results.md) · [色块骨骼烘焙器](tools/pixel_rig_animator.gd) · [8向朝向与走A表现](scripts/combat/pixel_actor_presentation.gd) · [来源记录](assets/provenance.md)。全 7 名英雄 11 张图集升级为 6 帧色块分段跨步动画，基础 Aren 完成官方 Pixel Snapper 清理的 `SE+NE` 对角原稿接入与 `2112×768`（176 帧）完整 8 向图集烘焙，配套 `±6°` 角度滞回、走A 6 tick 短转向连贯步态与中性脚步微尘；通过 `Play Debug.cmd` 体验，未新导出 EXE。

- 2026-11-29 全角色攻击动画与战斗特效升级：[验证与实机截图](docs/validation/attack-animation-20261129/results.md) · [剑弧渲染](scripts/combat/sword_presentation.gd) · [武器手部光效](scripts/combat/pixel_actor_presentation.gd) · [命中反馈](scripts/combat/combat_feedback.gd)。全 7 名英雄 11 张图集 4 帧出招动作重构、武器高度 1:1 暗描边像素月牙弧（覆盖转职分支/元素升级/转职预览）、像素投射物与旋转虚空裂隙、修复友方 AoE 预警语义色及胸口像素斩痕；通过 `Play Debug.cmd` 体验，未新导出 EXE。

- 2026-11-29 Aren 转职专属像素形象与火纹风晋阶演出：[验证与实机截图](docs/validation/aren-promotion-ascension-20261129/results.md) · [晋阶演出脚本](scripts/ui/ascension_reveal.gd) · [烘焙脚本](tools/bake_aren_art.gd) · [来源记录](assets/provenance.md)。Aren 剑圣/深渊剑士独立 Pixel Snapper 四向图集与 `32×32` 转职头像、转职选择页真像素预览及可跳过局域化光柱晋阶剧场（含原创英雄/深渊号角音）；通过 `Play Debug.cmd` 体验，未新导出 EXE。

- 2026-11-28 Power Awakens 升级图标与卡片精修：[验证与实机截图](docs/validation/upgrade-icons-20261128/results.md) · [确定性烘焙脚本](tools/bake_upgrade_icons.gd) · [来源记录](assets/provenance.md)。12 种全彩 Neris Pixel Snapper 像素图标（`40×40` 卡片 + `16×16` HUD 构筑栏）、`54×54` 八角黄铜勋章与顶部布局精修；`Play Debug.cmd` 直接体验，未新导出 EXE。

- 2026-11-27 Aren原稿重设计：[009规格](specs/009-aren-pixel-redesign/spec.md) · [任务](specs/009-aren-pixel-redesign/tasks.md) · [设计](docs/visual-design/aren.md) · [验证与实机截图](docs/validation/aren-redesign-20261127/results.md)。当前源码含原稿四向／头像／基础动作和转职武器；从 **Play Debug.cmd → Begin Expedition → Aren** 游玩。未新导出EXE。

- 007基础层已实现并验证：[规格](specs/007-level-promotion-experience/spec.md) · [计划](specs/007-level-promotion-experience/plan.md) · [68项任务](specs/007-level-promotion-experience/tasks.md) · [验证指南](specs/007-level-promotion-experience/quickstart.md) · [当前基线](docs/validation/level-promotion-experience/baseline/results.md) · [验收账本](docs/validation/level-promotion-experience/acceptance.md)。[基础层证据](docs/validation/level-promotion-experience/foundation-v2/results.md)：11组2,886项、源码图形及四模式长时钟通过；纯计算／选择身份保护已实现。US1–US3、新实现导出、人工与配对性能待验。

- 当前006：[规格](specs/006-progression-polish/spec.md) · [任务](specs/006-progression-polish/tasks.md) · [Game Polish报告](docs/visual-design/progression-polish.md) · [验证](docs/validation/progression-polish-20261022/results.md)。

- 005公会：[规格](specs/005-guild-hub/spec.md) · [任务](specs/005-guild-hub/tasks.md) · [界面设计](docs/visual-design/guild-hub.md) · [验证与截图](docs/validation/guild-hub-20261022/results.md)。

- 004局内成长：[规格](specs/004-run-level-promotion/spec.md) · [计划](specs/004-run-level-promotion/plan.md) · [任务](specs/004-run-level-promotion/tasks.md) · [验证](docs/validation/run-level-promotion/results.md)。

- [Visual Development Dashboard / 离线开发图鉴](docs/game-development-dashboard.html) — screenshots, characters, promotion trees and verified status; open locally in a browser.
- [Implementation Overview / 中文实现概览](docs/IMPLEMENTATION_OVERVIEW.md) — playable scope, limits and quick launch.
- [Art Direction & Rules / 美术规范](docs/art-direction.md) — canonical Neris Pixel Snapper style, entity scale hierarchy, semantic color lock, promotion/portrait rules, and asset pipeline.
- Spec Kit: [Spec](specs/001-abyss-expedition-mvp/spec.md) · [Plan](specs/001-abyss-expedition-mvp/plan.md) · [Tasks](specs/001-abyss-expedition-mvp/tasks.md) · [Constitution](.specify/memory/constitution.md).
- 历史002实施： [002 计划](specs/002-combat-pacing-audio/plan.md) · [任务清单](specs/002-combat-pacing-audio/tasks.md) · [验证指南](specs/002-combat-pacing-audio/quickstart.md) · [2026-10-20 Phase 7实施](docs/validation/combat-pacing-audio/phase7-20261020/results.md) — 完整快照/终结计数/性能守卫已修复并通过窄测；完整M4/图形/新Debug及Release通过，人工验收开放。
- Evidence: [Convergence fixes / 收敛修复与当前验收](docs/validation/convergence-2026-10-15.md) · [Previous full verification / 此前完整验证](docs/validation/verification-2026-10-15.md) · [M4 gate](docs/validation/m4-gate.md) · [Documentation audit](docs/validation/documentation-dashboard.md).
- Debug: [DEV / F9 使用与人工烟测](docs/developer-debug-panel.md) · [2026-10-18 保护性修复与回归](docs/validation/debug-protected-20261018.md).
- 收敛实施：[Phase 7当前结果](docs/validation/sword-promotion-identity/convergence-20261021-v1/results.md) — T055／T056／T062及原T047完成；文档10测试、流程12测试、工具54检查与投影26检查通过。性能预算失败后停止后续实现，保留原始失败。
- 历史003剑系切片：[003计划](specs/003-sword-promotion-identity/plan.md) · [62项任务](specs/003-sword-promotion-identity/tasks.md) · [验证指南](specs/003-sword-promotion-identity/quickstart.md) · [Phase 7证据](docs/validation/sword-promotion-identity/convergence-20261021-v1/results.md) · [验收矩阵](docs/validation/sword-promotion-identity/acceptance.md)。三轮廓、实际恢复与静音转职演示已实现；三组各60样本零差异，新Debug／Release完整图形与九组合真实时钟通过。候选性能样本有效但p95 16.732ms超目标；四类真人验收开放。

**历史003源码验证**：003剑系三身份、实际恢复提示及独立转职演示已实现。完整M4图形导出退出0、16组9,917原生断言通过，新Debug／Release实际图形与九组合真实十轮通过，Release禁调试41项通过。性能有效但p95=16.732ms超16.67目标，T049／T057未完成；自然九局、五人理解、同组灰度／密集辨识与物理DEV仍待真人。旧4551与全部失败保留。[当前收敛结果](docs/validation/sword-promotion-identity/convergence-20261021-v1/results.md)。源码用`Play Debug.cmd`；本轮可运行Release及Debug位于`builds/windows/sword-promotion-identity/convergence-release-20261021-v1/`。

## Play the Windows demo

1. Double-click **Play Debug.cmd** to run the current Guild Hub through pinned Godot 4.5. Export status and exact build paths are recorded in [005 validation](docs/validation/guild-hub-20261022/results.md); do not infer successful executable launch from export completion. Older milestone builds are historical.
2. In the guild, choose **Begin Expedition**, then Aren (melee arc), Lia (straight arrows), Milo (homing stars), or Neris (tidebow, +15% speed). All starting classes are owned permanently without drawing. Recruited heroes become additional next-run selections.
3. Expand **Expedition seed** to inspect or enter a decimal seed from **0 to 2147483647**, then choose **Start Expedition**. Clearing the field generates a new seed on the first press; press Start again to use it.
4. Move with **WASD or arrow keys**. Attacks fire automatically toward nearby enemies. Collect the cyan diamond gems.
5. At level-up, choose one of three upgrades by clicking, pressing **1/2/3**, or using arrows and **Enter**. The world stays frozen until you choose.
6. Losing window focus pauses the run; regaining focus releases only its own pause reason. **Escape** pauses; Resume continues. Abandon requires a second confirmation. Escape cannot skip an upgrade.
7. The Tidebound Hierophant enters at **9:00 active time**. Avoid orange cone/circle warnings. Defeat it to win; there is no automatic victory at 10:00. Death ends the run.
8. Results save tickets, recruitment and chapter progress before offering **Retry**, **New Expedition**, or selection. Every new run resets level, upgrades, health and class choices; changed Sera ownership can affect seeded event conditions.

The current M4 executable exports and launches successfully; M2/M3/M4 controlled graphical flows and release debug restrictions pass. Human acceptance, reference-machine performance and displayed latency remain open; see [current evidence](docs/validation/convergence-2026-10-15.md).

Open **Roster / party / previews** before starting. Confirm one active hero and up to two owned companions. Every expedition starts at **BASE / RUN Lv1**. Shared run XP, upgrade cards and class branches reset on exit; there are no permanent levels, XP bonuses or promotion materials.

While Sera is unowned, at **4:00** accept Sera's paused rescue offer and remain inside the marked circle for **30 active seconds**. Leaving once or dying fails that opportunity; try again next expedition. A completed rescue recruits Sera on victory or defeat settlement. Once Sera is owned, each 2/4/6-minute event independently chooses Merchant, Altar or Rescue. Each successful owned rescue earns one additional settled ticket. Sera's Guiding Light heals the lowest-health living party member every 20 active seconds.

Settlements award **1 ticket at five minutes**, plus **2 for victory**. In **Recruit / exchange / history**, inspect **Brann 50% / Nyra 50%** and confirm a single pull for **1 ticket** or ten independent pulls for **10 tickets**. Each duplicate gives **1 token**; exchange **5 tokens** for either unowned pool hero. Brann's Bastion halves the first eligible hit in each 20-second interval; Nyra's Far Sight adds 20% starting reach. All three recruits can use their existing class promotion branches. Results save before reveal; interrupted reveals reopen with the original ordered results. Acknowledging them also saves. Excess tokens remain visible after full collection.

At **RUN Lv15**, combat pauses to offer each living member two branches: Swordmaster/Abyss Swordsman, Sharpshooter/Star Hunter, Elemental Sage/Void Caster. The existing attack previews remain. Confirm applies immediately for this run, retaining passive/upgrades and HP ratio. **Later** defers; use the visible **Promotion** HUD button to reopen. Followers retain half outgoing damage, full defense/healing and downing rules.

The local profile lives in the Godot user-data folder **Abyss Expedition/profiles/default/**. Legacy schema 1–3 profiles migrate atomically to schema 4: obsolete levels, XP, branches and materials are removed; roster, tickets, tokens, recruitment history/RNG, chapter flags, seed, selection and prior receipt evidence are preserved. Migration sources are retained. Saves retain current/prior validated generations. A failed save blocks further play/spending and offers Retry for the same pending result. Corrupt saves require explicit recovery; unsupported versions are preserved. If a crash leaves a writer lock, close all other instances before confirming stale-lock recovery.

For a first run, Lia provides a forgiving ranged introduction. Keep moving, pick up gems, and combine offensive upgrades with Ironhide, Vitality or Battle Mend.

## Play from source

The GitHub repository contains source, specifications, tests, validation evidence and real screenshots. Engine binaries, export templates, built executables, caches and runtime profiles are excluded. For a fresh clone, supply the pinned Godot 4.5 editor/console and matching Windows export templates at the local paths in `export_presets.cfg` and the validation scripts before rebuilding. Existing local build paths below refer to generated artifacts.

Open `project.godot` with the included `tools/godot-4.5/Godot_v4.5-stable_win64.exe` and press **F5**, or run from PowerShell at the project root:

```powershell
& './tools/godot-4.5/Godot_v4.5-stable_win64.exe' --path .
```

Engine pin: `4.5.stable.official.876b29033`. The independently installed 4.7.2 binary is not used for validation.

Q1 comparison captures and the separately retained build can be reproduced with `./tools/validate_quality.ps1` (diagnostic Dummy audio). See [Q1 specification](specs/001-abyss-expedition-mvp/quality-pass-20261018.md).

## Validate and rebuild

```powershell
$validationId = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss-fff')
& './tools/run_validation.ps1' -M4 -Graphical -Export -BuildDirectory "builds/windows/run-level-promotion/$validationId" -EvidenceDirectory "docs/validation/run-level-promotion/$validationId"
& './tools/run_debug_validation.ps1' -SkipRegression -BuildDirectory "builds/windows/run-level-promotion/$validationId-debug" -EvidenceDirectory "docs/validation/run-level-promotion/$validationId-debug"
& './tools/run_m4_release_regressions.ps1'
& './tools/check_m2_lock.ps1'
& './tools/run_m4_benchmarks.ps1'
```

Validation runs import, parsing, content/scene checks, M1/M2 regressions, recruitment and M3/M4 integration, invalid-input rejection, three-size source graphical checks and M4 release export/graphical checks. Recruitment tests include 200,000 draws and 8,192 ten-pull batches with fixed seeds and preselected statistical thresholds, reward matrices, ordered duplicates, unlocks and persistence failures. Logs are in `docs/validation/`. Tests inject unique profile roots under `user://tests/`; process-local APPDATA is isolated in `tools/runtime-appdata`. The lock harness checks separate Windows processes and crash recovery. The separate debug script exports/probes the developer panel; release regressions test earlier flows in the current M4 executable. Use `-DummyAudio` on validation/release regressions only to isolate host audio-device failures. Benchmarks use the M4 maximum-corruption workload and diagnostic Dummy audio; `-Release` profiles the actual generated executable with PID-matched OS memory. A valid capture does not mean frame budgets pass. Set `ABYSS_GODOT_EXE` only to another verified 4.5 console executable.

Definitions live in `data/`, scenes in `scenes/`, and systems in `scripts/`. The historical `tools/create_m1_content.ps1` overwrites starter data; do not rerun it over current content. `docs/development.md` and `docs/validation/m4-gate.md` separate implemented features, executed checks and open human/hardware acceptance.

## Developer playtesting

Double-click **Play Debug.cmd** to run current source with pinned Godot 4.5, or F5 in that editor. Click the persistent corner **DEV** button or press **F9** in menus, guild, selection, battle, pause or results. Restart retains the same panel. The normal Q1 release executable intentionally has no developer controls. Four existing tabs preserve levels/XP, promotion and temporary branch previews, safe enemy/boss spawning, companions, invincibility/god mode, 1x/2x/4x speed and isolated test saves. Opening pauses combat; closing preserves existing pause reasons. System > Discard session / normal menu restores the normal profile.

`tools/run_validation.ps1` always includes `debug_panel`; `-Graphical` covers DEV/F9/transitions and `-Export` includes actual-release denial plus debug export. Use `tools/run_debug_validation.ps1` for dedicated export probes. Release F9 and all debug actions are disabled. [Controls and manual checks](docs/developer-debug-panel.md) · [current results and failure history](docs/validation/debug-protected-20261018.md).


## Abyss choices

Press **C** in combat for the exact corruption thresholds. Corruption starts at zero and rises by five each active minute. At 25/50/75/100, new gems give +10/20/30/40% XP. Risks accumulate: more enemies, more Broodmothers, stronger corrupted variants, and a second warned boss eruption at 100. Existing enemies and stored gems keep their values.

At **2/4/6 minutes**, paused events offer choices. Spend temporary coins at the Merchant for healing or Might. The Altar offers **Blood Tithe** (20% max HP and +25 corruption for +30% damage) or **Unbound Assault** (+35 corruption for +40% attack frequency). Bonuses apply to the living party for this expedition. Full costs and disabled reasons are shown; leave/decline is free. Completing Chapter 1 saves a flag; repeat expeditions remain available and require defeating the boss again.

Current schema v4 migrates legacy v1–v3 profiles, removing only obsolete permanent growth/material fields while preserving collection economy, history, chapters, selection and receipt evidence. All corruption, coins, contracts and event state reset between runs. Maximum-corruption profiling: `tools/run_m4_benchmarks.ps1` (three 30-second warm-up / 120-second captures).
