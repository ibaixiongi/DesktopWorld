import Carbon.HIToolbox
import Foundation

enum Shortcut: Int, CaseIterable, Identifiable {
    case controlOptionW, controlOptionD, commandShiftOptionW
    var id: Int { rawValue }
    var display: String {
        switch self {
        case .controlOptionW: return "⌃⌥W"
        case .controlOptionD: return "⌃⌥D"
        case .commandShiftOptionW: return "⌘⇧⌥W"
        }
    }
    var key: UInt32 { UInt32(self == .controlOptionD ? kVK_ANSI_D : kVK_ANSI_W) }
    var modifiers: UInt32 {
        UInt32(self == .commandShiftOptionW ? cmdKey | shiftKey | optionKey : controlKey | optionKey)
    }
}

/// Carbon's registered shortcut avoids a global keyboard listener.
final class ShortcutRegistration {
    private static let signature: OSType = 0x44574c44
    private var handler: EventHandlerRef?
    private var key: EventHotKeyRef?
    private let action: () -> Void
    private(set) var current: Shortcut?
    init(_ action: @escaping () -> Void) {
        self.action = action
        var event = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, context -> OSStatus in
                guard let context, let event else { return OSStatus(eventNotHandledErr) }
                var id = EventHotKeyID()
                let status = GetEventParameter(
                    event, EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
                guard status == noErr, id.signature == ShortcutRegistration.signature, id.id == 1 else {
                    return OSStatus(eventNotHandledErr)
                }
                Unmanaged<ShortcutRegistration>.fromOpaque(context).takeUnretainedValue().action()
                return noErr
            }, 1, &event, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }
    @discardableResult func register(_ choice: Shortcut) -> Bool {
        guard handler != nil else { return false }
        if current == choice { return true }
        var result: EventHotKeyRef?
        let id = EventHotKeyID(signature: Self.signature, id: 1)
        let status = RegisterEventHotKey(choice.key, choice.modifiers, id, GetApplicationEventTarget(), 0, &result)
        guard status == noErr, let result else { return false }
        if let key { UnregisterEventHotKey(key) }
        key = result
        current = choice
        return true
    }
    /// Exercise the Carbon event handler inside our own application without
    /// sending key presses or intercepting the user's keyboard.
    static func sendTestEvent() -> Bool {
        var event: EventRef?
        guard
            CreateEvent(
                nil, OSType(kEventClassKeyboard), UInt32(kEventHotKeyPressed),
                GetCurrentEventTime(), 0, &event) == noErr, let event
        else { return false }
        defer { ReleaseEvent(event) }
        var id = EventHotKeyID(signature: signature, id: 1)
        let status = SetEventParameter(
            event, EventParamName(kEventParamDirectObject),
            EventParamType(typeEventHotKeyID), MemoryLayout<EventHotKeyID>.size, &id)
        return status == noErr && SendEventToEventTarget(event, GetApplicationEventTarget()) == noErr
    }
    deinit {
        if let key { UnregisterEventHotKey(key) }
        if let handler { RemoveEventHandler(handler) }
    }
}
