# 006 · 验证证据 · 2026-10-22–23

固定 Godot `4.5.stable.official.876b29033`，本地 Windows，自动化音频 Dummy，隔离 APPDATA/profile。seed101 用于新图形材；未操作玩家正式存档。本轮以分阶段日志为准，不把导出成功当作运行验证。

## 已执行
- 改动前 `tests/graphical_check.gd`：三尺寸三角色，0 failures；`tests/run_promotion_graphical_check.gd`：36 assertions / 0 failures。原图在 before/，日志 before-level.log、before-promotion.log。
- checkpoint-v1：import/parse/content通过，scene_smoke 的旧第一层按钮计数失败；已适配嵌套卡片而保留三选一断言。
- checkpoint-v2：字符串 `%g` 不受 Godot 支持；已修复。checkpoint-v3/v4：数值显示小数导致“25%”断言失败；已去掉多余小数。polish-repair.log：30 assertions / 0 failures。
- graphics-v1：297 assertions / 18 failures，均为转职整页超294逻辑像素；截图促使压缩间距、预览缩放和说明留白。
- graphics-v2：297 assertions / 0 failures；3尺寸，mouse/arrow+Enter/3，1×/2×/4×暂停，12种卡片文字，六条转职分支，确认可见且整页不滚动。

## 最终命令
```powershell
./tools/run_validation.ps1 -M4 -Graphical -Export -DummyAudio -BuildDirectory builds/windows/progression-polish-20261022-v1 -EvidenceDirectory docs/validation/progression-polish-20261022/final-v1
```

## 未替代的验收
- 真人自然升到Lv15、手感/听感、构筑理解、密集场景辨识没有执行。
- 程序美术仍是原创程序像素，不能称为最终商业级角色资产。
- 新表现诊断只测固定场景的表现开销；持续模拟另行记录。两者均不替代参考机验收；本轮真实时钟通过也不改写旧003/004历史证据。
- 历史005 Windows4551导出启动阻挡记录不删除；本轮导出需独立记录实际结果。

[Game Polish研究与截图](../../visual-design/progression-polish.md) · [006任务](../../../specs/006-progression-polish/tasks.md)

## 回归与图形复验
- `final-v1/`：完整18组10,188项，全部0 failures / 0 skipped；包含全部职业能力682、局内转职157、存档343、重放70、DEV140及M4自动流程。三个起始角色自动通关，但不是自然Lv15人工验收。
- `final-v1`整条命令退出1：旧剑系图形完整弧线断言6项失败。原因是紧凑画布；已恢复原156px画布/70px中心，未放宽断言。
- `graphics-repair-v3/`：scene_smoke165、progression_polish30、integration_m2 97、DEV140通过；新成长图形297、原转职36、音频暂停15、剑系720、DEV116和M1/M2/M3/M4图形通过。整条修复命令退出0，包含后续真实时钟。
- 真实时钟：normal1×为47项，DEV1×/2×/4×各51项；各10完整循环/10次开关，completed=true、failures=0、未注入时间，保留各目录realtime.json。这只证明本轮源码；不改写004历史失败记录。
- `polish-final.log`：31项新反馈逻辑断言通过，额外检查4倍速跨过100tick时通知确实消失。
- 最后为保护DEV右上角，把转职宽度600收为576；最终实际图形重新记录在`graphics-final/`、`sword-final/`，不以旧截图替代。

## 导出探测
```powershell
./tools/run_validation.ps1 -OnlySuites progression_polish -M4 -Export -DummyAudio -BuildDirectory builds/windows/progression-polish-20261022-v1 -EvidenceDirectory docs/validation/progression-polish-20261022/export-v1
```
`export-v1/export.log`构建成功；实际运行`debug-release-denial`时CreateProcess返回4551，工具退出1，见`export-command.log`。因此本轮Release拒绝调试测试未运行，不能记为通过。未修改系统保护或替换成历史exe。

独立执行：
```powershell
./tools/run_debug_validation.ps1 -SkipRegression -DummyAudio -BuildDirectory builds/windows/progression-polish-debug-20261022-v1 -EvidenceDirectory docs/validation/progression-polish-20261022/debug-export-v1
```
源码DEV逻辑140项、图形116项通过；Debug和Release均构建成功。`debug-export-v1/debug-exported-graphical.log`再次记录`CreateProcess failed, error 4551`；导出Debug图形没有运行，随后Release拒绝探针未执行。不能把此流程记为通过；继续使用`Play Debug.cmd`运行当前源码。

