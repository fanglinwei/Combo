import Foundation
import CryptoKit

enum AudioChargeState: String, Codable, CaseIterable {
    case unknown, idle, charging, full
}

struct AudioBatteryReading: Equatable {
    let part: AudioIconPart
    var percent: Int?
    var charge: AudioChargeState = .unknown
    var inCase: Bool?
    var observedAt: Date?
    var historical = false

    var asHistory: Self {
        .init(part: part, percent: percent, observedAt: observedAt, historical: true)
    }
}

struct AudioBatteryGauge: Equatable, Identifiable {
    enum ID: String { case device, left, right, pair, chargingCase }
    let id: ID
    let icon: AppIcon
    let percent: Int?
    let charge: AudioChargeState
    var observedAt: Date?
    var historical = false

    var title: String {
        switch id {
        case .device: L("设备")
        case .left: L("左耳")
        case .right: L("右耳")
        case .pair: L("双耳")
        case .chargingCase: L("充电盒")
        }
    }
    var value: String { percent.map(String.init) ?? "—" }
    var summary: String? {
        percent.map { historical ? title + " " + L("上次") + " \($0)%" : title + " \($0)%" }
    }
    var accessibilityValue: String {
        let value = chargeDescription
        guard let observedAt else { return value }
        let label = historical ? L("上次读取") : L("读取时间")
        return value + " · " + label + " " + observedAt.formatted(date: .numeric, time: .shortened)
    }
    private var chargeDescription: String {
        let battery = percent.map { "\($0)%" } ?? L("电量暂不可用")
        switch charge {
        case .charging: return battery + L("，正在充电")
        case .full: return battery + L("，已充满")
        case .unknown, .idle: return battery
        }
    }
    var level: Level {
        guard let percent else { return .unknown }
        if percent <= 20 { return .low }
        return percent <= 40 ? .warning : .normal
    }
    enum Level { case unknown, low, warning, normal }
}

struct AudioBatteryDevice: Equatable {
    let target: String
    let name: String
    let family: AudioIconFamily
    var readings: [AudioBatteryReading]

    var batteryText: String {
        let values = readings.compactMap { reading -> String? in
            guard let percent = reading.percent else { return nil }
            switch reading.part {
            case .left: return L("左") + " \(percent)%"
            case .right: return L("右") + " \(percent)%"
            case .chargingCase: return L("充电盒") + (reading.historical ? " " + L("上次") : "") + " \(percent)%"
            case .device: return L("电量 \(percent)%")
            }
        }
        return values.isEmpty ? L("电量暂不可用") : values.joined(separator: " · ")
    }

    func gauges(stale: Bool = false) -> [AudioBatteryGauge] {
        let values = readings.map { reading in
            guard stale else { return reading }
            if reading.observedAt != nil { return reading.asHistory }
            return AudioBatteryReading(part: reading.part, percent: nil)
        }
        let left = values.first { $0.part == .left }
        let right = values.first { $0.part == .right }
        var gauges: [AudioBatteryGauge] = []
        if let left, let right, let leftValue = left.percent, let rightValue = right.percent,
           left.inCase == true, right.inCase == true, left.charge == right.charge,
           left.charge == .charging || left.charge == .full {
            gauges.append(.init(id: .pair, icon: .audio(family), percent: min(leftValue, rightValue), charge: left.charge))
        } else {
            for (id, reading) in [(AudioBatteryGauge.ID.left, left), (.right, right)] {
                if let reading {
                    gauges.append(.init(id: id, icon: .audio(family, part: reading.part), percent: reading.percent, charge: reading.charge))
                }
            }
        }
        if gauges.isEmpty, let single = values.first(where: { $0.part == .device }) {
            gauges.append(.init(id: .device, icon: .audio(family), percent: single.percent, charge: single.charge))
        }
        if family.hasCaseBattery, let chargingCase = values.first(where: { $0.part == .chargingCase }) {
            gauges.append(.init(id: .chargingCase, icon: .audio(family, part: .chargingCase), percent: chargingCase.percent,
                                charge: chargingCase.charge, observedAt: chargingCase.observedAt, historical: chargingCase.historical))
        }
        return gauges
    }
}

/// The case can appear before the audio route. Only an ear in the same group can bind it to a peer.
struct AccessoryCaseHistory {
    private static let key = "accessoryCaseHistory"
    private let defaults: UserDefaults?
    private var groups: [String: String] = [:]
    private var cases: [String: AudioBatteryReading] = [:]

    init(defaults: UserDefaults? = nil) {
        self.defaults = defaults
        guard let saved = defaults?.dictionary(forKey: Self.key) else { return }
        let now = Date()
        for (group, value) in saved {
            guard group.count == 64, group.allSatisfy(\.isHexDigit),
                  let record = value as? [String: Any],
                  let date = record["observedAt"] as? Date, (0...86400).contains(now.timeIntervalSince(date)),
                  let percent = Self.capacity(record["percent"]) else { continue }
            cases[group] = .init(part: .chargingCase, percent: percent, observedAt: date, historical: true)
        }
        if cases.count != saved.count { save() }
    }

    mutating func clear() {
        groups.removeAll()
        cases.removeAll()
        defaults?.removeObject(forKey: Self.key)
    }

