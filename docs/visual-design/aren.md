# Aren · 公会剑士像素重设计

2026-11-27：用户确认独立四向设计并授权接入。美术预览称Arren，游戏沿用现有`aren`与Aren，不新增角色或改变存档。

青色头带／短衣、棕发、单手直剑、旧银肩甲、短披肩与皮革束带。Neris作为像素比例／轮廓／材质参考，不复制弓、兜帽与灯。

| 项目 | 当前约定 |
| --- | --- |
| 原稿 | `assets/actors/aren-pixelsnapper-source.png`，307×102，22种不透明色，二值alpha |
| 主体 | 前55×83、右45×83、后55×83、左46×83；图稿不缩放 |
| 布局 | 96×96帧格，22列×4方向，2112×384图集 |
| 状态 | idle4/6fps、move6/10fps、attack4/12主动tick、hurt2/8主动tick、death6/8fps末帧保持 |
| 动画性质 | 整数切片位移、抬脚、前刺、后仰与倒地；尚非精修手工逐帧动作 |
| 转职 | 同源剑／手部裁片派生双剑、向原剑方向延长8px形成长剑；职业贴图映射仅影响表现 |
| 呈现 | nearest、整数绘制、原脚底锚点与碰撞；death > hurt > attack > move > idle |
| UI | 原稿32×32面部裁片，公会／选择／详情沿用现有整数头像布局 |

源图SHA256：`fd56361235fb48d509ab1576752c905a0b5096e88605055d9abecfc65ded83a1`。
原稿来自本次内置ImageGen，参考用户旧Aren截图与技能随附Neris原生图；官方Sprite Fusion Pixel Snapper自动网格／24色设置处理，alpha以128阈值变为0/255，未改RGB和像素位置。工具原始参数与运行时hash见[来源记录](../validation/aren-redesign-20261127/pixel-snapper-provenance.json)。

可复建源为[专用baker](../../tools/bake_aren_art.gd)。基础idle0逐像素保留可见RGB及alpha；Godot导入可能规范化完全透明像素的隐藏RGB，PNG源字节另外校验。武器动作是基础切片，真实扫斩仍来自原战斗系统，距离／伤害／第五击／同伴半伤不由精灵决定。职业独立预览继续演示共享职业。

[规格](../../specs/009-aren-pixel-redesign/spec.md) · [实际验证与截图](../validation/aren-redesign-20261127/results.md)。人工审美、自然整局、密集辨识及性能验收仍开放。
