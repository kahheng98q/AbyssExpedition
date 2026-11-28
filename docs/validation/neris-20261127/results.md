# Neris · 潮灯游侠 · 2026-11-27

状态：**已实现并验证（源码与受控图形）**；人工审美、自然整局和平衡、密集辨识与参考机性能待验。本次没有导出新EXE。直接启动根目录 Play Debug.cmd 使用新角色。

![实际游戏图集预览](captures/animation-gallery.png)
![真实战斗](captures/combat-attack.png)

## 玩家可用

公会 → Begin Expedition → Neris → Start Expedition；WASD/方向键移动，自动射箭。免费拥有，不消耗票券，也不进入Brann/Nyra抽取池。踏潮：起始移速+15%。RUN Lv15选择Sharpshooter或Star Hunter；可作为半伤同伴编入队伍。

旧档仅通过SaveCoordinator增量授予归属；旧版必选三人校验保留。仍用schema4，增加可选身份，避免改写历史schema1–3的含义。未识别新角色的旧游戏版本会拒绝此新档案，应使用当前源码。票券、代币、种子、编队、章节、抽取RNG与尚未揭晓历史保留；保存失败冻结同一候选并Retry；保存前一代和旧收据证据。所有验证使用独立测试目录，没有读写玩家实际档案。

## 美术合同

- 原创逐像素源：[bake_neris_art.gd](../../../tools/bake_neris_art.gd)。图集704×128，22列×4方向，32×32单元；13种不透明色与完全透明像素，无半透明边缘、平滑或mipmap。UI头像与世界像素均使用整数倍率/nearest。
- 方向行：south/east/north/west。列：idle 0–3，move 4–9，attack 10–13，hurt 14–15，death 16–21。
- idle6fps，move10fps；attack四帧匹配现有12主动tick，hurt两帧匹配8tick；death8fps并保持末帧。death > hurt > attack > move > idle。动画读取RunClock；暂停不会推进，表现不修改碰撞/伤害/随机流。
- 原角色仍走原绘制路径；角色自有VisualSet为可选项。转职保留Neris精灵并加职业标记；同伴保留较弱归属环。公会七张卡片全部在640px视口内可见。
- 内置ImageGen生成过兜帽/潮弓/腰灯的概念参考，生成提示记录见[设计说明](../../visual-design/neris.md)。**游戏实际使用的是整数像素源构建的精灵表**，不使用概念图缩小后的像素。没有复制第三方或商业角色。

## 执行与结果

引擎：项目固定Godot 4.5.stable.official.876b29033；图形：OpenGL Compatibility / NVIDIA GTX1650；诊断音频Dummy。先在隔离项目副本验证，写回时逐文件比较源哈希、保留备份，再从目标项目复验内容与角色。

| 检查 | 实际结果 |
| --- | --- |
| import / runner parse / ContentCatalog | 通过；7角色、54根资源、27场景 |
| pixel_character | 772项，0失败；88格/13色/alpha、优先级、帧边界、移动、真实弹道伤害、两分支、同伴半伤、暂停、旧档与rename/readback失败重试、未揭晓招募保留 |
| unit | 751项，0失败 |
| run_promotion / persistence / abilities / integration_m2 | 163 / 343 / 700 / 97项，0失败 |
| recruitment / integration_m3 / integration_m4 | 299 / 196 / 6926项，0失败；固定抽取概率保留 |
| progression_polish / expedition_loading / debug_panel | 15407 / 12 / 140项，0失败 |
| 以上12组 | **25,806项，0失败**；分批执行，日志见[regression](regression/) |
| Neris真实图形 | 25项，0失败；鼠标选择/启动、生产输入移动、攻击、转职、同伴、受伤/倒地、DEV暂停、图集；[日志](graphical-engine.log) |
| 原DEV图形 | 116项，0失败；1280×720、1920×1080、1371×813、F9/鼠标/暂停与转场；[日志](debug-graphical.log) |
| scene_smoke | **167项1失败**：旧检查把升级页全部Button计为3，但当前007实现还含Details按钮。未修改原项目的副本同样167项1失败：[基线](baseline-scene-smoke.log)。本次不改变007功能或放宽该检查 |
| 导出 / 人工 / 性能 | 未执行，不声明通过 |

运行的相关回归命令（在项目根目录，分批以控制时间）：

```powershell
./tools/run_validation.ps1 -DummyAudio -M4 -OnlySuites pixel_character,unit,scene_smoke,run_promotion,persistence,abilities,integration_m2,recruitment,integration_m3,integration_m4,progression_polish,expedition_loading -EvidenceDirectory docs/validation/neris-20261127/regression
# scene_smoke已知失败会使总脚本提前退出；继续执行其余受影响组。
./tools/run_validation.ps1 -DummyAudio -M4 -OnlySuites pixel_character,run_promotion,persistence,abilities,integration_m2,recruitment,integration_m3,integration_m4,progression_polish,expedition_loading -EvidenceDirectory docs/validation/neris-20261127/regression
./tools/run_validation.ps1 -DummyAudio -M4 -OnlySuites recruitment,integration_m3,integration_m4,progression_polish,expedition_loading -EvidenceDirectory docs/validation/neris-20261127/regression
# 两个图形脚本通过固定引擎分别运行；debug检查前创建--captures目录。
```

最初DEV脚本调用漏建截图目录的失败记录保留为debug-attempt-missing-capture-directory.log；创建目录后的最终116项通过。首次未指定隔离APPDATA的引擎启动崩溃，后续按项目验证脚本隔离APPDATA运行正常；不视为产品测试通过证据。

复建素材：固定Godot运行 `--headless --audio-driver Dummy --path . --script res://tools/bake_neris_art.gd` 后重新import。验证脚本：`--script res://tests/pixel_character_graphical_check.gd`；输出为本目录captures，不是合成的游戏截图。


## 原项目路径复验

改动已写回 `C:/Users/kahhe/Desktop/Project/new-game-project`，119个交付文件逐字节核对一致，原文件保留在本任务备份。原路径重新import/parse/content通过，pixel_character 772项、debug_panel 140项通过；原路径真实图形25项通过。详见[安装后日志](installed/)及[安装后图形](installed-graphical.log)。