## 最终画面复验
固定引擎依次执行`tests/progression_polish_graphical_check.gd`、`tests/sword_identity_graphical_check.gd`，输出见`graphics-final.log`（297/0 failures）、`sword-final.log`（720/0 failures）。最终宽576、原剑系画布156的截图保存在对应目录；均为自动化受控真实渲染，非人工游玩。新逻辑最终为`polish-final.log`31项通过；完整18组历史该次为10,188项，未把后来新增的一项混入旧总数。

## 表现开销诊断
命令：固定引擎，`--audio-driver Dummy --path . --script res://tests/performance/progression_presentation_check.gd -- --output docs/validation/progression-polish-20261022/presentation-cost-v2`。

GTX1650 / OpenGL，1280×720窗口、640×360渲染，300静止敌人、3队员、全部升级，模拟停止并固定特效出生tick。每阶段等待2秒使引擎监视器刷新，再测120帧；这是短期表现诊断，不是正常战斗帧率保证。旧`presentation-cost/`保留；它的process监视器受前阶段截图保存与刷新延迟影响，不采用该列作结论。

| v2阶段 | 墙钟帧中位/p95(ms) | process p95(ms) | 节点 | draw calls | 成长光效记录 |
| --- | --- | --- | --- | --- | --- |
| 静态 | 2.664 / 3.754 | 5.776 | 967 | 65 | 0 |
| 升级 | 3.098 / 5.001 | 7.232 | 967 | 112 | 3 |
| 转职 | 3.055 / 4.658 | 6.204 | 967 | 117 | 3 |

`presentation-cost-v2.log`退出0、无捕获错误；三张真实密集场景PNG及JSON保留。可确认该诊断中的节点数不随光效增加，光效最多3条；不据此宣称所有设备或敌人数都达标。

## 持续战斗压力检查
```powershell
./tools/run_m4_benchmarks.ps1 -EvidenceDirectory docs/validation/progression-polish-20261022/m4-performance
```
当前源码、固定Godot4.5、1920×1080、Dummy音频、VSync关闭请求；原M4工作负载100敌人+1首领、至少30效果/100投射物、500经验物，30秒主动预热后120秒主动采样。不是参考机，也不是Release；未测显示延迟和真人辨识。

seed101生成5594帧有效工作负载样本，p95 **33.136ms** / p99 **49.653ms**，超过16.67/25ms预算。全程焦点正常。退出时出现ObjectDB泄漏及3个Resource仍占用的错误；包装脚本因此退出1，没有继续202/303，也没有完成OS内存CSV归档。采样有效不等于整条检查通过，原日志与JSON均保留。

追加`--verbose --smoke`短时退出诊断，2秒采样有效且没有相同退出错误，见`performance-exit-review.log`；短时结果不替代持续测量。后两组使用同一生成的诊断脚本独立详细采样，结果另存`m4-performance-followup/`，不覆盖失败证据。

追加运行方式（每个seed分别生成日志）：
```powershell
& ./tools/godot-4.5/Godot_v4.5-stable_win64_console.exe --audio-driver Dummy --verbose --path . --script docs/validation/progression-polish-20261022/m4-performance/benchmark-diagnostic.gd -- --seed 202 --m4 --output docs/validation/progression-polish-20261022/m4-performance-followup
# 同样参数执行seed303。
```
追加采样使用console二进制，首次包装流程使用同版本非console二进制；不是同seed前后配对实验，不能把其差值归因于本轮表现代码。详细日志没有替代Release或参考机验收。

| Seed | 样本 | 主动采样 | p95 / p99 (ms) | 工作负载 | 预算 | 退出 |
| --- | --- | --- | --- | --- | --- | --- |
| 101 | 5594 | 120s | 33.136 / 49.653 | 有效 | 未达标 | 资源错误使包装流程失败 |
| 202 | 8320 | 120s | 17.715 / 28.514 | 有效 | 未达标 | 正常，无同类错误 |
| 303 | 8253 | 120s | 17.564 / 23.877 | 有效 | 未达标 | 正常，无同类错误 |

三组Window.has_focus采样均全程true，Ryzen7 5800H / GTX1650；追加进程退出0。首次资源释放错误未在短时复现或后两组中重现，原因未确定，保留待调查。当前不能宣称完整战斗性能已达标或没有性能回退；没有当前版本前后配对基线。源码功能回归通过不等于性能/商业品质验收。

## 文档与交付审查
已同步006规格/计划/任务、Game Polish报告、离线Dashboard、中文概览、README、开发记录和DEV说明。19个源码/工具/测试文件SHA256见`source-files.json`；本地文档链接及实际截图路径审计见`document-links.json`。人工自然Lv15、听感、密集画面可读性、参考机性能及受阻的导出运行均保留开放任务。
