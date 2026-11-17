import SwiftUI
import Observation

// The app's colors. Each has a light and a dark version, so the app follows the phone's appearance.
//
// Themes: people pick a color theme, a text style and Light / Dark / System on Profile → Appearance
// (AppearanceSettings below). Every `Theme.x` reads the current theme, and because AppearanceSettings
// is @Observable, screens redraw by themselves when the theme changes.
//
// Adding a theme: add a ThemePalette to `ThemePalette.all`. Keep text readable (WCAG 4.5:1):
// ink2 on background, agent on card and on agentSoft, white on `solid`, and Theme.onAccent on agent.

enum Theme {
    private static var colors: ThemeColors { ThemeColors.forID(AppearanceSettings.shared.themeID) }

    static var background: Color { colors.background }
    static var card: Color { colors.card }
    static var ink: Color { colors.ink }
    static var ink2: Color { colors.ink2 }
    static var line: Color { colors.line }
    /// The theme's main color, for links, buttons and highlights.
    static var agent: Color { colors.agent }
    static var agentSoft: Color { colors.agentSoft }
    /// A deep version of the main color that's the same in light and dark mode, for white text on it.
    static var solid: Color { colors.solid }
    /// Text on a filled `agent` background: white in light mode, near-black in dark mode, because the
    /// dark-mode main colors are light (white on them would be too faint). By Talia.
    static var onAccent: Color { colors.onAccent }

    // These stay the same in every theme: they mean "done" and "needs attention".
    // Light shades are dark enough to read as text on every theme's backgrounds (5:1 or more):
    // the earlier 0x23875A green and 0xB97D00 amber were only 3.6:1 and 2.8:1 on some.
    static let kept = Color(light: 0x1A6B45, dark: 0x4FC489)
    static let keptSoft = Color(light: 0xE1F2E9, dark: 0x183428)
    static let awake = Color(light: 0x825600, dark: 0xE8B63C)
    static let awakeSoft = Color(light: 0xFBF0D6, dark: 0x3A3018)
    /// Error text. iOS's system red is too light to read as text on white (about 3.6:1); this one
    /// is 4.5:1 or more on every theme's backgrounds (checked by `npm run contrast`).
    static let error = Color(light: 0xB3261E, dark: 0xFF8A80)

    /// The edge of things you type in or tap (text boxes, outlined chips, filter pills).
    /// WCAG 1.4.11 asks for 3:1 against what's around them (page, card and agentSoft, in every
    /// theme; checked by `npm run contrast`). Decorative edges (cards, bubbles) use `line`.
    static let border = Color(light: 0x7A7F8A, dark: 0x7C8496)
}

/// One color theme, as (light, dark) hex pairs.
struct ThemePalette: Identifiable {
    let id: String
    let name: String
    let background: (UInt32, UInt32)
    let card: (UInt32, UInt32)
    let line: (UInt32, UInt32)
    let agent: (UInt32, UInt32)
    let agentSoft: (UInt32, UInt32)
    let solid: UInt32
    var ink: (UInt32, UInt32) = (0x1B2230, 0xEEF0F4)
    var ink2: (UInt32, UInt32) = (0x59606E, 0xAAB0BD)

    static let all: [ThemePalette] = [
        ThemePalette(id: "classic", name: "Classic", background: (0xE9EBE5, 0x0E1118), card: (0xFFFFFF, 0x1C2130),
                     line: (0xDCDED8, 0x2A3040), agent: (0x3550E6, 0x7D90FF), agentSoft: (0xE6EAFD, 0x252C4A),
                     solid: 0x3550E6),
        ThemePalette(id: "ocean", name: "Ocean", background: (0xE4EEEF, 0x0B1517), card: (0xFFFFFF, 0x16232A),
                     line: (0xD3E0E2, 0x24363C), agent: (0x0D6C77, 0x5CC8D4), agentSoft: (0xDDF0F2, 0x18343A),
                     solid: 0x0D6C77),
        ThemePalette(id: "forest", name: "Forest", background: (0xE8EDE4, 0x0E140F), card: (0xFFFFFF, 0x1A231C),
                     line: (0xD6DDD0, 0x2A362C), agent: (0x2E6B3F, 0x7CCB8F), agentSoft: (0xE0EEE3, 0x1D3323),
                     solid: 0x2E6B3F),
        ThemePalette(id: "sunset", name: "Sunset", background: (0xF5ECE4, 0x16100C), card: (0xFFFDFB, 0x261C16),
                     line: (0xE6D9CD, 0x3A2C22), agent: (0xB0431A, 0xF59A6B), agentSoft: (0xFBE6DA, 0x3D2518),
                     solid: 0xB0431A),
        ThemePalette(id: "berry", name: "Berry", background: (0xF1EAF2, 0x130E16), card: (0xFFFFFF, 0x221A27),
                     line: (0xE1D6E4, 0x36293C), agent: (0x8A2E8C, 0xD78BE0), agentSoft: (0xF3E2F4, 0x351E3A),
                     solid: 0x8A2E8C),
        ThemePalette(id: "midnight", name: "Midnight", background: (0xE6E8F0, 0x05070F), card: (0xFFFFFF, 0x10152A),
                     line: (0xD5D9E6, 0x1F2742), agent: (0x3B3FC4, 0x9EA6FF), agentSoft: (0xE3E4FB, 0x1C2150),
                     solid: 0x3B3FC4),
    ]
}

