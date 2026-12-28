<p align="center">
  <img src="docs/design/liquid-glass/icons/combo-app-icon.png" width="112" alt="Combo 应用图标">
</p>

<h1 align="center">Combo</h1>

<p align="center">在 Mac 菜单栏查看电量和网络，切换音频输出、调节音量或切歌。</p>

<p align="center">
  <a href="https://github.com/fanglinwei/Combo/releases"><img src="https://img.shields.io/badge/version-1.3.4-007EC6?style=flat-square" alt="Combo 1.3.4"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-007EC6?style=flat-square" alt="MIT 开源协议"></a>
  <a href="#系统要求与安装"><img src="https://img.shields.io/badge/platform-macOS%2026%2B-999999?style=flat-square&amp;logo=apple&amp;logoColor=white" alt="macOS 26 或更新版本"></a>
</p>

<p align="center">
  <a href="README.md">English</a> · 简体中文
</p>

<p align="center">
  <a href="https://github.com/fanglinwei/Combo/releases/latest">下载正式版</a> ·
  <a href="#核心功能">核心功能</a> ·
  <a href="#悬停摘要">悬停摘要</a> ·
  <a href="#系统要求与安装">安装说明</a>
</p>

<p align="center">
  <img src="docs/assets/combo-menu-bar-preview.gif" width="560" alt="Combo 菜单栏图标，外圈显示 Mac 电量，中央显示 Wi-Fi，底部是播放音柱">
</p>

**外圈**显示 Mac 电量，充电时变绿，未充电且电量低于 20% 时变红。**中央**显示网络或音频输出设备，调节音量时短暂显示音量数字。**底部**用圆点表示音量，播放时变为音柱，静音时显示静音符号。

## 核心功能

点按 Combo 图标打开总览，点按「电池」「网络」或当前声音输出设备查看详情。按 `Esc` 返回总览。也可以在「设置 → 通用 → 快捷键」为总览和声音详情分别设置全局快捷键。

| 总览 · 播放与设备 | 网络详情 · 本机地址 |
| :---: | :---: |
| <img src="docs/assets/ui-1.4/panel-zh.png" width="328" alt="深色总览显示播放控制、76% 电量、预计续航、Wi-Fi 名称和 AirPods Pro 音量"> | <img src="docs/assets/ui-1.4/network-zh.png" width="328" alt="浅色网络详情分别列出 IPv4 和 IPv6 所用的接口、地址及复制按钮"> |

以上为示例数据。左图显示 Mac 还可使用约 4 小时 32 分钟，右图显示 IPv4 和 IPv6 分别使用的网络接口。

### 电池与充电

查看剩余电量、预计续航和电池健康，按需切换能耗模式。接上电源后，可以看到预计充满时间。如果把充电上限设为 80%，Combo 会根据近期充电速度估算还要多久能充到 80%。读数不足时只显示充电状态。

接通电源且因手动上限暂停充电时，可选择「立即充满电」。之后由 macOS 恢复上限。

### 网络与本机地址

同时连接 Wi-Fi 和网线时，在总览查看 Mac 默认使用的连接。打开「网络」即可复制本机 IPv4 或 IPv6 地址，无需定位权限。允许定位后，还可以查看 Wi-Fi 名称、附近网络、信号强度和安全信息。

### 声音与媒体播放

在扬声器、耳机和显示器之间切换，拖动滑块调节音量。允许蓝牙访问后，可查看支持的耳机左右耳和充电盒电量。部分 AirPods 还可切换降噪、通透和自适应模式，或开关对话感知。

播放音乐时，总览显示封面、歌手和曲名。可以暂停、继续、切歌，或点按曲名返回播放器。可用操作取决于播放器支持。

## 悬停摘要

收起面板，将指针停在菜单栏图标上约半秒，就能查看正在播放的曲目、电池、网络和声音状态。移开指针即可收起摘要，键盘焦点仍留在当前应用。

| 浅色 · 简体中文 | 深色 · 英文 |
| :---: | :---: |
| <img src="docs/assets/ui-1.4/hover-light.png" width="262" alt="浅色悬停摘要，首行显示歌手和曲名，下方显示充至 80% 的预计时间、Wi-Fi 名称、输出音量和左右耳电量"> | <img src="docs/assets/ui-1.4/hover-dark.png" width="262" alt="深色悬停摘要，输出音量为 40%，左耳电量为 89%，右耳为 82%"> |

图中的 **40%** 是输出音量，下一行是左右耳电量。播放时音柱按固定节奏跳动，长曲名横向滚动。开启系统「减少动态效果」后，音柱静止，长曲名换行。Combo 不录音。

## 系统要求与安装

**Combo 1.3.4（Build 107）** 适用于 Apple Silicon Mac，需要 macOS 26 或更高版本。

> Combo 使用 ad hoc 签名，未经 Apple 公证。请从 [GitHub Releases](https://github.com/fanglinwei/Combo/releases/latest) 下载 `-arm64.dmg` 安装包，用 `shasum -a 256` 核对发布说明中的 SHA-256。

升级前先退出 Combo。打开 DMG，将 **Combo.app** 拖入「应用程序」，按镜像内的指南完成首次启动。已有用户也可在「设置 → 关于 → 软件更新」检查更新。

[反馈问题](https://github.com/fanglinwei/Combo/issues) · [开发文档](docs/README.md) · [MIT 许可证](LICENSE)
