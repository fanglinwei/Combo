import Testing
import Foundation
import AppKit
import SwiftUI

struct AudioBatteryTests {
    private struct Scene: Decodable {
        struct Item: Decodable {
            let label: String
            let icon: String
            let value: Int?
            let charge: AudioChargeState?
        }
        let id: String
        let name: String
        let family: AudioIconFamily
        let items: [Item]

        var device: AudioBatteryDevice {
            let readings = items.flatMap { item -> [AudioBatteryReading] in
                let charge = item.charge ?? .unknown
                if item.label.contains("双耳"), charge == .charging || charge == .full {
                    return [.init(part: .left, percent: item.value, charge: charge, inCase: true),
                            .init(part: .right, percent: item.value, charge: charge, inCase: true)]
                }
                let part: AudioIconPart = item.label.contains("左") ? .left : item.label.contains("右") ? .right : item.label.contains("盒") ? .chargingCase : .device
                return [.init(part: part, percent: item.value, charge: charge)]
            }
            return .init(target: id, name: name, family: family, readings: readings)
        }
    }

    private func fixture<T: Decodable>(_ name: String, as type: T.Type) throws -> T {
        let directory = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Fixtures")
        return try JSONDecoder().decode(type, from: Data(contentsOf: directory.appendingPathComponent(name)))
    }

