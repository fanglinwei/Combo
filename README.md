<p align="center">
  <img src="docs/design/liquid-glass/icons/combo-app-icon.png" width="112" alt="Combo app icon">
</p>

<h1 align="center">Combo</h1>

<p align="center">Check battery and network status, switch audio outputs, and control playback from your Mac’s menu bar.</p>

<p align="center">
  <a href="https://github.com/fanglinwei/Combo/releases"><img src="https://img.shields.io/badge/version-1.3.4-007EC6?style=flat-square" alt="Combo 1.3.4"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-007EC6?style=flat-square" alt="MIT License"></a>
  <a href="#requirements-and-installation"><img src="https://img.shields.io/badge/platform-macOS%2026%2B-999999?style=flat-square&amp;logo=apple&amp;logoColor=white" alt="macOS 26 or later"></a>
</p>

<p align="center">
  English · <a href="README.zh-CN.md">简体中文</a>
</p>

<p align="center">
  <a href="https://github.com/fanglinwei/Combo/releases/latest">Download</a> ·
  <a href="#core-features">Core features</a> ·
  <a href="#hover-summary">Hover summary</a> ·
  <a href="#requirements-and-installation">Install</a>
</p>

<p align="center">
  <img src="docs/assets/combo-menu-bar-preview.gif" width="560" alt="Combo in the menu bar with a Mac battery ring, Wi-Fi in the center, and playback bars below">
</p>

The **outer ring** shows your Mac’s battery level. It turns green while charging and red below 20% when the battery isn’t charging. The **center** shows the network or audio output, then the volume as you adjust it. At the **bottom**, volume dots give way to playback bars or a mute symbol.

## Core features

Click the Combo icon to open the overview. Select **Battery**, **Network**, or the current audio output for details. Press `Esc` to go back. In **Settings → General → Keyboard Shortcuts**, you can assign separate global shortcuts to the overview and Sound details.

| Overview · Playback and devices | Network · Local addresses |
| :---: | :---: |
| <img src="docs/assets/ui-1.4/panel-en.png" width="328" alt="Dark overview showing playback controls, 76% battery, estimated runtime, Wi-Fi name, and AirPods Pro volume"> | <img src="docs/assets/ui-1.4/network-en.png" width="328" alt="Light Network panel with separate IPv4 and IPv6 interfaces, addresses, and copy buttons"> |

These examples use sample data. The overview on the left shows 4 hours and 32 minutes of battery life remaining. The Network panel on the right shows which interface each IP version uses.

### Battery and charging

Check charge level, remaining runtime, and battery health, or switch energy modes. Plug in to see the estimated time to full. If you set a charge limit such as 80%, Combo uses recent charging rates to estimate the time to that limit. Until it has enough readings, you’ll see the charging status alone.

If a manual limit pauses charging while plugged in, choose **Charge to Full Now**. macOS restores the limit later.

### Network and local addresses

If you use Wi-Fi and Ethernet together, check the overview for your Mac’s default connection. Open **Network** to copy a local IPv4 or IPv6 address without Location access. Grant access to see your Wi-Fi name, nearby networks, signal strength, and security details.

### Sound and playback

Switch between speakers, headphones, and displays. Drag the slider to adjust volume. Grant Bluetooth access to check battery levels for each earbud and the case on supported models. Compatible AirPods also offer Noise Cancellation, Transparency, Adaptive Audio, and Conversation Awareness.

During playback, the overview shows artwork, artist, and title. Pause, resume, skip tracks, or click the title to open the player. Available controls depend on the player.

## Hover summary

With the panel closed, hover over the menu bar icon for half a second to check the current track, battery, network, and audio output. Move away to dismiss the summary. Keyboard focus stays in your current app.

| Light · Simplified Chinese | Dark · English |
| :---: | :---: |
| <img src="docs/assets/ui-1.4/hover-light.png" width="262" alt="Light hover summary with the artist and track above time to 80%, Wi-Fi name, output volume, and battery levels for each earbud"> | <img src="docs/assets/ui-1.4/hover-dark.png" width="262" alt="Dark hover summary showing 40% output volume, 89% battery for the left earbud and 82% for the right"> |

The **40%** next to **Output** is the volume. Check the row below for earbud batteries. During playback, the bars follow a fixed rhythm and long titles scroll. With Reduce Motion on, the bars stay still and long titles wrap. Combo doesn’t record audio.

## Requirements and installation

**Combo 1.3.4 (Build 107)** requires an Apple Silicon Mac running macOS 26 or later.

> Combo uses an ad hoc signature. Apple hasn’t notarized the app. Download the file ending in `-arm64.dmg` from [GitHub Releases](https://github.com/fanglinwei/Combo/releases/latest). Use `shasum -a 256` to check its SHA-256 digest against the release notes.

Quit Combo if you’re upgrading. Open the DMG, drag **Combo.app** into **Applications**, and follow the guide in the disk image for first launch. You can also check for updates in **Settings → About → Software Updates**.

[Report an issue](https://github.com/fanglinwei/Combo/issues) · [Developer docs](docs/README.md) · [MIT license](LICENSE)
