import BloomCore
import SwiftUI

enum MacMessageLinks {
    nonisolated static func text(_ content: String) -> AttributedString? {
        let spans = ChatTextParser.spans(for: content)
        guard !spans.isEmpty else { return nil }
        var result = AttributedString(content)
        for span in spans {
            guard let range = Range(span.range, in: content),
                  let indices = Range(range, in: result) else { continue }
            switch span.value {
            case let .link(url):
                result[indices].link = url
            case let .mention(username):
                result[indices].link = URL(string: "bloom://mention/\(username)")
            }
            result[indices].underlineStyle = .single
        }
        return result
    }

    static func open(_ url: URL, manager: BloomManager, router: Router) -> OpenURLAction.Result {
        if let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" {
            return .systemAction
        }
        guard url.scheme == "bloom", url.host == "mention" else { return .discarded }
        let chat = router.selectedChatID
        Task {
            guard let user = await manager.user(username: url.lastPathComponent),
                  user.id != manager.currentUser?.id,
                  router.selectedChatID == chat else { return }
            router.push(.profile(id: user.id))
        }
        return .handled
    }
}
