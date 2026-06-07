import Foundation
import LingoLiftCore

struct PersistedSettings: Codable, Equatable {
    var selectedPresetName: String
    var providerConfiguration: ProviderConfiguration
    var selectedHotKey: KeyboardShortcut
    var customPrompt: String
    var assistantFontScale: Double
    var showDockIcon: Bool

    init(
        selectedPresetName: String,
        providerConfiguration: ProviderConfiguration,
        selectedHotKey: KeyboardShortcut,
        customPrompt: String,
        assistantFontScale: Double = 1.0,
        showDockIcon: Bool = true
    ) {
        self.selectedPresetName = selectedPresetName
        self.providerConfiguration = providerConfiguration
        self.selectedHotKey = selectedHotKey
        self.customPrompt = customPrompt
        self.assistantFontScale = assistantFontScale
        self.showDockIcon = showDockIcon
    }

    enum CodingKeys: String, CodingKey {
        case selectedPresetName
        case providerConfiguration
        case selectedHotKey
        case customPrompt
        case assistantFontScale
        case showDockIcon
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaultPreset = ProviderPreset.all[0]
        selectedPresetName = (try? container.decode(String.self, forKey: .selectedPresetName)) ?? defaultPreset.name
        providerConfiguration = (try? container.decode(ProviderConfiguration.self, forKey: .providerConfiguration)) ?? defaultPreset.configuration
        selectedHotKey = (try? container.decode(KeyboardShortcut.self, forKey: .selectedHotKey)) ?? .commandShiftL
        customPrompt = (try? container.decode(String.self, forKey: .customPrompt)) ?? PatternEngine.defaultAdditionalInstructions
        assistantFontScale = (try? container.decode(Double.self, forKey: .assistantFontScale)) ?? 1.0
        showDockIcon = (try? container.decode(Bool.self, forKey: .showDockIcon)) ?? true
    }
}

final class SettingsStore {
    private let defaults: UserDefaults
    private let key = "LingoLift.PersistedSettings.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> PersistedSettings? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(PersistedSettings.self, from: data)
    }

    func save(_ settings: PersistedSettings) {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        defaults.set(data, forKey: key)
    }
}
