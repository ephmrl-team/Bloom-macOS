import BloomCore
import SwiftUI

struct MacRecipientPicker: View {
    let messageID: Int?
    @Environment(BloomManager.self) private var manager
    @Environment(Router.self) private var router
    @State private var search = MacPeopleSearch()
    @State private var text = ""
    @State private var sending = false
    @State private var failed = false
    @FocusState private var focused: Bool

    private var query: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var recipients: [User] {
        var seen = Set<String>()
        return manager.conversations.compactMap(\.recipient).filter { user in
            seen.insert(user.id).inserted && (query.isEmpty || user.username.localizedCaseInsensitiveContains(query)
                || user.displayName?.localizedCaseInsensitiveContains(query) == true)
        }
    }

    var body: some View {
        VStack(spacing: Theme.spacing.lg) {
            ToolbarTitle(title: messageID == nil ? "New message" : "Forward")
            TextField("Search people", text: $text)
                .textFieldStyle(.roundedBorder)
                .controlSize(.large)
                .focused($focused)
            List {
                if messageID == nil, !query.isEmpty {
                    MacPeopleResults(search: search, select: choose)
                } else if recipients.isEmpty {
                    if messageID == nil {
                        Text("Start typing a name to search.")
                    } else {
                        Text("No one to forward to")
                    }
                } else {
                    ForEach(recipients, id: \.id) { user in
                        NewMessageRowView(user: user) { choose(user) }
                    }
                }
            }
            .listStyle(.plain)
            .bloomScrollEdges()
            .disabled(sending)
            HStack {
                if sending { ProgressView().controlSize(.small) }
                Spacer()
                Button("Cancel", action: router.dismissModal)
                    .keyboardShortcut(.cancelAction)
                    .bloomGlassButton()
                    .disabled(sending)
            }
        }
        .padding(Theme.spacing.xxl)
        .frame(width: Theme.Mac.sheet, height: Theme.Mac.sheetHeight)
        .interactiveDismissDisabled(sending)
        .onAppear { focused = true }
        .task(id: query) {
            if messageID == nil { await search.find(query, manager: manager) }
        }
        .alert("Could Not Forward", isPresented: $failed) {
            Button("OK", role: .cancel) {}
        }
    }

    private func choose(_ user: User) {
        guard !sending else { return }
        sending = true
        Task {
            defer { sending = false }
            guard let id = await manager.openChat(with: user) else { return }
            guard let messageID else {
                router.selectChat(id: id)
                return
            }
            guard let source = manager.activeMessagesStore,
                  let item = source.message(withID: messageID)
            else {
                failed = true
                return
            }
            let target = source.chatID == id ? source : manager.makeMessagesStore(chatID: id)
            if await target.send(item.content, asReply: false).value {
                router.dismissModal()
            } else {
                failed = true
            }
        }
    }
}
