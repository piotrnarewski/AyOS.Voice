import AyOSVoiceCore
import AppKit
import Foundation

func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

func testDefaultSettingsMatchMVPRequirements() {
    let settings = AyOSVoiceSettings.defaults

    expect(settings.hotkeyKeyCode == 0x31, "default hotkey should be Space")
    expect(settings.hotkeyModifiers == 0x00040000 | 0x00080000, "default hotkey should require Ctrl+Option")
    expect(settings.transcriptionModel == "mlx-community/whisper-large-v3-turbo", "default transcription model should be MLX Whisper large v3 turbo")
    expect(settings.language == nil, "language should auto-detect by default")
    expect(settings.trailingSpace, "trailing space should be enabled by default")
    expect(settings.playStartSound, "start sound should be enabled by default")
    expect(settings.playStopSound, "stop sound should be enabled by default")
    expect(settings.showFloatingIndicator, "floating indicator should be enabled by default")
    expect(!settings.launchAtLogin, "launch at login should be disabled by default")
    expect(settings.llmModel == "mlx-community/Qwen2.5-1.5B-Instruct-4bit", "default formatter model should be Qwen2.5 1.5B 4-bit")
    expect(settings.formatterEnabled, "formatting should be enabled by default")
}

func testTranscriptOutputBuilder() {
    expect(
        TranscriptOutputBuilder(trailingSpace: true).outputText(for: "hello world") == "hello world ",
        "builder should append trailing space when enabled"
    )
    expect(
        TranscriptOutputBuilder(trailingSpace: false).outputText(for: "hello world") == "hello world",
        "builder should not append trailing space when disabled"
    )
    expect(
        TranscriptOutputBuilder(trailingSpace: true).outputText(for: "   \n\t  ") == "",
        "builder should return empty output for blank transcripts"
    )
}

func testHotkeyPressStateMachine() {
    let controlOption = UInt64(0x00040000 | 0x00080000)
    var stateMachine = HotkeyPressStateMachine(configuredKeyCode: 0x31, configuredModifiers: controlOption)

    expect(
        stateMachine.handle(.keyDown(keyCode: 0x31, modifiers: controlOption)) == .startRecording,
        "matching key down with matching modifiers should start recording"
    )
    expect(
        stateMachine.handle(.keyDown(keyCode: 0x31, modifiers: controlOption)) == .none,
        "repeated key down should not start recording twice"
    )
    expect(
        stateMachine.handle(.keyUp(keyCode: 0x31, modifiers: controlOption)) == .stopRecording,
        "matching key up with matching modifiers should stop recording"
    )
    expect(
        stateMachine.handle(.keyDown(keyCode: 0x31, modifiers: 0)) == .none,
        "matching key down without configured modifiers should be ignored"
    )
    expect(
        stateMachine.handle(.keyDown(keyCode: 0x70, modifiers: controlOption)) == .none,
        "non-matching key down should be ignored"
    )
    expect(
        stateMachine.handle(.keyUp(keyCode: 0x70, modifiers: controlOption)) == .none,
        "non-matching key up should be ignored"
    )
}

func testMenuBarAppDisablesAutomaticTermination() {
    final class AutomaticTerminationSpy: AutomaticTerminationManaging {
        var reasons: [String] = []

        func disableAutomaticTermination(_ reason: String) {
            reasons.append(reason)
        }
    }

    let spy = AutomaticTerminationSpy()
    AppLifetimeController(automaticTerminationManager: spy).keepMenuBarAppRunning()

    expect(
        spy.reasons == ["AyOS Voice runs from the menu bar"],
        "menu bar app should disable automatic termination on launch"
    )
}

func testPermissionReadinessReportsMissingPermissions() {
    let readiness = PermissionReadiness(
        microphoneGranted: true,
        inputMonitoringGranted: false,
        accessibilityGranted: false
    )

    expect(!readiness.canOperate, "app should not be fully ready when required permissions are missing")
    expect(
        readiness.missingPermissionNames == ["Input Monitoring", "Accessibility"],
        "readiness should list missing permissions in user-facing order"
    )
}

func testDefaultPasteboardRestoreDelayIsConservative() {
    expect(
        AyOSVoiceSettings.defaults.pasteboardRestoreDelaySeconds >= 0.25,
        "pasteboard restore delay should give target apps enough time to consume Cmd+V"
    )
}

func testPasteboardItemSnapshotCopiesItemDataWithoutCallingCopy() {
    let item = NSPasteboardItem()
    item.setString("hello", forType: .string)
    item.setData(Data([0x01, 0x02, 0x03]), forType: NSPasteboard.PasteboardType("com.example.binary"))

    let snapshot = PasteboardItemSnapshot.snapshot(items: [item])

    expect(snapshot.count == 1, "snapshot should preserve item count")
    expect(snapshot[0] !== item, "snapshot should create a distinct pasteboard item")
    expect(snapshot[0].string(forType: .string) == "hello", "snapshot should preserve string data")
    expect(
        snapshot[0].data(forType: NSPasteboard.PasteboardType("com.example.binary")) == Data([0x01, 0x02, 0x03]),
        "snapshot should preserve binary data"
    )
}

testDefaultSettingsMatchMVPRequirements()
testTranscriptOutputBuilder()
testHotkeyPressStateMachine()
testMenuBarAppDisablesAutomaticTermination()
testPermissionReadinessReportsMissingPermissions()
testDefaultPasteboardRestoreDelayIsConservative()
testPasteboardItemSnapshotCopiesItemDataWithoutCallingCopy()
print("AyOSVoiceCoreSmokeTests passed")
