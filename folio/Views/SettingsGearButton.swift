import SwiftUI
import AppKit

struct SettingsGearButton: View {
    var body: some View {
        Group {
            if #available(macOS 14.0, *) {
                SettingsLink { Label("Settings", systemImage: "gearshape") }
            } else {
                Button {
                    NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
                } label: {
                    Label("Settings", systemImage: "gearshape")
                }
            }
        }
        .labelStyle(.iconOnly)
        .help("Settings")
        .accessibilityLabel("Settings")
    }
}
