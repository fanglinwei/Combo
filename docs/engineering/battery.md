# 电池与高耗能应用：实现及验证边界

整理：2026-10-09；历史操作验证：2026-09-24。适用范围：当前 Combo 预览版；充电私有接口实测环境为 macOS 27.0（26A428）。

## 当前能力

- 1.4 复用内置电池的 IOKit 字典，在供电与充电状态一致时按方向读取 `kIOPSTimeToEmptyKey` 或 `kIOPSTimeToFullChargeKey`（单位为分钟）。刷新先清除旧估算。仅使用正数。充满时间只在上限为 100% 或确定无上限时使用。异步上限读取按当前进程身份过滤旧回调。
- 低电量模式使用系统 `pmset`，点击时请求管理员授权；只修改点击时确定的电源类型，退出 Combo 后保留。
- `Combo/App/State.swift` 解析电池与适配器配置，拒绝缺失、重复、未知模式；测试覆盖独立配置与支持高能耗的 `powermode`。
- `PowerModeControl.swift` 异步读取、授权执行和回读验证。授权取消、读失败或不能确认结果时给出文字反馈，不乐观更新成功状态。
- `Combo/Views/BatterySections.swift` 在真实状态主面板显示模式选择；演示场景不呈现写操作。`Combo/Stores/BatteryStore.swift` 在刷新电池时更新配置。
- 主面板加入“立即充满电”：仅真实状态、接电、手动上限阻止充电、上限与电量均低于 100% 时可用，接口不可用则禁用并提供系统设置入口。
- 私有调用在签名后的短时子进程 `ComboChargeHelper` 中执行；每次调用最多等待 8 秒，不需要提权或常驻服务。
- 仅调用 `temporarilyDisableMCL:`，不改写永久上限，不操作优化充电开关，不在退出时恢复；恢复由 macOS 管理。

## 充至手动上限的时间

- 接电且正在充电时，随原有电源通知读取 AppleSmartBattery 的 `Amperage`（mA）、`UpdateTime` 和 `BatteryData.FullChargeCapacity`（mAh）。容量缺失时尝试 `BatteryData.NominalChargeCapacity` 或 `AppleRawMaxCapacity`。这些字段因机型和系统版本而异。没有可用读数时保留充电状态，不新增定时轮询。
- 每次用净充电电流除以满充容量得到每小时充入的电量比例。只保留最近 3 分钟的样本，采样间隔至少 10 秒。至少两次读数跨越 30 秒后，以距上限的电量差除以平均速率，换算为分钟。切换上限后按新目标重算。系统给出的充满时间不参与上限估算。
- 等待样本时，详情和总览显示“正在估算充电时间”，悬停保留“充电中”。速率最高值超过最低值的 1.5 倍、预测超过 24 小时、上限不明或当前电量达到目标时，不显示上限倒计时。停止充电、休眠和唤醒时重置样本。估算仅供参考，不修改充电策略。

## 最大容量读取

[BatteryCapacityReader.swift](../../Combo/Battery/BatteryCapacityReader.swift) 分别用独立实例读取内置电池最大容量和[耳机充电盒电量](audio.md)。最大容量查询接收内置电池可用状态，在主线程返回百分比或不可用。读取器负责 `system_profiler` 的命令参数与语言环境、报告校验、重复请求合并、三秒超时和取消后的旧回调过滤；电池不可用时取消在途读取并返回不可用。

[BatteryStore.swift](../../Combo/Stores/BatteryStore.swift) 只传入电池可用状态并发布结果，停止时取消读取。解析与进程状态不再暴露给 Store 的调用方。[BatteryCapacityTests.swift](../../Tests/Battery/BatteryCapacityTests.swift) 通过相同 interface 注入临时命令，覆盖合法与非法报告、命令失败与缺失、重复刷新、超时、取消和电池不可用；这些测试在无窗口的后台计划中运行。

## 低电量切换

读取：`/usr/bin/pmset -g custom`。按电源类型使用 `-b` 或 `-c`，不使用会同时覆盖两者的 `-a`。模式值来自枚举，命令不拼接用户输入。程序不保存凭据，也不修改授权规则。

2026-09-24 的历史测试验证适配器模式往返写入及回读，电池模式保持不变；相同值请求不弹授权。首次授权环境的取消流程仍待实机验收。

## 正式面板接入

用户确认：沿用系统恢复规则、运行时能力检测与失败降级、首版仅覆盖手动上限。仅优化充电暂缓不在首版操作范围内。

2026-09-24 独立实测：单独 `temporarilyEnableCharging:` 未能解除手动上限，且改变优化充电状态，因此不采用两步组合。从 MCL=1、优化充电=1、手动上限80%的基线，只调用 `temporarilyDisableMCL:`。结果 MCL=3、优化充电仍为1、有效上限100%，实际开始充电。系统充电选项同时显示“充电上限将在06:00恢复至80%”和优化充电保持开启。测试后通过系统界面恢复80%。这证明本机无需先调用 `temporarilyEnableCharging:`；正式代码不使用前述两步组合。

`ChargeControl.swift` 接收子进程的结构化 JSON；进程缺失、异常、非零退出、响应无法解析或超过8秒均不会报告成功。点击时再次读取硬件状态，验证手动限制仍启用、有效上限与面板记录一致。操作进行中禁止重复点击，不自动重试写操作。

