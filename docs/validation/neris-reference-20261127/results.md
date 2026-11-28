# Neris · 参考图对齐 · 2026-11-27

状态：**已实现并验证（源码、像素约束与受控运行）**。根据用户附图更新Neris外观；角色获取、被动、伤害、移动、碰撞、转职与存档规则保留。使用根目录 **Play Debug.cmd → Begin Expedition → Neris**。

![实际生产精灵四方向，4倍整数放大，棋盘仅作预览底色](turnaround-preview.png)

![实际游戏截图](captures/combat-attack.png)

## 外观与参考

采用尖青色兜帽、浅青帽沿与双眼小脸、深蓝长披风、两侧骨白护肩、斜棕皮带、金扣、青白月弓、铜框青灯和棕靴。正面弓在左、灯在右；背面对应反转，东西侧向独立行。保留参考的修长轮廓和披风材质分区。生产源是逐像素绘制，不将参考截图里的棋盘背景带入游戏。

为了容纳兜帽与长衣，Neris采用**32×48原生单元**，而非将旧32×32图片拉长。图集704×192，四方向×22帧=88帧，**18种不透明色+全透明**。头像为32×32上身裁切，菜单保持整数倍率。深蓝披风与青色兜帽分别使用材料色阶。

`VisualSet.sprite_cell_size`显式配置尺寸；默认32×32继续兼容其他角色。像素呈现读取元数据，脚底仍在原+14px锚点，头顶归属标记随框高度移动；攻击范围和实体碰撞不变。idle4/move6/attack4/hurt2/death6布局与主动tick时序保留；南北向放箭帧将弓转至瞄准平面，侧向保留拉弦与放箭姿态。

用户附图保存于[参考](../../../assets/references/neris-approved-reference.png)，原生精灵由[可复建源](../../../tools/bake_neris_art.gd)产生。内置ImageGen用附图整理了透明四视图参考，实际游戏使用本地整数像素源；生成图不是游戏截图。

参考整理提示：保持附图Neris的尖青帽及浅色边、双眼暖肤脸、骨白双肩甲、深蓝分叉长披风、斜皮带和金扣、正面左侧青白弓与右侧铜青腰灯、棕靴；south/east/north/west四视图；透明背景、固定像素格、无抗锯齿/渐变；供32×48原生重画，禁止把披风变成青色或把兜帽画圆。使用内置图像生成工具，未调用外部API。

## 已执行验证

固定Godot 4.5.stable.official.876b29033；真实OpenGL Compatibility / GTX1650图形；诊断Dummy音频；全部为隔离测试档案。

| 检查 | 结果 |
| --- | --- |
| import / runner parse / ContentCatalog | 通过，7角色、54根资源、27场景 |
| 像素表检查 | 704×192，32×48，22×4，18色，0半透明像素，0空帧 |
| pixel_character | 777项通过：新元数据拒绝错误/零框、原生绘制尺寸与原脚底锚点、五状态帧界、旧档/失败重试、移动与真实伤害、两条转职与同伴 |
| unit / abilities / integration_m2 / debug_panel | 751 / 700 / 97 / 140项，0失败 |
| 本轮5组 | **2,465项，0失败**；[日志](regression/) |
| Neris真实图形 | 25项通过，选择/启动、实际输入移动、攻击、两条转职、同伴、受伤/倒地、暂停和DEV；[日志](graphical-engine.log) |
| 原DEV/F9真实图形 | 116项通过，1280/1920/1371三窗口与原有面板交互；[日志](debug-graphical.log) |
| 人工/完整自然局/性能/新EXE导出 | 未执行，不声明通过 |

命令：

```powershell
./tools/run_validation.ps1 -DummyAudio -OnlySuites pixel_character,unit,abilities,integration_m2 -EvidenceDirectory docs/validation/neris-reference-20261127/regression
# 生成最终素材后再次运行pixel_character（自动包含debug_panel），再运行真实图形脚本。
./tools/run_validation.ps1 -DummyAudio -OnlySuites pixel_character -EvidenceDirectory docs/validation/neris-reference-20261127/regression
```

素材复建：固定引擎 `--headless --audio-driver Dummy --path . --script res://tools/bake_neris_art.gd`，之后import。真实图形脚本 `res://tests/pixel_character_graphical_check.gd`，输出到本目录captures；原DEV脚本另跑并传递已创建的--captures目录。

先在隔离副本验证，安装前校验原文件哈希并保留备份，安装后从原路径复验。未重置玩家档案。历史scene_smoke的升级页按钮计数问题见[首次Neris记录](../neris-20261127/results.md)，本轮不据历史数字声明全仓库测试通过。


## 原路径安装复验

84份交付文件已安装并与隔离副本逐字节一致，旧文件保留于本任务备份。原项目重新import/parse/content通过；pixel_character 777项、debug_panel 140项通过；原项目真实图形25项通过。详见[安装后日志](installed/)和[原路径图形日志](installed-graphical.log)。
