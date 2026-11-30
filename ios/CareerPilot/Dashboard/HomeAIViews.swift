import SwiftUI

// Home's Apple Intelligence pieces (logic in AI/HomeAI.swift). Same rules as the rest of the app:
// labeled as AI, never blocking, and they step aside when Apple Intelligence isn't available.

// MARK: - Today's focus

enum TodayFocusState: Equatable {
    case loading
    case ready(DailyFocus)
    case failed(String)
}

/// Up to 3 things that matter today, each with a button that does it.
/// `embedded` puts it inside Home's Today card: a small "Focus" heading and no card of its own.
struct TodayFocusCard: View {
    let state: TodayFocusState
    /// The current possible actions; items whose action is already done drop out.
    let candidates: [FocusCandidate]
    let onAction: (FocusCandidate.Action) -> Void
    let onRefresh: () -> Void
    var embedded = false

    var body: some View {
        VStack(alignment: .leading, spacing: embedded ? 10 : 14) {
            HStack(alignment: embedded ? .center : .top) {
                if embedded {
                    HStack(spacing: 8) {
                        Text("Focus")
                            .font(.headline)
                        AILabel()
                    }
                } else {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Today’s focus")
                            .font(.title3.bold())
                        AILabel()
                    }
                }
                Spacer()
                if state != .loading {
                    Button(action: onRefresh) {
                        Image(systemName: "arrow.clockwise")
                            .font(.body.weight(.semibold))
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Refresh today’s focus")
                }
            }

            switch state {
            case .loading:
                VStack(alignment: .leading, spacing: 10) {
                    Text("Looking at your applications and plan…")
                        .foregroundStyle(Theme.ink2)
                    ForEach(0..<2, id: \.self) { _ in
                        Text("A focus item title\nWhy it matters today, briefly")
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(embedded ? Theme.agentSoft : Theme.card, in: RoundedRectangle(cornerRadius: 14))
                            .redacted(reason: .placeholder)
                    }
                }
                .accessibilityLabel("Loading today’s focus")

            case .ready(let focus):
                let live = focus.items.compactMap { item in
                    candidates.first { $0.id == item.candidateID }.map { FocusRow(item: item, candidate: $0) }
                }
                if live.isEmpty {
                    Label("You’re all caught up for today. Nice work.", systemImage: "checkmark.seal")
                        .foregroundStyle(Theme.kept)
                } else {
                    if !focus.summary.isEmpty {
                        Text(focus.summary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    ForEach(Array(live.enumerated()), id: \.element.id) { index, pair in
                        row(number: index + 1, item: pair.item, candidate: pair.candidate)
                    }
                    FeedbackBar(feature: .dailyFocus)
                        .id(focus.summary)
                }

            case .failed(let reason):
                Text("Couldn’t put today’s focus together. \(reason)")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(embedded ? 0 : 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(embedded ? Color.clear : Theme.agentSoft, in: RoundedRectangle(cornerRadius: 20))
    }

    private func row(number: Int, item: FocusItem, candidate: FocusCandidate) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(Theme.solid, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(item.title.isEmpty ? candidate.text : item.title)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                if !item.reason.isEmpty {
                    Text(item.reason)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button(Self.buttonTitle(candidate.action)) { onAction(candidate.action) }
                    .buttonStyle(ChipStyle())
                    .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        // Inside the Today card (which is already a card), rows get a soft tint instead.
        .background(embedded ? Theme.agentSoft : Theme.card, in: RoundedRectangle(cornerRadius: 14))
    }

    /// The button text for each kind of action (also used by Home's To do list).
    static func buttonTitle(_ action: FocusCandidate.Action) -> String {
        switch action {
        case .followUp: return "Draft follow-up"
        case .prepBrief: return "Open prep brief"
        case .coverLetter: return "Draft cover letter"
        case .practice: return "Practice now"
        }
    }
}

/// A focus item with the action it points to.
private struct FocusRow: Identifiable {
    let item: FocusItem
    let candidate: FocusCandidate
    var id: String { item.candidateID }
}

// MARK: - Suggest my top 3

/// The AI suggests tasks; you tick the ones you want and add them.
struct SuggestTasksSheet: View {
    let context: String
    let existing: [String]
    /// How many more tasks fit in today's top 3.
    let room: Int
    let onAdd: ([String]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var suggestions: [String] = []
    @State private var chosen: Set<String> = []
    @State private var failure: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if let failure {
                        Text("Couldn’t suggest tasks. \(failure)")
                            .foregroundStyle(Theme.ink2)
                    } else if suggestions.isEmpty {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Thinking about your day…")
                                .foregroundStyle(Theme.ink2)
                        }
                        .frame(minHeight: 44)
                    } else {
                        ForEach(suggestions, id: \.self) { task in
                            Button {
                                toggle(task)
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: chosen.contains(task) ? "checkmark.circle.fill" : "circle")
                                        .font(.title2)
                                        .foregroundStyle(chosen.contains(task) ? Theme.kept : Theme.ink2)
                                    Text(task)
                                        .foregroundStyle(Theme.ink)
                                }
                                .frame(minHeight: 44)
                            }
                            .accessibilityAddTraits(chosen.contains(task) ? .isSelected : [])
                        }
                    }
                } header: {
                    AILabel()
                } footer: {
                    if !suggestions.isEmpty {
                        Text(room == 1 ? "There’s room for 1 more task today." : "Pick up to \(room). Your top 3 holds three tasks.")
                    }
                }
                if !suggestions.isEmpty {
                    Section {
                        FeedbackBar(feature: .suggestTasks)
                    }
                }
            }
            .navigationTitle("Suggest my top 3")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(chosen.count > 1 ? "Add \(chosen.count)" : "Add") {
                        onAdd(suggestions.filter { chosen.contains($0) })
                        dismiss()
                    }
                    .disabled(chosen.isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .task { await load() }
    }

    private func toggle(_ task: String) {
        if chosen.contains(task) {
            chosen.remove(task)
        } else if chosen.count < room {
            chosen.insert(task)
        }
    }

    private func load() async {
        guard suggestions.isEmpty, failure == nil else { return }
        do {
            suggestions = try await CareerAI.suggestTasks(context: context, existing: existing)
            if suggestions.isEmpty { failure = "Try again in a moment." }
        } catch {
            failure = CareerAI.describe(error)
        }
    }
}

// MARK: - Worth going this week

enum WeekEventState: Equatable {
    case loading
    case ready(MatchedEvent, reason: String)
    case none
}

/// The single best Stanford event for you this week, so Home connects to Discover.
struct EventForYouCard: View {
    let state: WeekEventState
    let onSeeAll: () -> Void

    var body: some View {
        switch state {
        case .none:
            EmptyView()
        case .loading:
            VStack(alignment: .leading, spacing: 8) {
                AILabel(text: "Worth going this week")
                Text("An event title that fits you\nThu · 4:00 PM")
                    .font(.headline)
                    .redacted(reason: .placeholder)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        case .ready(let match, let reason):
            VStack(alignment: .leading, spacing: 10) {
                AILabel(text: "Worth going this week")
                NavigationLink {
                    EventDetailView(match: match)
                } label: {
                    HStack(alignment: .top, spacing: 14) {
                        DateBadge(date: match.event.start,
                                  color: Color(light: match.matches.first?.color ?? 0x3550E6,
                                               dark: match.matches.first?.color ?? 0x3550E6))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(match.event.title)
                                .font(.headline)
                                .multilineTextAlignment(.leading)
                                .lineLimit(3)
                            Text(match.event.whenText)
                                .font(.subheadline)
                                .foregroundStyle(Theme.ink2)
                            Text(reason)
                                .font(.subheadline)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.ink2)
                            .padding(.top, 8)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Button("See all events for you", action: onSeeAll)
                    .font(.subheadline.weight(.semibold))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
    }
}
