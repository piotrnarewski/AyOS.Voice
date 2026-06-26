import AppKit
import AyOSVoiceCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var settingsStore: SettingsStore
    @State private var isRecordingHotkey = false
    @State private var transcriptionModelDraft = ""
    @State private var formatterModelDraft = ""

    var body: some View {
        Form {
            Section("Hotkey") {
                HStack {
                    Text("Shortcut")
                    Spacer()
                    HotkeyRecorderView(
                        keyCode: settingsStore.settings.hotkeyKeyCode,
                        modifiers: settingsStore.settings.hotkeyModifiers,
                        isRecording: $isRecordingHotkey
                    ) { keyCode, modifiers in
                        updateSettings {
                            $0.hotkeyKeyCode = keyCode
                            $0.hotkeyModifiers = modifiers
                        }
                    }
                    .frame(width: 220, height: 32)
                }
            }

            Section("Models") {
                TextField(
                    "Transcription model",
                    text: $transcriptionModelDraft
                )
                TextField(
                    "Formatter model",
                    text: $formatterModelDraft
                )
                Toggle(
                    "Enable formatter",
                    isOn: binding(get: { $0.formatterEnabled }, set: { $0.formatterEnabled = $1 })
                )
                HStack {
                    Spacer()
                    Button("Apply Models") {
                        applyModelDrafts()
                    }
                    .disabled(!hasModelDraftChanges)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 520, height: 360)
        .onAppear {
            syncModelDrafts()
        }
        .onChange(of: settingsStore.settings.transcriptionModel) {
            syncModelDrafts()
        }
        .onChange(of: settingsStore.settings.llmModel) {
            syncModelDrafts()
        }
    }

    private var hasModelDraftChanges: Bool {
        transcriptionModelDraft.trimmingCharacters(in: .whitespacesAndNewlines) != settingsStore.settings.transcriptionModel
            || formatterModelDraft.trimmingCharacters(in: .whitespacesAndNewlines) != settingsStore.settings.llmModel
    }

    private func binding<Value>(
        get: @escaping (AyOSVoiceSettings) -> Value,
        set: @escaping (inout AyOSVoiceSettings, Value) -> Void
    ) -> Binding<Value> {
        Binding {
            get(settingsStore.settings)
        } set: { value in
            updateSettings {
                set(&$0, value)
            }
        }
    }

    private func updateSettings(_ update: (inout AyOSVoiceSettings) -> Void) {
        var updated = settingsStore.settings
        update(&updated)
        settingsStore.settings = updated
    }

    private func syncModelDrafts() {
        transcriptionModelDraft = settingsStore.settings.transcriptionModel
        formatterModelDraft = settingsStore.settings.llmModel
    }

    private func applyModelDrafts() {
        let transcriptionModel = transcriptionModelDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let formatterModel = formatterModelDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !transcriptionModel.isEmpty, !formatterModel.isEmpty else {
            syncModelDrafts()
            return
        }

        updateSettings {
            $0.transcriptionModel = transcriptionModel
            $0.llmModel = formatterModel
        }
    }
}

private struct HotkeyRecorderView: NSViewRepresentable {
    let keyCode: UInt16
    let modifiers: UInt64
    @Binding var isRecording: Bool
    let onChange: (UInt16, UInt64) -> Void

    func makeNSView(context: Context) -> HotkeyRecorderButton {
        let button = HotkeyRecorderButton()
        button.bezelStyle = .rounded
        button.target = context.coordinator
        button.action = #selector(Coordinator.toggleRecording)
        button.onCapturedHotkey = { keyCode, modifiers in
            onChange(keyCode, modifiers)
            isRecording = false
        }
        return button
    }

    func updateNSView(_ nsView: HotkeyRecorderButton, context: Context) {
        nsView.title = isRecording ? "Type shortcut..." : HotkeyFormatter.label(keyCode: keyCode, modifiers: modifiers)
        nsView.isRecordingHotkey = isRecording
        nsView.onCapturedHotkey = { keyCode, modifiers in
            onChange(keyCode, modifiers)
            isRecording = false
        }
        if isRecording {
            nsView.window?.makeFirstResponder(nsView)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(isRecording: $isRecording)
    }

    final class Coordinator: NSObject {
        @Binding private var isRecording: Bool

        init(isRecording: Binding<Bool>) {
            _isRecording = isRecording
        }

        @objc func toggleRecording() {
            isRecording.toggle()
        }
    }
}

private final class HotkeyRecorderButton: NSButton {
    var isRecordingHotkey = false
    var onCapturedHotkey: ((UInt16, UInt64) -> Void)?

    override var acceptsFirstResponder: Bool {
        true
    }

    override func keyDown(with event: NSEvent) {
        guard isRecordingHotkey else {
            super.keyDown(with: event)
            return
        }

        if event.keyCode == 53 {
            isRecordingHotkey = false
            return
        }

        onCapturedHotkey?(event.keyCode, HotkeyFormatter.normalizedModifiers(UInt64(event.modifierFlags.rawValue)))
    }
}

private enum HotkeyFormatter {
    static func label(keyCode: UInt16, modifiers: UInt64) -> String {
        let modifierLabel = modifierNames(modifiers).joined(separator: "+")
        let keyLabel = keyName(keyCode)
        guard !modifierLabel.isEmpty else {
            return keyLabel
        }
        return "\(modifierLabel)+\(keyLabel)"
    }

    static func normalizedModifiers(_ modifiers: UInt64) -> UInt64 {
        modifiers & UInt64((NSEvent.ModifierFlags.command.rawValue
                            | NSEvent.ModifierFlags.shift.rawValue
                            | NSEvent.ModifierFlags.control.rawValue
                            | NSEvent.ModifierFlags.option.rawValue
                            | NSEvent.ModifierFlags.capsLock.rawValue))
    }

    private static func modifierNames(_ modifiers: UInt64) -> [String] {
        var names: [String] = []
        if modifiers & UInt64(NSEvent.ModifierFlags.control.rawValue) != 0 {
            names.append("Ctrl")
        }
        if modifiers & UInt64(NSEvent.ModifierFlags.option.rawValue) != 0 {
            names.append("Option")
        }
        if modifiers & UInt64(NSEvent.ModifierFlags.shift.rawValue) != 0 {
            names.append("Shift")
        }
        if modifiers & UInt64(NSEvent.ModifierFlags.command.rawValue) != 0 {
            names.append("Command")
        }
        if modifiers & UInt64(NSEvent.ModifierFlags.capsLock.rawValue) != 0 {
            names.append("Caps Lock")
        }
        return names
    }

    private static func keyName(_ keyCode: UInt16) -> String {
        switch keyCode {
        case 0x31:
            return "Space"
        case 0x24:
            return "Return"
        case 0x30:
            return "Tab"
        case 0x33:
            return "Delete"
        case 0x35:
            return "Escape"
        case 0x7A:
            return "F1"
        case 0x78:
            return "F2"
        case 0x63:
            return "F3"
        case 0x76:
            return "F4"
        case 0x60:
            return "F5"
        case 0x61:
            return "F6"
        case 0x62:
            return "F7"
        case 0x64:
            return "F8"
        case 0x65:
            return "F9"
        case 0x6D:
            return "F10"
        case 0x67:
            return "F11"
        case 0x6F:
            return "F12"
        case 0x69:
            return "F13"
        case 0x6B:
            return "F14"
        case 0x71:
            return "F15"
        case 0x6A:
            return "F16"
        case 0x40:
            return "F17"
        case 0x4F:
            return "F18"
        case 0x50:
            return "F19"
        default:
            return "Key \(keyCode)"
        }
    }
}
