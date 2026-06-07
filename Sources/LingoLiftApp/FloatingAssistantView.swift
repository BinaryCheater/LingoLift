import SwiftUI
import LingoLiftCore

struct FloatingAssistantView: View {
    @EnvironmentObject private var model: AppModel
    let onClose: () -> Void
    let onContentHeightChanged: (CGFloat) -> Void
    @State private var headerHeight: CGFloat = 0
    @State private var resultContentHeight: CGFloat = 0

    private let layout = AssistantPanelLayout.default

    private var typography: AssistantPanelTypography {
        AssistantPanelTypography(scale: model.assistantFontScale)
    }

    var body: some View {
        VStack(spacing: 10) {
            header
                .layoutPriority(100)
                .fixedSize(horizontal: false, vertical: true)
            if shouldShowOutput {
                ScrollView {
                    outputCard
                        .fixedSize(horizontal: false, vertical: true)
                        .measurePanelHeight { height in
                            resultContentHeight = height
                            reportPreferredHeight(resultHeight: height)
                        }
                }
                .layoutPriority(1)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            } else {
                Spacer(minLength: 0)
            }
        }
        .padding(layout.panelPadding)
        .padding(.top, layout.topControlInset)
        .frame(minWidth: layout.minimumSize.width, minHeight: layout.minimumSize.height)
        .background(Color(nsColor: .windowBackgroundColor))
        .onChange(of: shouldShowOutput) {
            reportPreferredHeight()
        }
    }

    private var header: some View {
        VStack(spacing: layout.sectionSpacing) {
            inputCard
            modeBar
        }
        .measurePanelHeight { height in
            headerHeight = height
            reportPreferredHeight(headerHeight: height)
        }
    }

