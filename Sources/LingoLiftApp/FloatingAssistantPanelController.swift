import AppKit
import SwiftUI
import LingoLiftCore

@MainActor
final class FloatingAssistantPanelController: NSObject, NSWindowDelegate {
    private weak var model: AppModel?
    private var panel: AssistantPanel?
    private var hostingController: NSViewController?
    private var pinButton: NSButton?
    private var isPinned = false
    private var resizeTask: Task<Void, Never>?
    private var topAnchorY: CGFloat?
    private var isProgrammaticResize = false
    private var pendingPreferredHeight: CGFloat?

    init(model: AppModel) {
        self.model = model
        super.init()
    }

    func present() {
        guard let model else { return }
        let panel = existingOrCreatePanel(model: model)
        position(panel)
        topAnchorY = panel.frame.maxY
        NSApplication.shared.activate()
        panel.makeKeyAndOrderFront(nil)
        panel.orderFrontRegardless()
    }

    func close() {
        panel?.orderOut(nil)
    }

    func setPinned(_ isPinned: Bool) {
        guard let panel else { return }
        self.isPinned = isPinned
        panel.hidesOnDeactivate = !isPinned
        panel.level = isPinned ? .floating : .modalPanel
        pinButton?.image = NSImage(
            systemSymbolName: isPinned ? "pin.fill" : "pin",
            accessibilityDescription: isPinned ? "Unpin" : "Pin"
        )
        pinButton?.contentTintColor = isPinned ? .controlAccentColor : .secondaryLabelColor
        pinButton?.toolTip = isPinned ? "Unpin" : "Pin"
    }

    private func existingOrCreatePanel(model: AppModel) -> AssistantPanel {
        if let panel {
            return panel
        }

        let layout = AssistantPanelLayout.default
        let rootView = FloatingAssistantView(
            onClose: { [weak self] in self?.close() },
            onContentHeightChanged: { [weak self] height in self?.schedulePanelResize(preferredHeight: height) }
        )
        .environmentObject(model)
        let hostingController = NSHostingController(rootView: rootView)
        let panel = AssistantPanel(
            contentRect: NSRect(
                x: 0,
                y: 0,
                width: layout.defaultSize.width,
                height: layout.defaultSize.height
            ),
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.title = "LingoLift"
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isFloatingPanel = true
        panel.level = .modalPanel
        panel.hidesOnDeactivate = true
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary, .transient]
        let minimumContentSize = NSSize(width: layout.minimumSize.width, height: layout.minimumSize.height)
        panel.contentMinSize = minimumContentSize
        panel.minSize = panel.frameRect(forContentRect: NSRect(origin: .zero, size: minimumContentSize)).size
        panel.maxSize = NSSize(width: 680, height: maximumPanelHeight(for: panel))
        panel.contentViewController = hostingController
        panel.delegate = self
        installTitlebarPinButton(on: panel)

        self.panel = panel
        self.hostingController = hostingController
        return panel
    }

    private func installTitlebarPinButton(on panel: NSPanel) {
        let button = NSButton(
            image: NSImage(systemSymbolName: "pin", accessibilityDescription: "Pin") ?? NSImage(),
            target: self,
            action: #selector(togglePinned)
        )
        button.bezelStyle = .texturedRounded
        button.isBordered = false
        button.imagePosition = .imageOnly
        button.contentTintColor = .secondaryLabelColor
        button.toolTip = "Pin"
        button.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: 22),
            button.heightAnchor.constraint(equalToConstant: 22)
        ])

        let accessory = NSTitlebarAccessoryViewController()
        accessory.view = button
        accessory.layoutAttribute = .right
        panel.addTitlebarAccessoryViewController(accessory)
        pinButton = button
    }

    @objc private func togglePinned() {
        setPinned(!isPinned)
    }

    private func schedulePanelResize(preferredHeight: CGFloat) {
        pendingPreferredHeight = preferredHeight
        resizeTask?.cancel()
        resizeTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 20_000_000)
            guard !Task.isCancelled else { return }
            self?.resizePanelToPreferredHeight()
        }
    }

    private func resizePanelToPreferredHeight() {
        guard let panel, let preferredHeight = pendingPreferredHeight else { return }

        let layout = AssistantPanelLayout.default
        let visibleFrame = visibleFrame(for: panel)
        let topAnchor = topAnchorY ?? panel.frame.maxY
        let availableHeightBelowAnchor = max(layout.minimumSize.height, Double(topAnchor - visibleFrame.minY))
        panel.maxSize = NSSize(width: 680, height: maximumPanelHeight(for: panel))
        let targetHeight = CGFloat(layout.windowHeight(
            forMeasuredContentHeight: Double(preferredHeight),
            availableScreenHeight: availableHeightBelowAnchor
        ))
        let currentHeight = panel.frame.height
        guard layout.shouldResize(from: Double(currentHeight), to: Double(targetHeight)) else { return }

        let oldFrame = panel.frame
        let newFrame = NSRect(
            x: oldFrame.origin.x,
            y: CGFloat(layout.originY(forTopAnchor: Double(topAnchor), targetHeight: Double(targetHeight))),
            width: oldFrame.width,
            height: targetHeight
        )
        isProgrammaticResize = true
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0
            context.allowsImplicitAnimation = false
            panel.setFrame(newFrame, display: true, animate: false)
        }
        isProgrammaticResize = false
    }

    private func maximumPanelHeight(for panel: NSPanel) -> CGFloat {
        let visibleFrame = visibleFrame(for: panel)
        let topAnchor = topAnchorY ?? panel.frame.maxY
        let availableHeightBelowAnchor = max(
            AssistantPanelLayout.default.minimumSize.height,
            Double(topAnchor - visibleFrame.minY)
        )
        return CGFloat(AssistantPanelLayout.default.windowHeight(
            forMeasuredContentHeight: .greatestFiniteMagnitude,
            availableScreenHeight: availableHeightBelowAnchor
        ))
    }

    private func visibleFrame(for panel: NSPanel) -> NSRect {
        panel.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? NSScreen.screens.first?.visibleFrame ?? .zero
    }

    private func position(_ panel: NSPanel) {
        let screen = NSScreen.main ?? NSScreen.screens.first
        guard let visibleFrame = screen?.visibleFrame else {
            panel.center()
            return
        }

        let frame = panel.frame
        let x = visibleFrame.midX - frame.width / 2
        let y = visibleFrame.maxY - frame.height - 72
        panel.setFrameOrigin(NSPoint(x: max(visibleFrame.minX + 16, x), y: max(visibleFrame.minY + 16, y)))
    }

    func windowDidMove(_ notification: Notification) {
        guard !isProgrammaticResize, let panel else { return }
        topAnchorY = panel.frame.maxY
    }

    func windowWillClose(_ notification: Notification) {
        resizeTask?.cancel()
        panel?.hidesOnDeactivate = true
    }
}

private final class AssistantPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}
