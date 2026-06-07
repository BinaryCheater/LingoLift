import Carbon
import Foundation

struct KeyboardShortcut: Codable, Hashable, Identifiable {
    var keyCode: UInt32
    var carbonModifiers: UInt32
    var title: String

    var id: String { "\(keyCode)-\(carbonModifiers)" }

    static let commandShiftL = KeyboardShortcut(keyCode: UInt32(kVK_ANSI_L), carbonModifiers: UInt32(cmdKey | shiftKey), title: "Command+Shift+L")
    static let commandOptionL = KeyboardShortcut(keyCode: UInt32(kVK_ANSI_L), carbonModifiers: UInt32(cmdKey | optionKey), title: "Command+Option+L")
    static let controlOptionL = KeyboardShortcut(keyCode: UInt32(kVK_ANSI_L), carbonModifiers: UInt32(controlKey | optionKey), title: "Control+Option+L")
    static let presets = [commandShiftL, commandOptionL, controlOptionL]
}

final class GlobalHotKeyController: @unchecked Sendable {
    private var hotKeyRef: EventHotKeyRef?
    private var handlerInstalled = false
    private let onTrigger: @MainActor () -> Void

    init(shortcut: KeyboardShortcut, onTrigger: @escaping @MainActor () -> Void) {
        self.onTrigger = onTrigger
        register(shortcut: shortcut)
    }

    func register(shortcut: KeyboardShortcut) {
        if !handlerInstalled {
            installHandler()
            handlerInstalled = true
        }
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        let signature = OSType(UInt32(Character("L").asciiValue ?? 76) << 24)
        let id = EventHotKeyID(signature: signature, id: 1)
        RegisterEventHotKey(
            shortcut.keyCode,
            shortcut.carbonModifiers,
            id,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }

    private func installHandler() {
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, userData in
            guard let userData else { return noErr }
            let controller = Unmanaged<GlobalHotKeyController>.fromOpaque(userData).takeUnretainedValue()
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    controller.onTrigger()
                }
            }
            return noErr
        }, 1, &eventType, Unmanaged.passUnretained(self).toOpaque(), nil)
    }

    deinit {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
        }
    }
}
