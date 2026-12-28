import Testing
import Foundation
import AppKit
@testable import ComboTestHost

extension IntegrationTests {
    struct PanelMotionTests {
        @Test
        @MainActor
        func testLargeContentRefreshInterruptsSmallResizeAnimation() async throws {
            let fixture = PanelTestCase()
            defer { fixture.cleanUp() }
            let delegate = try await fixture.makeDelegate()
            try await fixture.open(delegate)
            let panel = try #require(delegate.panel)
            delegate.store.reduceMotion = true
            delegate.updatePanelHeight(450)
            try await Task.sleep(for: .milliseconds(50))
            delegate.store.reduceMotion = false
            delegate.updatePanelHeight(400)
            try await Task.sleep(for: .milliseconds(30))
            delegate.updatePanelHeight(800)
            try await Task.sleep(for: .milliseconds(350))
            let visible = try #require(panel.screen?.visibleFrame)
            let button = try #require(delegate.status.button)
            let statusWindow = try #require(button.window)
            let anchor = statusWindow.convertToScreen(button.convert(button.bounds, to: nil))
            let top = min(visible.maxY, anchor.minY) - 8
            #expect(abs(panel.frame.height - min(800, top - visible.minY - 8)) < 1,
                    "An earlier empty-result resize must not overwrite the restored device list's height: \(panel.frame)")
            #expect(abs(panel.frame.maxY - top) < 1)
            let expectedX = min(max(anchor.midX - panel.frame.width / 2, visible.minX + 8), visible.maxX - panel.frame.width - 8)
            #expect(abs(panel.frame.minX - expectedX) < 1)

