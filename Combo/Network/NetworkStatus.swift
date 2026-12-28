import Foundation
import SystemConfiguration
import Network
import CoreWLAN

@MainActor final class NetworkStatus: NSObject, CWEventDelegate {
    var update: ((String, String, [LocalAddress]) -> Void)?
    var onSSIDChange: ((String) -> Void)?
    private let monitor = NWPathMonitor()
    private var config: SCDynamicStore?
    private var available: Bool?
    private let wifiClient = CWWiFiClient()
    override init() {
        super.init()
        wifiClient.delegate = self
        try? wifiClient.startMonitoringEvent(with: .powerDidChange)
        try? wifiClient.startMonitoringEvent(with: .ssidDidChange)
        try? wifiClient.startMonitoringEvent(with: .linkDidChange)
        var context = SCDynamicStoreContext(version: 0, info: Unmanaged.passUnretained(self).toOpaque(), retain: nil, release: nil, copyDescription: nil)
        config = SCDynamicStoreCreate(nil, "Combo routes" as CFString, { _, _, info in
            guard let info else { return }
            let object = Unmanaged<NetworkStatus>.fromOpaque(info).takeUnretainedValue()
            Task { @MainActor in object.refresh() }
        }, &context)
        if let config {
            SCDynamicStoreSetNotificationKeys(config, ["State:/Network/Global/IPv4", "State:/Network/Global/IPv6"] as CFArray, ["Setup:/Network/Service/.*/Interface", "State:/Network/Interface/.*/IPv[46]"] as CFArray)
            SCDynamicStoreSetDispatchQueue(config, .main)
        }
        monitor.pathUpdateHandler = { [weak self] path in
            let available: Bool? = path.status == .requiresConnection ? nil : path.status == .satisfied
            Task { @MainActor in self?.available = available; self?.refresh() }
        }
        monitor.start(queue: DispatchQueue(label: "combo.paths"))
    }
    func refresh() {
        var paths: [PrimaryInterface] = []
        var addresses: [LocalAddress] = []
        if available == true, let config,
           let state = SCDynamicStoreCopyMultiple(config, nil, ["State:/Network/Global/IPv[46]",
                                                                "State:/Network/Interface/.*/IPv[46]"] as CFArray) as? [String: Any] {
            let interfaces = SCNetworkInterfaceCopyAll() as? [SCNetworkInterface] ?? []
            for version in ["IPv4", "IPv6"] {
                guard let values = state["State:/Network/Global/\(version)"] as? [String: Any],
                      let name = values[kSCDynamicStorePropNetPrimaryInterface as String] as? String, !name.isEmpty else { continue }
                let interface = interfaces.first { SCNetworkInterfaceGetBSDName($0) as String? == name }
                let type = interface.flatMap { SCNetworkInterfaceGetInterfaceType($0) as String? }
                let medium = type == kSCNetworkInterfaceTypeIEEE80211 as String ? "wifi" :
                    type == kSCNetworkInterfaceTypeEthernet as String ? "ethernet" : "unknown"
                let path = PrimaryInterface(version: version, name: name, medium: medium)
                paths.append(path)
                if let info = state["State:/Network/Interface/\(name)/\(version)"] as? [String: Any],
                   let values = info["Addresses"] as? [String] {
                    addresses += path.addresses(values)
                }
            }
        }
        if PrimaryInterface.isSplit(paths) {
            update?("多条网络路径", "", addresses)
            return
        }
        switch resolveTransport(pathAvailable: available, interfaces: paths.map(\.medium)) {
        case "offline":
            if wifiClient.interface()?.powerOn() == false { update?("Wi-Fi 已关闭", "wifi.slash", []) }
            else { update?("无可用路径", "exclamationmark", []) }
        case "pending": update?("等待连接", "minus", [])
        case "wifi": update?("Wi-Fi", "wifi", addresses)
        case "ethernet": update?("有线网络", "", addresses)
        default: update?("连接类型不确定", "minus", [])
        }
    }
    nonisolated func ssidDidChangeForWiFiInterface(withName interfaceName: String) {
        Task { @MainActor [weak self] in
            self?.onSSIDChange?(interfaceName)
            self?.refresh()
        }
    }
    nonisolated func powerStateDidChangeForWiFiInterface(withName interfaceName: String) {
        Task { @MainActor [weak self] in self?.refresh() }
    }
    nonisolated func linkDidChangeForWiFiInterface(withName interfaceName: String) {
        Task { @MainActor [weak self] in self?.refresh() }
    }
    func stop() {
        monitor.cancel(); try? wifiClient.stopMonitoringAllEvents(); wifiClient.delegate = nil
        if let config { SCDynamicStoreSetDispatchQueue(config, nil) }
        update = nil
        onSSIDChange = nil
    }
}
