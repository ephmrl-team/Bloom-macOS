//
//  SettingsColoredIcon.swift
//  Bloom
//

import SwiftUI

/// Full-color settings badges ship as WebP resources because asset catalogs ignore WebP.
struct SettingsColoredIcon: View {
    nonisolated enum Kind: String {
        case keys = "settings.keys"
        case recovery = "settings.recovery"
        case appearance = "settings.appearance"
        case language = "settings.language"
        case storage = "settings.storage"
        case cloud = "settings.cloud"
        case server = "settings.server"
    }

    let kind: Kind

    @State private var image: CGImage?
    private static var cache: [Kind: CGImage] = [:]

    var body: some View {
        Group {
            if let image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .scaledToFit()
            } else {
                Color.clear
            }
        }
        .frame(width: SettingsLayout.badgeSize, height: SettingsLayout.badgeSize)
        .clipShape(RoundedRectangle(cornerRadius: SettingsLayout.badgeRadius, style: .continuous))
        .accessibilityHidden(true)
        .task(id: kind) {
            image = Self.cache[kind]
            guard image == nil, let decoded = await Self.load(kind), !Task.isCancelled else { return }
            Self.cache[kind] = decoded
            image = decoded
        }
    }

    @concurrent
    private static func load(_ kind: Kind) async -> CGImage? {
        guard let url = Bundle.main.url(forResource: kind.rawValue, withExtension: "webp"),
              let data = try? Data(contentsOf: url)
        else { return nil }
        return AvatarImageDecoder.decode(data, maxPixelSize: 96)
    }
}
