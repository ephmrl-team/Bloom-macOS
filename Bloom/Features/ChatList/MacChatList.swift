import BloomCore
import SwiftUI

struct MacChatList: View {
    @Environment(BloomManager.self) private var manager
    @Environment(NetworkMonitor.self) private var network
    @Environment(Router.self) private var router
    @Environment(\.openSettings) private var openSettings
    @State private var search = ""
    @State private var people = MacPeopleSearch()
    @FocusState private var searching: Bool

    private var query: String { search.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var matches: [ChatResponse] {
        guard !query.isEmpty else { return manager.conversations }
        return manager.conversations.filter {
            $0.macTitle.localizedCaseInsensitiveContains(query) ||
                $0.recipient?.username.localizedCaseInsensitiveContains(query) == true
        }
    }

    private var selection: Binding<Int?> {
        Binding(
            get: { router.resolvedChatID },
            set: { id in
                guard let id else { return }
                router.showConversation(id)
            }
        )
    }

    var body: some View {
        @Bindable var manager = manager
        VStack(spacing: Theme.spacing.sm) {
            header
            searchField
            conversations
            settings
        }
        .padding(.bottom, Theme.spacing.md)
        .task(id: manager.conversations.map(\.id)) { await manager.refreshDrafts() }
        .task(id: query) { await people.find(query, manager: manager) }
        .alert("Pin limit", isPresented: $manager.isPinLimitReached) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("You can pin up to 10 chats.")
        }
        .hidesSensitiveContent()
    }

    private var header: some View {
        HStack {
            ChatListTitle(state: ChatListTitleState(
                isOnline: network.isOnline,
                isConnected: manager.isConnected,
                hasError: manager.hasChatListError
            ))
            Spacer()
            Button {
                router.presentModal(.newMessage)
            } label: {
                MacIcon(name: "square.and.pencil", size: Theme.Mac.badge)
                    .frame(width: Theme.Mac.button, height: Theme.Mac.button)
            }
            .buttonStyle(.plain)
            .bloomGlass(interactive: true, in: .circle)
            .keyboardShortcut("n")
            .help("New message")
            .accessibilityLabel("New message")
        }
        .padding(.leading, Theme.spacing.lg)
        .padding(.trailing, Theme.spacing.md)
    }

    private var searchField: some View {
        HStack(spacing: Theme.spacing.sm) {
            Button { searching = true } label: {
                MacIcon(name: "magnifyingglass", size: Theme.spacing.lg)
            }
            .keyboardShortcut("f")
            .accessibilityLabel("Search")
            TextField("Search", text: $search)
                .textFieldStyle(.plain)
                .focused($searching)
                .onExitCommand { search = "" }
            if !search.isEmpty {
                Button { search = "" } label: {
                    MacIcon(name: "x.circle", size: Theme.spacing.lg)
                }
                .accessibilityLabel("Clear")
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Theme.spacing.md)
        .padding(.vertical, Theme.spacing.sm)
        .bloomGlass()
        .padding(.horizontal, Theme.spacing.md)
    }

    private var conversations: some View {
        List(selection: selection) {
            ForEach(matches) { chat in
                MacChatRow(chat: chat)
                    .tag(chat.id)
                    .contextMenu { rowActions(chat) }
            }
            if !query.isEmpty {
                Section("Global search") {
                    MacPeopleResults(search: people) { user in
                        Task {
                            guard let id = await manager.openChat(with: user) else { return }
                            search = ""
                            router.showConversation(id)
                        }
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .bloomScrollEdges()
        .overlay {
            if query.isEmpty, manager.conversations.isEmpty {
                emptyList
            }
        }
    }

    @ViewBuilder private var emptyList: some View {
        if manager.hasChatListError {
            Button("Try again") { manager.reconnectConnection() }
                .bloomGlassButton()
        } else if manager.hasLoadedChats {
            Text("No chats here yet.").foregroundStyle(Theme.colors.secondaryText)
        } else {
            ProgressView()
        }
    }

    @ViewBuilder private func rowActions(_ chat: ChatResponse) -> some View {
        Button(chat.isPinned ? "Unpin" : "Pin") {
            Task { await manager.setChatPinned(chatID: chat.id, isPinned: !chat.isPinned) }
        }
        Button(chat.isMuted ? "Unmute" : "Mute") {
            Task { await manager.setChatMuted(chatID: chat.id, isMuted: !chat.isMuted) }
        }
    }

    private var settings: some View {
        Button {
            openSettings()
        } label: {
            HStack(spacing: Theme.spacing.md) {
                MacIcon(name: "gear", size: Theme.Mac.badge)
                Text("Settings").font(.headline)
                Spacer()
                if let user = manager.currentUser {
                    Text(verbatim: "@\(user.username)").foregroundStyle(.secondary).lineLimit(1)
                }
            }
            .padding(.horizontal, Theme.spacing.md)
            .frame(height: Theme.Mac.button)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .bloomGlass(interactive: true)
        .padding(.horizontal, Theme.spacing.md)
    }
}
