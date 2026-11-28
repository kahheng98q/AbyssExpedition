# 007 基线执行 · 2026-10-26

状态：基线阶段已完成；007运行时实现尚未开始。以下仅覆盖当前冻结源码，不代表007新需求通过。

## 实际命令

```powershell
python .specify/scripts/python/check_prerequisites.py --json --require-tasks --include-tasks
./tools/run_validation.ps1 -OnlySuites progression_polish,run_promotion,abilities,integration_m2,combat_audio,combat_feedback,pacing,replay,persistence,unit -Graphical -Export -DummyAudio -BuildDirectory builds/baselines/007-level-promotion-experience/exports-v1 -EvidenceDirectory docs/validation/level-promotion-experience/baseline/validation-v1
```

先检查before_implement：`.specify/extensions.yml`不存在。requirements.md 16/16 checked；未修改清单。git rev-parse成功（.git）；现有.gitignore已覆盖Godot cache、engine/build/runtime、Python与通用临时文件。没有检测到需要创建的其他技术栈ignore。

## 已完成的本轮证据

| 检查 | 实际结果 |
| --- | --- |
| pinned engine / import / parse | 4.5.stable.official.876b29033；全部退出0 |
| content | 52 root Resources、27 scenes、132 scripts；valid=true |
| 11 suites | 2,452 assertions；0 failures/0 skipped（从各组日志自动汇总；见validation-v1） |
| invalid suite / seed | 按预期退出2 |
| source progression / run promotion / sword / DEV | 297 / 36 / 720 / 116 assertions，0 failures |
| source loading / pacing audio / general / M2 | 通过；分别保留实际日志 |
| fresh Debug / Release export | 成功；4个EXE（含console wrapper）hash见manifest，内嵌PCK |
| actual Release DEV denial | 通过；不以export成功代替拒绝探针 |
| exported Debug DEV | 116 assertions，0 failures |
| exported loading Debug / Release | 36 / 34 assertions，0 failures |
| exported run promotion Debug / Release | 36 / 30 assertions，0 failures |
| exported sword Debug / Release | 720 / 699 assertions，0 failures |
| source / Debug / Release real-clock | 源码4、Debug4、Release1，共9模式各十轮通过；总命令退出0 |

测试组断言：progression_polish31、run_promotion157、abilities682、integration_m2 97、combat_audio231、combat_feedback32、pacing338、replay70、persistence343、unit331、debug_panel140。不要重复相加把共享夹具当作独立功能覆盖。

## 基线完整性与限制

- [manifest](manifest.json)：533文件源码归档；引擎/模板与export SHA-256。导入后runtime source/data/scene未改变；wrapper按既有行为重写`tools/m2_release_graphical.gd`，原件仍在archive，它不是runtime变化。
- `project.godot`4.7 marker未改；固定4.5导入/运行实际通过。
- 图形均为受控InputEvent与截图，不是人类手玩。DummyAudio只覆盖状态/生命周期，未证明可听性。
- 既有1371×813图形覆盖不冒充007要求的1371×777；当前还无007详情/投影/单reward voice实现。
- CIM硬件查询被拒绝，参考机身份未核实；powercfg报告Balanced。没有执行SC-008新旧持续性能比较。
- 外部`paired_input_capture.gd`已通过：101/202/303各13次真实键盘选择（10升级+3转职），0 failures；保留完整state/trace/digest、24条原derive金样、实际PNG和source PCM WAV。命令与adapter hash见[paired-v1/invocation.json](paired-v1/invocation.json)，stdout/engine日志同目录。测量绑定与profile payload/revision不变性通过；未修改runtime或Resource。
- [基线刺激页](../human/baseline-stimuli.html)保留真实三family彩色/同像素CSS灰度及10张受控300敌人截图，[答案坐标/身份](../human/baseline-stimuli.json)。PNG为逻辑640×360，实际窗口1920×1080；不冒充自然战斗或真人评分。五人首答、听辨、设备loopback与自然Lv15录像未执行。人工与参考机缺口不能被旧证据关闭。

[验收账本](../acceptance.md) · [配对协议](protocol.md) · [人工协议](../human/protocol.md)

基础阶段可继续。离线链接初查220条无缺失（offline-links.json）；本轮采用现有样式更新仪表盘、中文概览、README和development。
