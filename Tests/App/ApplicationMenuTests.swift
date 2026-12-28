import Testing
import Foundation
import AppKit
import SwiftUI
@testable import ComboTestHost

extension IntegrationTests {
    struct ApplicationMenuTests {
        @Test @MainActor
        func testMenuBarHoverWithoutWindows() throws {
            let store = Store(monitorsSystem: false)
            defer { store.stop() }
            let delegate = AppDelegate(store: store)
            #expect(delegate.menuBar.responds(to: #selector(NSResponder.mouseEntered(with:))))
            #expect(delegate.menuBar.responds(to: #selector(NSResponder.mouseExited(with:))))
            let button = NSStatusBarButton(frame: NSRect(x: 0, y: 0, width: 30, height: 22))
            delegate.menuBar.start(button: button)
            #expect(button.trackingAreas.contains { $0.owner === delegate.menuBar })
            #expect(button.image != nil)
            store.hoverVisible = true
            delegate.menuBar.stop()
            #expect(!store.hoverVisible)
            #expect(!button.trackingAreas.contains { $0.owner === delegate.menuBar })

            #expect(delegate.menuBar.canShowHover)
            store.menuBarPointer = true
            #expect(!delegate.menuBar.canShowHover)
            store.menuBarPointer = false
            store.panelVisible = true
            #expect(!delegate.menuBar.canShowHover)
            store.panelVisible = false
            store.screenActive = false
            #expect(!delegate.menuBar.canShowHover)

            #expect(HoverPlayback.offset(elapsed: 1, width: 252) == 0)
            #expect(abs(HoverPlayback.offset(elapsed: 2.2, width: 252) + 28) < 0.01)
            #expect(HoverPlayback.offset(elapsed: 11.2, width: 252) == 0)
            #expect(IconRenderer.playbackBarHeight(0, phase: 0.25) > IconRenderer.playbackBarHeight(0, phase: 0.75))
            let previousLanguage = Localization.shared.selection
            defer { Localization.shared.selection = previousLanguage }
            for dark in [false, true] {
                Localization.shared.selection = dark ? .english : .simplifiedChinese
                func status(compact: Bool) -> String {
                    batteryChargeText(onAC: true, charging: true, charged: false, limitBlocked: false,
                                      limit: .value(80), minutes: 147, estimate: .minutes(87), compact: compact)
                }
                #expect(status(compact: false) == (dark ? "About 1 hour 27 minutes to 80%" : "预计 1 小时 27 分钟后充至 80%"))
                let battery = "52% · " + status(compact: true)
                #expect(battery == (dark ? "52% · ~1h27m to 80%" : "52% · 约 1小时27分至80%"))
                let pods = OutputDeviceKind.bluetooth(.airPodsPro)
                let waiting = try #require(MenuBarSummary.headphoneRow(for: pods, battery: nil, waiting: true))
                let unavailable = try #require(MenuBarSummary.headphoneRow(for: pods, battery: nil, waiting: false))
                #expect(waiting.value == L("正在读取") && unavailable.value == L("电量暂不可用"))
                #expect(MenuBarSummary.headphoneRow(for: .builtIn, battery: nil, waiting: false) == nil)
                #expect(MenuBarSummary.headphoneRow(for: .bluetooth(.speaker), battery: nil, waiting: true) == nil)
                let device = AudioBatteryDevice(target: "fixture", name: "AirPods Pro", family: .earbuds,
                                                readings: [.init(part: .left, percent: 89), .init(part: .right, percent: 82)])
                let ready = try #require(MenuBarSummary.headphoneRow(for: pods, battery: device, waiting: true))
                #expect(ready.value.contains("89%") && ready.value.contains("82%"))
                let track = dark ? "Alice Lee – Midnight Sky (Live from Studio A)" : "林晓 – 清晨的街道"
                let summary = MenuBarSummary(track: track, rows: dark ? [
                    .init(kind: .battery, title: "Battery", value: battery),
                    .init(kind: .network("Wi-Fi"), title: "Network", value: "Studio"),
                    .init(kind: .output(muted: false, volume: "40%"), title: "Output", value: "Studio Conference Headphones Pro"),
                    ready,
                ] : [
                    .init(kind: .battery, title: "电量", value: battery),
                    .init(kind: .network("Wi-Fi"), title: "网络", value: "客厅的 Wi-Fi"),
                    .init(kind: .output(muted: false, volume: "40%"), title: "输出", value: "AirPods Pro"),
                    waiting
                ])
                let view = MenuBarSummaryView(summary: summary).environment(\.colorScheme, dark ? .dark : .light)
                let size = NSHostingView(rootView: view).fittingSize
                #expect(size.width > 90 && size.width <= PanelView.width)
                #expect(size.height > (dark ? 125 : 100))
                let renderer = ImageRenderer(content: view)
                renderer.scale = 2
                let image = try #require(renderer.cgImage)
                #expect(abs(CGFloat(image.height) / renderer.scale - size.height) <= 1)
                let png = try #require(NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]))
                Attachment.record(png, named: "hover-\(dark ? "dark" : "light").png")
            }
        }

