import Foundation

public struct PermissionReadiness: Equatable, Sendable {
    public var microphoneGranted: Bool
    public var inputMonitoringGranted: Bool
    public var accessibilityGranted: Bool

    public init(
        microphoneGranted: Bool,
        inputMonitoringGranted: Bool,
        accessibilityGranted: Bool
    ) {
        self.microphoneGranted = microphoneGranted
        self.inputMonitoringGranted = inputMonitoringGranted
        self.accessibilityGranted = accessibilityGranted
    }

    public var canOperate: Bool {
        microphoneGranted && inputMonitoringGranted && accessibilityGranted
    }

    public var missingPermissionNames: [String] {
        var names: [String] = []
        if !microphoneGranted {
            names.append("Microphone")
        }
        if !inputMonitoringGranted {
            names.append("Input Monitoring")
        }
        if !accessibilityGranted {
            names.append("Accessibility")
        }
        return names
    }
}
