import SwiftUI

// "What are you interested in?": a grid of tiles, like the first screen of a music app.
// Tapping a tile picks it and opens related areas next to it. Pick at least
// InterestCatalog.minimumPicks to continue. The Jobs tab's "Picked for you" is built from the picks.
// New accounts see it right after signing up; anyone can change it later from Jobs or Profile.

struct InterestsPicker: View {
    /// Areas already picked (when changing picks later).
    var initial: [String] = []
    /// The first time it opens full screen with no Cancel button.
    var isFirstTime = false
    var name = ""
    let onDone: ([String]) -> Void

    @Environment(\.dismiss) private var dismiss
    /// Picked area ids, in the order they were picked (the feed follows this order).
    @State private var picked: [String] = []
    /// Area ids showing on screen: the starters, plus related areas opened by picks.
    @State private var shown: Set<String> = []
    /// Fields where "Show all" was tapped.
    @State private var showingAll: Set<InterestField> = []
    @State private var loaded = false

    private let columns = [GridItem(.adaptive(minimum: 104), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    ForEach(InterestField.allCases) { field in
                        fieldSection(field)
                    }
                }
                .padding(16)
            }
            .background(Theme.background)
            .foregroundStyle(Theme.ink)
            .safeAreaInset(edge: .bottom) { continueBar }
            .toolbar {
                if !isFirstTime {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                }
            }
            .onAppear(perform: load)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(isFirstTime && !name.isEmpty ? "Hi \(name). What are you interested in?" : "What are you interested in?")
                .font(.title.bold())
            Text("Pick at least \(InterestCatalog.minimumPicks). Tap one and we’ll show related areas. Your Jobs feed is built from what you pick.")
                .foregroundStyle(Theme.ink2)
        }
        .padding(.top, isFirstTime ? 24 : 0)
    }

    private func fieldSection(_ field: InterestField) -> some View {
        let all = InterestCatalog.sectors(in: field)
        let visible = showingAll.contains(field) ? all : all.filter { shown.contains($0.id) }
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(field.name, systemImage: field.symbol)
                    .font(.title3.bold())
                Spacer()
                if visible.count < all.count {
                    Button("Show all") { withAnimation { _ = showingAll.insert(field) } }
                        .font(.subheadline)
                }
            }
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(visible) { sector in
                    // Color by place in the full list, so colors don't shift as new tiles appear.
                    let colorIndex = all.firstIndex { $0.id == sector.id } ?? 0
                    InterestTile(sector: sector, colorIndex: colorIndex, selected: picked.contains(sector.id)) {
                        toggle(sector)
                    }
                    .transition(.scale(scale: 0.8).combined(with: .opacity))
                }
            }
        }
    }

    private var continueBar: some View {
        let count = picked.count
        let ready = count >= InterestCatalog.minimumPicks
        return VStack(spacing: 8) {
            Text(ready ? "\(count) picked. Pick more if you like."
                       : "\(count) of \(InterestCatalog.minimumPicks) picked")
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
                .monospacedDigit()
            Button {
                onDone(picked)
                if !isFirstTime { dismiss() }
            } label: {
                Text(isFirstTime ? "Continue" : "Save")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Theme.agent.opacity(ready ? 1 : 0.4), in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(.white)
            }
            .disabled(!ready)
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(.bar)
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        picked = initial.filter { InterestCatalog.sector($0) != nil }
        shown = InterestCatalog.starters
        for id in picked {
            shown.insert(id)
            shown.formUnion(InterestCatalog.sector(id)?.related ?? [])
        }
    }

    private func toggle(_ sector: InterestSector) {
        withAnimation(.spring(duration: 0.35)) {
            if let index = picked.firstIndex(of: sector.id) {
                picked.remove(at: index)
            } else {
                picked.append(sector.id)
                // Like "similar artists": open the areas related to this one.
                shown.formUnion(sector.related)
            }
        }
    }
}

/// One square tile: an icon and the area's name on a colored background, with a check when picked.
struct InterestTile: View {
    let sector: InterestSector
    let colorIndex: Int
    let selected: Bool
    let action: () -> Void

    /// Deep colors that keep white text readable in light and dark mode.
    private static let stemColors: [UInt32] = [0x3550E6, 0x0E7C86, 0x5B3FD1, 0x1F6FB2]
    private static let businessColors: [UInt32] = [0x23875A, 0xB4532A, 0x8A3FA0, 0x8A6200]

    private var color: Color {
        let palette = sector.field == .stem ? InterestTile.stemColors : InterestTile.businessColors
        let hex = palette[colorIndex % palette.count]
        return Color(light: hex, dark: hex)
    }

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: sector.symbol)
                    .font(.title2)
                Spacer(minLength: 0)
                Text(sector.name)
                    .font(.subheadline.bold())
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
                    .minimumScaleFactor(0.85)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
            .background(
                LinearGradient(colors: [color, color.opacity(0.75)], startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: 16)
            )
            .foregroundStyle(.white)
            .overlay(alignment: .topTrailing) {
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2)
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(color, .white)
                        .padding(8)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Theme.ink, lineWidth: selected ? 3 : 0)
            )
            .scaleEffect(selected ? 0.95 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(sector.name)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

#Preview {
    InterestsPicker(isFirstTime: true, name: "Alex") { _ in }
}
