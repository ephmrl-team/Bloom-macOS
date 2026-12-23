import SwiftUI

extension View {
    @ViewBuilder
    func bloomGlassButton(prominent: Bool = false) -> some View {
        if #available(macOS 26, *), ClearGlassSetting.supportsGlass {
            if prominent {
                buttonStyle(.glassProminent)
            } else {
                buttonStyle(.glass)
            }
        } else {
            buttonStyle(MaterialButtonStyle(prominent: prominent))
        }
    }

    /// Keep a custom label's exact bounds, including the circular send button and wide sign-in controls.
    @ViewBuilder
    func bloomGlass(
        clear: Bool = false,
        tint: Color? = nil,
        interactive: Bool = false,
        in shape: some Shape = Capsule()
    ) -> some View {
        if #available(macOS 26, *), ClearGlassSetting.supportsGlass {
            let glass = clear ? Glass.clear : Glass.regular
            glassEffect(glass.interactive(interactive).tint(tint), in: shape)
        } else {
            materialBackground(in: shape, tint: tint)
        }
    }

    @ViewBuilder
    func bloomGlassID(_ id: String, in namespace: Namespace.ID) -> some View {
        if #available(macOS 26, *), ClearGlassSetting.supportsGlass {
            glassEffectID(id, in: namespace)
        } else {
            self
        }
    }

    @ViewBuilder
    func bloomScrollEdges() -> some View {
        if #available(macOS 26, *) {
            scrollEdgeEffectHidden(true, for: .all)
        } else {
            self
        }
    }

    fileprivate func materialBackground(in shape: some Shape, tint: Color?) -> some View {
        background {
            shape.fill(.regularMaterial)
                .overlay(shape.fill(tint ?? .clear).opacity(0.82))
                .overlay(shape.stroke(Theme.colors.indicator, lineWidth: Theme.borderWidth.md))
                .shadow(color: Theme.colors.shadow, radius: Theme.spacing.xs, y: Theme.spacing.xxs)
                .allowsHitTesting(false)
        }
    }
}

struct BloomGlassGroup<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: () -> Content

    var body: some View {
        if #available(macOS 26, *), ClearGlassSetting.supportsGlass {
            GlassEffectContainer(spacing: spacing, content: content)
        } else {
            content()
        }
    }
}

private struct MaterialButtonStyle: ButtonStyle {
    let prominent: Bool
    @Environment(\.isEnabled) private var enabled
    @AppStorage(AppAccent.storageKey) private var accentRaw = AppAccent.blue.rawValue

    private var accent: AppAccent { AppAccent(rawValue: accentRaw) ?? .blue }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(foreground(role: configuration.role))
            .padding(.horizontal, Theme.spacing.lg)
            .frame(minHeight: Theme.buttonSize)
            .contentShape(Capsule())
            .materialBackground(in: Capsule(), tint: prominent ? accent.color : nil)
            .opacity(enabled ? (configuration.isPressed ? 0.65 : 1) : 0.45)
    }

    private func foreground(role: ButtonRole?) -> Color {
        if role == .destructive { return Theme.colors.red }
        return prominent ? accent.contentColor : Theme.colors.text
    }
}
