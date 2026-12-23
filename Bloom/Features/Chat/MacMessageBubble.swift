import BloomCore
import SwiftUI

struct MacMessageBubble: View {
    let item: MessageItem
    let openThread: (MessageItem) -> Void
    @Environment(BloomManager.self) private var manager
    @Environment(MessagesStore.self) private var store
    @Environment(Router.self) private var router
    @State private var showMenu = false
    @State private var messageText: AttributedString?
    @State private var confirmDelete = false
    @State private var actionFailed = false

    private var alignment: HorizontalAlignment { item.me ? .trailing : .leading }
    private var unsent: Bool { store.isUnsent(item) }

    var body: some View {
        VStack(alignment: alignment, spacing: Theme.spacing.xs) {
            if let quote = item.replyPreview, !quote.isEmpty {
                Button { openThread(item) } label: {
                    HStack(spacing: Theme.spacing.xs) {
                        MacIcon(name: "arrow.turn.left", size: Theme.spacing.md)
                        Text(verbatim: quote).lineLimit(1)
                    }
                    .foregroundStyle(Theme.colors.secondaryText)
                }
                .buttonStyle(.plain)
            }
            ChatBubbleContent(item: item, macText: messageText)
                .task(id: item.content) {
                    let content = item.content
                    let attributed = await Task.detached { MacMessageLinks.text(content) }.value
                    if !Task.isCancelled { messageText = attributed }
                }
                .environment(\.openURL, OpenURLAction { url in
                    MacMessageLinks.open(url, manager: manager, router: router)
                })
                .fixedSize(horizontal: false, vertical: true)
                .contentShape(.rect)
                .onTapGesture { showMenu = true }
                .contextMenu { menuItems }
                .accessibilityAction { showMenu = true }
                .popover(isPresented: $showMenu) { actions }
            metadata
        }
        .frame(maxWidth: Theme.Mac.bubble, alignment: item.me ? .trailing : .leading)
        .frame(maxWidth: .infinity, alignment: item.me ? .trailing : .leading)
        .confirmationDialog("Delete message?", isPresented: $confirmDelete) {
            if item.me, !unsent {
                Button("Delete for everyone", role: .destructive) { delete(everyone: true) }
            }
            Button("Delete for me", role: .destructive) { delete(everyone: false) }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Action failed. Try again.", isPresented: $actionFailed) { Button("OK", role: .cancel) {} }
    }

    private var metadata: some View {
        HStack(spacing: Theme.spacing.sm) {
            if store.threadRootID == nil, item.replyToID != nil || (item.threadReplyCount ?? 0) > 0 {
                Button("Replies") { openThread(item) }
                    .buttonStyle(.link)
            }
            if unsent {
                Button("Resend", action: resend).buttonStyle(.link).foregroundStyle(Theme.colors.red)
            } else if item.me {
                if item.id < 0 {
                    Text("Sending…")
                } else {
                    Text(item.seenAt != nil || item.id <= store.lastSeenId ? "Read" : "Sent")
                }
            }
        }
        .font(.caption)
        .foregroundStyle(Theme.colors.secondaryText)
        .padding(.horizontal, Theme.spacing.md)
    }

    private var actions: some View {
        VStack(alignment: .leading, spacing: Theme.spacing.md) {
            menuItems
        }
        .buttonStyle(.plain)
        .padding(Theme.spacing.lg)
        .bloomGlass(in: RoundedRectangle(cornerRadius: Theme.radius.md))
        .padding(Theme.spacing.xs)
        .hidesSensitiveContent()
    }

    @ViewBuilder private var menuItems: some View {
        action("Copy in Bloom", icon: "doc.on.doc") { router.copiedMessage = item.content }
        if unsent {
            Button("Resend", action: resend)
        } else if item.id > 0 {
            action("Reply", icon: "arrowshape.turn.left") {
                store.beginReply(item)
                openThread(item)
            }
            action("Forward", icon: "arrowshape.turn.right") {
                router.presentModal(.forward(messageID: item.id))
            }
        }
        if item.id > 0 || unsent {
            Divider()
            action("Delete", icon: "trash") { confirmDelete = true }
                .foregroundStyle(Theme.colors.red)
        }
    }

    private func action(_ label: LocalizedStringKey, icon: String, perform: @escaping () -> Void) -> some View {
        Button {
            showMenu = false
            perform()
        } label: {
            HStack(spacing: Theme.spacing.md) {
                MacIcon(name: icon, size: Theme.Mac.badge)
                Text(label)
                Spacer()
            }
            .contentShape(.rect)
        }
    }

    private func resend() {
        showMenu = false
        Task { actionFailed = await !store.resendUnsent(item) }
    }

    private func delete(everyone: Bool) {
        Task {
            if unsent {
                actionFailed = await !store.deleteUnsent(item)
            } else {
                actionFailed = await !store.deleteMessage(item.id, forEveryone: everyone)
            }
        }
    }
}