        @Test @MainActor
        func testShortcutActionsAndRegistration() throws {
            for section in [PanelSection?.none, .wifi, .battery, .sound] {
                #expect(PanelShortcut.overview.command(visible: false, section: section) == .show(nil))
                #expect(PanelShortcut.sound.command(visible: false, section: section) == .show(.sound))
                #expect(PanelShortcut.overview.command(visible: true, section: section) == (section == nil ? .close : .show(nil)))
                #expect(PanelShortcut.sound.command(visible: true, section: section) == (section == .sound ? .close : .show(.sound)))
            }
            let suite = "Combo.Keys.\(UUID())"
            let defaults = try #require(UserDefaults(suiteName: suite))
            defer { defaults.removePersistentDomain(forName: suite) }
            let keys = GlobalShortcuts(defaults: defaults)
            var released = 0
            var presses = 0
            keys.restore { _, binding in
                guard binding.code != 12 else { return nil }
                return { released += 1 }
            }
            keys.onPress = { _ in presses += 1 }
            let first = ShortcutKey(code: 8, modifiers: [.command, .shift], label: "C")
            keys.assign(.init(code: 8, modifiers: [.shift], label: "C"), to: .overview)
            #expect(keys.bindings.isEmpty)
            #expect(!ShortcutKey(code: 36, modifiers: .option, label: "\r").valid)
            keys.assign(first, to: .overview)
            keys.assign(first, to: .sound)
            #expect(keys.bindings[.sound] == nil)
            keys.assign(.init(code: 12, modifiers: .command, label: "Q"), to: .overview)
            #expect(keys.bindings[.overview] == first && released == 0)
            keys.handle(.overview, pressed: true)
            keys.handle(.overview, pressed: true)
            #expect(presses == 1)
            keys.handle(.overview, pressed: false)
            keys.handle(.overview, pressed: true)
            #expect(presses == 2)
            keys.assign(.init(code: 17, modifiers: .option, label: "T"), to: .sound)
            #expect(keys.bindings.count == 2)
            keys.clear(.sound)
            #expect(released == 1)
            keys.stop()
            #expect(released == 2)
            let restored = GlobalShortcuts(defaults: defaults)
            restored.restore { _, _ in nil }
            #expect(restored.bindings[.overview] == first && restored.inactive.contains(.overview))
            restored.clear(.overview)
            #expect(restored.bindings.isEmpty && restored.inactive.isEmpty)
            let fresh = GlobalShortcuts(defaults: defaults)
            fresh.restore { _, _ in { } }
            #expect(fresh.bindings.isEmpty)
        }

        @Test
        @MainActor
        func testStatusMenuActionsAndLocalization() throws {
            let store = Store(monitorsSystem: false)
            defer { store.stop() }
            let delegate = AppDelegate(store: store)
            for (language, titles) in [
                (AppLanguage.simplifiedChinese, ["电池", "声音", "网络", "设置…", "退出 Combo"]),
                (AppLanguage.english, ["Battery", "Sound", "Network", "Settings…", "Quit Combo"])
            ] {
                Localization.shared.selection = language
                store.battery.hasInternalBattery = true
                let menu = delegate.makeStatusMenu()
                let items = menu.items.filter { !$0.isSeparatorItem }
                try #require(items.count == 5)
                #expect(items.map(\.title) == titles)
                #expect(items.prefix(3).map { $0.representedObject as? String } ==
                        [PanelSection.battery.rawValue, PanelSection.sound.rawValue, PanelSection.wifi.rawValue])
                #expect(items.prefix(3).allSatisfy { $0.action == #selector(AppDelegate.openStatusDetail(_:)) && $0.target === delegate })
                #expect(items[3].action == #selector(AppDelegate.openSettings) && items[3].target === delegate)
                #expect(items[3].keyEquivalent == "," && items[3].keyEquivalentModifierMask == .command)
                #expect(items[4].action == #selector(NSApplication.terminate(_:)) && items[4].target === NSApp)
                #expect(items[4].keyEquivalent == "q" && items[4].keyEquivalentModifierMask == .command)
                store.battery.hasInternalBattery = false
                #expect(delegate.makeStatusMenu().items.filter { !$0.isSeparatorItem }.map(\.title) == Array(titles.dropFirst()))
            }
        }

