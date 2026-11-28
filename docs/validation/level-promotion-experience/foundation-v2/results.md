# 007 Foundation · 2026-10-26

状态：T006–T012已实现并验证；整条命令退出0。US1/US2/US3尚未实现。

## 变化

- UpgradeEffects.calculate只返回独立StatBlock；原derive仍负责actor.stats与health.maximum写入。保留stack/effect插入顺序、逐项浮点运算、baseline加法、companion范围和contract bonus顺序。
- ProgressionProjection提供临时choice identity与成员快照；复制options/stacks/stats/baseline/bonuses，不拥有actor、RNG、pause或save。
- AppRouter升级/转职挂载固定run+generation+offer/revision+token+member+copied options；同identity复用屏幕并刷新context，不重置180ms。旧run回调无效；重复/未知选项禁用提交，保留暂停。普通拒绝恢复控件与焦点。
- 原App-owned DEV/F9、release限制、Play Debug.cmd、schema4、数值与Resource均未改变。

## 实际测试

```powershell
./tools/run_validation.ps1 -OnlySuites progression_polish -DummyAudio -EvidenceDirectory docs/validation/level-promotion-experience/foundation-red-identity-v1
./tools/run_validation.ps1 -OnlySuites unit -DummyAudio -EvidenceDirectory docs/validation/level-promotion-experience/foundation-red-derive-v1
./tools/run_validation.ps1 -OnlySuites progression_polish,run_promotion,abilities,integration_m2,combat_audio,combat_feedback,pacing,replay,persistence,unit -Graphical -DummyAudio -EvidenceDirectory docs/validation/level-promotion-experience/foundation-v1
./tools/run_validation.ps1 -OnlySuites progression_polish,run_promotion,abilities,integration_m2,combat_audio,combat_feedback,pacing,replay,persistence,unit -Graphical -DummyAudio -EvidenceDirectory docs/validation/level-promotion-experience/foundation-v2
```

| 检查 | 本轮结果 |
| --- | --- |
| Red：原代码缺纯接口 | 2个预期失败；既有用例仍通过 |
| Red：原代码缺挂载保护 | 3个预期失败（复用、旧run回调、提交状态） |
| foundation-v1 | 4个Lia speed金样严格JSON等值失败；未进入图形门禁；原日志保留 |
| foundation-v2 import/parse/content | 通过；52 Resource / 27 scenes / 134 manifest scripts，catalog digest未变 |
| 11 suites | 2,886 assertions，0 failures / 0 skipped；[逐组汇总](logic-summary.json) |
| projection / polish | 45 assertions，包含独立快照、完整simulation不变、profile原字节、foreign/duplicate与旧run回调 |
| unit | 751 assertions；24组6角色×companion×stack顺序，8字段与归档原计算binary-exact一致；两flat逐项舍入、hero-only与contract边界通过 |
| source graphics | progression297 / promotion36 / sword720 / DEV116 / loading36 / pacing15以及general、M2通过 |
| source native-clock | normal、DEV1×/2×/4×各十轮通过；整条命令退出0 |

JSON尾数修正：没有放宽运行时等价要求。`tests/fixtures/frozen_upgrade_effects.gd`取自不可覆写source.zip，仅移除class_name防止同名冲突；原文件SHA记录在同名json。新纯函数逐字段与该原实现严格等值；JSON数值金样另以1e-12容差检查（远小于显示精度），避免解析器末位差异。归档、原JSON、首次失败均保留。

## 限制

本阶段没有新导出；baseline导出是修改前版本，不计Foundation导出验收。当前图形夹具仍是旧三窗口（1371×813，不计007要求1371×777）、无详情/新分支示例/单reward voice；后续任务必须扩展。Dummy不代表听感。真人理解/灰度/自然Lv15、参考硬件/增量性能全部待验。

[验收矩阵](../acceptance.md) · [基线](../baseline/results.md)
