import AppKit
import SwiftUI
import Combine

final class ComboPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

struct HoverPlayback: View {
    let text: String
    let animateBars: Bool
    let color: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var started = Date()
    private static let gap: CGFloat = 28

    static func offset(elapsed: TimeInterval, width: CGFloat) -> CGFloat {
        -(max(0, elapsed - 1.2) * 28).truncatingRemainder(dividingBy: width + gap)
    }

    var body: some View {
        let font = NSFont.systemFont(ofSize: 12, weight: .medium)
        let width = ceil((text as NSString).size(withAttributes: [.font: font]).width)
        let title = Text(verbatim: text).font(Font(font))
        HStack(spacing: 7) {
            TimelineView(.animation(minimumInterval: 0.05, paused: reduceMotion || !animateBars)) { timeline in
                let phase = reduceMotion || !animateBars ? 0.3 : timeline.date.timeIntervalSinceReferenceDate / 1.2
                HStack(spacing: 1.5) {
                    ForEach(0..<4) { i in
                        Capsule().frame(width: 2, height: IconRenderer.playbackBarHeight(i, phase: phase) * 0.7)
                    }
                }
                .foregroundStyle(.white).frame(width: 18, height: 18)
                .background(color, in: RoundedRectangle(cornerRadius: 5))
            }.accessibilityHidden(true)
            if reduceMotion {
                title.lineLimit(4).fixedSize(horizontal: false, vertical: true)
            } else {
                GeometryReader { proxy in
                    if width > proxy.size.width {
                        TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                            let offset = Self.offset(elapsed: timeline.date.timeIntervalSince(started), width: width)
                            HStack(spacing: Self.gap) {
                                title.frame(width: width, alignment: .leading)
                                title.frame(width: width, alignment: .leading)
                            }
                            .fixedSize()
                            .offset(x: offset)
                            .frame(width: proxy.size.width, alignment: .leading)
                            .mask(LinearGradient(stops: [
                                .init(color: offset < -1 ? .clear : .black, location: 0),
                                .init(color: .black, location: 0.045),
                                .init(color: .black, location: 0.94),
                                .init(color: .clear, location: 1)
                            ], startPoint: .leading, endPoint: .trailing))
                        }
                    } else {
                        title
                    }
                }
                .frame(height: 16).lineLimit(1).clipped()
            }
        }
        .accessibilityElement(children: .ignore).accessibilityLabel(Text(verbatim: text))
    }
}

