import Testing
import Foundation
import AppKit
import Combine
@testable import ComboTestHost

extension IntegrationTests {
    struct StoreIsolationTests {
        @Test @MainActor
        func testHoverSharesBluetoothReadingWithPanel() {
            let store = Store(monitorsSystem: false)
            defer { store.stop() }
            var visibility: [Bool] = []
            let observer = store.bluetoothSurfaceVisible.sink { visibility.append($0) }
            defer { observer.cancel() }
            store.hoverVisible = true
            #expect(visibility == [false, true])
            store.hoverVisible = false
            store.panelVisible = true
            store.hoverVisible = true
            store.panelVisible = false
            store.hoverVisible = false
            #expect(visibility == [false, true, false, true, false])
            #expect(store.audio.bluetoothPermission.askedAt == nil)
        }

        @Test @MainActor
        func testHoverPrivacyAndLiveOutput() throws {
            let store = Store(monitorsSystem: false)
            defer { store.stop() }
            store.live = Snapshot(battery: 0.76, network: "Wi-Fi", volume: 0.38, output: "Headphones", playing: true)
            store.wifi.currentSSID = "Private"
            let title = "Song " + String(repeating: "🎧", count: 50)
            store.mediaTrack = MediaTrack(title: title, artist: "Alice\nLee", source: "",
                                          bundleIdentifier: nil, playing: true, artwork: nil)
            var hover: MenuBarSummary { store.menuBarSummary(for: store.snapshot) }
            func summary() -> String { hover.accessibilityLabel }
            #expect(hover.track == "Alice Lee – " + title)
            #expect(summary().hasPrefix(L("正在播放") + "  Alice Lee – " + title))
            #expect(!summary().contains("Private"))
            #expect(hoverName("Studio\n\nGuest") == "Studio Guest")
            #expect(summary().contains("Headphones  38%") && summary().contains("76%"))
            store.animate = false
            store.mediaTrack = MediaTrack(title: "New song", artist: "", source: "",
                                          bundleIdentifier: nil, playing: true, artwork: nil)
            #expect(!hover.animateBars && hover.track == "New song")
            store.live.playing = false
            store.battery.hasInternalBattery = false
            #expect(hover.track == nil && !summary().contains("76%"))
            store.scene = .music
            #expect(!summary().contains("Headphones") && hover.rows.isEmpty)
            store.scene = .live
            store.live.volume = nil
            #expect(summary().contains("—"))
            store.live.muted = true
            #expect(summary().contains("Headphones  " + L("静音")))
        }

        @Test
        @MainActor
        func testNetworkWarningInterruptsPassiveHintsOnly() {
            let store = Store(monitorsSystem: false)
            defer { store.stop() }
            store.updateNetwork("Wi-Fi", symbol: "wifi")
            store.battery.onPowerChange?()
            #expect(store.snapshot.centerEvent == .power)
            store.updateNetwork("有线网络", symbol: "")
            #expect(store.snapshot.centerEvent == .power)
            store.updateNetwork("无可用路径", symbol: "exclamationmark")
            #expect(IconContent(store.snapshot).kind == .warning)
            store.audio.onOutputChange?()
            store.updateNetwork("无可用路径", symbol: "exclamationmark")
            #expect(store.snapshot.centerEvent == .output)
            store.updateNetwork("Wi-Fi 已关闭", symbol: "wifi.slash")
            #expect(IconContent(store.snapshot).kind == .wifiOff)
            store.showVolumeHint()
            store.updateNetwork("无可用路径", symbol: "exclamationmark")
            #expect(store.snapshot.centerEvent == .volume)
        }

        @Test
        @MainActor
        func testAudioOutputCallbackShowsLatestDeviceAndReplacesVolumeHint() {
            let store = Store(monitorsSystem: false)
            defer { store.stop() }
            store.live.symbol = "wifi"
            store.showVolumeHint()
            store.audio.onAudioReset?(true)
            store.audio.deviceKind = .bluetooth(.airPodsPro)
            store.audio.output = "New Output"
            store.audio.onUpdate?()
            store.audio.onOutputChange?()
            let first = store.snapshot
            #expect(!first.adjusting && first.centerEvent == .output)
            #expect(IconContent(first).priority == 4 && IconContent(first).glyph == .audio(.earbuds))
            #expect(first.centerHintText.contains("New Output"))
            store.audio.onUpdate?()
            #expect(store.snapshot.eventSerial == first.eventSerial, "Metadata refreshes must not replay the hint")
            store.audio.deviceKind = .builtIn
            store.audio.onUpdate?()
            store.audio.onOutputChange?()
            #expect(store.snapshot.centerEvent == .output && store.snapshot.eventSerial > first.eventSerial)
            #expect(IconContent(store.snapshot).glyph == .device(.computer))
            store.showVolumeHint()
            #expect(store.snapshot.centerEvent == .volume, "The most recent P4 event must win")
        }

