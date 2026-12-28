import AppKit
import SwiftUI
import Combine

final class ComboPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuItemValidation {
    let store: Store
    let menuBar: MenuBarController
    let settingsWindow: SettingsWindowController
    var settings: NSWindow? { settingsWindow.window }
    private var subscriptions = Set<AnyCancellable>()

    private let panelWorkspaceNotifications: NotificationCenter
    private let monitorsGlobalPanelClicks: Bool

    var status: NSStatusItem!
    var panel: ComboPanel?
    private var overviewHeight: CGFloat = 0
    private var panelTargetFrame: NSRect?
    /// 开合进行中冻结 frame 更新，避免内容测量打断运动。
    private var revealing = false
    private var panelLocalMonitor: Any?
    private var panelGlobalMonitor: Any?
    private var dismissalObservers: [NSObjectProtocol] = []
    private var normalApplicationPID: pid_t?
    private var permissionReturnPID: pid_t?
    private var escapeMonitor: Any?
    private var panelAnimation: Task<Void, Never>?
    private var settingsAction: (() -> Void)?
    private var settingsRequested = false
    private var returnToPanelAfterSettings = false

    override convenience init() {
        self.init(store: nil)
    }

    init(store: Store?, panelWorkspaceNotifications: NotificationCenter = NSWorkspace.shared.notificationCenter,
         monitorsGlobalPanelClicks: Bool = true) {
        let store = store ?? Store()
        self.store = store
        menuBar = MenuBarController(store: store)
        settingsWindow = SettingsWindowController(store: store)
        self.panelWorkspaceNotifications = panelWorkspaceNotifications
        self.monitorsGlobalPanelClicks = monitorsGlobalPanelClicks
        super.init()
    }

