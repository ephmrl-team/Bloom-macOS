import BloomCore
import SwiftUI

struct MacComposer: View {
    let onSend: () -> Void
    @Environment(MessagesStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.scenePhase) private var phase
    @AppStorage(ClearGlassSetting.storageKey) private var clearGlass = false
    @AppStorage(AppAccent.storageKey) private var accentRaw = AppAccent.blue.rawValue
    @State private var text = ""
    @State private var saver: DraftAutosaver?
    @FocusState private var focused: Bool
    @Namespace private var glass

    private var hasText: Bool { !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private var typing: Bool { focused && hasText && phase == .active }
    private var accent: AppAccent { AppAccent(rawValue: accentRaw) ?? .blue }

    var body: some View {
        VStack(spacing: Theme.spacing.sm) {
            if let reply = store.replyTarget { replyBar(reply) }
            if let message = router.copiedMessage { pasteBar(message) }
            BloomGlassGroup(spacing: Theme.spacing.md) {
                HStack(alignment: .bottom, spacing: Theme.spacing.md) {
                    input
                    sendButton
                }
            }
        }
        .padding(Theme.spacing.lg)
        .task(id: store.chatID) {
            focused = true
            let draft = DraftAutosaver(store: store)
            saver = draft
            let saved = await draft.load()
            if !Task.isCancelled, text.isEmpty { text = saved }
        }
        .task(id: typing) { await updateTyping() }
        .onChange(of: text) { _, content in saver?.contentChanged(content) }
        .onChange(of: store.replyTarget?.id) { _, id in if id != nil { focused = true } }
        .onChange(of: phase) { _, state in if state != .active { saver?.flush(text) } }
        .onDisappear { saver?.flush(text) }
    }

    private var input: some View {
        TextField("Type a message...", text: $text, axis: .vertical)
            .textFieldStyle(.plain)
            .font(.system(size: Theme.Mac.chatFont, design: .rounded))
            .lineLimit(1 ... 5)
            .focused($focused)
            .onKeyPress(.return, phases: .down) { press in
                guard press.modifiers.isEmpty else { return .ignored }
                send()
                return .handled
            }
            .onSubmit(send)
            .padding(.horizontal, Theme.spacing.lg)
            .padding(.vertical, Theme.spacing.sm)
            .frame(minHeight: Theme.Mac.button)
            .bloomGlass(clear: clearGlass, in: RoundedRectangle(cornerRadius: Theme.radius.composer))
            .bloomGlassID("messageInput", in: glass)
            .accessibilityIdentifier("chatMessageInput")
    }

    private var sendButton: some View {
        Button(action: send) {
            Image(systemName: "arrow.up")
                .font(.headline)
                .foregroundStyle(accent.contentColor)
                .frame(width: Theme.Mac.button, height: Theme.Mac.button)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .bloomGlass(tint: hasText ? accent.color : Theme.colors.gray, interactive: true, in: .circle)
        .bloomGlassID("sendButton", in: glass)
        .accessibilityLabel("Send message")
        .accessibilityIdentifier("chatSendButton")
        .disabled(!hasText)
    }

    private func replyBar(_ item: MessageItem) -> some View {
        HStack(spacing: Theme.spacing.md) {
            MacIcon(name: "arrowshape.turn.left", size: Theme.Mac.badge)
            Text(verbatim: item.content).lineLimit(1)
            Spacer()
            Button("Cancel", action: store.cancelReply)
                .bloomGlassButton()
        }
        .padding(.horizontal, Theme.spacing.md)
    }

    private func pasteBar(_ message: String) -> some View {
        HStack {
            Button("Paste copied message") {
                text += message
                router.copiedMessage = nil
                focused = true
            }
            Spacer()
            Button("Cancel") { router.copiedMessage = nil }
        }
        .bloomGlassButton()
    }

    private func updateTyping() async {
        guard typing else { return }
        defer { store.stopTyping() }
        while !Task.isCancelled {
            store.startTyping()
            try? await Task.sleep(for: .seconds(3))
        }
    }

    private func send() {
        guard hasText else { return }
        store.send(text)
        saver?.deleteImmediately()
        text = ""
        focused = true
        onSend()
    }
}
