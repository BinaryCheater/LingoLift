import SwiftUI
import LingoLiftCore

struct ArchiveView: View {
    @EnvironmentObject private var model: AppModel

    private var summary: FavoriteArchiveSummary {
        FavoriteArchiveSummary(items: model.favorites)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    statsRow
                    searchPanel

                    if model.favorites.isEmpty {
                        ArchiveEmptyState(hasFilters: hasFilters)
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(model.favorites) { item in
                                FavoriteRow(item: item)
                            }
                        }
                    }
                }
                .padding(22)
                .frame(maxWidth: 860, alignment: .topLeading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(LingoLiftStyle.windowBackground)
        .task { await model.reloadFavorites() }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            LingoSectionHeader(
                title: "Learning Archive",
                subtitle: "Favorite-only storage for expressions, phrase notes, syntax notes, and explanations."
            )
            Spacer()
            Button {
                Task { await model.reloadFavorites() }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .buttonStyle(LingoPillButtonStyle())
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(LingoLiftStyle.panelBackground.opacity(0.72))
    }

    private var statsRow: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 10)], spacing: 10) {
            ArchiveStat(title: "Favorites", value: "\(summary.totalCount)", icon: "star.fill")
            ArchiveStat(title: "Express", value: "\(summary.count(for: .express))", icon: "sparkles")
            ArchiveStat(title: "Teach", value: "\(summary.count(for: .teachTranslate))", icon: "book")
            ArchiveStat(title: "Tags", value: "\(summary.uniqueTags.count)", icon: "tag")
        }
    }

    private var searchPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                TextField("Search source, result, explanation, or note type", text: $model.archiveQuery)
                    .textFieldStyle(.plain)
                    .lingoField()
                TextField("Tag", text: $model.archiveTag)
                    .textFieldStyle(.plain)
                    .lingoField()
                    .frame(width: 150)
                Button {
                    Task { await model.reloadFavorites() }
                } label: {
                    Label("Search", systemImage: "magnifyingglass")
                }
                .buttonStyle(LingoPillButtonStyle(tone: .primary))
            }

            if !summary.uniqueTags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(summary.uniqueTags, id: \.self) { tag in
                            Button {
                                model.archiveTag = tag
                                Task { await model.reloadFavorites() }
                            } label: {
                                Label(tag, systemImage: "tag")
                            }
                            .buttonStyle(LingoPillButtonStyle(height: 28))
                        }
                    }
                }
            }

            if hasFilters {
                Button {
                    model.archiveQuery = ""
                    model.archiveTag = ""
                    Task { await model.reloadFavorites() }
                } label: {
                    Label("Clear Filters", systemImage: "xmark")
                }
                .buttonStyle(LingoPillButtonStyle())
            }
        }
        .padding(14)
        .lingoPanel()
    }

    private var hasFilters: Bool {
        !model.archiveQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
            !model.archiveTag.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

private struct ArchiveStat: View {
    var title: String
    var value: String
    var icon: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 28, height: 28)
                .background(Circle().fill(Color.accentColor.opacity(0.12)))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.headline.monospacedDigit())
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .lingoPanel()
    }
}

private struct FavoriteRow: View {
    @EnvironmentObject private var model: AppModel
    var item: FavoriteItem

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 8) {
                        LingoStatusBadge(title: patternTitle, systemImage: patternIcon, tint: patternTint)
                        Text(item.noteType)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        if let sourceApp = item.sourceApp, !sourceApp.isEmpty {
                            Text(sourceApp)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Text(item.resultText)
                        .font(.headline)
                        .textSelection(.enabled)
                    if !item.explanation.isEmpty {
                        Text(item.explanation)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                    Text(item.sourceText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .textSelection(.enabled)
                }

                Spacer()

                VStack(spacing: 8) {
                    Button {
                        model.copy(item.resultText)
                    } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .buttonStyle(LingoPillButtonStyle(height: 30))
                    .help("Copy")

                    Button(role: .destructive) {
                        Task { await model.deleteFavorite(id: item.id) }
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(LingoPillButtonStyle(tone: .destructive, height: 30))
                    .help("Delete")
                }
            }

            if !item.tags.isEmpty {
                HStack(spacing: 6) {
                    ForEach(item.tags, id: \.self) { tag in
                        Text(tag)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 8)
                            .frame(height: 24)
                            .background(Capsule(style: .continuous).fill(LingoLiftStyle.controlBackground))
                    }
                    Spacer()
                    Text(item.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
        .lingoPanel()
    }

    private var patternTitle: String {
        switch item.pattern {
        case .express: "Express"
        case .teachTranslate: "Teach"
        case .askFollowup: "Ask"
        case .fallback: "Fallback"
        }
    }

    private var patternIcon: String {
        switch item.pattern {
        case .express: "sparkles"
        case .teachTranslate: "book"
        case .askFollowup: "questionmark.bubble"
        case .fallback: "exclamationmark.circle"
        }
    }

    private var patternTint: Color {
        switch item.pattern {
        case .express: .blue
        case .teachTranslate: .green
        case .askFollowup: .purple
        case .fallback: .orange
        }
    }
}

private struct ArchiveEmptyState: View {
    var hasFilters: Bool

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: hasFilters ? "magnifyingglass" : "star")
                .font(.system(size: 32, weight: .semibold))
                .foregroundStyle(.secondary)
            Text(hasFilters ? "No matching favorites" : "No favorites yet")
                .font(.headline)
            Text(hasFilters ? "Clear filters or try another keyword." : "Use Favorite on a candidate, phrase, or teaching note to save it here.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(30)
        .frame(maxWidth: .infinity)
        .lingoPanel()
    }
}
