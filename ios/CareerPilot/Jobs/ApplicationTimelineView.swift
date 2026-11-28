import SwiftUI

// The timeline: every application's dates in one list, grouped by week (Monday to Sunday).
// Opened from the Jobs tab. Tap a step to edit that application's dates, rounds and offer.

struct ApplicationTimelineView: View {
    @Environment(CareerStore.self) private var store
    @State private var showEarlier = false
    /// The step tapped: opens its application, or the person for a follow-up.
    @State private var editing: TimelineItem?

    var body: some View {
        let all = store.timeline
        let thisWeek = Demo.today.weekStart
        let shown = showEarlier ? all : all.filter { $0.date >= thisWeek }
        let hidden = all.count - shown.count
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if all.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Nothing dated yet")
                            .font(.headline)
                        Text("Add a deadline, interview rounds or offer dates to a role on the Jobs tab, and they show up here, week by week.")
                            .foregroundStyle(Theme.ink2)
                    }
                    .card()
                } else {
                    if hidden > 0 || showEarlier {
                        Button(showEarlier ? "Hide earlier weeks" : "Show \(hidden) earlier") {
                            withAnimation { showEarlier.toggle() }
                        }
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                    }
                    if shown.isEmpty {
                        Text("Nothing coming up. Earlier steps are hidden.")
                            .foregroundStyle(Theme.ink2)
                            .card()
                    }
                    ForEach(weeks(of: shown), id: \.start) { week in
                        SectionTitle(title(week.start, thisWeek: thisWeek))
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(week.items) { item in
                                row(item)
                                if item.id != week.items.last?.id { Divider() }
                            }
                        }
                        .card()
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Timeline")
        .sheet(item: $editing) { item in
            NavigationStack {
                Group {
                    if let contactID = item.contactID {
                        ContactForm(contactID: contactID)
                    } else {
                        ApplicationDetailsForm(applicationID: item.applicationID)
                    }
                }
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { editing = nil }
                        }
                    }
            }
        }
    }

    private func row(_ item: TimelineItem) -> some View {
        Button {
            editing = item
        } label: {
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 0) {
                    Text(item.date.formatted(.dateTime.weekday(.abbreviated)))
                        .font(.caption.weight(.semibold))
                    Text(item.date.formatted(.dateTime.day()))
                        .font(.title3.bold())
                        .monospacedDigit()
                }
                .frame(width: 44)
                .foregroundStyle(item.done ? Theme.ink2 : Theme.ink)
                Image(systemName: symbol(item))
                    .foregroundStyle(item.done ? Theme.ink2 : color(item))
                    .frame(width: 24)
                    .padding(.top, 2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .fontWeight(.medium)
                        .strikethrough(item.done && item.kind != .applied)
                    Text(item.detail)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                .foregroundStyle(item.done ? Theme.ink2 : Theme.ink)
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(item.contactID == nil ? "Opens this application's dates" : "Opens this person")
    }

    private func symbol(_ item: TimelineItem) -> String {
        switch item.kind {
        case .deadline: return "flag"
        case .applied: return "paperplane"
        case .round: return "person.2"
        case .offerDecision: return "envelope.open"
        case .start: return "star"
        case .followUp: return "cup.and.saucer"
        }
    }

    private func color(_ item: TimelineItem) -> Color {
        switch item.kind {
        case .deadline, .offerDecision: return Theme.awake
        case .applied: return Theme.agent
        case .round: return Theme.agent
        case .start: return Theme.kept
        case .followUp: return Theme.awake
        }
    }

    private struct Week { let start: Date; let items: [TimelineItem] }

    private func weeks(of items: [TimelineItem]) -> [Week] {
        let grouped = Dictionary(grouping: items) { $0.date.weekStart }
        return grouped.keys.sorted().map { Week(start: $0, items: grouped[$0] ?? []) }
    }

    private func title(_ start: Date, thisWeek: Date) -> String {
        let weeks = Demo.days(from: thisWeek, to: start) / 7
        switch weeks {
        case 0: return "This week"
        case 1: return "Next week"
        case -1: return "Last week"
        default: return "Week of \(start.formatted(.dateTime.month(.abbreviated).day()))"
        }
    }
}