    private func save() {
        defaults?.set(cases.compactMapValues { reading -> [String: Any]? in
            guard let percent = reading.percent, let date = reading.observedAt else { return nil }
            return ["percent": percent, "observedAt": date]
        }, forKey: Self.key)
    }

    private static func digest(_ id: UUID) -> String {
        SHA256.hash(data: Data(id.uuidString.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private static func capacity(_ value: Any?) -> Int? {
        guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID(),
              let percent = number as? Int, (0...100).contains(percent) else { return nil }
        return percent
    }

    func reading(for peerHash: String?) -> AudioBatteryReading? {
        peerHash.flatMap { groups[$0] }.flatMap { cases[$0] }
    }

    mutating func update(_ devices: [[String: Any]], at date: Date) {
        var ears: [String: Set<String>] = [:]
        var readings: [String: [AudioBatteryReading]] = [:]
        for device in devices {
            guard AudioIconFamily.matching(vendorID: device["Vendor ID"] as? UInt32,
                                           productID: device["Product ID"] as? UInt32)?.hasCaseBattery == true,
                  let groupID = UUID(uuidString: device["Group Identifier"] as? String ?? "") else { continue }
            let group = Self.digest(groupID)
            let parts: [[String: Any]]
            switch device["Accessory Category"] as? String {
            case "Headset":
                parts = device["Combined Parts"] as? [[String: Any]] ?? [device]
            case "Audio Battery Case" where device["Part Identifier"] as? String == "Case":
                parts = [device]
            default: continue
            }
            for part in parts {
                guard part["Is Present"] as? Bool == true,
                      UUID(uuidString: part["Group Identifier"] as? String ?? "") == groupID,
                      let id = UUID(uuidString: part["Accessory Identifier"] as? String ?? "") else { continue }
                switch part["Part Identifier"] as? String {
                case "Left", "Right":
                    ears[group, default: []].insert(Self.digest(id))
                case "Case":
                    guard part["Max Capacity"] as? Int == 100,
                          let percent = Self.capacity(part["Current Capacity"]) else { continue }
                    let charge = (part["Is Charging"] as? Bool).map { $0 ? AudioChargeState.charging : .idle }
                    readings[group, default: []].append(.init(part: .chargingCase, percent: percent,
                                                              charge: charge ?? .unknown, observedAt: date))
                default: continue
                }
            }
        }
        // Discard both sides of a conflicting association, including any earlier binding.
        let peers = ears.values.flatMap { $0 }
        groups = groups.filter { ears[$0.value] == nil && !peers.contains($0.key) }
        for (group, matches) in ears {
            guard matches.count == 1, let peer = matches.first, peers.count(where: { $0 == peer }) == 1 else {
                readings[group] = nil
                continue
            }
            groups[peer] = group
        }
        for group in cases.keys where readings[group]?.count != 1 {
            cases[group] = cases[group]?.asHistory
        }
        var changed = false
        for (group, values) in readings where values.count == 1 {
            let reading = values[0]
            // Notifications about other parts often repeat the same case snapshot.
            if let old = cases[group], !old.historical, old.percent == reading.percent, old.charge == reading.charge { continue }
            cases[group] = reading
            changed = true
        }
        if changed { save() }
    }
}

extension AudioIconFamily {
    // Product IDs and icon families use macOS CoreTypes, AirBattery and MagicPodsCore; see audio.md.
    // Unknown IDs stay generic; device names never select a generation.
    static func matching(vendorID: UInt32?, productID: UInt32?) -> AudioIconFamily? {
        guard vendorID == 76 || vendorID == 1452 else { return nil }
        switch productID {
        case 0x2002, 0x200f: return .airPods
        case 0x2013: return .airPods3
        case 0x200e: return .airPodsPro1
        case 0x2014, 0x2024: return .airPodsPro2
        // 0x2027 confirmed on hardware; 0x2028 is its alternate ID in macOS SFHeadphoneProduct.
        case 0x2027, 0x2028: return .airPodsPro3
        case 0x200a, 0x201f, 0x202d: return .airPodsMax
        // CoreTypes groups all five IDs under AirPods 4; the icon does not distinguish ANC.
        case 0x2019, 0x201b, 0x201c, 0x201e, 0x2020: return .airPods4
        case 0x2003: return .powerbeats3
        case 0x200d: return .powerbeats
        case 0x200b: return .powerbeatsPro
        case 0x201d: return .powerbeatsPro2
        case 0x2011: return .beatsStudioBuds
        case 0x2012, 0x202f: return .beatsFitPro
        case 0x2016: return .beatsStudioBudsPlus
        case 0x2026: return .beatsSoloBuds
        case 0x201a: return .beatsPill
        case 0x2010, 0x2005: return .beatsEarphones
        case 0x200c, 0x2006, 0x2009, 0x2017, 0x2025, 0x2038: return .beatsHeadphones
        default: return nil
        }
    }
}

extension OutputDeviceKind {
    var batteryIconFamily: AudioIconFamily {
        guard case .bluetooth(let family) = self else { return .headphones }
        switch family {
        case .airPods, .airPodsPro, .earbuds: return .earbuds
        case .airPodsMax: return .airPodsMax
        case .inEar: return .inEar
        case .stemless: return .stemless
        case .boneConduction: return .boneConduction
        case .speaker: return .speaker
        case .hearingAid: return .hearingDevice
        case .car: return .car
        case .beats, .headphones, .unknown: return .headphones
        }
    }
}
