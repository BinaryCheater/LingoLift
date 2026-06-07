import SwiftUI
import LingoLiftCore

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @State private var selectedSection: SettingsSection = .provider

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                settingsHeader
                sectionTabs
                sectionContent
            }
            .padding(24)
            .frame(maxWidth: 860, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(LingoLiftStyle.windowBackground)
        .onAppear {
            model.refreshPermissionStatus()
        }
    }

    private var settingsHeader: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: selectedSection.icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 44, height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.accentColor.opacity(0.12))
                )

            VStack(alignment: .leading, spacing: 5) {
                Text(selectedSection.title)
                    .font(.system(size: 24, weight: .bold))
                Text(selectedSection.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
    }

    private var sectionTabs: some View {
        HStack(spacing: 6) {
            ForEach(SettingsSection.allCases) { section in
                Button {
                    selectedSection = section
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: section.icon)
                            .font(.system(size: 12, weight: .semibold))
                        Text(section.title)
                            .lineLimit(1)
                        if section == .permissions, !model.accessibilityTrusted {
                            Circle()
                                .fill(selectedSection == section ? Color.white : Color.orange)
                                .frame(width: 6, height: 6)
                        }
                    }
                }
                .buttonStyle(LingoSegmentButtonStyle(isSelected: selectedSection == section))
            }
            Spacer(minLength: 0)
        }
        .padding(4)
        .lingoPanel()
    }

    @ViewBuilder
    private var sectionContent: some View {
        switch selectedSection {
        case .provider:
            ProviderSettingsPage()
        case .permissions:
            PermissionSettingsPage()
        case .shortcut:
            ShortcutSettingsPage()
        case .prompt:
            PromptSettingsPage()
        case .behavior:
            BehaviorSettingsPage()
        }
    }
}

private enum SettingsSection: String, CaseIterable, Identifiable {
    case provider
    case permissions
    case shortcut
    case prompt
    case behavior

    var id: String { rawValue }

    var title: String {
        switch self {
        case .provider: "Provider"
        case .permissions: "Permissions"
        case .shortcut: "Shortcut"
        case .prompt: "Prompt"
        case .behavior: "Behavior"
        }
    }

    var subtitle: String {
        switch self {
        case .provider:
            return "Configure the OpenAI-compatible model endpoint and structured-output capabilities."
        case .permissions:
            return "Check the macOS permissions that make capture, shortcut, and replacement reliable."
        case .shortcut:
            return "Keep the primary workflow centered on one global shortcut."
        case .prompt:
            return "Tune extra PatternEngine instructions without putting prompt construction in views."
        case .behavior:
            return "Review the fixed MVP guardrails for capture, replacement, and storage."
        }
    }

    var icon: String {
        switch self {
        case .provider: "network"
        case .permissions: "lock.shield"
        case .shortcut: "keyboard"
        case .prompt: "text.badge.star"
        case .behavior: "cursorarrow.rays"
        }
    }
}

