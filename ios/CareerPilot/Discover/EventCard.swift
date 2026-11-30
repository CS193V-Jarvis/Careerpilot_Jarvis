import SwiftUI

// One event in the Discover list. Shows only what you need to decide whether to tap:
// the title, time and place, and a quiet line with its type and the interest it matches.

struct EventCard: View {
    let match: MatchedEvent
    @Environment(CareerStore.self) private var store

    private var event: CampusEvent { match.event }

    var body: some View {
        // No date block: the day is already the heading above the cards (DiscoverView), and the big
        // colored blocks added clutter. Tags are a quiet gray line, not colored pills.
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.headline)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Label(timeAndPlace, systemImage: event.format == .online ? "video" : "clock")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(1)
                if !details.isEmpty {
                    Text(details)
                        .font(.caption)
                        .foregroundStyle(Theme.ink2)
                        .lineLimit(1)
                }
                // Registered, and any clash with another registered event (issue #163).
                if store.isRegistered(event) {
                    let clash = store.overlaps(with: event).first
                    Label(clash.map { "Registered · Overlaps with \($0.title)" } ?? "Registered",
                          systemImage: clash == nil ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(clash == nil ? Theme.agent : Theme.awake)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.ink2)
                .padding(.top, 4)
                .accessibilityHidden(true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))
        .contentShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }

    /// "4:00 PM · Huang Engineering Center"
    private var timeAndPlace: String {
        let time = event.allDay ? "All day" : event.start.formatted(date: .omitted, time: .shortened)
        return event.place.isEmpty ? time : "\(time) · \(event.place)"
    }

    /// "Talk · Product Management · Free · Online"
    private var details: String {
        var parts: [String] = []
        if let kind = event.kind { parts.append(kind) }
        if let first = match.matches.first { parts.append(first.name) }
        if event.isFree { parts.append("Free") }
        if event.format != .inPerson { parts.append(event.format == .online ? "Online" : "Online too") }
        return parts.joined(separator: " · ")
    }
}

/// A calendar-style block: "NOV" over "18".
struct DateBadge: View {
    let date: Date
    let color: Color

    var body: some View {
        VStack(spacing: 0) {
            Text(date.formatted(.dateTime.month(.abbreviated)).uppercased())
                .font(.caption.weight(.bold))
            Text(date.formatted(.dateTime.day()))
                .font(.title2.weight(.bold))
                .monospacedDigit()
        }
        .foregroundStyle(.white)
        .frame(width: 56, height: 60)
        .background(color, in: RoundedRectangle(cornerRadius: 12))
        .accessibilityHidden(true)
    }
}

/// A small outlined label, like "Public Health" or "Free".
struct Tag: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            // Normal text color on a tint, so it stays readable in dark mode too.
            .foregroundStyle(Theme.ink)
            .background(color.opacity(0.16), in: Capsule())
            .overlay(Capsule().strokeBorder(color.opacity(0.45)))
    }
}

/// Marks text written by the AI (Career Pilot's cloud AI or Apple Intelligence), so it's never
/// mistaken for the event's own words.
struct AILabel: View {
    var text = HermesAgent.sourceName

    var body: some View {
        Label(text, systemImage: "sparkles")
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.agent)
    }
}
