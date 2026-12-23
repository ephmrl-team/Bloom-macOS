import BloomCore
import SwiftUI

struct MacLinkPreview: View {
    let preview: LinkPreview
    @Environment(BloomManager.self) private var manager
    @State private var image: CachedImage?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacing.sm) {
            if let url = URL(string: preview.url), let scheme = url.scheme?.lowercased(),
               ["http", "https"].contains(scheme), let host = url.host, !host.isEmpty
            {
                Link(destination: url) {
                    Text(verbatim: host).underline().lineLimit(1)
                }
                .buttonStyle(.plain)
            }
            if let image {
                Image(cached: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: Theme.Mac.preview)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.radius.sm))
            }
        }
        .padding(Theme.spacing.md)
        .task(id: preview.image?.id) {
            image = nil
            guard let attachment = preview.image else { return }
            let loaded = await ChatLinkPreviewImageLoader.image(for: attachment) { attachment in
                await ChatLinkPreviewImageLoader.load(attachment: attachment, manager: manager)
            }
            if !Task.isCancelled { image = loaded }
        }
    }
}
