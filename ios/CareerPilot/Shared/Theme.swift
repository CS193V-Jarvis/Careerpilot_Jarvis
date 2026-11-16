import SwiftUI

// Colors copied from the website's design tokens (the :root variables in jarvis-prototype.html).
// Each one has a light and a dark version, so the app follows the phone's appearance setting.
enum Theme {
    static let background = Color(light: 0xE9EBE5, dark: 0x0E1118)
    static let card = Color(light: 0xFFFFFF, dark: 0x1C2130)
    static let ink = Color(light: 0x1B2230, dark: 0xEEF0F4)
    static let ink2 = Color(light: 0x59606E, dark: 0xAAB0BD)
    static let line = Color(light: 0xDCDED8, dark: 0x2A3040)
    static let agent = Color(light: 0x3550E6, dark: 0x7D90FF)
    static let agentSoft = Color(light: 0xE6EAFD, dark: 0x252C4A)
    static let kept = Color(light: 0x23875A, dark: 0x4FC489)
    static let keptSoft = Color(light: 0xE1F2E9, dark: 0x183428)
    static let awake = Color(light: 0xB97D00, dark: 0xE8B63C)
    static let awakeSoft = Color(light: 0xFBF0D6, dark: 0x3A3018)
}

extension Color {
    /// A color that switches between two hex values for light and dark mode.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}

/// The white rounded box used for every card, like the website's `.card` class.
struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line))
    }
}

/// A small rounded "pill" button, like the website's `.chip` class.
struct ChipStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Theme.agentSoft, in: Capsule())
            .foregroundStyle(Theme.agent)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

extension View {
    func card() -> some View { modifier(CardStyle()) }
}
