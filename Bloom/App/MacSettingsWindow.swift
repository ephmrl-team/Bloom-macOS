import BloomCore
import SwiftUI

struct MacSettingsWindow: View {
    @Environment(AppState.self) private var appState
    @Environment(BloomManager.self) private var manager
    @Environment(\.dismiss) private var dismiss
    @State private var router = Router()
    @AppStorage(AppearanceMode.storageKey) private var mode = AppearanceMode.system.rawValue
    @AppStorage(AppAccent.storageKey) private var accent = AppAccent.blue.rawValue

    var body: some View {
        Group {
            if appState.root == .main, manager.currentUser != nil {
                MacSettingsView()
                    .bloomSheets(router)
                    .environment(router)
            } else {
                Text("Sign in to Bloom")
            }
        }
        .frame(width: Theme.Mac.form, height: Theme.Mac.sheetHeight)
        .preferredColorScheme(AppearanceMode(rawValue: mode)?.colorScheme)
        .tint((AppAccent(rawValue: accent) ?? .blue).color)
        .onChange(of: appState.root) { _, root in
            if root == .auth {
                router = Router()
                dismiss()
            }
        }
    }
}
