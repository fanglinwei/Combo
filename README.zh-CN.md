<p align="center">
  <img src="docs/design/liquid-glass/icons/combo-app-icon.png" width="112" alt="Combo 应用图标">
</p>

<h1 align="center">Combo</h1>

<p align="center"><strong>电池、网络、声音，一个菜单栏图标。</strong></p>

<p align="center">
  <a href="https://github.com/fanglinwei/Combo/releases"><img src="https://img.shields.io/badge/version-1.3.4-007EC6?style=flat-square" alt="Combo 1.3.4"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-007EC6?style=flat-square" alt="MIT 开源协议"></a>
  <a href="#系统要求与安装"><img src="https://img.shields.io/badge/platform-macOS%2026%2B-999999?style=flat-square&amp;logo=apple&amp;logoColor=white" alt="macOS 26 或更新版本"></a>
  <a href="#从源码构建"><img src="https://img.shields.io/badge/built%20with-Swift-F05138?style=flat-square&amp;logo=swift&amp;logoColor=white" alt="使用 Swift 构建"></a>
</p>

<p align="center">
  <a href="README.md">English</a> · 简体中文
</p>

<p align="center">
  <a href="https://github.com/fanglinwei/Combo/releases/latest">下载最新版</a> ·
  <a href="#14-开发版">1.4 新功能</a> ·
  <a href="#快速开始">快速开始</a> ·
  <a href="#兼容性说明">兼容性说明</a> ·
  <a href="#从源码构建">从源码构建</a> ·
  <a href="https://github.com/fanglinwei/Combo/issues">反馈问题</a>
</p>

Combo 是一款原生 macOS 菜单栏应用。看一眼图标就能了解 Mac 的电量和网络状态。点开面板，就能把声音从扬声器切到 AirPods、查看左右耳各自的电量，或直接切歌，不用离开正在使用的应用。