    private func reportPreferredHeight(headerHeight: CGFloat? = nil, resultHeight: CGFloat? = nil) {
        let preferredHeight = layout.preferredPanelHeight(
            headerHeight: Double(headerHeight ?? self.headerHeight),
            resultContentHeight: Double(resultHeight ?? resultContentHeight),
            hasOutput: shouldShowOutput
        )
        onContentHeightChanged(CGFloat(preferredHeight))
    }

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextEditor(text: $model.inputText)
                .font(.system(size: typography.inputFontSize, weight: .semibold))
                .lineSpacing(2)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 58, maxHeight: 104)
                .padding(.horizontal, -4)

            HStack(spacing: 8) {
                PanelIconButton(systemImage: "doc.on.doc") {
                    model.copy(model.inputText)
                }
                PanelIconButton(systemImage: "scope") {
                    Task { await model.prepareAssistant() }
                }
                PanelIconButton(systemImage: "xmark.square") {
                    model.inputText = ""
                    model.envelope = nil
                    model.errorMessage = nil
                }
                Spacer()
                Button {
                    Task { await model.runPattern() }
                } label: {
                    if model.isLoading {
                        HStack(spacing: 6) {
                            ProgressView()
                                .controlSize(.small)
                            Text("Running")
                        }
                    } else {
                        Label("Run", systemImage: "sparkles")
                    }
                }
                .buttonStyle(PanelRunButtonStyle())
                .disabled(model.isLoading)
                .help("Run")
            }
        }
        .padding(12)
        .background(panelFill)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .fixedSize(horizontal: false, vertical: true)
    }

    private var modeBar: some View {
        HStack(spacing: 2) {
            PanelModeButton(title: "Auto", mode: .auto, tint: .gray, selection: $model.modeHint)
            PanelModeButton(title: "Express", mode: .express, tint: .blue, selection: $model.modeHint)
            PanelModeButton(title: "Teach", mode: .teachTranslate, tint: .green, selection: $model.modeHint)
            PanelModeButton(title: "Ask", mode: .askFollowup, tint: .purple, selection: $model.modeHint)
        }
        .padding(3)
        .background(Color(nsColor: .separatorColor).opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .fixedSize(horizontal: false, vertical: true)
    }

    private var outputCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                outputStatusIcon
                Text(outputTitle)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                }
                .buttonStyle(.plain)
            }

            outputBody
                .frame(maxWidth: .infinity, alignment: .leading)
            outputActions
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(panelFill)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    @ViewBuilder
    private var outputStatusIcon: some View {
        if model.errorMessage != nil {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
        } else if model.envelope != nil {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
        } else if model.isLoading {
            ProgressView()
                .controlSize(.small)
        }
    }

    @ViewBuilder
    private var outputBody: some View {
        if let error = model.errorMessage {
            Text(error)
                .font(.system(size: typography.bodyFontSize, weight: .medium))
                .foregroundStyle(.red)
                .textSelection(.enabled)
        } else if let envelope = model.envelope {
            PanelResultBody(envelope: envelope, typography: typography)
        } else if model.isLoading {
            Text("Running...")
                .font(.system(size: typography.bodyFontSize, weight: .medium))
                .foregroundStyle(.secondary)
        }
    }

    private var outputActions: some View {
        HStack(spacing: 10) {
            PanelIconButton(systemImage: "doc.on.doc") {
                model.copy(primaryOutputText)
            }
            if CapturedInputPolicy.canReplace(source: model.inputSource.rawValue) {
                PanelIconButton(systemImage: "text.insert") {
                    model.replace(primaryOutputText)
                }
            }
            if model.envelope != nil {
                PanelIconButton(
                    systemImage: isPrimaryOutputFavorite ? "star.fill" : "star",
                    tint: isPrimaryOutputFavorite ? .yellow : .primary
                ) {
                    Task {
                        await model.favorite(primaryOutputDraft)
                    }
                }
            }
            PanelIconButton(systemImage: "arrow.clockwise") {
                Task { await model.runPattern() }
            }
        }
        .padding(.top, 4)
    }

    private var shouldShowOutput: Bool {
        model.isLoading || model.errorMessage != nil || model.envelope != nil
    }

    private var outputTitle: String {
        if model.errorMessage != nil {
            return model.providerConfiguration.setupStatus == .ready ? "Error" : "Setup required"
        }
        if let envelope = model.envelope {
            switch envelope.pattern {
            case .express: return "Express"
            case .teachTranslate: return "Teach"
            case .askFollowup: return "Ask"
            case .fallback: return "Fallback"
            }
        }
        return "Running"
    }

    private var primaryOutputText: String {
        guard let envelope = model.envelope else {
            return model.errorMessage ?? ""
        }
        switch envelope.result {
        case let .express(result):
            return result.candidates.first?.text ?? envelope.reason
        case let .teachTranslate(result):
            return result.translationZH
        case let .askFollowup(result):
            return result.answer
        case let .fallback(result):
            return result.rawText
        }
    }

    private var primaryOutputDraft: FavoriteDraft {
        FavoriteDraft(
            resultText: primaryOutputText,
            noteType: "panel_result",
            explanation: model.envelope?.reason ?? "",
            tags: []
        )
    }

    private var isPrimaryOutputFavorite: Bool {
        guard model.envelope != nil else { return false }
        return model.isFavorite(primaryOutputDraft)
    }

    private var panelFill: Color {
        Color(nsColor: LingoLiftStyle.dynamicColor(
            light: NSColor(calibratedWhite: 0.94, alpha: 1),
            dark: NSColor(calibratedWhite: 0.16, alpha: 1)
        ))
    }
}

private struct PanelMeasuredHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private extension View {
    func measurePanelHeight(_ onChange: @escaping (CGFloat) -> Void) -> some View {
        background {
            GeometryReader { proxy in
                Color.clear.preference(key: PanelMeasuredHeightKey.self, value: proxy.size.height)
            }
        }
        .onPreferenceChange(PanelMeasuredHeightKey.self, perform: onChange)
    }
}

private func withoutPanelAnimation(_ updates: () -> Void) {
    var transaction = Transaction()
    transaction.animation = nil
    withTransaction(transaction, updates)
}

private struct PanelIconButton: View {
    var systemImage: String
    var tint: Color = .primary
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 14, weight: .semibold))
                .frame(width: 19, height: 19)
        }
        .buttonStyle(.plain)
        .foregroundStyle(tint)
    }
}

private struct PanelInlineActionButton: View {
    var systemImage: String
    var help: String
    var tint: Color = .secondary
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 11, weight: .semibold))
                .frame(width: 16, height: 16)
        }
        .buttonStyle(.plain)
        .foregroundStyle(tint)
        .help(help)
    }
}

private struct PanelModeButton: View {
    var title: String
    var mode: ModeHint
    var tint: Color
    @Binding var selection: ModeHint

