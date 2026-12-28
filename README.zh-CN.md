<p align="center">
  <img src="docs/design/liquid-glass/icons/combo-app-icon.png" width="112" alt="Combo 应用图标">
</p>

<h1 align="center">Combo</h1>

<p align="center">在 Mac 菜单栏查看电量和网络，切换音频输出、调节音量或切歌。</p>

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
  <a href="https://github.com/fanglinwei/Combo/releases/latest">下载正式版</a> ·
  <a href="#系统要求与安装">安装</a> ·
  <a href="#快速开始">快速开始</a> ·
  <a href="#核心功能">核心功能</a> ·
  <a href="#悬停摘要">悬停摘要</a> ·
  <a href="#从源码构建">从源码构建</a>
</p>

<p align="center">
  <img src="docs/assets/combo-menu-bar-preview.gif" width="560" alt="Combo 菜单栏图标，外圈显示 Mac 电量，中央显示 Wi-Fi，底部是播放音柱">
</p>

## 快速开始

Combo 把电池、网络和声音放在一个菜单栏图标里。写作时想看还剩几小时电量，把指针停在图标上就能看到。开会前想把声音切到 AirPods，点开总览就能选设备、调音量。

| 总览 · 播放与设备 | 网络详情 · 本机地址 |
| :---: | :---: |
| <img src="docs/assets/ui-1.4/panel-zh.png" width="328" alt="深色总览显示播放控制、76% 电量、预计续航、Wi-Fi 名称和 AirPods Pro 音量"> | <img src="docs/assets/ui-1.4/network-zh.png" width="328" alt="浅色网络详情分别列出 IPv4 和 IPv6 所用的接口、地址及复制按钮"> |

以上为 1.4 界面示例，使用模拟数据。点按图标打开或收起总览，点按任一行进入详情，按 `Esc` 返回。右键点按图标（或按住 `Control` 点按），可直达电池、网络、声音或设置。

## 看懂菜单栏图标

| 充电时播放音乐 | 切换到 AirPods | 调节耳机音量 |
| :---: | :---: | :---: |
| <img src="docs/assets/states/charging.gif" width="112" alt="充电时外圈变绿，底部音柱随播放状态变化"> | <img src="docs/assets/states/airpods.gif" width="112" alt="中央显示 AirPods，底部显示播放音柱"> | <img src="docs/assets/states/adjusting.gif" width="112" alt="中央短暂显示音量数字，然后恢复耳机图标"> |

- **外圈看电量**　弧线越长，Mac 剩余电量越多。充电时外圈变绿，未充电且电量低于 20% 时变红。没有内置电池的 Mac 会隐藏外圈和电池选项。
- **中央看连接**　平时显示网络状态或当前输出设备。调节音量时短暂显示音量数字，插拔电源或切换输出时显示对应图标。
- **底部看声音**　圆点表示音量，静音或音量为零时显示静音符号。播放时圆点变成音柱。音柱按固定节奏跳动，Combo 不录音。

在「设置 → 外观 → 图标含义」查看当前图标的解释，或预览 51 种状态。[浏览图标动图](docs/product/icon-gallery.md)

## 悬停摘要

收起面板，将指针停在 Combo 图标上约半秒。摘要不会抢走键盘焦点，移开指针或点按图标即可收起。

| 浅色 · 简体中文 | 深色 · 英文 |
| :---: | :---: |
| <img src="docs/assets/ui-1.4/hover-light.png" width="262" alt="浅色悬停摘要，首行显示歌手和曲名，下方显示充至 80% 的预计时间、Wi-Fi 名称、输出音量和左右耳电量"> | <img src="docs/assets/ui-1.4/hover-dark.png" width="262" alt="深色悬停摘要，输出音量为 40%，左耳电量为 89%，右耳为 82%"> |

播放时，首行显示音柱、歌手和曲名。长文本横向滚动，暂停后整行收起。开启系统「减少动态效果」后，音柱静止，长文本换行。

