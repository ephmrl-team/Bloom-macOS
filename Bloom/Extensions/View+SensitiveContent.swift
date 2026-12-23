//
//  View+SensitiveContent.swift
//  Bloom
//

import SwiftUI

extension View {
    /// Cover the content when the app or the individual window becomes inactive.
    func hidesSensitiveContent() -> some View {
        modifier(HiddenSensitiveContentModifier())
    }
}

private struct HiddenSensitiveContentModifier: ViewModifier {
    @Environment(\.controlActiveState) private var activity
    @Environment(\.scenePhase) private var scenePhase

    private var isHidden: Bool { scenePhase != .active || activity == .inactive }

    func body(content: Content) -> some View {
        content
            .privacySensitive()
            .accessibilityHidden(isHidden)
            .overlay {
                if isHidden {
                    ZStack {
                        Theme.colors.background

                        Image(systemName: "lock.fill")
                            .font(.title)
                            .foregroundStyle(Theme.colors.secondaryText)
                    }
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                }
            }
    }
}
