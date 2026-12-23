import BloomCore
import SwiftUI

struct MacProfileView: View {
    let userID: String
    let destination: FingerprintDestination
    @Environment(BloomManager.self) private var manager
    @Environment(Router.self) private var router
    @State private var loaded: User?
    @State private var failed = false
    @State private var editing = false
    @State private var showCode = false

    private var isMe: Bool { userID == manager.currentUser?.id }
    private var chat: ChatResponse? { manager.conversations.first { $0.recipient?.id == userID } }
    private var user: User? { isMe ? manager.currentUser : loaded ?? chat?.recipient }

    var body: some View {
        ScrollView {
            if let user {
                VStack(spacing: SettingsLayout.sectionSpacing) {
                    header(user)
                    if !isMe { ProfileHeaderActionsView(user: user, chat: chat) }
                    ProfileDetailsView(user: user)
                    ProfileLinksView(
                        user: user, chat: chat, me: manager.currentUser, exportBytes: nil,
                        destination: destination, onExport: export
                    )
                    if isMe { ProfileAccountActionsView() }
                }
                .padding(Theme.spacing.lg)
            } else if failed {
                Button("Try again") { Task { await load() } }
                    .bloomGlassButton()
            } else {
                ProgressView()
            }
        }
        .bloomScrollEdges()
        .toolbarTitle(isMe ? "My profile" : "Profile")
        .task(id: userID) { await load() }
        .sheet(isPresented: $editing) {
            if let user { MacProfileEditor(user: user) }
        }
        .sheet(isPresented: $showCode) {
            if let user {
                SettingsQRCodeSheet(username: user.username)
                    .frame(width: Theme.Mac.welcome, height: Theme.Mac.sheet)
            }
        }
    }

    private func header(_ user: User) -> some View {
        VStack(spacing: Theme.spacing.sm) {
            AvatarView(
                size: .xxl, image: user.avatar, thumbhash: user.avatarThumbhash,
                id: user.id, name: user.displayName ?? user.username, seed: user.username
            )
            Text(user.displayName ?? user.username).font(.system(.title, design: .rounded, weight: .bold))
            Text(verbatim: "@\(user.username)").foregroundStyle(.secondary)
            if isMe {
                HStack(spacing: Theme.spacing.md) {
                    Button("Edit") { editing = true }
                    Button("QR code") { showCode = true }
                }
                .bloomGlassButton()
                .controlSize(.large)
            }
        }
    }

    private func export() {
        guard let id = chat?.id else { return }
        router.presentModal(.chatExport(chatID: id))
    }

    private func load() async {
        guard !isMe else { return }
        failed = false
        guard var user = await manager.user(id: userID) ?? chat?.recipient else { failed = true; return }
        user.isBlocked = await manager.isUserBlocked(id: userID)
        if !Task.isCancelled { loaded = user }
    }
}
