import AppKit
import SwiftUI

enum OnboardingLayout {
    static let width: CGFloat = 600
    static let height: CGFloat = 484
}

struct OnboardingView: View {
    @ObservedObject private var localization = Localization.shared
    @ObservedObject var store: Store
    @ObservedObject var battery: BatteryStore
    let dismiss: () -> Void
    let contentHeightChanged: (CGFloat) -> Void
    @State private var helpExpanded = false
    @State private var triedPanel = false
    @FocusState private var primaryFocused: Bool
    @Environment(\.comboPalette) private var palette
    @Environment(\.colorSchemeContrast) private var contrast

    init(store: Store, contentHeightChanged: @escaping (CGFloat) -> Void = { _ in }, dismiss: @escaping () -> Void) {
        self.store = store
        self.battery = store.battery
        self.dismiss = dismiss
        self.contentHeightChanged = contentHeightChanged
    }

    private var pointerWanted: Bool { !store.panelVisible }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: 16) {
                    Image(nsImage: brandImage).resizable().frame(width: 52, height: 52).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(L("开始使用 Combo")).font(.system(size: 22, weight: .semibold))
                        Text(battery.hasInternalBattery ? L("一个图标，查看 Wi‑Fi、电池和声音") : L("一个图标，查看 Wi‑Fi 和声音"))
                            .font(.system(size: 13)).foregroundStyle(palette.mutedText)
                    }
                }
                VStack(alignment: .leading, spacing: 12) {
                    Text(L("它只占菜单栏右上角的一个位置：点一下打开面板，再点一下收起。"))
                    menuBarMock
                }
                instruction
                VStack(spacing: 0) {
                    separator
                    DisclosureGroup(isExpanded: $helpExpanded) {
                        Text(L("找不到图标时，可以按住 Command 拖动调整它在菜单栏中的位置。"))
                            .font(.system(size: 12)).foregroundStyle(palette.mutedText)
                    } label: {
                        HStack(spacing: 11) {
                            CategoryIcon(symbol: "menubar.rectangle", color: palette.iconSlate)
                            Text(L("找不到菜单栏图标？"))
                        }
                    }
                    .disclosureGroupStyle(SettingsHelpDisclosureStyle(reduceMotion: store.reduceMotion))
                    .accessibilityIdentifier("onboarding-help")
                    separator
                }
                HStack(spacing: 16) {
                    Text(L("隐藏系统图标与其他说明，统一在“设置 → 关于”中查看。"))
                        .font(.system(size: 11)).foregroundStyle(palette.mutedText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button(action: dismiss) {
                        Text(L("开始使用")).frame(minWidth: 72)
                    }
                    .buttonStyle(PanelButtonStyle(prominent: true))
                    .keyboardShortcut(.defaultAction).focused($primaryFocused)
                }
            }
            .padding(.horizontal, 30).padding(.top, 26).padding(.bottom, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeightChanged($0) }
        }
        .scrollBounceBehavior(.basedOnSize)
        .accessibilityElement(children: .contain)
        .defaultFocus($primaryFocused, true)
        .onAppear { store.menuBarPointer = pointerWanted; triedPanel = store.panelVisible; primaryFocused = true }
        .onChange(of: pointerWanted) { _, wanted in store.menuBarPointer = wanted }
        .onChange(of: store.panelVisible) { _, visible in if visible { triedPanel = true } }
        .onDisappear { store.menuBarPointer = false }
    }

    @ViewBuilder private var separator: some View {
        if contrast == .increased { Divider() }
        else { Rectangle().fill(palette.separator).frame(height: 0.5) }
    }

    private var instruction: some View {
        HStack(spacing: 11) {
            CategoryIcon(symbol: triedPanel ? "checkmark" : "arrow.up.right",
                         color: triedPanel ? palette.iconGreen : palette.iconBlue)
            VStack(alignment: .leading, spacing: 3) {
                Text(store.panelVisible ? L("面板已打开。再点一次图标可以收起。") :
                        triedPanel ? L("面板已收起，随时可以再次打开") : L("点一下菜单栏里的 Combo 图标试试。"))
                    .font(.system(size: 13, weight: .semibold))
                Text(triedPanel ? L("准备好后，点击「开始使用」结束引导。") : L("面板会从图标下方展开。"))
                    .font(.system(size: 12)).foregroundStyle(palette.mutedText)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("onboarding-instruction")
    }

    private var menuBarMock: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 14) {
                Text(L("菜单栏右上角")).font(.system(size: 11, weight: .semibold))
                Spacer(minLength: 0)
                Image(systemName: "wifi")
                if battery.hasInternalBattery { Image(systemName: "battery.75percent") }
                Image(systemName: "speaker.wave.2.fill")
                HStack(spacing: 9) {
                    ComboIcon(snapshot: store.snapshot, animate: store.animate, size: 22, previewScene: store.scene)
                    Text("Combo").font(.system(size: 12, weight: .medium))
                }
            }
            .font(.system(size: 13))
            .padding(.horizontal, 12).padding(.vertical, 6).frame(maxWidth: 360)
            .background(palette.previewSurface, in: RoundedRectangle(cornerRadius: 9))
            .frame(maxWidth: .infinity).padding(16)
            .background(palette.inset, in: RoundedRectangle(cornerRadius: 14))
            Text(L("菜单栏中其余图标仅作示意，实际排列由系统决定。"))
                .font(.system(size: 11)).foregroundStyle(palette.mutedText).frame(minHeight: 17, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(L("菜单栏示意：Combo 图标位于系统图标右侧。"))
    }
}

/// 指向真实菜单栏图标的浮层。窗口本身忽略鼠标事件，这里只画箭头和一句话。
struct MenuBarCallout: View {
    let reduceMotion: Bool
    @ObservedObject private var localization = Localization.shared
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.colorScheme) private var colorScheme
    private var palette: ComboPalette { ComboPalette.standard(isDark: colorScheme == .dark) }

    var body: some View {
        VStack(spacing: 0) {
            Image(systemName: "arrowtriangle.up.fill")
                .font(.system(size: 13)).foregroundStyle(palette.canvasTop).offset(y: 2)
            Text(L("点这里打开面板"))
                .font(.system(size: 12, weight: .medium))
                .padding(.horizontal, 13).padding(.vertical, 9)
                .background(palette.canvasTop, in: RoundedRectangle(cornerRadius: 12))
        }
        .padding(.top, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .foregroundStyle(palette.primaryText)
        .environment(\.comboPalette, palette)
        .modifier(OnboardingReveal(reduceMotion: reduceMotion || systemReduceMotion))
        .accessibilityHidden(true)
    }
}

/// A one-time reveal for the menu-bar pointer.
private struct OnboardingReveal: ViewModifier {
    let reduceMotion: Bool
    @State private var settled = false

    func body(content: Content) -> some View {
        content.opacity(settled ? 1 : 0)
            .scaleEffect(reduceMotion || settled ? 1 : 0.96)
            .blur(radius: reduceMotion || settled ? 0 : 20)
            .onAppear {
                withAnimation(Motion.animation(reduceMotion ? Motion.reducedFade : 0.3)) { settled = true }
            }
    }
}
