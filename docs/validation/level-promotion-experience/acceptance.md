# 007 升级与转职体验 · 验收账本

日期：2026-10-26。状态：Foundation已实现并验证；US1–US3未实现。既有006表现不计为007验收。

## T001 源码接口审计

| 权威入口 | 当前行为 / 实现边界 |
| --- | --- |
| `UpgradeEffects.apply/apply_to/derive` | `apply`先增加共享stack，仅对未倒下成员应用；`derive`复制starting_stats，按Dictionary插入顺序遍历stack与Resource.effects，逐项百分比/flat，再按baseline加contract_bonuses，最后写health.maximum。不得把所有percent移到flat之前；当前实际顺序为权威。 |
| `ChoiceCoordinator.present/confirm` | 现有offer不重采样；待转职成员优先、沿party顺序，随后pending升级；确认先突变再发`progression_applied`，取得下一pause后释放旧token。普通确认只验证phase/offer_id/成员ID存在，未独立拒绝重复/未知offer数据。 |
| `confirm_promotion/cancel_promotion/close_promotion` | revision、当前hero与token检查；PromotionService验证Lv15、存活、部署、基础职业及所属分支；Later沿用deferred；关闭先调present后释放旧token。 |
| `AppRouter.show_choice/refresh_modal` | mount前检查generation与options等值；每次重建Control并重置180ms guard；确认闭包读可变`app.run`。需固定mounted run/generation/identity/options并幂等复用。 |
| `AppRouter.show_run_promotion` | 已固定mounted run/generation，但尚未固定options/token或幂等复用。App拥有唯一DEV实例，ModalHost20、DEV100；runtime Theme由configure_theme创建。 |
| `CombatAudio.present_level/sync_pause/shutdown` | 8个player，slot0入场音FIFO；mounted-offer/generation去重；slot1–7战斗音保留。007仅替代入场FIFO。 |
| `ProgressionChime.bind_run/on_applied/allowed` | accepted信号触发另一物理player；manual/focus等非level/promotion pause抑制并丢弃；已有原创0.22/0.54s缓存PCM。尚无promotion音频优先级、generation绑定与entry委托。 |

存档不变量：schema 4、无新增字段/迁移；RunStartSnapshot仍基础职业/Run Lv1。投影不可创建actor、调用activation、改变HP/RNG/offer/pause、写profile。保留已提交攻击、冷却、HP比例与共享升级规则。

引擎不一致：`project.godot`声明4.7；本任务固定`4.5.stable.official.876b29033`，不迁移。总线实际文件是`default_bus_layout.tres`。export内嵌PCK，无独立pack文件时记录EXE整体hash。

## 已有夹具缺口

- progression_polish现有31项只覆盖旧反馈；无纯计算/全catalog投影、mount幂等、旧run回调、详情层、retained ribbon、单reward voice覆盖。
- 图形夹具现为1280×720、1920×1080、1371×813；缺1371×777；直接设Engine.time_scale而非生产speed服务。
- export wrapper尚未运行完整progression_polish外部图形夹具；benchmark wrapper硬编码旧M4 executable。
- dense夹具仅seed101/1280×720，直接调用feedback而非accepted订阅；不能建立007性能验收。
- 受控XP注入不能替代自然Lv15；DummyAudio不能替代听辨/偏好；本机硬件未确认参考环境。

## 证据地图

所有行在对应执行证据出现前均为未验证；任务勾选不能替代证据。

| 要求 | 目标证据 | 当前状态 |
| --- | --- | --- |
| FR-001/003/019，SC-002/009 | foundation-v1、us1-v1、us2-v1：pure parity、catalog/branch矩阵、种子101/202/303完整state对照 | 未验证 |
| FR-002/004/014–016，SC-001/004 | us1-v1：真实鼠标/键盘、详情/焦点、三尺寸；human：5人首答/计时 | 未实现 / 待人工验收 |
| FR-005–009/017，SC-002/003 | us2-v1：6角色×2分支、示例/HP/连续性、有效比较；human彩色/灰度对照 | 未实现 / 待人工验收 |
| FR-010/011，SC-006 | us3-v1：accepted视觉、单voice/丢弃优先级；human随机10cue/静音识别/偏好 | 未实现 / 待人工验收 |
| FR-012/013，SC-005/007 | us3-v1：10升级/3转职、生产1×/2×/4×、pause交接、同输入零附加等待 | 未验证 |
| FR-018，SC-008 | performance：三seed逐模式配对、raw samples、负载守卫及cleanup | 未验证；参考机待提供 |
| FR-020，SC-009 | baseline/final：源码DEV、导出Debug、实际Release拒绝、singleton/sandbox | 本轮执行中 |
| FR-021，SC-010 | final及human：自然Lv15原始录像、10危险图片、真实命令/限制、文档离线链接 | 待人工验收 |

## 基线与执行记录

- [源码/引擎/输入清单](baseline/manifest.json)：533个归档文件；不可覆写的`builds/baselines/007-level-promotion-experience/source.zip`。
- [配对协议](baseline/protocol.md) · [人工协议](human/protocol.md) · [基线结果](baseline/results.md)。
- 所有后续目录使用新执行后缀；失败日志与历史001–006证据保留。

## Foundation checkpoint

T006–T012通过：[foundation-v2/results.md](foundation-v2/results.md)。11组2,886项、source graphics、normal/DEV1×/2×/4×真实十轮通过；第一次JSON末位失败及原始缺失行为Red保留。纯计算/快照/identity子集已验证，FR/SC整项仍须后续story、export、human与performance证据；不据此关闭完整SC-002/004/009。
