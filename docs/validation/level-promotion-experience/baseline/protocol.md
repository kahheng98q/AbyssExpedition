# 007 配对捕获协议 · 冻结版1

2026-10-26。必须在首次运行时实现修改前固定。协议本身不表示捕获成功。

## 身份与输入

源码：相邻manifest.json内逐文件SHA-256及source.zip hash；引擎/Windows x86_64导出模板同表。归档包括源代码、Resource、scene、assets、测试和相关工具。EXE内嵌pack，导出后记录每个EXE整体hash；不以旧里程碑构建补位。

种子101、202、303；isolated测试profile，party Aren/Lia/Milo；先受控排入10个升级，逐个选择authoritative option[0]；再仅在测试夹具设Run Lv15，按协调器party顺序对3人选各自base_profession.promotion_ids[0]并Confirm。输入：升级1；分支1再原生Confirm。180ms原guard届满即有效操作，不加等待/额外确认。每步记录mounted identity/options、输入时间、接受时间、world tick、pause快照、RNG各stream的精确字符串state、stats/HP/职业/冷却/activation与升级stack。相同adapter及同输入策略分别用于冻结版与修改版。

这属于受控回归，不证明自然Lv15可达。保存首个升级、两分支比较、每次accepted画面与输入trace/state digest。音频保存已有entry Resource和原始合成PCM，明确区分源PCM与设备loopback；Dummy只验证生命周期。未实际捕获的素材保持pending，不引用历史截图假作当前基线。

## 环境

参考验收：Windows11 / i5-8400 / GTX1050Ti4GB / 16GB / SSD / 1080p60。同机/同驱动/同电源/同renderer/同音频设置配对。记录OS build、CPU/GPU/RAM、驱动、Balanced或实际power scheme、设备与renderer。当前CIM权限不足，未确认参考硬件；不宣称参考性能通过。

Compatibility renderer，1920×1080；VSync关闭、无max-fps限帧。图片/音频写盘在采样窗口之外。不得与其他游戏、导出、capture或benchmark进程并行。

## SC-008 性能

1. sustained实际Release：各seed分别100普通敌人+1boss，≥30effects/≥100移动projectiles/500XP对象、2同伴与最大腐化warning；30秒**active** warmup+120秒**active** sampling。保留raw samples与逐窗负载最低计数；不合格样本不可用于delta。
2. dense源码图形：每seed 300静止敌人+3成员，upgrade/promotion分开测，真实accepted订阅；2秒settle、150帧、丢首30。保留raw samples/renderer/记录数量和cleanup。paused诊断不得冒充active模拟。
3. 每seed/模式`new p95 - baseline p95 ≤1ms`；逐项报告，不平均掩盖失败。全局p95≤16.67ms/p99≤25ms另报。非参考机仅诊断。

## adapter与完整性

只有验证目录内的外部adapter可补测量能力，修改前保存hash，配对两侧必须字节相同。它可搭建相同受控初始状态、注入真实InputEvent和采集状态，不改游戏/Resource/音频/呈现函数，不调用选择处理函数冒充鼠标键盘。对安装前后状态、profile、RNG进行不变性检查。若适配器有修正，另建版本并重新捕获两侧；不得拼接不可比结果。

当前尚无新adapter执行或其不变性证据；原有fixture hash已在source inventory冻结。缺截图/trace/audio/参考机，相关配对验收保持未完成。
