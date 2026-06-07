import Foundation
import Testing
@testable import LingoLiftCore

struct ProviderTests {
    @Test func providerPresetsIncludeRequiredOpenAICompatibleProviders() {
        let names = ProviderPreset.all.map(\.name)

        #expect(names == ["SiliconFlow", "DeepSeek", "Doubao/Volcengine", "Custom"])
        #expect(ProviderPreset.all.allSatisfy { $0.configuration.baseURL.absoluteString.hasSuffix("/chat/completions") })
    }

    @Test func openAICompatibleRequestUsesJSONObjectWhenSupported() throws {
        let provider = OpenAICompatibleProvider(urlSession: .shared)
        let config = ProviderConfiguration(
            name: "Test",
            baseURL: URL(string: "https://example.com/v1/chat/completions")!,
            apiKey: "placeholder-provider-credential",
            model: "test-model",
            timeout: 20,
            temperature: 0.2,
            capabilities: .init(supportsStrictJSONSchema: false, supportsJSONObjectMode: true, supportsExtraBody: false)
        )

        let body = try provider.makeRequestBody(
            messages: [.init(role: .user, content: "Return JSON")],
            configuration: config
        )

        #expect(body["model"] as? String == "test-model")
        #expect(body["temperature"] as? Double == 0.2)
        #expect((body["response_format"] as? [String: String])?["type"] == "json_object")
    }
}
