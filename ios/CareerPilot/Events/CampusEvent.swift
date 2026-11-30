import Foundation

// Events from Stanford's public events calendar (events.stanford.edu, run on Localist).
// The calendar's API is free and needs no key: https://developer.localist.com/doc/api
// This file turns its answers into CampusEvent, and matches events to your interests.

/// Codable so the last good download can be kept on the phone for when Stanford's calendar is down.
struct CampusEvent: Identifiable, Hashable, Codable {
    enum Format: String, Codable {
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

    /// What Discover shows: the events, and a note when they're not the full, fresh list.
    struct Load {
        let events: [CampusEvent]
        /// Nil normally. Otherwise a line like "Stanford's calendar isn't responding, so these are the
        /// events from 2 hours ago."
        let note: String?
    }

    /// Why there are no events at all.
    enum LoadError: LocalizedError {
        case offline, stanfordDown
        var errorDescription: String? {
            switch self {
            case .offline: return "You’re offline. Connect to the internet and try again."
            case .stanfordDown: return "Stanford’s events calendar isn’t responding right now. That’s on Stanford’s side; try again in a little while."
            }
        }
    }

    /// Keeps the last download for 15 minutes, so Home and Discover share it.
    private actor Cache {
        var load = Load(events: [], note: nil)
        var loadedAt = Date.distantPast
        func store(_ value: Load) { load = value; loadedAt = .now }
    }
    private static let cache = Cache()

    /// The next 3 weeks of events. Uses the last download if it's recent, unless `refresh` is true.
    static func upcoming(refresh: Bool = false) async throws -> [CampusEvent] {
        try await load(refresh: refresh).events
    }

    /// The next 3 weeks of events, with a note when some or all of them aren't fresh.
    ///
    /// Stanford's calendar sometimes fails (errors or timeouts on some pages, or all of them). So each
    /// page is tried twice; if page 1 loads but a later page doesn't, it shows what it got; and if
    /// nothing loads, it shows the last good download kept on the phone (`saved`), saying how old it is.
    static func load(refresh: Bool = false) async throws -> Load {
        if !refresh {
            let (value, loadedAt) = await (cache.load, cache.loadedAt)
            if !value.events.isEmpty, Date.now.timeIntervalSince(loadedAt) < 15 * 60 { return value }
        }
        do {
            let (events, complete) = try await download()
            if complete { save(events) }
            let value = Load(events: events, note: complete ? nil
                : "Stanford’s calendar didn’t send every event, so some later ones may be missing. Pull down to try again.")
            await cache.store(value)
            return value
        } catch {
            let offlineCodes: [URLError.Code] = [.notConnectedToInternet, .networkConnectionLost, .dataNotAllowed]
            let offline = (error as? URLError).map { offlineCodes.contains($0.code) } ?? false
            if let last = saved(), !last.events.isEmpty {
                let age = last.savedAt.formatted(.relative(presentation: .named))
                return Load(events: last.events, note: offline
                    ? "You’re offline, so these are the events from \(age). Pull down to try again."
                    : "Stanford’s calendar isn’t responding, so these are the events from \(age). Pull down to try again.")
            }
            throw offline ? LoadError.offline : LoadError.stanfordDown
        }
    }

    /// Every event in the next `days` days, up to `maxPages` × 100 of them, and whether every page came.
    ///
    /// Stanford lists hundreds of events in 3 weeks, in date order, 100 per page. This used to get only
    /// the first 3 pages, which ran out in about the first week, so later weeks on Discover's calendar
    /// looked empty. Now it reads page 1, which says how many pages there are, then gets the rest at once.
    /// Page 1 has to load; a later page that fails twice is skipped.
    private static func download(days: Int = 21, maxPages: Int = 12) async throws -> ([CampusEvent], Bool) {
        let first = try await fetchTwice(days: days, page: 1)
        var all = first.events
        var complete = true
        let pages = min(first.pages, maxPages)
        if pages > 1 {
            await withTaskGroup(of: [CampusEvent]?.self) { group in
                for page in 2...pages {
                    group.addTask { try? await fetchTwice(days: days, page: page).events }
                }
                for await events in group {
                    if let events { all += events } else { complete = false }
                }
            }
        }
        // Keep one of each: the same event can come back on two pages, and some events are
        // listed twice under the same title. Keep the earliest.
        var seen = Set<String>()
        let unique = all.sorted { $0.start < $1.start }
            .filter { seen.insert($0.title.lowercased()).inserted }
        return (unique, complete)
    }

