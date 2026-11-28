# Aren 原稿接入 · 2026-11-27

## 结果

当前源码已接入用户确认的四向原稿、面部头像、88帧基础切片动作与两条转职的同源武器派生。沿用现有Aren ID／显示名、初始所有权、Resolute、属性、判定、碰撞、存档与RNG；其他角色继续原有表现。未导出新EXE，旧EXE不含新图。

**已实现并验证：当前源码、专项／受影响回归及受控图形；源码四模式真实十轮通过。** 人工审美、自然完整局／Lv15、密集辨识、听感与参考机性能不属于本次自动验证通过声明。

## 实际执行

固定引擎：`tools/godot-4.5/Godot_v4.5-stable_win64_console.exe`，`4.5.stable.official.876b29033`。DummyAudio；所有运行使用`tools/runtime-appdata`和`user://tests/`临时档案，未运行玩家正常档案。

```powershell
# 生成当前工程中的图集／头像
& ./tools/godot-4.5/Godot_v4.5-stable_win64_console.exe --headless --audio-driver Dummy --path . --script res://tools/bake_aren_art.gd
# 相关回归，保护面板自动加入
./tools/run_validation.ps1 -DummyAudio -OnlySuites aren_pixel_art,pixel_character,abilities,run_promotion,persistence,integration_m2,unit -EvidenceDirectory docs/validation/aren-redesign-20261127/regression-v2
# 源码全部既有图形与长时钟检查；未使用-Export
./tools/run_validation.ps1 -DummyAudio -OnlySuites debug_panel -Graphical -EvidenceDirectory docs/validation/aren-redesign-20261127/source-graphics
# 双剑侧影间距调整后的最终资产验证
./tools/run_validation.ps1 -DummyAudio -OnlySuites aren_pixel_art -EvidenceDirectory docs/validation/aren-redesign-20261127/final-assets-v2
# Aren专用真实UI／渲染检查，APPDATA同样隔离
& ./tools/godot-4.5/Godot_v4.5-stable_win64_console.exe --audio-driver Dummy --path . --script res://tests/aren_pixel_graphical_check.gd -- --captures res://docs/validation/aren-redesign-20261127/captures-final-v2
```

| 检查 | 实际结果 |
| --- | --- |
| 资源导入／runner解析／ContentCatalog | 通过；54根Resource、27场景；最终manifest含136脚本 |
| 相关8组回归 | 3,307项通过：Aren324、Neris789、abilities700、run_promotion163、persistence343、integration_m2 97、unit751、debug_panel140 |
| Aren首次真实图形 | 37项通过：正常鼠标选人／开始、四向输入移动、真实近战伤害、DEV、暂停／失焦、受控两分支、同伴／受伤／倒地和三套图集渲染 |
| 原有源码图形 | loading36、progression516、run promotion36、pacing/audio15、sword720、DEV116通过；三尺寸／三初始角色的通用及M2图形通过 |
| 最终Aren资产／图形 | 最终327项专项＋140项保护面板通过；真实图形37项通过，侧向／背向双剑均已查看 |
| 源码四模式真实十轮 | 普通47、DEV 1×49、2×51、4×51项，全部通过；使用原生产单调时钟 |
| 参数拒绝 | 未注册suite、越界seed按预期退出2 |
| replay（单独运行） | 160项、6失败；均为既有007冻结trace比较。最终玩法digest比较未失败，不能声称全仓库绿 |

最终图形日志：[37项通过](aren-graphical-final-v2-engine.log)。前两轮截图保留于`captures/`及`captures-final/`，当前截图使用`captures-final-v2/`。

日志保留于[regression-v2](regression-v2/)、[source-graphics](source-graphics/)、[final-assets-v2](final-assets-v2/)及[最终replay日志](replay-final-engine.log)。

## 原稿与验证边界

- 保留原PNG：`assets/actors/aren-pixelsnapper-source.png`；SHA256 `fd56361235fb48d509ab1576752c905a0b5096e88605055d9abecfc65ded83a1`。307×102、22实际不透明色、二值alpha；四方向主体83px高。
- [Pixel Snapper参数／官方运行时hash](pixel-snapper-provenance.json)保留原制作目录路径，生产原稿已复制到当前工程。[设计](../../visual-design/aren.md)说明源图、alpha清理与布局。
- 三张2112×384图集均为96×96帧格、四方向／五状态88帧。基础idle0的每个可见RGB与alpha逐像素匹配原稿；PNG字节身份另验。Godot可规范化透明像素隐藏RGB，不影响可见内容。
- 专项覆盖：所有帧非空、调色板／二值alpha、不同步态、非法职业贴图拒绝、Neris回退、真实攻击／伤害、两条转职、同伴半伤、暂停、保存重开。
- 四向五状态是基础切片动画，尚非精修手工动画。独立职业预览仍使用共享职业演示。实际碰撞／攻击距离不由人物图稿大小决定。
- 初始baseline／baseline-retry两次import超时60秒，日志保留；单独import warmup完成，后续正常验证入口导入通过，无需改验证脚本。
- 修改运行时代码前单独replay已输出相同6项失败，随后因未设置fixed-fps触发原55秒watchdog并有退出资源警告；[基线日志](baseline-replay-engine.log)保留。最终以`--fixed-fps 60`运行完成，6项旧trace失败保留。
- 首轮Aren测试4项失败来自完全透明RGB的原始字节比较；已改成精确可见RGB＋alpha比较，并保留源图hash检查，详见[首轮日志](regression/aren_pixel_art.log)。实机发现侧向及背向副剑被遮挡，随后将同源副剑移到外侧并新增检查。
- 未改DEV服务／场景／输入和Play Debug.cmd；未新导出，因此本次没有新的实际Release拒绝或导出图形结论。物理鼠标／F9／Fn与其他人工烟测继续见[人工清单](../../developer-debug-panel.md)。

## 真实Godot捕获

[公会](captures-final-v2/guild.png) · [选人](captures-final-v2/selection.png) · [战斗](captures-final-v2/combat-attack.png) · [剑圣](captures-final-v2/swordmaster.png) · [深渊剑士](captures-final-v2/abyss_swordsman.png) · [同伴](captures-final-v2/companion.png) · [受伤](captures-final-v2/hurt.png) · [倒地](captures-final-v2/downed.png) · [DEV](captures-final-v2/dev.png) · [原生图集渲染](captures-final-v2/animation-gallery.png) · [双剑图集](captures-final-v2/animation-gallery-dual.png) · [长剑图集](captures-final-v2/animation-gallery-long.png)。

截图直接取自Godot渲染，无重绘；战斗／分支是受控场景，不等于自然Lv15或普通整局验收。窗口1280×720，游戏逻辑捕获640×360；图集检查画布1280×720。

文档检查：[171个本地链接／图片路径及相关Markdown链接](document-links.json)均可解析，无在线依赖；[安装文件hash](installed-files.json)留存当前源与资产身份。

游玩：**Play Debug.cmd → Begin Expedition → Aren → Start Expedition**。WASD／方向键移动，自动斩击；DEV／F9继续可用。
