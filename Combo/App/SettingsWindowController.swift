import AppKit
import SwiftUI
import Combine

@MainActor final class SettingsWindowController {
    private let store: Store
    private(set) var window: NSWindow?
    private var subscriptions = Set<AnyCancellable>()
    private var settingsContentHeight: CGFloat?
    private var guideContentHeight: CGFloat?
    private var settingsTargetFrame: NSRect?
    /// 引导这一步要不要压在别人上面；真正的层级由 applyGuideLevel 结合前台应用决定。
    private var guideWantsTop = false
    private var settingsFrameBeforeGuide: NSRect?

    init(store: Store) {
        self.store = store
    }

    func configure(_ window: NSWindow, appearance: NSAppearance?, onClose: @escaping (Notification) -> Void) {
        guard self.window !== window else {
            updateLayout()
            return
        }
        subscriptions.removeAll()
        self.window = window
        window.appearance = appearance
        window.title = L("Combo 设置")
        window.titlebarAppearsTransparent = true
        window.styleMask.insert([.miniaturizable, .resizable])
        window.minSize = NSSize(width: SettingsLayout.width, height: SettingsLayout.minHeight)
        window.setFrame(NSRect(x: 0, y: 0, width: SettingsLayout.width, height: SettingsLayout.height), display: false)
        window.center()
        settingsTargetFrame = nil
        // Keep SwiftUI's window delegate; observe closing without replacing it.
        NotificationCenter.default.publisher(for: NSWindow.willCloseNotification, object: window)
            .sink(receiveValue: onClose)
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: NSWindow.didResizeNotification, object: window)
            .sink { [weak self] _ in self?.scheduleLayout() }
            .store(in: &subscriptions)
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didActivateApplicationNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] note in
                let active = (note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier
                self?.applyGuideLevel(active: active)
            }
            .store(in: &subscriptions)
        NSApp.setActivationPolicy(.regular)
        updateLayout()
    }

    func stop() {
        subscriptions.removeAll()
    }

    func settingsView() -> SettingsView {
        SettingsView(store: store, closeGuide: { [weak self] in
            self?.window?.close()
        }, contentHeightChanged: { [weak self] height in
            self?.updateContentHeight(height)
        }, guideHeightChanged: { [weak self] height in
            self?.guideContentHeight = height
            self?.scheduleLayout()
        }) { [weak self] onTop in
            self?.setGuideOnTop(onTop)
        }
    }

    private func setGuideOnTop(_ onTop: Bool) {
        if onTop && !guideWantsTop { settingsFrameBeforeGuide = window?.frame }
        guideWantsTop = onTop
        scheduleLayout()
    }

    func updateContentHeight(_ height: CGFloat) {
        settingsContentHeight = height
        scheduleLayout()
    }

    // Geometry reports and native toolbar changes must finish before resizing.
    private func scheduleLayout() {
        DispatchQueue.main.async { [weak self] in self?.updateLayout() }
    }

    private func updateLayout() {
        guard let window else { return }
        let width = guideWantsTop ? OnboardingLayout.width : SettingsLayout.width
        window.minSize = NSSize(width: width, height: SettingsLayout.minHeight)
        window.titleVisibility = guideWantsTop ? .hidden : .visible
        var frame = window.frame
        frame.origin.x += (frame.width - width) / 2
        frame.size.width = width
        let screen = window.screen?.visibleFrame ?? NSScreen.main?.visibleFrame
        let top = max(min(frame.maxY, screen?.maxY ?? frame.maxY),
                      (screen?.minY ?? 0) + SettingsLayout.minHeight)
        let available = top - (screen?.minY ?? (top - SettingsLayout.height))
        if guideWantsTop {
            if settingsFrameBeforeGuide == nil { settingsFrameBeforeGuide = window.frame }
            let chrome = window.frame.height - window.contentLayoutRect.height
            let height = guideContentHeight.map { $0 + chrome } ?? OnboardingLayout.height
            frame.size.height = min(max(SettingsLayout.minHeight, height), available)
            frame.origin.y = top - frame.height
        } else if let height = settingsContentHeight {
            let chrome = window.frame.height - window.contentLayoutRect.height
            frame.size.height = min(max(SettingsLayout.minHeight, height + chrome), available)
            frame.origin.y = top - frame.height
            settingsFrameBeforeGuide = nil
        } else if let previous = settingsFrameBeforeGuide {
            frame = previous
            if window.toolbar?.isVisible == true { settingsFrameBeforeGuide = nil }
        }
        if settingsTargetFrame != frame {
            settingsTargetFrame = frame
            if window.isVisible && !store.reduceMotion && !guideWantsTop {
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = Motion.settingsResize
                    context.timingFunction = Motion.out
                    window.animator().setFrame(frame, display: true)
                }
            } else {
                window.setFrame(frame, display: true)
            }
        }
        applyGuideLevel()
    }

    func applyGuideLevel(active: String? = nil) {
        guard let window else { return }
        let front = active ?? NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        let onTop = guideWantsTop && front != "com.apple.systempreferences"
        window.level = onTop ? .floating : .normal
        window.collectionBehavior = onTop ? [.moveToActiveSpace, .fullScreenAuxiliary] : []
    }
}