    /// One page, tried again a second later if it fails (Stanford's errors are often brief).
    private static func fetchTwice(days: Int, page: Int) async throws -> (events: [CampusEvent], pages: Int) {
        do {
            return try await fetch(days: days, page: page)
        } catch {
            try await Task.sleep(for: .seconds(1))
            return try await fetch(days: days, page: page)
        }
    }

    // MARK: The last good download, on the phone

    /// Public calendar data, so it's kept in Caches (iOS may clear it when space is low; that's fine).
    private static var savedFile: URL { URL.cachesDirectory.appending(path: "stanford-events.json") }

    private struct Saved: Codable {
        let savedAt: Date
        let events: [CampusEvent]
    }

    private static func save(_ events: [CampusEvent]) {
        guard let data = try? JSONEncoder().encode(Saved(savedAt: .now, events: events)) else { return }
        try? data.write(to: savedFile, options: .atomic)
    }

    /// The last good download, without events that are already over. Nothing if it's over a week old.
    private static func saved() -> (events: [CampusEvent], savedAt: Date)? {
        guard let data = try? Data(contentsOf: savedFile),
              let saved = try? JSONDecoder().decode(Saved.self, from: data),
              Date.now.timeIntervalSince(saved.savedAt) < 7 * 24 * 60 * 60 else { return nil }
        let today = Calendar.current.startOfDay(for: .now)
        return (saved.events.filter { ($0.end ?? $0.start) >= today }, saved.savedAt)
    }

    /// One page of events, and how many pages there are in all.
    private static func fetch(days: Int, page: Int) async throws -> (events: [CampusEvent], pages: Int) {
        var parts = URLComponents(string: "https://events.stanford.edu/api/2/events")!
        parts.queryItems = [
            URLQueryItem(name: "days", value: String(days)),
            URLQueryItem(name: "pp", value: "100"),
            URLQueryItem(name: "page", value: String(page)),
        ]
        var request = URLRequest(url: parts.url!)
        // Stanford's slow pages can hang; give up on one after 20 seconds and try again.
        request.timeoutInterval = 20
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let body = try decoder.decode(Body.self, from: data)
        return (body.events.compactMap { makeEvent($0.event) }, body.page?.total ?? 1)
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
    private struct Body: Decodable {
        let events: [Wrapper]
        /// "page": { "current": 1, "total": 8, … }
        let page: Page?
    }
    private struct Page: Decodable { let total: Int? }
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
    ///
    /// Notices aren't events to go to, so they're left out (issue #162): cancelled events always,
    /// and closures, holiday hours and deadlines unless one of your interests is in the title itself.
    static func match(_ events: [CampusEvent], to picks: [InterestSector]) -> [MatchedEvent] {
        let fields = Set(picks.map(\.field))
        return events.compactMap { event in
            if isCancelled(event.title) { return nil }
            let titleText = (event.title + " " + event.tags.joined(separator: " ")).lowercased()
            let detailText = event.details.lowercased()
            let titleWords = words(in: titleText)
            let detailWords = words(in: detailText)

            var scored: [(MatchTag, Int)] = []
            var inTitle = false
            for pick in picks {
                var score = 0
                for keyword in pick.keywords {
                    if has(keyword, words: titleWords, text: titleText) { score += 4; inTitle = true }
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
            if isNotice(event.title) && !inTitle { return nil }
            scored.sort { $0.1 > $1.1 }
            return MatchedEvent(event: event, matches: scored.map(\.0), score: scored.map(\.1).reduce(0, +))
        }
    }

    /// "CANCELLED: …", "Canceled – …", "POSTPONED: …"
    static func isCancelled(_ title: String) -> Bool {
        let start = title.trimmingCharacters(in: .whitespaces).lowercased()
        return ["cancelled", "canceled", "postponed"].contains { start.hasPrefix($0) }
    }

    /// Administrative notices rather than events: a gym closed for the holiday, library hours,
    /// a deadline. ("Office hours" and "closing reception" are real events, so they don't count.)
    static func isNotice(_ title: String) -> Bool {
        let text = title.lowercased()
        let titleWords = words(in: text)
        // Whole words, so "deadline" doesn't hide "Deadlines and Productivity" but "closed" does catch
        // "Gym closed". ("Maintenance" and "recess" were left out: "low-maintenance" and "recession"
        // show up in real talk titles.)
        let noticeWords: Set<String> = ["closed", "closure", "closures", "deadline", "outage"]
        let phrases = ["holiday hours", "reduced hours", "modified hours", "hours of operation", "building hours",
                       "library hours", "gym hours", "no classes", "holiday schedule", "university holiday",
                       "academic holiday"]
        return !noticeWords.isDisjoint(with: titleWords) || phrases.contains { text.contains($0) }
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
