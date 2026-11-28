# 出征加载反馈 · 2026-10-24

## 已实现并验证（源码）

Start Expedition、结果页 Retry / New Expedition 共用 App 加载流程。先绘制加载页，再提交原存档事务、建立场景、显示准备完成帧。三个真实阶段，无虚构百分比或定时等待。重复点击只提交一次；加载期间战斗不计时。存档失败回到原 Save Error，Retry 继续原事务。导航和打开 DEV 会取消旧请求；不改存档格式、种子或战斗数值。

使用同一个 App-owned DEV/F9。加载层 50，原 DEV 层 100；打开沙盒取消尚未完成的正常出征，避免异步工作跨档继续。`mount_run` / `mount_saved_run` 保留内部同步接口，现有开发动作与测试仍兼容。

![1280窗口配置下的实际加载帧](graphics-final/loading-1280.png)

上图是 Godot 实际 640×360 逻辑视口抓取；1280×720、1920×1080、1371×777 窗口均已执行，不是物理屏幕照片。

## 诊断与边界

- 修改前独立测试档、seed101、Aren+Lia+Milo，Godot 4.5 / Compatibility / GTX1650 / Dummy audio：首次保存 6.318ms，场景建立 16.318ms，建立至首次绘制 30.830ms。后续场景建立 3.065 / 2.914ms；App 初始化 814.551ms。以上为本轮终端原始采样，不是跨机器性能保证。
- Headless 首次保存 6.748ms、场景建立 21.428ms；不能据此宣称图形流畅。
- 修改后 `graphics-final/engine.log`：加载首帧 16.608 / 16.608 / 16.488ms；含截图读回与写盘的全过程 100.041 / 101.060 / 101.225ms。该数据包含测试开销，不能作纯加载耗时或优化百分比。
- **未复现用户报告的多秒卡死**。本轮修复无反馈和重复请求；现有安全存档 I/O 与场景建立仍同步执行，但开始前先显示加载页。未改初始 App/catalog 启动路径，未引入后台存档线程。
- 继续保留 006 持续性能预算与人工体验缺口；没有宣称本轮完成 M4 性能或人工验收。

## 实际执行

```powershell
./tools/run_validation.ps1 -OnlySuites expedition_loading,integration_m2,replay,persistence -DummyAudio -EvidenceDirectory docs/validation/expedition-loading-20261024/regression
./tools/run_validation.ps1 -OnlySuites expedition_loading -Graphical -DummyAudio -EvidenceDirectory docs/validation/expedition-loading-20261024/graphical-final
./tools/run_debug_validation.ps1 -SkipRegression -DummyAudio -BuildDirectory builds/windows/expedition-loading-20261024 -EvidenceDirectory docs/validation/expedition-loading-20261024/debug-export
```

- `regression/`：import、parse、content、非法参数拒绝均通过；加载12、M2集成97、replay70、persistence343、DEV140，共662项，零失败。
- `graphics-final/engine.log`：加载图形36项通过；真实鼠标/Enter重复输入、保存前已绘制、三窗口布局、加载期间 tick0、单次提交、F9和鼠标DEV。
- `debug-export/debug-graphical.log`：原 DEV 三窗口、鼠标/F9/暂停/转场116项通过。
- `debug-export/`：新 Debug/Release 均构建成功；导出 Debug 的原 DEV 图形116项、实际 Release 拒绝41项均通过，退出0。本轮未遇到先前构建的Windows4551；旧证据保持原结论。
- `graphical-final/`：完整命令退出0。新加载36、原成长表现297、转职36、音效节奏15、剑系720、DEV116及原M1/M2图形均通过；末尾普通／DEV1×／2×／4×原生长时钟各十轮也通过。
- `loading-debug/engine.log` / `loading-release/engine.log`：同一外部加载夹具在本轮新Debug/Release实际程序分别通过36／34项，三窗口都有真实加载与进入海岸截图，退出0、无引擎错误。Release检查加载期间无DEV且普通键盘输入不会访问未注册的debug action。

导出加载检查使用上述新构建与保留的 `loading-export-external.gd`，通过 `--path . --audio-driver Dummy --script <该夹具绝对路径> -- --captures <loading-debug或loading-release绝对路径>` 执行；`--log-file` 分别指向对应的 `engine.log`。夹具将测试用Logger内联，以便测试资源从正式包中排除时仍可执行。今后标准 `run_validation.ps1 -Graphical -Export` 也包含该检查。[源码／二进制SHA256](verification-index.json)用于识别本轮文件。

初次 `graphical-gate/` 夹具在界面180ms防穿透期内点击，随后空引用并触发watchdog，已保留失败日志。修正夹具等待真实控件可用，并补入30秒watchdog。第二次调试夹具错误地要求加载已结束后的下一帧仍为tick0；改为逐帧检查加载存在时tick0、结束后允许正常模拟。最终独立图形退出0、无脚本/引擎错误。它们没有通过修改游戏规则使测试通过。

## 人工复测

双击根目录 `Play Debug.cmd` → Begin Expedition → Start Expedition；检查先见 Preparing expedition，随后进入海岸。再试结果页 Retry / New Expedition，加载期间不应掉血或推进计时。存档、沙盒的人工清单仍在 [DEV checklist](../../developer-debug-panel.md)。若多秒停顿仍出现，需补充发生阶段与时长继续定位，不能视为已排除。

实现参考：[Godot RenderingServer.frame_post_draw](https://docs.godotengine.org/en/4.5/classes/class_renderingserver.html#class-renderingserver-signal-frame-post-draw)，等待绘制完成后再执行下一阶段。
