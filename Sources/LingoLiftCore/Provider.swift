import Foundation

public enum LLMRole: String, Codable, Sendable {
    case system
    case user
    case assistant
}

public struct LLMMessage: Codable, Equatable, Sendable {
    public var role: LLMRole
    public var content: String

    public init(role: LLMRole, content: String) {
        self.role = role
        self.content = content
    }
}

public struct ProviderCapabilities: Codable, Equatable, Sendable {
    public var supportsStrictJSONSchema: Bool
    public var supportsJSONObjectMode: Bool
    public var supportsExtraBody: Bool
    public var requiresAPIKey: Bool

    public init(
        supportsStrictJSONSchema: Bool,
        supportsJSONObjectMode: Bool,
        supportsExtraBody: Bool,
        requiresAPIKey: Bool = true
    ) {
        self.supportsStrictJSONSchema = supportsStrictJSONSchema
        self.supportsJSONObjectMode = supportsJSONObjectMode
        self.supportsExtraBody = supportsExtraBody
        self.requiresAPIKey = requiresAPIKey
    }

    enum CodingKeys: String, CodingKey {
        case supportsStrictJSONSchema
        case supportsJSONObjectMode
        case supportsExtraBody
        case requiresAPIKey
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        supportsStrictJSONSchema = try container.decode(Bool.self, forKey: .supportsStrictJSONSchema)
        supportsJSONObjectMode = try container.decode(Bool.self, forKey: .supportsJSONObjectMode)
        supportsExtraBody = try container.decode(Bool.self, forKey: .supportsExtraBody)
        requiresAPIKey = try container.decodeIfPresent(Bool.self, forKey: .requiresAPIKey) ?? true
    }
}

public enum ProviderSetupStatus: Equatable, Sendable {
    case ready
    case missingModel
    case missingAPIKey
    case missingModelAndAPIKey
}

public struct ProviderConfiguration: Codable, Equatable, Sendable {
    public var name: String
    public var baseURL: URL
    public var apiKey: String
    public var model: String
    public var headers: [String: String]
    public var timeout: TimeInterval
    public var temperature: Double
    public var capabilities: ProviderCapabilities

    public init(
        name: String,
        baseURL: URL,
        apiKey: String,
        model: String,
        headers: [String: String] = [:],
        timeout: TimeInterval,
        temperature: Double,
        capabilities: ProviderCapabilities
    ) {
        self.name = name
        self.baseURL = baseURL
        self.apiKey = apiKey
        self.model = model
        self.headers = headers
        self.timeout = timeout
        self.temperature = temperature
        self.capabilities = capabilities
    }

    public var setupStatus: ProviderSetupStatus {
        let hasModel = !model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasAPIKey = !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !capabilities.requiresAPIKey
        switch (hasModel, hasAPIKey) {
        case (true, true):
            return .ready
        case (false, false):
            return .missingModelAndAPIKey
        case (false, true):
            return .missingModel
        case (true, false):
            return .missingAPIKey
        }
    }
}

public struct ProviderPreset: Identifiable, Equatable, Sendable {
    public var id: String { name }
    public var name: String
    public var configuration: ProviderConfiguration

    public static let all: [ProviderPreset] = [
        .init(
            name: "SiliconFlow",
            configuration: .init(
                name: "SiliconFlow",
                baseURL: URL(string: "https://api.siliconflow.cn/v1/chat/completions")!,
                apiKey: "",
                model: "deepseek-ai/DeepSeek-V3",
                timeout: 45,
                temperature: 0.3,
                capabilities: .init(supportsStrictJSONSchema: false, supportsJSONObjectMode: true, supportsExtraBody: true)
            )
        ),
        .init(
            name: "DeepSeek",
            configuration: .init(
                name: "DeepSeek",
                baseURL: URL(string: "https://api.deepseek.com/v1/chat/completions")!,
                apiKey: "",
                model: "deepseek-chat",
                timeout: 45,
                temperature: 0.3,
                capabilities: .init(supportsStrictJSONSchema: false, supportsJSONObjectMode: true, supportsExtraBody: false)
            )
        ),
        .init(
            name: "Doubao/Volcengine",
            configuration: .init(
                name: "Doubao/Volcengine",
                baseURL: URL(string: "https://ark.cn-beijing.volces.com/api/v3/chat/completions")!,
                apiKey: "",
                model: "doubao-seed-1-6",
                timeout: 45,
                temperature: 0.3,
                capabilities: .init(supportsStrictJSONSchema: false, supportsJSONObjectMode: true, supportsExtraBody: true)
            )
        ),
        .init(
            name: "Custom",
            configuration: .init(
                name: "Custom",
                baseURL: URL(string: "https://example.com/v1/chat/completions")!,
                apiKey: "",
                model: "",
                timeout: 45,
                temperature: 0.3,
                capabilities: .init(supportsStrictJSONSchema: false, supportsJSONObjectMode: true, supportsExtraBody: true)
            )
        )
    ]
}

public protocol LLMProvider: Sendable {
    func complete(messages: [LLMMessage], configuration: ProviderConfiguration) async throws -> String
}

public final class OpenAICompatibleProvider: LLMProvider, @unchecked Sendable {
    private let urlSession: URLSession

    public init(urlSession: URLSession = .shared) {
        self.urlSession = urlSession
    }

    public func complete(messages: [LLMMessage], configuration: ProviderConfiguration) async throws -> String {
        var request = URLRequest(url: configuration.baseURL)
        request.httpMethod = "POST"
        request.timeoutInterval = configuration.timeout
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(configuration.apiKey)", forHTTPHeaderField: "Authorization")
        configuration.headers.forEach { request.setValue($0.value, forHTTPHeaderField: $0.key) }
        request.httpBody = try JSONSerialization.data(withJSONObject: makeRequestBody(messages: messages, configuration: configuration))

        let (data, response) = try await urlSession.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, 200..<300 ~= httpResponse.statusCode else {
            let raw = String(data: data, encoding: .utf8) ?? "Unknown provider error"
            throw ProviderError.requestFailed(raw)
        }
        let decoded = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
        return decoded.choices.first?.message.content ?? ""
    }

    public func makeRequestBody(messages: [LLMMessage], configuration: ProviderConfiguration) throws -> [String: Any] {
        var body: [String: Any] = [
            "model": configuration.model,
            "temperature": configuration.temperature,
            "messages": messages.map { ["role": $0.role.rawValue, "content": $0.content] }
        ]
        if configuration.capabilities.supportsJSONObjectMode {
            body["response_format"] = ["type": "json_object"]
        }
        return body
    }
}

public enum ProviderError: Error, Equatable {
    case requestFailed(String)
}

private struct ChatCompletionResponse: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable {
            var content: String
        }

        var message: Message
    }

    var choices: [Choice]
}
