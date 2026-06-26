import AyOSVoiceCore
import Foundation
import MLX
import MLXAudioSTT

actor MLXAudioTranscriptionService {
    private let settings: AyOSVoiceSettings
    private var model: WhisperModel?
    private var loadingTask: Task<WhisperModel, Error>?

    init(settings: AyOSVoiceSettings) {
        self.settings = settings
    }

    func preload() async throws {
        _ = try await loadModel()
    }

    func transcribe(samples: [Float]) async throws -> String {
        guard !samples.isEmpty else {
            return ""
        }

        let model = try await loadModel()
        let audio = MLXArray(samples)
        let output = model.generate(
            audio: audio,
            generationParameters: STTGenerateParameters(language: settings.language)
        )
        return output.text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func loadModel() async throws -> WhisperModel {
        if let model {
            return model
        }

        if let loadingTask {
            return try await loadingTask.value
        }

        let task = Task {
            try await WhisperModel.fromPretrained(settings.transcriptionModel)
        }
        loadingTask = task

        do {
            let loaded = try await task.value
            model = loaded
            loadingTask = nil
            return loaded
        } catch {
            loadingTask = nil
            throw error
        }
    }
}

extension WhisperModel: @unchecked @retroactive Sendable {}
