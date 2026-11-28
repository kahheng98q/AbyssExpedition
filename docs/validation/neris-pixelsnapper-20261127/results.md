# Neris · Pixel Snapper 图稿接入 · 2026-11-27

**已实现并验证：源码与受控图形。** 用户在独立图稿对比后明确要求“proceed apply to code”，本轮恢复游戏接入。使用24色设置版，保留原生像素，不再替换成程序简化造型。启动 **Play Debug.cmd → Begin Expedition → Neris**。

![真实游戏截图](captures/combat-attack.png)
![真实运行图集预览](captures/animation-gallery.png)

## 图稿和显示

- 将已交付的 `Neris-PixelSnapper-24.png` 原样保存为 [neris-pixelsnapper-source.png](../../../assets/actors/neris-pixelsnapper-source.png)，SHA256 `d9c6e533bb83a4204617dbad6c0eee4de5e9422b4bf83c3341a54921901e2e05`。278×94四视图由官方Pixel Snapper内核处理，之后只规整alpha；本轮没有重新生成或重画角色。
- 原图实际PNG/Godot读取为22种不透明颜色，二值alpha（此前GDI读图曾计为21，以本轮原始PNG/引擎核对为准）。图集颜色集合与原图严格相同，不新增色或半透明像素。
- 四个主体54×85、43×83、51×84、50×83，无缩放地按脚底对齐至96×96单元；图集2112×384，22列×4行=88帧。四方向idle0与原图裁片逐像素相同，原PNG按字节哈希检查。
- **场景里的Neris比旧版更高**：保留原生细节与原有世界像素密度，不把图稿压回32×48。碰撞圆、物理位置、范围、伤害、技能、获取与档案规则不变。头像32px是原图面部裁片。
- 动画为基础像素切片位移：呼吸、衣摆、交替抬脚、拉弦/放箭位移、受伤后退和倒地，保留原4/6/4/2/6帧时序及death > hurt > attack > move > idle。不是逐帧手工重绘的复杂动作。
- 头顶标记读取透明留白。箭矢增加仅绘制用的出手高度，并在飞向目标时归零；逻辑发射位置、碰撞路径与伤害不变，所有其他角色默认偏移为零。

可复建源：[bake_neris_art.gd](../../../tools/bake_neris_art.gd)。源文件不变时输出稳定；发现源哈希变化会拒绝套用旧裁片坐标，要求重新审查。

## 本轮实际验证

Godot 4.5.stable.official.876b29033；真实OpenGL Compatibility / GTX1650；Dummy诊断音频；仅使用隔离测试档案。

| 检查 | 结果 |
| --- | --- |
| import / parse / content | 通过；7角色、54根资源、27场景 |
| pixel_character | 789项通过；严格原图像素/色集/alpha/源哈希、96px布局、帧边界、真实移动/伤害/出手高度、转职/同伴、档案与失败重试 |
| unit / abilities / integration_m2 / combat_audio / debug_panel | 751 / 700 / 97 / 231 / 140项，0失败 |
| 上述6组 | **2,708项，0失败**；[日志](regression/) |
| Neris真实图形 | 25项通过；正常鼠标选择/启动、实际输入移动、射击、两分支、同伴、受伤/倒地、暂停/DEV；[日志](graphical-engine.log) |
| 原DEV/F9图形 | 最终116项通过；三窗口与原有面板输入/转场；[日志](debug-graphical.log)。首次116项5处输入/暂停失败，未改代码重跑通过，首次记录保留为debug-graphical-attempt1.log，不以重跑删除不稳定证据 |
| replay | 160项中6项固定历史trace比较失败。未修改的原项目副本同样160项6失败：[基线](baseline-replay.log)。6组完整游戏状态摘要检查通过；保留旧fixture，不改断言或刷写黄金数据以追求全绿 |
| 导出/自然完整局/人工/性能 | 未执行，不声明通过 |

本次窄测命令：

```powershell
./tools/run_validation.ps1 -DummyAudio -OnlySuites pixel_character,unit,abilities,integration_m2,combat_audio,replay -EvidenceDirectory docs/validation/neris-pixelsnapper-20261127/regression
# replay旧失败会使总脚本在自动debug_panel之前退出，因此补跑：
./tools/run_validation.ps1 -DummyAudio -OnlySuites pixel_character -EvidenceDirectory docs/validation/neris-pixelsnapper-20261127/regression
```

真实图形分别通过固定引擎运行 `tests/pixel_character_graphical_check.gd` 和 `tests/debug_graphical_check.gd`，后者传入预先创建的--captures目录。最终写回前逐文件冲突检查、保留旧版备份；写回后从原路径复验。


## 原项目路径复验

93份交付文件写回并逐字节核对一致，旧文件保留于本任务备份。原路径import/parse/content再次通过；pixel_character 789项、debug_panel 140项通过；原项目真实图形25项通过。[安装后日志](installed/) · [安装后图形](installed-graphical.log)。测试未读写玩家实际档案。
