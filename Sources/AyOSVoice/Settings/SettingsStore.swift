import AyOSVoiceCore
import Combine
import Foundation

@MainActor
final class SettingsStore: ObservableObject {
    private static let settingsKey = "com.ayos.voice.settings"

    @Published var settings: AyOSVoiceSettings {
        didSet {
            save(settings)
        }
    }

    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        settings = Self.load(from: userDefaults)
    }

    private static func load(from userDefaults: UserDefaults) -> AyOSVoiceSettings {
        guard
            let data = userDefaults.data(forKey: settingsKey),
            let decoded = try? JSONDecoder().decode(AyOSVoiceSettings.self, from: data)
        else {
            return .defaults
        }
        return decoded
    }

    private func save(_ settings: AyOSVoiceSettings) {
        guard let data = try? JSONEncoder().encode(settings) else {
            return
        }
        userDefaults.set(data, forKey: Self.settingsKey)
    }
}
