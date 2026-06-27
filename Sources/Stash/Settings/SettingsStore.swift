import Foundation
import ServiceManagement

/// User-facing toggles, persisted in UserDefaults (launch-at-login lives in
/// the system via `SMAppService`). Shared by the monitor, cleanup and the popover.
@MainActor
final class SettingsStore: ObservableObject {

    @Published var ignorePasswordFields: Bool { didSet { defaults.set(ignorePasswordFields, forKey: K.ignore) } }
    @Published var pauseCapture: Bool         { didSet { defaults.set(pauseCapture, forKey: K.pause) } }
    @Published var autoClear: Bool            { didSet { defaults.set(autoClear, forKey: K.autoClear) } }
    @Published var launchAtLogin: Bool        { didSet { applyLaunchAtLogin(launchAtLogin) } }
    @Published var hotKey: HotKeyShortcut     { didSet { saveHotKey() } }

    private let defaults = UserDefaults.standard

    private enum K {
        static let ignore = "ignorePasswordFields"
        static let pause = "pauseCapture"
        static let autoClear = "autoClear"
        static let hotkey = "hotKey"
    }

    init() {
        defaults.register(defaults: [K.ignore: true, K.autoClear: true, K.pause: false])
        // didSet does not fire for initializer assignments — no accidental register() here.
        ignorePasswordFields = defaults.bool(forKey: K.ignore)
        pauseCapture = defaults.bool(forKey: K.pause)
        autoClear = defaults.bool(forKey: K.autoClear)
        launchAtLogin = (SMAppService.mainApp.status == .enabled)

        if let data = defaults.data(forKey: K.hotkey),
           let decoded = try? JSONDecoder().decode(HotKeyShortcut.self, from: data) {
            hotKey = decoded
        } else {
            hotKey = .defaultToggle
        }
    }

    private func saveHotKey() {
        if let data = try? JSONEncoder().encode(hotKey) { defaults.set(data, forKey: K.hotkey) }
    }

    private func applyLaunchAtLogin(_ enabled: Bool) {
        do {
            switch (enabled, SMAppService.mainApp.status) {
            case (true, let s) where s != .enabled:  try SMAppService.mainApp.register()
            case (false, .enabled):                  try SMAppService.mainApp.unregister()
            default:                                  break
            }
        } catch {
            NSLog("[Stash] launch-at-login change failed: \(error.localizedDescription)")
        }
    }
}
