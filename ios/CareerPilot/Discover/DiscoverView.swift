import SwiftUI

// Discover: upcoming Stanford events that match your interests.
//
// Top to bottom:
//   1. Top picks (Apple Intelligence): 3 events chosen for you, with a reason each.
//   2. Small All / Free / Online chips (Free and Online can both be on). Event type and interest are in
//      the menu at the top right.
//   3. A small calendar of the next 3 weeks, with dots on days that have events (EventCalendar).
//   4. Just the picked day's events, as simple cards: the first 5, then "Show more". Tap one for its page.
// Showing one day at a time keeps the page short; it used to list every event for 3 weeks (issue #162).
// Each day's events are ranked for you (best first, with a reason) by your interests, profile and what
// you open and save (PersonalRanking.swift, CareerMemory.swift). Events marked "Not for me" never show,
// and the Saved chip shows only the ones you bookmarked.
//
// Events come from Stanford's public events calendar (see CampusEvent.swift).
// Matching uses your picks; the AI only helps choose and explain, so the feed works without it.

/// Discover's filters. All / Free / Online are small chips above the calendar: Free and Online can be
/// on together (free online events), and All turns both off. Event type and interest are the advanced
/// ones, in the menu at the top right.
struct FeedFilters: Equatable {
    var freeOnly = false
    var onlineOnly = false
    /// Only bookmarked events. The view checks this one, since it depends on the student (`filtered`).
    var savedOnly = false
    /// An event type, like "Workshop" (CampusEvent.kind). nil is any type.
    var kind: String?
    /// One of your interests, like "Product Management" (a MatchTag name). nil is any.
    var interest: String?

    func includes(_ match: MatchedEvent) -> Bool {
        let event = match.event
        if freeOnly && !event.isFree { return false }
        if onlineOnly && event.format == .inPerson { return false }
        if let kind, event.kind != kind { return false }
        if let interest, !match.matches.contains(where: { $0.name == interest }) { return false }
        return true
    }

    /// How many advanced filters are on, for the menu's icon and the line under the chips.
    var advancedCount: Int { (kind == nil ? 0 : 1) + (interest == nil ? 0 : 1) }
}

struct DiscoverView: View {
    private enum Phase: Equatable { case loading, loaded, failed }

