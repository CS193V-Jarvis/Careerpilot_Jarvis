import SwiftUI

// Appearance: pick a color theme, a text style and Light / Dark / System.
// It's on Profile (the Appearance card) and in the ⋯ menu at the top right of Home.
// Changes show right away everywhere. They're saved on the phone and with your account, so another
// phone you sign in on gets the same look (see AppearanceSettings and SavedAppearance in Shared/Theme.swift).

/// The Appearance screen, shown as a sheet.
struct AppearanceSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    AppearanceCard()
                    Text("Your look is saved with your account, so it follows you to any phone you sign in on.")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                .padding(16)
            }
            .background(Theme.background)
            .foregroundStyle(Theme.ink)
            .navigationTitle("Appearance")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
    }
}

struct AppearanceCard: View {
    @Bindable private var settings = AppearanceSettings.shared
    @Environment(CareerStore.self) private var store

    private let columns = [GridItem(.adaptive(minimum: 92), spacing: 12)]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Color theme")
                    .font(.headline)
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(ThemePalette.all) { palette in
                        ThemeSwatch(palette: palette, selected: settings.themeID == palette.id) {
                            withAnimation(.easeInOut(duration: 0.25)) { settings.themeID = palette.id }
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Text style")
                    .font(.headline)
                Picker("Text style", selection: $settings.textStyle) {
                    ForEach(AppearanceSettings.TextStyle.allCases) { style in
                        Text(style.name)
                            .fontDesign(style.design)
                            .tag(style)
                    }
                }
                .pickerStyle(.segmented)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Light or dark")
                    .font(.headline)
                Picker("Light or dark", selection: $settings.mode) {
                    ForEach(AppearanceSettings.Mode.allCases) { mode in
                        Text(mode.name).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                Text("System follows your iPhone’s setting.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        // Save the look with the account, so another phone signed in to it gets the same look.
        .onChange(of: SavedAppearance.current) { _, look in
            if store.appearance != look { store.appearance = look }
        }
    }
}

/// A small preview of a theme: its background, a card, and its main color.
private struct ThemeSwatch: View {
    let palette: ThemePalette
    let selected: Bool
    let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private func color(_ pair: (UInt32, UInt32)) -> Color {
        let hex = colorScheme == .dark ? pair.1 : pair.0
        return Color(light: hex, dark: hex)
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack(alignment: .bottomTrailing) {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(color(palette.background))
                    VStack(alignment: .leading, spacing: 4) {
                        Capsule().fill(color(palette.agent)).frame(width: 34, height: 8)
                        Capsule().fill(color(palette.line)).frame(width: 44, height: 6)
                        Capsule().fill(color(palette.line)).frame(width: 28, height: 6)
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .background(color(palette.card), in: RoundedRectangle(cornerRadius: 8))
                    .padding(8)
                    Circle()
                        .fill(color(palette.agent))
                        .frame(width: 18, height: 18)
                        .padding(4)
                }
                .frame(height: 64)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(selected ? Theme.agent : Theme.border, lineWidth: selected ? 3 : 1)
                )
                HStack(spacing: 4) {
                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Theme.agent)
                    }
                    Text(palette.name)
                        .font(.subheadline.weight(selected ? .semibold : .regular))
                        .foregroundStyle(Theme.ink)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(palette.name) theme")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
