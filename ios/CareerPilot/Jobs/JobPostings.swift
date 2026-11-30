import Foundation

// Real, open student roles from company careers pages, for "Open roles for you" on Jobs.
//
// The team's "jobs" Neon Function (server/jobs in this repo) does the collecting: every 2 hours
// it reads about 500 companies' careers pages (Greenhouse, Lever and Workday, including smaller
// companies found in the Simplify lists' links) and the Simplify / Pitt CSC internship and new grad
// lists on GitHub (thousands of roles, including Google and Apple), keeps the student roles (internships, new grad, co-ops and so on), labels each with the interest areas it
// matches, and saves them in the Jarvis-Dev database. The app asks it for the roles in your
// areas, so it loads one small list instead of 65 big ones. "Apply" opens the company's own posting.
//
// Adding a company: see server/jobs/src/boards.ts.

enum JobsConfig {
    /// The jobs function for this tier (AppEnvironment).
    static let baseURL = AppEnvironment.current.jobsBaseURL
}

struct JobPosting: Identifiable, Hashable {
    let id: String
    let company: String
    let title: String
    let location: String
    let url: URL
    let posted: Date?
    let matches: [MatchTag]
    /// A rough check made by the server, so you can hide roles abroad.
    let isInUS: Bool
    /// Where it is on the map (US places only; some roles list several cities).
    let places: [Coordinate]
    let isRemote: Bool
    let kind: RoleKind
    /// Terms like "Summer 2027", when the posting says.
    let terms: [String]
    /// Degrees it asks for ("bachelors", "masters", "phd", "mba"). Empty means it doesn't say.
    let degrees: [String]
    /// The last day to apply, when the company says (Greenhouse and Lever boards; see server/jobs).
    var applyBy: Date? = nil

    /// "Apply by Mar 1", or "Apply by today" / "tomorrow" when it's close.
    var applyByText: String? {
        guard let applyBy else { return nil }
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: .now),
                                                    to: Calendar.current.startOfDay(for: applyBy)).day ?? 0
        if days == 0 { return "Apply by today" }
        if days == 1 { return "Apply by tomorrow" }
        return "Apply by \(applyBy.formatted(.dateTime.month(.abbreviated).day()))"
    }

    /// "today", "yesterday", "3 days ago", or "Mar 2026" for older ones.
    static func ago(_ date: Date) -> String? {
        let days = Calendar.current.dateComponents([.day], from: date, to: .now).day ?? 0
        switch days {
        case ..<1: return "today"
        case 1: return "yesterday"
        case 2..<60: return "\(days) days ago"
        default: return date.formatted(.dateTime.month(.abbreviated).year())
        }
    }
}

enum JobsAPI {
    /// Keeps the last answer for 15 minutes (the server only refreshes every 2 hours anyway).
    private actor Cache {
        var key = ""
        var roles: [JobPosting] = []
        var loadedAt = Date.distantPast
        func store(_ list: [JobPosting], for key: String) { self.key = key; roles = list; loadedAt = .now }
    }
    private static let cache = Cache()

    /// When the jobs server last refreshed the roles, from its last answer (for "Updated 2 hours ago").
    static var lastUpdated: Date?

    /// Open student roles in the areas you picked, newest first.
    static func openRoles(for picks: [InterestSector], refresh: Bool = false) async throws -> [JobPosting] {
        guard !picks.isEmpty else { return [] }
        let key = picks.map(\.id).sorted().joined(separator: ",")
        if !refresh {
            let (cachedKey, roles, loadedAt) = await (cache.key, cache.roles, cache.loadedAt)
            if cachedKey == key, Date.now.timeIntervalSince(loadedAt) < 15 * 60 { return roles }
        }

        var parts = URLComponents(url: JobsConfig.baseURL.appending(path: "roles"), resolvingAgainstBaseURL: false)!
        parts.queryItems = [URLQueryItem(name: "areas", value: key)]
        var request = URLRequest(url: parts.url!)
        let token = try await AuthToken.current()
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 30

        let (data, response) = try await URLSession.shared.data(for: request)
        try checkStatus(response) // 429 if you've refreshed a lot (server/shared/rateLimit.ts)
        let body = try JSONDecoder().decode(Body.self, from: data)
        lastUpdated = body.updated.flatMap { Self.date(from: $0) }

        // Label each role with the areas you picked (the server sends every area it matches).
        var byID: [String: InterestSector] = [:]
        for pick in picks { byID[pick.id] = pick }
        let roles = body.roles.compactMap { role -> JobPosting? in
            guard let link = URL(string: role.url)?.safeWebLink else { return nil }
            let matches = role.areas.compactMap { byID[$0] }.map { MatchTag(name: $0.name, color: $0.field.color) }
            guard !matches.isEmpty else { return nil }
            let places = (role.places ?? []).compactMap { pair in
                pair.count == 2 ? Coordinate(latitude: pair[0], longitude: pair[1]) : nil
            }
            return JobPosting(id: role.id, company: role.company, title: role.title, location: role.location,
                              url: link, posted: role.posted.flatMap { Self.date(from: $0) }, matches: matches,
                              isInUS: role.inUS, places: places, isRemote: role.remote ?? false,
                              kind: RoleKind(rawValue: role.kind ?? "") ?? .other,
                              terms: role.terms ?? [], degrees: role.degrees ?? [],
                              applyBy: role.applyBy.flatMap { Self.date(from: $0) })
        }
        await cache.store(roles, for: key)
        return roles
    }

    /// The server sends dates like "2026-11-14T18:02:11.000Z".
    private static func date(from text: String) -> Date? {
        let withFraction = ISO8601DateFormatter()
        withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return withFraction.date(from: text) ?? ISO8601DateFormatter().date(from: text)
    }

    // The server's answer.
    private struct Body: Decodable {
        let roles: [Role]
        let updated: String?
    }
    private struct Role: Decodable {
        let id: String
        let company: String
        let title: String
        let location: String
        let url: String
        let posted: String?
        let areas: [String]
        let inUS: Bool
        let places: [[Double]]?
        let remote: Bool?
        let kind: String?
        let terms: [String]?
        let degrees: [String]?
        let applyBy: String?
    }
}

extension JobsAPI {
    private struct DescriptionBody: Decodable { let description: String }

    /// A crawled role's job description from our jobs server (server/jobs, GET /description), or nil
    /// if the server has none for it (it then comes from the careers site: JobPostImporter).
    static func description(postingID: String) async throws -> String? {
        var parts = URLComponents(url: JobsConfig.baseURL.appending(path: "description"), resolvingAgainstBaseURL: false)!
        parts.queryItems = [URLQueryItem(name: "id", value: postingID)]
        guard let url = parts.url else { return nil }
        var request = URLRequest(url: url)
        request.setValue("Bearer \(try await AuthToken.current())", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 15
        let (data, response) = try await URLSession.shared.data(for: request)
        try checkStatus(response)
        let text = try JSONDecoder().decode(DescriptionBody.self, from: data).description
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return text.count >= 200 ? String(text.prefix(Tailoring.maxJobText)) : nil
    }
}
