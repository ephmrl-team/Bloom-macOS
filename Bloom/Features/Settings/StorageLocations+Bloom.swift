import BloomCore
import Foundation

extension StorageLocations {
    /// Never traverse or clear the user's Documents, Library or shared temporary directory on a Mac.
    static var bloomApp: Self {
        let base = Self.standard()
        let identifier = Bundle.main.bundleIdentifier ?? "pw.ephmrl.bloom"
        return Self(
            chats: base.chats,
            documents: base.media?.deletingLastPathComponent().appending(component: "Documents"),
            media: base.media,
            cache: base.cache?.appending(component: "BloomExports"),
            caches: base.caches?.appending(component: identifier),
            httpStorages: base.httpStorages?.appending(component: identifier),
            volume: base.volume
        )
    }
}
