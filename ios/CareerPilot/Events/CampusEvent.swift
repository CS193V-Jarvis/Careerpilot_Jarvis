import Foundation

// Events from Stanford's public events calendar (events.stanford.edu, run on Localist).
// The calendar's API is free and needs no key: https://developer.localist.com/doc/api
// This file turns its answers into CampusEvent, and matches events to your interests.

struct CampusEvent: Identifiable, Hashable {
    enum Format: String {
        case inPerson = "In person", online = "Online", hybrid = "In person or online"
    }

    let id: Int
    let title: String
    /// The full description, as plain text.
    let details: String
    let url: URL?
    let photoURL: URL?
    let place: String
    let start: Date
    let end: Date?
    let allDay: Bool
    let isFree: Bool
    let format: Format
    /// Stanford's subjects, like "Medicine" or "Engineering/Technology".
    let subjects: [String]
    /// Stanford's event types, like "Workshop" or "Lecture/Presentation/Talk".
    let types: [String]
    let tags: [String]

    /// "Tue, Nov 18 · 4:00 PM", or "Tue, Nov 18 · All day".
    var whenText: String {
        let day = start.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        return allDay ? "\(day) · All day" : "\(day) · \(start.formatted(date: .omitted, time: .shortened))"
    }

    /// A friendlier name for the first event type, like "Talk" instead of "Lecture/Presentation/Talk".
    var kind: String? {
        guard let type = types.first(where: { $0 != "Other" }) else { return nil }
        return type.split(separator: "/").last.map { String($0) }
    }
}

/// An event plus what it matches, best match first.
struct MatchedEvent: Identifiable, Hashable {
    let event: CampusEvent
    let matches: [MatchTag]
    let score: Int
    var id: Int { event.id }
}

// MARK: - Loading

enum EventsAPI {
    /// Types that aren't events a student would go to.
    private static let skippedTypes: Set<String> = ["Academic Dates", "Student Billing Dates", "PhD Defense", "Support Space"]
    /// Events for these audiences only (Stanford lists staff-only and faculty-only events too).
    private static let studentAudiences: Set<String> = ["Everyone", "Students", "Students - Undergraduates",
                                                        "Students - Graduates", "General Public", "Alumni"]

    /// Keeps the last download for 15 minutes, so Home and Discover share it.
    private actor Cache {
        var events: [CampusEvent] = []
        var loadedAt = Date.distantPast
        func store(_ list: [CampusEvent]) { events = list; loadedAt = .now }
    }
    private static let cache = Cache()

    /// The next 3 weeks of events. Uses the last download if it's recent, unless `refresh` is true.
    static func upcoming(refresh: Bool = false) async throws -> [CampusEvent] {
        if !refresh {
            let (events, loadedAt) = await (cache.events, cache.loadedAt)
            if !events.isEmpty, Date.now.timeIntervalSince(loadedAt) < 15 * 60 { return events }
        }
        let events = try await download()
        await cache.store(events)
        return events
    }

    /// The next `days` days of events, up to `pages` × 100 of them.
    private static func download(days: Int = 21, pages: Int = 3) async throws -> [CampusEvent] {
        try await withThrowingTaskGroup(of: [CampusEvent].self) { group in
            for page in 1...pages {
                group.addTask { try await fetch(days: days, page: page) }
            }
            var all: [CampusEvent] = []
            for try await events in group { all += events }
            // Keep one of each: the same event can come back on two pages, and some events are
            // listed twice under the same title. Keep the earliest.
            var seen = Set<String>()
            return all.sorted { $0.start < $1.start }
                .filter { seen.insert($0.title.lowercased()).inserted }
        }
    }

    private static func fetch(days: Int, page: Int) async throws -> [CampusEvent] {
        var parts = URLComponents(string: "https://events.stanford.edu/api/2/events")!
        parts.queryItems = [
            URLQueryItem(name: "days", value: String(days)),
            URLQueryItem(name: "pp", value: "100"),
            URLQueryItem(name: "page", value: String(page)),
        ]
        let (data, response) = try await URLSession.shared.data(from: parts.url!)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let body = try decoder.decode(Body.self, from: data)
        return body.events.compactMap { makeEvent($0.event) }
    }

