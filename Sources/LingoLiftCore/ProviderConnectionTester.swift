import Foundation

public struct ProviderConnectionTester: Sendable {
    public enum Result: Equatable, Sendable {
        case success(String)
        case failure(String)
    }

    private let provider: any LLMProvider

    public init(provider: any LLMProvider) {
        self.provider = provider
    }

    public func test(configuration: ProviderConfiguration) async -> Result {
        switch configuration.setupStatus {
        case .ready:
            break
        case .missingModel:
            return .failure("Choose a model before testing.")
        case .missingAPIKey:
            return .failure("Save an API key before testing.")
        case .missingModelAndAPIKey:
            return .failure("Choose a model and save an API key before testing.")
        }

        do {
            _ = try await provider.complete(
                messages: [
                    .init(role: .system, content: "You are a provider connectivity probe. Return only JSON."),
                    .init(role: .user, content: #"Return a tiny JSON object: {"ok": true}"#)
                ],
                configuration: configuration
            )
            return .success("API test succeeded.")
        } catch {
            return .failure("API test failed: \(String(describing: error))")
        }
    }
}
