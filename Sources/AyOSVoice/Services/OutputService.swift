import AppKit
import AyOSVoiceCore
import CoreGraphics

@MainActor
final class OutputService {
    private let outputBuilder: TranscriptOutputBuilder
    private let restoreDelaySeconds: Double

    init(outputBuilder: TranscriptOutputBuilder, restoreDelaySeconds: Double) {
        self.outputBuilder = outputBuilder
        self.restoreDelaySeconds = restoreDelaySeconds
    }

    func insert(transcript: String) {
        let text = outputBuilder.outputText(for: transcript)
        guard !text.isEmpty else {
            return
        }

        pasteWithClipboard(text)
    }

    private func pasteWithClipboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        let previousItems = PasteboardItemSnapshot.snapshot(items: pasteboard.pasteboardItems ?? [])

        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        postCommandV()

        DispatchQueue.main.asyncAfter(deadline: .now() + restoreDelaySeconds) {
            pasteboard.clearContents()
            if !previousItems.isEmpty {
                pasteboard.writeObjects(previousItems)
            }
        }
    }

    private func postCommandV() {
        let source = CGEventSource(stateID: .hidSystemState)
        let vKeyCode: CGKeyCode = 0x09
        let keyDown = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: true)
        let keyUp = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: false)
        keyDown?.flags = .maskCommand
        keyUp?.flags = .maskCommand
        keyDown?.post(tap: .cghidEventTap)
        keyUp?.post(tap: .cghidEventTap)
    }
}
