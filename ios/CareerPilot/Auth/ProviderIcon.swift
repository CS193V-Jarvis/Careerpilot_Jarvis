import SwiftUI

/// A sign-in provider's icon: its official logo when its brand rules ask for one (Google's "G", from
/// Google's sign-in branding assets, #141), otherwise an SF Symbol. Sized with the text, so it grows
/// with larger text sizes.
struct ProviderIcon: View {
    let provider: SignInProvider
    @ScaledMetric(relativeTo: .body) private var size = 18

    var body: some View {
        if let logo = provider.logo {
            // Google asks for the "G" on a white background, also in dark mode.
            Image(logo)
                .resizable()
                .interpolation(.high)
                .frame(width: size, height: size)
                .padding(2)
                .background(.white, in: RoundedRectangle(cornerRadius: 4))
                .accessibilityHidden(true)
        } else {
            Image(systemName: provider.symbol)
        }
    }
}
