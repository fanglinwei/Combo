import AppKit
import Combine
import ApplicationServices
import ServiceManagement

struct MenuBarSummary: Equatable {
    enum Kind: Equatable { case battery, network(String), output(muted: Bool, volume: String), headphones }
    struct Row: Equatable {
        let kind: Kind
        let title: String
        let value: String
    }

    static func headphoneRow(for output: OutputDeviceKind, battery: AudioBatteryDevice?, waiting: Bool) -> Row? {
        guard case .bluetooth(let family) = output else { return nil }
        let readings = battery?.gauges().compactMap(\.summary) ?? []
        let value: String
        if !readings.isEmpty {
            value = readings.joined(separator: " · ")
        } else {
            switch family {
            case .speaker, .car, .unknown: return nil
            default: value = waiting ? L("正在读取") : L("电量暂不可用")
            }
        }
        return Row(kind: .headphones, title: L("耳机"), value: value)
    }

    var track: String?
    var animateBars = true
    var hint = ""
    let rows: [Row]
    var accessibilityLabel: String {
        if !hint.isEmpty { return hint }
        var lines = rows.map { row in
            let line = row.title + "  " + row.value
            if case .output(_, let volume) = row.kind { return line + "  " + volume }
            return line
        }
        if let track { lines.insert(track.isEmpty ? L("正在播放") : L("正在播放") + "  " + track, at: 0) }
        return lines.joined(separator: "\n")
    }
}

/// 只读取屏幕上系统窗口的 PID 与透明度，不读取标题或截图，也不请求录屏/辅助功能权限。
enum SystemPermissionAlert {
    static func isAgent(_ bundleIdentifier: String?) -> Bool {
        ["com.apple.UserNotificationCenter", "com.apple.SecurityAgent", "com.apple.coreservices.uiagent"].contains(bundleIdentifier ?? "")
    }

    static func isVisible() -> Bool {
        guard let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { return false }
        return windows.contains { window in
            guard let pid = window[kCGWindowOwnerPID as String] as? Int32,
                  let alpha = window[kCGWindowAlpha as String] as? Double,
                  alpha > 0 else { return false }
            // ponytail: 系统代理窗口只能作为保守保护信号；新增权限宿主时扩展已核实的 bundle ID。
            return isAgent(NSRunningApplication(processIdentifier: pid)?.bundleIdentifier)
        }
    }
}

