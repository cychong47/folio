import SwiftUI
import AppKit

struct SettingsGearButton: View {
    var body: some View {
        Button {
            NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        } label: {
            Label("Settings", systemImage: "gearshape")
        }
        .labelStyle(.iconOnly)
        .help("Settings")
        .accessibilityLabel("Settings")
    }
}
