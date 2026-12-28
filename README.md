<p align="center">
  <img src="docs/design/liquid-glass/icons/combo-app-icon.png" width="112" alt="Combo app icon">
</p>

<h1 align="center">Combo</h1>

<p align="center">Check battery and network status, switch audio outputs, and control playback from your Mac’s menu bar.</p>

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
  <a href="#requirements-and-installation">Install</a> ·
  <a href="#getting-started">Getting started</a> ·
  <a href="#14-preview">1.4 preview</a> ·
  <a href="#build-from-source">Build from source</a>
</p>

<p align="center">
  <img src="docs/assets/combo-menu-bar-preview.gif" width="560" alt="Combo in the menu bar with a Mac battery ring, Wi-Fi in the center, and playback bars below">
</p>

## Getting started

Click the menu bar icon to open or close the overview. Click a row for details and press `Esc` to go back. Right-click or Control-click the icon to jump to a section, open Settings, or quit Combo.

| Icon | Meaning |
| --- | --- |
| Outer ring | Your Mac’s battery level. The ring turns green while charging and red below 20% when the battery isn’t charging. Macs without a built-in battery hide the ring and battery options. |
| Center | Network status or audio output. Adjust the volume to see a number. Change outputs or power sources to see the corresponding icon. |
| Bottom | Dots show volume. A mute symbol appears at zero volume or on mute. During playback, the bars follow a fixed rhythm. Combo doesn’t record audio. |

Open **Settings → Appearance → Icon Guide** to check your current icon or preview 51 states. [See the animated icon gallery](docs/product/icon-gallery.md).

- **Sound** Select speakers or headphones and drag the volume slider. Hover over a battery ring in the overview for a percentage, or open **Sound** to see battery levels for each earbud and the case. Compatible AirPods also offer noise control modes.
- **Playback** Pause, resume, skip tracks, or open the player from the overview. Your player determines which controls macOS offers.
- **Wi-Fi** Check nearby networks, signal strength, and security. Choose a network or Personal Hotspot, then finish connecting in System Settings.
- **Battery** Check battery health and charge limits or switch energy modes. If a manual limit pauses charging while plugged in, choose **Charge to Full Now**. macOS restores the limit later. This option can’t override a pause caused solely by Optimized Battery Charging.

Click the gear in the overview to change the language, login behavior, or appearance. To hide or restore duplicate system icons, open **System Settings → Menu Bar**.

## 1.4 preview