private struct ProviderSettingsPage: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            providerSummary

            VStack(alignment: .leading, spacing: 16) {
                SettingsRow(title: "Preset", detail: "Choose a known provider, then adjust model or endpoint if needed.") {
                    Picker("Provider", selection: $model.selectedPresetName) {
                        ForEach(ProviderPreset.all) { preset in
                            Text(preset.name).tag(preset.name)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 240)
                    .onChange(of: model.selectedPresetName) { _, newValue in
                        Task { await model.applyPreset(named: newValue) }
                    }
                }

                SettingsRow(title: "Base URL", detail: "Use the full chat completions endpoint.") {
                    TextField("https://api.example.com/v1/chat/completions", text: binding(\.baseURLString))
                        .textFieldStyle(.plain)
                        .lingoField()
                        .frame(maxWidth: 420)
                }

                SettingsRow(title: "Model", detail: "The model identifier sent in each request.") {
                    TextField("model", text: binding(\.model))
                        .textFieldStyle(.plain)
                        .lingoField()
                        .frame(maxWidth: 300)
                }

                SettingsRow(title: "API Key", detail: "Stored in Keychain under the selected preset name.") {
                    SecureField("API key", text: $model.apiKeyDraft)
                        .textFieldStyle(.plain)
                        .lingoField()
                        .frame(maxWidth: 360)
                }

                Divider()

                SettingsRow(title: "Timeout", detail: "Request timeout in seconds.") {
                    TextField("Timeout", value: binding(\.timeout), format: .number)
                        .textFieldStyle(.plain)
                        .lingoField()
                        .frame(width: 110)
                }

                SettingsRow(title: "Temperature", detail: "Lower values make academic expression steadier.") {
                    HStack(spacing: 10) {
                        Slider(value: binding(\.temperature), in: 0...1)
                            .frame(width: 220)
                        Text(model.providerConfiguration.temperature.formatted(.number.precision(.fractionLength(2))))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 38, alignment: .trailing)
                    }
                }

                SettingsRow(title: "Capabilities", detail: "Use JSON object mode when available; strict schema is reserved for providers that reliably support it.") {
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle("JSON object mode", isOn: binding(\.supportsJSONObjectMode))
                        Toggle("Strict schema", isOn: binding(\.supportsStrictJSONSchema))
                        Toggle("Extra request body supported", isOn: binding(\.supportsExtraBody))
                        Toggle("Requires API key", isOn: binding(\.requiresAPIKey))
                    }
                    .toggleStyle(.checkbox)
                }

                HStack {
                    Button {
                        Task { await model.saveProviderSettings() }
                    } label: {
                        Label("Save Provider", systemImage: "checkmark")
                    }
                    .buttonStyle(LingoPillButtonStyle(tone: .primary))

                    Button {
                        Task { await model.testProviderSettings() }
                    } label: {
                        if model.isTestingProvider {
                            HStack(spacing: 7) {
                                ProgressView()
                                    .controlSize(.small)
                                Text("Testing")
                            }
                        } else {
                            Label("Test API", systemImage: "bolt.horizontal.circle")
                        }
                    }
                    .buttonStyle(LingoPillButtonStyle())
                    .disabled(model.isTestingProvider)

                    Text(providerStatusText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let providerTestMessage = model.providerTestMessage {
                    HStack(spacing: 8) {
                        Image(systemName: model.providerTestSucceeded ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(model.providerTestSucceeded ? .green : .orange)
                        Text(providerTestMessage)
                            .font(.caption)
                            .foregroundStyle(model.providerTestSucceeded ? .green : .orange)
                            .textSelection(.enabled)
                    }
                }
            }
            .padding(16)
            .lingoPanel()
        }
    }

    private var providerSummary: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: 10)], spacing: 10) {
            SettingsSummaryCard(
                title: "Status",
                value: providerStatusShortText,
                icon: providerStatusIcon,
                tint: providerStatusTint
            )
            SettingsSummaryCard(
                title: "Provider",
                value: model.providerConfiguration.name,
                icon: "network",
                tint: .blue
            )
            SettingsSummaryCard(
                title: "Model",
                value: model.providerConfiguration.model.isEmpty ? "Not set" : model.providerConfiguration.model,
                icon: "cpu",
                tint: .purple
            )
        }
    }

    private var providerStatusShortText: String {
        switch model.providerConfiguration.setupStatus {
        case .ready: "Ready"
        case .missingModel: "Missing model"
        case .missingAPIKey: "Missing key"
        case .missingModelAndAPIKey: "Needs setup"
        }
    }

    private var providerStatusIcon: String {
        switch model.providerConfiguration.setupStatus {
        case .ready: "checkmark.circle.fill"
        case .missingAPIKey: "key.fill"
        case .missingModel, .missingModelAndAPIKey: "exclamationmark.triangle.fill"
        }
    }

    private var providerStatusTint: Color {
        model.providerConfiguration.setupStatus == .ready ? .green : .orange
    }

    private var providerBadge: LingoStatusBadge {
        switch model.providerConfiguration.setupStatus {
        case .ready:
            return LingoStatusBadge(title: "Ready", systemImage: "checkmark.circle.fill", tint: .green)
        case .missingModel:
            return LingoStatusBadge(title: "Missing model", systemImage: "exclamationmark.circle.fill", tint: .orange)
        case .missingAPIKey:
            return LingoStatusBadge(title: "Missing key", systemImage: "key.fill", tint: .orange)
        case .missingModelAndAPIKey:
            return LingoStatusBadge(title: "Needs setup", systemImage: "exclamationmark.triangle.fill", tint: .orange)
        }
    }

    private var providerStatusText: String {
        switch model.providerConfiguration.setupStatus {
        case .ready:
            return "Ready to run structured requests."
        case .missingModel:
            return "Add a model before running requests."
        case .missingAPIKey:
            return "Save an API key before running requests."
        case .missingModelAndAPIKey:
            return "Add a model and API key before running requests."
        }
    }

    private func binding<Value>(_ keyPath: WritableKeyPath<ProviderConfiguration, Value>) -> Binding<Value> {
        Binding(
            get: { model.providerConfiguration[keyPath: keyPath] },
            set: { model.providerConfiguration[keyPath: keyPath] = $0 }
        )
    }

    private func binding(_ keyPath: WritableKeyPath<ProviderCapabilities, Bool>) -> Binding<Bool> {
        Binding(
            get: { model.providerConfiguration.capabilities[keyPath: keyPath] },
            set: { model.providerConfiguration.capabilities[keyPath: keyPath] = $0 }
        )
    }
}

