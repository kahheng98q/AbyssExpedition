# 攻击武器挥动与出招表现升级验证记录（2026-11-30）

## 变更范围（纯表现升级，碰撞/伤害/冷却/随机流零改动）
1. **握柄枢轴反向映射像素挥砍（`tools/pixel_rig_animator.gd` / `bake_aren_art.gd` / `bake_roster_art.gd`）**：
   - 将攻击帧（`col 10–13`）中的武器由旧版刚性直线平移升级为**绕握柄/护手枢轴的反向映射最近邻整数旋转**（零像素空洞、100% 保留原稿批准调色板与二值 alpha、`idle0` 逐像素不变）：
     - **剑系（Aren 8 向 / Swordmaster 双剑 / Abyss 巨剑 / Brann）**：蓄力高举（`-34°`）→ 水平横劈冲击（`+62°`，带同调色板像素刀影扇形残像）→ 低扫收势（`+86°`）→ 回正（`+20°`）；Swordmaster 正/背面双剑独立分簇对向交叉斩，Aren 8 向对角（`SE/NE/NW/SW`）专属武器区域独立挥砍，握柄紧贴手部不脱离。
     - **弓系（Neris / Lia / Nyra）**：拉弦后倾（`-14°`）→ 放弦前弹后坐（`+20°`）→ 回弹（`+8°`）→ 复位（`0°`）。
     - **法系（Milo / Sera）**：高举聚能（`-16°`）→ 前探直指目标施法（`+28°`）→ 顺势扫回（`+16°`）→ 回正（`+4°`）；Sera 独立标定顶部水晶球与竖杖区域（`orb_max_y = 33`），整杖刚性前探零切脸。
2. **运行时出招刀芒与走A冲击停留（`scripts/combat/pixel_actor_presentation.gd`）**：
   - 走A 打击窗口细调为 7 tick（2 tick 蓄力 + 3 tick 水平劈砍峰值停留 + 2 tick 收势），保证移动中自动攻击也能清晰读出武器挥砍姿态并顺滑回正步幅。
   - 升级 `draw_attack_flourish`：剑系 3 段弧形刀尖疾影 + 剑圣双刃交叉闪弧 + 飞溅像素火花；弓系拉弦回弹线与双层气浪折线；法系随杖尖前推展开的符文环与四角星芒（严守语义色锁与零闪屏/零震屏/零顿帧）。

## 实际执行验证（Pinned Godot `4.5.stable.official.876b29033`）
- **11 张英雄图集重烘焙与 `validate_pixel_sheet.gd`**：全 9 张主/Aren 转职图集（含 Aren `2112×768` 8×22 图集）均 `valid: true`（`22–24` 色、`0` 半透明、`0` 空帧）。
- **内容与自动化回归（headless）**：
  - `validate_content.gd`：`54 root Resources; 27 scenes; 136 scripts; valid=true`
  - 7 组套件共 **2,431 项断言 0 失败**：`aren_pixel_art`（467）、`pixel_character`（804）、`debug_panel`（140）、`unit`（751）、`combat_feedback`（37）、`integration_m1`（135）、`integration_m2`（97）。
- **真实 OpenGL 图形与实机截图**：
  - 受保护 `debug_graphical_check.gd`（三窗口 `1280×720` / `1920×1080` / `1371×813`）：`assertions=116 failures=0`。
  - 实机 `640×360` 出招截图：`ingame-aren-sword-cleave-640x360.png`、`ingame-swordmaster-cross-640x360.png`、`ingame-milo-staff-thrust-640x360.png`。
  - 2× 4 帧出招对照条：`swords_attack_2x.png`、`bow_mage_brann_attack_2x.png`。

## 限制与待验项
- 未重新导出 Windows EXE；通过 `Play Debug.cmd` 实机体验各职业挥砍/拉弓/施法手感与审美为 `待人工验收`。
