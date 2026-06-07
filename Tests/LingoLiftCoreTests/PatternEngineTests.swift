import Testing
@testable import LingoLiftCore

struct PatternEngineTests {
    @Test func buildsPromptPayloadWithModeHintAndOutputContract() throws {
        let engine = PatternEngine(provider: MockProvider(response: .expressJSON))

        let request = engine.makeRequest(input: "这个方法在分布变化下更稳健", modeHint: .auto)

        #expect(request.modeHint == .auto)
        #expect(request.inputText == "这个方法在分布变化下更稳健")
        #expect(request.availablePatterns == [.express, .teachTranslate, .askFollowup])
        #expect(request.outputContract.allowedPatterns == [.express, .teachTranslate, .askFollowup])
        #expect(request.outputContract.mustReturnJSON)
        #expect(request.outputContract.mustChoosePattern)
    }

    @Test func promptIncludesInferencePolicyAndUserPrompt() throws {
        let engine = PatternEngine(provider: MockProvider(response: .expressJSON), additionalInstructions: "Custom rule")

        let messages = try engine.makeMessages(for: engine.makeRequest(input: "This is an English sentence.", modeHint: .express))

        #expect(messages[0].content.contains("mode_hint is auto"))
        #expect(messages[0].content.contains("mostly English"))
        #expect(messages[0].content.contains("choose teach_translate"))
        #expect(messages[0].content.contains("ask_followup result"))
        #expect(messages[0].content.contains("2-4 candidates"))
        #expect(messages[0].content.contains("Fill every field"))
        #expect(messages[0].content.contains("Custom rule"))
    }

    @Test func parsesExpressEnvelopeIntoStructuredResult() async throws {
        let engine = PatternEngine(provider: MockProvider(response: .expressJSON))

        let envelope = try await engine.run(input: "这个方法在分布变化下更稳健", modeHint: .express)

        #expect(envelope.pattern == .express)
        guard case let .express(result) = envelope.result else {
            Issue.record("Expected express result")
            return
        }
        #expect(result.candidates.count == 2)
        #expect(result.candidates[0].text == "This method is more robust under distribution shifts.")
        #expect(result.transferableExpressions == ["robust under distribution shifts"])
    }

    @Test func invalidProviderJSONReturnsFallbackAfterRepairFails() async throws {
        let engine = PatternEngine(provider: MockProvider(response: "not json", repairResponse: "still not json"))

        let envelope = try await engine.run(input: "rough input", modeHint: .express)

        #expect(envelope.pattern == .fallback)
        guard case let .fallback(result) = envelope.result else {
            Issue.record("Expected fallback result")
            return
        }
        #expect(result.warning.contains("structured JSON"))
        #expect(result.rawText == "not json")
    }

    @Test func malformedPatternResultUsesRepairResponse() async throws {
        let malformed = """
        {"pattern":"express","confidence":0.9,"reason":"Needs expression.","result":"test"}
        """
        let engine = PatternEngine(provider: MockProvider(response: malformed, repairResponse: .expressJSON))

        let envelope = try await engine.run(input: "测试", modeHint: .express)

        #expect(envelope.pattern == .express)
        guard case let .express(result) = envelope.result else {
            Issue.record("Expected repaired express result")
            return
        }
        #expect(result.candidates.first?.text == "This method is more robust under distribution shifts.")
    }

    @Test func stringConfidenceStillParsesValidResult() async throws {
        let response = """
        {
          "pattern": "express",
          "confidence": "high",
          "reason": "The input is a Chinese word.",
          "result": {
            "candidates": [
              {
                "text": "test",
                "tone": "direct",
                "use_case": "General usage.",
                "why_it_works": "Standard translation.",
                "possible_issue": "May be vague."
              }
            ],
            "transferable_expressions": ["conduct a test"]
          }
        }
        """
        let engine = PatternEngine(provider: MockProvider(response: response))

        let envelope = try await engine.run(input: "测试", modeHint: .express)

        #expect(envelope.pattern == .express)
        #expect(envelope.confidence == 0.75)
        guard case let .express(result) = envelope.result else {
            Issue.record("Expected express result")
            return
        }
        #expect(result.candidates.first?.text == "test")
    }
}

private struct MockProvider: LLMProvider {
    var response: String
    var repairResponse: String?

    func complete(messages: [LLMMessage], configuration: ProviderConfiguration) async throws -> String {
        if messages.contains(where: { $0.content.contains("Repair this response") }) {
            return repairResponse ?? response
        }
        return response
    }
}

private extension String {
    static let expressJSON = """
    {
      "pattern": "express",
      "confidence": 0.91,
      "reason": "Chinese input asks for academic English expression.",
      "result": {
        "candidates": [
          {
            "text": "This method is more robust under distribution shifts.",
            "tone": "academic",
            "use_case": "paper writing",
            "why_it_works": "Uses robust for resilience and distribution shifts as the standard term.",
            "possible_issue": "Concise but does not specify what shifts."
          },
          {
            "text": "The method remains stable when the data distribution changes.",
            "tone": "plain",
            "use_case": "general explanation",
            "why_it_works": "Keeps the meaning accessible.",
            "possible_issue": "Stable is less precise than robust."
          }
        ],
        "transferable_expressions": ["robust under distribution shifts"]
      }
    }
    """
}
