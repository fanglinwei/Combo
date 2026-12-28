import AppKit
import Combine
import IOKit.ps

@MainActor final class BatteryStore: ObservableObject {
    @Published var level: Double?
    @Published var charging = false
    @Published var plugged = false
    @Published var health = "未提供"
    @Published var maximumCapacity: Int?
    @Published var lowPowerMode = false
    @Published var onAC: Bool?
    // An unreadable sample must not make an existing battery disappear.
    @Published var hasInternalBattery: Bool?
    var showsBattery: Bool { hasInternalBattery != false }
    @Published var isCharging: Bool?
    @Published var isCharged: Bool?
    @Published var limitBlocked: Bool?
    @Published private var estimatedMinutes: Int?
    private var chargingRate = ChargingRate()
    @Published var chargeLimit: ChargeLimit = .unknown
    @Published var displayEnabled: Bool {
        didSet {
            defaults.set(displayEnabled, forKey: "batteryDisplayEnabled")
            onDisplayChange?()
        }
    }
    private let defaults: UserDefaults
    private let capacityReader = BatteryCapacityReader()
    let energyApps = EnergyApps()
    let powerMode = PowerModeControl()
    let chargeControl = ChargeControl()
    var onUpdate: (() -> Void)?
    var onPowerChange: (() -> Void)?
    var onDisplayChange: (() -> Void)?
    private var powerChange = PowerChange()
    private var batterySource: CFRunLoopSource?
    private var powerObserver: NSObjectProtocol?
    private var chargeLimitProcess: Process?
    private var chargeLimitTimeout: DispatchWorkItem?
    var monitoringAvailable: Bool { batterySource != nil }
    var sourceText: String { onAC.map { $0 ? L("电源适配器") : L("电池") } ?? L("无法判断") }
    var statusText: String { chargeText(compact: false) }
    var hoverStatus: String { chargeText(compact: true) }
    private func chargeText(compact: Bool) -> String {
        let estimate = chargingRate.estimate(level: level, limit: chargeLimit, now: Date().timeIntervalSince1970)
        return batteryChargeText(onAC: onAC, charging: isCharging, charged: isCharged, limitBlocked: limitBlocked,
                                 limit: chargeLimit, minutes: estimatedMinutes, estimate: estimate, compact: compact)
    }
    func resetChargingRate() {
        chargingRate = ChargingRate()
    }
    func canRequestFullCharge(scene: Scene) -> Bool {
        canChargeToFull(scene: scene, onAC: onAC, charging: isCharging,
                        battery: level, limitBlocked: limitBlocked, limit: chargeLimit)
    }
    func requestFullCharge(scene: Scene) {
        guard canRequestFullCharge(scene: scene), case .value(let limit) = chargeLimit else { return }
        chargeControl.request(expectedLimit: limit) { [weak self] in self?.refreshBattery() }
    }
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        displayEnabled = defaults.object(forKey: "batteryDisplayEnabled") as? Bool ?? true
    }
    func start() {
        batterySource = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            let battery = Unmanaged<BatteryStore>.fromOpaque(context).takeUnretainedValue()
            Task { @MainActor in battery.refreshBattery() }
        }, Unmanaged.passUnretained(self).toOpaque())?.takeRetainedValue()
        if let batterySource { CFRunLoopAddSource(CFRunLoopGetMain(), batterySource, .commonModes) }
        powerObserver = NotificationCenter.default.addObserver(forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.refreshBattery() }
        }
    }
    func refreshBattery() {
        estimatedMinutes = nil
        level = nil; charging = false; plugged = false
        health = "未提供"
        onAC = nil; isCharging = nil; isCharged = nil; limitBlocked = nil
        lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
        var detected: Bool?
        if let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(), let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] {
            detected = false
            for item in list {
                guard let d = IOPSGetPowerSourceDescription(info, item)?.takeUnretainedValue() as? [String: Any],
                      let type = d[kIOPSTypeKey] as? String else { detected = nil; continue }
                guard type == kIOPSInternalBatteryType else { continue }
                detected = true
                if let current = d[kIOPSCurrentCapacityKey] as? Double, let max = d[kIOPSMaxCapacityKey] as? Double, max > 0 { level = min(1, Swift.max(0, current / max)) } else { level = nil }
                isCharging = d[kIOPSIsChargingKey] as? Bool
                isCharged = d[kIOPSIsChargedKey] as? Bool
                if let source = d[kIOPSPowerSourceStateKey] as? String {
                    onAC = source == kIOPSACPowerValue ? true : source == kIOPSBatteryPowerValue ? false : nil
                }
                if onAC == false, isCharging == false {
                    estimatedMinutes = d[kIOPSTimeToEmptyKey] as? Int
                } else if onAC == true, isCharging == true {
                    estimatedMinutes = d[kIOPSTimeToFullChargeKey] as? Int
                }
                charging = isCharging ?? false
                plugged = onAC ?? false
                if let healthValue = d[kIOPSBatteryHealthKey] as? String {
                    health = healthValue == kIOPSGoodValue ? "良好" : healthValue == kIOPSFairValue ? "一般" : healthValue == kIOPSPoorValue ? "需检修" : "未提供"
                }
                break
            }
        }
        let powerChanged = powerChange.update(onAC: onAC)
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        defer { if service != 0 { IOObjectRelease(service) } }
        func property(_ key: String) -> Any? {
            IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
        }
        if service != 0 {
            detected = true
            if let data = property("ChargerData") as? [String: Any],
               let reason = data["NotChargingReason"] as? NSNumber {
                // Community-observed bit (OpenDente BatteryState); absent data stays unknown.
                limitBlocked = reason.uint64Value & 0x1000000 != 0
            }
        }
        if service != 0, plugged, charging, isCharged != true, limitBlocked != true, level != nil,
           let time = property("UpdateTime") as? TimeInterval {
            let data = property("BatteryData") as? [String: Any]
            // MaxCapacity can be a percentage. Only use full capacities expressed in mAh.
            let capacity = data?["FullChargeCapacity"] as? Int ?? data?["NominalChargeCapacity"] as? Int
                ?? property("AppleRawMaxCapacity") as? Int
            chargingRate.record(milliamps: property("Amperage") as? Int, capacity: capacity, at: time)
        } else {
            resetChargingRate()
        }
        if hasInternalBattery != true, let detected { hasInternalBattery = detected }
        guard showsBattery else { onUpdate?(); return }
        refreshChargeLimit()
        capacityReader.refresh(hasInternalBattery: hasInternalBattery == true) { [weak self] value in self?.maximumCapacity = value }
        Task { await powerMode.refresh() }
        chargeControl.refresh()
        onUpdate?()
        if powerChanged { onPowerChange?() }
    }
    private func refreshChargeLimit() {
        chargeLimitTimeout?.cancel()
        if let previous = chargeLimitProcess, previous.isRunning { previous.terminate() }
        chargeLimit = .loading
        let process = Process(), pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        process.arguments = ["-g", "battlimit"]
        process.standardOutput = pipe; process.standardError = FileHandle.nullDevice
        var environment = ProcessInfo.processInfo.environment; environment["LC_ALL"] = "C"; process.environment = environment
        process.terminationHandler = { [weak self] finished in
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let result = finished.terminationStatus == 0 ? parseChargeLimit(String(decoding: data, as: UTF8.self)) : .unknown
            Task { @MainActor in
                guard let self, self.chargeLimitProcess === finished else { return }
                self.chargeLimitTimeout?.cancel(); self.chargeLimitTimeout = nil
                self.chargeLimitProcess = nil; self.chargeLimit = result
            }
        }
        chargeLimitProcess = process
        do { try process.run() } catch { chargeLimitProcess = nil; chargeLimit = .unknown; return }
        let timeout = DispatchWorkItem { [weak self, weak process] in
            guard let self, let process, self.chargeLimitProcess === process else { return }
            self.chargeLimit = .unknown
            self.chargeLimitProcess = nil; self.chargeLimitTimeout = nil
            if process.isRunning { process.terminate() }
        }
        chargeLimitTimeout = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: timeout)
    }
    func stop() {
        capacityReader.cancel()
        chargeControl.stop()
        energyApps.cancel()
        chargeLimitTimeout?.cancel()
        if let process = chargeLimitProcess, process.isRunning { process.terminate() }
        chargeLimitProcess = nil
        if let powerObserver { NotificationCenter.default.removeObserver(powerObserver) }
        if let batterySource { CFRunLoopRemoveSource(CFRunLoopGetMain(), batterySource, .commonModes); CFRunLoopSourceInvalidate(batterySource) }
    }
}
