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
  <a href="#core-features">Core features</a> ·
  <a href="#hover-summary">Hover summary</a> ·
  <a href="#build-from-source">Build from source</a>
</p>

<p align="center">
  <img src="docs/assets/combo-menu-bar-preview.gif" width="560" alt="Combo in the menu bar with a Mac battery ring, Wi-Fi in the center, and playback bars below">
</p>

## Getting started

Combo brings battery, network, and sound controls together in one menu bar icon. Hover to check how long your Mac can run on battery without leaving your document. Before a call, open the overview to switch to AirPods and adjust the volume.

| Overview · Playback and devices | Network · Local addresses |
| :---: | :---: |
| <img src="docs/assets/ui-1.4/panel-en.png" width="328" alt="Dark overview showing playback controls, 76% battery, estimated runtime, Wi-Fi name, and AirPods Pro volume"> | <img src="docs/assets/ui-1.4/network-en.png" width="328" alt="Light Network panel with separate IPv4 and IPv6 interfaces, addresses, and copy buttons"> |

These examples show the 1.4 interface with sample data. Click the icon to open or close the overview. Click a row for details and press `Esc` to go back. Right-click or Control-click the icon to jump to Battery, Network, Sound, or Settings.

## Reading the menu bar icon

| Charging during playback | Listening with AirPods | Adjusting the volume |
| :---: | :---: | :---: |
| <img src="docs/assets/states/charging.gif" width="112" alt="A green battery arc and playback bars while charging"> | <img src="docs/assets/states/airpods.gif" width="112" alt="AirPods in the center with playback bars below"> | <img src="docs/assets/states/adjusting.gif" width="112" alt="The volume number gives way to the headphone icon"> |

- **Outer ring** A longer arc means more charge. The ring turns green while charging and red below 20% when the battery isn’t charging. Macs without a built-in battery hide the ring and battery options.
- **Center** Check your network status or audio output. Adjust the volume to see a number. Change power sources or outputs to see the corresponding icon.
- **Bottom** Dots show volume. A mute symbol appears at zero volume or on mute. During playback, the dots turn into bars that follow a fixed rhythm. Combo doesn’t record audio.

Open **Settings → Appearance → Icon Guide** to check your current icon or preview 51 states. [See the animated icon gallery](docs/product/icon-gallery.md).

## Hover summary

With the panel closed, rest the pointer on the Combo icon for half a second. Keyboard focus stays in your current app. Move away or click to dismiss the summary.

| Light · Simplified Chinese | Dark · English |
| :---: | :---: |
| <img src="docs/assets/ui-1.4/hover-light.png" width="262" alt="Light hover summary with the artist and track above time to 80%, Wi-Fi name, output volume, and battery levels for each earbud"> | <img src="docs/assets/ui-1.4/hover-dark.png" width="262" alt="Dark hover summary showing 40% output volume, 89% battery for the left earbud and 82% for the right"> |

During playback, the first row shows animated bars, the artist, and the track title. Long titles scroll. Pause to hide the row. With Reduce Motion on, the bars stay still and long titles wrap.

The **40%** next to **Output** is the volume. Check **Headphones** below it for battery levels. With Bluetooth access, Combo refreshes those readings on hover without opening the overview first. Grant Location access to see the name of the Wi-Fi network in use.

## Core features

### Battery and charging

- **On battery** Check remaining runtime in the overview, Battery details, or the hover summary. Open **Battery** to see battery health, charging status, and the charge limit when available. You can also switch energy modes for the current power source.
- **Plugged in** Combo uses the macOS estimate for a full charge. For a lower manual limit such as 80%, Combo uses recent charging rates to estimate the time to that limit. It needs at least 30 seconds of readings. If the rate fluctuates too much or the target is unclear, you’ll see the charging status alone.
- **Before a trip** If a manual limit pauses charging while plugged in, choose **Charge to Full Now**. macOS restores the limit later. This option can’t override a pause caused solely by Optimized Battery Charging.

### Network and local addresses

If you use Wi-Fi and Ethernet together, check **Network** in the overview to see your Mac’s default connection. If IPv4 and IPv6 use different interfaces, open **Network** to see **Multiple Network Routes** with each interface and address.

Click an IPv4 or IPv6 address under **Local Addresses** to copy it. **Copied** appears for two seconds and clears when you switch networks, even if the address stays the same. You can view and copy local addresses without Location access or a public IP lookup.

