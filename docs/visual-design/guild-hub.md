
# 005 · 公会界面设计 / 2026-10-22

## 研究与独立设计判断

资料用于分析，不提取美术、不复刻布局。下列设计判断是本项目的取舍，不宣称引用游戏开发者的设计意图。

| 参考 | 可借鉴之处 | 本项目决定 |
| --- | --- | --- |
| [Hades 官方](https://www.supergiantgames.com/games/hades/) | 角色与世界叙事形成连续体验 | 公会身份、海岸目标、队伍与出征共处一屏 |
| [Darkest Dungeon 官方](https://www.darkestdungeon.com/darkest-dungeon/) | 哥特氛围与组队身份紧密结合 | 队长/同伴文字徽记、可辨职业精灵、旧金焦点 |
| [Children of Morta 官方](https://11bitstudios.com/games/children-of-morta/) | 以角色关系组织英雄体验 | 首屏展示当前队伍；个人详情从角色卡打开 |
| [Sea of Stars 官方](https://seaofstarsgame.co/) | 像素角色与世界表现保持统一 | 沿用640×360、nearest、整数缩放及真实角色绘制 |
| [Cult of the Lamb 官方商店](https://store.steampowered.com/app/1313140/Cult_of_the_Lamb/) | 聚落经营与出征形成往返循环 | 聚焦出征、伙伴、招募三个目标；不加入新经营系统 |
| [DD2 玩家反馈](https://www.reddit.com/r/darkestdungeon/comments/13dr1jb/) | 部分玩家反对把关键数值藏在hover中 | 余额、费用、概率、队伍和归属常显；规则进可点击详情 |
| [Cult UI 遮挡反馈](https://www.reddit.com/r/CultOfTheLamb/comments/1fp7zjn/) | UI遮挡通知会妨碍阅读 | 内容滚动、底部动作固定、DEV角标留空 |

这是定性参考，非代表性用户研究。Cult官网返回403；未声称在本机试玩上述游戏。

## 信息与交互

- 首屏：Tidewatch身份 / 当前队伍 / 海岸章节 / 单一金色出征 / 六位英雄收藏。
- Heroes与Collection共用图鉴：卡片选择、角色详情、队长与最多两同伴；Save提交、Cancel丢弃。
- 详情显示真实基础属性、被动、获取方式、两条转职方向；实机分支预览入口保留。
- Recruitment：两位候选角色、50/50、票券成本、5代币兑换、确认余额。NEW HERO与+1 TOKEN以文字区分。
- 收据按原顺序淡入，Reveal all跳过；结果已提交后才出现。动画不参与随机数或交易。
- 出征准备显示队长与过滤后的随行成员；可展开种子输入。帮助明确Lv1开始、Lv15局内转职及重置。
- Tab/方向键/Enter/Space沿用Godot焦点；模态详情暂时禁用底层焦点，Escape关闭并恢复焦点。
- 公会Theme仅作用于这四屏；App-owned DEV、战斗HUD与存档服务不改。

## 美术边界

原创程序石厅、海窗、暖灯；实际coast-0与项目角色场景。没有下载或生成第三方角色/假截图。
当前角色仍是程序像素占位；独立人物立绘、正式动作帧和细化公会背景属于后续美术生产，未伪称商业终稿。
动画仅短淡入与10Hz背景暖光。人类审美、舒适性、可读性验收保持开放。

## 验证

见 [005任务](../../specs/005-guild-hub/tasks.md) 与 [执行记录](../validation/guild-hub-20261022/results.md)。
