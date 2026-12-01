# 角色移动流畅度与 Aren 八方向像素升级验证记录（Phase A + Phase B · 2026-11-29）

## 变更范围（纯表现升级，物理/碰撞/判定/随机流零改动）
1. **8 方向图集契约与向后兼容行序**：
   - `scripts/data/visual_set.gd`：`sprite_directions` 扩展支持 `2 / 4 / 8`，并允许转职表 `profession_sprite_sheets` 独立采用 `4` 或 `8` 向（保持 `22` 列）。
   - 8 方向行序采用 `0=S, 1=E, 2=N, 3=W, 4=SE, 5=NE, 6=NW, 7=SW`，完整保留 UI 预览与旧 4 向角色兼容性。
2. **Video-3 风格色块分段像素骨骼烘焙器（`tools/pixel_rig_animator.gd`）**：
   - 替换 `tools/bake_aren_art.gd`、`tools/bake_neris_art.gd`、`tools/bake_roster_art.gd` 中的旧 1–2px 简单平移切片。
   - 自动隔离头部/兜帽、完整胸腹核心、后披风、外置武器/法杖与双靴区域，提供 6 帧全幅跨步（侧向双靴 `±5px` 剪刀步 + 抬腿过步、正面交替抬膝）、身体前倾/重心弹跳、头颈 1 帧滞后随动、披风拖尾波动及同调色板 1px 接缝修补；严格保持 `idle0` 逐像素一致、二值 alpha 与原稿调色板。
3. **运行时流畅朝向、走A与脚步微尘（`scripts/combat/pixel_actor_presentation.gd` / `actor_presentation.gd`）**：
   - 新增 `direction_for_8` 与 `±6°` 角度滞回（`HYSTERESIS_RAD = 0.105`），消除斜向边界抖动。
   - 移动中自动攻击（走A/风筝）仅在 6 tick 打击峰值短暂面向目标并保持步态抬升，随后立即顺滑回正移动朝向与连贯步幅（站立攻击保留完整 12 tick 朝向与 4 帧出招）。
   - 纯表现模拟时钟驱动中性石尘脚步微尘（`#9da9a8 / #7b8b91`，严避红橙/亮青/薄荷/深渊紫语义色，暂停即冻结）。
4. **Phase B — Aren `SE + NE` 对角原稿与 8 方向图集接入**：
   - 经独立预览确认后安装 `assets/actors/aren-diag-pixelsnapper-source.png`（`177×92`，官方 Sprite Fusion Pixel Snapper WASM `--pixel-size 6` 锁定 Aren 22 色调色板，实测 17 色、`0` 调色板外杂色、`0` 半透明，SHA256 `2a607c5def4cf7c3ef9423f186246eaa4267bcc228efc282af26b2f6eab7e042`）。
   - `tools/bake_aren_art.gd` 确定性烘焙 `assets/actors/aren-atlas.png` 为 `2112×768`（8 行 × 22 列 = 176 帧，`SE/NE` 及精确镜像 `NW/SW` 保持 `idle0` 逐像素一致），`data/characters/aren.tres` 配置 `sprite_directions = 8`（`Swordmaster` 与 `Abyss Swordsman` 保持 4 向兼容）。

## 实际执行验证
- **图集烘焙与校验（Pinned Godot `4.5.stable.official.876b29033`）**：
  - `bake_aren_art.gd`：`base 8-dir (176 frames) + two 88-frame promoted 96px atlases + three 32px portraits; error=0`
  - `validate_pixel_sheet.gd` on `aren-atlas.png`：`width=2112, height=768, columns=22, rows=8, colors=22, partial_alpha_pixels=0, empty_cells=0, valid=true`
  - 其余 8 张主/Aren 转职 4 向图集均 `valid: true`（`22–24` 色、`0` 半透明、`0` 空帧）。
- **内容与自动化回归（headless）**：
  - `validate_content.gd`：`54 root Resources; 27 scenes; 136 scripts; valid=true`
  - `aren_pixel_art`：`467 assertions; 0 failures; 0 skipped`（含 `DIAG_SHA256`、`2112×768` 8 向、全部 8 行 `idle0` 逐像素一致与 `6/6` 独立步行帧校验）
  - `pixel_character`：`804 assertions; 0 failures; 0 skipped`
  - `debug_panel`：`140 assertions; 0 failures; 0 skipped`
  - `ascension_reveal`：`29 assertions; 0 failures; 0 skipped`
  - `run_promotion`：`163 assertions; 0 failures; 0 skipped`
  - `unit`：`751 assertions; 0 failures; 0 skipped`
  - `combat_feedback`：`37 assertions; 0 failures; 0 skipped`
  - `integration_m1`：`135 assertions; 0 failures; 0 skipped`
  - `integration_m2`：`97 assertions; 0 failures; 0 skipped`
- **真实 OpenGL 图形验证与 640×360 实机截图**：
  - `debug_graphical_check.gd`（三窗口 `1280×720`、`1920×1080`、`1371×813`）：`assertions=116 failures=0`
  - 实机 `640×360` 对角移动截图：`ingame-aren-move-se-640x360.png`、`ingame-aren-move-ne-640x360.png`、`ingame-aren-move-nw-640x360.png`
  - 2× 对照图：`aren_8dir_turnaround_2x.png`、`aren_walk_sketch_vs_final_2x.png`、`neris_walk_sketch_vs_final_2x.png`、`sera_walk_sketch_vs_final_2x.png`、`brann_walk_sketch_vs_final_2x.png`

## 限制与待验项
- 本次未重新导出 Windows EXE；其余 6 名英雄与 Aren 两条转职分支目前保持 4 向（已升级 Video-3 色块分段步行动画），可按同样 Prompt-First 流程逐一扩充至 8 向。
- 双击 `Play Debug.cmd` 实机绕圈、斜向走A手感与审美属于 `待人工验收`。