Grant Location access to check your Wi-Fi name, nearby networks, signal strength, and security. Choose a network or Personal Hotspot, then finish connecting in System Settings.

### Sound, AirPods, and playback

- **Switch outputs** Click the device name in the overview and choose speakers, headphones, or a display. Drag the slider to adjust volume or click the speaker to mute. Scrolling the device list with a trackpad leaves the volume unchanged.
- **Check headphone batteries** Hover over a battery ring in the overview to see a percentage, or open **Sound** for separate earbud and case readings. On compatible AirPods, you can switch between Transparency, Adaptive, and Noise Cancellation or toggle Conversation Awareness.
- **Control playback** Check the artwork, track, and source app in the overview. Pause, resume, skip tracks, or click the title to open the player. Controls depend on what the player shares with macOS.

## Shortcuts and settings

In **Settings → General → Keyboard Shortcuts**, assign keys to **Show or Hide Overview** and **Open Sound Details**. Both start unassigned.

<p align="center">
  <img src="docs/assets/ui-1.4/keys-en.png" width="540" alt="Two shortcut recording buttons in General settings">
</p>

Hold at least one of ⌘, ⌥, or ⌃ and press another key. Press `Esc` to cancel. If the combination conflicts with another shortcut, Combo keeps your previous setting. Press the same shortcut again to close the panel.

Click the gear in the overview. In **General**, choose a language and whether Combo opens at login. In **Appearance**, choose a theme and adjust playback bars and the low battery percentage. To hide or restore duplicate icons, open **System Settings → Menu Bar**.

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
| Location | View Wi-Fi names and nearby networks. In **Network**, choose **Allow Location Access…** or **Open Location Settings…** if you declined before. Combo doesn’t read your coordinates. |
| Bluetooth | Choose **Allow Bluetooth…** in **Sound** to check headphone batteries or switch listening modes. Hovering won’t prompt for access. |
| Local Network | Discover nearby AirPlay devices. Connect in macOS Sound settings. |
| Administrator authorization | Change the energy mode for the current power source. The setting persists after you quit Combo. |

Device status and network lists stay on your Mac. Combo doesn’t read or store Wi-Fi passwords. Playback details come from macOS media sessions without access to web pages. Combo contacts GitHub for updates. Sparkle system profiling stays off.

## Compatibility

Some features rely on private macOS interfaces. Support varies by device and macOS build.

- **Headphone batteries** Select your headphones as the current output. Once Combo recognizes them, you’ll see **Reading…** while it waits for data or **Battery Unavailable** if it can’t get a valid reading. Separate earbud and case readings depend on the model.
- **Sound and playback** Your player must report playback to macOS. If your Mac can’t adjust the volume, use the device’s buttons or remote. AirPlay devices that advertise only `_raop._tcp` won’t appear in the list.
- **Network** The icon shows the connection type. It can’t confirm internet access.
- **macOS build** Personal Hotspot details and the High Energy Use list require build `26A428` and compatible hardware.

## Build from source

Install Xcode with the macOS 26 SDK or later. Run these commands to build the main branch.

```sh
git clone --branch main https://github.com/fanglinwei/Combo.git
cd Combo
./build.sh
```

You can also open `Combo.xcodeproj` and run the **Combo** scheme. Debug builds skip update checks. For a release build, run `COMBO_CONFIGURATION=Release ./build.sh`. If you installed Xcode outside `/Applications/Xcode.app`, set `COMBO_DEVELOPER_DIR` to its `Contents/Developer` directory.

Run `./verify.sh` before submitting code. Window interactions, permission prompts, and hardware controls need manual checks. See the [testing guide](Tests/README.md). Keep both README languages in sync.

To [report an issue](https://github.com/fanglinwei/Combo/issues), include steps to reproduce it, your Combo version, macOS version and build, device models, and permission settings. Remove sensitive information from logs and screenshots.

[Developer docs](docs/README.md) · [1.3.0 design mockups](docs/design/liquid-glass/README.md) · [MIT license](LICENSE)

Thanks to [mediaremote-adapter](https://github.com/ungive/mediaremote-adapter) for the media session reference, and to [Ampere](https://github.com/az-code-lab/ampere) and [OpenDente](https://github.com/killerk3emstar/OpenDente) for the battery and charging references.
