import Foundation
import CryptoKit

/// Each reader owns one cancellable system_profiler request.
@MainActor final class BatteryCapacityReader {
    private let systemProfilerURL: URL
    private var process: Process?
    private var timeout: DispatchWorkItem?

    init(systemProfilerURL: URL = URL(fileURLWithPath: "/usr/sbin/system_profiler")) {
        self.systemProfilerURL = systemProfilerURL
    }

    /// Overlapping refreshes keep the existing read and its completion.
    func refresh(hasInternalBattery: Bool, completion: @escaping @MainActor (Int?) -> Void) {
        guard hasInternalBattery else { cancel(); completion(nil); return }
        read(["SPPowerDataType", "-json", "-detailLevel", "mini"], parse: { Self.parse($0) }, completion: completion)
    }

    func refreshCase(addressHash: String, completion: @escaping @MainActor (Int?) -> Void) {
        read(["SPBluetoothDataType", "-json"], parse: { Self.casePercent($0, addressHash: addressHash) },
             completion: completion)
    }

    private func read(_ arguments: [String], parse: @escaping @Sendable (Data) -> Int?,
                      completion: @escaping @MainActor (Int?) -> Void) {
        guard process == nil else { return }
        let process = Process(), pipe = Pipe()
        process.executableURL = systemProfilerURL
        process.arguments = arguments + ["-timeout", "2"]
        process.standardOutput = pipe; process.standardError = FileHandle.nullDevice
        var environment = ProcessInfo.processInfo.environment; environment["LC_ALL"] = "C"; process.environment = environment
        self.process = process
        do { try process.run() } catch { self.process = nil; completion(nil); return }
        // A Bluetooth report can exceed the pipe buffer before the process exits.
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            let value = process.terminationStatus == 0 ? parse(data) : nil
            Task { @MainActor in
                guard let self, self.process === process else { return }
                self.timeout?.cancel(); self.timeout = nil
                self.process = nil
                completion(value)
            }
        }
        let timeout = DispatchWorkItem { [weak self, weak process] in
            guard let self, let process, self.process === process else { return }
            self.cancel()
            completion(nil)
        }
        self.timeout = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: timeout)
    }

    func cancel() {
        timeout?.cancel(); timeout = nil
        let previous = process
        process = nil
        if let previous, previous.isRunning { previous.terminate() }
    }

    nonisolated static func casePercent(_ data: Data, addressHash: String) -> Int? {
        guard let report = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let controllers = report["SPBluetoothDataType"] as? [[String: Any]] else { return nil }
        var result: Int?
        for controller in controllers {
            guard let connected = controller["device_connected"] as? [[String: [String: Any]]] else { continue }
            for device in connected.flatMap(\.values) {
                guard let address = device["device_address"] as? String else { continue }
                let normalized = address.uppercased().replacingOccurrences(of: "-", with: ":")
                guard normalized.wholeMatch(of: #/([0-9A-F]{2}:){5}[0-9A-F]{2}/#) != nil,
                      SHA256.hash(data: Data(normalized.utf8)).map({ String(format: "%02x", $0) }).joined() == addressHash else { continue }
                guard result == nil, let text = device["device_batteryLevelCase"] as? String,
                      text.wholeMatch(of: #/(100|[1-9]?[0-9])%/#) != nil else { return nil }
                result = Int(text.dropLast())
            }
        }
        return result
    }

    nonisolated private static func parse(_ data: Data) -> Int? {
        guard let report = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let items = report["SPPowerDataType"] as? [[String: Any]],
              let health = items.compactMap({ $0["sppower_battery_health_info"] as? [String: Any] }).first,
              let text = health["sppower_battery_health_maximum_capacity"] as? String,
              text.hasSuffix("%"), let value = Int(text.dropLast()), (0...100).contains(value) else { return nil }
        return value
    }
}