struct MenuBarSummaryView: View {
    let summary: MenuBarSummary
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    private var palette: ComboPalette { .standard(isDark: colorScheme == .dark) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let track = summary.track {
                HoverPlayback(text: track.isEmpty ? L("正在播放") : track, animateBars: summary.animateBars, color: palette.iconRed)
                    .id(track)
                Divider()
            }
            if !summary.hint.isEmpty {
                Text(verbatim: summary.hint)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(summary.rows, id: \.title) { row in
                HStack(spacing: 7) {
                    icon(row.kind)
                    Text(verbatim: row.title)
                        .foregroundStyle(contrast == .increased ? palette.primaryText : palette.mutedText)
                        .fixedSize()
                    if case .output(_, let volume) = row.kind {
                        Text(verbatim: row.value).lineLimit(1).truncationMode(.middle)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                        Text(verbatim: volume).fontWeight(.medium).monospacedDigit().fixedSize()
                    } else {
                        Text(verbatim: row.value)
                            .fontWeight(.medium).monospacedDigit()
                            .multilineTextAlignment(.trailing)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
            }
        }
        .font(.callout).foregroundStyle(palette.primaryText)
        .frame(width: 236, alignment: .leading)
        .padding(.horizontal, 13).padding(.vertical, 11)
        .background(LinearGradient(colors: [palette.canvasTop, palette.canvasBottom], startPoint: .top, endPoint: .bottom),
                    in: RoundedRectangle(cornerRadius: 13))
    }

    private func icon(_ kind: MenuBarSummary.Kind) -> CategoryIcon {
        switch kind {
        case .battery: CategoryIcon(symbol: PanelSection.battery.symbol, color: palette.iconGreen, size: 18)
        case .network(let route): CategoryIcon(symbol: networkGlyph(route), color: palette.iconBlue, size: 18)
        case .output(let muted, _): CategoryIcon(symbol: muted ? "speaker.slash.fill" : PanelSection.sound.symbol, color: palette.iconPurple, size: 18)
        case .headphones: CategoryIcon(symbol: "headphones", color: palette.iconPurple, size: 18)
        }
    }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuItemValidation {
    let store: Store

    private let panelWorkspaceNotifications: NotificationCenter
    private let monitorsGlobalPanelClicks: Bool

    override convenience init() {
        self.init(store: nil)
    }

    init(store: Store?, panelWorkspaceNotifications: NotificationCenter = NSWorkspace.shared.notificationCenter,
         monitorsGlobalPanelClicks: Bool = true) {
        self.store = store ?? Store()
        self.panelWorkspaceNotifications = panelWorkspaceNotifications
        self.monitorsGlobalPanelClicks = monitorsGlobalPanelClicks
        super.init()
    }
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
    private var pointerWindow: NSPanel?
    private var hoverWindow: NSPanel?
    private var hoverTask: Task<Void, Never>?
    private var statusSummary = MenuBarSummary(rows: [])
    private var pointerChange: AnyCancellable?
    private var detailChange: AnyCancellable?
    private var escapeMonitor: Any?
    private var panelAnimation: Task<Void, Never>?
    var settings: NSWindow?
    private var settingsAction: (() -> Void)?
    private var settingsRequested = false
    private var returnToPanelAfterSettings = false
    private var settingsClose: AnyCancellable?
    private var settingsResize: AnyCancellable?
    private var settingsContentHeight: CGFloat?
    private var guideContentHeight: CGFloat?
    private var settingsTargetFrame: NSRect?
    /// 引导这一步要不要压在别人上面；真正的层级由 applyGuideLevel 结合前台应用决定。
    private var guideWantsTop = false
    private var settingsFrameBeforeGuide: NSRect?
    private var activationObserver: NSObjectProtocol?
    var change: AnyCancellable?
    private var appearanceChange: AnyCancellable?
    private var languageChange: AnyCancellable?
    var animator: Timer?
    private var iconTransition = IconTransition()
    private var bottomTransition = BottomTransition()
    private var panelHighlight = PanelHighlightTransition()
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        AppUpdater.shared.start()
        #if COMBO_TEST_HOST
        buildApplicationMenu()
        #endif
        status = NSStatusBar.system.statusItem(withLength: 30)
        status.button?.target = self; status.button?.action = #selector(statusItemClicked)
        status.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        status.button?.wantsLayer = true
        status.button?.layer?.cornerRadius = 12
        status.button?.addTrackingArea(NSTrackingArea(rect: .zero, options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect],
                                                     owner: self, userInfo: nil))
        change = store.objectWillChange.sink { [weak self] _ in DispatchQueue.main.async { self?.updateIcon() } }
        detailChange = store.$detailSection.removeDuplicates().sink { [weak self] section in
            DispatchQueue.main.async { self?.updatePanelSection(section) }
        }
        pointerChange = store.$menuBarPointer.removeDuplicates().sink { [weak self] show in
            DispatchQueue.main.async { self?.updatePointer(show) }
        }
        appearanceChange = NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification, object: UserDefaults.standard)
            .sink { [weak self] _ in DispatchQueue.main.async { self?.updateWindowAppearance() } }
        languageChange = Localization.shared.$language.dropFirst()
            .sink { [weak self] _ in DispatchQueue.main.async { self?.updateLanguage() } }
        // 切到系统设置时把引导让下去；切回 Combo 再抬起来。
        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            let active = (note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier
            Task { @MainActor in self?.applyGuideLevel(active: active) }
        }
        store.shortcuts.onPress = { [weak self] action in self?.performShortcut(action) }
        store.shortcuts.start()
        updateIcon()
        let showSettings = OnboardingState.showsGuide() || CommandLine.arguments.contains("--settings")
        if showSettings {
            openSettings()
        }
    }
    private var selectedAppearance: NSAppearance? {
        (ComboAppearance(rawValue: UserDefaults.standard.string(forKey: "appearanceMode") ?? "") ?? .system).nsAppearance
    }
    func updateWindowAppearance() {
        let appearance = selectedAppearance
        settings?.appearance = appearance
        panel?.appearance = appearance
        hoverWindow?.appearance = appearance
    }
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
        updateIcon()
    }
    func updateIcon() {
        guard status != nil else { return }
        let s = store.snapshot
        let now = ProcessInfo.processInfo.systemUptime
        iconTransition.update(IconContent(s), at: now,
                              reducedMotion: s.reducedMotion || store.reduceMotion, active: store.screenActive)
        bottomTransition.update(s, animate: store.animate, at: now,
                                reducedMotion: s.reducedMotion || store.reduceMotion, active: store.screenActive)
        panelHighlight.update(active: store.panelVisible, animate: store.animate, at: now,
                              reducedMotion: s.reducedMotion || store.reduceMotion)
        let summary = store.menuBarSummary
        if !canShowHover { hideHover() }
        if statusSummary != summary {
            statusSummary = summary
            status.button?.setAccessibilityLabel(summary.accessibilityLabel)
            if hoverWindow?.isVisible == true { showHover() }
        }
        drawIcon()
    }
    func drawIcon() {
        let s = store.snapshot
        let now = ProcessInfo.processInfo.systemUptime
        let transitioning = (iconTransition.isAnimating(at: now) || bottomTransition.isAnimating(at: now)
                             || panelHighlight.isAnimating(at: now)) && store.screenActive
        let playing = s.playing && store.animate && !s.silenced && !s.adjusting && !s.reducedMotion && !store.reduceMotion && store.screenActive
        let interval = transitioning ? 1.0 / 60 : 0.05
        let connecting = s.wifiConnecting && !s.reducedMotion && !store.reduceMotion && store.screenActive
        if transitioning || playing || connecting {
            if animator?.timeInterval != interval {
                animator?.invalidate()
                let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in Task { @MainActor in self?.drawIcon() } }
                RunLoop.main.add(timer, forMode: .common)
                animator = timer
            }
        } else { animator?.invalidate(); animator = nil }
        let phase = store.reduceMotion ? 0.3 : now / 1.2
        let image = IconRenderer.image(s, animate: store.animate, size: 22, phase: phase, dark: status.button?.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua,
                                       transition: iconTransition.frame(at: now), bottomProgress: bottomTransition.value(at: now))
        image.isTemplate = false
        status.button?.image = image
        let highlight = panelHighlight.value(at: now)
        status.button?.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.22 * highlight).cgColor
    }
    private func performShortcut(_ action: PanelShortcut) {
        guard store.screenActive, !store.permissionPromptActive, NSApp.modalWindow == nil else { return }
        switch action.command(visible: store.panelVisible, section: store.detailSection) {
        case .close: closePanel()
        case .show(let section):
            if !store.panelVisible {
                guard let window = status.button?.window, window.isOnActiveSpace,
                      let screen = window.screen, let anchor = statusAnchor, screen.frame.intersects(anchor) else { return }
                store.detailSection = section
                togglePanel()
            } else {
                store.detailSection = section
            }
            panel?.makeKeyAndOrderFront(nil)
        }
    }
    @objc func statusItemClicked() {
        hideHover()
        if let event = NSApp.currentEvent,
           event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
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
        store.detailSection = section
        if !store.panelVisible { togglePanel() }
        panel?.makeKeyAndOrderFront(nil)
    }

    private var statusAnchor: NSRect? {
        guard let button = status?.button, let window = button.window, window.frame.height > 0 else { return nil }
        return window.convertToScreen(button.convert(button.bounds, to: nil))
    }

    private func panelFrame(in visible: NSRect, height: CGFloat) -> NSRect {
        menuBarPanelFrame(anchor: statusAnchor, size: NSSize(width: PanelView.width, height: height), visible: visible)
    }

    @objc func togglePanel() {
        hideHover()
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
    private func updatePanelFrame(animated: Bool = false) {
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
    var canShowHover: Bool {
        store.screenActive && !store.panelVisible && !store.menuBarPointer
    }

    @objc(mouseEntered:) func mouseEntered(with event: NSEvent) {
        guard canShowHover else { return }
        hoverTask?.cancel()
        hoverTask = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(450)) } catch { return }
            self?.showHover()
        }
    }

    @objc(mouseExited:) func mouseExited(with event: NSEvent) { hideHover() }

    private func hideHover() {
        hoverTask?.cancel()
        hoverTask = nil
        if hoverWindow?.isVisible == true {
            hoverWindow?.orderOut(nil)
            hoverWindow?.contentView = nil
        }
    }

    private func showHover() {
        guard canShowHover, NSEvent.pressedMouseButtons == 0,
              let anchor = statusAnchor, anchor.contains(NSEvent.mouseLocation),
              let screen = status.button?.window?.screen else { hideHover(); return }
        let window = hoverWindow ?? makeCalloutPanel()
        window.hidesOnDeactivate = false
        hoverWindow = window
        let view = MenuBarSummaryView(summary: statusSummary)
        let content: NSHostingView<MenuBarSummaryView>
        if let current = window.contentView as? NSHostingView<MenuBarSummaryView> {
            current.rootView = view
            content = current
        } else {
            content = NSHostingView(rootView: view)
            window.contentView = content
        }
        let frame = menuBarPanelFrame(anchor: anchor, size: content.fittingSize, visible: screen.visibleFrame)
        window.setFrame(frame, display: true)
        window.orderFrontRegardless()
    }

    private func makeCalloutPanel() -> NSPanel {
        let window = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.appearance = selectedAppearance
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.level = .floating
        window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        window.ignoresMouseEvents = true
        return window
    }

    /// 欢迎页的贴边浮层：落在真实状态栏图标正下方，忽略鼠标事件、不抢焦点，只负责指路。
    /// 状态栏窗口在启动后一拍才落位，太早读到的是零高度占位 frame，所以要等它有效再放。
    private func updatePointer(_ show: Bool, attempt: Int = 0) {
        guard show else {
            pointerWindow?.orderOut(nil)
            return
        }
        guard let button = status.button, let anchorWindow = button.window,
              let screen = anchorWindow.screen ?? NSScreen.main else { return }
        // 状态栏窗口落位前 frame 高度为 0，此时窗口内坐标还换不成屏幕坐标。
        guard let anchor = statusAnchor else {
            guard attempt < 20 else { return }
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(250))
                guard let self, self.store.menuBarPointer else { return }
                self.updatePointer(true, attempt: attempt + 1)
            }
            return
        }
        let size = NSSize(width: 240, height: 68)
        let frame = NSRect(origin: calloutOrigin(anchor: anchor, size: size, visible: screen.visibleFrame), size: size)
        let pointer = pointerWindow ?? makeCalloutPanel()
        pointerWindow = pointer
        if !pointer.isVisible {
            pointer.contentView = NSHostingView(rootView: MenuBarCallout(reduceMotion: store.reduceMotion))
        }
        pointer.setFrame(frame, display: false)
        pointer.orderFront(nil)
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
            MainActor.assumeIsolated { self?.dismissPanelAutomatically(interactionInside: false) }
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
        if let button = status?.button, let anchor = button.window,
           anchor.convertToScreen(button.convert(button.bounds, to: nil)).contains(point) { return }
        dismissPanelAutomatically(interactionInside: false)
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
        dismissPanelAutomatically(interactionInside: false)
    }

    private func dismissPanelAutomatically(interactionInside: Bool) {
        guard shouldDismissPanel(panelVisible: store.panelVisible,
                                 permissionPrompt: store.permissionPromptActive || NSApp.modalWindow != nil,
                                 interactionInside: interactionInside) else { return }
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
            let hosting = NSHostingView(rootView: settingsView())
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

    func settingsView() -> SettingsView {
        SettingsView(store: store, closeGuide: { [weak self] in
            self?.settings?.close()
        }, contentHeightChanged: { [weak self] height in
            self?.updateSettingsContentHeight(height)
        }, guideHeightChanged: { [weak self] height in
            self?.guideContentHeight = height
            DispatchQueue.main.async { [weak self] in self?.updateSettingsLayout() }
        }) { [weak self] onTop in
            self?.setGuideOnTop(onTop)
        }
    }

    private func setGuideOnTop(_ onTop: Bool) {
        if onTop && !guideWantsTop { settingsFrameBeforeGuide = settings?.frame }
        guideWantsTop = onTop
        // TabView installs or removes its native toolbar during the current layout pass.
        DispatchQueue.main.async { [weak self] in self?.updateSettingsLayout() }
    }

    func updateSettingsContentHeight(_ height: CGFloat) {
        settingsContentHeight = height
        // Geometry reporting runs inside SwiftUI layout; resize after that pass completes.
        DispatchQueue.main.async { [weak self] in self?.updateSettingsLayout() }
    }

    func updateSettingsLayout() {
        guard let window = settings else { return }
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
        applyGuideLevel(window)
    }

    func configureSettingsWindow(_ window: NSWindow) {
        guard settings !== window else { return }
        window.appearance = selectedAppearance
        window.title = L("Combo 设置")
        window.titlebarAppearsTransparent = true
        window.styleMask.insert([.miniaturizable, .resizable])
        window.minSize = NSSize(width: SettingsLayout.width, height: SettingsLayout.minHeight)
        window.setFrame(NSRect(x: 0, y: 0, width: SettingsLayout.width, height: SettingsLayout.height), display: false)
        window.center()
        settings = window
        settingsTargetFrame = nil
        // Keep SwiftUI's window delegate; observe closing without replacing it.
        settingsClose = NotificationCenter.default.publisher(for: NSWindow.willCloseNotification, object: window)
            .sink { [weak self] notification in self?.windowWillClose(notification) }
        settingsResize = NotificationCenter.default.publisher(for: NSWindow.didResizeNotification, object: window)
            .sink { [weak self] _ in
                DispatchQueue.main.async { [weak self] in self?.updateSettingsLayout() }
            }
        NSApp.setActivationPolicy(.regular)
        updateSettingsLayout()
    }
    func applicationDidBecomeActive(_ notification: Notification) { Localization.shared.refresh(); store.refresh(); applyGuideLevel() }

    /// 引导平时压在最上层；只要“系统设置”在前台就让位——这一刻用户的任务在那一边，不该被引导盖住。
    private func applyGuideLevel(_ window: NSWindow? = nil, active: String? = nil) {
        guard let window = window ?? settings else { return }
        let front = active ?? NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        let onTop = guideWantsTop && front != "com.apple.systempreferences"
        window.level = onTop ? .floating : .normal
        window.collectionBehavior = onTop ? [.moveToActiveSpace, .fullScreenAuxiliary] : []
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { openSettings(); return true }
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
    func applicationWillTerminate(_ notification: Notification) {
        hideHover()
        store.shortcuts.stop()
        languageChange?.cancel()
        detailChange?.cancel()
        settingsAction = nil
        settingsRequested = false
        returnToPanelAfterSettings = false
        settingsClose?.cancel()
        panelAnimation?.cancel()
        if let escapeMonitor { NSEvent.removeMonitor(escapeMonitor); self.escapeMonitor = nil }
        stopPanelDismissalMonitoring()
        if let activationObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(activationObserver)
            self.activationObserver = nil
        }
        animator?.invalidate()
        store.stop()
    }
}
