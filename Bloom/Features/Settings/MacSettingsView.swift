import BloomCore
import SwiftUI

struct MacSettingsView: View {
    @Environment(BloomManager.self) private var manager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @AppStorage(AppearanceMode.storageKey) private var appearance = AppearanceMode.system.rawValue
    @State private var monitor = ServerStatusMonitor(
        apiVersion: BloomManager.bloomRootVersion,
        historyLimit: SettingsLayout.serverHistoryLimit
    )

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: SettingsLayout.sectionSpacing) {
                    if let user = manager.currentUser { profile(user) }
                    security
                    application
                    SettingsCard { SettingsStorageRow() }
                    SettingsCard { SettingsServerStatusRow(monitor: monitor) }
                    SettingsCard {
                        SettingsRowLink(route: .about) {
                            SettingsRowView(title: "About app", icon: "GiantLogo", fullColorIcon: true) {
                                SettingsChevron()
                            }
                            .settingsCardRow()
                        }
                    }
                }
                .padding(Theme.spacing.lg)
            }
            .scrollIndicators(.hidden)
            .bloomScrollEdges()
            .toolbarTitle("Settings")
            .macForm()
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Done") { dismiss() }
                        .macToolbarButton()
                        .keyboardShortcut(.cancelAction)
                }
            }
            .navigationDestination(for: SettingsRoute.self) { route in
                destination(route).macForm()
            }
        }
    }

    private func profile(_ user: User) -> some View {
        SettingsCard {
            SettingsRowLink(route: .profile(id: user.id)) {
                HStack(spacing: Theme.spacing.lg) {
                    AvatarView(
                        size: .lg, image: user.avatar, thumbhash: user.avatarThumbhash, id: user.id,
                        name: user.displayName ?? user.username, seed: user.username
                    )
                    VStack(alignment: .leading, spacing: Theme.spacing.xs) {
                        Text(user.displayName ?? user.username)
                            .font(.system(.title2, design: .rounded, weight: .semibold))
                        Text(verbatim: "@\(user.username)").foregroundStyle(.secondary)
                    }
                    Spacer()
                    SettingsChevron()
                }
                .settingsCardRow()
            }
        }
    }

    private var security: some View {
        SettingsCard {
            SettingsRowLink(route: .encryptionKeys) {
                SettingsRowView(title: "Encryption keys", coloredIcon: .keys) { SettingsChevron() }
                    .settingsCardRow()
            }
            SettingsCardDivider()
            SettingsRowLink(route: .recoveryPhrase) {
                SettingsRowView(title: "Recovery phrase", coloredIcon: .recovery) { SettingsChevron() }
                    .settingsCardRow()
            }
        }
    }

    private var application: some View {
        SettingsCard {
            SettingsRowLink(route: .appearance) {
                SettingsRowView(title: "Appearance", coloredIcon: .appearance) {
                    SettingsRowValue(value: (AppearanceMode(rawValue: appearance) ?? .system).title)
                }
                .settingsCardRow()
            }
            SettingsCardDivider()
            Button {
                if let url = URL(string: "x-apple.systempreferences:com.apple.Localization-Settings.extension") {
                    openURL(url)
                }
            } label: {
                SettingsRowView(title: "Language", coloredIcon: .language) {
                    SettingsRowValue(value: language)
                }
                .settingsCardRow()
            }
            .buttonStyle(.plain)
        }
    }

    private var language: String {
        let code = Bundle.main.preferredLocalizations.first ?? "en"
        return Locale.current.localizedString(forLanguageCode: code)?.capitalized(with: .current) ?? code
    }

    @ViewBuilder private func destination(_ route: SettingsRoute) -> some View {
        switch route {
        case let .profile(id): MacProfileView(userID: id, destination: .settings)
        case let .fingerprint(id): FingerprintVerifyView(userID: id)
        case .recoveryPhrase: MacRecoveryView()
        case .encryptionKeys: SettingsEncryptionKeysView()
        case .appearance: SettingsAppearanceView()
        case .storage: SettingsStorageView()
        case .cloudStorage: CloudStorageView()
        case .localCache: LocalCacheView()
        case .serverStatus: ServerStatusView(monitor: monitor)
        case .about: SettingsAboutView()
        }
    }
}
