//
//  ChatLinkPreviewImageLoader.swift
//  Bloom
//

import BloomCore
import CoreGraphics
import CryptoKit
import Foundation

/// Caches decoded link-preview images and deduplicates concurrent loads for the same attachment.
@MainActor
enum ChatLinkPreviewImageLoader {
    private static let maxCost = 32 * 1024 * 1024
    private nonisolated static let maxPixelSize = 768
    private static let cache: NSCache<NSString, CachedImage> = {
        let cache = NSCache<NSString, CachedImage>()
        cache.countLimit = 100
        cache.totalCostLimit = maxCost
        return cache
    }()

    private static var inFlight: [String: Task<CachedImage?, Never>] = [:]

    static func cached(_ id: String) -> CachedImage? {
        cache.object(forKey: id as NSString)
    }

    static func image(
        for attachment: MediaAttachment,
        loader: @escaping (MediaAttachment) async -> CachedImage?
    ) async -> CachedImage? {
        if let cached = cached(attachment.id) {
            return cached
        }
        if let task = inFlight[attachment.id] {
            return await task.value
        }
        let task = Task { await loader(attachment) }
        inFlight[attachment.id] = task
        let image = await task.value
        inFlight[attachment.id] = nil
        if let image {
            let cost = image.bytesPerRow * image.height
            cache.setObject(image, forKey: attachment.id as NSString, cost: cost)
        }
        return image
    }

    static func load(attachment: MediaAttachment, manager: BloomManager?) async -> CachedImage? {
        let url = diskURL(for: attachment.id)
        if let cached = await loadFromDisk(url: url) {
            return cached
        }
        guard let manager, let result = await manager.downloadMedia(attachment) else { return nil }
        let path = result.path
        let task: Task<CGImage?, Never> = Task.detached(priority: .userInitiated) {
            guard let data = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe),
                  let image = AvatarImageDecoder.decode(
                      data,
                      maxPixelSize: maxPixelSize
                  ) else { return nil }
            if let url, !FileManager.default.fileExists(atPath: url.path) {
                try? data.write(to: url, options: .atomic)
            }
            return image
        }
        guard let cgImage = await task.value else { return nil }
        return cachedImage(cgImage)
    }

    private static func loadFromDisk(url: URL?) async -> CachedImage? {
        guard let url else { return nil }
        let task: Task<CGImage?, Never> = Task.detached(priority: .userInitiated) {
            guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else { return nil }
            return AvatarImageDecoder.decode(data, maxPixelSize: maxPixelSize)
        }
        guard let cgImage = await task.value else { return nil }
        return cachedImage(cgImage)
    }

    private static func diskURL(for id: String) -> URL? {
        let caches = URL.bloomCaches
        let directory = caches.appendingPathComponent("LinkPreviews", isDirectory: true)
        if !FileManager.default.fileExists(atPath: directory.path) {
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        guard let data = id.data(using: .utf8) else { return nil }
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        return directory.appendingPathComponent(digest)
    }
}
