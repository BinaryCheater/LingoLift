import SwiftUI
import LingoLiftCore

struct AssistantView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    inputPanel
                    actionRow

                    if let errorMessage = model.errorMessage {
                        ErrorPanel(message: errorMessage)
                    }

                    if let envelope = model.envelope {
                        ResultView(envelope: envelope)
                    } else if model.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        EmptyAssistantState()
                    }
                }
                .padding(22)
                .frame(maxWidth: 820, alignment: .topLeading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(LingoLiftStyle.windowBackground)
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Assistant")
                    .font(.title3.weight(.semibold))
                Text("The mode is a hint. PatternEngine chooses the final output pattern.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Picker("Mode", selection: $model.modeHint) {
                Text("Auto").tag(ModeHint.auto)
                Text("Express").tag(ModeHint.express)
                Text("Teach").tag(ModeHint.teachTranslate)
                Text("Ask").tag(ModeHint.askFollowup)
            }
            .pickerStyle(.segmented)
            .frame(width: 330)

            SourceBadge(source: model.inputSource)

            Button {
                Task { await model.prepareAssistant() }
            } label: {
                Label("Capture", systemImage: "scope")
            }
            .buttonStyle(LingoPillButtonStyle())
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(LingoLiftStyle.panelBackground.opacity(0.72))
    }

    private var inputPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Input")
                    .font(.headline)
                Spacer()
                Text(inputSourceHelp)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            TextEditor(text: $model.inputText)
                .font(.body)
                .lineSpacing(3)
                .frame(minHeight: 138)
                .scrollContentBackground(.hidden)
                .padding(8)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(LingoLiftStyle.controlBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(LingoLiftStyle.subtleBorder, lineWidth: 1)
                )
        }
        .padding(16)
        .lingoPanel()
    }

    private var inputSourceHelp: String {
        switch model.inputSource {
        case .selection:
            return "Replacement is available after you choose a candidate."
        case .clipboard:
            return "Clipboard input defaults to Copy."
        case .manual:
            return "Manual input."
        case .auto:
            return "Capture has not run yet."
        }
    }

    private var actionRow: some View {
        HStack(spacing: 10) {
            Button {
                Task { await model.runPattern() }
            } label: {
                if model.isLoading {
                    HStack(spacing: 7) {
                        ProgressView()
                            .controlSize(.small)
                        Text("Running")
                    }
                } else {
                    Label("Run Pattern", systemImage: "sparkles")
                }
            }
            .buttonStyle(LingoPillButtonStyle(tone: .primary))
            .disabled(model.isLoading)

            Button {
                model.inputText = ""
                model.envelope = nil
                model.errorMessage = nil
            } label: {
                Label("Clear", systemImage: "xmark")
            }
            .buttonStyle(LingoPillButtonStyle())

            Spacer()

            if model.providerConfiguration.setupStatus != .ready {
                LingoStatusBadge(title: "Provider setup needed", systemImage: "exclamationmark.triangle.fill", tint: .orange)
            }
        }
    }
}

private struct SourceBadge: View {
    var source: CapturedInput.Source

    var body: some View {
        LingoStatusBadge(title: title, systemImage: icon, tint: tint)
    }

    private var title: String {
        switch source {
        case .auto: "Auto"
        case .selection: "Selection"
        case .clipboard: "Clipboard"
        case .manual: "Manual"
        }
    }

    private var icon: String {
        switch source {
        case .auto: "wand.and.rays"
        case .selection: "text.cursor"
        case .clipboard: "clipboard"
        case .manual: "keyboard"
        }
    }

    private var tint: Color {
        switch source {
        case .selection: .green
        case .clipboard: .blue
        case .manual: .purple
        case .auto: .secondary
        }
    }
}

private struct ErrorPanel: View {
    var message: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Text(message)
                .font(.callout)
                .foregroundStyle(.primary)
                .textSelection(.enabled)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .lingoPanel(cornerRadius: 10)
    }
}

private struct EmptyAssistantState: View {
    var body: some View {
        VStack(alignment: .center, spacing: 12) {
            LingoLiftGlyph()
                .frame(width: 42, height: 42)
                .foregroundStyle(.secondary)
            Text("Capture text or type manually")
                .font(.headline)
            Text("LingoLift ignores images, files, attachments, and non-text clipboard content.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .lingoPanel()
    }
}

private struct ResultView: View {
    @EnvironmentObject private var model: AppModel
    var envelope: ResultEnvelope

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 10) {
                ResultPatternBadge(pattern: envelope.pattern)
                Text(envelope.reason)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                Spacer()
                Text(envelope.confidence.formatted(.number.precision(.fractionLength(2))))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            switch envelope.result {
            case let .express(result):
                ForEach(result.candidates) { candidate in
                    CandidateCard(candidate: candidate)
                }
                TransferableList(expressions: result.transferableExpressions)
            case let .teachTranslate(result):
                TeachingResultView(result: result)
            case let .askFollowup(result):
                AskFollowupView(result: result)
            case let .fallback(result):
                FallbackView(result: result)
            }
        }
        .padding(16)
        .lingoPanel()
    }
}

private struct ResultPatternBadge: View {
    var pattern: ResultPattern

    var body: some View {
        LingoStatusBadge(title: title, systemImage: icon, tint: tint)
    }

    private var title: String {
        switch pattern {
        case .express: "Express"
        case .teachTranslate: "Teach"
        case .fallback: "Fallback"
        case .askFollowup: "Ask"
        }
    }