        @Test
        @MainActor
        func testStatusMenuInvokesSettings() throws {
            let store = Store(monitorsSystem: false)
            defer { store.stop() }
            let delegate = AppDelegate(store: store)
            var openings = 0
            delegate.installSettingsAction { openings += 1 }
            let menu = delegate.makeStatusMenu()
            let index = try #require(menu.items.firstIndex { $0.action == #selector(AppDelegate.openSettings) })
            menu.performActionForItem(at: index)
            #expect(openings == 1)
        }

        @Test
        @MainActor
        func testStatusMenuOpensAndSwitchesDetails() async throws {
            let fixture = PanelTestCase()
            defer { fixture.cleanUp() }
            let delegate = try await fixture.makeDelegate()
            delegate.store.reduceMotion = true
            delegate.store.battery.hasInternalBattery = true
            let menu = delegate.makeStatusMenu()
            for (index, section) in [PanelSection.battery, .sound, .wifi].enumerated() {
                menu.performActionForItem(at: index)
                try await Task.sleep(for: .milliseconds(300))
                #expect(delegate.store.panelVisible && delegate.panel?.isVisible == true)
                #expect(delegate.store.detailSection == section)
            }
            delegate.togglePanel()
            try await Task.sleep(for: .milliseconds(300))
            #expect(!delegate.store.panelVisible && delegate.store.detailSection == nil)
            menu.performActionForItem(at: 1)
            try await Task.sleep(for: .milliseconds(300))
            #expect(delegate.store.panelVisible && delegate.store.detailSection == .sound)
            delegate.togglePanel()
            try await Task.sleep(for: .milliseconds(300))
            delegate.statusItemClicked()
            #expect(delegate.store.panelVisible && delegate.store.detailSection == nil)
        }

