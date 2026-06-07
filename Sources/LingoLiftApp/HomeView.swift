import SwiftUI
import LingoLiftCore

struct HomeView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        HStack(spacing: 0) {
            SidebarView(selection: $model.selectedSection)
            Divider()
            detail
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(LingoLiftStyle.windowBackground)
        .frame(minWidth: 980, minHeight: 660)
        .onAppear {
            model.startHotKeyIfNeeded()
        }
    }

    @ViewBuilder
    private var detail: some View {
        switch model.selectedSection {
        case .home:
            HomeDashboard()
        case .assistant:
            AssistantView()
        case .settings:
            SettingsView()
        case .archive:
            ArchiveView()
        }
    }
}

private struct SidebarView: View {
    @Binding var selection: AppModel.Section

    private let items: [(AppModel.Section, String, String)] = [
        (.home, "Home", "house"),
        (.settings, "Settings", "slider.horizontal.3"),
        (.archive, "Archive", "star")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 9) {
                    LingoLiftGlyph()
                        .frame(width: 22, height: 22)
                        .foregroundStyle(Color.accentColor)
                    Text("LingoLift")
                        .font(.system(size: 18, weight: .bold))
                }
                Text("Expression, reading, and phrase learning.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 12)
            .padding(.top, 12)

            VStack(spacing: 4) {
                ForEach(items, id: \.0) { item in
                    Button {
                        selection = item.0
                    } label: {
                        Label(item.1, systemImage: item.2)
                            .labelStyle(.titleAndIcon)
                    }
                    .buttonStyle(LingoSidebarButtonStyle(isSelected: selection == item.0))
                }
            }

            Spacer()

            SidebarStatusPill()
        }
        .padding(10)
        .frame(width: LingoLiftStyle.sidebarWidth)
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

private struct SidebarStatusPill: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "shield.checkered")
                .font(.system(size: 12, weight: .semibold))
            Text("Favorite-only")
                .font(.system(size: 12, weight: .semibold))
            Spacer(minLength: 0)
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 10)
        .frame(height: 32)
        .lingoPanel(cornerRadius: 8)
    }
}

private struct HomeDashboard: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                LingoSectionHeader(
                    title: "Research English, one shortcut away",
                    subtitle: "Capture selected text or clipboard text, then turn it into idiomatic English, teaching notes, or follow-up answers."
                )

                HStack(spacing: 10) {
                    Button {
                        Task { await model.openAssistant() }
                    } label: {
                        Label("Open Assistant", systemImage: "sparkles")
                    }
                    .buttonStyle(LingoPillButtonStyle(tone: .primary))

                    Button {
                        model.openSettings()
                    } label: {
                        Label("Settings", systemImage: "slider.horizontal.3")
                    }
                    .buttonStyle(LingoPillButtonStyle())

                    Button {
                        Task { await model.openArchive() }
                    } label: {
                        Label("Archive", systemImage: "star")
                    }
                    .buttonStyle(LingoPillButtonStyle())
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 12)], spacing: 12) {
                    SummaryTile(title: "Shortcut", value: model.selectedHotKey.title, icon: "keyboard")
                    SummaryTile(title: "Provider", value: model.providerConfiguration.name, icon: "network")
                    SummaryTile(title: "Input Flow", value: "Selection -> Clipboard -> Manual", icon: "cursorarrow.rays")
                    SummaryTile(title: "Storage", value: "\(model.favorites.count) favorites", icon: "archivebox")
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Current setup")
                        .font(.headline)
                    SetupRow(
                        title: "Accessibility",
                        detail: model.accessibilityTrusted ? "Ready for selection capture and replacement." : "Required for reliable cross-app text handling.",
                        badge: model.accessibilityTrusted
                            ? LingoStatusBadge(title: "Granted", systemImage: "checkmark.circle.fill", tint: .green)
                            : LingoStatusBadge(title: "Needs setup", systemImage: "exclamationmark.triangle.fill", tint: .orange)
                    )
                    SetupRow(
                        title: "Provider",
                        detail: providerStatusDetail,
                        badge: providerBadge
                    )
                    SetupRow(
                        title: "Learning archive",
                        detail: "Only explicit favorites are stored.",
                        badge: LingoStatusBadge(title: "Favorite-only", systemImage: "star.fill", tint: .blue)
                    )
                }
                .padding(16)
                .lingoPanel()
            }
            .padding(24)
            .frame(maxWidth: 860, alignment: .topLeading)
        }
    }

    private var providerStatusDetail: String {
        switch model.providerConfiguration.setupStatus {
        case .ready:
            return "\(model.providerConfiguration.model) is configured."
        case .missingModel:
            return "Choose a model before running requests."
        case .missingAPIKey:
            return "Save an API key in Settings."
        case .missingModelAndAPIKey:
            return "Choose a model and save an API key."
        }
    }

    private var providerBadge: LingoStatusBadge {
        switch model.providerConfiguration.setupStatus {
        case .ready:
            return LingoStatusBadge(title: "Ready", systemImage: "checkmark.circle.fill", tint: .green)
        case .missingModel:
            return LingoStatusBadge(title: "Model", systemImage: "exclamationmark.circle.fill", tint: .orange)
        case .missingAPIKey:
            return LingoStatusBadge(title: "API key", systemImage: "key.fill", tint: .orange)
        case .missingModelAndAPIKey:
            return LingoStatusBadge(title: "Setup", systemImage: "exclamationmark.triangle.fill", tint: .orange)
        }
    }
}

private struct SummaryTile: View {
    var title: String
    var value: String
    var icon: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 30, height: 30)
                .background(Circle().fill(Color.accentColor.opacity(0.12)))
            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.headline)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
        .lingoPanel()
    }
}

private struct SetupRow<Badge: View>: View {
    var title: String
    var detail: String
    var badge: Badge

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.body.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 12)
            badge
        }
        .padding(.vertical, 4)
    }
}