    private var icon: String {
        switch pattern {
        case .express: "sparkles"
        case .teachTranslate: "book"
        case .fallback: "exclamationmark.circle"
        case .askFollowup: "questionmark.bubble"
        }
    }

    private var tint: Color {
        switch pattern {
        case .express: .blue
        case .teachTranslate: .green
        case .fallback: .orange
        case .askFollowup: .purple
        }
    }
}

private struct CandidateCard: View {
    @EnvironmentObject private var model: AppModel
    var candidate: ExpressionCandidate

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(candidate.text)
                .font(.title3.weight(.semibold))
                .textSelection(.enabled)
            HStack(spacing: 8) {
                Text(candidate.tone)
                Text(candidate.useCase)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            Text(candidate.whyItWorks)
                .textSelection(.enabled)
            if !candidate.possibleIssue.isEmpty {
                Text(candidate.possibleIssue)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
            CandidateActions(
                text: candidate.text,
                noteType: "candidate",
                explanation: candidate.whyItWorks
            )
        }
        .padding(13)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(LingoLiftStyle.controlBackground.opacity(0.72))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(LingoLiftStyle.subtleBorder, lineWidth: 1)
        )
    }
}

private struct CandidateActions: View {
    @EnvironmentObject private var model: AppModel
    var text: String
    var noteType: String
    var explanation: String
    var tags: [String] = []

    var body: some View {
        HStack(spacing: 8) {
            Button { model.copy(text) } label: { Label("Copy", systemImage: "doc.on.doc") }
                .buttonStyle(LingoPillButtonStyle())
            if CapturedInputPolicy.canReplace(source: model.inputSource.rawValue) {
                Button { model.replace(text) } label: { Label("Replace", systemImage: "text.insert") }
                    .buttonStyle(LingoPillButtonStyle())
            }
            Button {
                Task { await model.favorite(resultText: text, noteType: noteType, explanation: explanation, tags: tags) }
            } label: {
                Label("Favorite", systemImage: "star")
            }
            .buttonStyle(LingoPillButtonStyle())
        }
        .font(.caption)
    }
}

private struct TeachingResultView: View {
    @EnvironmentObject private var model: AppModel
    var result: TeachTranslateResult

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            ResultBlock(title: "Chinese translation", text: result.translationZH, prominent: true)
            ResultBlock(title: "English gist", text: result.gistEN)
            KeyPhraseSection(notes: result.keyPhrases)
            NoteSection(title: "Syntax", notes: result.syntaxNotes)
            NoteSection(title: "Style", notes: result.styleNotes)
            TransferableList(expressions: result.transferableExpressions)
            Button { model.copy(result.translationZH) } label: { Label("Copy Translation", systemImage: "doc.on.doc") }
                .buttonStyle(LingoPillButtonStyle())
        }
    }
}

private struct AskFollowupView: View {
    var result: AskFollowupResult

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            ResultBlock(title: "Answer", text: result.answer, prominent: true)
            ResultBlock(title: "Explanation", text: result.explanation)
            NoteSection(title: "Examples", notes: result.examples)
            KeyPhraseSection(title: "Phrase comparisons", notes: result.phraseComparisons)
            TransferableList(expressions: result.transferableExpressions)
        }
    }
}

private struct FallbackView: View {
    var result: FallbackResult

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(result.warning)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.orange)
            Text(result.rawText)
                .textSelection(.enabled)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.orange.opacity(0.08))
        )
    }
}

private struct ResultBlock: View {
    var title: String
    var text: String
    var prominent = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(text)
                .font(prominent ? .title3.weight(.semibold) : .body)
                .textSelection(.enabled)
        }
    }
}

private struct KeyPhraseSection: View {
    @EnvironmentObject private var model: AppModel
    var title = "Key phrases"
    var notes: [TeachingNote]

    var body: some View {
        if !notes.isEmpty {
            DisclosureGroup(title) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(notes) { note in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(note.phrase)
                                .font(.headline)
                                .textSelection(.enabled)
                            Text(note.explanation)
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                            CandidateActions(
                                text: note.phrase,
                                noteType: "key_phrase",
                                explanation: note.explanation,
                                tags: ["phrase"]
                            )
                        }
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(LingoLiftStyle.controlBackground.opacity(0.72))
                        )
                    }
                }
                .padding(.top, 6)
            }
        }
    }
}

private struct NoteSection: View {
    var title: String
    var notes: [String]

    var body: some View {
        if !notes.isEmpty {
            DisclosureGroup(title) {
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(notes, id: \.self) { note in
                        Text(note)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(LingoLiftStyle.controlBackground.opacity(0.72))
                            )
                    }
                }
                .padding(.top, 6)
            }
        }
    }
}

private struct TransferableList: View {
    @EnvironmentObject private var model: AppModel
    var expressions: [String]

    var body: some View {
        if !expressions.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Transferable expressions")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 8)], alignment: .leading, spacing: 8) {
                    ForEach(expressions, id: \.self) { expression in
                        Button {
                            model.copy(expression)
                        } label: {
                            HStack(spacing: 6) {
                                Text(expression)
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                                Image(systemName: "doc.on.doc")
                                    .font(.caption2)
                            }
                        }
                        .buttonStyle(LingoPillButtonStyle(height: 28))
                    }
                }
            }
        }
    }
}
