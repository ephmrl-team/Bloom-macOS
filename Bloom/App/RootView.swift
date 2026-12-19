//
//  RootView.swift
//  Bloom
//

import BloomCore
import SwiftUI

/// Minimal two-column shell: chat list sidebar and a chat detail placeholder.
struct RootView: View {
    @Environment(BloomManager.self) private var bloomManager
    @State private var selectedChatID: Int?

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            detail
        }
        .frame(minWidth: 720, minHeight: 480)
    }

    private var sidebar: some View {
        List(selection: $selectedChatID) {
            if bloomManager.conversations.isEmpty {
                Text("No chats here yet.")
                    .foregroundStyle(Theme.colors.secondaryText)
            } else {
                ForEach(bloomManager.conversations) { chat in
                    Text(title(for: chat))
                        .tag(chat.id)
                }
            }
        }
        .navigationTitle("Chats")
    }

    @ViewBuilder
    private var detail: some View {
        switch bloomManager.startup {
        case .starting:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            Text(bloomManager.startupError ?? "")
                .foregroundStyle(Theme.colors.secondaryText)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .ready:
            readyDetail
        }
    }

    @ViewBuilder
    private var readyDetail: some View {
        if let selectedChatID,
           let chat = bloomManager.conversations.first(where: { $0.id == selectedChatID })
        {
            VStack(spacing: Theme.spacing.sm) {
                Text(title(for: chat))
                    .font(.title2.weight(.semibold))
                Text("This chat has no messages yet.")
                    .foregroundStyle(Theme.colors.secondaryText)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Text("Chat")
                .foregroundStyle(Theme.colors.secondaryText)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func title(for chat: ChatResponse) -> String {
        chat.title ?? chat.recipient?.displayName ?? chat.recipient?.username ?? String(localized: "Chat")
    }
}
