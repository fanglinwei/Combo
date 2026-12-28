import AppKit
import Carbon.HIToolbox
import Combine

enum PanelShortcut: UInt32, CaseIterable {
    case overview = 1, sound
    var title: String { self == .overview ? L("显示或隐藏总览") : L("打开声音详情") }
    var preference: String { "panelShortcut.\(rawValue)" }

    enum Command: Equatable {
        case close, show(PanelSection?)
    }
    func command(visible: Bool, section: PanelSection?) -> Command {
        let target: PanelSection? = self == .sound ? .sound : nil
        return visible && section == target ? .close : .show(target)
    }
}

struct ShortcutKey: Equatable {
    let code: UInt16
    let modifiers: NSEvent.ModifierFlags
    let label: String

    var valid: Bool {
        guard code < 128, code != kVK_Escape, label.count == 1, let key = label.first,
              !modifiers.isDisjoint(with: [.command, .control, .option]),
              modifiers.isSubset(of: [.command, .control, .option, .shift]) else { return false }
        return key.isLetter || key.isNumber || key.isPunctuation || key.isSymbol || (code == kVK_Space && key == " ")
    }
    var display: String {
        var symbols = ""
        if modifiers.contains(.control) { symbols += "⌃" }
        if modifiers.contains(.option) { symbols += "⌥" }
        if modifiers.contains(.shift) { symbols += "⇧" }
        if modifiers.contains(.command) { symbols += "⌘" }
        return symbols + (code == kVK_Space ? L("空格") : label.uppercased())
    }
    var carbonModifiers: UInt32 {
        var value = 0
        if modifiers.contains(.control) { value |= controlKey }
        if modifiers.contains(.option) { value |= optionKey }
        if modifiers.contains(.shift) { value |= shiftKey }
        if modifiers.contains(.command) { value |= cmdKey }
        return UInt32(value)
    }
}

@MainActor final class GlobalShortcuts: ObservableObject {
    typealias Register = (PanelShortcut, ShortcutKey) -> (() -> Void)?
    @Published private(set) var bindings: [PanelShortcut: ShortcutKey] = [:]
    @Published private(set) var inactive: Set<PanelShortcut> = []
    @Published private(set) var recording: PanelShortcut?
    @Published private(set) var issue: LocalizedText?
    var onPress: ((PanelShortcut) -> Void)?
    private let defaults: UserDefaults
    private var register: Register?
    private var releases: [PanelShortcut: () -> Void] = [:]
    private var held = Set<PanelShortcut>()
    private var handler: EventHandlerRef?
    private var monitor: Any?

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    func start() {
        let target = GetApplicationEventTarget()
        var types = [kEventHotKeyPressed, kEventHotKeyReleased].map {
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32($0))
        }
        let status = InstallEventHandler(target, { _, event, context in
            guard let context, let event else { return OSStatus(eventNotHandledErr) }
            var key = EventHotKeyID()
            guard GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                                    nil, MemoryLayout<EventHotKeyID>.size, nil, &key) == noErr,
                  key.signature == 0x434D424F, let action = PanelShortcut(rawValue: key.id) else {
                return OSStatus(eventNotHandledErr)
            }
            MainActor.assumeIsolated {
                let owner = Unmanaged<GlobalShortcuts>.fromOpaque(context).takeUnretainedValue()
                owner.handle(action, pressed: GetEventKind(event) == kEventHotKeyPressed)
            }
            return noErr
        }, types.count, &types, Unmanaged.passUnretained(self).toOpaque(), &handler)
        restore { action, key in
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: 0x434D424F, id: action.rawValue)
            guard status == noErr,
                  RegisterEventHotKey(UInt32(key.code), key.carbonModifiers, id, target,
                                      OptionBits(kEventHotKeyExclusive), &ref) == noErr, let ref else { return nil }
            return { UnregisterEventHotKey(ref) }
        }
    }

    func restore(using register: @escaping Register) {
        self.register = register
        for action in PanelShortcut.allCases {
            guard let saved = defaults.dictionary(forKey: action.preference), let code = saved["code"] as? UInt16,
                  let flags = saved["modifiers"] as? UInt, let label = saved["label"] as? String else { continue }
            let key = ShortcutKey(code: code, modifiers: .init(rawValue: flags), label: label)
            guard key.valid else { continue }
            bindings[action] = key
            releases[action] = register(action, key)
            if releases[action] == nil { inactive.insert(action) }
        }
    }

    func handle(_ action: PanelShortcut, pressed: Bool) {
        guard pressed else { held.remove(action); return }
        guard held.insert(action).inserted, let key = bindings[action], !inactive.contains(action) else { return }
        if let recording { assign(key, to: recording) }
        else { onPress?(action) }
    }

    func assign(_ key: ShortcutKey, to action: PanelShortcut) {
        guard key.valid else { issue = "请同时按下 ⌘、⌥ 或 ⌃ 和一个普通按键。"; return }
        cancelRecording()
        if let existing = bindings.first(where: { $0.value.code == key.code && $0.value.modifiers == key.modifiers }) {
            if existing.key != action { issue = "此快捷键已被使用，请更换组合。"; return }
            if !inactive.contains(action) { return }
        }
        guard let release = register?(action, key) else { issue = "无法注册快捷键，请更换组合。"; return }
        releases[action]?()
        releases[action] = release
        held.remove(action)
        inactive.remove(action)
        bindings[action] = key
        defaults.set(["code": key.code, "modifiers": key.modifiers.rawValue, "label": key.label], forKey: action.preference)
    }

    func clear(_ action: PanelShortcut) {
        cancelRecording()
        releases.removeValue(forKey: action)?()
        held.remove(action)
        inactive.remove(action)
        bindings[action] = nil
        defaults.removeObject(forKey: action.preference)
    }

    func record(_ action: PanelShortcut) {
        let previous = recording
        cancelRecording()
        guard previous != action else { return }
        recording = action
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, let action = self.recording else { return event }
            guard !event.isARepeat else { return nil }
            if event.keyCode == kVK_Escape { self.cancelRecording(); return nil }
            let flags = event.modifierFlags.intersection([.control, .option, .shift, .command])
            let label = event.characters(byApplyingModifiers: []) ?? ""
            self.assign(ShortcutKey(code: event.keyCode, modifiers: flags, label: label), to: action)
            return nil
        }
    }

    func cancelRecording() {
        if let monitor { NSEvent.removeMonitor(monitor); self.monitor = nil }
        recording = nil
        issue = nil
    }

    func stop() {
        cancelRecording()
        for release in releases.values { release() }
        releases.removeAll()
        held.removeAll()
        if let handler { RemoveEventHandler(handler); self.handler = nil }
        onPress = nil
        register = nil
    }
}