private struct PermissionSettingsPage: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 14) {
                PermissionRow(
                    title: "Accessibility",
                    detail: "Required to read selected text through temporary copy and replace text after confirmation.",
                    isGranted: model.accessibilityTrusted,
                    requestAction: { model.requestAccessibilityPermission() },
                    openAction: { model.openAccessibilitySettings() }
                )

                PermissionRow(
                    title: "Input Monitoring",
                    detail: "Recommended for reliable global shortcut capture on macOS.",
                    isGranted: nil,
                    requestAction: { model.openInputMonitoringSettings() },
                    openAction: { model.openInputMonitoringSettings() }
                )

                Button {
                    model.refreshPermissionStatus()
                } label: {
                    Label("Refresh Status", systemImage: "arrow.clockwise")
                }
                .buttonStyle(LingoPillButtonStyle())
            }
            .padding(16)
            .lingoPanel()
        }
    }
}

private struct ShortcutSettingsPage: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 16) {
                SettingsRow(title: "Global shortcut", detail: "Used to capture selection or clipboard and open the assistant.") {
                    Picker("Global Shortcut", selection: $model.selectedHotKey) {
                        ForEach(KeyboardShortcut.presets) { shortcut in
                            Text(shortcut.title).tag(shortcut)
                        }
                        if !KeyboardShortcut.presets.contains(model.selectedHotKey) {
                            Text(model.selectedHotKey.title).tag(model.selectedHotKey)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 260)
                    .onChange(of: model.selectedHotKey) { _, newValue in
                        model.applyHotKey(newValue)
                    }
                }

                SettingsRow(title: "Record custom shortcut", detail: "Press a shortcut containing at least one modifier. Escape is not captured in the current lightweight recorder.") {
                    HStack(spacing: 10) {
                        Button {
                            model.startShortcutRecording()
                        } label: {
                            Label(model.isRecordingShortcut ? "Press Shortcut..." : "Record", systemImage: "record.circle")
                        }
                        .buttonStyle(LingoPillButtonStyle(tone: model.isRecordingShortcut ? .primary : .neutral))

                        Button("Cancel") {
                            model.stopShortcutRecording()
                        }
                        .buttonStyle(LingoPillButtonStyle())
                        .disabled(!model.isRecordingShortcut)
                    }
                }
            }
            .padding(16)
            .lingoPanel()
        }
    }
}