**Apple Silicon · macOS 26 或更高版本** · [安装与更新](#系统要求与安装)

## 1.4 开发版

要体验以下新功能，请[从源码构建](#从源码构建) 1.4 开发版。当前正式版 **1.3.4** 尚未包含这些改进。

收起面板，把指针停在 Combo 图标上约半秒，就能看到**悬停摘要**。移开指针或点按图标，摘要随即收起。悬停时，键盘焦点仍留在当前应用。

| 浅色 · 正在读取耳机电量 | 深色 · 左右耳电量 |
| :---: | :---: |
| <img src="docs/assets/ui-1.4/hover-light.png" width="262" alt="浅色悬停摘要，首行显示歌手和曲名，下方显示充至 80% 的预计时间、Wi-Fi 名称、输出音量和耳机读取状态"> | <img src="docs/assets/ui-1.4/hover-dark.png" width="262" alt="深色悬停摘要，输出音量为 40%，左耳电量为 89%，右耳为 82%"> |

上图使用示例数据。「输出」旁的百分比是音量，「耳机」一行显示电量。允许蓝牙访问后，悬停即可刷新当前耳机的电量，无需先打开总览。

- **正在播放**　播放时，动态音柱、歌手和曲名出现在摘要首行。长文本自动横向滚动，暂停后整行收起。
- **续航与充电时间**　在总览、电池详情和悬停摘要中查看预计续航或充满所需时间。如果把充电上限设为 80%，Combo 就会估算还要多久能充到 80%。
- **本机地址**　打开「网络 → 本机地址」，点按任一 IPv4 或 IPv6 地址即可复制。「已复制」提示持续两秒。切换网络时，即使 IP 地址相同，提示也会立即消失。
- **全局快捷键**　在「设置 → 通用 → 快捷键」分别设置「显示或隐藏总览」和「打开声音详情」。再按一次同一快捷键即可收起对应面板。

## 看懂菜单栏图标

<p align="center">
  <img src="docs/assets/combo-menu-bar-preview.gif" width="560" alt="Combo 菜单栏图标，外圈显示 Mac 电量，中央显示 Wi-Fi，底部是播放音柱">
</p>

- **外圈**显示 Mac 的电量。充电时变绿，未充电且电量低于 20% 时变红。没有内置电池的 Mac 会自动隐藏外圈、电池入口和相关设置。
- **中央**通常显示网络状态或当前音频输出设备。调节音量时，中央会短暂显示音量数字。插拔电源或切换输出时，也会显示相应图标。
- **底部**用圆点表示音量，静音时显示静音符号。播放媒体时，圆点会变成音柱。音柱按固定节奏循环，Combo 不录音。

| 充电与播放 | 使用 AirPods 听音乐 | 调节 AirPods 音量 |
| :---: | :---: | :---: |
| <img src="docs/assets/states/charging.gif" width="120" alt="绿色电量弧、充电标记与播放音柱同时显示"> | <img src="docs/assets/states/airpods.gif" width="120" alt="中央显示 AirPods 图形，底部音柱随固定播放动效循环变化"> | <img src="docs/assets/states/adjusting.gif" width="120" alt="临时音量数字显示后恢复 AirPods 图形"> |

在「设置 → 外观 → 图标含义」中，可以查看当前图标各部分的含义，也可以预览 51 种状态。预览不会更改菜单栏图标或系统设置。

[静态预览](docs/assets/combo-menu-bar-preview.png) · [图标状态图集](docs/product/icon-gallery.md)

## 快速开始

首次打开时，点「开始使用」或按回车键完成引导。之后可以在「设置 → 关于 → 使用引导」重新查看。

| 想做什么 | 怎么操作 |
| --- | --- |
| 打开或收起总览 | 点按菜单栏图标打开总览，再点一次收起。 |
| 查看详情 | 点总览里的「电池」「网络」或「声音」。按 `Esc` 回到总览。 |
| 直达某项功能 | 右键点按图标，或按住 `Control` 点按，直接选择详情页、设置或退出。 |
| 查看状态摘要 | 收起面板，将指针停在菜单栏图标上约半秒。使用 Wi-Fi 且已允许定位时，摘要会显示当前网络名称。 |
| 录入快捷键 | 在「设置 → 通用 → 快捷键」中选择要录入的操作，两项默认都未设置。按住 ⌘、⌥ 或 ⌃ 中的至少一个，再按一个普通键。按 `Esc` 取消。若组合键冲突，原快捷键会保留。 |
| 查看耳机电量 | 将指针放在总览的电量圆环上查看百分比。打开「声音」后，各项百分比会一直显示。 |
| 调整偏好 | 点总览右上角的齿轮。在「通用」切换中英文、设置登录时启动，在「外观」调整深浅模式、播放音柱和低电量百分比。 |

关闭设置窗口后，Combo 仍在菜单栏运行。如果想腾出更多空间，可以按「设置 → 关于 → 系统图标隐藏指引」手动隐藏重复的系统图标。Combo 不会自行更改这些设置。

## 功能

- **媒体播放**　查看曲目、封面和播放来源，暂停、继续、切换上一首或下一首，也可以打开播放器。可用操作取决于播放器向 macOS 提供的信息和控制项。
- **声音与 AirPods**　切换音频输出、调节音量或静音。触控板滚动用于浏览设备列表，拖动滑块可调音量。支持的耳机会显示左右耳及充电盒电量，部分 AirPods 还可切换降噪等聆听模式。
- **网络**　查看 Mac 默认使用的 Wi-Fi 或有线连接。若 IPv4 和 IPv6 走不同接口，Combo 会显示「多条网络路径」，可在详情中分别查看。查看和复制本机地址无需定位权限，也不会查询公网 IP。允许定位后还可查看 Wi-Fi 名称、附近网络、信号和安全信息。点选网络或个人热点后，在系统设置中完成连接。
- **电池**　查看充电状态、电池健康和系统可读取的充电上限，切换支持的能耗模式。接通电源且因手动上限暂停充电时，可选择「立即充满电」。之后由 macOS 恢复上限。

### 界面预览

| 总览面板 · 深色 | 设置窗口 · 浅色 |
| :---: | :---: |
| <img src="docs/assets/ui-1.3.0/panel.jpg" width="352" alt="1.3.0 总览设计稿：媒体播放、电池、Wi-Fi、AirPods 电量与音量"> | <img src="docs/assets/ui-1.3.0/settings.jpg" width="420" alt="1.3.0 浅色设置设计稿：顶部工具栏、显示模式、图标预览入口和显示偏好"> |

上图是使用示例数据的 1.3.0 设计稿。当前版本的图标、耳机电量和设置选项已有变化。

[设计说明与详情页](docs/design/liquid-glass/README.md) · [交互设计稿](https://fanglinwei.github.io/Combo/design/liquid-glass/) · [图标设计](docs/design/liquid-glass/icons/README.md)

## 系统要求与安装

**Combo 1.3.4（Build 107）** 的 DMG 仅适用于 **Apple Silicon（arm64）**，需要 **macOS 26 或更高版本**。Intel Mac 暂无安装包，源码构建也未在 Intel 上验证。

> [!IMPORTANT]
> Combo 使用 ad-hoc 签名，未经 Apple 公证。请从本仓库的 [GitHub Releases](https://github.com/fanglinwei/Combo/releases) 下载，并核对对应版本说明中的 SHA-256。

### 手动下载安装

1. 打开[最新发行版](https://github.com/fanglinwei/Combo/releases/latest)，在 **Assets** 中下载文件名以 `-arm64.dmg` 结尾的安装包。覆盖安装前先退出 Combo。
2. 打开 DMG，将 **Combo.app** 拖入「应用程序」文件夹。磁盘映像内附有安装指南。
3. 从「应用程序」打开 Combo，按引导在屏幕顶部找到菜单栏图标。

<details>
<summary>如何校验下载文件，或处理首次打开时的系统提示？</summary>

在「终端」输入 `shasum -a 256`，加一个空格，再把下载的 DMG 拖入终端窗口并按回车。将输出的摘要与同一版本发布说明中的 SHA-256 逐字比对。

- 如果摘要不一致或 macOS 提示文件已损坏，请停止安装并重新下载。如果系统提示包含恶意软件或会损害电脑，请勿继续打开。
- 如果仅提示无法验证开发者，确认文件来源和摘要后，可按 [Apple 的指引](https://support.apple.com/zh-cn/102445)，在「系统设置 → 隐私与安全性」找到 Combo，选择「仍要打开」。
- 如果仍无法启动，可运行以下只读命令检查应用签名，并将错误信息附在 [GitHub Issue](https://github.com/fanglinwei/Combo/issues) 中。

```sh
codesign --verify --deep --strict --verbose=2 "/Applications/Combo.app"
```

</details>

### 应用内更新

打开「设置 → 关于 → 软件更新」，选择「检查更新…」。正式版默认每天检查一次，发现新版时，总览里的齿轮上会出现小圆点。你可以在同一处关闭自动检查。下载、安装和重启前都会征求你的确认。

## 权限与隐私

Combo 按功能请求权限。你可以先跳过，在需要时再授权。

| 权限 | 用途 |
| --- | --- |
| 定位 | 按 macOS 要求读取 Wi-Fi 名称、查找附近网络。Combo 不读取坐标。 |
| 蓝牙 | 识别已连接的音频设备，读取支持的耳机电量、切换聆听模式。 |
| 本地网络 | 查找附近的 AirPlay 设备。连接在 macOS 声音设置中完成。 |
| 管理员授权 | 修改当前供电方式下的能耗模式。退出 Combo 后，所选模式仍会保留。 |

Combo 不上传设备状态或网络列表，不读取或保存 Wi-Fi 密码，也不需要辅助功能权限。媒体信息来自 macOS 的媒体会话，Combo 不读取网页内容。检查更新时会连接 GitHub 获取版本信息，Sparkle 的系统概况上报已关闭。

## 兼容性说明

媒体播放、AirPods 控制、AirPlay 路由详情、个人热点和部分电池功能使用 macOS 私有接口，可能随系统更新而变化。具体可用范围取决于设备型号和系统构建号。

| 功能 | 使用条件与限制 |
| --- | --- |
| 网络图标 | 表示 Mac 当前使用的网络连接方式。信号强度在 Wi-Fi 列表中查看，菜单栏图标无法判断能否访问互联网。 |
| 个人热点详情 | 仅在 macOS 构建 `26A428` 上启用。其他构建仍可打开系统 Wi-Fi 设置。 |
| 高耗能应用 | 仅在 Apple Silicon、macOS 构建 `26A428` 且系统配置受支持时显示。数据来自系统近期能耗报告，不代表实时功率。 |
| 充电上限 | 「立即充满电」只临时解除手动充电上限。无法永久修改上限，也不适用于仅因「优化电池充电」而暂停的情况。 |
| AirPods | 聆听模式取决于型号和系统支持。相关私有接口已在构建 `26A428` 上验证。空间音频请在系统设置中管理。 |
| AirPlay | 能发现广播 `_airplay._tcp` 的设备。仅广播 `_raop._tcp` 的设备（包括部分 AirPlay 1 设备）不会出现在列表中。 |
| 音量 | 如果 Mac 无法控制当前输出的音量，请使用设备上的按键或遥控器。 |

更多细节见[电池控制](docs/engineering/battery.md)、[声音与 AirPods](docs/engineering/audio.md#airpods)、[AirPlay](docs/engineering/audio.md#airplay)、[个人热点](docs/engineering/network.md#hotspot)和[开发文档索引](docs/README.md)。

## 常见问题

**为什么看不到 Wi-Fi 名称？**

确认 Wi-Fi 已打开，再进入 Combo 的「网络」详情。首次授权时点「允许定位…」。如果曾拒绝，点「打开定位设置…」为 Combo 开启定位权限。返回详情页后，Combo 会自动查找附近网络。

**已经允许蓝牙访问，为什么耳机还没显示电量？**

确认耳机已选为当前声音输出。Combo 识别到耳机后，会在等待读数时保留「耳机」一行并显示「正在读取」。如果设备暂时没有提供有效读数，会显示「电量暂不可用」。左右耳和充电盒能否分别显示取决于设备支持。首次授权请打开「声音」，点「允许蓝牙…」。悬停不会弹出权限请求。

**为什么刚接上电源时，悬停摘要只显示「充电中」？**

充电目标为 100% 时，Combo 使用 macOS 提供的预计充满时间。手动上限低于 100% 时，Combo 根据最近三分钟内的充电速度估算到达上限的时间，至少需要 30 秒的读数。充电速度不稳定或目标不明确时，只显示当前状态。

**为什么播放器没有出现，或者音柱没有动？**

播放器需要向 macOS 报告播放状态。音量为零或已静音时，菜单栏图标底部显示静音符号。关闭图标播放动效后，非静音时显示音量圆点。开启系统「减少动态效果」后，音柱保持静止，悬停摘要中的长曲名会换行显示。

**如何恢复隐藏的系统图标？**

打开「系统设置 → 菜单栏」，重新勾选需要的图标。退出 Combo 不会自动恢复它们。

## 从源码构建

### 开发环境

使用包含 macOS 26 SDK 或更新 SDK 的完整 Xcode。项目使用 Swift、SwiftUI、AppKit，并打包 Objective-C/C 辅助程序。软件更新使用 Swift Package Manager 引入的 Sparkle 2.10.0。

```sh
git clone --branch feature/1.4 https://github.com/fanglinwei/Combo.git
cd Combo
open Combo.xcodeproj
```

在 Xcode 中选择 **Combo** scheme，并在本机运行。Debug 构建停用软件更新检查。

### 命令行构建

在仓库根目录运行以下命令。

```sh
# Debug
./build.sh

# Release
COMBO_CONFIGURATION=Release ./build.sh
```

脚本只构建本机架构，默认使用 `/Applications/Xcode.app/Contents/Developer`。如果 Xcode 安装在其他位置，请将 `COMBO_DEVELOPER_DIR` 设置为对应的 `Contents/Developer` 路径。

构建产物位于 Xcode DerivedData 下的 `Build/Products/Debug` 或 `Build/Products/Release`。可在 Xcode 中使用 **Product → Show Build Folder in Finder** 定位。

### 验证

```sh
./verify.sh
```

脚本会构建 Debug，并运行覆盖状态、本地化、图标、网络、电池、媒体及辅助程序的后台测试计划，最后验证代码签名与品牌资源。后台测试不会打开应用窗口，不覆盖窗口、焦点和视觉交互。真实设备连接、硬件相关控制和系统权限弹窗仍需要手动验证。

## 反馈与贡献

通过 [GitHub Issues](https://github.com/fanglinwei/Combo/issues) 报告问题或提出具体改进建议。设备相关问题请附上 macOS 版本与构建号、Mac 型号和芯片、Combo 版本、相关设备、权限状态及复现步骤。日志与截图中的网络密码和其他敏感信息请先移除。

代码改动请保持范围明确，运行 `./verify.sh`，并说明真实硬件上验证的行为。更新用户文档时，请同步维护中英文 README。

## 致谢

Combo 的媒体与电池功能参考了以下项目。

- [mediaremote-adapter](https://github.com/ungive/mediaremote-adapter)：macOS 媒体会话读取参考。
- [Ampere](https://github.com/az-code-lab/ampere) 与 [OpenDente](https://github.com/killerk3emstar/OpenDente)：原生电池及充电行为参考。

## 许可证

Combo 采用 [MIT 开源协议](LICENSE)。
