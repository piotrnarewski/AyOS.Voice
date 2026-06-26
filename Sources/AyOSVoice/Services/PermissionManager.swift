import AppKit
@preconcurrency import ApplicationServices
import AVFoundation
import AyOSVoiceCore

enum PermissionManager {
    static func requestMicrophoneAccess(_ completion: @escaping @Sendable (Bool) -> Void) {
        AVCaptureDevice.requestAccess(for: .audio, completionHandler: completion)
    }

    static func isAccessibilityTrusted(prompt: Bool) -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: prompt] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    static func readiness(inputMonitoringGranted: Bool, accessibilityPrompt: Bool) -> PermissionReadiness {
        PermissionReadiness(
            microphoneGranted: AVCaptureDevice.authorizationStatus(for: .audio) == .authorized,
            inputMonitoringGranted: inputMonitoringGranted,
            accessibilityGranted: isAccessibilityTrusted(prompt: accessibilityPrompt)
        )
    }

    @MainActor
    static func showMissingPermissionsAlert(_ readiness: PermissionReadiness) {
        guard !readiness.canOperate else {
            return
        }

        let missing = readiness.missingPermissionNames.joined(separator: ", ")
        let alert = NSAlert()
        alert.messageText = "AyOS Voice needs permissions"
        alert.informativeText = "Grant these permissions in System Settings, then restart AyOS Voice: \(missing)."
        alert.addButton(withTitle: "Open Privacy Settings")
        alert.addButton(withTitle: "Cancel")
        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            openPrivacySettings()
        }
    }

    @MainActor
    private static func openPrivacySettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy") else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}
