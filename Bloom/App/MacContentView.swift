import BloomCore
import SwiftUI

struct MacContentView: View {
    @State private var router = Router()
    @Environment(BloomManager.self) private var manager

    var body: some View {
        NavigationSplitView {
            MacChatList()
                .navigationSplitViewColumnWidth(
                    min: Theme.Mac.narrowSidebar,
                    ideal: Theme.Mac.sidebar,
                    max: Theme.Mac.wideSidebar
                )
        } detail: {
            NavigationStack(path: $router.path) {
                conversation
                    .navigationDestination(for: Route.self, destination: destination)
            }
        }
        .navigationSplitViewStyle(.balanced)
        .bloomSheets(router)
        .environment(router)
        .onChange(of: manager.hasLoadedChats, initial: true) { _, loaded in
            #if DEBUG
                guard loaded, AppMode.current == .mock, router.selectedChatID == nil else { return }
                let arguments = ProcessInfo.processInfo.arguments
                if arguments.contains("-OpenMockChat"), let chat = manager.conversations.first {
                    router.showConversation(chat.id)
                }
            #endif
        }
    }

    @ViewBuilder private var conversation: some View {
        if let id = router.selectedChatID {
            MacChatView(chatID: id).id(id)
        } else {
            VStack(spacing: Theme.spacing.lg) {
                Image("GiantLogo")
                    .resizable()
                    .frame(width: AvatarSize.xxl.dimension, height: AvatarSize.xxl.dimension)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.radius.lg))
                Text("Choose a conversation")
                    .font(.system(.title2, design: .rounded, weight: .semibold))
                Button("New message") { router.presentModal(.newMessage) }
                    .bloomGlassButton(prominent: true)
                    .controlSize(.large)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.colors.background)
        }
    }

    @ViewBuilder private func destination(_ route: Route) -> some View {
        switch route {
        case .chatList: conversation
        case let .chat(id): MacChatView(chatID: id)
        case let .profile(id): MacProfileView(userID: id, destination: .chat).macForm()
        case let .fingerprint(id): FingerprintVerifyView(userID: id).macForm()
        }
    }
}
