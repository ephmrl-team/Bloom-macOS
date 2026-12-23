import BloomCore
import SwiftUI

struct MacRecoveryView: View {
    @Environment(BloomManager.self) private var manager
    @Environment(Router.self) private var router
    @Environment(\.scenePhase) private var phase
    @State private var phrase: String?
    @State private var unlocking = false
    @State private var unavailable = false

    var body: some View {
        ScrollView {
            VStack(spacing: SettingsLayout.sectionSpacing) {
                SettingsCard {
                    if let phrase {
                        MnemonicWordsGrid(words: MnemonicPhrase.words(from: phrase))
                            .padding(Theme.spacing.lg)
                        Button("Test yourself") { router.presentModal(.mnemonicQuiz(phrase)) }
                            .bloomGlassButton()
                            .controlSize(.large)
                    } else if unavailable {
                        Text("The recovery phrase is not available on this device.").padding(Theme.spacing.lg)
                    } else {
                        Image(systemName: "lock.fill").font(.largeTitle).padding(Theme.spacing.xxl)
                    }
                    Button(phrase == nil ? "Show phrase" : "Hide phrase", action: toggle)
                        .controlSize(.large)
                        .bloomGlassButton(prominent: true)
                        .disabled(unlocking)
                        .frame(maxWidth: .infinity)
                        .padding(Theme.spacing.lg)
                }
                Text(caption)
                    .foregroundStyle(Theme.colors.secondaryText)
            }
            .padding(Theme.spacing.lg)
        }
        .bloomScrollEdges()
        .toolbarTitle("Recovery phrase")
        .hidesSensitiveContent()
        .onChange(of: phase) { _, value in
            if value != .active { phrase = nil }
        }
        .onDisappear { phrase = nil }
    }

    private var caption: LocalizedStringKey {
        "Keep your recovery phrase safe. You'll need it to recover your account if you lose all your devices."
    }

    private func toggle() {
        guard phrase == nil else { phrase = nil; return }
        unlocking = true
        Task {
            defer { unlocking = false }
            guard await PhraseUnlock.request(), phase == .active else { return }
            if let account = MacSavedAccount.current {
                phrase = account.recoveryPhrase(using: manager)
            } else {
                phrase = manager.recoveryPhrase()
            }
            unavailable = phrase == nil
        }
    }
}