        @Test
        @MainActor
        func testAudioOutputResetPreservesBatteryUntilAudioStoreClearsIt() async throws {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent("Combo.StoreBattery.\(UUID())")
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: directory) }
            let helper = directory.appendingPathComponent("helper")
            let target = String(repeating: "a", count: 64)
            let json = """
            {"deviceID":99,"target":"\(target)","available":true,"modes":[],"canSetMode":false,
             "canSetConversation":false,"attempted":false,"verified":false,"left":72,"right":64}
            """
            try ("#!/bin/sh\nprintf '%s' '" + json + "'\n").write(to: helper, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: helper.path)
            let control = AirPodsControl(helperURL: helper, libraryURL: URL(fileURLWithPath: "/usr/lib/libSystem.B.dylib"))
            let store = Store(audio: AudioStore(airpods: control), monitorsSystem: false)
            defer { store.stop() }
            control.refresh(deviceID: 99, target: target)
            for _ in 0..<100 where control.refreshing { try await Task.sleep(for: .milliseconds(10)) }
            let battery = try #require(control.batteryDevice)
            let readAt = try #require(control.batteryReadAt)

            store.showVolumeHint()
            store.audio.onAudioReset?(true)
            #expect(!store.live.adjusting && store.snapshot.centerEvent == nil)
            #expect(control.batteryDevice == battery && control.batteryReadAt == readAt,
                    "The output reset callback must leave battery retention to AudioStore")
            control.cancel(preservingBattery: true)
            #expect(control.snapshot == nil && control.batteryDevice == battery)
            #expect(!control.batteryIsStale(at: readAt + 14.99) && control.batteryIsStale(at: readAt + 15))
            store.audio.setBluetoothReadingActive(false)
            #expect(control.batteryDevice == nil && control.batteryReadAt == nil)
        }

        @Test
        @MainActor
        func testBatteryDisplayNotifiesStore() {
            let store = Store(monitorsSystem: false)
            defer { store.stop() }
            var iconUpdates = 0
            let observer = store.objectWillChange.sink { iconUpdates += 1 }
            defer { observer.cancel() }
            let originalDisplayEnabled = store.battery.displayEnabled
            defer { store.battery.displayEnabled = originalDisplayEnabled }
            store.live = Snapshot(battery: 0.19, symbol: "wifi", deviceKind: .bluetooth(.airPodsPro))
            for enabled in [false, true] {
                iconUpdates = 0
                store.battery.displayEnabled = enabled
                #expect(iconUpdates > 0, "Toggling low-battery display must redraw the menu bar icon")
                #expect(IconContent(store.snapshot).kind == (enabled ? .battery : .headphones))
            }
        }

        @Test
        @MainActor
        func testVolumeHintRenewsAndRestoresResidentState() async throws {
            let store = Store(monitorsSystem: false)
            defer { store.stop() }
            store.live = Snapshot(symbol: "wifi", volume: 0.5, deviceKind: .bluetooth(.airPodsPro), playing: true)
            store.showVolumeHint()
            #expect(store.snapshot.centerEvent == .volume && IconContent(store.snapshot).priority == 4)
            store.live.muted = true
            store.showVolumeHint()
            #expect(store.snapshot.centerEvent == .volume && IconContent(store.snapshot).text == "0")
            store.live.muted = false
            store.showVolumeHint()
            #expect(store.snapshot.centerEvent == .volume && IconContent(store.snapshot).text == "50")
            store.live.volume = 0
            store.showVolumeHint()
            #expect(store.snapshot.centerEvent == .volume && IconContent(store.snapshot).text == "0")
            store.live.volume = 0.5
            store.live.playing = false
            store.showVolumeHint()
            #expect(store.snapshot.centerEvent == .volume, "Idle volume changes must also show P4 digits")
            #expect(store.live.adjusting)
            try await Task.sleep(for: .milliseconds(1100))
            store.showVolumeHint()
            try await Task.sleep(for: .milliseconds(1100))
            #expect(store.live.adjusting && store.snapshot.centerEvent == .volume, "second change must extend hint")
            store.live.deviceKind = .other
            try await Task.sleep(for: .milliseconds(1100))
            #expect(!store.live.adjusting && store.snapshot.centerEvent == nil, "hint must expire")
            #expect(IconContent(store.snapshot).kind == .wifi, "Expiry must restore the latest resident state")
        }

        @Test
        @MainActor
        func testScopeRestoresAppKitAndPreferencesAfterThrownError() async throws {
            enum Probe: Error { case expected }
            let test = try #require(Test.current)
            let menu = NSMenu(title: "Fixture baseline")
            let applicationMenu = NSMenu(title: "Fixture application")
            let applicationItem = NSMenuItem(title: "Application", action: nil, keyEquivalent: "")
            applicationItem.submenu = applicationMenu
            menu.addItem(applicationItem)
            let services = try #require(NSApp.servicesMenu)
            services.supermenu?.items.first { $0.submenu === services }?.submenu = nil
            services.title = "Fixture services"
            let item = NSMenuItem(title: "Services", action: nil, keyEquivalent: "")
            item.submenu = services
            applicationMenu.addItem(item)
            NSApp.mainMenu = menu
            NSApp.servicesMenu = services
            try #require(NSApp.servicesMenu === services)
            NSApp.setActivationPolicy(.accessory)
            let icon = NSApp.applicationIconImage
            let namedIcon = NSImage(named: NSImage.applicationIconName)
            let domain = "local.combo.integration-host"

            for preferences: [String: Any]? in [nil, ["fixtureSentinel": "preserve", Localization.preferenceKey: AppLanguage.english.rawValue]] {
                if let preferences {
                    UserDefaults.standard.setPersistentDomain(preferences, forName: domain)
                } else {
                    UserDefaults.standard.removePersistentDomain(forName: domain)
                }
                Localization.shared.refresh()
                let language = Localization.shared.selection
                let baseline = UserDefaults.standard.persistentDomain(forName: domain)
                do {
                    try await IntegrationTestScope().provideScope(for: test, testCase: Test.Case.current) { @MainActor in
                        UserDefaults.standard.set("changed", forKey: "fixtureSentinel")
                        Localization.shared.selection = .simplifiedChinese
                        services.title = "Changed services"
                        item.submenu = nil
                        NSApp.mainMenu = NSMenu(title: "Changed menu")
                        NSApp.servicesMenu = NSMenu(title: "Changed services menu")
                        NSApp.applicationIconImage = NSImage(size: NSSize(width: 16, height: 16))
                        NSImage(named: NSImage.applicationIconName)?.setName(nil)
                        NSImage(size: NSSize(width: 16, height: 16)).setName(NSImage.applicationIconName)
                        NSApp.setActivationPolicy(.prohibited)
                        throw Probe.expected
                    }
                    Issue.record("Expected the scope to propagate the probe error")
                } catch Probe.expected {}
                #expect(UserDefaults.standard.persistentDomain(forName: domain).map(NSDictionary.init(dictionary:)) == baseline.map(NSDictionary.init(dictionary:)))
                #expect(Localization.shared.selection == language)
                #expect(NSApp.mainMenu === menu)
                #expect(NSApp.servicesMenu === services && item.submenu === services)
                #expect(services.title == "Fixture services")
                #expect(NSApp.applicationIconImage === icon)
                #expect(NSImage(named: NSImage.applicationIconName) === namedIcon)
                #expect(NSApp.activationPolicy() == .accessory)
            }
        }

        @Test
        @MainActor
        func testHostAndStoreDoNotStartProductMonitoring() async throws {
            #expect(!(NSApp.delegate is AppDelegate))
            let store = Store(monitorsSystem: false)
            defer { store.stop() }
            store.refresh()
            try await Task.sleep(for: .milliseconds(50))
            #expect(!(store.battery.monitoringAvailable))
            #expect(!(store.audio.listenersAvailable))
            #expect(store.audio.outputDevices.isEmpty)
            #expect(store.battery.level == nil)
            #expect(store.audio.volume == nil)
            #expect(store.wifi.powerOn == nil)
            #expect(store.mediaTrack == nil)
            store.scene = .music
            #expect(store.scene == .music)
        }
    }
}
