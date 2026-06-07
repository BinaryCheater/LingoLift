import AppKit
import Carbon
import SwiftUI
import LingoLiftCore

@MainActor
final class AppModel: ObservableObject {
    enum Section: String, CaseIterable, Identifiable {
        case home
        case assistant
        case settings
        case archive

        var id: String { rawValue }
    }

    @Published var selectedSection: Section = .home
    @Published var modeHint: ModeHint = .auto
    @Published var inputText = ""
    @Published var inputSource: CapturedInput.Source = .auto
    @Published var envelope: ResultEnvelope?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var providerConfiguration: ProviderConfiguration
    @Published var selectedPresetName: String
    @Published var apiKeyDraft = ""
    @Published var favorites: [FavoriteItem] = []
    @Published var archiveQuery = ""
    @Published var archiveTag = ""
    @Published var selectedHotKey: KeyboardShortcut = .commandShiftL
    @Published var customPrompt = PatternEngine.defaultAdditionalInstructions
    @Published var isRecordingShortcut = false
    @Published var accessibilityTrusted = false
    @Published var isTestingProvider = false
    @Published var providerTestMessage: String?
    @Published var providerTestSucceeded = false
    @Published var assistantFontScale: Double = 1.0
    @Published var showDockIcon = true

    private let selectionBridge = SelectionBridge()
    private let provider = OpenAICompatibleProvider()
    private let keychain = KeychainStore()
    private let settingsStore = SettingsStore()
    private let learningStore: JSONLearningStore
    private var hotKeyController: GlobalHotKeyController?
    private var fallbackAssistantWindow: NSWindow?
    private var assistantPanelController: FloatingAssistantPanelController?
    private var shortcutRecorderMonitor: Any?

