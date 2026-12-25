# Combo 图标状态示例

图示由 Combo 原生绘图工具生成，当前参数与规则以 [产品行为](behavior.md) 和 [设置规格](behavior.md#settings) 为准。设置的「外观」提供实时菜单栏预览和「图标含义」入口，先解释本机状态，再展示 51 种状态；内部 `Scene` 演示场景继续用于测试和图集生成。按[中央图标汇总](../design/liquid-glass/icons/central.md)展开 30 类音频设备及 Wi-Fi 连接中状态；3 个输出列表参考图标不作为中央状态。51 种状态来自独立预览数据，不与本页 16 个基础场景逐项对应。本机状态由电量、网络、音频和临时提示实时组合，无法用一张固定图代表。以下 19 个循环 GIF 使用应用的 `Snapshot.demo`、`IconContent`、`IconTransition` 和 `IconRenderer` 绘制：16 个场景各展示一次进入，再补连接成功、连接失败和取消静音。画面是确定性的演示数据，没有修改真实系统状态。

## 状态如何叠加

| 区域 | 当前规则 |
| --- | --- |
| 外圈 | 没有内置电池时隐藏。有内置电池时，Mac 电量决定弧长；低于 20% 时红色；正在充电时绿色并显示闪电。仅接通电源不等于正在充电。 |
| 中央 | 临时插拔电、音量或输出切换提示（P4）→ Wi-Fi 连接中（P3）→ Wi-Fi 关闭、网络异常、未知、电量或 AirPods（P2）→ 普通 Wi-Fi（P1）。普通常驻内容按低电量数字 → 当前输出设备图标 → 充电电量数字 → 普通 Wi-Fi 或电量选择。低电量优先默认开启，受开关控制且严格低于固定的 20% 才触发；设备图标在播放与暂停时均显示。 |
| 底部 | 静音符号 → 调音量时的音量点 → 播放音柱 → 普通音量点。音量未知时显示短横线；音量为 0 也按静音显示。 |
| 动效 | 普通播放音柱按 1.2 秒循环；开启“减少动态效果”后停在固定形态。关闭 Combo 的播放动效后，播放时保留音量点。 |

当前同级不同状态和降级使用约 0.23 秒中心交叉淡变；升优先级按状态进入通用或网络专用入场，具体见 [产品时序](behavior.md#central-priority)。GIF 使用固定的起始与目标快照，不能覆盖所有实时打断场景。减少动态效果下中央切换约 **0.16 秒**，只淡化、不缩放。网络连接有专门的放大和 Wi-Fi 形变；连接未结束时持续脉冲。音量提示按最后调整后约 **2 秒**结束；电源和输出提示在 **2.5 秒**后结束，新出现的网络异常或 Wi-Fi 关闭会提前结束这两类提示，被打断或同级切换时遵循当前过渡规则。下列 GIF 为确定性演示数据，使用播放动效开启与深色外观；设置不同或实时数据不同，组合结果也会不同。

「图标含义」独立列出设计稿的全部 30 类设备：AirPods 各代、11 类 Beats、7 类通用音频设备，以及 AirPlay 与车载设备；Wi-Fi 连接中也独立列出。设备场景复用实际中央符号选择与绘制逻辑，保留现有放大、位置、数字和转场处理；实时型号仍由可靠设备身份决定，预览不新增型号识别规则。「播放音柱」使用 AirPods Pro 2 示例输出，动态与减少动态效果变体均保留中央设备符号，只改变底部音柱。内置扬声器、显示器与其他有线输出复用输出列表图标，用于输出切换提示和无内置电池时的有线网络场景。

浅色外观使用同一套图形与状态规则，四个代表状态如下：

![浅色外观状态对照](../assets/states/light-comparison.png)

## 网络与中央内容

### 无线正常

有线默认内容 → Wi-Fi：中央变为无线图形，底部保持 50% 的两颗亮点。

![无线正常进入](../assets/states/wifi.gif)

### 有线 · 默认

Wi-Fi → 有线默认内容：中央显示本机电量 `82`，不显示网口图标。

![有线默认进入](../assets/states/wired.gif)

### Wi-Fi 正在连接

普通 Wi-Fi → 连接中：中央放大并循环脉冲，外圈和底部暂时隐藏；连接未结束就维持此状态。

![Wi-Fi 连接中进入](../assets/states/connecting.gif)

连接成功后直接回到当前 Wi-Fi 图标；明确无可用网络路径时转为异常图标。两条恢复路径分别如下。

![连接成功恢复](../assets/states/connect-success.gif)

![连接失败恢复](../assets/states/connect-failed.gif)

### Wi-Fi 已关闭

普通 Wi-Fi → 关闭：中央出现划线 Wi-Fi，底部仍显示音量。关闭也会中断正在连接的提示。

![Wi-Fi 关闭进入](../assets/states/wifi-off.gif)

### 网络异常

普通 Wi-Fi → 明确无可用路径：中央显示带感叹号的 Wi-Fi 图形，不代表已检测到远端互联网故障。

![网络异常进入](../assets/states/offline.gif)

## 电量与供电

### 低电量

`82%` → `12%`：外圈变短并变红，中央数字同步变化。演示值低于固定的 20% 中央电量显示边界。

![低电量进入](../assets/states/low.gif)

### 充电 + 播放

未充电播放 → 正在充电播放：外圈变绿，右上方出现闪电；底部音柱仍播放。

![充电播放进入](../assets/states/charging.gif)

### 插入电源

常驻电量 → 插头与勾号提示；约 2.5 秒后中央回到当前常驻电量，保留充电外圈和闪电。提示在前，充电状态在外围同时更新。

![插入电源及恢复](../assets/states/plug.gif)

### 拔出电源

充电播放 → 插头与叉号提示；约 2.5 秒后回到未充电的普通 Wi-Fi 场景。GIF 使用演示快照说明提示规则。

![拔出电源及恢复](../assets/states/unplug.gif)

## 音频

### 媒体播放

未播放 → 播放：底部音量点变为四根固定节奏的音柱；不会读取音频波形。

![媒体播放进入](../assets/states/music.gif)

### 暂停 / 未播放

播放 → 暂停：音柱收回为当前音量档位的圆点。

![暂停进入](../assets/states/paused.gif)

### AirPods 播放

Wi-Fi → AirPods 输出：演示中央显示 AirPods 符号，底部继续播放音柱。实际设备须能被可靠识别且为当前输出。

![AirPods 播放进入](../assets/states/airpods.gif)

### 调整音量

AirPods 播放中调到 75%：中央临时显示 `75`，底部显示三颗亮点；约 2 秒后中央恢复 AirPods，底部恢复播放音柱。连续调音量只更新数值并延长提示，不反复播放入场。

![调整音量及恢复](../assets/states/adjusting.gif)

### 系统静音

播放 → 静音：底部静音符号优先于播放音柱；此演示的中央常驻内容是电量数字。

![系统静音进入](../assets/states/mute.gif)

### Wi-Fi · 静音

普通 Wi-Fi → 静音：中央仍是 Wi-Fi，底部换成静音符号。取消静音后回到当前音量点或播放音柱，取决于当时是否播放。

![Wi-Fi 静音进入](../assets/states/wifi-mute.gif)

![取消静音恢复](../assets/states/unmute.gif)

## 减少动态效果

播放中启用系统“减少动态效果”：音柱停在固定高低形态；中央转场只淡化。此 GIF 展示音柱从循环到静止。

![减少动态效果进入](../assets/states/reduced.gif)

## 相关界面状态索引

这些分支会影响面板或设置界面，不会各自产生一种新的菜单栏图标，因此没有另做 GIF。

| 位置 | 当前分支 |
| --- | --- |
| 主面板 | 总览；电池、Wi-Fi、声音三个详情页。 |
| 设置窗口 | 顶部工具栏的通用、外观、关于三页；外观可跟随系统、浅色或深色，并在「图标含义」中浏览 51 种状态。 |
| 系统图标隐藏指引 | 隐藏前后图片、按设备说明手动取消勾选，并打开菜单栏设置；用户人工核对。 |
| 个人热点与高耗能应用 | 读取中、不可用、可用；可用但列表为空时各有空状态说明。 |
| 充电上限 | 读取中、无法判断、未检测到活动上限、具体百分比、多个限制冲突。 |

这些界面分支见 [SettingsView.swift](../../Combo/Views/SettingsView.swift)、[PanelView.swift](../../Combo/Views/PanelView.swift) 与 [State.swift](../../Combo/App/State.swift)。

## 来源与重绘

- 场景与演示数据：[State.swift](../../Combo/App/State.swift)。
- 中央选择、优先级、转场、绘制：[IconTransition.swift](../../Combo/Rendering/IconTransition.swift) 与 [IconRenderer.swift](../../Combo/Rendering/IconRenderer.swift)。
- 实时场景、低电量显示开关与提示到期：[Store.swift](../../Combo/Stores/Store.swift) 与 [BatteryStore.swift](../../Combo/Stores/BatteryStore.swift)。
- GIF 生成脚本：[render_current_states.swift](../assets/render_current_states.swift)。它只生成文档资源，不修改应用或系统状态。

在仓库根目录重绘（命令使用当前 `xcrun` 选中的 SDK，最低目标为 macOS 26）：

```sh
mkdir -p build
xcrun swiftc -sdk "$(xcrun --sdk macosx --show-sdk-path)" -target arm64-apple-macosx26.0 -swift-version 5 -parse-as-library Combo/App/Localization.swift Combo/App/State.swift Combo/Audio/OutputDevice.swift Combo/Rendering/AppIcons.swift Combo/Rendering/IconTransition.swift Combo/Rendering/WiFiIcon.swift Combo/Rendering/IconRenderer.swift docs/assets/render_current_states.swift -o build/render-current-states
./build/render-current-states
```

GIF 的起点由场景演示数据决定，循环回起点时会直接重置；实际应用会持续读取本机状态并从当时的画面转场。早期设计稿不作为当前规格入口。