图中的 **40%** 是输出音量。要看耳机还剩多少电，请看下方的「耳机」一行。允许蓝牙访问后，悬停即可刷新当前耳机电量，无需先打开总览。使用 Wi-Fi 且已授权定位时，摘要还会显示网络名称。

## 核心功能

### 电池与充电

- **离电使用**　在总览、电池详情或悬停摘要中查看预计续航。打开「电池」可查看电池健康、充电状态、系统报告的充电上限，并切换当前供电方式支持的能耗模式。
- **接上电源**　充至 100% 时采用 macOS 的时间估算。若手动设置了较低上限，例如 80%，Combo 会根据近期充电速度估算还要多久到达上限。至少需要 30 秒的读数，充电速度不稳或目标不明时只显示状态。
- **出门前充满**　接通电源且因手动上限暂停充电时，可选「立即充满电」。之后由 macOS 恢复上限。仅因「优化电池充电」而暂停时，此操作不可用。

### 网络与本机地址

同时连接 Wi-Fi 和网线时，先看总览里的「网络」，确认 Mac 默认使用哪条连接。若 IPv4 和 IPv6 使用不同接口，详情会显示「多条网络路径」，并分别列出接口和地址。

在「网络 → 本机地址」点按要复制的 IPv4 或 IPv6 地址。复制成功后，「已复制」提示会保留两秒。换网时即使 IP 地址相同，提示也会消失。查看和复制本机地址无需定位，也不会查询公网 IP。

允许定位后，可查看当前 Wi-Fi 名称、附近网络、信号和安全信息。选择网络或个人热点后，在系统设置中完成连接。

### 声音、AirPods 与媒体播放

- **切换输出**　点按总览中的设备名称，选择扬声器、耳机或显示器。拖动滑块调节音量，点按扬声器图标静音。用触控板滚动设备列表不会改变音量。
- **查看耳机电量**　将指针停在总览的电量圆环上查看百分比，或打开「声音」常显左右耳和充电盒电量。支持的 AirPods 还可切换通透、自适应和降噪模式，或开关对话感知。
- **控制播放**　在总览查看封面、曲名和播放来源，暂停、继续或切换曲目。点按曲名可打开提供该曲目的播放器。可用操作取决于播放器向 macOS 提供的信息和控制项。

## 快捷键与设置

打开「设置 → 通用 → 快捷键」，为「显示或隐藏总览」和「打开声音详情」分别录入组合键。两项默认留空。

<p align="center">
  <img src="docs/assets/ui-1.4/keys-zh.png" width="540" alt="通用设置中的两个全局快捷键录入按钮">
</p>

录入时按住 ⌘、⌥ 或 ⌃ 中的至少一个，再按普通键。按 `Esc` 取消。若发生冲突，原快捷键仍然保留。用快捷键打开面板后，再按一次即可收起。

点总览右上角的齿轮，在「通用」切换语言或设置登录时启动，在「外观」选择深浅模式、播放音柱和低电量百分比。若想腾出菜单栏空间，可在「系统设置 → 菜单栏」隐藏或恢复重复的系统图标。

## 系统要求与安装

**Combo 1.3.4（Build 107）** 需要 Apple Silicon 和 macOS 26 或更高版本。暂无 Intel 安装包，Intel 源码构建未经验证。

