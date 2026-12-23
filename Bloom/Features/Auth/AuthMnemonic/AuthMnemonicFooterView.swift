//
//  AuthMnemonicFooterView.swift
//  Bloom
//
//  Created by Аскольд on 14.08.2026.
//

import SwiftUI

struct AuthMnemonicFooterView: View {
    let isEnabled: Bool
    let isLoading: Bool
    var title: LocalizedStringKey = "Continue"
    var compact = false
    let action: () -> Void

    @AppStorage(ClearGlassSetting.storageKey) private var clearGlass = false
    @AppStorage(AppAccent.storageKey) private var accentRaw = AppAccent.blue.rawValue
    @State private var isKeyboardVisible = false

    private var accent: AppAccent {
        AppAccent(rawValue: accentRaw) ?? .blue
    }

    var body: some View {
        VStack(spacing: 16) {
            Button(action: action) {
                HStack(spacing: 8) {
                    if isLoading {
                        ProgressView()
                            .tint(isEnabled ? accent.contentColor : .primary)
                    }
                    Text(title)
                }
                .font(.system(.headline, design: .rounded, weight: .semibold))
                .foregroundStyle(isEnabled ? accent.contentColor : .primary)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!isEnabled)
            .accessibilityIdentifier("continueButton")
            .bloomGlass(
                clear: clearGlass,
                tint: isEnabled ? Theme.colors.primary.opacity(0.85) : Color.clear,
                interactive: true
            )
        }
        .padding(.horizontal, isKeyboardVisible ? Theme.spacing.lg : 36)
        .padding(.top, compact ? Theme.spacing.sm : Theme.spacing.lg)
        .padding(.bottom, isKeyboardVisible || compact ? Theme.spacing.lg : 36)
        .animation(.smooth(duration: 0.235), value: isKeyboardVisible)
        .animation(.smooth(duration: 0.235), value: isEnabled)
        .background(
            LinearGradient(
                colors: [
                    Theme.colors.background.opacity(0.8),
                    Theme.colors.background.opacity(0.45),
                    Theme.colors.background.opacity(0),
                ],
                startPoint: .bottom,
                endPoint: .top
            )
            .frame(height: isKeyboardVisible ? 0 : nil)
        )
    }
}
