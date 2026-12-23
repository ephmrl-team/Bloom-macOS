import SwiftUI

extension Theme {
    enum Mac {
        static let width: CGFloat = 1100
        static let height: CGFloat = 740
        static let minWidth: CGFloat = 820
        static let minHeight: CGFloat = 580
        static let sidebar: CGFloat = 320
        static let narrowSidebar: CGFloat = 265
        static let wideSidebar: CGFloat = 390
        static let sheet: CGFloat = 490
        static let sheetHeight: CGFloat = 540
        static let form: CGFloat = 580
        static let compactSignInHeight: CGFloat = 600
        static let welcome: CGFloat = 400
        static let icon: CGFloat = 28
        static let button = Theme.buttonSize
        static let avatar: CGFloat = 46
        static let badge: CGFloat = 20
        static let bubble: CGFloat = 510
        static let logo: CGFloat = 144
        static let preview: CGFloat = 164
        static let chatFont: CGFloat = 15
        static let title: CGFloat = 32
    }
}

struct MacIcon: View {
    let name: String
    var size = Theme.Mac.icon

    var body: some View {
        Image(name)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
    }
}

extension View {
    /// The unified toolbar supplies its own glass on macOS 26.
    @ViewBuilder
    func macToolbarButton() -> some View {
        if ClearGlassSetting.supportsGlass {
            self
        } else {
            buttonStyle(.plain)
                .padding(.horizontal, Theme.spacing.md)
                .frame(minHeight: Theme.Mac.button)
                .bloomGlass(interactive: true)
        }
    }

    func macForm() -> some View {
        frame(maxWidth: Theme.Mac.form)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.colors.settingsBackground)
    }
}
