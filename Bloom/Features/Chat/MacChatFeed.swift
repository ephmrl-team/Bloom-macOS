import BloomCore
import SwiftUI

struct MacChatFeed: View {
    @Environment(MessagesStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var nearBottom = true
    @State private var threadRows: [MessageRow] = []
    @State private var position = ScrollPosition(edge: .bottom)

    private var rows: [MessageRow] { store.threadRootID == nil ? store.rows : threadRows }

    var body: some View {
        VStack(spacing: 0) {
            if store.threadRootID != nil { threadHeader }
            ScrollView {
                LazyVStack(spacing: Theme.spacing.xs) {
                    if store.threadRootID == nil, store.hasMore {
                        older
                    }
                    ForEach(rows) { row in
                        messageRow(row)
                    }
                }
                .padding(Theme.spacing.lg)
                .scrollTargetLayout()
            }
            .defaultScrollAnchor(.bottom, for: .initialOffset)
            .defaultScrollAnchor(.bottom, for: .alignment)
            .scrollPosition($position)
            .bloomScrollEdges()
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentSize.height - geometry.visibleRect.maxY < Theme.Mac.button
            } action: { _, atBottom in nearBottom = atBottom }
            .overlay { placeholder }
            .overlay(alignment: .bottomTrailing) { jumpButton }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                MacComposer(onSend: scrollToEnd)
                    .disabled(!store.hasMessages && (store.isLoading || store.loadFailed))
            }
            .onChange(of: store.isLoading) { _, loading in
                if !loading { scrollToLatest() }
            }
        }
        .onChange(of: store.rowsRevision, initial: true) { _, _ in updateThread() }
        .onChange(of: store.threadRootID) { _, _ in
            updateThread()
            position.scrollTo(edge: .bottom)
        }
        .onChange(of: rows.last?.id) { last, _ in
            if last == nil || nearBottom || store.isLoading { scrollToLatest() }
        }
    }

    @ViewBuilder private var placeholder: some View {
        if !store.hasMessages {
            if store.isLoading {
                ProgressView()
            } else if store.loadFailed {
                VStack(spacing: Theme.spacing.md) {
                    Text("Couldn't load messages")
                    Button("Try again") { Task { await store.load() } }
                        .bloomGlassButton()
                }
            } else {
                Text("No messages yet").foregroundStyle(Theme.colors.secondaryText)
            }
        }
    }

    private var older: some View {
        Button("Load earlier messages") { Task { await store.loadOlder() } }
            .bloomGlassButton()
            .disabled(store.isLoadingOlder)
            .onAppear {
                guard !store.isLoading, !store.isLoadingOlder else { return }
                Task { await store.loadOlder() }
            }
    }

    @ViewBuilder private var jumpButton: some View {
        if !nearBottom {
            Button(action: scrollToEnd) {
                MacIcon(name: "chevron.bottom", size: Theme.Mac.badge)
                    .frame(width: Theme.Mac.button, height: Theme.Mac.button)
            }
            .buttonStyle(.plain)
            .bloomGlass(interactive: true, in: .circle)
            .accessibilityLabel("Scroll to bottom")
            .padding(Theme.spacing.lg)
        }
    }

    private var threadHeader: some View {
        HStack {
            ToolbarTitle(title: "Replies")
            Spacer()
            Button("Close") {
                store.cancelReply()
                store.threadRootID = nil
            }
            .keyboardShortcut(.cancelAction)
            .bloomGlassButton()
        }
        .padding(.horizontal, Theme.spacing.xl)
        .padding(.vertical, Theme.spacing.sm)
    }

    @ViewBuilder private func messageRow(_ row: MessageRow) -> some View {
        switch row {
        case let .day(_, title):
            Text(title)
                .font(.caption.bold())
                .foregroundStyle(Theme.colors.secondaryText)
                .padding(.vertical, Theme.spacing.md)
        case let .message(item, start, _):
            if item.isTyping {
                Text("typing…").foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
            } else {
                MacMessageBubble(item: item, openThread: openThread)
                    .padding(.top, start ? Theme.spacing.sm : 0)
                    .onAppear { store.didShowMessage(item.renderID) }
            }
        }
    }

    private func openThread(_ item: MessageItem) {
        let root = store.threadRoot(for: item.id)
        let id = store.message(withID: root)?.id ?? item.id
        store.threadRootID = id
        Task {
            await store.loadThread(item.id)
            guard store.threadRootID == id else { return }
            store.threadRootID = store.threadRoot(for: item.id)
        }
    }

    private func updateThread() {
        guard let id = store.threadRootID else { threadRows = []; return }
        let items = store.rows.compactMap { row -> MessageItem? in
            guard case let .message(item, _, _) = row, item.threadID == id, !item.isTyping else { return nil }
            return item
        }
        threadRows = MessageGrouping.rows(from: items)
    }

    private func scrollToLatest() {
        guard let last = rows.last else { return }
        position.scrollTo(id: last.id, anchor: .bottom)
    }

    private func scrollToEnd() {
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.235)) {
            scrollToLatest()
        }
    }
}
