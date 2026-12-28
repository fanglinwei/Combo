<p align="center">
  <img src="docs/design/liquid-glass/icons/combo-app-icon.png" width="112" alt="Combo app icon">
</p>

<h1 align="center">Combo</h1>

<p align="center"><strong>Battery, network, and sound. One menu bar icon.</strong></p>

<p align="center">
  <a href="https://github.com/fanglinwei/Combo/releases"><img src="https://img.shields.io/badge/version-1.3.4-007EC6?style=flat-square" alt="Combo 1.3.4"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-007EC6?style=flat-square" alt="MIT License"></a>
  <a href="#requirements-and-installation"><img src="https://img.shields.io/badge/platform-macOS%2026%2B-999999?style=flat-square&amp;logo=apple&amp;logoColor=white" alt="macOS 26 or later"></a>
  <a href="#build-from-source"><img src="https://img.shields.io/badge/built%20with-Swift-F05138?style=flat-square&amp;logo=swift&amp;logoColor=white" alt="Built with Swift"></a>
</p>

<p align="center">
  English · <a href="README.zh-CN.md">简体中文</a>
</p>

<p align="center">
  <a href="https://github.com/fanglinwei/Combo/releases/latest">Download</a> ·
  <a href="#14-preview">New in 1.4</a> ·
  <a href="#getting-started">Getting started</a> ·
  <a href="#compatibility">Compatibility</a> ·
  <a href="#build-from-source">Build from source</a> ·
  <a href="https://github.com/fanglinwei/Combo/issues">Report an issue</a>
</p>

Combo is a native macOS menu bar app. Check your Mac’s battery and network at a glance, then click to switch from speakers to AirPods, see how much charge each earbud has left, or skip a track without leaving your current app.

