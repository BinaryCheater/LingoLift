import AppKit
import LingoLiftCore

struct CapturedInput: Sendable {
    enum Source: String, Sendable {
        case auto
        case selection
        case clipboard
        case manual
    }

    var text: String
    var source: Source
}

final class SelectionBridge: Sendable {
    @MainActor
    func captureInput() async -> CapturedInput {
        if let selected = readSelectedTextByTemporaryCopy() {
            return CapturedInput(text: selected, source: .selection)
        }
        if let clipboard = PlainTextInputClassifier.usablePlainText(from: NSPasteboard.general.string(forType: .string)) {
            return CapturedInput(text: clipboard, source: .clipboard)
        }
        return CapturedInput(text: "", source: .manual)
    }

    @MainActor
    func replaceSelection(with text: String) {
        let pasteboard = NSPasteboard.general
        let snapshot = PasteboardSnapshot.capture(from: pasteboard)
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        sendCommand("v")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            snapshot.restore(to: pasteboard)
        }
    }

    @MainActor
    private func readSelectedTextByTemporaryCopy() -> String? {
        let pasteboard = NSPasteboard.general
        let snapshot = PasteboardSnapshot.capture(from: pasteboard)
        let previousChangeCount = pasteboard.changeCount
        sendCommand("c")

        let deadline = Date().addingTimeInterval(0.35)
        var copied: String?
        while Date() < deadline {
            RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.03))
            if pasteboard.changeCount != previousChangeCount {
                copied = PlainTextInputClassifier.usablePlainText(from: pasteboard.string(forType: .string))
                break
            }
        }
        snapshot.restore(to: pasteboard)
        return copied
    }

    @MainActor
    private func sendCommand(_ key: String) {
        guard let scalar = key.unicodeScalars.first else { return }
        let source = CGEventSource(stateID: .combinedSessionState)
        let keyCode = CGKeyCode(scalar.value == 99 ? 8 : 9)
        let down = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true)
        let up = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false)
        down?.flags = .maskCommand
        up?.flags = .maskCommand
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }
}

private struct PasteboardSnapshot {
    var items: [[NSPasteboard.PasteboardType: Data]]

    static func capture(from pasteboard: NSPasteboard) -> PasteboardSnapshot {
        let items = pasteboard.pasteboardItems?.map { item in
            Dictionary(uniqueKeysWithValues: item.types.compactMap { type in
                item.data(forType: type).map { (type, $0) }
            })
        } ?? []
        return PasteboardSnapshot(items: items)
    }

    func restore(to pasteboard: NSPasteboard) {
        pasteboard.clearContents()
        let restored = items.map { values in
            let item = NSPasteboardItem()
            values.forEach { item.setData($0.value, forType: $0.key) }
            return item
        }
        pasteboard.writeObjects(restored)
    }
}
