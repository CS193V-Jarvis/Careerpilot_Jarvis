import Foundation

// Events you've registered for (issue #163). The app can't see a registration on Stanford's site, so
// you tick "I registered" on the event's page after signing up there. Registered events show a ✓ on
// Discover, and two that overlap say so on both, like Navigate does for classes.
//
// Saved with the rest of your data (CareerStore+Saving.swift), with the event's title and times, so
// an overlap can be named even when the other event isn't in today's list.

struct RegisteredEvent: Codable, Equatable, Identifiable {
    /// The Stanford event id (CampusEvent.id).
    let id: Int
    let title: String
    let start: Date
    let end: Date?
    let allDay: Bool

    init(_ event: CampusEvent) {
        id = event.id
        title = event.title
        start = event.start
        end = event.end
        allDay = event.allDay
    }

    /// When it's on. With no end time, an hour; all-day events don't count for overlaps (an
    /// exhibition open all day doesn't clash with a talk).
    var interval: DateInterval? {
        guard !allDay else { return nil }
        let finish = end.flatMap { $0 > start ? $0 : nil } ?? start.addingTimeInterval(60 * 60)
        return DateInterval(start: start, end: finish)
    }

    /// "4:00 – 5:30 PM"
    var timeText: String {
        guard let interval else { return "All day" }
        return "\(interval.start.formatted(date: .omitted, time: .shortened)) – "
            + interval.end.formatted(date: .omitted, time: .shortened)
    }
}

extension CareerStore {
    func isRegistered(_ event: CampusEvent) -> Bool {
        registeredEvents.contains { $0.id == event.id }
    }

    func toggleRegistered(_ event: CampusEvent) {
        if isRegistered(event) {
            registeredEvents.removeAll { $0.id == event.id }
        } else {
            registeredEvents.append(RegisteredEvent(event))
        }
        // Past events don't need remembering.
        let yesterday = Date.now.addingTimeInterval(-24 * 60 * 60)
        registeredEvents.removeAll { ($0.end ?? $0.start) < yesterday }
    }

    /// Registered events (other than this one) whose times overlap it. For an event you haven't
    /// registered for yet, these are the clashes you'd get by registering.
    func overlaps(with event: CampusEvent) -> [RegisteredEvent] {
        guard let mine = RegisteredEvent(event).interval else { return [] }
        return registeredEvents
            .filter { $0.id != event.id }
            .filter { other in
                guard let theirs = other.interval else { return false }
                // Back to back (one ends as the next starts) isn't an overlap.
                return mine.start < theirs.end && theirs.start < mine.end
            }
            .sorted { $0.start < $1.start }
    }
}