**Apple Silicon · macOS 26 or later** · [Installation and updates](#requirements-and-installation)

## 1.4 preview

[Build from source](#build-from-source) to try these features. The current **1.3.4** release doesn’t include them yet.

With the panel closed, rest the pointer on the Combo icon for about half a second to see the **hover summary**. It leaves keyboard focus in your current app and disappears when you move the pointer away or click the icon.

| Light · Reading headphone batteries | Dark · Left and right battery levels |
| :---: | :---: |
| <img src="docs/assets/ui-1.4/hover-light.png" width="262" alt="Light hover summary with the artist and track above time to 80%, Wi-Fi name, output volume, and a pending headphone reading"> | <img src="docs/assets/ui-1.4/hover-dark.png" width="262" alt="Dark hover summary showing 40% output volume, 89% battery for the left earbud and 82% for the right"> |

These screenshots use sample data. **Output** shows volume, while **Headphones** shows battery levels. Once you allow Bluetooth access, hovering refreshes the current headphones’ readings without opening the overview first.

- **Now playing** — Animated bars, the artist, and the track title appear at the top of the summary. Long names scroll horizontally. Pausing hides the row.
- **Battery estimates** — Check remaining runtime or time to full in the overview, Battery details, or the hover summary. If you set a manual charge limit such as 80%, Combo estimates how long it will take to reach it.
- **Local addresses** — Open **Network → Local Addresses** and click an IPv4 or IPv6 address to copy it. **Copied** disappears after two seconds or as soon as you switch networks, even if the address stays the same.
- **Global shortcuts** — In **Settings → General → Keyboard Shortcuts**, assign keys to **Show or Hide Overview** and **Open Sound Details**. Press the same shortcut again to close that panel.

## Reading the menu bar icon

<p align="center">
  <img src="docs/assets/combo-menu-bar-preview.gif" width="560" alt="Combo in the menu bar with a Mac battery ring, Wi-Fi in the center, and playback bars below">
</p>

- The **outer ring** shows your Mac’s battery level. It turns green while charging and red below 20% when the battery isn’t charging. On Macs without a built-in battery, Combo hides the ring, battery controls, and related settings.
- The **center** usually shows the network status or the current audio output. It briefly shows the volume as a number when you adjust it, or an icon when you switch outputs or change power sources.
- The **bottom** shows volume dots, a mute symbol, or playback bars. The bars follow a fixed animation loop. Combo doesn’t record audio.

| Charging while playing | Listening with AirPods | Adjusting AirPods volume |
| :---: | :---: | :---: |
| <img src="docs/assets/states/charging.gif" width="120" alt="A green battery arc, charging indicator, and playback bars"> | <img src="docs/assets/states/airpods.gif" width="120" alt="The AirPods symbol in the center with playback bars following a fixed animation loop below"> | <img src="docs/assets/states/adjusting.gif" width="120" alt="A temporary volume number returns to the AirPods symbol"> |

Open **Settings → Appearance → Icon Guide** to see what each part of your current icon means. You can preview 51 states without changing your menu bar or system settings.

[Static preview](docs/assets/combo-menu-bar-preview.png) · [Icon gallery](docs/product/icon-gallery.md)

## Getting started

On first launch, click **Get Started** or press Return to finish the welcome guide. You can revisit it in **Settings → About → Getting started**.

| Action | How |
| --- | --- |
| Open or close the overview | Click the Combo icon in the menu bar. Click again to close it. |
| See details | Click **Battery**, **Network**, or **Sound** in the overview. Press `Esc` to go back. |
| Jump straight to a section | Right-click or Control-click the icon to open a detail page, go to Settings, or quit Combo. |
| Read the status summary | Close the panel and hover over the menu bar icon for about half a second. When you’re using Wi-Fi and Location access is enabled, the summary shows the network name. |
| Record a shortcut | Choose an action in **Settings → General → Keyboard Shortcuts**. Both shortcuts start unassigned. Hold at least one of ⌘, ⌥, or ⌃ and press another key. Press `Esc` to cancel. If the combination conflicts with another shortcut, Combo keeps your previous one. |
| Check headphone batteries | Hover over a battery ring in the overview to see its percentage. Open **Sound** to keep all percentages visible. |
| Change preferences | Click the gear in the upper right. In **General**, choose English or Simplified Chinese and set whether Combo opens at login. In **Appearance**, choose a theme and customize playback bars and the low battery percentage. |

Closing Settings leaves Combo running in the menu bar. To free up space, follow **Settings → About → System Icon Hiding Instructions** to hide duplicate macOS icons manually.

## Features

- **Media playback** — See the track, artwork, and source app. Pause, resume, skip tracks, or open the player. Available controls depend on what the player shares with macOS.
- **Sound and AirPods** — Switch outputs, adjust volume, or mute audio. Scroll the device list with your trackpad and drag the slider to change volume. Supported earbuds report separate battery levels for each earbud and the case. On compatible AirPods, you can also switch noise control modes.
- **Network** — See whether your Mac uses Wi-Fi or a wired connection by default. If IPv4 and IPv6 use different interfaces, Combo shows **Multiple Network Routes**. Open Network to see each route. You can view and copy local addresses without granting Location access. Combo doesn’t look up your public IP. Grant Location access to see Wi-Fi names, nearby networks, signal strength, and security details. Select a network or Personal Hotspot to finish connecting in System Settings.
- **Battery** — Check charging status, battery health, and the charge limit when available. Switch between supported energy modes. If a manual limit has paused charging while plugged in, choose **Charge to Full Now**. macOS restores the limit later.

### Interface preview

| Overview · dark | Settings · light |
| :---: | :---: |
| <img src="docs/assets/ui-1.3.0/panel.jpg" width="352" alt="1.3.0 overview design showing media, battery, Wi-Fi, AirPods battery and volume"> | <img src="docs/assets/ui-1.3.0/settings.jpg" width="420" alt="1.3.0 light settings design with a toolbar, appearance options and an icon preview"> |

These design mockups use sample data and Chinese labels from version 1.3.0. The current app has updated icons, headphone battery displays, and settings.

[Design notes and detail views](docs/design/liquid-glass/README.md) · [Interactive mockup](https://fanglinwei.github.io/Combo/design/liquid-glass/) · [Icon design](docs/design/liquid-glass/icons/README.md)

## Requirements and installation

The **Combo 1.3.4 (Build 107)** DMG requires **Apple Silicon (arm64)** and **macOS 26 or later**. There’s no Intel package, and source builds on Intel Macs are unverified.

> [!IMPORTANT]
> Combo is ad-hoc signed and has not been notarized by Apple. Download it from this repository’s [GitHub Releases](https://github.com/fanglinwei/Combo/releases) and check the SHA-256 digest in the matching release notes.

### Manual installation

1. On the [latest release page](https://github.com/fanglinwei/Combo/releases/latest), download the file ending in `-arm64.dmg` under **Assets**. Quit Combo first if you’re replacing an existing copy.
2. Open the DMG and drag **Combo.app** into **Applications**. The disk image includes an installation guide.
3. Open Combo from **Applications**. The welcome guide shows you where to find the icon in the menu bar.

<details>
<summary>How do I verify the download or handle a warning on first launch?</summary>

In Terminal, type `shasum -a 256` followed by a space. Drag the downloaded DMG into the Terminal window and press Return. Compare the entire digest with the SHA-256 value in the release notes for that version.

- If the digest differs or macOS says the file is damaged, stop and download a fresh copy. If macOS reports malware or warns that the app will damage your computer, do not open it.
- If macOS only says it can’t verify the developer, confirm the source and digest first. Then follow [Apple’s instructions](https://support.apple.com/en-us/102445) to find Combo in **System Settings → Privacy & Security** and choose **Open Anyway**.
- If Combo still won’t open, run this read-only signature check and include any errors in a [GitHub issue](https://github.com/fanglinwei/Combo/issues).

```sh
codesign --verify --deep --strict --verbose=2 "/Applications/Combo.app"
```

</details>

### In-app updates

Open **Settings → About → Software Updates** and click **Check for Updates…**. Release builds check daily by default. A dot on the gear in the overview indicates that an update is available. You can turn off automatic checks in the same section. Combo asks for confirmation before downloading, installing, and restarting.

## Permissions and privacy

Combo requests access as you use each feature. You can skip a request and grant access later.

| Permission | What Combo uses it for |
| --- | --- |
| Location | macOS requires this to show Wi-Fi names and scan nearby networks. Combo doesn’t read your coordinates. |
| Bluetooth | Identify connected audio devices, read supported headphone batteries, and change listening modes. |
| Local Network | Discover nearby AirPlay devices. Connect to them in macOS Sound settings. |
| Administrator authorization | Change the energy mode for the current power source. The mode stays in effect after you quit Combo. |

Combo doesn’t upload device status or network lists, read or store Wi-Fi passwords, or require Accessibility access. It gets media information from macOS media sessions without reading web pages. Update checks contact GitHub for release information. Sparkle’s system profiling is disabled.

## Compatibility

Media playback, AirPods controls, AirPlay route details, Personal Hotspot, and some battery features use private macOS interfaces that can change with system updates. Availability depends on your hardware and macOS build.

| Feature | Requirements and limits |
| --- | --- |
| Network icon | Shows how your Mac is connected. Check the Wi-Fi list for signal strength. The icon can’t tell you whether the internet is reachable. |
| Personal Hotspot details | Available only on macOS build `26A428`. You can still open Wi-Fi settings on other builds. |
| High Energy Use | Requires Apple Silicon, macOS build `26A428`, and a supported system configuration. The list uses recent macOS energy reports and doesn’t measure live wattage. |
| Charge limits | **Charge to Full Now** temporarily overrides a manual limit. It can’t edit the limit permanently or override a pause caused solely by Optimized Battery Charging. |
| AirPods | Listening modes vary by model and macOS version. The private interfaces were tested on build `26A428`. Manage Spatial Audio in System Settings. |
| AirPlay | Combo discovers devices advertising `_airplay._tcp`. Devices advertising only `_raop._tcp`, including some AirPlay 1 devices, won’t appear. |
| Volume | If macOS can’t adjust the current output, use the device’s own controls or remote. |

For implementation details in Chinese, see [Battery controls](docs/engineering/battery.md), [Sound and AirPods](docs/engineering/audio.md#airpods), [AirPlay](docs/engineering/audio.md#airplay), [Personal Hotspot](docs/engineering/network.md#hotspot), and the [developer documentation index](docs/README.md).

## Troubleshooting

**Why is the Wi-Fi name missing?**

Turn on Wi-Fi and open **Network** in Combo. Choose **Allow Location Access…** the first time. If you previously declined, choose **Open Location Settings…** and enable access for Combo. When you return, Combo scans for nearby networks automatically.

**Why are headphone battery levels missing even with Bluetooth access?**

Make sure the headphones are the current audio output. Once Combo recognizes them, the **Headphones** row stays visible and shows **Reading…** while waiting for a reading. If the device can’t provide one, it shows **Battery Unavailable**. Separate readings for each earbud and the case depend on device support. To grant access for the first time, open **Sound** and click **Allow Bluetooth…**. Hovering never triggers a permission prompt.

**Why does the summary only say “Charging” when I plug in?**

When charging to 100%, Combo uses the time to full reported by macOS. For a lower manual limit, it estimates the time to that limit from the charging rate over the last three minutes. It needs at least 30 seconds of readings. If the rate fluctuates too much or the target is unclear, Combo shows only the charging status.

**Why is my player missing, or why aren’t the bars moving?**

The player needs to report playback to macOS. Muting audio or setting volume to zero shows a mute symbol at the bottom of the menu bar icon. Turning off the icon’s playback animation shows volume dots when sound is on. With Reduce Motion enabled in macOS, the bars stay still and long titles wrap in the hover summary.

**How do I bring back hidden system icons?**

Open **System Settings → Menu Bar** and reselect the icons you want. Quitting Combo leaves your choices in place.

## Build from source

### Development environment

Use a full Xcode installation with the macOS 26 SDK or later. The project uses Swift, SwiftUI, AppKit, and bundled Objective-C/C helpers. Swift Package Manager provides Sparkle 2.10.0 for software updates.

```sh
git clone --branch feature/1.4 https://github.com/fanglinwei/Combo.git
cd Combo
open Combo.xcodeproj
```

Select the **Combo** scheme in Xcode and run it on your Mac. Debug builds disable software update checks.

### Command-line builds

Run these commands from the repository root.

```sh
# Debug
./build.sh

# Release
COMBO_CONFIGURATION=Release ./build.sh
```

The script builds for your Mac’s architecture and defaults to `/Applications/Xcode.app/Contents/Developer`. If Xcode is installed elsewhere, set `COMBO_DEVELOPER_DIR` to its `Contents/Developer` directory.

Build products are in Xcode's DerivedData under `Build/Products/Debug` or `Build/Products/Release`. Use **Product → Show Build Folder in Finder** in Xcode to locate them.

### Verification

```sh
./verify.sh
```

This script builds Debug and runs the background test plan for state, localization, icons, network, battery, media, and helpers, followed by code-signature and brand-resource verification. It does not launch the app or cover window, focus, and visual interactions. Real device connections, hardware-specific controls, and system permission dialogs also need manual validation.

## Feedback and contributions

Use [GitHub Issues](https://github.com/fanglinwei/Combo/issues) to report a problem or propose a focused improvement. For device-related issues, include the macOS version and build, Mac model and chip, Combo version, affected device, permissions involved, and reproduction steps. Remove network passwords and other sensitive information from logs or screenshots.

For code changes, keep the scope focused, run `./verify.sh`, and describe the behavior you tested on real hardware. Update both README languages when changing user-facing documentation.

## Acknowledgments

These projects helped us understand how macOS handles media and charging.

- [mediaremote-adapter](https://github.com/ungive/mediaremote-adapter) — reference for reading macOS media sessions.
- [Ampere](https://github.com/az-code-lab/ampere) and [OpenDente](https://github.com/killerk3emstar/OpenDente) — references for native battery and charging behavior.

## License

Combo is available under the [MIT License](LICENSE).
