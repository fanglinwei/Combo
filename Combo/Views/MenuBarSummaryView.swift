import AppKit
import SwiftUI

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