private struct PromptSettingsPage: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                TextEditor(text: $model.customPrompt)
                    .font(.system(size: 13, weight: .regular, design: .monospaced))
                    .lineSpacing(4)
                    .frame(minHeight: 220)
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

                HStack {
                    Button {
                        model.savePromptSettings()
                    } label: {
                        Label("Save Prompt", systemImage: "checkmark")
                    }
                    .buttonStyle(LingoPillButtonStyle(tone: .primary))

                    Button {
                        model.restoreDefaultPrompt()
                    } label: {
                        Label("Restore Default", systemImage: "arrow.counterclockwise")
                    }
                    .buttonStyle(LingoPillButtonStyle())
                }
            }
            .padding(16)
            .lingoPanel()
        }
    }
}

private struct BehaviorSettingsPage: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 14) {
                SettingsRow(title: "Panel font size", detail: "Adjust the font size used by the shortcut floating panel.") {
                    HStack(spacing: 10) {
                        Slider(value: $model.assistantFontScale, in: 0.85...1.35)
                            .frame(width: 240)
                        Text("\(Int(model.assistantFontScale * 100))%")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 44, alignment: .trailing)
                        Button("Save") {
                            model.saveBehaviorSettings()
                        }
                        .buttonStyle(LingoPillButtonStyle(height: 28))
                    }
                }
                SettingsRow(title: "Dock icon", detail: "Show LingoLift in the Dock. When hidden, the menu bar item and global shortcut remain available.") {
                    Toggle("Show Dock icon", isOn: dockIconBinding)
                        .toggleStyle(.switch)
                }
                Divider()
                BehaviorRow(icon: "1.circle", title: "Capture order", detail: "Selected plain text first, clipboard plain text second, manual input if neither exists.")
                BehaviorRow(icon: "text.cursor", title: "Replacement", detail: "Replace is only shown for real active selections. Clipboard-sourced input defaults to Copy.")
                BehaviorRow(icon: "star", title: "Archive", detail: "Only user-favorited items are saved; ordinary requests are not logged.")
            }
            .padding(16)
            .lingoPanel()
        }
    }

    private var dockIconBinding: Binding<Bool> {
        Binding(
            get: { model.showDockIcon },
            set: { model.setDockIconVisible($0) }
        )
    }
}

private struct SettingsRow<Control: View>: View {
    var title: String
    var detail: String
    @ViewBuilder var control: Control

    var body: some View {
        HStack(alignment: .top, spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.body.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(width: 220, alignment: .leading)

            control
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct SettingsSummaryCard: View {
    var title: String
    var value: String
    var icon: String
    var tint: Color

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 30, height: 30)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(tint.opacity(0.12))
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 62, alignment: .leading)
        .lingoPanel()
    }
}

private struct PermissionRow: View {
    var title: String
    var detail: String
    var isGranted: Bool?
    var requestAction: () -> Void
    var openAction: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.body.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 10)

            if let isGranted {
                LingoStatusBadge(
                    title: isGranted ? "Granted" : "Needed",
                    systemImage: isGranted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill",
                    tint: isGranted ? .green : .orange
                )
            } else {
                LingoStatusBadge(title: "Open to verify", systemImage: "gearshape.fill", tint: .blue)
            }

            Button("Request", action: requestAction)
                .buttonStyle(LingoPillButtonStyle())
            Button("Open Settings", action: openAction)
                .buttonStyle(LingoPillButtonStyle())
        }
    }
}

private struct BehaviorRow: View {
    var icon: String
    var title: String
    var detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.body.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private extension ProviderConfiguration {
    var baseURLString: String {
        get { baseURL.absoluteString }
        set { baseURL = URL(string: newValue) ?? baseURL }
    }
}
