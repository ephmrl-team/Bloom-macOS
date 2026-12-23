import BloomCore
import SwiftUI

extension ChatResponse {
    var macTitle: String {
        recipient?.displayName ?? recipient?.username ?? title ?? String(localized: "Unknown")
    }
}

struct MacChatRow: View {
    let chat: ChatResponse
    @Environment(BloomManager.self) private var manager

    var body: some View {
        HStack(spacing: Theme.spacing.md) {
            AvatarView(
                size: .mdLarge, image: chat.recipient?.avatar,
                thumbhash: chat.recipient?.avatarThumbhash,
                id: chat.recipient?.id ?? String(chat.id),
                name: chat.macTitle, seed: chat.recipient?.username ?? ""
            )
            VStack(alignment: .leading, spacing: Theme.spacing.xs) {
                HStack(spacing: Theme.spacing.xs) {
                    Text(chat.macTitle).font(.headline)
                    if chat.isMuted { MacIcon(name: "bell.slashed", size: Theme.spacing.md) }
                    Spacer(minLength: Theme.spacing.xs)
                    if let timestamp = chat.lastMessage?.timestamp {
                        Text(time(timestamp)).font(.caption).foregroundStyle(.secondary)
                    }
                }
                HStack(spacing: Theme.spacing.sm) {
                    preview.font(.callout).foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                    badge
                }
            }
        }
        .lineLimit(1)
        .padding(.vertical, Theme.spacing.sm)
        .contentShape(.rect)
        .fontDesign(.rounded)
    }

    @ViewBuilder private var preview: some View {
        if manager.isTyping(chatID: chat.id) {
            Text("typing…")
        } else if let draft = manager.drafts[chat.id], !draft.isEmpty {
            Text("\(Text("Draft:").foregroundColor(Theme.colors.red)) \(draft)")
        } else if let message = chat.lastMessage {
            Text(verbatim: message.content)
        } else {
            Text("No messages")
        }
    }

    @ViewBuilder private var badge: some View {
        if chat.unreadCount > 0 {
            Text(verbatim: String(chat.unreadCount))
                .font(.caption.bold())
                .padding(.horizontal, Theme.spacing.micro)
                .frame(minWidth: Theme.Mac.badge, minHeight: Theme.Mac.badge)
                .background(chat.isMuted ? Theme.colors.gray : Theme.colors.primary, in: Capsule())
                .foregroundStyle(Theme.colors.white)
        } else if chat.isPinned {
            MacIcon(name: "star", size: Theme.spacing.lg).accessibilityLabel("Pinned")
        } else if let last = chat.lastMessage, last.authorId == manager.currentUser?.id {
            Text(last.seen == nil ? "Sent" : "Read").font(.caption).foregroundStyle(.secondary)
        }
    }

    private func time(_ stamp: Int64) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(stamp) / 1000)
        if Calendar.current.isDateInToday(date) { return date.formatted(date: .omitted, time: .shortened) }
        return date.formatted(.dateTime.day().month(.abbreviated))
    }
}
