import Foundation

public final class PatternEngine: Sendable {
    private let provider: any LLMProvider
    private let configuration: ProviderConfiguration
    private let additionalInstructions: String
    private let decoder: JSONDecoder

    public init(
        provider: any LLMProvider,
        configuration: ProviderConfiguration = ProviderPreset.all[0].configuration,
        additionalInstructions: String = PatternEngine.defaultAdditionalInstructions
    ) {
        self.provider = provider
        self.configuration = configuration
        self.additionalInstructions = additionalInstructions
        self.decoder = JSONDecoder()
    }

    public func makeRequest(input: String, modeHint: ModeHint) -> PatternRequest {
        PatternRequest(
            modeHint: modeHint,
            inputText: input,
            availablePatterns: [.express, .teachTranslate, .askFollowup],
            userProfile: "Researcher or technical writer improving English reading and writing for academic and engineering work.",
            outputContract: .init(
                mustReturnJSON: true,
                mustChoosePattern: true,
                allowedPatterns: [.express, .teachTranslate, .askFollowup]
            )
        )
    }

    public func run(input: String, modeHint: ModeHint) async throws -> ResultEnvelope {
        let patternRequest = makeRequest(input: input, modeHint: modeHint)
        let messages = try makeMessages(for: patternRequest)
        let raw = try await provider.complete(messages: messages, configuration: configuration)
        if let envelope = parseEnvelope(raw) {
            return envelope
        }

        let repairedRaw = try await provider.complete(
            messages: repairMessages(original: raw),
            configuration: configuration
        )
        if let repaired = parseEnvelope(repairedRaw) {
            return repaired
        }

        return ResultEnvelope(
            pattern: .fallback,
            confidence: 0,
            reason: "Provider response could not be parsed.",
            result: .fallback(.init(
                rawText: raw,
                warning: "Could not parse structured JSON. Showing the raw provider response."
            ))
        )
    }

    public func makeMessages(for request: PatternRequest) throws -> [LLMMessage] {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let payload = try String(data: encoder.encode(request), encoding: .utf8) ?? "{}"
        return [
            .init(role: .system, content: Self.systemPrompt + "\n\nUser-configurable prompt:\n" + additionalInstructions),
            .init(role: .user, content: payload)
        ]
    }

    private func repairMessages(original: String) -> [LLMMessage] {
        [
            .init(role: .system, content: Self.systemPrompt + "\n\nUser-configurable prompt:\n" + additionalInstructions),
            .init(role: .user, content: """
            Repair this response into the required JSON envelope only.
            Preserve the intended pattern, but replace any invalid result shape with a valid object matching the selected schema.

            Invalid response:
            \(original)
            """)
        ]
    }

    private func parseEnvelope(_ raw: String) -> ResultEnvelope? {
        guard let data = raw.data(using: .utf8),
              let header = try? decoder.decode(EnvelopeHeader.self, from: data) else {
            return nil
        }

        switch header.pattern {
        case .express:
            guard let decoded = try? decoder.decode(EnvelopeBox<ExpressResult>.self, from: data) else { return nil }
            return decoded.envelope(result: .express(decoded.result))
        case .teachTranslate:
            guard let decoded = try? decoder.decode(EnvelopeBox<TeachTranslateResult>.self, from: data) else { return nil }
            return decoded.envelope(result: .teachTranslate(decoded.result))
        case .askFollowup:
            guard let decoded = try? decoder.decode(EnvelopeBox<AskFollowupResult>.self, from: data) else { return nil }
            return decoded.envelope(result: .askFollowup(decoded.result))
        case .fallback:
            return nil
        }
    }

    public static let defaultAdditionalInstructions = """
    Treat the selected mode as a weak hint, not a command.
    Infer the best pattern from the input:
    - If the input is mostly English and reads like a sentence, passage, paper excerpt, documentation, or AI response, choose teach_translate.
    - If the input is Chinese or mixed Chinese-English, choose express and produce idiomatic English alternatives.
    Prefer teaching reusable English wording over plain translation.
    """

    private static let systemPrompt = """
    You are LingoLift, an English expression and teaching assistant for researchers and technical writers.
    Choose one pattern: express, teach_translate, or ask_followup.
    If mode_hint is express, you must choose express.
    If mode_hint is teach_translate, you must choose teach_translate.
    If mode_hint is ask_followup, you must choose ask_followup.
    If mode_hint is auto, infer the best pattern from the actual input text.
    In auto mode, if the input is mostly English and reads like a sentence, passage, paper excerpt, documentation, or AI response, choose teach_translate.
    In auto mode, if the input is Chinese or mixed Chinese-English, choose express and produce idiomatic English alternatives.
    In auto mode, if the input asks a question about a prior result, phrase, passage, or wording choice, choose ask_followup.
    For express, return 2-4 candidates when genuinely useful; return one candidate only when one clear answer is enough.
    Fill every field in the selected schema with useful content. Do not omit teaching fields or return empty placeholders unless no meaningful note exists.
    Return only a JSON object with pattern, confidence, reason, and result. Never return result as a string.
    Never modify user text directly. The app will ask the user before copy or replacement.

    Required schemas:

    express result:
    {
      "candidates": [
        {
          "text": "idiomatic English expression",
          "tone": "academic|concise|natural|direct",
          "use_case": "where this wording fits",
          "why_it_works": "brief teaching explanation",
          "possible_issue": "nuance or caveat"
        }
      ],
      "transferable_expressions": ["reusable phrase"]
    }

    teach_translate result:
    {
      "translation_zh": "smooth Chinese translation",
      "gist_en": "one-sentence English gist",
      "key_phrases": [{"phrase": "phrase", "explanation": "teaching note"}],
      "syntax_notes": ["syntax note"],
      "style_notes": ["style note"],
      "transferable_expressions": ["reusable expression"]
    }

    ask_followup result:
    {
      "answer": "direct answer to the user's question",
      "explanation": "teaching-oriented explanation",
      "examples": ["example sentence"],
      "phrase_comparisons": [{"phrase": "phrase", "explanation": "comparison or nuance"}],
      "transferable_expressions": ["reusable expression"]
    }

    """
}

private struct EnvelopeHeader: Decodable {
    var pattern: ResultPattern
}

private struct EnvelopeBox<Result: Decodable>: Decodable {
    var pattern: ResultPattern
    var confidence: Double
    var reason: String
    var result: Result

    enum CodingKeys: String, CodingKey {
        case pattern
        case confidence
        case reason
        case result
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        pattern = try container.decode(ResultPattern.self, forKey: .pattern)
        reason = try container.decode(String.self, forKey: .reason)
        result = try container.decode(Result.self, forKey: .result)
        confidence = try Self.decodeConfidence(from: container)
    }

    func envelope(result: PatternResult) -> ResultEnvelope {
        ResultEnvelope(pattern: pattern, confidence: confidence, reason: reason, result: result)
    }

    private static func decodeConfidence(from container: KeyedDecodingContainer<CodingKeys>) throws -> Double {
        if let value = try? container.decode(Double.self, forKey: .confidence) {
            return value
        }
        let raw = (try? container.decode(String.self, forKey: .confidence))?.lowercased() ?? ""
        switch raw {
        case "high", "strong":
            return 0.75
        case "medium", "moderate":
            return 0.5
        case "low", "weak":
            return 0.25
        default:
            return 0
        }
    }
}