接口接受请求后先显示等待确认，再限时回读。只有同时读到 MCL=3、有效上限100%、接电且实际正在充电，才显示已确认开始充电。确认失败提示检查系统设置，且不承诺操作没有产生影响。没有读取到恢复时间时只说明由 macOS 管理，不显示固定时刻。

`./verify.sh` 通过 Swift Testing 运行 `Tests/Battery/ChargeControlTests.swift` 的模拟子进程检查，覆盖成功回读、状态变化、请求失败、超时、重复点击、助手缺失；`Tests/Tools/ChargeHelperCheck.swift` 独立只读检查真实打包助手的 JSON。常规构建测试不改变实际充电状态。`Tests/App/StateTests.swift` 覆盖未知状态、演示、冲突上限等启用条件。

这里的状态 1、3 和 NotChargingReason bit24 是本机观察值，不是公开稳定契约。尚未验证其他机器、旧系统、拔插电源及实际到06:00自动恢复，因此保留能力检测与系统入口，不将本机结果宣传为全系统兼容。

参考：

- [Apple：充电优化与充电上限](https://support.apple.com/en-lb/102338)
- [Apple：能耗模式](https://support.apple.com/en-nz/101613)
- [Apple 开源 pmset](https://github.com/apple-oss-distributions/PowerManagement/blob/main/pmset/pmset.m)
- [Ampere 的 PowerUI 客户端调用](https://github.com/az-code-lab/ampere/blob/master/Sources/SMCWriter/main.swift)

## 高耗能应用

本节合并 2026-09-24 的独立能耗研究。当前名称是“高耗能应用”，不承诺瓦数排序或与系统菜单完全一致。

### 当前数据源与显示

[EnergyHelper.m](../../Combo/Battery/EnergyHelper.m) 调用 ControlCenter 使用的私有 `systemstats_get_top_coalitions`。普通用户、无 sudo、无额外 entitlement 的历史探针读到有效字典；正式实现用签名短时 `ComboEnergyHelper`，仅允许 arm64 与 build `26A428`，发现 ControlCenter 自定义相关配置时拒绝，避免错误套用默认参数。

主程序超时 8 秒，helper 15 秒兜底，JSON 上限 8 KiB；电池详情处于真实场景时每 30 秒查询，退出应用取消；视图销毁会结束任务，但没有独立的息屏取消条件，演示不展示真实名单。符号缺失、响应结构变化、超时或任何无法确认归属的记录令整次查询不可用，不能伪装为空列表。

按非空 responsible bundle ID 优先归属到运行应用，用 `NSRunningApplication` 名称与图标，保留源顺序、按 ID 去重后固定最多显示 3 个。不为凑数补应用，不用 CPU 阈值重排。加载、正常空名单、有效列表、不可获取是四种状态。后台进程、扩展及未知记录尚未完整复刻系统筛选。

### 历史 ABI 与来源证据

2026-09-24 的 ControlCenter 二进制 SHA-256 为 `01a86af5e3c328c3c3af7b7007ed240e4c336777011b354b0dc23d659a3a9c45`；导入 `_systemstats_get_top_coalitions`，arm64e 调用点 `0x1004e1ecc`。本机核查消费 `x0 = 120`、`x1 = 5`、`d0 = 60000.0`，采用 `NSDictionary *(*)(uint64_t, uint64_t, double)` ABI。常量 `500.0` 来自 `0x1006e5f20`；`BatteryPowerScoreInterval` / `BatteryPowerScoreMax` 可改变默认参数，历史读取未发现自定义值。

这是该构建的实测，不是公开头文件；第二参数 5 的精确语义未确认，不能当用户显示上限。返回 `bundle_identifiers`、`responsible_bundle_identifiers`、`display_names`、`energy_impacts` 平行数组及 `report_duration`。原始名称/归属可以为空，评分不是瓦数或电池百分比，统计窗口 120 也不是必须刷新周期。

ControlCenter 后处理涉及扩展关联、可显示性、名称/图标、去重；原始数组不等于最终菜单。产品未采用诊断时把第三参数设零的采样，也不改系统偏好。

### 历史验证与剩余验收

`Tests/Battery/EnergyAppsTests.swift` 覆盖空值、结构、顺序、归属、去重、上限、helper 失败/缺失/超时及旧结果取消。当前上限测试验证固定显示前三个并保留源顺序；数量设置及偏好读写已移除。失败文案未误报为空。

仍需对照单应用、多应用顺序、扩展/辅助进程筛选、应用退出及负载下降后的移除，以及其他系统/机器/沙盒。本次文档整理不表示重新执行实机检查。

历史参考：[libsystemstats 导出符号](https://github.com/phracker/MacOSX-SDKs/blob/master/MacOSX11.3.sdk/usr/lib/libsystemstats.tbd)、[Mozilla 旧系统菜单研究](https://firefox-source-docs.mozilla.org/performance/activity_monitor_and_top.html#battery-status-menu)。[BatteryBar](https://github.com/isolson/BatteryBar/blob/main/BatteryBar/Utility/EnergyHogs.swift) 是 CPU 阈值方案，未采用为同源名单。
