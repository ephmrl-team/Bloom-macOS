import SwiftUI

struct MacAccentPicker: View {
    @AppStorage(AppAccent.storageKey) private var selection = AppAccent.blue.rawValue

    var body: some View {
        HStack(spacing: Theme.spacing.sm) {
            ForEach(AppAccent.allCases) { accent in
                Button {
                    selection = accent.rawValue
                } label: {
                    Circle()
                        .fill(accent.color)
                        .frame(width: SettingsLayout.appearanceSwatchSize, height: SettingsLayout.appearanceSwatchSize)
                        .overlay {
                            if selection == accent.rawValue {
                                MacIcon(name: "checkmark", size: Theme.Mac.badge)
                                    .foregroundStyle(accent.contentColor)
                            }
                        }
                        .frame(width: Theme.Mac.button, height: Theme.Mac.button)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(accent.title)
                .accessibilityAddTraits(selection == accent.rawValue ? .isSelected : [])
            }
        }
        .padding(Theme.spacing.lg)
        .frame(maxWidth: .infinity)
        .background(Theme.colors.settingsCard)
    }
}
