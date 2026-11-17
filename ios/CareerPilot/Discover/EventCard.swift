import SwiftUI

// One event in the Discover list. Shows only what you need to decide whether to tap:
// the date, title, time and place, and which of your interests it matches.

struct EventCard: View {
    let match: MatchedEvent

    private var event: CampusEvent { match.event }
    private var topColor: Color {
        let hex = match.matches.first?.color ?? 0x3550E6
        return Color(light: hex, dark: hex)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            DateBadge(date: event.start, color: topColor)

            VStack(alignment: .leading, spacing: 6) {
                if let kind = event.kind {
                    Text(kind.uppercased())
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.ink2)
                }
                Text(event.title)
                    .font(.headline)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                Label(event.allDay ? "All day" : event.start.formatted(date: .omitted, time: .shortened),
                      systemImage: "clock")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                Label(event.place, systemImage: event.format == .online ? "video" : "mappin.and.ellipse")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(1)
                tags
                    .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line))
        .contentShape(RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }

    private var tags: some View {
        FlowLayout(spacing: 6) {
            if let first = match.matches.first {
                Tag(text: first.name, color: Color(light: first.color, dark: first.color))
            }
            if event.isFree {
                Tag(text: "Free", color: Theme.kept)
            }
            if event.format != .inPerson {
                Tag(text: event.format == .online ? "Online" : "Online too", color: Theme.ink2)
            }
        }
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