> [!IMPORTANT]
> Combo 使用 ad hoc 签名，未经 Apple 公证。请从 [GitHub Releases](https://github.com/fanglinwei/Combo/releases/latest) 下载 `-arm64.dmg` 安装包，核对同一版本发布说明中的 SHA-256。

1. 在「终端」输入 `shasum -a 256` 和一个空格，拖入 DMG，按回车。确认摘要一致后再安装。
2. 更新前先退出 Combo。打开 DMG，将 **Combo.app** 拖入「应用程序」，从那里启动。
3. 在「设置 → 关于 → 软件更新」检查更新或关闭自动检查。正式版默认每天检查一次，有更新时总览的齿轮上会出现小圆点。

<details>
<summary>macOS 提示无法打开应用</summary>

如果摘要不符或文件已损坏，请重新下载。若系统提示包含恶意软件或会损害电脑，请停止安装。

如果系统仅提示无法验证开发者，核对来源和摘要后，可按 [Apple 的指引](https://support.apple.com/zh-cn/102445) 前往「系统设置 → 隐私与安全性」，为 Combo 选择「仍要打开」。

仍无法启动时，可在终端检查签名，反馈问题时附上错误信息。

```sh
codesign --verify --deep --strict --verbose=2 "/Applications/Combo.app"
```

</details>

## 权限与隐私

按需授权即可。全局快捷键无需辅助功能权限。

| 权限 | 用途 |
| --- | --- |
| 定位 | 查看 Wi-Fi 名称和附近网络。首次在「网络」详情点「允许定位…」，曾拒绝则点「打开定位设置…」。Combo 不读取坐标。 |
| 蓝牙 | 在「声音」点「允许蓝牙…」，查看当前耳机电量或切换聆听模式。悬停不会请求权限。 |
| 本地网络 | 查找附近的 AirPlay 设备，在系统声音设置中连接。 |
| 管理员授权 | 修改当前供电方式的能耗模式。退出 Combo 后仍保留该设置。 |

设备状态和网络列表留在本机。Combo 不读取或保存 Wi-Fi 密码。播放信息来自 macOS 媒体会话，无需读取网页内容。检查更新时会连接 GitHub，Sparkle 的系统概况上报已关闭。

## 兼容性说明

部分功能依赖 macOS 私有接口，可用性随设备和系统版本而变。

- **耳机电量**　先确认耳机是当前输出。Combo 识别到耳机后，等待读数时显示「正在读取」，读数无效时显示「电量暂不可用」。左右耳和充电盒能否分开显示取决于型号。
- **声音与播放**　播放器需向 macOS 报告播放状态。若无法在 Mac 上调节音量，请使用设备按键或遥控器。仅广播 `_raop._tcp` 的 AirPlay 设备不会出现在列表中。
- **网络**　菜单栏图标表示连接方式，不能判断能否上网。
- **系统版本**　查看个人热点详情和高耗能应用列表需要 macOS 构建号 `26A428` 和受支持的设备。

## 从源码构建

安装含 macOS 26 或更新 SDK 的完整 Xcode。以下命令构建主分支。

```sh
git clone --branch main https://github.com/fanglinwei/Combo.git
cd Combo
./build.sh
```

也可打开 `Combo.xcodeproj`，选择 **Combo** 方案运行。Debug 构建停用更新检查。构建 Release 时运行 `COMBO_CONFIGURATION=Release ./build.sh`。若 Xcode 不在 `/Applications/Xcode.app`，请将 `COMBO_DEVELOPER_DIR` 指向它的 `Contents/Developer` 目录。

提交代码前运行 `./verify.sh`。后台测试不覆盖窗口交互、系统授权弹窗和真实设备控制，详见[测试说明](Tests/README.md)。修改用户文档时请同步更新中英文 README。

在 [GitHub Issues](https://github.com/fanglinwei/Combo/issues) 反馈问题时，请附复现步骤、Combo 版本、macOS 版本与构建号、设备型号及权限状态。先移除日志和截图中的敏感信息。

[开发文档](docs/README.md) · [1.3.0 界面设计稿](docs/design/liquid-glass/README.md) · [MIT 许可证](LICENSE)

感谢 [mediaremote-adapter](https://github.com/ungive/mediaremote-adapter) 提供媒体会话读取参考，也感谢 [Ampere](https://github.com/az-code-lab/ampere) 和 [OpenDente](https://github.com/killerk3emstar/OpenDente) 提供电池与充电功能参考。