        @Test
        @MainActor
        func testBilingualMenuActionsShortcutsAndAvailability() throws {
            let store = Store(monitorsSystem: false)
            defer { store.stop() }
            let delegate = AppDelegate(store: store)
            for (language, titles) in [
                (AppLanguage.simplifiedChinese, ["关于 Combo", "设置…", "检查更新…", "服务", "隐藏 Combo", "隐藏其他", "显示全部", "退出 Combo"]),
                (AppLanguage.english, ["About Combo", "Settings…", "Check for Updates…", "Services", "Hide Combo", "Hide Others", "Show All", "Quit Combo"])
            ] {
                Localization.shared.selection = language
                delegate.buildApplicationMenu()
                let menu = try #require(NSApp.mainMenu?.items.first?.submenu)
                let items = menu.items.filter { !$0.isSeparatorItem }
                guard items.count == 8 else {
                    Issue.record("Expected 8 menu items, got \(items.count)")
                    return
                }
                #expect(items.map(\.title) == titles)
                #expect(items.filter { $0.submenu == nil }.map(\.action) == [
                    #selector(NSApplication.orderFrontStandardAboutPanel(_:)), #selector(AppDelegate.openSettings),
                    #selector(AppDelegate.checkForUpdates), #selector(NSApplication.hide(_:)),
                    #selector(NSApplication.hideOtherApplications(_:)), #selector(NSApplication.unhideAllApplications(_:)),
                    #selector(NSApplication.terminate(_:))
                ], "Unexpected menu actions: \(items.map { String(describing: $0.action) })")
                #expect(items[1].target === delegate && items[2].target === delegate)
                for index in [0, 4, 5, 6, 7] { #expect(items[index].target === NSApp) }
                #expect(items[1].keyEquivalent == "," && items[1].keyEquivalentModifierMask == .command)
                #expect(items[4].keyEquivalent == "h" && items[4].keyEquivalentModifierMask == .command)
                #expect(items[5].keyEquivalent == "h" && items[5].keyEquivalentModifierMask == [.command, .option])
                #expect(items[7].keyEquivalent == "q" && items[7].keyEquivalentModifierMask == .command)
                #expect(items[3].submenu === NSApp.servicesMenu, "Services menu: \(String(describing: NSApp.servicesMenu)); item submenu: \(String(describing: items[3].submenu))")
                menu.update()
                #expect(items[1].isEnabled && items[7].isEnabled)
                #expect(items[2].isEnabled == AppUpdater.shared.canCheckForUpdates,
                       "Update checks must be disabled when Sparkle cannot check, including Debug builds")
            }
        }

        @Test
        @MainActor
        func testSettingsSceneActionPreservesWindowDelegateAndCloseBehavior() throws {
            let store = Store(monitorsSystem: false)
            defer { store.stop() }
            let delegate = AppDelegate(store: store)
            let window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            final class WindowDelegate: NSObject, NSWindowDelegate {}
            let windowDelegate = WindowDelegate()
            window.delegate = windowDelegate
            defer { window.close(); window.contentView = nil }
            var openings = 0
            delegate.installSettingsAction {
                openings += 1
                delegate.configureSettingsWindow(window)
            }
            delegate.openSettings()
            #expect(openings == 1 && delegate.settings === window)
            #expect(window.delegate === windowDelegate, "The bridge must preserve SwiftUI's window delegate")
            #expect(window.styleMask.contains([.miniaturizable, .resizable]))
            #expect(window.frame.size == NSSize(width: SettingsLayout.width, height: SettingsLayout.height))
            #expect(window.minSize == NSSize(width: SettingsLayout.width, height: SettingsLayout.minHeight))
            window.setFrame(NSRect(x: -9000, y: -9000, width: 900, height: 720), display: false)
            delegate.openSettings()
            #expect(openings == 2 && window.frame.size == NSSize(width: 900, height: 720),
                    "Reattaching the same scene window must preserve the user's size")
            store.scene = .music
            window.close()
            #expect(NSApp.activationPolicy() == .accessory && store.scene == .live)
            delegate.openSettings()
            #expect(openings == 3 && window.isVisible && NSApp.activationPolicy() == .regular)
            delegate.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
            store.scene = .music
            window.close()
            #expect(store.scene == .music, "Termination must remove the scene-window close observer")
        }

        @Test
        @MainActor
        func testSettingsDockLifecycleAndMinimizedWindowReopen() async throws {
            let store = Store(monitorsSystem: false)
            defer { store.stop() }
            let delegate = AppDelegate(store: store)
            NSApp.setActivationPolicy(.accessory)
            UserDefaults.standard.set(true, forKey: OnboardingState.completedKey)
            delegate.openSettings()
            let window = try #require(delegate.settings)
            defer { window.close(); window.contentView = nil }
            window.setFrameOrigin(NSPoint(x: -9000, y: -9000))
            #expect(NSApp.activationPolicy() == .regular && window.isVisible)
            window.resignKey()
            #expect(NSApp.activationPolicy() == .regular, "Losing settings focus must keep the Dock icon")
            window.miniaturize(nil)
            try await Task.sleep(for: .milliseconds(500))
            #expect(window.isMiniaturized && NSApp.activationPolicy() == .regular,
                   "Minimized settings must remain reachable from the Dock")
            #expect(delegate.applicationShouldHandleReopen(NSApp, hasVisibleWindows: false))
            try await Task.sleep(for: .milliseconds(500))
            #expect(delegate.settings === window && !window.isMiniaturized && window.isVisible)
            let other = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
            other.isReleasedWhenClosed = false
            defer { other.close() }
            delegate.windowWillClose(Notification(name: NSWindow.willCloseNotification, object: other))
            #expect(NSApp.activationPolicy() == .regular, "Closing another window must keep the settings Dock icon")
            store.scene = .music
            window.close()
            #expect(NSApp.activationPolicy() == .accessory && !window.isVisible && store.scene == .live)
            delegate.openSettings()
            #expect(delegate.settings === window && NSApp.activationPolicy() == .regular && window.isVisible)
            window.close()
            #expect(NSApp.activationPolicy() == .accessory)
        }
    }
}
