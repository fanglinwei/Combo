import SwiftUI
import AppKit

struct HotspotStatusIcons: View {
    let signal: Int?
    let battery: Int?
    var body: some View {
        HStack(spacing: 7) {
            if let signal {
                HStack(alignment: .bottom, spacing: 1.5) {
                    ForEach(0..<4) { index in
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(Color.secondary.opacity(index < signal ? 1 : 0.3))
                            .frame(width: 3, height: CGFloat(4 + index * 3))
                    }
                }.frame(height: 13)
            }
            if let battery {
                HStack(spacing: 1) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 3)
                            .strokeBorder(Color.secondary.opacity(0.8), lineWidth: 1)
                        HStack(spacing: 0) {
                            Rectangle().fill(Color.secondary.opacity(0.25))
                                .frame(width: 21 * CGFloat(battery) / 100)
                            Spacer(minLength: 0)
                        }.frame(width: 21, height: 9)
                            .clipShape(RoundedRectangle(cornerRadius: 1.5))
                        Text("\(battery)")
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .monospacedDigit().foregroundStyle(.primary.opacity(0.85))
                    }.frame(width: 25, height: 13)
                    Capsule().fill(Color.secondary.opacity(0.8)).frame(width: 1.5, height: 5)
                }
            }
        }.fixedSize()
    }
}

struct PersonalHotspotSection: View {
    @ObservedObject private var localization = Localization.shared
    @ObservedObject var control: HotspotControl
    let openSettings: () -> Void
    @Environment(\.comboPalette) private var palette
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(L("个人热点")).font(.system(size: 11, weight: .medium)).foregroundStyle(palette.mutedText)
            switch control.state {
            case .loading:
                Text(L("正在查找个人热点…")).foregroundStyle(palette.mutedText)
            case .unavailable:
                HStack {
                    Text(L("暂时无法读取手机信息")).foregroundStyle(palette.mutedText)
                    Button(L("重试")) { control.start() }.buttonStyle(.plain)
                }
            case .available(let phones):
                if phones.isEmpty {
                    Text(L("未发现可用个人热点")).foregroundStyle(palette.mutedText)
                }
                ForEach(phones) { phone in
                    Button(action: openSettings) {
                        HStack(spacing: 9) {
                            Image(systemName: "iphone").font(.system(size: 19)).foregroundStyle(palette.mutedText).frame(width: 23)
                            Text(phone.name).lineLimit(1).help(phone.name)
                            Spacer(minLength: 4)
                            HotspotStatusIcons(signal: phone.signal, battery: phone.battery).accessibilityHidden(true)
                            Image(systemName: "arrow.up.right").font(.system(size: 11)).foregroundStyle(palette.mutedText)
                        }
                    }.buttonStyle(PanelRowButtonStyle()).pointerStyle(.link)
                        .accessibilityLabel(phone.name
                            + (phone.signal.map { L("，蜂窝信号等级 \($0)") } ?? "")
                            + (phone.battery.map { L("，电量 \($0)%") } ?? ""))
                        .accessibilityHint(L("打开系统 Wi‑Fi 设置，由你选择连接"))
                        .help(L("在系统 Wi‑Fi 设置中连接此手机"))
                }
            }
        }.font(.caption)
    }
}

func networkGlyph(_ route: String) -> String {
    switch route {
    case "无可用路径": "wifi.exclamationmark"
    case "Wi-Fi 已关闭": "wifi.slash"
    case "有线网络": "cable.connector"
    case "多条网络路径": "network"
    default: "wifi"
    }
}

struct WiFiSection: View {
    @ObservedObject private var localization = Localization.shared
    @ObservedObject var wifi: WiFiControl
    let hotspots: HotspotControl
    let route: String
    let addresses: [LocalAddress]
    let copyAddress: (LocalAddress) -> Bool
    @State private var copied: LocalAddress?
    @State private var copyFailed = false
    @State private var feedbackTask: Task<Void, Never>?
    let active: Bool
    let systemMessage: String
    let openSettings: () -> Void
    let openLocationSettings: () -> Void
    @Environment(\.comboPalette) private var palette

