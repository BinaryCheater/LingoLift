import Foundation

public enum ModeHint: String, Codable, CaseIterable, Sendable {
    case auto
    case express
    case teachTranslate = "teach_translate"
    case askFollowup = "ask_followup"
}

public enum ResultPattern: String, Codable, CaseIterable, Sendable {
    case express
    case teachTranslate = "teach_translate"
    case askFollowup = "ask_followup"
    case fallback
}

public struct OutputContract: Codable, Equatable, Sendable {
    public var mustReturnJSON: Bool
    public var mustChoosePattern: Bool
    public var allowedPatterns: [ModeHint]

    public init(mustReturnJSON: Bool, mustChoosePattern: Bool, allowedPatterns: [ModeHint]) {
        self.mustReturnJSON = mustReturnJSON
        self.mustChoosePattern = mustChoosePattern
        self.allowedPatterns = allowedPatterns
    }
}

public struct PatternRequest: Codable, Equatable, Sendable {
    public var modeHint: ModeHint
    public var inputText: String
    public var availablePatterns: [ModeHint]
    public var userProfile: String
    public var outputContract: OutputContract
}

public struct ResultEnvelope: Sendable {
    public var pattern: ResultPattern
    public var confidence: Double
    public var reason: String
    public var result: PatternResult
}

public enum PatternResult: Sendable {
    case express(ExpressResult)
    case teachTranslate(TeachTranslateResult)
    case askFollowup(AskFollowupResult)
    case fallback(FallbackResult)
}

public struct ExpressResult: Codable, Equatable, Sendable {
    public var candidates: [ExpressionCandidate]
    public var transferableExpressions: [String]

    enum CodingKeys: String, CodingKey {
        case candidates
        case transferableExpressions = "transferable_expressions"
    }
}

public struct ExpressionCandidate: Codable, Identifiable, Equatable, Sendable {
    public var id = UUID()
    public var text: String
    public var tone: String
    public var useCase: String
    public var whyItWorks: String
    public var possibleIssue: String

    enum CodingKeys: String, CodingKey {
        case text
        case tone
        case useCase = "use_case"
        case whyItWorks = "why_it_works"
        case possibleIssue = "possible_issue"
    }
}

public struct TeachTranslateResult: Codable, Equatable, Sendable {
    public var translationZH: String
    public var gistEN: String
    public var keyPhrases: [TeachingNote]
    public var syntaxNotes: [String]
    public var styleNotes: [String]
    public var transferableExpressions: [String]

    enum CodingKeys: String, CodingKey {
        case translationZH = "translation_zh"
        case gistEN = "gist_en"
        case keyPhrases = "key_phrases"
        case syntaxNotes = "syntax_notes"
        case styleNotes = "style_notes"
        case transferableExpressions = "transferable_expressions"
    }
}

public struct TeachingNote: Codable, Identifiable, Equatable, Sendable {
    public var id = UUID()
    public var phrase: String
    public var explanation: String

    enum CodingKeys: String, CodingKey {
        case phrase
        case explanation
    }
}

public struct AskFollowupResult: Codable, Equatable, Sendable {
    public var answer: String
    public var explanation: String
    public var examples: [String]
    public var phraseComparisons: [TeachingNote]
    public var transferableExpressions: [String]

    enum CodingKeys: String, CodingKey {
        case answer
        case explanation
        case examples
        case phraseComparisons = "phrase_comparisons"
        case transferableExpressions = "transferable_expressions"
    }
}

public struct FallbackResult: Equatable, Sendable {
    public var rawText: String
    public var warning: String
}

public struct FavoriteItem: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var sourceText: String
    public var resultText: String
    public var pattern: ResultPattern
    public var noteType: String
    public var explanation: String
    public var tags: [String]
    public var sourceApp: String?
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        sourceText: String,
        resultText: String,
        pattern: ResultPattern,
        noteType: String,
        explanation: String,
        tags: [String],
        sourceApp: String?,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.sourceText = sourceText
        self.resultText = resultText
        self.pattern = pattern
        self.noteType = noteType
        self.explanation = explanation
        self.tags = tags
        self.sourceApp = sourceApp
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