    // MARK: - Application lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        AppUpdater.shared.start()
        #if COMBO_TEST_HOST
        buildApplicationMenu()
        #endif
        status = NSStatusBar.system.statusItem(withLength: 30)
        if let button = status.button {
            button.target = self
            button.action = #selector(statusItemClicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            menuBar.appearance = selectedAppearance
            menuBar.start(button: button)
        }
        store.$detailSection.removeDuplicates().receive(on: DispatchQueue.main)
            .sink { [weak self] section in self?.updatePanelSection(section) }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification, object: UserDefaults.standard)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.updateWindowAppearance() }
            .store(in: &subscriptions)
        Localization.shared.$language.dropFirst().receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.updateLanguage() }
            .store(in: &subscriptions)
        store.shortcuts.onPress = { [weak self] action in self?.performShortcut(action) }
        store.shortcuts.start()
        let showSettings = OnboardingState.showsGuide() || CommandLine.arguments.contains("--settings")
        if showSettings {
            openSettings()
        }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        Localization.shared.refresh()
        store.refresh()
        settingsWindow.applyGuideLevel()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openSettings()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        subscriptions.removeAll()
        menuBar.stop()
        settingsWindow.stop()
        store.shortcuts.stop()
        settingsAction = nil
        settingsRequested = false
        returnToPanelAfterSettings = false
        panelAnimation?.cancel()
        if let escapeMonitor { NSEvent.removeMonitor(escapeMonitor); self.escapeMonitor = nil }
        stopPanelDismissalMonitoring()
        store.stop()
    }

    private var selectedAppearance: NSAppearance? {
        (ComboAppearance(rawValue: UserDefaults.standard.string(forKey: "appearanceMode") ?? "") ?? .system).nsAppearance
    }

    func updateWindowAppearance() {
        let appearance = selectedAppearance
        settings?.appearance = appearance
        panel?.appearance = appearance
        menuBar.appearance = appearance
    }

    // MARK: - Menus and shortcuts

    func localizeServicesMenu() {
        guard let services = NSApp.servicesMenu else { return }
        services.title = L("服务")
        services.supermenu?.items.first(where: { $0.submenu === services })?.title = services.title
    }

    @objc func checkForUpdates() { AppUpdater.shared.checkForUpdates() }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        menuItem.action != #selector(checkForUpdates) || AppUpdater.shared.canCheckForUpdates
    }

    private func updateLanguage() {
        #if COMBO_TEST_HOST
        buildApplicationMenu()
        #endif
        settings?.title = L("Combo 设置")
        menuBar.updateIcon()
    }

    private func performShortcut(_ action: PanelShortcut) {
        guard store.screenActive, !store.permissionPromptActive, NSApp.modalWindow == nil else { return }
        switch action.command(visible: store.panelVisible, section: store.detailSection) {
        case .close: closePanel()
        case .show(let section):
            if !store.panelVisible {
                guard let button = status?.button, let window = button.window, window.isOnActiveSpace,
                      let screen = window.screen, let anchor = button.screenFrame, screen.frame.intersects(anchor) else { return }
            }
            showPanel(section)
        }
    }

    @objc func statusItemClicked() {
        if let event = NSApp.currentEvent,
           event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            menuBar.hideHover()
            guard let button = status.button else { return }
            if store.panelVisible { closePanel() }
            makeStatusMenu().popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.minY), in: button)
        } else {
            togglePanel()
        }
    }

    func makeStatusMenu() -> NSMenu {
        let menu = NSMenu()
        for section in [PanelSection.battery, .sound, .wifi] where section != .battery || store.battery.showsBattery {
            let item = menu.addItem(withTitle: section.title, action: #selector(openStatusDetail(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = section.rawValue
        }
        menu.addItem(.separator())
        let settings = menu.addItem(withTitle: L("设置…"), action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(.separator())
        let quit = menu.addItem(withTitle: L("退出 Combo"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        return menu
    }

    @objc func openStatusDetail(_ sender: NSMenuItem) {
        guard let value = sender.representedObject as? String, let section = PanelSection(rawValue: value) else { return }
        showPanel(section)
    }

    // MARK: - Panel

    private func showPanel(_ section: PanelSection?) {
        store.detailSection = section
        if !store.panelVisible { togglePanel() }
        panel?.makeKeyAndOrderFront(nil)
    }

    private func panelFrame(in visible: NSRect, height: CGFloat) -> NSRect {
        menuBarPanelFrame(anchor: status?.button?.screenFrame, size: NSSize(width: PanelView.width, height: height), visible: visible)
    }

    @objc func togglePanel() {
        menuBar.hideHover()
        if store.panelVisible { closePanel() }
        else if let screen = status.button?.window?.screen ?? NSScreen.main {
            store.refresh()
            let visible = screen.visibleFrame
            // Reuse the measured height so opening does not resize the surface mid-flight.
            let frame = panelFrame(in: visible, height: overviewHeight > 0 ? overviewHeight : 500)
            panelTargetFrame = nil
            revealing = true
            panelAnimation?.cancel()
            panelAnimation = nil
            // Reverse a closing panel in place, preserving its live frame, alpha and card state.
            if let window = panel, window.isVisible {
                store.panelVisible = true
                startPanelDismissalMonitoring()
                panelAnimation = Task { @MainActor [weak self, weak window] in
                    guard let self, let window else { return }
                    await self.runPanelReveal(window, to: frame)
                }
                return
            }
            store.panelExpanded = false
            overviewHeight = 0
            let showSettings = { [weak self] in _ = self?.openSettings() }
            let view = PanelView(store: store, showSettings: showSettings, maxHeight: frame.maxY - visible.minY - 8,
                                 reportHeight: { [weak self] value in self?.updatePanelHeight(value) })
            let window = panel ?? ComboPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            window.appearance = selectedAppearance
            let hosting = NSHostingView(rootView: view)
            hosting.sizingOptions = []
            window.contentView = hosting
            // 起始偏移只由 reveal task 决定（它在动画前才读一次 reduceMotion）。这里再提前 setFrame
            // 会变成两次读取，两次之间偏好被改就会先落在偏移位、再跳回静止位。
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = true
            window.hidesOnDeactivate = false
            window.level = .floating
            window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
            panel = window
            // The user may have moved the status item since the last opening.
            window.setFrame(frame, display: false)
            window.alphaValue = 0
            window.makeKeyAndOrderFront(nil)
            store.panelVisible = true
            startPanelDismissalMonitoring()
            hosting.layoutSubtreeIfNeeded()
            updatePanelHeight(overviewHeight)
        }
    }

    func updatePanelHeight(_ value: CGFloat) {
        guard value.isFinite, value > 0 else { return }
        let hadMeasurement = overviewHeight > 0
        overviewHeight = ceil(value)
        if revealing && panelAnimation == nil, let window = panel, window.isVisible, store.panelVisible {
            panelAnimation = Task { @MainActor [weak self, weak window] in
                guard !Task.isCancelled, let self, let window, self.panel === window, window.isVisible,
                      let screen = window.screen else { return }
                // Start only after SwiftUI reports the content's actual height.
                let target = self.panelFrame(in: screen.visibleFrame, height: self.overviewHeight)
                var start = target
                if !self.store.reduceMotion { start.origin.y += Motion.panelOffset }
                window.setFrame(start, display: false)
                await self.runPanelReveal(window, to: target)
            }
            return
        }
        updatePanelFrame(animated: hadMeasurement)
    }

    private func updatePanelFrame(animated: Bool) {
        guard store.panelVisible, !revealing else { return }
        guard let panel, let screen = panel.screen else { return }
        let frame = panelFrame(in: screen.visibleFrame, height: overviewHeight > 0 ? overviewHeight : panel.frame.height)
        let growth = abs(panel.frame.height - frame.height)
        guard panelTargetFrame != frame else { return }
        panelTargetFrame = frame
        // The first measurement after opening is the panel's real size — snap. Later content changes
        // (media card, message) ease in instead of teleporting.
        // 首次定位直接落定；之后内容变化（媒体卡出现、提示行）才 0.18s 缓动，避免高度瞬跳。
        // growth 上限 120pt 是安全阀：异常大的跳变（首次测量）不走动画。
        guard animated, !store.reduceMotion, growth < 120 else {
            // Retarget the animator even when snapping, so an older resize cannot finish over this frame.
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0
                panel.animator().setFrame(frame, display: true)
            }
            return
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.detailResize
            context.timingFunction = Motion.out
            panel.animator().setFrame(frame, display: true)
        }
    }

    func updatePanelSection(_ section: PanelSection?) {
        if let escapeMonitor { NSEvent.removeMonitor(escapeMonitor); self.escapeMonitor = nil }
        guard section != nil else { return }
        escapeMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard event.keyCode == 53, let self, self.store.panelVisible, event.window === self.panel,
                  self.store.detailSection != nil else { return event }
            self.handleDetailEscape()
            return nil
        }
    }

    func handleDetailEscape() {
        store.detailSection = nil
    }

    // Native animators retarget the current frame and alpha when opening reverses a close.
    private func runPanelReveal(_ window: NSWindow, to target: NSRect) async {
        guard !Task.isCancelled else { return }
        await NSAnimationContext.runAnimationGroup { context in
            context.duration = store.reduceMotion ? Motion.reducedFade : Motion.panelReveal
            context.timingFunction = Motion.panelEase
            window.animator().alphaValue = 1
            if !store.reduceMotion { window.animator().setFrame(target, display: true) }
        }
        guard !Task.isCancelled, panel === window, window.isVisible else { return }
        revealing = false
        updatePanelFrame(animated: true)
        store.panelExpanded = true
    }

    private func startPanelDismissalMonitoring() {
        guard panelLocalMonitor == nil else { return }
        normalApplicationPID = NSWorkspace.shared.frontmostApplication?.processIdentifier
        permissionReturnPID = nil
        let clicks: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        panelLocalMonitor = NSEvent.addLocalMonitorForEvents(matching: clicks) { [weak self] event in
            let point = event.window?.convertPoint(toScreen: event.locationInWindow) ?? NSEvent.mouseLocation
            self?.handlePanelMouseDown(at: point, in: event.window)
            return event
        }
        if monitorsGlobalPanelClicks {
            panelGlobalMonitor = NSEvent.addGlobalMonitorForEvents(matching: clicks) { [weak self] _ in
                MainActor.assumeIsolated { self?.handlePanelMouseDown(at: NSEvent.mouseLocation) }
            }
        }
        dismissalObservers.append(panelWorkspaceNotifications.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            MainActor.assumeIsolated { self?.handlePanelApplicationSwitch(to: app.processIdentifier, bundleIdentifier: app.bundleIdentifier) }
        })
        dismissalObservers.append(panelWorkspaceNotifications.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.dismissPanelAutomatically() }
        })
    }

    private func stopPanelDismissalMonitoring() {
        if let panelLocalMonitor { NSEvent.removeMonitor(panelLocalMonitor); self.panelLocalMonitor = nil }
        if let panelGlobalMonitor { NSEvent.removeMonitor(panelGlobalMonitor); self.panelGlobalMonitor = nil }
        dismissalObservers.forEach { panelWorkspaceNotifications.removeObserver($0) }
        dismissalObservers.removeAll()
        permissionReturnPID = nil
    }

    /// 面板和菜单栏图标组成同一次交互；不依赖窗口是否取得 key。
    func handlePanelMouseDown(at point: CGPoint, in window: NSWindow? = nil) {
        guard store.panelVisible else { return }
        if let panel, panel.isVisible,
           panel === window || panel.frame.contains(point) || window?.parent === panel || window?.sheetParent === panel { return }
        if status?.button?.screenFrame?.contains(point) == true { return }
        dismissPanelAutomatically()
    }

    func handlePanelApplicationSwitch(to processIdentifier: pid_t, bundleIdentifier: String? = nil) {
        guard store.panelVisible else { return }
        if SystemPermissionAlert.isAgent(bundleIdentifier) || store.permissionPromptActive
            || permissionRequestStarting(store.audio.discovery.askedAt, now: ProcessInfo.processInfo.systemUptime) {
            permissionReturnPID = normalApplicationPID
            return
        }
        if permissionReturnPID == processIdentifier {
            permissionReturnPID = nil
            normalApplicationPID = processIdentifier
            return
        }
        permissionReturnPID = nil
        normalApplicationPID = processIdentifier
        guard processIdentifier != ProcessInfo.processInfo.processIdentifier else { return }
        dismissPanelAutomatically()
    }

    private func dismissPanelAutomatically() {
        guard shouldDismissPanel(panelVisible: store.panelVisible,
                                 permissionPrompt: store.permissionPromptActive || NSApp.modalWindow != nil,
                                 interactionInside: false) else { return }
        closePanel()
    }

    // Reduce Motion retains only the fade.
    private func closePanel() {
        stopPanelDismissalMonitoring()
        panelAnimation?.cancel()
        store.panelSettingsFocusRequested = false
        store.panelVisible = false
        guard let panel else { store.detailSection = nil; return }
        revealing = true
        panelAnimation = Task { @MainActor [weak self] in
            guard !Task.isCancelled, let self else { return }
            await NSAnimationContext.runAnimationGroup { context in
                context.duration = self.store.reduceMotion ? Motion.reducedFade : Motion.panelDismiss
                context.timingFunction = Motion.panelEase
                panel.animator().alphaValue = 0
            }
            guard !Task.isCancelled, self.panel === panel else { return }
            revealing = false
            panel.orderOut(nil)
            store.detailSection = nil
            store.panelExpanded = false
        }
    }

    // MARK: - Settings

    func installSettingsAction(_ action: @escaping () -> Void) {
        settingsAction = action
        if settingsRequested { openSettings() }
    }

    @objc func openSettings() {
        if store.panelVisible {
            returnToPanelAfterSettings = true
            closePanel()
        }
        NSApp.setActivationPolicy(.regular)
        #if COMBO_TEST_HOST
        // The isolated AppKit host has no product Settings scene.
        if settingsAction == nil && settings == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: SettingsLayout.width, height: SettingsLayout.height),
                                  styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            let hosting = NSHostingView(rootView: settingsWindow.settingsView())
            hosting.sizingOptions = []
            window.contentView = hosting
            configureSettingsWindow(window)
        }
        #endif
        if let settingsAction {
            settingsRequested = false
            settingsAction()
        } else if settings == nil {
            settingsRequested = true
            return
        }
        NSApp.activate(ignoringOtherApps: true)
        if settings?.isMiniaturized == true { settings?.deminiaturize(nil) }
        settings?.makeKeyAndOrderFront(nil)
    }

    func configureSettingsWindow(_ window: NSWindow) {
        settingsWindow.configure(window, appearance: selectedAppearance) { [weak self] in self?.windowWillClose($0) }
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow, window === settings else { return }
        NSApp.setActivationPolicy(.accessory)
        store.scene = .live
        // Restore after AppKit finishes closing the settings window and handing off key status.
        DispatchQueue.main.async { [weak self] in
            guard let self, self.returnToPanelAfterSettings, self.settings?.isVisible != true else { return }
            self.returnToPanelAfterSettings = false
            if !self.store.panelVisible { self.togglePanel() }
            self.panel?.makeKeyAndOrderFront(nil)
            self.store.panelSettingsFocusRequested = true
        }
    }
}