    init() {
        let preset = ProviderPreset.all[0]
        let persisted = settingsStore.load()
        self.providerConfiguration = persisted?.providerConfiguration ?? preset.configuration
        self.selectedPresetName = persisted?.selectedPresetName ?? preset.name
        self.selectedHotKey = persisted?.selectedHotKey ?? .commandShiftL
        self.customPrompt = persisted?.customPrompt ?? PatternEngine.defaultAdditionalInstructions
        self.assistantFontScale = AssistantPanelTypography(scale: persisted?.assistantFontScale ?? 1.0).scale
        self.showDockIcon = persisted?.showDockIcon ?? true
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("LingoLift", isDirectory: true)
        self.learningStore = JSONLearningStore(fileURL: support.appendingPathComponent("favorites.json"))
        self.hotKeyController = nil
        self.assistantPanelController = nil
        NotificationCenter.default.addObserver(
            forName: .lingoLiftShowMainWindow,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.presentMainWindow() }
        }
        Task { await loadAPIKey(); await reloadFavorites() }
        refreshPermissionStatus()
        applyDockIconVisibility()
        startHotKeyIfNeeded()
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 250_000_000)
            self.presentMainWindow()
        }
    }

    func startHotKeyIfNeeded() {
        guard hotKeyController == nil else { return }
        self.hotKeyController = GlobalHotKeyController(shortcut: selectedHotKey) {
            Task { @MainActor in
                await self.triggerFloatingAssistant(runImmediately: true)
            }
        }
    }

    func openAssistant() async {
        await triggerFloatingAssistant(runImmediately: false)
    }

    func openSettings() {
        NSApplication.shared.activate()
        selectedSection = .settings
        presentMainWindow()
    }

    func openArchive() async {
        NSApplication.shared.activate()
        await reloadFavorites()
        selectedSection = .archive
        presentMainWindow()
    }

    func openHome() {
        NSApplication.shared.activate()
        selectedSection = .home
        presentMainWindow()
    }

    func prepareAssistant() async {
        let captured = await selectionBridge.captureInput()
        inputText = captured.text
        inputSource = captured.source
        envelope = nil
        errorMessage = nil
    }

    func runPattern() async {
        guard let text = PlainTextInputClassifier.usablePlainText(from: inputText) else {
            errorMessage = "Enter text to continue."
            return
        }
        guard providerConfiguration.setupStatus == .ready else {
            errorMessage = providerSetupErrorMessage
            return
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let engine = PatternEngine(provider: provider, configuration: providerConfiguration, additionalInstructions: customPrompt)
            envelope = try await engine.run(input: text, modeHint: modeHint)
        } catch {
            errorMessage = "Provider request failed: \(error.localizedDescription)"
        }
    }

    func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    func replace(_ text: String) {
        guard inputSource == .selection else {
            copy(text)
            return
        }
        selectionBridge.replaceSelection(with: text)
    }

    func favorite(resultText: String, noteType: String, explanation: String, tags: [String] = []) async {
        let item = FavoriteItem(
            sourceText: inputText,
            resultText: resultText,
            pattern: envelope?.pattern ?? .fallback,
            noteType: noteType,
            explanation: explanation,
            tags: tags,
            sourceApp: NSWorkspace.shared.frontmostApplication?.localizedName
        )
        do {
            try await learningStore.save(item)
            await reloadFavorites()
        } catch {
            errorMessage = "Could not save favorite: \(error.localizedDescription)"
        }
    }

    func favorite(_ draft: FavoriteDraft) async {
        await favorite(
            resultText: draft.resultText,
            noteType: draft.noteType,
            explanation: draft.explanation,
            tags: draft.tags
        )
    }

    func isFavorite(_ draft: FavoriteDraft, pattern: ResultPattern? = nil) -> Bool {
        FavoriteMatcher.isFavorite(
            draft,
            sourceText: inputText,
            pattern: pattern ?? envelope?.pattern ?? .fallback,
            in: favorites
        )
    }

    func deleteFavorite(id: UUID) async {
        try? await learningStore.delete(id: id)
        await reloadFavorites()
    }

    func reloadFavorites() async {
        favorites = (try? await learningStore.search(
            query: PlainTextInputClassifier.usablePlainText(from: archiveQuery),
            tag: PlainTextInputClassifier.usablePlainText(from: archiveTag)
        )) ?? []
    }

    func applyPreset(named name: String) async {
        guard let preset = ProviderPreset.all.first(where: { $0.name == name }) else { return }
        selectedPresetName = name
        var config = preset.configuration
        config.apiKey = (try? keychain.loadAPIKey(account: name)) ?? ""
        providerConfiguration = config
        apiKeyDraft = config.apiKey
        saveSettings()
    }

    func saveProviderSettings() async {
        do {
            try keychain.saveAPIKey(apiKeyDraft, account: selectedPresetName)
            providerConfiguration.apiKey = apiKeyDraft
            saveSettings()
        } catch {
            errorMessage = "Could not save API key: \(error.localizedDescription)"
        }
    }

    func testProviderSettings() async {
        isTestingProvider = true
        providerTestMessage = nil
        defer { isTestingProvider = false }

        let tester = ProviderConnectionTester(provider: provider)
        switch await tester.test(configuration: providerConfiguration) {
        case .success(let message):
            providerTestSucceeded = true
            providerTestMessage = message
        case .failure(let message):
            providerTestSucceeded = false
            providerTestMessage = message
        }
    }

    func applyHotKey(_ shortcut: KeyboardShortcut) {
        selectedHotKey = shortcut
        hotKeyController?.register(shortcut: shortcut)
        saveSettings()
    }

    func startShortcutRecording() {
        stopShortcutRecording()
        isRecordingShortcut = true
        shortcutRecorderMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            Task { @MainActor in
                self?.recordShortcut(from: event)
            }
            return nil
        }
    }

    func stopShortcutRecording() {
        if let shortcutRecorderMonitor {
            NSEvent.removeMonitor(shortcutRecorderMonitor)
            self.shortcutRecorderMonitor = nil
        }
        isRecordingShortcut = false
    }

    func restoreDefaultPrompt() {
        customPrompt = PatternEngine.defaultAdditionalInstructions
        saveSettings()
    }

    func savePromptSettings() {
        saveSettings()
    }

    func saveBehaviorSettings() {
        assistantFontScale = AssistantPanelTypography(scale: assistantFontScale).scale
        applyDockIconVisibility()
        saveSettings()
    }

    func setDockIconVisible(_ isVisible: Bool) {
        showDockIcon = isVisible
        applyDockIconVisibility()
        saveSettings()
    }

    func refreshPermissionStatus() {
        accessibilityTrusted = AXIsProcessTrusted()
    }

    func requestAccessibilityPermission() {
        let options = ["AXTrustedCheckOptionPrompt": true]
        AXIsProcessTrustedWithOptions(options as CFDictionary)
        refreshPermissionStatus()
    }

    func openAccessibilitySettings() {
        openPrivacyPane(path: "Privacy_Accessibility")
    }

    func openInputMonitoringSettings() {
        openPrivacyPane(path: "Privacy_ListenEvent")
    }

    private func loadAPIKey() async {
        apiKeyDraft = (try? keychain.loadAPIKey(account: selectedPresetName)) ?? ""
        providerConfiguration.apiKey = apiKeyDraft
    }

    private func saveSettings() {
        var persistedConfiguration = providerConfiguration
        persistedConfiguration.apiKey = ""
        settingsStore.save(.init(
            selectedPresetName: selectedPresetName,
            providerConfiguration: persistedConfiguration,
            selectedHotKey: selectedHotKey,
            customPrompt: customPrompt,
            assistantFontScale: assistantFontScale,
            showDockIcon: showDockIcon
        ))
    }

    private func applyDockIconVisibility() {
        NSApplication.shared.setActivationPolicy(showDockIcon ? .regular : .accessory)
    }

    private func triggerFloatingAssistant(runImmediately: Bool) async {
        NSApplication.shared.activate()
        await prepareAssistant()
        presentAssistantPanel()
        if runImmediately {
            await runPattern()
        }
    }

    private func presentAssistantPanel() {
        if assistantPanelController == nil {
            assistantPanelController = FloatingAssistantPanelController(model: self)
        }
        assistantPanelController?.present()
    }

    private var providerSetupErrorMessage: String {
        switch providerConfiguration.setupStatus {
        case .ready:
            return ""
        case .missingModel:
            return "Choose a provider model in Settings before running a request."
        case .missingAPIKey:
            return "Save an API key in Settings before running a request."
        case .missingModelAndAPIKey:
            return "Choose a provider model and save an API key in Settings before running a request."
        }
    }

    private func recordShortcut(from event: NSEvent) {
        let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
        guard !flags.isEmpty else { return }
        let key = (event.charactersIgnoringModifiers ?? "").uppercased()
        guard !key.isEmpty else { return }
        var modifiers: UInt32 = 0
        if flags.contains(.command) { modifiers |= UInt32(cmdKey) }
        if flags.contains(.option) { modifiers |= UInt32(optionKey) }
        if flags.contains(.control) { modifiers |= UInt32(controlKey) }
        if flags.contains(.shift) { modifiers |= UInt32(shiftKey) }
        let title = [
            flags.contains(.control) ? "Control" : nil,
            flags.contains(.option) ? "Option" : nil,
            flags.contains(.shift) ? "Shift" : nil,
            flags.contains(.command) ? "Command" : nil,
            key
        ].compactMap { $0 }.joined(separator: "+")
        applyHotKey(.init(keyCode: UInt32(event.keyCode), carbonModifiers: modifiers, title: title))
        stopShortcutRecording()
    }

    private func openPrivacyPane(path: String) {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(path)") else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    private func presentMainWindow() {
        if fallbackAssistantWindow == nil {
            let controller = NSHostingController(rootView: HomeView().environmentObject(self))
            let window = NSWindow(contentViewController: controller)
            window.title = "LingoLift"
            window.setContentSize(NSSize(width: 960, height: 680))
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
            fallbackAssistantWindow = window
            window.center()
        }
        NSApplication.shared.activate()
        fallbackAssistantWindow?.level = .floating
        fallbackAssistantWindow?.makeKeyAndOrderFront(nil)
        fallbackAssistantWindow?.orderFrontRegardless()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak fallbackAssistantWindow] in
            fallbackAssistantWindow?.level = .normal
        }
    }
}

extension Notification.Name {
    static let lingoLiftShowMainWindow = Notification.Name("LingoLift.ShowMainWindow")
}
