import Foundation

public enum PlainTextInputClassifier {
    public static func usablePlainText(from value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }
}

public struct FavoriteDraft: Equatable, Sendable {
    public var resultText: String
    public var noteType: String
    public var explanation: String
    public var tags: [String]

    public init(resultText: String, noteType: String, explanation: String, tags: [String]) {
        self.resultText = resultText
        self.noteType = noteType
        self.explanation = explanation
        self.tags = tags
    }
}

public extension TeachingNote {
    var keyPhraseFavoriteDraft: FavoriteDraft {
        FavoriteDraft(
            resultText: phrase,
            noteType: "key_phrase",
            explanation: explanation,
            tags: ["key_phrase"]
        )
    }
}

public extension ExpressionCandidate {
    var favoriteDraft: FavoriteDraft {
        FavoriteDraft(
            resultText: text,
            noteType: "express_candidate",
            explanation: whyItWorks,
            tags: ["express", tone]
        )
    }
}

public enum FavoriteMatcher {
    public static func isFavorite(
        _ draft: FavoriteDraft,
        sourceText: String,
        pattern: ResultPattern,
        in favorites: [FavoriteItem]
    ) -> Bool {
        let normalizedSource = normalize(sourceText)
        let normalizedResult = normalize(draft.resultText)
        return favorites.contains { item in
            normalize(item.sourceText) == normalizedSource &&
                normalize(item.resultText) == normalizedResult &&
                item.pattern == pattern &&
                item.noteType == draft.noteType
        }
    }

    private static func normalize(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

public protocol LearningStore: Sendable {
    func save(_ favorite: FavoriteItem) async throws
    func search(query: String?, tag: String?) async throws -> [FavoriteItem]
    func delete(id: UUID) async throws
}

public actor JSONLearningStore: LearningStore {
    private let fileURL: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(fileURL: URL) {
        self.fileURL = fileURL
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    }

    public func save(_ favorite: FavoriteItem) async throws {
        var items = try load()
        if let index = items.firstIndex(where: { $0.id == favorite.id }) {
            items[index] = favorite
        } else {
            items.insert(favorite, at: 0)
        }
        try persist(items)
    }

    public func search(query: String?, tag: String?) async throws -> [FavoriteItem] {
        let normalizedQuery = query?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let normalizedTag = tag?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return try load().filter { item in
            let matchesQuery: Bool
            if let normalizedQuery, !normalizedQuery.isEmpty {
                matchesQuery = [
                    item.sourceText,
                    item.resultText,
                    item.explanation,
                    item.noteType
                ].joined(separator: " ").lowercased().contains(normalizedQuery)
            } else {
                matchesQuery = true
            }

            let matchesTag: Bool
            if let normalizedTag, !normalizedTag.isEmpty {
                matchesTag = item.tags.map { $0.lowercased() }.contains(normalizedTag)
            } else {
                matchesTag = true
            }
            return matchesQuery && matchesTag
        }
    }

    public func delete(id: UUID) async throws {
        try persist(try load().filter { $0.id != id })
    }

    private func load() throws -> [FavoriteItem] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        return try decoder.decode([FavoriteItem].self, from: Data(contentsOf: fileURL))
    }

    private func persist(_ items: [FavoriteItem]) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try encoder.encode(items).write(to: fileURL, options: .atomic)
    }
}