@MainActor final class Store: ObservableObject {
    @Published var live = Snapshot()
    @Published var scene: Scene = .live {
        didSet {
            sceneStarted = ProcessInfo.processInfo.systemUptime
            sceneExpiry?.cancel()
            guard let event = scene.event else { return }
            let duration = IconTransition.Timing.eventDuration(event)
            sceneExpiry = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(duration)) } catch { return }
                self?.objectWillChange.send()
            }
        }
    }
    private var sceneStarted = ProcessInfo.processInfo.systemUptime
    private var sceneExpiry: Task<Void, Never>?
    @Published var animate: Bool { didSet { UserDefaults.standard.set(animate, forKey: "animate") } }
    private var summaryUpdates: AnyCancellable?
    let shortcuts = GlobalShortcuts()
    let battery = BatteryStore()
    let audio: AudioStore
    let hotspots = HotspotControl()
    private let mediaPlayback = MediaPlayback()
    @Published var mediaTrack: MediaTrack?
    @Published var mediaVisible = false
    @Published var mediaControlsAvailable = false
    var mediaTitle: String {
        guard let mediaTrack else { return L("未识别到媒体") }
        return mediaTrack.title.isEmpty ? L("正在获取媒体信息") : mediaTrack.title
    }
    @Published var panelVisible = false
    @Published var hoverVisible = false
    var bluetoothSurfaceVisible: some Publisher<Bool, Never> {
        $panelVisible.combineLatest($hoverVisible).map { $0 || $1 }.removeDuplicates()
    }
    /// 权限请求覆盖整个等待过程；本地网络额外检查系统授权窗口，不能把 waiting 当成用户已拒绝。
    var permissionPromptActive: Bool {
        wifi.isRequestingLocation
            || audio.bluetoothPermission.isRequestingPermission
            || isSystemPermissionAlertVisible()
    }
    private let isSystemPermissionAlertVisible: () -> Bool
    /// 欢迎页把浮层指向真实菜单栏图标；面板打开或离开欢迎页即收起。
    @Published var menuBarPointer = false
    @Published var panelExpanded = false
    @Published var panelSettingsFocusRequested = false
    /// The page currently shown inside the menu-bar panel; nil is the overview.
    @Published var detailSection: PanelSection?
    private var hotspotActivity: AnyCancellable?
    private var nearbyAirPlayActivity: AnyCancellable?
    private var bluetoothActivity: AnyCancellable?
    @Published var login = false
    @Published var message: LocalizedText = ""
    @Published var reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    @Published var screenActive = true
    @Published var observation: LocalizedText = "系统监听初始化中"
    private var volumeHint: Task<Void, Never>?
    private var centerHint = CenterHint()
    private var centerHintTask: Task<Void, Never>?
    private var lastVolumeChange: TimeInterval?
    private var observers: [NSObjectProtocol] = []
    private let network: NetworkStatus?
    @Published private(set) var localAddresses: [LocalAddress] = []
    let wifi: WiFiControl
    func menuBarSummary(for state: Snapshot) -> MenuBarSummary {
        guard scene == .live else { return MenuBarSummary(hint: L("演示 · ") + state.statusDescription, rows: []) }
        var rows: [MenuBarSummary.Row] = []
        if state.showsBattery {
            let status = battery.hoverStatus
            rows.append(.init(kind: .battery, title: L("电量"), value: status.isEmpty ? state.batteryText : state.batteryText + " · " + status))
        }
        let networkText = wifi.hoverTitle(route: state.network)
        rows.append(.init(kind: .network(state.network), title: L("网络"), value: networkText))
        let volume: String
        if state.silenced { volume = L("静音") }
        else if state.volume != nil { volume = state.volumeText }
        else { volume = audio.deviceControlsVolume ? L("设备调节") : "—" }
        let name = hoverName(state.output.string)
        rows.append(.init(kind: .output(muted: state.silenced, volume: volume), title: L("输出"), value: name))
        let headphones = audio.currentBattery
        if screenActive, audio.bluetoothPermission.authorization == .allowedAlways,
           hoverVisible || headphones != nil,
           let row = MenuBarSummary.headphoneRow(for: audio.deviceKind, battery: headphones, waiting: audio.waitingForBattery) {
            rows.append(row)
        }
        var summary = MenuBarSummary(rows: rows)
        if state.playing, mediaTrack?.playing != false {
            summary.track = [mediaTrack?.artist, mediaTrack?.title].compactMap { field in
                field?.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            }.filter { !$0.isEmpty }.joined(separator: " – ")
            summary.animateBars = animate
        }
        return summary
    }
    var snapshot: Snapshot {
        var result = snapshot(for: scene)
        if scene != .live, let event = result.centerEvent {
            let duration = IconTransition.Timing.eventDuration(event)
            if ProcessInfo.processInfo.systemUptime - sceneStarted >= duration {
                result.centerEvent = nil; result.adjusting = false
            }
        }
        return result
    }
    func snapshot(for scene: Scene) -> Snapshot {
        var result = (scene == .live ? live : Snapshot.demo(scene)).preferringBattery(enabled: battery.displayEnabled)
        if scene == .live {
            result.showsBattery = battery.showsBattery
            result.centerEvent = centerHint.active(at: ProcessInfo.processInfo.systemUptime)
            result.eventSerial = centerHint.serial
        }
        return result
    }
    private let monitorsSystem: Bool
    init(audio audioStore: AudioStore? = nil, isSystemPermissionAlertVisible: (() -> Bool)? = nil, monitorsSystem: Bool = true) {
        self.monitorsSystem = monitorsSystem
        network = monitorsSystem ? NetworkStatus() : nil
        wifi = WiFiControl(observesLocationAuthorization: monitorsSystem)
        self.audio = audioStore ?? AudioStore()
        self.isSystemPermissionAlertVisible = isSystemPermissionAlertVisible ?? SystemPermissionAlert.isVisible
        animate = UserDefaults.standard.object(forKey: "animate") as? Bool ?? true
        battery.onUpdate = { [weak self] in
            guard let self else { return }
            self.live.battery = self.battery.level
            self.live.charging = self.battery.charging
            self.live.plugged = self.battery.plugged
            self.updateObservation()
        }
        battery.onPowerChange = { [weak self] in self?.showCenterHint(.power) }
        battery.onDisplayChange = { [weak self] in self?.objectWillChange.send() }
        audio.onUpdate = { [weak self] in
            guard let self else { return }
            self.live.volume = self.audio.volume
            self.live.muted = self.audio.muted
            self.live.output = self.audio.output
            self.live.deviceKind = self.audio.deviceKind
            self.live.audioIconFamily = self.audio.iconFamily
            self.updateObservation()
        }
        audio.onVolumeChange = { [weak self] in self?.showVolumeHint() }
        audio.onOutputChange = { [weak self] in self?.showCenterHint(.output) }
        audio.onAudioReset = { [weak self] _ in self?.clearVolumeHint() }
        audio.onMessage = { [weak self] in self?.message = $0 }
        network?.onSSIDChange = { [weak self] interface in
            guard let self, self.localAddresses.contains(where: { $0.interface == interface }) else { return }
            self.wifi.associationRevision += 1
        }
        network?.update = { [weak self] name, symbol, addresses in
            guard let self else { return }
            self.updateNetwork(name, symbol: symbol)
            self.localAddresses = addresses
            self.wifi.refresh()
        }
        mediaPlayback.update = { [weak self] state in
            self?.live.playing = state.playing
            self?.mediaTrack = state.track
            self?.mediaVisible = state.visible
            self?.mediaControlsAvailable = state.controlsAvailable
        }
        guard monitorsSystem else { return }
        summaryUpdates = Publishers.Merge3(battery.$chargeLimit.removeDuplicates().map { _ in () },
                                          wifi.$currentSSID.removeDuplicates().map { _ in () },
                                          audio.airpods.objectWillChange)
            .sink { [weak self] _ in self?.objectWillChange.send() }
        mediaPlayback.setEnabled(true)
        hotspotActivity = Publishers.CombineLatest3($panelVisible, $screenActive, wifi.$powerOn)
            .map { visible, active, power in visible && active && power == true }
            .removeDuplicates()
            .sink { [weak self] enabled in
                if enabled { self?.hotspots.start() } else { self?.hotspots.stop() }
            }
        nearbyAirPlayActivity = Publishers.CombineLatest3($panelVisible, $screenActive, $scene)
            .map { visible, active, scene in visible && active && scene == .live }
            .removeDuplicates()
            .sink { [weak self] enabled in self?.audio.setNearbyDiscoveryActive(enabled) }
        bluetoothActivity = Publishers.CombineLatest4(bluetoothSurfaceVisible, $screenActive, $scene, self.audio.bluetoothPermission.$authorization)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] visible, active, scene, authorization in
                guard let self else { return }
                let allowed = active && scene == .live && authorization == .allowedAlways
                self.audio.airpods.setAccessoryMonitoring(allowed, authorized: authorization == .allowedAlways)
                self.audio.setBluetoothReadingActive(visible && allowed)
                if !allowed { self.audio.airpods.cancel() }
            }
        battery.start()
        refresh()
        let nc = NSWorkspace.shared.notificationCenter
        observers.append(nc.addObserver(forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: NSWorkspace.shared, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
        })
        for (name, active) in [(NSWorkspace.screensDidSleepNotification, false), (NSWorkspace.screensDidWakeNotification, true), (NSWorkspace.sessionDidResignActiveNotification, false), (NSWorkspace.sessionDidBecomeActiveNotification, true)] {
            observers.append(nc.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in
                    self?.screenActive = active
                    self?.mediaPlayback.setEnabled(active)
                    self?.battery.resetChargingRate()
                    if active { self?.audio.invalidateRoute(); self?.refresh() }
                }
            })
        }
    }
    func refresh() {
        guard monitorsSystem else { return }
        reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        login = SMAppService.mainApp.status == .enabled
        battery.refreshBattery(); audio.refreshAudio(); audio.refreshOutputs(); network?.refresh(); audio.bluetoothPermission.refresh()
    }
    func copyAddress(_ address: LocalAddress) -> Bool {
        guard scene == .live, let network else { return false }
        network.refresh()
        guard localAddresses.contains(address) else { return false }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        return pasteboard.setString(address.value, forType: .string)
    }
    func updateNetwork(_ name: String, symbol: String) {
        if symbol != live.symbol && (symbol == "exclamationmark" || symbol == "wifi.slash"),
           centerHint.event == .power || centerHint.event == .output {
            centerHint.clear()
            centerHintTask?.cancel()
        }
        live.network = name
        live.symbol = symbol
    }
    private func updateObservation() {
        observation = audio.listenersAvailable && battery.monitoringAvailable
            ? "电池与音量事件监听已启用" : "部分事件监听不可用；打开面板时刷新"
    }
    func controlMedia(_ command: MediaCommand) { mediaPlayback.command(command) }
    func openMediaSource() {
        guard let bundleID = mediaTrack?.bundleIdentifier,
              let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return }
        NSWorkspace.shared.open(url)
    }
    @discardableResult func openSystemSettings(_ section: String) -> Bool {
        let extensionID: String
        switch section {
        case "menu": extensionID = "com.apple.ControlCenter-Settings.extension?MenuBar"
        case "wifi": extensionID = "com.apple.wifi-settings-extension"
        case "location": extensionID = "com.apple.preference.security?Privacy_LocationServices"
        case "bluetooth": extensionID = "com.apple.preference.security?Privacy_Bluetooth"
        case "battery": extensionID = "com.apple.Battery-Settings.extension"
        case "local-network": extensionID = "com.apple.preference.security?Privacy_LocalNetwork"
        default: extensionID = "com.apple.Sound-Settings.extension"
        }
        guard let url = URL(string: "x-apple.systempreferences:\(extensionID)"), NSWorkspace.shared.open(url) else {
            switch section {
            case "location": message = "系统设置 → 隐私与安全性 → 定位服务 → Combo"
            case "bluetooth": message = "系统设置 → 隐私与安全性 → 蓝牙 → Combo"
            default: message = "无法打开系统设置；请手动进入相应页面。"
            }
            return false
        }
        message = ""
        return true
    }
    func openActivityMonitor() {
        let url = URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app")
        if !NSWorkspace.shared.open(url) { message = "无法打开活动监视器；请从“应用程序 → 实用工具”打开。" }
    }
    func clearVolumeHint() {
        volumeHint?.cancel(); volumeHint = nil; lastVolumeChange = nil; live.adjusting = false
        if centerHint.event == .volume { centerHint.clear(); centerHintTask?.cancel() }
    }
    private func showCenterHint(_ event: CenterEvent) {
        centerHintTask?.cancel()
        let now = ProcessInfo.processInfo.systemUptime
        let reduced = reduceMotion || live.reducedMotion
        centerHint.show(event, at: now,
                        duration: IconTransition.Timing.eventDuration(event),
                        entrance: reduced ? IconTransition.Timing.reduced : IconTransition.Timing.hide + IconTransition.Timing.grow)
        objectWillChange.send()
        let delay = max(0, centerHint.deadline - now)
        centerHintTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(delay)) } catch { return }
            self?.objectWillChange.send()
        }
    }
    func showVolumeHint() {
        volumeHint?.cancel()
        lastVolumeChange = ProcessInfo.processInfo.systemUptime; live.adjusting = true
        showCenterHint(.volume)
        volumeHint = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(2)) } catch { return }
            guard let self else { return }
            self.live.adjusting = volumeHintActive(changedAt: self.lastVolumeChange, now: ProcessInfo.processInfo.systemUptime)
        }
    }
    func setLogin(_ enabled: Bool) {
        do { if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }; message = SMAppService.mainApp.status == .requiresApproval ? "请在系统设置的登录项中允许 Combo。" : "" }
        catch { message = "登录项设置未完成：\(error.localizedDescription)" }
        login = SMAppService.mainApp.status == .enabled
    }
    func resetDisplay() {
        animate = true
        if battery.showsBattery { battery.displayEnabled = true }
    }
    func stop() {
        summaryUpdates?.cancel()
        mediaPlayback.stop()
        centerHintTask?.cancel(); sceneExpiry?.cancel()
        battery.stop()
        audio.stop()
        hotspotActivity?.cancel(); hotspots.stop()
        nearbyAirPlayActivity?.cancel(); audio.setNearbyDiscoveryActive(false)
        bluetoothActivity?.cancel()
        clearVolumeHint(); network?.stop()
        observers.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
    }
}
