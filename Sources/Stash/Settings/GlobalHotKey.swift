import AppKit
import Carbon.HIToolbox

/// Registers a system-wide hotkey via Carbon (no Accessibility permission needed,
/// App-Store-safe). Fires `onFire` on the main queue when the combo is pressed.
final class GlobalHotKey {
    var onFire: (() -> Void)?

    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?
    private let signature: OSType = 0x53545348 // 'STSH'

    init() {
        installHandler()
    }

    deinit {
        unregister()
        if let handlerRef { RemoveEventHandler(handlerRef) }
    }

    func register(_ shortcut: HotKeyShortcut) {
        unregister()
        let id = EventHotKeyID(signature: signature, id: 1)
        RegisterEventHotKey(shortcut.keyCode, shortcut.carbonModifiers, id,
                            GetApplicationEventTarget(), 0, &hotKeyRef)
    }

    private func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
    }

    private func installHandler() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: UInt32(kEventHotKeyPressed))
        let callback: EventHandlerUPP = { _, _, userData in
            guard let userData else { return noErr }
            let owner = Unmanaged<GlobalHotKey>.fromOpaque(userData).takeUnretainedValue()
            DispatchQueue.main.async { owner.onFire?() }
            return noErr
        }
        InstallEventHandler(GetApplicationEventTarget(), callback, 1, &spec,
                            Unmanaged.passUnretained(self).toOpaque(), &handlerRef)
    }
}
