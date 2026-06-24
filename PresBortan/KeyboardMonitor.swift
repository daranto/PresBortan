import AppKit
import CoreGraphics

nonisolated final class KeyboardMonitor: @unchecked Sendable {
    typealias ConfigurationProvider = @Sendable () -> ShortcutConfiguration

    private let configurationProvider: ConfigurationProvider
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var interceptedKeyCodes = Set<Int64>()

    private static let syntheticEventMarker: Int64 = 0x5052_4553_424F_5254

    init(configurationProvider: @escaping ConfigurationProvider) {
        self.configurationProvider = configurationProvider
    }

    func start() throws {
        guard eventTap == nil else { return }

        let eventMask = CGEventMask(1 << CGEventType.keyDown.rawValue)
            | CGEventMask(1 << CGEventType.keyUp.rawValue)

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: Self.eventTapCallback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            throw KeyboardMonitorError.couldNotCreateEventTap
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        eventTap = tap
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    func stop() {
        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        if let eventTap {
            CGEvent.tapEnable(tap: eventTap, enable: false)
        }
        runLoopSource = nil
        eventTap = nil
        interceptedKeyCodes.removeAll()
    }

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let eventTap {
                CGEvent.tapEnable(tap: eventTap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        guard event.getIntegerValueField(.eventSourceUserData) != Self.syntheticEventMarker else {
            return Unmanaged.passUnretained(event)
        }

        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        if type == .keyUp {
            guard interceptedKeyCodes.remove(keyCode) != nil else {
                return Unmanaged.passUnretained(event)
            }
            return nil
        }

        guard type == .keyDown else {
            return Unmanaged.passUnretained(event)
        }

        guard let frontmostApplication = NSWorkspace.shared.frontmostApplication,
              frontmostApplication.bundleIdentifier == "com.apple.finder" else {
            return Unmanaged.passUnretained(event)
        }

        let reservedModifiers: CGEventFlags = [.maskCommand, .maskControl, .maskAlternate, .maskShift]
        guard event.flags.intersection(reservedModifiers).isEmpty else {
            return Unmanaged.passUnretained(event)
        }

        let finderIsEditingText = Self.hasFocusedTextInput(in: frontmostApplication)
        guard let action = configurationProvider().action(
            for: keyCode,
            finderIsEditingText: finderIsEditingText
        ) else {
            return Unmanaged.passUnretained(event)
        }

        let isRepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
        if !isRepeat {
            interceptedKeyCodes.insert(keyCode)
            perform(action)
        }

        return nil
    }

    private static func hasFocusedTextInput(in application: NSRunningApplication) -> Bool {
        let applicationElement = AXUIElementCreateApplication(application.processIdentifier)
        var focusedValue: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            applicationElement,
            kAXFocusedUIElementAttribute as CFString,
            &focusedValue
        ) == .success,
            let focusedValue,
            CFGetTypeID(focusedValue) == AXUIElementGetTypeID()
        else {
            return false
        }

        let focusedElement = focusedValue as! AXUIElement
        var roleValue: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            focusedElement,
            kAXRoleAttribute as CFString,
            &roleValue
        ) == .success,
            let role = roleValue as? String
        else {
            return false
        }

        return role == kAXTextFieldRole as String
            || role == kAXTextAreaRole as String
            || role == kAXComboBoxRole as String
    }

    private func perform(_ action: FinderAction) {
        switch action {
        case .open:
            postShortcut(keyCode: KeyCode.o, flags: .maskCommand)
        case .moveToTrash:
            postShortcut(keyCode: CGKeyCode(KeyCode.delete), flags: .maskCommand)
        }
    }

    private func postShortcut(keyCode: CGKeyCode, flags: CGEventFlags) {
        guard let source = CGEventSource(stateID: .hidSystemState),
              let keyDown = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false) else { return }

        keyDown.flags = flags
        keyUp.flags = flags
        keyDown.setIntegerValueField(.eventSourceUserData, value: Self.syntheticEventMarker)
        keyUp.setIntegerValueField(.eventSourceUserData, value: Self.syntheticEventMarker)
        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }

    private static let eventTapCallback: CGEventTapCallBack = { _, type, event, userInfo in
        guard let userInfo else { return Unmanaged.passUnretained(event) }
        let monitor = Unmanaged<KeyboardMonitor>.fromOpaque(userInfo).takeUnretainedValue()
        return monitor.handle(type: type, event: event)
    }
}

enum KeyboardMonitorError: LocalizedError {
    case couldNotCreateEventTap

    var errorDescription: String? {
        "Der Tastaturzugriff konnte nicht gestartet werden. Prüfe die Bedienungshilfen-Berechtigung."
    }
}
