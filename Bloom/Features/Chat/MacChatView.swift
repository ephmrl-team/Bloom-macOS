import BloomCore
import SwiftUI

struct MacChatView: View {
    let chatID: Int
    @Environment(BloomManager.self) private var manager
    @Environment(NetworkMonitor.self) private var network
    @Environment(Router.self) private var router
    @Environment(\.scenePhase) private var phase
    @State private var lifecycle = ChatLifecycle()

    private var currentID: Int { lifecycle.store?.chatID ?? chatID }
    private var chat: ChatResponse? {
        manager.conversations.first { $0.id == currentID } ?? lifecycle.store?.chat
    }

    var body: some View {
        Group {
            if let store = lifecycle.store {
                MacChatFeed()
                    .environment(store)
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.colors.background)
        .toolbar {
            ToolbarItem(placement: .principal) { title }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    router.presentModal(.chatExport(chatID: currentID))
                } label: {
                    MacIcon(name: "chat.bubble.badge.arrow", size: Theme.Mac.badge)
                }
                .macToolbarButton()
                .help("Export chat history")
                .accessibilityLabel("Export chat history")
                .disabled(currentID <= 0)
            }
        }
        .hidesSensitiveContent()
        .onAppear { lifecycle.appear(chatID: chatID, manager: manager) }
        .onDisappear { lifecycle.disappear(manager: manager, fallbackChatID: chatID) }
        .onChange(of: currentID) { _, id in
            guard router.selectedChatID == chatID else { return }
            router.resolveConversation(id)
            lifecycle.chatIDChanged(id, manager: manager)
        }
        .onChange(of: manager.isTyping(chatID: currentID)) { _, typing in
            lifecycle.store?.setPeerTyping(typing)
        }
        .onChange(of: phase) { _, state in
            if state == .active, lifecycle.store?.hasMessages == false {
                lifecycle.appear(chatID: currentID, manager: manager)
            } else {
                lifecycle.scenePhaseChanged(state, manager: manager)
            }
        }
        .onChange(of: network.networkChangeCount) { _, _ in
            lifecycle.networkChanged(isOnline: network.isOnline)
        }
    }

    @ViewBuilder private var title: some View {
        if let chat {
            Button {
                if let user = chat.recipient { router.push(.profile(id: user.id)) }
            } label: {
                HStack(spacing: Theme.spacing.sm) {
                    AvatarView(
                        size: .xs, image: chat.recipient?.avatar, thumbhash: chat.recipient?.avatarThumbhash,
                        id: chat.recipient?.id ?? String(chat.id), name: chat.macTitle,
                        seed: chat.recipient?.username ?? ""
                    )
                    VStack(alignment: .leading, spacing: 0) {
                        Text(chat.macTitle)
                            .font(.system(
                                size: Theme.toolbarTitle.fontSize, weight: Theme.toolbarTitle.fontWeight,
                                design: .rounded
                            ))
                            .lineLimit(1)
                        ChatPresenceText(
                            isOnline: chat.online, isTyping: manager.isTyping(chatID: chat.id),
                            lastSeenAt: chat.lastSeenAt, fontSize: Theme.spacing.md
                        )
                    }
                }
            }
            .buttonStyle(.plain)
            .disabled(chat.recipient == nil)
        }
    }
}
