import Foundation
import Testing
@testable import LingoLiftApp
import LingoLiftCore

struct SettingsStoreTests {
    @Test func missingDockIconPreferenceDefaultsToShown() throws {
        let oldSettingsJSON = """
        {
          "selectedPresetName": "Custom",
          "providerConfiguration": {
            "name": "Custom",
            "baseURL": "https://example.com/v1/chat/completions",
            "apiKey": "",
            "model": "test-model",
            "timeout": 30,
            "temperature": 0.2,
            "capabilities": {
              "supportsStrictJSONSchema": false,
              "supportsJSONObjectMode": true,
              "supportsExtraBody": false,
              "requiresAPIKey": true
            }
          },
          "selectedHotKey": {
            "keyCode": 37,
            "carbonModifiers": 1280,
            "title": "Command+Shift+L"
          },
          "customPrompt": "Use concise academic English.",
          "assistantFontScale": 1
        }
        """

        let settings = try JSONDecoder().decode(PersistedSettings.self, from: Data(oldSettingsJSON.utf8))

        #expect(settings.showDockIcon)
    }

    @Test func dockIconPreferenceRoundTripsThroughSettingsStore() throws {
        let suiteName = "LingoLift.SettingsStoreTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = SettingsStore(defaults: defaults)
        let settings = PersistedSettings(
            selectedPresetName: "Custom",
            providerConfiguration: ProviderPreset.all[3].configuration,
            selectedHotKey: .commandShiftL,
            customPrompt: "Use concise academic English.",
            assistantFontScale: 1.0,
            showDockIcon: false
        )

        store.save(settings)

        #expect(store.load()?.showDockIcon == false)
    }
}
