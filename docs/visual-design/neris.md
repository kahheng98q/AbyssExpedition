# Neris · 当前Pixel Snapper图稿

2026-11-27：用户在独立图稿对比后授权接入。采用24色设置版原图，保留四方向像素与比例；当前原图278×94，22种实际不透明色、二值alpha。96×96只是统一透明帧格，图稿本身不放大或缩小，场景人物比旧版更高。88帧是基础切片动画；箭矢高度只影响绘制，不改变伤害与逻辑路径。[当前证据与真实图像](../validation/neris-pixelsnapper-20261127/results.md) · [当前范围](../../specs/008-tide-lantern-ranger/pixelsnapper-integration.md)。

## 之前的方案（已替换，保留历史）

# Neris · 历史外观

**2026-11-27参考对齐**：以用户附图为准。当前为32×48原生/18色/88帧；青色尖帽与浅色边、深蓝长披风、双肩骨白甲、斜皮带、金扣、正面左青白弓/右铜青灯和棕靴。头像32px上身裁切。尺寸元数据化，脚底和碰撞保持原位。[当前验证与实机](../validation/neris-reference-20261127/results.md) · [参考范围](../../specs/008-tide-lantern-ranger/reference-match.md)。下文保留初版设计历史，初版32×32/13色不再是当前美术规格。

# 潮灯游侠 · Neris

海岸公会的夜巡向导，以腰灯引导远征队穿越退潮后的遗迹。她与敌方Lantern Cantor的高挑紫色轮廓区分：紧凑深青兜帽、暖骨白单肩甲、分叉披风，低位青灯与外张月弓形成两个不对称识别点。

主体32px，脚底锚点固定；光源来自左上。13色按材料组织：09131e/132936轮廓阴影，19434c/2d6970/4c9698布料，65d5cf/b5f0df潮弓和灯，d9d4bb/f6edcd骨白，c89c7d/e8c8a3皮肤，59483d皮革，ab8a52铜。无抗锯齿、无半透明素材像素。状态优先级和时序见[验证](../validation/neris-20261127/results.md)。

早期概念使用内置ImageGen，提示概要：原创32px俯视黑暗奇幻海岸游侠；teal pointed hood, navy split cloak, ivory single pauldron, cyan bone crescent shortbow, brass cyan hip lantern；south/east/north/west四视图；limited palette, crisp pixel clusters, transparent background, no gradients/text/scenery。工具输出只用于概念参考，最终逐格源为tools/bake_neris_art.gd，由Godot Image整数像素写入图集，不从高清概念图缩放。

动画：4待机、6步行、4拉弓/放弦/回势、2受伤、6倒地，每方向22帧。北向弓置于兜帽后，防止误读为面部；西向镜像保持背面和侧面一致。实际精灵、头像、受控图形均已验证；舒适度、密集画面和审美待人工评价。
