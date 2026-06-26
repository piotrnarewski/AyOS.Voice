import AppKit
import AyOSVoiceCore
import Combine

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settingsStore = SettingsStore()
    private var statusBarController: StatusBarController?
    private var settingsWindowController: SettingsWindowController?
    private var hotkeyManager: HotkeyManager?
    private var audioRecorder: AudioRecorder?
    private var transcriptionService: MLXAudioTranscriptionService?
    private var formatterService: MLXFormatterService?
    private var outputService: OutputService?
    private var settingsCancellable: AnyCancellable?
    private var currentSettings: AyOSVoiceSettings?
    private var modelsReady = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        AppLifetimeController().keepMenuBarAppRunning()

        let settings = settingsStore.settings
        let statusBarController = StatusBarController()
        let settingsWindowController = SettingsWindowController(settingsStore: settingsStore)
        let audioRecorder = AudioRecorder()
        let transcriptionService = MLXAudioTranscriptionService(settings: settings)
        let formatterService = MLXFormatterService(settings: settings)
        let outputService = OutputService(
            outputBuilder: TranscriptOutputBuilder(trailingSpace: settings.trailingSpace),
            restoreDelaySeconds: settings.pasteboardRestoreDelaySeconds
        )
        let hotkeyManager = HotkeyManager(keyCode: settings.hotkeyKeyCode, modifiers: settings.hotkeyModifiers)

        self.statusBarController = statusBarController
        self.settingsWindowController = settingsWindowController
        self.audioRecorder = audioRecorder
        self.transcriptionService = transcriptionService
        self.formatterService = formatterService
        self.outputService = outputService
        self.hotkeyManager = hotkeyManager
        self.currentSettings = settings

        statusBarController.onSettingsRequested = { [weak self] in
            self?.settingsWindowController?.show()
        }

        hotkeyManager.onAction = { [weak self] action in
            DispatchQueue.main.async {
                self?.handleHotkeyAction(action)
            }
        }

        settingsCancellable = settingsStore.$settings
            .dropFirst()
            .sink { [weak self] settings in
                self?.apply(settings: settings)
            }

        PermissionManager.requestMicrophoneAccess { granted in
            if !granted {
                NSLog("AyOS Voice: microphone permission was not granted")
            }
        }

        let inputMonitoringGranted = hotkeyManager.start()
        let readiness = PermissionManager.readiness(
            inputMonitoringGranted: inputMonitoringGranted,
            accessibilityPrompt: true
        )
        if !readiness.canOperate {
            PermissionManager.showMissingPermissionsAlert(readiness)
        }

        statusBarController.setStatus(.loadingModel)
        preloadModels(transcriptionService: transcriptionService, formatterService: formatterService)
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotkeyManager?.stop()
        audioRecorder?.stopRecording()
    }

    private func handleHotkeyAction(_ action: HotkeyPressStateMachine.Action) {
        switch action {
        case .startRecording:
            startRecording()
        case .stopRecording:
            stopRecordingAndTranscribe()
        case .none:
            break
        }
    }

    private func apply(settings: AyOSVoiceSettings) {
        let previousSettings = currentSettings
        currentSettings = settings

        hotkeyManager?.update(keyCode: settings.hotkeyKeyCode, modifiers: settings.hotkeyModifiers)
        outputService = OutputService(
            outputBuilder: TranscriptOutputBuilder(trailingSpace: settings.trailingSpace),
            restoreDelaySeconds: settings.pasteboardRestoreDelaySeconds
        )

        guard modelsChanged(from: previousSettings, to: settings) else {
            return
        }

        modelsReady = false
        statusBarController?.setStatus(.loadingModel)
        let transcriptionService = MLXAudioTranscriptionService(settings: settings)
        let formatterService = MLXFormatterService(settings: settings)
        self.transcriptionService = transcriptionService
        self.formatterService = formatterService
        preloadModels(transcriptionService: transcriptionService, formatterService: formatterService)
    }

    private func modelsChanged(from previousSettings: AyOSVoiceSettings?, to settings: AyOSVoiceSettings) -> Bool {
        guard let previousSettings else {
            return true
        }
        return previousSettings.transcriptionModel != settings.transcriptionModel
            || previousSettings.llmModel != settings.llmModel
            || previousSettings.formatterEnabled != settings.formatterEnabled
            || previousSettings.language != settings.language
    }

    private func preloadModels(
        transcriptionService: MLXAudioTranscriptionService,
        formatterService: MLXFormatterService
    ) {
        Task { [weak self, weak statusBarController] in
            do {
                try await transcriptionService.preload()
                try await formatterService.preload()
                await MainActor.run {
                    guard self?.transcriptionService === transcriptionService else {
                        return
                    }
                    self?.modelsReady = true
                    statusBarController?.setStatus(.idle)
                }
            } catch {
                await MainActor.run {
                    guard self?.transcriptionService === transcriptionService else {
                        return
                    }
                    statusBarController?.setStatus(.error)
                }
                NSLog("AyOS Voice: failed to preload MLX models: \(error)")
            }
        }
    }

    private func startRecording() {
        guard modelsReady else {
            statusBarController?.setStatus(.loadingModel)
            return
        }

        do {
            statusBarController?.setStatus(.recording)
            try audioRecorder?.startRecording()
        } catch {
            statusBarController?.setStatus(.error)
            NSLog("AyOS Voice: failed to start recording: \(error)")
        }
    }

    private func stopRecordingAndTranscribe() {
        let samples = audioRecorder?.stopRecording() ?? []
        guard !samples.isEmpty else {
            statusBarController?.setStatus(.idle)
            return
        }

        statusBarController?.setStatus(.transcribing)
        let transcriptionService = transcriptionService
        let formatterService = formatterService
        let outputService = outputService
        let statusBarController = statusBarController

        Task {
            do {
                let transcript = try await transcriptionService?.transcribe(samples: samples) ?? ""
                let finalText = await formatterService?.format(transcript) ?? transcript
                outputService?.insert(transcript: finalText)
                statusBarController?.setStatus(.idle)
            } catch {
                statusBarController?.setStatus(.error)
                NSLog("AyOS Voice: transcription failed: \(error)")
            }
        }
    }
}
