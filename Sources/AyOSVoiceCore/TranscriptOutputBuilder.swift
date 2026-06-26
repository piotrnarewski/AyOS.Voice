import Foundation

public struct TranscriptOutputBuilder: Sendable {
    private let trailingSpace: Bool

    public init(trailingSpace: Bool) {
        self.trailingSpace = trailingSpace
    }

    public func outputText(for transcript: String) -> String {
        let trimmed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return ""
        }
        return trailingSpace ? "\(trimmed) " : trimmed
    }
}
