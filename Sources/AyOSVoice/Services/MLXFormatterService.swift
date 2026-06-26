import AyOSVoiceCore
import Foundation
import HuggingFace
import MLXHuggingFace
import MLXLMCommon
import Tokenizers

actor MLXFormatterService {
    private let settings: AyOSVoiceSettings
    private var session: ChatSession?
    private var loadingTask: Task<ChatSession, Error>?

    init(settings: AyOSVoiceSettings) {
        self.settings = settings
    }

    func preload() async throws {
        guard settings.formatterEnabled else {
            return
        }
        _ = try await loadSession()
    }

    func format(_ transcript: String) async -> String {
        let trimmed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, settings.formatterEnabled else {
            return trimmed
        }

        do {
            let session = try await loadSession()
            let prompt = """
            Clean this dictated transcript. Add punctuation, fix capitalization, remove filler words, and preserve the user's meaning. Return only the cleaned text.

            Transcript:
            \(trimmed)
            """
            let cleaned = try await session.respond(to: prompt)
            let cleanedTrimmed = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
            return cleanedTrimmed.isEmpty ? trimmed : cleanedTrimmed
        } catch {
            NSLog("AyOS Voice: formatter failed, using raw transcript: \(error)")
            return trimmed
        }
    }

    private func loadSession() async throws -> ChatSession {
        if let session {
            return session
        }

        if let loadingTask {
            return try await loadingTask.value
        }

        let task = Task {
            let container = try await #huggingFaceLoadModelContainer(
                configuration: ModelConfiguration(id: settings.llmModel)
            )
            return ChatSession(
                container,
                generateParameters: GenerateParameters(
                    maxTokens: 256,
                    temperature: 0.0,
                    topP: 1.0
                )
            )
        }
        loadingTask = task

        do {
            let loaded = try await task.value
            session = loaded
            loadingTask = nil
            return loaded
        } catch {
            loadingTask = nil
            throw error
        }
    }
}

// ChatSession is used only behind MLXFormatterService's actor isolation.
extension ChatSession: @unchecked @retroactive Sendable {}