    var body: some View {
        Button {
            selection = mode
        } label: {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(selection == mode ? .white : tint)
                .frame(maxWidth: .infinity)
                .frame(height: 30)
                .background(selection == mode ? tint : tint.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct PanelResultBody: View {
    @EnvironmentObject private var model: AppModel
    var envelope: ResultEnvelope
    var typography: AssistantPanelTypography
    @State private var expandedCandidateIDs: Set<UUID> = []
    @State private var isExpressTransferableExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            switch envelope.result {
            case let .express(result):
                ForEach(Array(result.candidates.enumerated()), id: \.element.id) { index, candidate in
                    ExpressCandidatePanelRow(
                        index: index,
                        candidate: candidate,
                        isExpanded: expandedCandidateIDs.contains(candidate.id),
                        typography: typography,
                        onToggleExpanded: {
                            toggleCandidate(candidate.id)
                        },
                        onCopy: { model.copy(candidate.text) },
                        isFavorite: model.isFavorite(candidate.favoriteDraft, pattern: .express),
                        onFavorite: {
                            Task { await model.favorite(candidate.favoriteDraft) }
                        }
                    )
                    if index < result.candidates.count - 1 {
                        Divider()
                    }
                }
                PanelStringDisclosureCard(
                    title: "Transferable",
                    text: result.transferableExpressions.joined(separator: " · "),
                    isExpanded: isExpressTransferableExpanded,
                    typography: typography,
                    onToggle: {
                        withoutPanelAnimation {
                            isExpressTransferableExpanded.toggle()
                        }
                    }
                )
            case let .teachTranslate(result):
                TeachingPanelCards(
                    result: result,
                    typography: typography,
                    onCopyKeyPhrase: { text in model.copy(text) },
                    isFavoriteKeyPhrase: { draft in model.isFavorite(draft, pattern: .teachTranslate) },
                    onFavoriteKeyPhrase: { draft in
                        Task { await model.favorite(draft) }
                    }
                )
            case let .askFollowup(result):
                Text(result.answer)
                    .font(.system(size: typography.resultTitleFontSize, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                AskSupportCards(result: result, typography: typography)
            case let .fallback(result):
                Text(result.warning)
                    .font(.system(size: typography.bodyFontSize, weight: .semibold))
                    .foregroundStyle(.orange)
                Text(result.rawText)
                    .font(.system(size: typography.bodyFontSize))
                    .textSelection(.enabled)
            }
        }
    }

    private func toggleCandidate(_ id: UUID) {
        withoutPanelAnimation {
            if expandedCandidateIDs.contains(id) {
                expandedCandidateIDs.remove(id)
            } else {
                expandedCandidateIDs.insert(id)
            }
        }
    }
}

private struct ExpressCandidatePanelRow: View {
    var index: Int
    var candidate: ExpressionCandidate
    var isExpanded: Bool
    var typography: AssistantPanelTypography
    var onToggleExpanded: () -> Void
    var onCopy: () -> Void
    var isFavorite: Bool
    var onFavorite: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(index == 0 ? "Best" : "Option \(index + 1)")
                    .font(.system(size: typography.captionFontSize, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text(candidate.tone)
                    .font(.system(size: typography.captionFontSize, weight: .semibold))
                    .foregroundStyle(.blue)
                Button(action: onToggleExpanded) {
                    Label(isExpanded ? "Hide notes" : "Notes", systemImage: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: typography.captionFontSize, weight: .semibold))
                        .labelStyle(.titleAndIcon)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                Spacer(minLength: 6)
                PanelInlineActionButton(systemImage: "doc.on.doc", help: "Copy candidate", action: onCopy)
                PanelInlineActionButton(
                    systemImage: isFavorite ? "star.fill" : "star",
                    help: isFavorite ? "Favorited candidate" : "Favorite candidate",
                    tint: isFavorite ? .yellow : .secondary,
                    action: onFavorite
                )
            }
            Text(candidate.text)
                .font(.system(size: typography.resultTitleFontSize, weight: .semibold))
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            if isExpanded {
                Text(candidate.useCase)
                    .font(.system(size: typography.bodyFontSize))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                Text(candidate.whyItWorks)
                    .font(.system(size: typography.bodyFontSize))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                if !candidate.possibleIssue.isEmpty {
                    Text(candidate.possibleIssue)
                        .font(.system(size: typography.captionFontSize))
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
            }
        }
    }
}

private struct TeachingPanelCards: View {
    var result: TeachTranslateResult
    var typography: AssistantPanelTypography
    var onCopyKeyPhrase: (String) -> Void
    var isFavoriteKeyPhrase: (FavoriteDraft) -> Bool
    var onFavoriteKeyPhrase: (FavoriteDraft) -> Void
    @State private var expandedSections: Set<TeachSupportSection> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            PanelSectionCard(title: "Translation", typography: typography) {
                Text(result.translationZH)
                    .font(.system(size: typography.resultTitleFontSize, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }

            if !result.gistEN.isEmpty {
                PanelDisclosureCard(
                    title: "Gist",
                    isExpanded: isExpanded(.gist),
                    typography: typography,
                    onToggle: { toggle(.gist) }
                ) {
                    Text(result.gistEN)
                        .font(.system(size: typography.bodyFontSize))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
            }

            if !result.keyPhrases.isEmpty {
                PanelDisclosureCard(
                    title: "Key phrases",
                    isExpanded: isExpanded(.keyPhrases),
                    typography: typography,
                    onToggle: { toggle(.keyPhrases) }
                ) {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(result.keyPhrases) { note in
                                KeyPhrasePanelRow(
                                    note: note,
                                    typography: typography,
                                    onCopy: {
                                        onCopyKeyPhrase(note.phrase)
                                    },
                                    isFavorite: isFavoriteKeyPhrase(note.keyPhraseFavoriteDraft),
                                    onFavorite: {
                                        onFavoriteKeyPhrase(note.keyPhraseFavoriteDraft)
                                    }
                                )
                            }
                        }
                }
            }

            PanelBulletDisclosureCard(
                section: .syntax,
                items: result.syntaxNotes,
                expandedSections: $expandedSections,
                typography: typography
            )
            PanelBulletDisclosureCard(
                section: .style,
                items: result.styleNotes,
                expandedSections: $expandedSections,
                typography: typography
            )
            PanelTransferableDisclosureCard(
                expressions: result.transferableExpressions,
                expandedSections: $expandedSections,
                typography: typography
            )
        }
    }

    private func isExpanded(_ section: TeachSupportSection) -> Bool {
        expandedSections.contains(section)
    }

    private func toggle(_ section: TeachSupportSection) {
        withoutPanelAnimation {
            if expandedSections.contains(section) {
                expandedSections.remove(section)
            } else {
                expandedSections.insert(section)
            }
        }
    }
}

private struct AskSupportCards: View {
    var result: AskFollowupResult
    var typography: AssistantPanelTypography
    @State private var expandedSections: Set<AskSupportSection> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            PanelStringDisclosureCard(
                title: "Explanation",
                text: result.explanation,
                isExpanded: expandedSections.contains(.explanation),
                typography: typography,
                onToggle: { toggle(.explanation) }
            )
            PanelStringListDisclosureCard(
                title: "Examples",
                items: result.examples,
                isExpanded: expandedSections.contains(.examples),
                typography: typography,
                onToggle: { toggle(.examples) }
            )
            PanelStringDisclosureCard(
                title: "Transferable",
                text: result.transferableExpressions.joined(separator: " · "),
                isExpanded: expandedSections.contains(.transferable),
                typography: typography,
                onToggle: { toggle(.transferable) }
            )
        }
    }

    private func toggle(_ section: AskSupportSection) {
        withoutPanelAnimation {
            if expandedSections.contains(section) {
                expandedSections.remove(section)
            } else {
                expandedSections.insert(section)
            }
        }
    }
}

private enum AskSupportSection: Hashable {
    case explanation
    case examples
    case transferable
}

private enum TeachSupportSection: Hashable {
    case gist
    case keyPhrases
    case syntax
    case style
    case transferable

    var title: String {
        switch self {
        case .gist: return "Gist"
        case .keyPhrases: return "Key phrases"
        case .syntax: return "Syntax"
        case .style: return "Style"
        case .transferable: return "Transferable"
        }
    }
}

private struct PanelSectionCard<Content: View>: View {
    var title: String
    var typography: AssistantPanelTypography
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: typography.captionFontSize, weight: .semibold))
                .foregroundStyle(.secondary)
            content
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct PanelDisclosureCard<Content: View>: View {
    var title: String
    var isExpanded: Bool
    var typography: AssistantPanelTypography
    var onToggle: () -> Void
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button(action: onToggle) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.system(size: typography.captionFontSize, weight: .semibold))
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10, weight: .bold))
                }
                .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)

            if isExpanded {
                content
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct PanelStringDisclosureCard: View {
    var title: String
    var text: String
    var isExpanded: Bool
    var typography: AssistantPanelTypography
    var onToggle: () -> Void

    var body: some View {
        if !text.isEmpty {
            PanelDisclosureCard(
                title: title,
                isExpanded: isExpanded,
                typography: typography,
                onToggle: onToggle
            ) {
                Text(text)
                    .font(.system(size: typography.bodyFontSize))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
        }
    }
}

private struct PanelStringListDisclosureCard: View {
    var title: String
    var items: [String]
    var isExpanded: Bool
    var typography: AssistantPanelTypography
    var onToggle: () -> Void

    var body: some View {
        if !items.isEmpty {
            PanelDisclosureCard(
                title: title,
                isExpanded: isExpanded,
                typography: typography,
                onToggle: onToggle
            ) {
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(items, id: \.self) { item in
                        Text("• \(item)")
                            .font(.system(size: typography.bodyFontSize))
                            .fixedSize(horizontal: false, vertical: true)
                            .textSelection(.enabled)
                    }
                }
            }
        }
    }
}

private struct PanelBulletDisclosureCard: View {
    var section: TeachSupportSection
    var items: [String]
    @Binding var expandedSections: Set<TeachSupportSection>
    var typography: AssistantPanelTypography

    var body: some View {
        PanelStringListDisclosureCard(
            title: section.title,
            items: items,
            isExpanded: expandedSections.contains(section),
            typography: typography,
            onToggle: { toggle() }
        )
    }

    private func toggle() {
        withoutPanelAnimation {
            if expandedSections.contains(section) {
                expandedSections.remove(section)
            } else {
                expandedSections.insert(section)
            }
        }
    }
}

private struct PanelTransferableDisclosureCard: View {
    var expressions: [String]
    @Binding var expandedSections: Set<TeachSupportSection>
    var typography: AssistantPanelTypography

    var body: some View {
        PanelStringDisclosureCard(
            title: TeachSupportSection.transferable.title,
            text: expressions.joined(separator: " · "),
            isExpanded: expandedSections.contains(.transferable),
            typography: typography,
            onToggle: { toggle() }
        )
    }

    private func toggle() {
        withoutPanelAnimation {
            if expandedSections.contains(.transferable) {
                expandedSections.remove(.transferable)
            } else {
                expandedSections.insert(.transferable)
            }
        }
    }
}

private struct KeyPhrasePanelRow: View {
    var note: TeachingNote
    var typography: AssistantPanelTypography
    var onCopy: () -> Void
    var isFavorite: Bool
    var onFavorite: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                Text(note.phrase)
                    .font(.system(size: typography.bodyFontSize, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                Text(note.explanation)
                    .font(.system(size: typography.bodyFontSize))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            Spacer(minLength: 8)
            HStack(spacing: 4) {
                PanelInlineActionButton(systemImage: "doc.on.doc", help: "Copy key phrase", action: onCopy)
                PanelInlineActionButton(
                    systemImage: isFavorite ? "star.fill" : "star",
                    help: isFavorite ? "Favorited key phrase" : "Favorite key phrase",
                    tint: isFavorite ? .yellow : .secondary,
                    action: onFavorite
                )
            }
        }
        .padding(.vertical, 2)
    }
}

private struct PanelBulletCard: View {
    var title: String
    var items: [String]
    var typography: AssistantPanelTypography

    var body: some View {
        if !items.isEmpty {
            PanelSectionCard(title: title, typography: typography) {
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(items, id: \.self) { item in
                        Text("• \(item)")
                            .font(.system(size: typography.bodyFontSize))
                            .textSelection(.enabled)
                    }
                }
            }
        }
    }
}