    @Test @MainActor
    func testEveryReviewedSymbolAndCategory() throws {
        struct Family: Decodable { let id: AudioIconFamily; let symbols: [String: String] }
        let catalog = try fixture("AudioSymbols.json", as: [Family].self)
        #expect(catalog.count == 25)
        var symbolCount = 0
        #expect(Set(catalog.map(\.id)).count == catalog.count)
        for entry in catalog {
            let family = entry.id
            for (slot, name) in entry.symbols {
                let part = try #require(AudioIconPart(rawValue: slot == "case" ? "chargingCase" : slot))
                let icon = AppIcon.audio(family, part: part)
                #expect(icon.symbolCandidates.first == name, "Keep the approved model and part: \(family), \(slot)")
                #expect(AppIcons.image(icon) != nil)
                #expect(AppIcons.swiftUIImage(icon) != nil)
                symbolCount += 1
            }
        }
        #expect(symbolCount == 76)
        let icons = AppIcon.NetworkIcon.allCases.map(AppIcon.network)
            + AppIcon.PowerIcon.allCases.map(AppIcon.power)
            + AppIcon.DeviceIcon.allCases.map(AppIcon.device)
            + [.sound(.muted), .status(.unavailable)]
        for icon in icons { #expect(AppIcons.image(icon) != nil) }
        for (icon, symbol) in [(AppIcon.audio(.appleTV), "appletv.fill"), (.audio(.homePod), "homepod.fill"),
                               (.audio(.homePodMini), "homepod.mini.fill"), (.audio(.car), "car.fill"),
                               (.status(.unavailable), "minus"), (.device(.audioOutput), "speaker.wave.2.fill")] {
            #expect(icon.symbolCandidates.first == symbol)
        }
        // Having a case icon must never create a battery for a case without one.
        #expect(AppIcons.image(.audio(.beatsSoloBuds, part: .chargingCase)) != nil)
        #expect(!AudioIconFamily.beatsSoloBuds.hasCaseBattery)
        #expect(AppIcon.audio(.airPodsPro3).symbolCandidates.contains("earbuds"))
        for family in AudioIconFamily.allCases where !family.hasCaseBattery && family != .beatsSoloBuds {
            #expect(AppIcons.image(.audio(family, part: .chargingCase)) == nil)
        }
        for part in [AudioIconPart.left, .right] {
            #expect(AppIcon.audio(.hearingDevice, part: part).symbolCandidates.first == "hearingdevice.ear")
            #expect(AppIcon.audio(.headphones, part: part).symbolCandidates.first == "headphones")
        }
    }

    @Test @MainActor
    func testTintedAppleTVKeepsInteriorDetail() throws {
        let image = try #require(AppIcons.image(.audio(.appleTV), color: .black))
        let data = try #require(image.tiffRepresentation)
        let bitmap = try #require(NSBitmapImageRep(data: data))
        let w = bitmap.pixelsWide, h = bitmap.pixelsHigh
        var transparent = 0, solid = 0
        for y in (h / 3)..<(h * 2 / 3) {
            for x in (w / 3)..<(w * 2 / 3) {
                let alpha = try #require(bitmap.colorAt(x: x, y: y)).alphaComponent
                if alpha < 0.1 { transparent += 1 }
                if alpha > 0.9 { solid += 1 }
            }
        }
        #expect(transparent > 0 && solid > 0, "Menu bar tint must preserve the symbol’s cutouts")
    }

    @Test @MainActor
    func testFallbackAndCallerImageIsolation() throws {
        var requested: [String] = []
        let result = AppIcons.resolve(.audio(.airPodsPro3, part: .left)) { name in
            requested.append(name)
            return name == "earbud.left" ? NSImage(systemSymbolName: name, accessibilityDescription: nil) : nil
        }
        #expect(result?.name == "earbud.left" && requested == ["airpods.pro.gen3.left", "earbud.left"])
        #expect(AppIcons.resolve(.network(.warning), load: { _ in nil }) == nil)
        for (family, fallback) in [(AudioIconFamily.appleTV, "display"), (.homePod, "hifispeaker.fill"),
                                    (.homePodMini, "hifispeaker.fill"), (.airPlay, "speaker.wave.2.fill"),
                                    (.car, "speaker.wave.2.fill"), (.speaker, "speaker.wave.2.fill"),
                                    (.beatsPill, "speaker.wave.2.fill"), (.hearingDevice, "ear")] {
            let result = AppIcons.resolve(.audio(family)) { name in
                name == fallback ? NSImage(systemSymbolName: name, accessibilityDescription: nil) : nil
            }
            #expect(result?.name == fallback, "Missing resources must preserve device type: \(family)")
        }
        let first = try #require(AppIcons.image(.audio(.airPodsPro2)))
        let originalSize = first.size
        first.size = NSSize(width: 1, height: 1)
        first.isTemplate = false
        let second = try #require(AppIcons.image(.audio(.airPodsPro2)))
        #expect(first !== second && second.size == originalSize && second.isTemplate)
        #expect(AudioIconFamily.matching(vendorID: 76, productID: 0x2014) == .airPodsPro2)
        #expect(AudioIconFamily.matching(vendorID: 76, productID: 0x2027) == .airPodsPro3)
        #expect(AudioIconFamily.matching(vendorID: 76, productID: 0xffff) == nil)
        #expect(AudioIconFamily.matching(vendorID: 1, productID: 0x2014) == nil)
    }

    @Test
    func testProductIdentityToEveryDeviceAndBatteryIcon() throws {
        struct Product: Decodable { let family: AudioIconFamily; let productIDs: [UInt32] }
        struct Family: Decodable { let id: AudioIconFamily; let symbols: [String: String] }
        let products = try fixture("AudioProductIDs.json", as: [Product].self)
        let catalog = try fixture("AudioSymbols.json", as: [Family].self)
        for product in products {
            let reference = try #require(catalog.first { $0.id == product.family })
            for productID in product.productIDs {
                for vendorID: UInt32 in [76, 1452] {
                    let payload: [String: Any] = ["deviceID": 99, "target": String(repeating: "a", count: 64),
                        "available": true, "modes": [], "canSetMode": false, "canSetConversation": false,
                        "attempted": false, "verified": false, "vendorID": vendorID, "productID": productID,
                        "left": 72, "right": 64, "caseBattery": 35, "single": 88, "classOfDevice": 0x240414]
                    let reply = try JSONDecoder().decode(AirPodsReply.self, from: JSONSerialization.data(withJSONObject: payload))
                    #expect(reply.valid && reply.iconFamily == product.family)
                    let device = reply.batteryDevice(family: .speaker, name: "Renamed unrelated device", previous: nil)
                    #expect(device.family == product.family, "Product identity must beat the name and coarse speaker classification")
                    #expect(OutputDeviceClassifier.glyph(for: .bluetooth(.unknown), family: device.family)
                        .symbolCandidates.first == reference.symbols["device"])
                    for gauge in device.gauges() {
                        let slot = gauge.id == .chargingCase ? "case" : gauge.id.rawValue
                        #expect(gauge.icon.symbolCandidates.first == reference.symbols[slot],
                                "Product \(productID), \(product.family), \(slot) must use the matching model part")
                    }
                    let singleBattery: Set<AudioIconFamily> = [.airPodsMax, .powerbeats, .powerbeats3, .beatsHeadphones, .beatsEarphones, .beatsPill]
                    let expected: [AudioBatteryGauge.ID] = singleBattery.contains(product.family) ? [.device]
                        : product.family == .beatsSoloBuds ? [.left, .right] : [.left, .right, .chargingCase]
                    #expect(device.gauges().map(\.id) == expected)
                    #expect(AudioIconFamily.matching(vendorID: 1, productID: productID) == nil)
                }
            }
        }
    }

    @Test
    func testEarphoneFormFactorsSurviveBluetoothStatusRefresh() throws {
        for (kind, family) in [(BluetoothFamily.inEar, AudioIconFamily.inEar), (.stemless, .stemless), (.boneConduction, .boneConduction)] {
            var payload: [String: Any] = ["deviceID": 99, "target": String(repeating: "a", count: 64),
                "available": true, "modes": [], "canSetMode": false, "canSetConversation": false,
                "attempted": false, "verified": false, "single": 64, "classOfDevice": 0x0418,
                "vendorID": 76, "productID": 0xffff]
            func decode() throws -> AirPodsReply {
                try JSONDecoder().decode(AirPodsReply.self, from: JSONSerialization.data(withJSONObject: payload))
            }
            let reply = try decode()
            #expect(reply.valid && reply.iconFamily == nil)
            let device = reply.batteryDevice(family: OutputDeviceKind.bluetooth(kind).batteryIconFamily, name: "Test", previous: nil)
            #expect(device.family == family)
            let snapshot = Snapshot(symbol: "wifi", deviceKind: .bluetooth(kind), audioIconFamily: device.family)
            #expect(IconContent(snapshot).glyph == .audio(family))
            payload["productID"] = 0x2014
            let identified = try decode()
            #expect(identified.batteryDevice(family: family, name: "Test", previous: device).family == .airPodsPro2,
                    "A confirmed product identity must override a name-based form factor")
        }
    }

    @Test
    func testDesignScenesAndBatteryBoundaries() throws {
        let scenes = try fixture("AudioDeviceScenes.json", as: [Scene].self)
        #expect(scenes.count == 39)
        for scene in scenes {
            let gauges = scene.device.gauges()
            #expect(gauges.map(\.percent) == scene.items.map(\.value), "Scene \(scene.id)")
            #expect(gauges.map(\.charge) == scene.items.map { $0.charge ?? .unknown }, "Scene \(scene.id)")
            #expect(gauges.map { $0.icon.symbolCandidates.first } == scene.items.map { Optional($0.icon) },
                    "Each model and part must use its own approved icon: \(scene.id)")
            #expect(gauges.allSatisfy { !$0.value.contains("%") })
            #expect(scene.device.gauges(stale: true).allSatisfy { $0.percent == nil && $0.charge == .unknown })
        }
        for (percent, level) in [(0, AudioBatteryGauge.Level.low), (20, .low), (21, .warning), (40, .warning), (41, .normal), (100, .normal)] {
            let gauge = AudioBatteryGauge(id: .device, icon: .audio(.headphones), percent: percent, charge: .unknown)
            #expect(gauge.level == level && gauge.value == String(percent))
            #expect(gauge.accessibilityValue.contains("\(percent)%"))
        }
        let unknown = AudioBatteryGauge(id: .left, icon: .audio(.earbuds, part: .left), percent: nil, charge: .unknown)
        #expect(unknown.value == "—" && unknown.level == .unknown)
    }

    @Test
    func testMergeRequiresExplicitEqualChargingAndInCaseSignals() {
        for leftCharge in AudioChargeState.allCases {
            for rightCharge in AudioChargeState.allCases {
                for leftCase: Bool? in [nil, false, true] {
                    for rightCase: Bool? in [nil, false, true] {
                        let device = AudioBatteryDevice(target: "a", name: "Test", family: .airPodsPro2, readings: [
                            .init(part: .left, percent: leftCharge == .full ? 100 : 23, charge: leftCharge, inCase: leftCase),
                            .init(part: .right, percent: rightCharge == .full ? 100 : 52, charge: rightCharge, inCase: rightCase),
                            .init(part: .chargingCase, percent: 17, charge: .idle)
                        ])
                        let merged = leftCase == true && rightCase == true && leftCharge == rightCharge && [.charging, .full].contains(leftCharge)
                        let gauges = device.gauges()
                        #expect(gauges.count == (merged ? 2 : 3))
                        #expect(gauges.first?.id == (merged ? .pair : .left))
                        if merged { #expect(gauges.first?.percent == (leftCharge == .full ? 100 : 23)) }
                        #expect(gauges.last?.charge == .idle)
                    }
                }
            }
        }
        let partial = AudioBatteryDevice(target: "a", name: "Test", family: .airPodsPro2, readings: [
            .init(part: .left, percent: nil, charge: .charging, inCase: true),
            .init(part: .right, percent: 52, charge: .charging, inCase: true)
        ])
        #expect(partial.gauges().map(\.id) == [.left, .right])
    }

    private let peerHash = "7ac1b8d7010bb6cd3a3e84e7f90136b880bbc899e428ece49333372911ab9052"

    private func accessory(_ part: String, group: UUID, percent: Any = 75) -> [String: Any] {
        ["Vendor ID": UInt32(76), "Product ID": UInt32(0x2027),
         "Accessory Category": part == "Case" ? "Audio Battery Case" : "Headset",
         "Group Identifier": group.uuidString, "Part Identifier": part,
         "Accessory Identifier": part == "Case" ? "00000000-0000-0000-0000-000000000002" : "00000000-0000-0000-0000-000000000001",
         "Is Present": true, "Max Capacity": 100, "Current Capacity": percent, "Is Charging": true]
    }

    @Test
    func testStandaloneCaseCanArriveBeforeItsHeadset() {
        let group = UUID(), now = Date()
        let box = accessory("Case", group: group, percent: 100)
        let ear = accessory("Right", group: group, percent: 66)
        var history = AccessoryCaseHistory()
        var mislabeled = ear
        mislabeled["Accessory Category"] = "Audio Battery Case"
        history.update([box, mislabeled], at: now)
        #expect(history.reading(for: peerHash) == nil)

        history.update([ear], at: now.addingTimeInterval(10))
        let last = history.reading(for: peerHash)
        #expect(last?.percent == 100 && last?.historical == true && last?.observedAt == now)
        #expect(last?.charge == .unknown)

        history.update([ear, box], at: now.addingTimeInterval(20))
        let live = history.reading(for: peerHash)
        #expect(live?.percent == 100 && live?.historical == false && live?.charge == .charging)
    }

    @Test
    func testCaseHistoryAfterRelaunchWithOnlyRightEar() throws {
        let suite = "Combo.Case.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let group = UUID(), observed = Date().addingTimeInterval(-60)
        let ear = accessory("Right", group: group)
        var history = AccessoryCaseHistory(defaults: defaults)
        history.update([ear, accessory("Case", group: group, percent: 100)], at: observed)
        history.update([ear], at: Date())

        history = AccessoryCaseHistory(defaults: defaults)
        #expect(history.reading(for: peerHash) == nil)
        history.update([accessory("Right", group: UUID())], at: Date())
        #expect(history.reading(for: peerHash) == nil)
        history.update([ear], at: Date())
        let restored = try #require(history.reading(for: peerHash))
        #expect(restored.percent == 100 && restored.observedAt == observed)
        #expect(restored.historical && restored.charge == .unknown)
        history.update([ear, accessory("Case", group: group, percent: 0)], at: Date())
        #expect(history.reading(for: peerHash)?.percent == 0)
        #expect(history.reading(for: peerHash)?.historical == false)

        for offset in [-90000.0, 3600.0] {
            history.update([ear, accessory("Case", group: group)], at: Date().addingTimeInterval(offset))
            history = AccessoryCaseHistory(defaults: defaults)
            history.update([ear], at: Date())
            #expect(history.reading(for: peerHash) == nil)
        }
    }

    @Test
    func testOnlyAnExplicitCaseInOneMatchingGroupCanSupplyCapacity() {
        let a = UUID(), b = UUID(), now = Date()
        let ear = accessory("Right", group: a)
        let box = accessory("Case", group: a, percent: 0)
        var combined = accessory("Combined", group: a)
        var history = AccessoryCaseHistory()
        for invalid: Any in [-1, 101, true, 1.5, "100"] {
            combined["Combined Parts"] = [ear, accessory("Case", group: a, percent: invalid)]
            history.update([combined], at: now)
            #expect(history.reading(for: peerHash) == nil)
        }
        combined["Combined Parts"] = [ear, accessory("Case", group: b)]
        history.update([combined, accessory("Case", group: b)], at: now)
        #expect(history.reading(for: peerHash) == nil)
        history.update([ear, box, box], at: now)
        #expect(history.reading(for: peerHash) == nil)
        history.update([ear, accessory("Left", group: b), box], at: now)
        #expect(history.reading(for: peerHash) == nil)
        history.update([ear], at: now)
        #expect(history.reading(for: peerHash) == nil)
        history.update([box], at: now)
        #expect(history.reading(for: peerHash)?.percent == 0)
        history.update([ear], at: now)
        #expect(history.reading(for: peerHash)?.historical == true)
        #expect(history.reading(for: nil) == nil)

        var otherEar = accessory("Left", group: b)
        otherEar["Accessory Identifier"] = "00000000-0000-0000-0000-000000000003"
        var otherBox = accessory("Case", group: b, percent: 82)
        otherBox["Accessory Identifier"] = "00000000-0000-0000-0000-000000000004"
        history.update([otherEar, otherBox, ear, box], at: now)
        #expect(history.reading(for: peerHash)?.percent == 0)
        otherEar["Group Identifier"] = a.uuidString
        history.update([ear, otherEar, box], at: now)
        #expect(history.reading(for: peerHash) == nil)
    }

    private let caseHash = "261900fb1113aa4db748173e13abd88ae0faf7536891ee956fea94d58673cbdb"

    @Test
    func testCaseReportRequiresOneConnectedAddressAndExplicitPercentage() throws {
        func read(_ value: Any, duplicate: Bool = false) throws -> Int? {
            let match = ["AirPods": ["device_address": "aa:bb:cc:dd:ee:ff", "device_batteryLevelCase": value]]
            let other = ["AirPods": ["device_address": "11:22:33:44:55:66", "device_batteryLevelCase": "99%"]]
            let connected = duplicate ? [match, match] : [other, match]
            let data = try JSONSerialization.data(withJSONObject: ["SPBluetoothDataType": [
                ["device_connected": connected, "device_not_connected": [match]]
            ]])
            return BatteryCapacityReader.casePercent(data, addressHash: caseHash)
        }
        for n in [0, 1, 42, 100] { #expect(try read("\(n)%") == n) }
        for invalid: Any in ["-1%", "101%", "1.5%", "+7%", "70", true, 80, NSNull()] {
            #expect(try read(invalid) == nil)
        }
        #expect(try read("50%", duplicate: true) == nil)
        #expect(BatteryCapacityReader.casePercent(Data("{}".utf8), addressHash: caseHash) == nil)
    }

    @Test @MainActor
    func testCaseFallbackRetentionExpiryAndDeviceChange() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("Combo.Case.\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        func executable(_ name: String, _ body: String) throws -> URL {
            let url = directory.appendingPathComponent(name)
            try ("#!/bin/sh\n" + body).write(to: url, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: url.path)
            return url
        }
        let helper = try executable("helper", #"cat "$0.json""#)
        let profiler = try executable("profiler", """
        [ "$*" = 'SPBluetoothDataType -json -timeout 2' ] || exit 1
        echo read >> "$0.calls"
        echo '{"SPBluetoothDataType":[{"device_connected":[{"Pods":{"device_address":"AA:BB:CC:DD:EE:FF","device_batteryLevelCase":"100%"}}]}]}'
        """)
        let suite = "Combo.Case.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        func makeControl() -> AirPodsControl {
            AirPodsControl(helperURL: helper, libraryURL: URL(fileURLWithPath: "/usr/lib/libSystem.B.dylib"),
                           systemProfilerURL: profiler, caseDefaults: defaults)
        }
        var control = makeControl()
        defer { control.cancel() }
        let first = String(repeating: "a", count: 64), second = String(repeating: "b", count: 64)
        func refresh(_ target: String, primary: Int? = nil, hash: String? = nil) async throws {
            var payload: [String: Any] = ["deviceID": 99, "target": target, "available": true, "modes": [],
                "canSetMode": false, "canSetConversation": false, "attempted": false, "verified": false,
                "left": 78, "right": 72, "vendorID": 76, "productID": 0x2027]
            payload["caseBattery"] = primary
            payload["addressHash"] = hash
            if target == first { payload["peerHash"] = peerHash }
            try JSONSerialization.data(withJSONObject: payload).write(to: helper.appendingPathExtension("json"))
            control.refresh(deviceID: 99, target: target)
            for _ in 0..<100 where control.refreshing { try await Task.sleep(for: .milliseconds(20)) }
            try #require(control.snapshot?.target == target && !control.refreshing)
        }
        try await refresh(first, hash: caseHash)
        for _ in 0..<100 where control.batteryDevice?.gauges().last?.percent != 100 {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(control.batteryDevice?.gauges().map(\.percent) == [78, 72, 100])
        #expect(control.batteryDevice?.batteryText.contains("100%") == true)
        control.cancel(preservingBattery: true)
        try await refresh(first, hash: caseHash)
        #expect(control.batteryDevice?.gauges().last?.percent == 100)
        try await refresh(first, primary: 62)
        #expect(control.batteryDevice?.gauges().last?.percent == 62)
        try await refresh(second)
        #expect(control.batteryDevice?.gauges().map(\.percent) == [78, 72, nil])
        #expect(try String(contentsOf: profiler.appendingPathExtension("calls"), encoding: .utf8) == "read\n")
        try await refresh(second, primary: 40)
        try await Task.sleep(for: .seconds(2))
        try await refresh(second)
        #expect(control.batteryDevice?.gauges().last?.percent == 40)
        try await Task.sleep(for: .seconds(AirPodsControl.batteryFreshness - 1))
        #expect(control.batteryDevice?.gauges().map(\.percent) == [78, 72, 40])
        #expect(control.batteryDevice?.gauges().last?.historical == true)
        #expect(!control.batteryIsStale(at: ProcessInfo.processInfo.systemUptime))

        // Replay an accessory appearing before the route, a case-only interval and a right-only removal.
        control.cancel()
        let group = UUID(), now = Date()
        let ear = accessory("Right", group: group), box = accessory("Case", group: group, percent: 100)
        var combined = accessory("Combined", group: group)
        combined["Combined Parts"] = [ear, box]
        control.updateAccessories([combined], at: now)
        control.updateAccessories([box], at: now.addingTimeInterval(3))
        #expect(control.batteryDevice == nil)
        try await refresh(first, primary: 62)
        let live = try #require(control.batteryDevice?.gauges().last)
        #expect(live.percent == 100 && live.charge == .charging && !live.historical && live.observedAt == now)
        control.updateAccessories([ear], at: now.addingTimeInterval(24))
        let last = try #require(control.batteryDevice?.gauges().last)
        #expect(last.historical && last.charge == .unknown && last.percent == 100 && last.observedAt == now)
        #expect(last.accessibilityValue.contains(now.formatted(date: .numeric, time: .shortened)))
        #expect(last.summary?.contains(L("上次")) == true)
        #expect(control.batteryDevice?.gauges(stale: true).map(\.percent) == [nil, nil, 100])
        try await refresh(second)
        #expect(control.batteryDevice?.gauges().last?.percent == 40)
        try await refresh(first, primary: 100)
        #expect(control.batteryDevice?.gauges().last == last)
        control.updateAccessories([accessory("Case", group: group, percent: 96)])
        #expect(control.batteryDevice?.gauges().last?.percent == 96)
        #expect(control.batteryDevice?.gauges().last?.historical == false)
        control.setAccessoryMonitoring(false, authorized: true)
        control.cancel()
        control = makeControl()
        control.updateAccessories([ear])
        try await refresh(first)
        let restored = try #require(control.batteryDevice?.gauges().last)
        #expect(restored.percent == 96 && restored.historical && restored.charge == .unknown)

        control.setAccessoryMonitoring(false, authorized: false)
        control.cancel()
        try await refresh(first)
        #expect(control.batteryDevice?.gauges().last?.percent == nil)
        control.cancel()
        control = makeControl()
        control.updateAccessories([ear])
        try await refresh(first)
        #expect(control.batteryDevice?.gauges().last?.percent == nil)
    }

    @Test @MainActor
    func testFreshnessRetentionAndMalformedMetadata() async throws {
        var payload: [String: Any] = ["deviceID": 99, "target": String(repeating: "a", count: 64), "available": true,
            "modes": [], "canSetMode": false, "canSetConversation": false, "left": 0, "right": 100,
            "vendorID": 76, "productID": 0x2014, "attempted": false, "verified": false]
        func decode(_ value: [String: Any]) throws -> AirPodsReply {
            try JSONDecoder().decode(AirPodsReply.self, from: JSONSerialization.data(withJSONObject: value))
        }
        let reply = try decode(payload)
        #expect(reply.valid && reply.iconFamily == .airPodsPro2)
        let device = reply.batteryDevice(family: .earbuds, name: "Long device name", previous: nil)
        #expect(device.gauges().map(\.percent) == [0, 100, nil])
        #expect(device.gauges().last?.id == .chargingCase && device.gauges().last?.value == "—")
        #expect(device.gauges().allSatisfy { $0.charge == .unknown }, "100 must never imply a full-charge lightning")
        for (key, value) in [("vendorID", 65536 as Any), ("leftCharge", "invalid" as Any), ("leftInCase", 1 as Any), ("rightCharge", "full" as Any)] {
            var invalid = payload; invalid[key] = value
            if key == "rightCharge" { invalid["right"] = 99 }
            #expect((try? decode(invalid))?.valid != true)
        }
        payload["left"] = NSNull()
        let missing = try decode(payload).batteryDevice(family: .earbuds, name: "Test", previous: device)
        #expect(missing.gauges().first?.id == .left && missing.gauges().first?.percent == nil)
        var genericPayload = payload
        genericPayload["vendorID"] = NSNull(); genericPayload["productID"] = NSNull()
        let generic = try decode(genericPayload).batteryDevice(family: .headphones, name: "Test", previous: nil)
        genericPayload["right"] = NSNull()
        let unavailable = try decode(genericPayload).batteryDevice(family: .headphones, name: "Test", previous: generic)
        #expect(unavailable.family == .earbuds && unavailable.gauges().map(\.id) == [.left, .right])
        genericPayload["classOfDevice"] = 0x240414
        genericPayload["single"] = 42
        let speaker = try decode(genericPayload).batteryDevice(family: .headphones, name: "Speaker", previous: nil)
        #expect(speaker.family == .speaker && speaker.gauges().map(\.percent) == [42])
        var pro3Payload = payload
        pro3Payload["productID"] = 0x2027
        pro3Payload["left"] = 100
        pro3Payload["caseBattery"] = 17
        let pro3 = try decode(pro3Payload).batteryDevice(family: .earbuds, name: "AirPods Pro 3", previous: nil)
        #expect(pro3.family == .airPodsPro3)
        #expect(pro3.gauges().map { $0.icon.symbolCandidates.first } == ["airpods.pro.gen3.left", "airpods.pro.gen3.right", "airpods.pro.gen3.chargingcase.wireless.fill"])
        #expect(OutputDeviceClassifier.glyph(for: .bluetooth(.airPodsPro), family: pro3.family) == .audio(.airPodsPro3))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("Combo.BatteryTests.\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let helper = directory.appendingPathComponent("helper")
        let json = String(decoding: try JSONSerialization.data(withJSONObject: payload), as: UTF8.self)
        try ("#!/bin/sh\nprintf '%s' '" + json + "'\n").write(to: helper, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: helper.path)
        let control = AirPodsControl(helperURL: helper, libraryURL: URL(fileURLWithPath: "/usr/lib/libSystem.B.dylib"))
        defer { control.cancel() }
        control.refresh(deviceID: 99, family: .earbuds, name: "Test")
        for _ in 0..<100 where control.refreshing { try await Task.sleep(for: .milliseconds(10)) }
        let readAt = try #require(control.batteryReadAt)
        #expect(!control.batteryIsStale(at: readAt + 14.99))
        #expect(control.batteryIsStale(at: readAt + 15))
        control.cancel(preservingBattery: true)
        #expect(control.snapshot == nil && control.batteryDevice?.target == reply.target)
        control.cancel()
        #expect(control.batteryDevice == nil && control.batteryReadAt == nil)
    }

    @Test @MainActor
    func testEverySymbolMatchesDesignInkProportions() throws {
        struct Reference: Decodable { let canvas: Double; let bounds: [Double] }
        struct Family: Decodable { let id: AudioIconFamily; let symbols: [String: String] }
        let references = try fixture("AudioSymbolBounds.json", as: [String: Reference].self)
        let catalog = try fixture("AudioSymbols.json", as: [Family].self)
        for entry in catalog {
            let family = entry.id
            for (slot, name) in entry.symbols {
                let part = try #require(AudioIconPart(rawValue: slot == "case" ? "chargingCase" : slot))
                let icon = AppIcon.audio(family, part: part)
                guard AppIcons.resolve(icon)?.name == name else { continue } // Older systems deliberately use the semantic fallback.
                let reference = try #require(references[name])
                for diameter: CGFloat in [44, 64] {
                    let gauge = AudioBatteryGauge(id: .device, icon: icon, percent: 0, charge: .unknown)
                    let renderer = ImageRenderer(content: AudioBatteryGaugeView(gauge: gauge, diameter: diameter, reduceMotion: true)
                        .padding(8).environment(\.colorScheme, .light))
                    renderer.scale = 2
                    let pixels = NSBitmapImageRep(cgImage: try #require(renderer.cgImage))
                    var bounds = [pixels.pixelsWide, pixels.pixelsHigh, 0, 0]
                    for y in 0..<pixels.pixelsHigh {
                        for x in 0..<pixels.pixelsWide {
                            let color = try #require(pixels.colorAt(x: x, y: y)?.usingColorSpace(.sRGB))
                            if color.alphaComponent > 0.05 && max(color.redComponent, color.greenComponent, color.blueComponent) < 0.3 {
                                bounds[0] = min(bounds[0], x); bounds[1] = min(bounds[1], y)
                                bounds[2] = max(bounds[2], x + 1); bounds[3] = max(bounds[3], y + 1)
                            }
                        }
                    }
                    for index in 0..<4 {
                        let expected = 8 + diameter * 0.125 + reference.bounds[index] / reference.canvas * diameter * 0.75
                        // Allow three physical pixels for the reference PNG versus native symbol rasterization.
                        #expect(abs(Double(bounds[index]) / 2 - expected) <= 1.5,
                                "Approved ink boundary \(index), \(name), \(diameter)pt: \(bounds)")
                    }
                }
            }
        }
    }

    @Test @MainActor
    func testAllDesignScenesRenderOffscreen() throws {
        let scenes = try fixture("AudioDeviceScenes.json", as: [Scene].self)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("Combo-Audio-visuals")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for dark in [false, true] {
            let swatch = dark ? Color(red: 44 / 255, green: 45 / 255, blue: 48 / 255) : Color(red: 232 / 255, green: 233 / 255, blue: 235 / 255)
            for (index, scene) in scenes.enumerated() {
                for detailed in [false, true] {
                    let view = AudioBatterySummary(device: scene.device, detailed: detailed, reduceMotion: true)
                        .padding(20).frame(width: 352).background(swatch)
                        .environment(\.colorScheme, dark ? .dark : .light)
                    let renderer = ImageRenderer(content: view)
                    renderer.scale = 2
                    let image = try #require(renderer.cgImage)
                    #expect(image.width == 704 && image.height < 240)
                    #expect(detailed ? image.height > 200 : image.height == 170, "Only details reserve a line for persistent battery percentages")
                    let data = try #require(NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]))
                    try data.write(to: directory.appendingPathComponent("\(detailed ? "" : "overview-")\(dark ? "dark" : "light")-\(index)-\(scene.id).png"))
                }
            }
            let history = AudioBatteryGauge(id: .chargingCase, icon: .audio(.airPodsPro3, part: .chargingCase),
                                            percent: 100, charge: .unknown, observedAt: Date(), historical: true)
            let preview = HStack(spacing: 34) {
                AudioBatteryGaugeView(gauge: history, diameter: 40, reduceMotion: true)
                AudioBatteryGaugeView(gauge: history, diameter: 40, reduceMotion: true, showsValue: true)
                AudioBatteryGaugeView(gauge: history, diameter: 40, reduceMotion: true, detailed: true)
            }.padding(20).background(swatch).environment(\.colorScheme, dark ? .dark : .light)
            let renderer = ImageRenderer(content: preview)
            renderer.scale = 2
            let pixels = NSBitmapImageRep(cgImage: try #require(renderer.cgImage))
            let data = try #require(pixels.representation(using: .png, properties: [:]))
            try data.write(to: directory.appendingPathComponent("history-\(dark ? "dark" : "light").png"))
            for percent: Int? in [nil, 0, 20, 21, 40, 41, 100] {
                for charge in AudioChargeState.allCases {
                    for showsValue in [false, true] {
                        let gauge = AudioBatteryGauge(id: .left, icon: .audio(.airPodsPro2, part: .left), percent: percent, charge: charge)
                        let renderer = ImageRenderer(content: AudioBatteryGaugeView(gauge: gauge, diameter: 44, reduceMotion: true, showsValue: showsValue)
                            .padding(12).background(swatch).environment(\.colorScheme, dark ? .dark : .light))
                        renderer.scale = 2
                        #expect(renderer.cgImage != nil)
                    }
                }
            }
        }
    }
}
