import AppKit
import CoreLocation
import CoreWLAN
import Network

struct LocalAddress: Hashable {
    let version: String
    let interface: String
    let value: String
}

struct PrimaryInterface {
    let version: String
    let name: String
    let medium: String

    static func isSplit(_ paths: [PrimaryInterface]) -> Bool {
        Set(paths.map(\.name)).count > 1
    }

    func addresses(_ values: [String]) -> [LocalAddress] {
        var seen = Set<String>()
        return values.compactMap { value in
            guard !value.contains("%"), !value.utf8.contains(0), seen.insert(value).inserted else { return nil }
            switch version {
            case "IPv4":
                guard let ip = IPv4Address(value), !ip.isLoopback, !ip.isMulticast,
                      ip != .any, ip != .broadcast else { return nil }
            case "IPv6":
                guard let ip = IPv6Address(value), !ip.isLoopback, !ip.isMulticast,
                      ip != .any, !ip.isIPv4Mapped else { return nil }
            default: return nil
            }
            return LocalAddress(version: version, interface: name, value: value)
        }
    }
}

struct WiFiChoice: Identifiable {
    let network: CWNetwork
    let name: String
    var id: String { "\(security.rawValue):\(name)" }
    var security: CWSecurity {
        [.wpa3Transition, .wpa3Personal, .wpa3Enterprise, .oweTransition, .OWE,
         .wpa2Personal, .wpa2Enterprise, .wpaPersonalMixed, .wpaEnterpriseMixed,
         .wpaPersonal, .wpaEnterprise, .dynamicWEP, .WEP, .none]
            .first(where: network.supportsSecurity) ?? .unknown
    }
    var secure: Bool { ![.none, .OWE, .oweTransition, .unknown].contains(security) }
    static func warning(for security: CWSecurity) -> String? {
        switch security {
        case .WEP, .dynamicWEP, .wpaPersonal, .wpaEnterprise, .wpaPersonalMixed, .wpaEnterpriseMixed:
            return L("低安全性：此网络支持旧式加密。")
        case .none: return L("开放网络：无线连接未加密。")
        default: return nil
        }
    }
    static func signalLevel(_ rssi: Int) -> Int? {
        guard rssi < 0 else { return nil }
        return rssi >= -60 ? 3 : rssi >= -75 ? 2 : 1
    }
    static func choices(from found: [CWNetwork], connectedBSSID: String?) -> [WiFiChoice] {
        var best: [String: WiFiChoice] = [:]
        func connected(_ network: CWNetwork) -> Bool {
            guard let bssid = network.bssid, let connectedBSSID else { return false }
            return bssid.caseInsensitiveCompare(connectedBSSID) == .orderedSame
        }
        for network in found {
            guard let name = network.ssid, !name.isEmpty else { continue }
            let choice = WiFiChoice(network: network, name: name)
            if let previous = best[choice.id] {
                if connected(previous.network) { continue }
                if !connected(network) && network.rssiValue <= previous.network.rssiValue { continue }
            }
            best[choice.id] = choice
        }
        return best.values.sorted {
            let order = $0.name.localizedStandardCompare($1.name)
            return order == .orderedSame ? $0.id < $1.id : order == .orderedAscending
        }
    }
}

@MainActor final class WiFiControl: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var powerOn: Bool?
    @Published var networks: [WiFiChoice] = []
    @Published var busy = false
    @Published var scanError: LocalizedText = ""
    @Published var currentSSID: String?
    // The system can signal a network change even when location access hides both names.
    @Published var associationRevision = 0
    @Published var currentBSSID: String?
    @Published var currentRSSI = 0
    @Published var currentSecurity: CWSecurity = .unknown
    @Published var knownNames: Set<String>?
    @Published var hasScanned = false
    @Published private(set) var locationAuthorizationStatus: CLAuthorizationStatus = .notDetermined
    private let location: CLLocationManager
    private var interface: CWInterface? { CWWiFiClient.shared().interface() }

    init(location: CLLocationManager = CLLocationManager(), observesLocationAuthorization: Bool = true) {
        self.location = location
        super.init()
        if observesLocationAuthorization { location.delegate = self }
        locationAuthorizationStatus = location.authorizationStatus
    }

    var nameAccess: Bool { locationAuthorizationStatus == .authorizedAlways }
    var canScan: Bool { powerOn == true && nameAccess }
    var scanFailed: Bool { !scanError.isEmpty }

    func hoverTitle(route: String) -> String {
        if route == "无可用路径" || route == "Wi-Fi 已关闭" { return L("未连接网络") }
        guard route == "Wi-Fi", nameAccess, powerOn == true,
              let currentSSID, !currentSSID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return LKey(route)
        }
        return hoverName(currentSSID)
    }

    func summary(route: String) -> (title: String, detail: String?) {
        if route == "Wi-Fi" {
            guard powerOn != nil else { return (L("Wi‑Fi 不可用"), nil) }
            if let name = currentSSID, !name.isEmpty, powerOn == true { return (name, L("已连接")) }
            return (L("正在使用 Wi‑Fi"), nil)
        }
        if route == "有线网络" || route == "多条网络路径" {
            if powerOn == false { return (LKey(route), L("Wi‑Fi 已关闭")) }
            return (LKey(route), powerOn == true ? L("Wi‑Fi 已开启") : nil)
        }
        return (LKey(route), nil)
    }
    /// 只有本次主动请求且尚未作答时保护面板；未请求的 notDetermined 不算。
    private var requestedLocation = false
    var isRequestingLocation: Bool { requestedLocation && location.authorizationStatus == .notDetermined }
    func requestLocationAccess() {
        guard locationAuthorizationStatus == .notDetermined, !requestedLocation else { return }
        requestedLocation = true
        location.requestWhenInUseAuthorization()
    }
    func refresh() {
        locationAuthorizationStatus = location.authorizationStatus
        if locationAuthorizationStatus != .notDetermined { requestedLocation = false }
        let interface = interface
        powerOn = interface?.powerOn()
        currentSSID = canScan ? interface?.ssid() : nil
        currentBSSID = canScan ? interface?.bssid() : nil
        currentRSSI = currentSSID != nil ? interface?.rssiValue() ?? 0 : 0
        currentSecurity = currentSSID != nil ? interface?.security() ?? .unknown : .unknown
        if !canScan {
            networks = []; knownNames = nil; hasScanned = false
            scanError = ""
        }
    }
    func isConnected(_ choice: WiFiChoice) -> Bool {
        guard let bssid = choice.network.bssid, let currentBSSID else { return false }
        return bssid.caseInsensitiveCompare(currentBSSID) == .orderedSame
    }
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor [weak self] in self?.refresh() }
    }

    func scan() {
        guard !busy else { return }
        refresh()
        guard let interface, canScan else { return }
        scanError = ""; busy = true
        Task.detached { [weak self] in
            let result = Result { try interface.scanForNetworks(withSSID: nil) }
            let known = interface.configuration().map { Set(($0.networkProfiles.array as? [CWNetworkProfile] ?? []).compactMap(\.ssid)) }
            await self?.finishScan(result, known: known)
        }
    }

    private func finishScan(_ result: Result<Set<CWNetwork>, Error>, known: Set<String>?) {
        busy = false; refresh()
        guard canScan else { return }
        switch result {
        case .success(let found):
            networks = WiFiChoice.choices(from: Array(found), connectedBSSID: currentBSSID)
            knownNames = known; hasScanned = true
        case .failure(let error):
            networks = []; knownNames = nil; hasScanned = false
            scanError = "查找网络失败：\(error.localizedDescription)"
        }
    }
}
