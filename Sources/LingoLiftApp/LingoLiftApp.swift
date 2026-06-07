import AppKit
import SwiftUI
import LingoLiftCore

@main
struct LingoLiftApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model = AppModel()

    var body: some Scene {
        MenuBarExtra {
            MenuBarContentView()
                .environmentObject(model)
        } label: {
            Image(nsImage: LingoLiftBrandAsset.menuBarTemplateImage() ?? NSImage())
                .accessibilityLabel("LingoLift")
        }
        .menuBarExtraStyle(.menu)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        let showDockIcon = SettingsStore().load()?.showDockIcon ?? true
        NSApplication.shared.setActivationPolicy(showDockIcon ? .regular : .accessory)
        NSApplication.shared.activate()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        NotificationCenter.default.post(name: .lingoLiftShowMainWindow, object: nil)
        return false
    }
}
