import SwiftUI

typealias CachedImage = CGImage

nonisolated func cachedImage(_ image: CGImage) -> CachedImage {
    image
}

extension Image {
    init(cached image: CachedImage) {
        self.init(decorative: image, scale: 1)
    }
}

extension URL {
    nonisolated static var bloomCaches: URL {
        URL.cachesDirectory.appending(component: Bundle.main.bundleIdentifier ?? "pw.ephmrl.bloom")
    }
}
