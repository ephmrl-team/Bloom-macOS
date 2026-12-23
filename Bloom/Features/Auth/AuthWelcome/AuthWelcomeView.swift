import SwiftUI

struct AuthWelcomeView: View {
    @Binding var path: NavigationPath

    var body: some View {
        HStack(spacing: Theme.spacing.modal) {
            VStack(spacing: Theme.spacing.xxl) {
                Image("GiantLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: Theme.Mac.logo, height: Theme.Mac.logo)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.radius.xxl))
                    .shadow(color: Theme.colors.shadow, radius: Theme.spacing.lg, y: Theme.spacing.sm)
                Text(verbatim: "Bloom")
                    .font(.system(size: Theme.Mac.title, weight: .bold, design: .rounded))
                VStack(alignment: .leading, spacing: Theme.spacing.xl) {
                    ForEach(WelcomeFeature.all) { feature in
                        featureRow(feature)
                    }
                }
            }
            .frame(maxWidth: Theme.Mac.welcome)
            Divider().frame(maxHeight: Theme.Mac.welcome)
            VStack(spacing: Theme.spacing.lg) {
                Text("Welcome to Bloom!")
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                AuthWelcomeFooterView(appeared: true, path: $path)
            }
            .frame(maxWidth: Theme.Mac.welcome)
        }
        .padding(Theme.spacing.modal)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.colors.background)
    }

    private func featureRow(_ feature: WelcomeFeature) -> some View {
        HStack(spacing: Theme.spacing.md) {
            MacIcon(name: feature.icon)
                .foregroundStyle(feature.iconColor)
                .frame(width: Theme.Mac.button, height: Theme.Mac.button)
                .background(feature.gradient, in: RoundedRectangle(cornerRadius: Theme.radius.xs))
            VStack(alignment: .leading, spacing: Theme.spacing.xs) {
                Text(feature.title).font(.headline)
                Text(feature.subtitle).foregroundStyle(Theme.colors.secondaryText)
            }
        }
        .fontDesign(.rounded)
    }
}
