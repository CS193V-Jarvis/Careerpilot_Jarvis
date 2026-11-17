import SwiftUI

// "What are you interested in?": colorful tiles, like the first screen of a music app.
//
// Built so everything is easy to find:
// - Every area is on screen: a grid of tiles under each field (STEM, Business, Health & Medicine, …).
//   Nothing is hidden behind "Show all", and nothing scrolls sideways.
// - "Jump to" at the top lists the fields; tap one to go straight to it.
// - "Because you picked …" at the top updates the moment you pick something, with related areas
//   from any field.
// - Search finds an area by name or topic ("design", "law", "climate").
// - Your picks show as chips at the top; tap one to remove it.
// Pick at least InterestCatalog.minimumPicks to continue. Jobs and Discover are built from the picks.
// New accounts see it right after signing up; anyone can change it later from Jobs or Profile.

struct InterestsPicker: View {
    /// Areas already picked (when changing picks later).
    var initial: [String] = []
    /// The first time it opens full screen with no Cancel button.
    var isFirstTime = false
    var name = ""
    let onDone: ([String]) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Picked area ids, in the order they were picked.
    @State private var picked: [String] = []
    /// The last area picked, for "Because you picked …".
    @State private var lastPicked: String?
    @State private var search = ""
    @State private var loaded = false

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        header
                        if !search.trimmingCharacters(in: .whitespaces).isEmpty {
                            searchResults
                        } else {
                            jumpTo(proxy)
                            if !picked.isEmpty { pickedChips }
                            if !suggestions.isEmpty { suggestionsRow }
                            ForEach(InterestField.allCases) { field in
                                fieldRow(field)
                                    .id(field.id)
                            }
                        }
                    }
                    .padding(.vertical, 16)
                }
            }
            .background(Theme.background)
            .foregroundStyle(Theme.ink)
            .searchable(text: $search, prompt: "Search, like “design”, “law” or “climate”")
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

    // MARK: Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(isFirstTime && !name.isEmpty ? "Hi \(name). What are you interested in?" : "What are you interested in?")
                .font(.title.bold())
            Text("Pick at least \(InterestCatalog.minimumPicks). Your Jobs and Discover tabs are built from what you pick.")
                .foregroundStyle(Theme.ink2)
        }
        .padding(.horizontal, 16)
        .padding(.top, isFirstTime ? 16 : 0)
    }

    /// The fields as buttons that wrap onto more lines. Tap one to scroll to it.
    private func jumpTo(_ proxy: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Jump to")
                .font(.headline)
            FlowLayout(spacing: 8) {
                ForEach(InterestField.allCases) { field in
                    Button {
                        withAnimation { proxy.scrollTo(field.id, anchor: .top) }
                    } label: {
                        Label(field.name, systemImage: field.symbol)
                            .font(.subheadline)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Theme.card, in: Capsule())
                            .overlay(Capsule().strokeBorder(Theme.border))
                            .frame(minHeight: 44)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Scrolls to \(field.name)")
                }
            }
        }
        .padding(.horizontal, 16)
    }

    /// Your picks as chips. Tap one to remove it.
    private var pickedChips: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Your picks")
                .font(.headline)
            FlowLayout(spacing: 8) {
                ForEach(picked, id: \.self) { id in
                    if let sector = InterestCatalog.sector(id) {
                        Button {
                            toggle(sector)
                        } label: {
                            HStack(spacing: 4) {
                                Text(sector.name)
                                Image(systemName: "xmark")
                                    .font(.caption2.weight(.bold))
                            }
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .foregroundStyle(.white)
                            .background(tileColor(sector), in: Capsule())
                            .frame(minHeight: 44)
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Remove \(sector.name)")
                    }
                }
            }
        }
        .padding(.horizontal, 16)
    }

    /// Related areas, from the latest pick first. Updates as soon as you pick something.
    private var suggestions: [InterestSector] {
        var order = picked.reversed().map { $0 }
        if let lastPicked, let i = order.firstIndex(of: lastPicked) {
            order.remove(at: i)
            order.insert(lastPicked, at: 0)
        }
        var seen = Set(picked)
        var result: [InterestSector] = []
        for id in order {
            for related in InterestCatalog.sector(id)?.related ?? [] where !seen.contains(related) {
                seen.insert(related)
                if let sector = InterestCatalog.sector(related) { result.append(sector) }
            }
        }
        return Array(result.prefix(6))
    }

    private var suggestionsRow: some View {
        let title = lastPicked.flatMap { InterestCatalog.sector($0) }.map { "Because you picked \($0.name)" }
            ?? "Suggested for you"
        return VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: "sparkles")
                .font(.headline)
                .foregroundStyle(Theme.agent)
                .padding(.horizontal, 16)
                .animation(nil, value: title)
            tiles(suggestions)
        }
    }

    private func fieldRow(_ field: InterestField) -> some View {
        let sectors = InterestCatalog.sectors(in: field)
        let count = sectors.filter { picked.contains($0.id) }.count
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Label(field.name, systemImage: field.symbol)
                    .font(.title3.bold())
                Spacer()
                Text(count > 0 ? "\(count) picked" : "\(sectors.count) areas")
                    .font(.subheadline)
                    .foregroundStyle(count > 0 ? Theme.kept : Theme.ink2)
            }
            .padding(.horizontal, 16)
            tiles(sectors)
        }
    }

    private var searchResults: some View {
        let query = search.trimmingCharacters(in: .whitespaces)
        let found = InterestCatalog.sectors.filter { sector in
            sector.name.localizedCaseInsensitiveContains(query)
                || sector.field.name.localizedCaseInsensitiveContains(query)
                || sector.keywords.contains { $0.localizedCaseInsensitiveContains(query) }
        }
        return VStack(alignment: .leading, spacing: 12) {
            Text(found.isEmpty ? "No areas match “\(query)”. Try another word, like “health” or “art”."
                               : found.count == 1 ? "1 area" : "\(found.count) areas")
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
                .padding(.horizontal, 16)
            tiles(found)
        }
    }

    // MARK: Tiles

    /// A grid of tiles: three across on most iPhones, one across at the largest text sizes.
    private func tiles(_ sectors: [InterestSector]) -> some View {
        LazyVGrid(columns: gridColumns, spacing: 12) {
            ForEach(sectors) { tile($0) }
        }
        .padding(.horizontal, 16)
    }

    private var gridColumns: [GridItem] {
        typeSize.isAccessibilitySize
            ? [GridItem(.flexible())]
            : [GridItem(.adaptive(minimum: 104), spacing: 12)]
    }

    private func tile(_ sector: InterestSector) -> some View {
        InterestTile(sector: sector, color: tileColor(sector), selected: picked.contains(sector.id)) {
            toggle(sector)
        }
    }

    /// Colors by place in the field, so a tile keeps its color wherever it shows.
    private func tileColor(_ sector: InterestSector) -> Color {
        let all = InterestCatalog.sectors(in: sector.field)
        let index = all.firstIndex { $0.id == sector.id } ?? 0
        let palette = sector.field.tileColors
        let hex = palette[index % palette.count]
        return Color(light: hex, dark: hex)
    }

    // MARK: Bottom bar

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
                    // White would be too faint on the lighter dark-mode theme colors.
                    .foregroundStyle(Theme.onAccent)
            }
            .disabled(!ready)
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(.bar)
    }

    // MARK: Actions

    private func load() {
        guard !loaded else { return }
        loaded = true
        picked = initial.filter { InterestCatalog.sector($0) != nil }
        lastPicked = picked.last
    }

    private func toggle(_ sector: InterestSector) {
        withAnimation(.spring(duration: 0.3)) {
            if let index = picked.firstIndex(of: sector.id) {
                picked.remove(at: index)
                if lastPicked == sector.id { lastPicked = picked.last }
            } else {
                picked.append(sector.id)
                lastPicked = sector.id
            }
        }
    }
}

/// One tile: an icon and the area's name on a colored background, with a check when picked.
struct InterestTile: View {
    let sector: InterestSector
    let color: Color
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: sector.symbol)
                    .font(.title2)
                Spacer(minLength: 0)
                // Wraps as needed (no shrinking or cutting off), so it follows the Text Size setting.
                Text(sector.name)
                    .font(.subheadline.bold())
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
            // The tile darkens toward the corner instead of fading, so the page never shows through
            // and white text stays at 4.5:1 or more on every tile color.
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(color)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(LinearGradient(colors: [.clear, .black.opacity(0.18)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                    )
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