    private static func makeEvent(_ raw: Raw) -> CampusEvent? {
        let types = raw.filters?.eventTypes?.map(\.name) ?? []
        let audiences = raw.filters?.eventAudience?.map(\.name) ?? []
        guard types.allSatisfy({ !skippedTypes.contains($0) }),
              audiences.isEmpty || audiences.contains(where: { studentAudiences.contains($0) }) else { return nil }

        // The first time it happens from today on.
        let today = Calendar.current.startOfDay(for: .now)
        let dates = ISO8601DateFormatter()
        let instance = raw.eventInstances
            .map(\.eventInstance)
            .compactMap { instance -> (Instance, Date)? in
                guard let start = dates.date(from: instance.start) else { return nil }
                return (instance, start)
            }
            .filter { $0.1 >= today }
            .min { $0.1 < $1.1 }
        guard let found = instance else { return nil }
        let (first, start) = found

        let place = [raw.locationName, raw.roomNumber]
            .compactMap { $0?.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
            .joined(separator: ", ")
        let format: CampusEvent.Format = switch raw.experience {
        case "virtual": .online
        case "hybrid": .hybrid
        default: .inPerson
        }

        return CampusEvent(
            id: raw.id,
            title: raw.title.trimmingCharacters(in: .whitespacesAndNewlines),
            details: (raw.descriptionText ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
            url: raw.localistUrl.flatMap(URL.init(string:)),
            photoURL: raw.photoUrl.flatMap(URL.init(string:)),
            place: place.isEmpty ? (format == .online ? "Online" : "Location to be announced") : place,
            start: start,
            end: first.end.flatMap(dates.date(from:)),
            allDay: first.allDay ?? false,
            isFree: raw.free ?? false,
            format: format,
            subjects: raw.filters?.eventSubject?.map(\.name) ?? [],
            types: types,
            tags: (raw.tags ?? []) + (raw.keywords ?? [])
        )
    }

    // The parts of Localist's answer the app uses.
    private struct Body: Decodable { let events: [Wrapper] }
    private struct Wrapper: Decodable { let event: Raw }
    private struct Named: Decodable { let name: String }
    private struct Filters: Decodable {
        let eventSubject: [Named]?
        let eventTypes: [Named]?
        let eventAudience: [Named]?
    }
    private struct InstanceWrapper: Decodable { let eventInstance: Instance }
    private struct Instance: Decodable {
        let start: String
        let end: String?
        let allDay: Bool?
    }
    private struct Raw: Decodable {
        let id: Int
        let title: String
        let descriptionText: String?
        let localistUrl: String?
        let photoUrl: String?
        let locationName: String?
        let roomNumber: String?
        let free: Bool?
        let experience: String?
        let tags: [String]?
        let keywords: [String]?
        let filters: Filters?
        let eventInstances: [InstanceWrapper]
    }
}

// MARK: - Matching events to interests

enum EventMatcher {
    /// Keeps events that match your picks, scored so stronger matches rank higher:
    /// an area's word in the title or tags counts most, in the description less.
    /// An event that only matches a whole field's subject (like "Engineering/Technology")
    /// still shows, but ranks lower and is labeled with the field ("STEM").
    static func match(_ events: [CampusEvent], to picks: [InterestSector]) -> [MatchedEvent] {
        let fields = Set(picks.map(\.field))
        return events.compactMap { event in
            let titleText = (event.title + " " + event.tags.joined(separator: " ")).lowercased()
            let detailText = event.details.lowercased()
            let titleWords = words(in: titleText)
            let detailWords = words(in: detailText)

            var scored: [(MatchTag, Int)] = []
            for pick in picks {
                var score = 0
                for keyword in pick.keywords {
                    if has(keyword, words: titleWords, text: titleText) { score += 4 }
                    else if has(keyword, words: detailWords, text: detailText) { score += 1 }
                }
                if score > 0 {
                    if !Set(pick.field.eventSubjects).isDisjoint(with: event.subjects) { score += 1 }
                    scored.append((MatchTag(name: pick.name, color: pick.field.color), score))
                }
            }
            if scored.isEmpty {
                for field in InterestField.allCases where fields.contains(field)
                    && !Set(field.eventSubjects).isDisjoint(with: event.subjects) {
                    scored.append((MatchTag(name: field.name, color: field.color), 1))
                }
            }
            guard !scored.isEmpty else { return nil }
            scored.sort { $0.1 > $1.1 }
            return MatchedEvent(event: event, matches: scored.map(\.0), score: scored.map(\.1).reduce(0, +))
        }
    }

    /// One-word keywords match whole words only, so "art" doesn't match "start".
    private static func has(_ keyword: String, words: Set<String>, text: String) -> Bool {
        let key = keyword.lowercased()
        return key.contains(" ") ? text.contains(key) : words.contains(key)
    }

    private static func words(in text: String) -> Set<String> {
        Set(text.split { !$0.isLetter && !$0.isNumber }.map(String.init))
    }
}