            delegate.store.reduceMotion = true
            delegate.updatePanelHeight(450)
            try await Task.sleep(for: .milliseconds(50))
            delegate.store.reduceMotion = false
            delegate.updatePanelHeight(400)
            delegate.updatePanelHeight(450)
            try await Task.sleep(for: .milliseconds(350))
            #expect(abs(panel.frame.height - 450) < 1,
                    "Restoring the current frame before the first animation tick must cancel the pending shrink")
        }

        @Test
        @MainActor
        func testEntranceGrowthReversalAndReducedMotion() async throws {
            let fixture = PanelTestCase()
            defer { fixture.cleanUp() }
            let delegate = try await fixture.makeDelegate()
            delegate.store.reduceMotion = false

            delegate.togglePanel()
            delegate.store.reduceMotion = false
            try await Task.sleep(for: .milliseconds(60))
            let panel = try #require(delegate.panel)
            #expect(!delegate.store.panelExpanded, "AirPods information must wait until the entrance finishes")
            let deadline = Date().addingTimeInterval(2)
            while panel.alphaValue == 0 && Date() < deadline { try await Task.sleep(for: .milliseconds(10)) }
            #expect(panel.alphaValue > 0, "A measured panel must begin revealing within two seconds")
            let firstHeight = panel.frame.height
            try await Task.sleep(for: .milliseconds(450))
            #expect(abs(panel.frame.height - firstHeight) < 1,
                   "First opening must measure its height before becoming visible: first=\(firstHeight), final=\(panel.frame.height)")
            #expect(panel.isVisible && panel.alphaValue > 0.99 && delegate.store.panelExpanded)
            let hosting = panel.contentView
            let beforeGrowth = panel.frame
            var resizeFrames: [NSRect] = []
            let resizeObserver = NotificationCenter.default.addObserver(forName: NSWindow.didResizeNotification, object: panel, queue: .main) { _ in
                MainActor.assumeIsolated { resizeFrames.append(panel.frame) }
            }
            defer { NotificationCenter.default.removeObserver(resizeObserver) }
            delegate.store.message = "Panel resize test"
            var sampledFrames: [NSRect] = []
            var sampleTimes: [Double] = []
            let started = ProcessInfo.processInfo.systemUptime
            for _ in 0..<20 {
                try await Task.sleep(for: .milliseconds(15))
                sampledFrames.append(panel.frame)
                sampleTimes.append(ProcessInfo.processInfo.systemUptime - started)
            }
            NotificationCenter.default.removeObserver(resizeObserver)
            // Native resize notifications preserve intermediate frames if the async sampler resumes late.
            let growthFrames = sampledFrames + resizeFrames
            let trace = "before=\(beforeGrowth)\nsampleTimes=\(sampleTimes)\nsamples=\(sampledFrames)\nresizeEvents=\(resizeFrames)\nfinal=\(panel.frame)"
            Attachment.record(Data(trace.utf8), named: "panel-growth-frames.txt")
            let grown = panel.frame
            #expect(grown.height > beforeGrowth.height, "Late content must increase the native window height")
            #expect(growthFrames.contains { $0.height > beforeGrowth.height + 0.5 && $0.height < grown.height - 0.5 },
                   "Height changes must pass through intermediate frames instead of jumping")
            #expect(growthFrames.allSatisfy { abs($0.maxY - beforeGrowth.maxY) < 1 },
                   "The top edge must remain fixed during height growth")
            delegate.store.message = ""
            try await Task.sleep(for: .milliseconds(300))
            let resting = panel.frame

            delegate.togglePanel()
            #expect(delegate.store.panelExpanded, "Closing must preserve expanded content until the window is hidden")
            try await Task.sleep(for: .milliseconds(35))
            #expect(abs(panel.frame.minX - resting.minX) < 1, "Dismissal fades in place")
            delegate.togglePanel()
            #expect(delegate.store.panelExpanded, "Reversing a close must preserve already expanded content")
            #expect(delegate.store.panelVisible && delegate.panel === panel && panel.contentView === hosting,
                   "Reopening during close must reuse the live window and card state")
            try await Task.sleep(for: .milliseconds(450))
            #expect(panel.isVisible && panel.alphaValue > 0.99 && delegate.store.panelExpanded && abs(panel.frame.minX - resting.minX) < 1,
                   "A stale close completion must not hide a reopened panel: visible=\(panel.isVisible), alpha=\(panel.alphaValue), expanded=\(delegate.store.panelExpanded), panelVisible=\(delegate.store.panelVisible), frame=\(panel.frame), resting=\(resting), reduced=\(delegate.store.reduceMotion)")

            delegate.togglePanel()
            try await Task.sleep(for: .milliseconds(35))
            delegate.togglePanel()
            try await Task.sleep(for: .milliseconds(35))
            delegate.togglePanel()
            try await Task.sleep(for: .milliseconds(35))
            #expect(panel.isVisible && delegate.store.panelExpanded, "Only the latest dismissal may hide the panel")
            try await Task.sleep(for: .milliseconds(500))
            #expect(!panel.isVisible)
            delegate.togglePanel()
            try await Task.sleep(for: .milliseconds(600))
            #expect(panel.isVisible && panel.alphaValue > 0.99 && abs(panel.frame.minX - resting.minX) < 1,
                   "Reopening a fully closed panel must restore its original screen and finish revealing")

            delegate.store.reduceMotion = true
            delegate.togglePanel()
            try await Task.sleep(for: .milliseconds(35))
            #expect(panel.isVisible && abs(panel.frame.minX - resting.minX) < 1,
                   "Reduced-motion close must fade in place instead of cutting or travelling")
            try await Task.sleep(for: .milliseconds(180))
            #expect(!panel.isVisible)
            #expect(!delegate.store.panelExpanded, "Expanded content must reset after the window is hidden")
            delegate.togglePanel()
            // Opening refreshes the system preference. Override only this test's Store before reveal.
            delegate.store.reduceMotion = true
            try await Task.sleep(for: .milliseconds(35))
            let reducedStart = try #require(delegate.panel).frame
            try await Task.sleep(for: .milliseconds(200))
            #expect(panel.isVisible && panel.alphaValue > 0.99 && abs(panel.frame.minX - reducedStart.minX) < 1,
                   "Reduced opening: visible=\(panel.isVisible), alpha=\(panel.alphaValue), x=\(reducedStart.minX)→\(panel.frame.minX), reduced=\(delegate.store.reduceMotion)")
            #expect(delegate.store.panelExpanded, "Reduced motion must also signal entrance completion")
            #expect(Motion.panelDismiss < Motion.panelReveal && Motion.panelReveal <= 0.22)

            // 不启动网络浏览器或要求前台焦点，模拟等待中的系统授权窗口。
            fixture.permissionVisible = true
            #expect(delegate.store.permissionPromptActive)
            delegate.handlePanelMouseDown(at: CGPoint(x: -10000, y: -10000))
            try await Task.sleep(for: .milliseconds(300))
            #expect(delegate.store.panelVisible, "Local-network permission must preserve the panel")
            fixture.permissionVisible = false
            #expect(!delegate.store.permissionPromptActive)
        }
    }
}