/// A palette turned into SwiftUI colors, made once per theme.
struct ThemeColors {
    let background, card, ink, ink2, line, agent, agentSoft, solid, onAccent: Color

    init(_ p: ThemePalette) {
        background = Color(light: p.background.0, dark: p.background.1)
        card = Color(light: p.card.0, dark: p.card.1)
        ink = Color(light: p.ink.0, dark: p.ink.1)
        ink2 = Color(light: p.ink2.0, dark: p.ink2.1)
        line = Color(light: p.line.0, dark: p.line.1)
        agent = Color(light: p.agent.0, dark: p.agent.1)
        agentSoft = Color(light: p.agentSoft.0, dark: p.agentSoft.1)
        solid = Color(light: p.solid, dark: p.solid)
        onAccent = Color(light: 0xFFFFFF, dark: 0x0E1118)
    }

    private static let byID: [String: ThemeColors] = {
        var all: [String: ThemeColors] = [:]
        for palette in ThemePalette.all { all[palette.id] = ThemeColors(palette) }
        return all
    }()

    static func forID(_ id: String) -> ThemeColors {
        byID[id] ?? byID["classic"]!
    }
}

// MARK: - Appearance settings

/// The look as saved with an account (in CareerStore), so it follows the account to another phone.
struct SavedAppearance: Codable, Equatable {
    var theme: String
    var text: String
    var mode: String

    /// What this phone shows right now.
    static var current: SavedAppearance {
        let settings = AppearanceSettings.shared
        return SavedAppearance(theme: settings.themeID, text: settings.textStyle.rawValue, mode: settings.mode.rawValue)
    }

    /// Shows this look on the phone.
    func applyToPhone() {
        let settings = AppearanceSettings.shared
        if ThemePalette.all.contains(where: { $0.id == theme }), settings.themeID != theme { settings.themeID = theme }
        if let style = AppearanceSettings.TextStyle(rawValue: text), settings.textStyle != style { settings.textStyle = style }
        if let value = AppearanceSettings.Mode(rawValue: mode), settings.mode != value { settings.mode = value }
    }
}

/// The look people pick in Appearance. Saved on the phone (so the sign-in screen has it too) and with
/// the account (CareerStore.appearance), and read by every `Theme` color and by the app's root view.
@Observable
final class AppearanceSettings {
    static let shared = AppearanceSettings()

    enum TextStyle: String, CaseIterable, Identifiable {
        case standard, rounded, serif
        var id: String { rawValue }
        var name: String {
            switch self {
            case .standard: return "Standard"
            case .rounded: return "Rounded"
            case .serif: return "Serif"
            }
        }
        var design: Font.Design {
            switch self {
            case .standard: return .default
            case .rounded: return .rounded
            case .serif: return .serif
            }
        }
    }

    enum Mode: String, CaseIterable, Identifiable {
        case system, light, dark
        var id: String { rawValue }
        var name: String {
            switch self {
            case .system: return "System"
            case .light: return "Light"
            case .dark: return "Dark"
            }
        }
        var colorScheme: ColorScheme? {
            switch self {
            case .system: return nil
            case .light: return .light
            case .dark: return .dark
            }
        }
    }

    var themeID: String { didSet { UserDefaults.standard.set(themeID, forKey: "appearance.theme") } }
    var textStyle: TextStyle { didSet { UserDefaults.standard.set(textStyle.rawValue, forKey: "appearance.text") } }
    var mode: Mode { didSet { UserDefaults.standard.set(mode.rawValue, forKey: "appearance.mode") } }

    private init() {
        let defaults = UserDefaults.standard
        themeID = defaults.string(forKey: "appearance.theme") ?? "classic"
        textStyle = TextStyle(rawValue: defaults.string(forKey: "appearance.text") ?? "") ?? .standard
        mode = Mode(rawValue: defaults.string(forKey: "appearance.mode") ?? "") ?? .system
    }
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
