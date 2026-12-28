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
  <a href="#14-开发版">1.4 预览</a> ·
  <a href="#从源码构建">从源码构建</a>
</p>

<p align="center">
  <img src="docs/assets/combo-menu-bar-preview.gif" width="560" alt="Combo 菜单栏图标，外圈显示 Mac 电量，中央显示 Wi-Fi，底部是播放音柱">
</p>

## 快速开始

点按菜单栏图标打开或收起总览。点一行查看详情，按 `Esc` 返回。右键点按图标（或按住 `Control` 点按），可打开详情、设置或退出 Combo。

| 菜单栏图标 | 含义 |
| --- | --- |
| 外圈 | Mac 电量。充电时为绿色，未充电且电量低于 20% 时为红色。没有内置电池的 Mac 会隐藏外圈和电池选项。 |
| 中央 | 网络状态或输出设备。调节音量时短暂显示音量数字，插拔电源或切换输出时显示对应图标。 |
| 底部 | 圆点表示音量，静音或音量为零时显示静音符号。播放时音柱按固定节奏跳动，Combo 不录音。 |

在「设置 → 外观 → 图标含义」查看当前图标，或浏览 51 种状态。[查看图标动图](docs/product/icon-gallery.md)

- **声音**　选择扬声器或耳机，拖动滑块调节音量。将指针停在总览的耳机电量圆环上查看百分比，或打开「声音」查看左右耳和充电盒电量。部分 AirPods 支持切换降噪模式。
- **播放**　在总览暂停、继续、切歌或打开播放器。可用操作取决于播放器向 macOS 提供的控制项。
- **Wi-Fi**　查看附近网络、信号和安全信息。选择 Wi-Fi 或个人热点后，在系统设置中完成连接。
- **电池**　查看电池健康、充电上限或切换能耗模式。接通电源且因手动上限暂停充电时，可选「立即充满电」。之后由 macOS 恢复上限。此操作不适用于仅因「优化电池充电」而暂停的情况。

点总览右上角的齿轮设置语言、登录时启动和外观。要隐藏或恢复重复的系统图标，打开「系统设置 → 菜单栏」。

## 1.4 开发版

要体验以下功能，请[从源码构建 1.4 开发版](#从源码构建)。正式版 1.3.4 尚未包含这些改进。

**悬停摘要**　收起面板，将指针停在图标上约半秒。移开指针或点按图标即可收起摘要，键盘焦点留在当前应用。

| 浅色 · 简体中文 | 深色 · 英文 |
| :---: | :---: |
| <img src="docs/assets/ui-1.4/hover-light.png" width="262" alt="浅色悬停摘要，首行显示歌手和曲名，下方显示充至 80% 的预计时间、Wi-Fi 名称、输出音量和左右耳电量"> | <img src="docs/assets/ui-1.4/hover-dark.png" width="262" alt="深色悬停摘要，输出音量为 40%，左耳电量为 89%，右耳为 82%"> |

图中为示例数据。「输出」显示音量，「耳机」显示电量。允许蓝牙访问后，悬停即可刷新耳机电量。使用 Wi-Fi 且已授权定位时，摘要会显示网络名称。

播放时首行显示音柱、歌手和曲名，长文本横向滚动。开启「减少动态效果」后，音柱静止，长文本换行。

**续航与充电时间**　总览、电池详情和悬停摘要都能查看预计续航或充电时间。充至 100% 时采用 macOS 的估算。如果把充电上限设为 80%，Combo 会根据至少 30 秒的充电数据估算还要多久能充到 80%。充电速度不稳或目标不明时，仅显示充电状态。

**网络与本机地址**　「Wi-Fi」改为「网络」，显示 Mac 默认使用的连接。若 IPv4 和 IPv6 使用不同接口，可在详情中分别查看。点按「本机地址」下的地址即可复制。「已复制」提示持续两秒，换网后立即消失。查看和复制本机地址无需定位，也不会查询公网 IP。

**全局快捷键**　在「设置 → 通用 → 快捷键」为总览和声音详情分别设置组合键，默认留空。录入时按住 ⌘、⌥ 或 ⌃ 中的至少一个，再按普通键。按 `Esc` 取消，组合键冲突时保留原设置。用快捷键打开面板后，再按一次即可收起。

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
| 定位 | 查看 Wi-Fi 名称和附近网络。首次在 Wi-Fi 详情（1.4 为「网络」）点「允许定位…」，曾拒绝则点「打开定位设置…」。Combo 不读取坐标。 |
| 蓝牙 | 在「声音」点「允许蓝牙…」，查看当前耳机电量或切换聆听模式。悬停不会请求权限。 |
| 本地网络 | 查找附近的 AirPlay 设备，在系统声音设置中连接。 |
| 管理员授权 | 修改当前供电方式的能耗模式。退出 Combo 后仍保留该设置。 |

设备状态和网络列表留在本机。Combo 不读取或保存 Wi-Fi 密码。播放信息来自 macOS 媒体会话，无需读取网页内容。检查更新时会连接 GitHub，Sparkle 的系统概况上报已关闭。

## 兼容性说明

部分功能依赖 macOS 私有接口，可用性随设备和系统版本而变。

- **耳机电量**　先确认耳机是当前输出。1.4 识别到耳机后，等待读数时显示「正在读取」，读数无效时显示「电量暂不可用」。左右耳和充电盒能否分开显示取决于型号。
- **声音与播放**　播放器需向 macOS 报告播放状态。若无法在 Mac 上调节音量，请使用设备按键或遥控器。仅广播 `_raop._tcp` 的 AirPlay 设备不会出现在列表中。
- **网络**　菜单栏图标表示连接方式，不能判断能否上网。
- **系统版本**　查看个人热点详情和高耗能应用列表需要 macOS 构建号 `26A428` 和受支持的设备。

## 从源码构建

安装含 macOS 26 或更新 SDK 的完整 Xcode。以下命令构建 1.4 开发版。

```sh
git clone --branch feature/1.4 https://github.com/fanglinwei/Combo.git
cd Combo
./build.sh
```

也可打开 `Combo.xcodeproj`，选择 **Combo** 方案运行。Debug 构建停用更新检查。构建 Release 时运行 `COMBO_CONFIGURATION=Release ./build.sh`。若 Xcode 不在 `/Applications/Xcode.app`，请将 `COMBO_DEVELOPER_DIR` 指向它的 `Contents/Developer` 目录。

提交代码前运行 `./verify.sh`。后台测试不覆盖窗口交互、系统授权弹窗和真实设备控制，详见[测试说明](Tests/README.md)。修改用户文档时请同步更新中英文 README。

在 [GitHub Issues](https://github.com/fanglinwei/Combo/issues) 反馈问题时，请附复现步骤、Combo 版本、macOS 版本与构建号、设备型号及权限状态。先移除日志和截图中的敏感信息。

[开发文档](docs/README.md) · [1.3.0 界面设计稿](docs/design/liquid-glass/README.md) · [MIT 许可证](LICENSE)

感谢 [mediaremote-adapter](https://github.com/ungive/mediaremote-adapter) 提供媒体会话读取参考，也感谢 [Ampere](https://github.com/az-code-lab/ampere) 和 [OpenDente](https://github.com/killerk3emstar/OpenDente) 提供电池与充电功能参考。
