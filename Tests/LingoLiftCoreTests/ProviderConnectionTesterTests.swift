import Foundation
import Testing
@testable import LingoLiftCore

struct ProviderConnectionTesterTests {
    @Test func rejectsIncompleteProviderConfigurationBeforeNetworkCall() async {
        let tester = ProviderConnectionTester(provider: ProbeProvider())
        let config = ProviderConfiguration(
            name: "Incomplete",
            baseURL: URL(string: "https://example.com/v1/chat/completions")!,
            apiKey: "",
            model: "",
            timeout: 45,
            temperature: 0.3,
            capabilities: .init(supportsStrictJSONSchema: false, supportsJSONObjectMode: true, supportsExtraBody: true)
        )

        let result = await tester.test(configuration: config)

        #expect(result == .failure("Choose a model and save an API key before testing."))
    }

    @Test func sendsMinimalProviderProbeWhenConfigurationIsReady() async {
        let tester = ProviderConnectionTester(provider: ProbeProvider(response: #"{"ok":true}"#))
        let config = ProviderConfiguration(
            name: "Ready",
            baseURL: URL(string: "https://example.com/v1/chat/completions")!,
            apiKey: "placeholder-provider-credential",
            model: "test-model",
            timeout: 45,
            temperature: 0.3,
            capabilities: .init(supportsStrictJSONSchema: false, supportsJSONObjectMode: true, supportsExtraBody: true)
        )

        let result = await tester.test(configuration: config)

        #expect(result == .success("API test succeeded."))
    }

    @Test func reportsProviderProbeFailure() async {
        let tester = ProviderConnectionTester(provider: ProbeProvider(error: ProviderError.requestFailed("401 invalid key")))
        let config = ProviderConfiguration(
            name: "Ready",
            baseURL: URL(string: "https://example.com/v1/chat/completions")!,
            apiKey: "placeholder-provider-credential",
            model: "test-model",
            timeout: 45,
            temperature: 0.3,
            capabilities: .init(supportsStrictJSONSchema: false, supportsJSONObjectMode: true, supportsExtraBody: true)
        )

        let result = await tester.test(configuration: config)

        #expect(result == .failure("API test failed: requestFailed(\"401 invalid key\")"))
    }
}

private struct ProbeProvider: LLMProvider {
    var response = "{}"
    var error: Error?

    func complete(messages: [LLMMessage], configuration: ProviderConfiguration) async throws -> String {
        if let error {
            throw error
        }
        #expect(messages.count == 2)
        #expect(messages[0].role == .system)
        #expect(messages[1].content.contains("Return a tiny JSON object"))
        return response
    }
}