    @Environment(CareerStore.self) private var store
    @State private var phase: Phase = .loading
    @State private var events: [CampusEvent] = []
    @State private var matched: [MatchedEvent] = []
    @State private var filter = FeedFilters()
    /// The day picked on the calendar. Only its events show.
    @State private var selectedDay = Calendar.current.startOfDay(for: .now)
    /// "Show more" on the picked day. Goes back to the first 5 when the day or filters change.
    @State private var showingAllOfDay = false
    /// How many of a day's events show before "Show more".
    private let dayPreviewCount = 5
    /// nil when Apple Intelligence isn't available, so the card doesn't show at all.
    @State private var topPicks: TopPicksState?
    @State private var editingInterests = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 20) {
                if store.interests.isEmpty {
                    noInterests
                } else {
                    content
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Discover")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { advancedMenu }
        }
        .navigationDestination(for: Int.self) { id in
            if let match = matched.first(where: { $0.id == id }) {
                EventDetailView(match: match)
            }
        }
        .sheet(isPresented: $editingInterests) {
            InterestsPicker(initial: store.interests) { picks in
                store.interests = picks
            }
        }
        .refreshable { await loadEvents(refresh: true) }
        .task {
            CareerAI.prewarm()
            if events.isEmpty { await loadEvents() }
        }
        .onChange(of: store.interests) { rematch() }
        // When the day picked has nothing (new filter, new picks), move to the first day that does.
        .onChange(of: filter) { showingAllOfDay = false; pickDayWithEvents() }
        .onChange(of: matched) { pickDayWithEvents() }
        .onChange(of: selectedDay) { showingAllOfDay = false }
    }

    // MARK: Content

    @ViewBuilder
    private var content: some View {
        Text("Stanford events in the next 3 weeks that match your interests.")
            .foregroundStyle(Theme.ink2)
            .fixedSize(horizontal: false, vertical: true)

        switch phase {
        case .loading:
            loadingPlaceholder
        case .failed:
            message(title: "Couldn’t load events",
                    detail: "Check your internet connection and try again.",
                    button: "Try again") { Task { await loadEvents() } }
        case .loaded:
            if matched.isEmpty {
                message(title: "No events match yet",
                        detail: "Nothing on Stanford’s calendar in the next 3 weeks matches your picks. Try adding a few more interests.",
                        button: "Edit interests") { editingInterests = true }
            } else {
                if let topPicks {
                    TopPicksCard(state: topPicks, event: { id in matched.first { $0.id == id } }) {
                        Task { await loadTopPicks() }
                    }
                }
                filterChips
                feed
            }
        }
    }

    /// All / Free / Online as small chips. Free and Online each turn on and off, and can be on together;
    /// All is on when neither is, and tapping it turns them both off. The number is how many events
    /// that chip would show.
    /// Under them, a line naming any advanced filter that's on, so a filter is never hidden.
    private var filterChips: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                quickChip("All", selected: !filter.freeOnly && !filter.onlineOnly && !filter.savedOnly) { filters in
                    filters.freeOnly = false
                    filters.onlineOnly = false
                    filters.savedOnly = false
                }
                quickChip("Free", selected: filter.freeOnly) { $0.freeOnly.toggle() }
                quickChip("Online", selected: filter.onlineOnly) { $0.onlineOnly.toggle() }
                quickChip("Saved", selected: filter.savedOnly) { $0.savedOnly.toggle() }
                Spacer(minLength: 0)
            }
            if filter.advancedCount > 0 {
                HStack(spacing: 6) {
                    Label([filter.kind, filter.interest].compactMap { $0 }.joined(separator: " · "),
                          systemImage: "line.3.horizontal.decrease.circle")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                        .lineLimit(1)
                    Button("Clear") {
                        withAnimation { filter.kind = nil; filter.interest = nil }
                    }
                    .font(.footnote.weight(.semibold))
                    .frame(minHeight: 44)
                    .accessibilityLabel("Clear advanced filters")
                }
            }
        }
    }

    /// One chip. `change` is what tapping it does to the filters; the count is what you'd see after,
    /// or, for a chip that's already on, what you see now.
    private func quickChip(_ title: String, selected: Bool,
                           change: @escaping (inout FeedFilters) -> Void) -> some View {
        var after = filter
        if !selected { change(&after) }
        let count = filtered(after).count
        return Button {
            withAnimation { change(&filter) }
        } label: {
            Text("\(title) \(count)")
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
                .padding(.horizontal, 12)
                .frame(minHeight: 30)
                .background(selected ? Theme.agent : Theme.card, in: Capsule())
                .foregroundStyle(selected ? Theme.onAccent : Theme.ink)
                .overlay(Capsule().stroke(selected ? Color.clear : Theme.border))
                // Small to look at, but still an easy target.
                .padding(.vertical, 7)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), \(count) events")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// The menu at the top right: event type, interest, and Edit interests.
    private var advancedMenu: some View {
        let kinds = Array(Set(matched.compactMap(\.event.kind))).sorted()
        let interests = Array(Set(matched.flatMap { $0.matches.map(\.name) })).sorted()
        return Menu {
            Picker("Event type", selection: $filter.kind) {
                Text("Any type").tag(String?.none)
                ForEach(kinds, id: \.self) { Text($0).tag(Optional($0)) }
            }
            .pickerStyle(.menu)
            Picker("Interest", selection: $filter.interest) {
                Text("Any interest").tag(String?.none)
                ForEach(interests, id: \.self) { Text($0).tag(Optional($0)) }
            }
            .pickerStyle(.menu)
            if filter.advancedCount > 0 {
                Button("Clear filters", systemImage: "xmark.circle") {
                    filter.kind = nil
                    filter.interest = nil
                }
            }
            Divider()
            Button("Edit interests", systemImage: "heart.text.square") { editingInterests = true }
        } label: {
            Label("Filters and interests",
                  systemImage: filter.advancedCount > 0 ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
        }
        .accessibilityValue(filter.advancedCount > 0 ? "\(filter.advancedCount) on" : "")
    }

    private var ranking: PersonalRanking { PersonalRanking(store: store) }

    /// The events these filters show, best for you first. Events marked "Not for me" never show.
    private func filtered(_ filters: FeedFilters) -> [MatchedEvent] {
        ranking.ranked(matched) // drops hidden ones
            .filter { filters.includes($0) && (!filters.savedOnly || store.isSaved($0.id)) }
    }

    @ViewBuilder
    private var feed: some View {
        let shown = filtered(filter)
        if shown.isEmpty && filter.savedOnly {
            if savedElsewhere(shown).isEmpty {
                message(title: "No saved events yet",
                        detail: "Tap the bookmark on an event’s page to save it here.",
                        button: "Show all") { withAnimation { filter.savedOnly = false } }
            }
            savedNoLongerListed(shown)
        } else if shown.isEmpty {
            message(title: "No events match these filters",
                    detail: "Try All, or clear the filters in the menu at the top right.",
                    button: "Clear filters") { withAnimation { filter = FeedFilters() } }
        } else {
            let calendar = Calendar.current
            let groups = days(of: shown)
            let counts = Dictionary(uniqueKeysWithValues: groups.map { ($0.day, $0.events.count) })
            EventCalendar(first: today, last: lastDay, counts: counts, selected: $selectedDay)

            let dayEvents = groups.first { calendar.isDate($0.day, inSameDayAs: selectedDay) }?.events ?? []
            VStack(alignment: .leading, spacing: 2) {
                Text(dayTitle(selectedDay))
                    .font(.title3.bold())
                    .accessibilityAddTraits(.isHeader)
                Text(dayEvents.isEmpty ? "No events for you" : dayEvents.count == 1 ? "1 event" : "\(dayEvents.count) events")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(.top, 4)
            if dayEvents.isEmpty {
                if let next = groups.first(where: { $0.day > selectedDay }) {
                    Button("Next: \(dayTitle(next.day))") {
                        withAnimation { selectedDay = next.day }
                    }
                    .buttonStyle(.bordered)
                }
            } else {
                // A day's events stay in ranked order, so the best for you come first.
                let visible = showingAllOfDay ? dayEvents : Array(dayEvents.prefix(dayPreviewCount))
                let ranking = ranking
                ForEach(visible) { match in
                    VStack(alignment: .leading, spacing: 6) {
                        if let why = ranking.reason(match) {
                            Label(why, systemImage: "sparkles")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.agent)
                        }
                        NavigationLink(value: match.id) {
                            EventCard(match: match)
                        }
                        .buttonStyle(.plain)
                    }
                }
                if dayEvents.count > dayPreviewCount {
                    Button {
                        withAnimation { showingAllOfDay.toggle() }
                    } label: {
                        Label(showingAllOfDay ? "Show fewer" : "Show \(dayEvents.count - dayPreviewCount) more",
                              systemImage: showingAllOfDay ? "chevron.up" : "chevron.down")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                }
            }
            if filter.savedOnly { savedNoLongerListed(shown) }
        }
    }

    /// Saved events that aren't in the feed any more (past, or changed on Stanford's calendar).
    private func savedElsewhere(_ inFeed: [MatchedEvent]) -> [SavedEvent] {
        let listed = Set(inFeed.map(\.id))
        return store.memory.saved.filter { !listed.contains($0.id) }.sorted { $0.start > $1.start }
    }

    /// With Saved on: the saved events that have left the feed, so they're never lost.
    @ViewBuilder
    private func savedNoLongerListed(_ inFeed: [MatchedEvent]) -> some View {
        let others = savedElsewhere(inFeed)
        if !others.isEmpty {
            Text("No longer in your feed")
                .font(.title3.bold())
                .padding(.top, 4)
            ForEach(others) { saved in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(saved.title).fontWeight(.medium)
                        Text(saved.start.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                    Spacer()
                    if let url = saved.url?.safeWebLink {
                        Link(destination: url) { Image(systemName: "arrow.up.right.square") }
                            .accessibilityLabel("Open \(saved.title) on Stanford Events")
                    }
                    Button {
                        store.toggleSaved(saved, tags: [], kind: nil)
                    } label: {
                        Image(systemName: "bookmark.slash")
                    }
                    .accessibilityLabel("Remove \(saved.title) from saved")
                }
                .frame(minHeight: 44)
                .card()
            }
        }
    }

    private var today: Date { Calendar.current.startOfDay(for: .now) }

    /// The calendar runs 3 weeks from today, or to the last event if that's later.
    private var lastDay: Date {
        let calendar = Calendar.current
        let threeWeeks = calendar.date(byAdding: .day, value: 20, to: today) ?? today
        let lastEvent = matched.map { calendar.startOfDay(for: $0.event.start) }.max() ?? today
        return max(threeWeeks, lastEvent)
    }

    /// Keeps the picked day if it has events; otherwise the first day from today that does.
    private func pickDayWithEvents() {
        let shown = filtered(filter).filter { $0.event.start >= today }
        let days = Set(shown.map { Calendar.current.startOfDay(for: $0.event.start) })
        if days.contains(selectedDay) { return }
        if let first = days.min() { selectedDay = first }
    }

    // MARK: States

    private var loadingPlaceholder: some View {
        VStack(spacing: 14) {
            ForEach(0..<4, id: \.self) { _ in
                HStack(alignment: .top, spacing: 14) {
                    RoundedRectangle(cornerRadius: 12).fill(Theme.line).frame(width: 56, height: 60)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("An event title that is about this long")
                            .font(.headline)
                        Text("Tue 4:00 PM · A place on campus")
                            .font(.subheadline)
                    }
                    Spacer()
                }
                .padding(16)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                .redacted(reason: .placeholder)
            }
        }
        .accessibilityLabel("Loading events")
    }

    private func message(title: String, detail: String, button: String, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            Text(detail)
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
            Button(button, action: action)
                .buttonStyle(.bordered)
                .padding(.top, 4)
        }
        .card()
    }

    private var noInterests: some View {
        message(title: "Find events for you",
                detail: "You haven’t picked interests yet. Pick a few, and this page will show Stanford events that match them.",
                button: "Pick interests") { editingInterests = true }
            .padding(.top, 8)
    }

    // MARK: Grouping by day

    private struct DayGroup { let day: Date; let events: [MatchedEvent] }

    private func days(of list: [MatchedEvent]) -> [DayGroup] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: list) { calendar.startOfDay(for: $0.event.start) }
        return grouped.keys.sorted().map { DayGroup(day: $0, events: grouped[$0] ?? []) }
    }

    private func dayTitle(_ day: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) { return "Today" }
        if calendar.isDateInTomorrow(day) { return "Tomorrow" }
        return day.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
    }

    // MARK: Loading

    private func loadEvents(refresh: Bool = false) async {
        if events.isEmpty { phase = .loading }
        do {
            events = try await EventsAPI.upcoming(refresh: refresh)
            phase = .loaded
            rematch()
        } catch {
            if events.isEmpty { phase = .failed }
        }
    }

    private func rematch() {
        matched = EventMatcher.match(events, to: store.interestSectors)
        Task { await loadTopPicks() }
    }

    private func loadTopPicks() async {
        guard case .available = CareerAI.availability, !matched.isEmpty else {
            topPicks = nil
            return
        }
        topPicks = .loading
        // Best matches in the next two weeks are the candidates.
        let twoWeeks = Calendar.current.date(byAdding: .day, value: 14, to: .now) ?? .now
        // Ranked for this student (interests, profile, memory), without events marked "Not for me".
        let candidates = ranking.ranked(matched)
            .filter { $0.event.start < twoWeeks }
        do {
            let result = try await CareerAI.topPicks(from: candidates, interests: store.interestSectors.map(\.name))
            withAnimation { topPicks = result.picks.isEmpty ? .failed : .ready(result) }
        } catch {
            print("[TopPicks] \(CareerAI.describe(error)) | \(String(reflecting: error))")
            topPicks = .failed
        }
    }
}

/// What an event matched, as colored tags that wrap onto new lines.
struct MatchTags: View {
    let tags: [MatchTag]

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(tags, id: \.self) { tag in
                Tag(text: tag.name, color: Color(light: tag.color, dark: tag.color))
            }
        }
    }
}

#Preview {
    NavigationStack {
        DiscoverView()
    }
    .environment(CareerStore())
}
