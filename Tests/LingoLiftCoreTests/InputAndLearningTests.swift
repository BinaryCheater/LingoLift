import Foundation
import Testing
@testable import LingoLiftCore

struct InputAndLearningTests {
    @Test func clipboardClassifierIgnoresWhitespaceAndNonText() {
        #expect(PlainTextInputClassifier.usablePlainText(from: nil) == nil)
        #expect(PlainTextInputClassifier.usablePlainText(from: "   \n\t ") == nil)
        #expect(PlainTextInputClassifier.usablePlainText(from: "  hello  ") == "hello")
    }

    @Test func learningStoreSavesOnlyExplicitFavorites() async throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("json")
        let store = JSONLearningStore(fileURL: url)

        #expect(try await store.search(query: nil, tag: nil).count == 0)

        let favorite = FavoriteItem(
            sourceText: "这个方法更稳健",
            resultText: "This method is more robust.",
            pattern: .express,
            noteType: "candidate",
            explanation: "Robust is idiomatic for research writing.",
            tags: ["paper"],
            sourceApp: nil
        )
        try await store.save(favorite)

        let all = try await store.search(query: nil, tag: nil)
        #expect(all.count == 1)
        #expect(all[0].resultText == "This method is more robust.")
        #expect(try await store.search(query: "robust", tag: "paper").count == 1)
        #expect(try await store.search(query: "stable", tag: nil).count == 0)
    }

    @Test func teachingNoteBuildsKeyPhraseFavoriteDraft() {
        let note = TeachingNote(
            phrase: "public equity",
            explanation: "Shares of companies traded on public stock exchanges."
        )

        let draft = note.keyPhraseFavoriteDraft

        #expect(draft.resultText == "public equity")
        #expect(draft.noteType == "key_phrase")
        #expect(draft.explanation == "Shares of companies traded on public stock exchanges.")
        #expect(draft.tags == ["key_phrase"])
    }

    @Test func expressionCandidateBuildsCandidateFavoriteDraft() {
        let candidate = ExpressionCandidate(
            text: "Running a test.",
            tone: "concise",
            useCase: "Standard phrase in technical writing.",
            whyItWorks: "Direct and clear.",
            possibleIssue: "None significant."
        )

        let draft = candidate.favoriteDraft

        #expect(draft.resultText == "Running a test.")
        #expect(draft.noteType == "express_candidate")
        #expect(draft.explanation == "Direct and clear.")
        #expect(draft.tags == ["express", "concise"])
    }

    @Test func favoriteMatcherMatchesBySourceResultPatternAndNoteType() {
        let favorite = FavoriteItem(
            sourceText: "测试",
            resultText: "Running a test.",
            pattern: .express,
            noteType: "express_candidate",
            explanation: "Direct and clear.",
            tags: ["express"],
            sourceApp: nil
        )
        let draft = FavoriteDraft(
            resultText: "Running a test.",
            noteType: "express_candidate",
            explanation: "Different wording should not matter.",
            tags: []
        )

        #expect(FavoriteMatcher.isFavorite(draft, sourceText: "  测试  ", pattern: .express, in: [favorite]))
        #expect(!FavoriteMatcher.isFavorite(draft, sourceText: "别的", pattern: .express, in: [favorite]))
        #expect(!FavoriteMatcher.isFavorite(draft, sourceText: "测试", pattern: .teachTranslate, in: [favorite]))
    }
}
