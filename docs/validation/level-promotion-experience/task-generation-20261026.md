# 007 任务生成检查

日期：2026-10-26。范围：文档任务生成；没有实现代码、资产或运行游戏。

## 输入与输出

- 已读取[规格](../../../specs/007-level-promotion-experience/spec.md)、[计划](../../../specs/007-level-promotion-experience/plan.md)、research、data-model、presentation contract、quickstart、项目宪章与相关现有源码/测试。
- 执行 `python .specify/scripts/python/setup_tasks.py --json`；首次因Windows管道cp1252不能输出模板字符而失败，设置进程级 `PYTHONIOENCODING=utf-8` 后成功；没有修改脚本或系统编码。
- 解析到当前功能 `specs/007-level-promotion-experience/`，四类可用设计文档及绝对模板路径，使用返回的模板结构。
- 产出[任务清单](../../../specs/007-level-promotion-experience/tasks.md)：T001–T068连续唯一、全部未勾选；Setup 5、Foundation 7、US1 13、US2 16、US3 15、最终验收12；12项带 `[P]`。
- 生成前后检查 `.specify/extensions.yml`，文件不存在，无前置或后置hook可执行。

## 实际静态检查

通过临时Python审计检查全部68条任务的checkbox/ID/可选并行标记/故事标签/显式文件路径，编号连续唯一且故事标签与阶段一致；发现两条验证任务仅在完整命令中写路径，已补充独立文件路径并复查通过。核对各FR/SC在覆盖矩阵中的分配、依赖顺序、每故事独立验证条件及并行例子。检查README、概览、仪表盘和本轮Markdown链接、仪表盘本地图片/链接，共271处本地引用全部存在。

任务与依赖以未来执行为准；本记录不宣称Spec Kit analyze、Godot回归或任何游戏验收通过。未捕获改前基线，未导出构建，未执行性能测量、听感、自然Lv15或五人测试。完整MVP要求US1–US3及最终门槛；US1只是首个交付切片。

## 文档状态

[离线仪表盘](../../game-development-dashboard.html)、[中文概览](../../IMPLEMENTATION_OVERVIEW.md)、[README](../../../README.md)与[开发记录](../../development.md)增加007规划链接，明确“未实现”。未更改旧功能验收状态、历史日志、游戏代码或素材。