    struct CopyContext: Equatable {
        let addresses: [LocalAddress]
        let route: String
        let ssid: String?
        let association: Int
    }

    var copyContext: CopyContext {
        let usesWiFi = route == "Wi-Fi" || route == "多条网络路径"
        return CopyContext(addresses: addresses, route: route, ssid: usesWiFi ? wifi.currentSSID : nil,
                           association: usesWiFi ? wifi.associationRevision : 0)
    }

    private var known: [WiFiChoice] { wifi.networks.filter { !wifi.isConnected($0) && wifi.knownNames?.contains($0.name) == true } }
    private var others: [WiFiChoice] { wifi.networks.filter { !wifi.isConnected($0) && wifi.knownNames?.contains($0.name) != true } }
    private var security: String {
        switch wifi.currentSecurity {
        case .wpa3Personal, .wpa3Enterprise: "WPA3"
        case .wpa3Transition: "WPA2/WPA3"
        case .wpa2Personal, .wpa2Enterprise: "WPA2"
        case .wpaPersonalMixed, .wpaEnterpriseMixed: "WPA/WPA2"
        case .wpaPersonal, .wpaEnterprise: "WPA"
        case .WEP, .dynamicWEP: "WEP"
        case .OWE, .oweTransition: "OWE"
        case .none: L("开放")
        default: "—"
        }
    }
    var body: some View {
        let summary = wifi.summary(route: route)
        VStack(alignment: .leading, spacing: PanelGeometry.groupSpacing) {
            HStack(spacing: 13) {
                CategoryIcon(symbol: networkGlyph(route), color: palette.iconBlue, size: 44)
                VStack(alignment: .leading, spacing: 5) {
                    Text(summary.title).font(.system(size: 24, weight: .semibold)).tracking(-0.48)
                        .lineLimit(2).minimumScaleFactor(0.8).help(summary.title)
                    if let detail = summary.detail {
                        Text(detail).font(.system(size: 12))
                    }
                    if route == "Wi-Fi", wifi.currentSSID != nil {
                        Text(security + " · " + L("信号") + " " + (WiFiChoice.signalLevel(wifi.currentRSSI).map { "\($0)/3" } ?? "—"))
                            .font(.system(size: 11)).foregroundStyle(palette.mutedText)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }.frame(minHeight: 66).accessibilityElement(children: .combine)
            if !addresses.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L("本机地址")).font(.caption).foregroundStyle(palette.mutedText)
                    ForEach(addresses, id: \.self) { address in
                        Button {
                            feedbackTask?.cancel()
                            copyFailed = !copyAddress(address)
                            copied = copyFailed ? nil : address
                            feedbackTask = Task {
                                do { try await Task.sleep(for: .seconds(2)) } catch { return }
                                copied = nil
                                copyFailed = false
                            }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(address.version) · \(address.interface)").foregroundStyle(palette.mutedText)
                                    Text(address.value).monospacedDigit().fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer(minLength: 4)
                                if copied == address { Text(L("已复制")) }
                                else { Image(systemName: "doc.on.doc") }
                            }.font(.system(size: 12)).frame(minHeight: 34).contentShape(Rectangle())
                        }.buttonStyle(PanelRowButtonStyle()).disabled(!active).help(L("复制地址"))
                            .accessibilityHint(L("复制地址"))
                    }
                    if copyFailed { Text(L("复制失败，请重试。")).font(.caption).foregroundStyle(palette.warning) }
                }
            }
            situation
            if wifi.powerOn == true {
                if wifi.nameAccess && !wifi.scanFailed {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(spacing: 6) {
                            Text(L("附近网络")).fontWeight(.medium)
                            Spacer(minLength: 0)
                            Button(action: openSettings) {
                                Label(L("在系统设置中连接"), systemImage: "arrow.up.right").labelStyle(.trailingIcon)
                            }.buttonStyle(.plain).foregroundStyle(palette.accent).pointerStyle(.link)
                            Button(L("刷新网络"), systemImage: "arrow.clockwise") { wifi.scan() }
                                .labelStyle(.iconOnly).buttonStyle(PanelIconButtonStyle(size: CGSize(width: 28, height: 28)))
                                .disabled(wifi.busy).help(L("刷新网络"))
                        }
                        ForEach(known + others) { networkRow($0) }
                        if wifi.hasScanned && !wifi.busy {
                            if known.isEmpty && others.isEmpty {
                                Text(L("未发现其他网络")).padding(.vertical, 6)
                            } else if wifi.knownNames == nil {
                                Text(L("暂时无法区分已知网络。"))
                            }
                        }
                    }.font(.system(size: 11)).foregroundStyle(palette.mutedText)
                }
                PersonalHotspotSection(control: hotspots, openSettings: openSettings)
            }
            if !wifi.canScan || wifi.scanFailed {
                DetailFooter(title: L("Wi‑Fi 设置"), action: openSettings)
            }
        }
        .onChange(of: copyContext) { _, _ in clearFeedback() }
        .onDisappear { clearFeedback() }
        .task(id: active && wifi.canScan) {
            if active && wifi.canScan { wifi.scan() }
        }
        .task(id: active) {
            guard active else { return }
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(10)) } catch { return }
                if !wifi.busy { wifi.refresh() }
            }
        }
    }
    private func clearFeedback() {
        feedbackTask?.cancel()
        copied = nil
        copyFailed = false
    }
    @ViewBuilder private var situation: some View {
        let rows = Self.feedback(wifi: wifi, systemMessage: systemMessage, openLocationSettings: openLocationSettings)
        ForEach(rows.indices, id: \.self) { rows[$0] }
    }
    /// Operation results and permission recovery remain visible independently.
    static func feedback(wifi: WiFiControl, systemMessage: String, openLocationSettings: @escaping () -> Void) -> [DetailSituation] {
        var rows: [DetailSituation] = []
        if !systemMessage.isEmpty {
            rows.append(DetailSituation(text: systemMessage, warning: true))
        }
        if wifi.powerOn == nil {
            rows.append(DetailSituation(text: L("当前系统未提供 Wi‑Fi 接口。")))
        }
        guard wifi.powerOn == true else { return rows }
        if !wifi.nameAccess {
            let ask = wifi.locationAuthorizationStatus == .notDetermined
            rows.append(DetailSituation(text: L("允许定位后，可查看网络名称和附近网络。"),
                                        actionTitle: ask ? L("允许定位…") : L("打开定位设置…"),
                                        action: ask ? wifi.requestLocationAccess : openLocationSettings))
        } else if wifi.busy {
            rows.append(DetailSituation(text: L("正在查找网络…"), busy: true))
        } else if wifi.scanFailed {
            rows.append(DetailSituation(text: wifi.scanError.string, warning: true, actionTitle: L("重试"), action: wifi.scan))
        } else if let warning = WiFiChoice.warning(for: wifi.currentSecurity) {
            rows.append(DetailSituation(text: warning, warning: true))
        }
        return rows
    }
    private func networkRow(_ choice: WiFiChoice) -> some View {
        Button(action: openSettings) {
            HStack(spacing: 9) {
                WiFiIcon(level: WiFiChoice.signalLevel(choice.network.rssiValue) ?? 0)
                    .frame(width: 23, height: 23).foregroundStyle(palette.mutedText).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(choice.name).font(.system(size: 12)).foregroundStyle(palette.primaryText).lineLimit(2).help(choice.name)
                    if wifi.knownNames?.contains(choice.name) == true {
                        Text(L("已知网络")).font(.system(size: 11)).foregroundStyle(palette.mutedText)
                    }
                }
                Spacer(minLength: 4)
                if choice.secure { Image(systemName: "lock.fill").foregroundStyle(palette.mutedText) }
                Image(systemName: "arrow.up.right").font(.system(size: 11)).foregroundStyle(palette.mutedText)
            }.frame(minHeight: 32)
        }.buttonStyle(PanelRowButtonStyle()).pointerStyle(.link)
            .accessibilityLabel(L("\(choice.name)，\(choice.secure ? L("需要密码，") : "")\(WiFiChoice.signalLevel(choice.network.rssiValue).map { L("信号 \($0) 格") } ?? L("信号未知"))"))
            .accessibilityHint(L("打开系统 Wi‑Fi 设置，由你选择连接"))
            .help(L("在系统设置中连接"))
    }
}
