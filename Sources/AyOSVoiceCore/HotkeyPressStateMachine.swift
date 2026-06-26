import Foundation

public struct HotkeyPressStateMachine: Sendable {
    public enum Input: Equatable, Sendable {
        case keyDown(keyCode: UInt16, modifiers: UInt64)
        case keyUp(keyCode: UInt16, modifiers: UInt64)
    }

    public enum Action: Equatable, Sendable {
        case startRecording
        case stopRecording
        case none
    }

    private let configuredKeyCode: UInt16
    private let configuredModifiers: UInt64
    private var isPressed = false

    public init(configuredKeyCode: UInt16, configuredModifiers: UInt64) {
        self.configuredKeyCode = configuredKeyCode
        self.configuredModifiers = Self.normalizedModifiers(configuredModifiers)
    }

    public mutating func handle(_ input: Input) -> Action {
        switch input {
        case let .keyDown(keyCode, modifiers):
            guard matches(keyCode: keyCode, modifiers: modifiers), !isPressed else {
                return .none
            }
            isPressed = true
            return .startRecording
        case let .keyUp(keyCode, modifiers):
            guard matches(keyCode: keyCode, modifiers: modifiers), isPressed else {
                return .none
            }
            isPressed = false
            return .stopRecording
        }
    }

    private func matches(keyCode: UInt16, modifiers: UInt64) -> Bool {
        keyCode == configuredKeyCode && Self.normalizedModifiers(modifiers) == configuredModifiers
    }

    private static func normalizedModifiers(_ modifiers: UInt64) -> UInt64 {
        modifiers & (0x00010000 | 0x00020000 | 0x00040000 | 0x00080000 | 0x00100000)
    }
}
