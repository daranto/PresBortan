import AppKit
import ApplicationServices
import Observation

@MainActor
@Observable
final class AppController {
    private(set) var accessibilityGranted = false
    private(set) var monitorRunning = false
    private(set) var lastError: String?

    var openWithReturn: Bool {
        didSet { defaults.set(openWithReturn, forKey: Keys.openWithReturn) }
    }

    var openWithEnter: Bool {
        didSet { defaults.set(openWithEnter, forKey: Keys.openWithEnter) }
    }

    var trashWithDelete: Bool {
        didSet { defaults.set(trashWithDelete, forKey: Keys.trashWithDelete) }
    }

    var trashWithForwardDelete: Bool {
        didSet { defaults.set(trashWithForwardDelete, forKey: Keys.trashWithForwardDelete) }
    }

    private let defaults: UserDefaults
    private var keyboardMonitor: KeyboardMonitor?
    private var permissionTimer: Timer?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Keys.openWithReturn: true,
            Keys.openWithEnter: true,
            Keys.trashWithDelete: false,
            Keys.trashWithForwardDelete: false,
        ])
        openWithReturn = defaults.bool(forKey: Keys.openWithReturn)
        openWithEnter = defaults.bool(forKey: Keys.openWithEnter)
        trashWithDelete = defaults.bool(forKey: Keys.trashWithDelete)
        trashWithForwardDelete = defaults.bool(forKey: Keys.trashWithForwardDelete)
    }

    var enabledShortcuts: ShortcutConfiguration {
        ShortcutConfiguration(
            openWithReturn: openWithReturn,
            openWithEnter: openWithEnter,
            trashWithDelete: trashWithDelete,
            trashWithForwardDelete: trashWithForwardDelete
        )
    }

    func start() {
        refreshPermission()
        startPermissionChecks()
    }

    func stop() {
        permissionTimer?.invalidate()
        permissionTimer = nil
        keyboardMonitor?.stop()
        keyboardMonitor = nil
        monitorRunning = false
    }

    func requestAccessibilityPermission() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        accessibilityGranted = AXIsProcessTrustedWithOptions(options)
        if accessibilityGranted {
            installMonitor()
        }
    }

    func openAccessibilitySettings() {
        guard let url = URL(
            string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        ) else { return }
        NSWorkspace.shared.open(url)
    }

    func quit() {
        NSApplication.shared.terminate(nil)
    }

    private func startPermissionChecks() {
        permissionTimer?.invalidate()
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refreshPermission()
            }
        }
    }

    private func refreshPermission() {
        let trusted = AXIsProcessTrusted()
        guard trusted != accessibilityGranted || (trusted && keyboardMonitor == nil) else { return }

        accessibilityGranted = trusted
        if trusted {
            installMonitor()
        } else {
            keyboardMonitor?.stop()
            keyboardMonitor = nil
            monitorRunning = false
        }
    }

    private func installMonitor() {
        keyboardMonitor?.stop()
        let monitor = KeyboardMonitor { [weak self] in
            MainActor.assumeIsolated {
                self?.enabledShortcuts ?? .disabled
            }
        }

        do {
            try monitor.start()
            keyboardMonitor = monitor
            monitorRunning = true
            lastError = nil
        } catch {
            keyboardMonitor = nil
            monitorRunning = false
            lastError = error.localizedDescription
        }
    }

    private enum Keys {
        static let openWithReturn = "openWithReturn"
        static let openWithEnter = "openWithEnter"
        static let trashWithDelete = "trashWithDelete"
        static let trashWithForwardDelete = "trashWithForwardDelete"
    }
}
