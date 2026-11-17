import SwiftUI

// Discover: upcoming Stanford events that match your interests.
//
// Top to bottom:
//   1. Top picks (Apple Intelligence): 3 events chosen for you, with a reason each.
//   2. Filter chips: All, This week, Free, Online.
//   3. Every matching event, grouped by day, as simple cards. Tap one for its page.
//
// Events come from Stanford's public events calendar (see CampusEvent.swift).
// Matching uses your picks; the AI only helps choose and explain, so the feed works without it.

enum FeedFilter: String, CaseIterable, Identifiable {
    case all = "All", thisWeek = "This week", free = "Free", online = "Online"
    var id: String { rawValue }

    func includes(_ event: CampusEvent) -> Bool {
        switch self {
        case .all: return true
        case .thisWeek:
            let weekOut = Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now
            return event.start < weekOut
        case .free: return event.isFree
        case .online: return event.format != .inPerson
        }
    }
}

struct DiscoverView: View {
    private enum Phase: Equatable { case loading, loaded, failed }

    @Environment(CareerStore.self) private var store
    @State private var phase: Phase = .loading
    @State private var events: [CampusEvent] = []
    @State private var matched: [MatchedEvent] = []
    @State private var filter: FeedFilter = .all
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
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    editingInterests = true
                } label: {
                    Label("Edit interests", systemImage: "slider.horizontal.3")
                }
            }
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

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(FeedFilter.allCases) { option in
                    let count = matched.filter { option.includes($0.event) }.count
                    Button {
                        withAnimation { filter = option }
                    } label: {
                        Text("\(option.rawValue) \(count)")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 16)
                            .frame(minHeight: 44)
                            .background(filter == option ? Theme.ink : Theme.card, in: Capsule())
                            .foregroundStyle(filter == option ? Theme.background : Theme.ink)
                            .overlay(Capsule().stroke(Theme.border))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(filter == option ? .isSelected : [])
                }
            }
        }
        .scrollClipDisabled()
    }

    @ViewBuilder
    private var feed: some View {
        let shown = matched.filter { filter.includes($0.event) }
        if shown.isEmpty {
            message(title: "Nothing for “\(filter.rawValue)” right now",
                    detail: "Try another filter, or see everything that matches.",
                    button: "Show all") { withAnimation { filter = .all } }
        } else {
            ForEach(days(of: shown), id: \.day) { group in
                Text(dayTitle(group.day))
                    .font(.title3.bold())
                    .padding(.top, 4)
                ForEach(group.events) { match in
                    NavigationLink(value: match.id) {
                        EventCard(match: match)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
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
                detail: "You haven’t picked interests yet. Pick at least \(InterestCatalog.minimumPicks), and this page will show Stanford events that match them.",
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
        let candidates = matched
            .filter { $0.event.start < twoWeeks }
            .sorted { $0.score == $1.score ? $0.event.start < $1.event.start : $0.score > $1.score }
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
