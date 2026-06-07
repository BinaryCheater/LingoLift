import SwiftUI

struct MenuBarContentView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        Button {
            Task { await model.openAssistant() }
        } label: {
            Label("Open Assistant", systemImage: "sparkles")
        }
        Button {
            model.openHome()
        } label: {
            Label("Dashboard", systemImage: "house")
        }
        Button {
            model.openSettings()
        } label: {
            Label("Settings", systemImage: "slider.horizontal.3")
        }
        Button {
            Task { await model.openArchive() }
        } label: {
            Label("Learning Archive", systemImage: "star")
        }
        Divider()
        Button {
            NSApplication.shared.terminate(nil)
        } label: {
            Label("Quit LingoLift", systemImage: "power")
        }
        .onAppear {
            model.startHotKeyIfNeeded()
        }
    }
}
