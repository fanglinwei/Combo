import AppKit
import SwiftUI
import Combine

extension NSStatusBarButton {
    var screenFrame: NSRect? {
        guard let window, window.frame.height > 0 else { return nil }
        return window.convertToScreen(convert(bounds, to: nil))
    }
}

@MainActor final class MenuBarController: NSObject {
    private let store: Store
    private weak var button: NSStatusBarButton?
    private var trackingArea: NSTrackingArea?
    private var subscriptions = Set<AnyCancellable>()
    private var animator: Timer?
    private var iconTransition = IconTransition()
    private var bottomTransition = BottomTransition()
    private var panelHighlight = PanelHighlightTransition()
    private var pointerWindow: NSPanel?
    private var hoverWindow: NSPanel?
    private var hoverTask: Task<Void, Never>?
    private var statusSummary = MenuBarSummary(rows: [])

    var appearance: NSAppearance? {
        didSet {
            hoverWindow?.appearance = appearance
            pointerWindow?.appearance = appearance
        }
    }

    init(store: Store) {
        self.store = store
    }

    func start(button: NSStatusBarButton) {
        self.button = button
        button.wantsLayer = true
        button.layer?.cornerRadius = 12
        let area = NSTrackingArea(rect: .zero, options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect],
                                  owner: self, userInfo: nil)
        trackingArea = area
        button.addTrackingArea(area)
        store.objectWillChange.receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.updateIcon() }
            .store(in: &subscriptions)
        store.$menuBarPointer.removeDuplicates().receive(on: DispatchQueue.main)
            .sink { [weak self] show in self?.updatePointer(show) }
            .store(in: &subscriptions)
        updateIcon()
    }

    func stop() {
        subscriptions.removeAll()
        animator?.invalidate()
        animator = nil
        hideHover()
        pointerWindow?.orderOut(nil)
        if let trackingArea { button?.removeTrackingArea(trackingArea) }
        trackingArea = nil
        button = nil
    }

    func updateIcon() {
        guard button != nil else { return }
        let s = store.snapshot
        let now = ProcessInfo.processInfo.systemUptime
        let reducedMotion = s.reducedMotion || store.reduceMotion
        iconTransition.update(IconContent(s), at: now, reducedMotion: reducedMotion, active: store.screenActive)
        bottomTransition.update(s, animate: store.animate, at: now,
                                reducedMotion: reducedMotion, active: store.screenActive)
        panelHighlight.update(active: store.panelVisible, animate: store.animate, at: now,
                              reducedMotion: reducedMotion)
        if !canShowHover { hideHover() }
        if updateSummary(for: s), hoverWindow?.isVisible == true { showHover() }
        drawIcon(s, at: now)
    }

    private func updateSummary(for snapshot: Snapshot) -> Bool {
        let summary = store.menuBarSummary(for: snapshot)
        guard statusSummary != summary else { return false }
        statusSummary = summary
        button?.setAccessibilityLabel(summary.accessibilityLabel)
        return true
    }

    private func drawIcon(_ s: Snapshot, at now: TimeInterval) {
        guard let button else { return }
        let transitioning = (iconTransition.isAnimating(at: now) || bottomTransition.isAnimating(at: now)
                             || panelHighlight.isAnimating(at: now)) && store.screenActive
        let playing = s.playing && store.animate && !s.silenced && !s.adjusting
        let animated = store.screenActive && !s.reducedMotion && !store.reduceMotion && (playing || s.wifiConnecting)
        if transitioning || animated {
            let interval = transitioning ? 1.0 / 60 : 0.05
            if animator?.timeInterval != interval {
                animator?.invalidate()
                let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
                    MainActor.assumeIsolated {
                        guard let self else { return }
                        self.drawIcon(self.store.snapshot, at: ProcessInfo.processInfo.systemUptime)
                    }
                }
                RunLoop.main.add(timer, forMode: .common)
                animator = timer
            }
        } else { animator?.invalidate(); animator = nil }
        let phase = store.reduceMotion ? 0.3 : now / 1.2
        let dark = button.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let image = IconRenderer.image(s, animate: store.animate, size: 22, phase: phase, dark: dark,
                                       transition: iconTransition.frame(at: now), bottomProgress: bottomTransition.value(at: now))
        image.isTemplate = false
        button.image = image
        let highlight = panelHighlight.value(at: now)
        button.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.22 * highlight).cgColor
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

    func hideHover() {
        hoverTask?.cancel()
        hoverTask = nil
        if store.hoverVisible { store.hoverVisible = false }
        if hoverWindow?.isVisible == true {
            hoverWindow?.orderOut(nil)
            hoverWindow?.contentView = nil
        }
    }

    private func showHover() {
        guard canShowHover, NSEvent.pressedMouseButtons == 0,
              let anchor = button?.screenFrame, anchor.contains(NSEvent.mouseLocation),
              let screen = button?.window?.screen else { hideHover(); return }
        if !store.hoverVisible {
            store.audio.bluetoothPermission.refresh()
            store.hoverVisible = true
            _ = updateSummary(for: store.snapshot)
        }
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
        window.appearance = appearance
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
        guard let button, let anchorWindow = button.window,
              let screen = anchorWindow.screen ?? NSScreen.main else { return }
        // 状态栏窗口落位前 frame 高度为 0，此时窗口内坐标还换不成屏幕坐标。
        guard let anchor = button.screenFrame else {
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
}
