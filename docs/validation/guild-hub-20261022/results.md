# Guild Hub validation · 2026-10-22

**源码：已实现并验证；人工观感与最终美术：待验收。**
固定引擎4.5.stable.official.876b29033，Compatibility/OpenGL，GTX1650。
所有图形运行使用Dummy audio；未验听感。测试全部使用独立user://tests/档，
未读写玩家存档。截图为真实640×360渲染视口，窗口为1280×720、1371×813、1920×1080，
不是三种不同逻辑分辨率，也不是AI生成效果图。

## 已执行

| 检查 | 结果 | 原始证据 |
| --- | --- | --- |
| 导入、内容、脚本 | 52根Resource / 27场景 / 132清单脚本通过 | [最终content](final-regression/content.log) |
| scene_smoke | 165 / 0失败 | [日志](final-regression/scene_smoke.log) |
| run_promotion | 157 / 0失败 | [日志](regression-v2/run_promotion.log) |
| persistence | 343 / 0失败 | [日志](regression-v2/persistence.log) |
| integration_m2 | 97 / 0失败 | [日志](regression-v2/integration_m2.log) |
| recruitment | 299 / 0失败 | [日志](final-regression/recruitment.log) |
| integration_m3 | 196 / 0失败 | [日志](regression-v2/integration_m3.log) |
| integration_m4 | 6926 / 0失败 | [日志](regression-v2/integration_m4.log) |
| debug_panel | 140 / 0失败 | [日志](final-regression/debug_panel.log) |
| 公会实机交互 | 三尺寸354项 / 0失败 | [日志](ui-final-engine.log) |
| 原M3图形回归 | 三尺寸 / 0失败，含保存失败后Retry | [日志](m3-engine.log) |
| 未知suite / 非法seed | 按设计exit2拒绝 | final-regression中的negative日志 |

八组按最新有效日志汇总8,323项，不把重复执行相加。
公会实机通过真实Control鼠标/键盘事件验证：页面导航、六位归属、锁定详情、
模态焦点与Escape、两同伴上限、取消不保存、保存后出征、
换队长过滤同伴、错误种子拒绝、Lv1基础职业、
兑换取消/确认、单抽/十连精确扣费、跳过动画、保存重开原结果、
历史不扣费、余额不足禁用、Tab/Enter以及DEV/F9。
这是自动注入输入，不是人类物理键鼠或主观体验验收。

## 实际截图

| 页面 | 改动前 | 改动后 |
| --- | --- | --- |
| 公会 | [baseline](../../../screenshots/guild-hub-20261022/baseline-guild.png) | [after](ui-final/after-guild-1280.png) |
| 编队 | [baseline](../../../screenshots/guild-hub-20261022/baseline-roster.png) | [party](ui-final/party-1280.png) |
| 招募 | [baseline](../../../screenshots/guild-hub-20261022/baseline-recruitment.png) | [recruitment](ui-final/recruitment-1280.png) |
| 出征 | [baseline](../../../screenshots/guild-hub-20261022/baseline-selection.png) | [selection](ui-final/selection-1280.png) |

[十连结果](ui-final/ten-reveal-1280.png) · [锁定角色详情](ui-final/locked-detail-1280.png)。
同目录保留1371/1920窗口截图。baseline由本次修改前源码运行捕获，原before文件未覆盖。
draft1、ui-v1、ui-v2均为中途证据。

## 可复现命令

    & tools/run_validation.ps1 -M4 -OnlySuites scene_smoke,run_promotion,persistence,integration_m2,recruitment,integration_m3,integration_m4 -DummyAudio -EvidenceDirectory docs/validation/guild-hub-20261022/regression-v2
    & tools/run_validation.ps1 -M4 -OnlySuites scene_smoke,recruitment -DummyAudio -EvidenceDirectory docs/validation/guild-hub-20261022/final-regression
    $env:APPDATA = Join-Path (Get-Location) 'tools/runtime-appdata'
    & tools/godot-4.5/Godot_v4.5-stable_win64_console.exe --path . --audio-driver Dummy --log-file docs/validation/guild-hub-20261022/ui-final-engine.log --script res://tests/guild_hub_graphical_check.gd -- --captures res://docs/validation/guild-hub-20261022/ui-final
    & tools/godot-4.5/Godot_v4.5-stable_win64_console.exe --path . --audio-driver Dummy --log-file docs/validation/guild-hub-20261022/m3-engine.log --script res://tests/m3_graphical_check.gd -- --captures res://docs/validation/guild-hub-20261022/ui-v2
    & tools/run_debug_validation.ps1 -SkipRegression -DummyAudio -BuildDirectory builds/windows/guild-hub-20261022-final -EvidenceDirectory docs/validation/guild-hub-20261022/export-final

重跑时使用新目录以保留证据。

## 失败与修正记录

- 首次scene_smoke缺少新招募页依赖catalog；修正测试装配后通过，App正式路由已有注入。
- ui-v1仅三项测试失败：同名角色的Godot自动节点命名让十连计数失准。
  收据卡加入顺序名称后，ui-v2及ui-final各354项全过；结果规则未改变。
- 截图发现首页轻微滚动和编队底部信息拥挤；收紧间距、去掉重复获取文案后复验。
- 首次Debug/Release构建均生成，源码DEV图形116项通过；
  导出Debug启动遇Windows Application Control 4551。
  [原失败](export-v1/debug-exported-graphical.log)保留，未修改安全策略。
  Win32Exception(4551)明确为Application Control拒绝；系统事件日志读取权限不足。
- 最终导出验证结果待下方追加，构建成功本身不算运行成功。

## 仍待人工

正式角色立绘/动画与精修背景；三窗口物理键鼠、长时间阅读、审美、独立玩家理解。
本次不宣称商业美术终稿、不重测全游戏性能、不关闭004自然Lv15及长时钟历史缺口。
[DEV人工清单](../../developer-debug-panel.md)保持原有检查项；
[设计与来源](../../visual-design/guild-hub.md)记录素材边界及信息取舍。

## 最终导出结论

最终当前源码构建位于 builds/windows/guild-hub-20261022-final/。
Debug和Release导出均成功，源码DEV图形116项再次通过。
导出Debug图形探测仍遭Windows Application Control 4551；
独立Release拒绝探测也遭4551，进程退出-1。
因此 **导出运行／实际Release拒绝验证受阻，不计通过**，G07保持开放。
可用 Play Debug.cmd 经固定Godot运行本次已验证的源码。
未更改、禁用或绕过系统安全策略。

- [最终源码DEV图形](export-final/debug-graphical.log)
- [Debug构建](export-final/debug-export.log) · [Release构建](export-final/debug-release-export.log)
- [Debug实际启动失败](export-final/debug-exported-graphical.log)
- [Release独立启动失败](export-final/independent-release-denial.log)
- [空余额最终截图](../../../screenshots/guild-hub-20261022/after-recruitment.png)
- [文件指纹与执行索引](verification-index.json)

人类物理键鼠、整体愉悦度与长时间阅读未执行；代码、受控图形通过并不代表这些项通过。