private struct PanelTransferableCard: View {
    var expressions: [String]
    var typography: AssistantPanelTypography

    var body: some View {
        if !expressions.isEmpty {
            PanelSectionCard(title: "Transferable", typography: typography) {
                Text(expressions.joined(separator: " · "))
                    .font(.system(size: typography.bodyFontSize))
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
        }
    }
}

private struct PanelBulletSection: View {
    var title: String
    var items: [String]
    var typography: AssistantPanelTypography

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: typography.captionFontSize, weight: .semibold))
                    .foregroundStyle(.secondary)
                ForEach(items, id: \.self) { item in
                    Text("• \(item)")
                        .font(.system(size: typography.bodyFontSize))
                        .textSelection(.enabled)
                }
            }
        }
    }
}

private struct TransferablePanelList: View {
    var expressions: [String]
    var typography: AssistantPanelTypography

    var body: some View {
        if !expressions.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text("Transferable")
                    .font(.system(size: typography.captionFontSize, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text(expressions.joined(separator: " · "))
                    .font(.system(size: typography.bodyFontSize))
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
        }
    }
}

private struct PanelRunButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .frame(height: 30)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.accentColor.opacity(configuration.isPressed ? 0.80 : 1))
            )
            .opacity(configuration.isPressed ? 0.92 : 1)
    }
}
