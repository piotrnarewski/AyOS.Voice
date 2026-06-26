import Foundation

public struct AyOSVoiceSettings: Codable, Equatable, Sendable {
    public var hotkeyKeyCode: UInt16
    public var hotkeyModifiers: UInt64
    public var transcriptionModel: String
    public var language: String?
    public var formatterEnabled: Bool
    public var llmModel: String
    public var trailingSpace: Bool
    public var playStartSound: Bool
    public var playStopSound: Bool
    public var showFloatingIndicator: Bool
    public var launchAtLogin: Bool
    public var pasteboardRestoreDelaySeconds: Double

    public static let defaults = AyOSVoiceSettings(
        hotkeyKeyCode: 0x31,
        hotkeyModifiers: 0x00040000 | 0x00080000,
        transcriptionModel: "mlx-community/whisper-large-v3-turbo",
        language: nil,
        formatterEnabled: true,
        llmModel: "mlx-community/Qwen2.5-1.5B-Instruct-4bit",
        trailingSpace: true,
        playStartSound: true,
        playStopSound: true,
        showFloatingIndicator: true,
        launchAtLogin: false,
        pasteboardRestoreDelaySeconds: 0.35
    )

    public init(
        hotkeyKeyCode: UInt16,
        hotkeyModifiers: UInt64,
        transcriptionModel: String,
        language: String?,
        formatterEnabled: Bool,
        llmModel: String,
        trailingSpace: Bool,
        playStartSound: Bool,
        playStopSound: Bool,
        showFloatingIndicator: Bool,
        launchAtLogin: Bool,
        pasteboardRestoreDelaySeconds: Double
    ) {
        self.hotkeyKeyCode = hotkeyKeyCode
        self.hotkeyModifiers = hotkeyModifiers
        self.transcriptionModel = transcriptionModel
        self.language = language
        self.formatterEnabled = formatterEnabled
        self.llmModel = llmModel
        self.trailingSpace = trailingSpace
        self.playStartSound = playStartSound
        self.playStopSound = playStopSound
        self.showFloatingIndicator = showFloatingIndicator
        self.launchAtLogin = launchAtLogin
        self.pasteboardRestoreDelaySeconds = pasteboardRestoreDelaySeconds
    }
}