[Build the `feature/1.4` branch from source](#build-from-source) to try these features. The 1.3.4 download doesn’t include them.

**Hover summary** With the panel closed, hover over the icon for half a second. Move away or click to dismiss the summary. Keyboard focus stays in your current app.

| Light · Simplified Chinese | Dark · English |
| :---: | :---: |
| <img src="docs/assets/ui-1.4/hover-light.png" width="262" alt="Light hover summary with the artist and track above time to 80%, Wi-Fi name, output volume, and battery levels for each earbud"> | <img src="docs/assets/ui-1.4/hover-dark.png" width="262" alt="Dark hover summary showing 40% output volume, 89% battery for the left earbud and 82% for the right"> |

In these examples, **Output** shows volume and **Headphones** shows battery levels. With Bluetooth access, Combo refreshes the readings on hover. With Location access, you’ll see the name of the Wi-Fi network in use.

During playback, the first row shows animated bars, the artist, and the title. Long titles scroll. With Reduce Motion on, the bars stop and long titles wrap.

**Battery estimates** Check remaining runtime or charging time in the overview, Battery details, or the hover summary. Combo uses the macOS estimate for a full charge. For a lower manual limit such as 80%, it needs at least 30 seconds of readings to estimate the time to that limit. If the charging rate fluctuates too much or the target is unclear, you’ll see the charging status alone.

**Network and local addresses** Open **Network** (formerly **Wi-Fi**) to see your Mac’s default connection. If IPv4 and IPv6 use different interfaces, you can check each route. Click an address under **Local Addresses** to copy it. **Copied** disappears after two seconds or as soon as you switch networks. You can view and copy addresses without Location access or a public IP lookup.

**Global shortcuts** In **Settings → General → Keyboard Shortcuts**, assign separate shortcuts to the overview and Sound details. Press the same shortcut again to close the panel. Neither has a default key combination. Hold at least one of ⌘, ⌥, or ⌃ and press another key. Press `Esc` to cancel. A conflict leaves the previous shortcut in place.

## Requirements and installation

**Combo 1.3.4 (Build 107)** requires Apple Silicon and macOS 26 or later. There’s no Intel package. Source builds on Intel Macs remain untested.

> [!IMPORTANT]
> Combo uses an ad hoc signature. Apple hasn’t notarized the app. Download the file ending in `-arm64.dmg` from [GitHub Releases](https://github.com/fanglinwei/Combo/releases/latest) and check its SHA-256 digest against the matching release notes.

1. In Terminal, type `shasum -a 256` followed by a space. Drag the DMG into Terminal and press Return. Confirm that the digests match before installing.
2. Quit Combo if you’re upgrading. Open the DMG, drag **Combo.app** into **Applications**, and launch it from there.
3. Open **Settings → About → Software Updates** to check for updates or turn off automatic checks. Release builds check once a day by default. A dot on the gear in the overview means an update is available.

<details>
<summary>macOS won’t open Combo</summary>

Download a fresh copy if the digest differs or macOS reports a damaged file. Stop if macOS warns that the app contains malware or could harm your Mac.

If macOS warns only that it can’t verify the developer, confirm the source and digest first. Follow [Apple’s instructions](https://support.apple.com/en-us/102445) to find Combo in **System Settings → Privacy & Security** and choose **Open Anyway**.

If Combo still won’t open, check the signature in Terminal and include any errors in your issue report.

```sh
codesign --verify --deep --strict --verbose=2 "/Applications/Combo.app"
```

</details>

## Permissions and privacy

Grant access as you need each feature. Global shortcuts work without Accessibility access.

| Permission | Purpose |
| --- | --- |
| Location | View Wi-Fi names and nearby networks. In **Wi-Fi** (**Network** in 1.4), choose **Allow Location Access…** or **Open Location Settings…** if you declined before. Combo doesn’t read your coordinates. |
| Bluetooth | Choose **Allow Bluetooth…** in **Sound** to check headphone batteries or switch listening modes. Hovering won’t prompt for access. |
| Local Network | Discover nearby AirPlay devices. Connect in macOS Sound settings. |
| Administrator authorization | Change the energy mode for the current power source. The setting persists after you quit Combo. |

Device status and network lists stay on your Mac. Combo doesn’t read or store Wi-Fi passwords. Playback details come from macOS media sessions without access to web pages. Combo contacts GitHub for updates. Sparkle system profiling stays off.

## Compatibility

Some features rely on private macOS interfaces. Support varies by device and macOS build.

- **Headphone batteries** Select your headphones as the current output. Once Combo 1.4 recognizes them, you’ll see **Reading…** while it waits for data or **Battery Unavailable** if it can’t get a valid reading. Separate earbud and case readings depend on the model.
- **Sound and playback** Your player must report playback to macOS. If your Mac can’t adjust the volume, use the device’s buttons or remote. AirPlay devices that advertise only `_raop._tcp` won’t appear in the list.
- **Network** The icon shows the connection type. It can’t confirm internet access.
- **macOS build** Personal Hotspot details and the High Energy Use list require build `26A428` and compatible hardware.

## Build from source

Install Xcode with the macOS 26 SDK or later. To build the 1.4 preview, run these commands.

```sh
git clone --branch feature/1.4 https://github.com/fanglinwei/Combo.git
cd Combo
./build.sh
```

You can also open `Combo.xcodeproj` and run the **Combo** scheme. Debug builds skip update checks. For a release build, run `COMBO_CONFIGURATION=Release ./build.sh`. If you installed Xcode outside `/Applications/Xcode.app`, set `COMBO_DEVELOPER_DIR` to its `Contents/Developer` directory.

Run `./verify.sh` before submitting code. Window interactions, permission prompts, and hardware controls need manual checks. See the [testing guide](Tests/README.md). Keep both README languages in sync.

To [report an issue](https://github.com/fanglinwei/Combo/issues), include steps to reproduce it, your Combo version, macOS version and build, device models, and permission settings. Remove sensitive information from logs and screenshots.

[Developer docs](docs/README.md) · [1.3.0 design mockups](docs/design/liquid-glass/README.md) · [MIT license](LICENSE)

Thanks to [mediaremote-adapter](https://github.com/ungive/mediaremote-adapter) for the media session reference, and to [Ampere](https://github.com/az-code-lab/ampere) and [OpenDente](https://github.com/killerk3emstar/OpenDente) for the battery and charging references.
