import Foundation

// Real, open job postings from companies' own careers pages.
//
// Many companies run their careers page on Greenhouse or Lever, and both publish the open jobs
// as free, public JSON with no key:
//   Greenhouse: https://boards-api.greenhouse.io/v1/boards/{board}/jobs
//   Lever:      https://api.lever.co/v0/postings/{board}?mode=json
// The app downloads the boards that fit your interests, keeps the student roles (internships,
// new grad, co-ops and so on), and labels each with the areas it matches. "Apply" opens the
// company's own posting, so you always apply on their site.
//
// Adding a company: find its board name in its careers page link (boards.greenhouse.io/NAME or
// jobs.lever.co/NAME) and add it to `JobBoard.all` with the areas it hires for.

struct JobPosting: Identifiable, Hashable {
    let id: String
    let company: String
    let title: String
    let location: String
    let url: URL
    let posted: Date?
    let matches: [MatchTag]

    /// "Posted 3 days ago", or nil when the board doesn't say.
    var postedText: String? {
        guard let posted else { return nil }
        let days = Calendar.current.dateComponents([.day], from: posted, to: .now).day ?? 0
        switch days {
        case ..<1: return "Posted today"
        case 1: return "Posted yesterday"
        case 2..<60: return "Posted \(days) days ago"
        default: return "Posted \(posted.formatted(.dateTime.month(.abbreviated).year()))"
        }
    }

    /// A rough check for US locations, so you can hide roles abroad.
    var isInUS: Bool { USLocation.matches(location) }
}

/// A company's careers board, and the interest areas it hires for (first one = its main area).
struct JobBoard {
    enum Host { case greenhouse, lever }

    let company: String
    let host: Host
    let board: String
    let areas: [String]

    static let all: [JobBoard] = [
        // Aerospace, hardware and robotics
        JobBoard(company: "SpaceX", host: .greenhouse, board: "spacex", areas: ["aerospace", "mechanical", "electrical", "software", "materials"]),
        JobBoard(company: "Rocket Lab", host: .greenhouse, board: "rocketlab", areas: ["aerospace", "mechanical", "electrical", "operations"]),
        JobBoard(company: "Astranis", host: .greenhouse, board: "astranis", areas: ["aerospace", "electrical", "software"]),
        JobBoard(company: "Anduril", host: .greenhouse, board: "andurilindustries", areas: ["robotics", "aerospace", "software", "electrical", "mechanical"]),
        JobBoard(company: "Divergent", host: .greenhouse, board: "divergent", areas: ["mechanical", "materials", "aerospace"]),
        JobBoard(company: "Formlabs", host: .greenhouse, board: "formlabs", areas: ["mechanical", "materials", "chemical", "software"]),
        JobBoard(company: "Waymo", host: .greenhouse, board: "waymo", areas: ["robotics", "software", "data"]),
        JobBoard(company: "Zoox", host: .lever, board: "zoox", areas: ["robotics", "software", "mechanical", "electrical"]),
        JobBoard(company: "Samsara", host: .greenhouse, board: "samsara", areas: ["electrical", "software", "sales"]),
        JobBoard(company: "Verkada", host: .greenhouse, board: "verkada", areas: ["electrical", "software", "sales"]),
        // Health and biotech
        JobBoard(company: "Neuralink", host: .greenhouse, board: "neuralink", areas: ["biomedical", "robotics", "electrical", "software"]),
        JobBoard(company: "Ginkgo Bioworks", host: .greenhouse, board: "ginkgobioworks", areas: ["biomedical", "chemical"]),
        // Energy
        JobBoard(company: "Fervo Energy", host: .greenhouse, board: "fervoenergy", areas: ["energy", "civil", "mechanical"]),
        JobBoard(company: "Antora Energy", host: .greenhouse, board: "antora", areas: ["energy", "materials", "mechanical"]),
        JobBoard(company: "ChargePoint", host: .greenhouse, board: "chargepoint", areas: ["energy", "electrical", "software"]),
        // Software, data and security
        JobBoard(company: "Palantir", host: .lever, board: "palantir", areas: ["software", "data", "cybersecurity", "consulting"]),
        JobBoard(company: "Databricks", host: .greenhouse, board: "databricks", areas: ["data", "software", "sales"]),
        JobBoard(company: "Scale AI", host: .greenhouse, board: "scaleai", areas: ["data", "software", "operations"]),
        JobBoard(company: "Cloudflare", host: .greenhouse, board: "cloudflare", areas: ["cybersecurity", "software"]),
        JobBoard(company: "Rubrik", host: .greenhouse, board: "rubrik", areas: ["cybersecurity", "software", "sales"]),
        JobBoard(company: "MongoDB", host: .greenhouse, board: "mongodb", areas: ["software", "data", "sales"]),
        JobBoard(company: "Figma", host: .greenhouse, board: "figma", areas: ["software", "product", "marketing"]),
        JobBoard(company: "Pinterest", host: .greenhouse, board: "pinterest", areas: ["software", "data", "marketing", "product"]),
        JobBoard(company: "Airbnb", host: .greenhouse, board: "airbnb", areas: ["software", "product", "data"]),
        JobBoard(company: "Duolingo", host: .greenhouse, board: "duolingo", areas: ["software", "product", "marketing"]),
        JobBoard(company: "Lyft", host: .greenhouse, board: "lyft", areas: ["software", "data", "operations", "product"]),
        JobBoard(company: "DoorDash", host: .greenhouse, board: "doordashusa", areas: ["operations", "software", "analytics", "product"]),
        // Business, marketing and sales
        JobBoard(company: "HubSpot", host: .greenhouse, board: "hubspotjobs", areas: ["marketing", "sales", "software"]),
        JobBoard(company: "Klaviyo", host: .greenhouse, board: "klaviyo", areas: ["marketing", "sales", "software"]),
        JobBoard(company: "Toast", host: .greenhouse, board: "toast", areas: ["sales", "operations", "software"]),
        JobBoard(company: "Stripe", host: .greenhouse, board: "stripe", areas: ["software", "finance", "product", "operations", "sales"]),
        // Finance and trading
        JobBoard(company: "Coinbase", host: .greenhouse, board: "coinbase", areas: ["finance", "software", "cybersecurity"]),
        JobBoard(company: "Robinhood", host: .greenhouse, board: "robinhood", areas: ["finance", "software"]),
        JobBoard(company: "Affirm", host: .greenhouse, board: "affirm", areas: ["finance", "software", "analytics"]),
        JobBoard(company: "Point72", host: .greenhouse, board: "point72", areas: ["finance", "data", "analytics"]),
        JobBoard(company: "IMC Trading", host: .greenhouse, board: "imc", areas: ["finance", "software", "data"]),
        JobBoard(company: "Jump Trading", host: .greenhouse, board: "jumptrading", areas: ["finance", "software", "data"]),
        JobBoard(company: "Tower Research", host: .greenhouse, board: "towerresearchcapital", areas: ["finance", "software", "data"]),
        JobBoard(company: "Virtu Financial", host: .greenhouse, board: "virtu", areas: ["finance", "software"]),
    ]
}

// MARK: - Loading

enum JobsAPI {
    /// Keeps each board's student roles for 30 minutes.
    private actor Cache {
        var boards: [String: (postings: [RawPosting], loadedAt: Date)] = [:]
        func get(_ key: String) -> [RawPosting]? {
            guard let entry = boards[key], Date.now.timeIntervalSince(entry.loadedAt) < 30 * 60 else { return nil }
            return entry.postings
        }
        func store(_ postings: [RawPosting], for key: String) { boards[key] = (postings, .now) }
    }
    private static let cache = Cache()

    /// Student roles from the boards that fit your interests, newest first.
    /// A board that fails to load is skipped; this only throws when every board failed.
    static func openRoles(for picks: [InterestSector], refresh: Bool = false) async throws -> [JobPosting] {
        let pickedIDs = Set(picks.map(\.id))
        let boards = JobBoard.all.filter { !pickedIDs.isDisjoint(with: $0.areas) }
        guard !boards.isEmpty else { return [] }

        var loaded: [(JobBoard, [RawPosting])] = []
        var failures = 0
        await withTaskGroup(of: (JobBoard, [RawPosting]?).self) { group in
            for board in boards {
                group.addTask { (board, try? await postings(on: board, refresh: refresh)) }
            }
            for await (board, postings) in group {
                if let postings { loaded.append((board, postings)) } else { failures += 1 }
            }
        }
        if loaded.isEmpty && failures > 0 { throw URLError(.cannotConnectToHost) }

        var seen = Set<String>()
        return loaded
            .flatMap { pair in pair.1.compactMap { JobMatcher.match($0, on: pair.0, to: picks) } }
            // Some companies post the same role once per city; keep the first.
            .filter { seen.insert("\($0.company)|\($0.title.lowercased())").inserted }
            .sorted { ($0.posted ?? .distantPast) > ($1.posted ?? .distantPast) }
    }

    /// A board's student roles, from the cache when it's recent.
    private static func postings(on board: JobBoard, refresh: Bool) async throws -> [RawPosting] {
        let key = "\(board.host)-\(board.board)"
        if !refresh, let cached = await cache.get(key) { return cached }
        let all = try await download(board)
        let students = all.filter { StudentRole.matches($0.title) }
        await cache.store(students, for: key)
        return students
    }

    private static func download(_ board: JobBoard) async throws -> [RawPosting] {
        let address = switch board.host {
        case .greenhouse: "https://boards-api.greenhouse.io/v1/boards/\(board.board)/jobs"
        case .lever: "https://api.lever.co/v0/postings/\(board.board)?mode=json"
        }
        guard let url = URL(string: address) else { return [] }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }

        switch board.host {
        case .greenhouse:
            let body = try JSONDecoder().decode(GreenhouseBody.self, from: data)
            let dates = ISO8601DateFormatter()
            return body.jobs.compactMap { job in
                guard let link = URL(string: job.absolute_url) else { return nil }
                return RawPosting(id: "gh-\(job.id)", title: job.title.trimmed, location: job.location?.name?.trimmed ?? "",
                                  url: link, posted: (job.first_published ?? job.updated_at).flatMap(dates.date(from:)))
            }
        case .lever:
            let jobs = try JSONDecoder().decode([LeverJob].self, from: data)
            return jobs.compactMap { job in
                guard let link = URL(string: job.hostedUrl) else { return nil }
                return RawPosting(id: "lv-\(job.id)", title: job.text.trimmed, location: job.categories?.location?.trimmed ?? "",
                                  url: link, posted: job.createdAt.map { Date(timeIntervalSince1970: $0 / 1000) })
            }
        }
    }

    // The parts of each board's answer the app uses.
    private struct GreenhouseBody: Decodable { let jobs: [GreenhouseJob] }
    private struct GreenhouseJob: Decodable {
        struct Place: Decodable { let name: String? }
        let id: Int
        let title: String
        let absolute_url: String
        let location: Place?
        let first_published: String?
        let updated_at: String?
    }
    private struct LeverJob: Decodable {
        struct Categories: Decodable { let location: String? }
        let id: String
        let text: String
        let hostedUrl: String
        let categories: Categories?
        let createdAt: Double?
    }
}

/// A posting as it came from the board, before matching.
struct RawPosting: Sendable {
    let id: String
    let title: String
    let location: String
    let url: URL
    let posted: Date?
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

// MARK: - Which roles are for students

enum StudentRole {
    private static let studentWords = ["intern", "interns", "internship", "co-op", "coop", "apprentice", "apprenticeship",
                                       "fellow", "fellowship", "graduate", "grad", "university", "campus", "entry"]
    private static let studentPhrases = ["new grad", "early career", "entry level", "entry-level", "recent graduate"]
    /// Senior roles, and recruiter jobs that mention universities.
    private static let notStudentWords = ["senior", "sr", "staff", "principal", "director", "head", "lead",
                                          "recruiter", "recruiting", "recruitment"]

    static func matches(_ title: String) -> Bool {
        let text = title.lowercased()
        let found = JobMatcher.words(in: text)
        guard found.isDisjoint(with: notStudentWords) else { return false }
        return !found.isDisjoint(with: studentWords) || studentPhrases.contains { text.contains($0) }
    }
}

// MARK: - Matching roles to interests

enum JobMatcher {
    /// Labels a posting with the areas you picked that its title matches. When the title names no
    /// area but is clearly an engineering or science role ("Systems Engineering Intern" at SpaceX),
    /// it gets the company's main area. Postings that match none of your areas are left out.
    static func match(_ raw: RawPosting, on board: JobBoard, to picks: [InterestSector]) -> JobPosting? {
        let text = raw.title.lowercased()
        let found = Self.words(in: text)
        var hits = picks.filter { pick in
            (titleWords[pick.id] ?? pick.keywords).contains { has($0, words: found, text: text) }
        }
        if hits.isEmpty,
           let main = board.areas.first, let pick = picks.first(where: { $0.id == main }),
           !found.isDisjoint(with: ["engineer", "engineering", "technician", "scientist", "research", "researcher"]),
           // Not when the title points to an area you didn't pick, like "Supply Chain Engineer".
           !matchesAnyArea(text, found) {
            hits = [pick]
        }
        guard !hits.isEmpty else { return nil }
        return JobPosting(id: raw.id, company: board.company, title: raw.title, location: raw.location,
                          url: raw.url, posted: raw.posted,
                          matches: hits.map { MatchTag(name: $0.name, color: $0.field.color) })
    }

    private static func matchesAnyArea(_ text: String, _ found: Set<String>) -> Bool {
        titleWords.values.contains { list in list.contains { has($0, words: found, text: text) } }
    }

    /// Words in a job title that point to each area. Job titles use different words from event
    /// titles ("GNC", "Backend", "FP&A"), so these are separate from the event keywords.
    static let titleWords: [String: [String]] = [
        // STEM
        "aerospace": ["aerospace", "propulsion", "avionics", "gnc", "guidance", "flight", "spacecraft", "launch",
                      "satellite", "rocket", "starship", "starlink", "turbomachinery", "combustion", "fluid", "fluids"],
        "mechanical": ["mechanical", "manufacturing", "machining", "design engineer", "production engineer",
                       "fabrication", "welder", "welding", "quality engineer", "quality engineering"],
        "electrical": ["electrical", "hardware", "fpga", "rf", "antenna", "embedded", "asic", "firmware", "silicon",
                       "pcb", "pcba", "power electronics", "analog", "circuit"],
        "software": ["software", "swe", "backend", "frontend", "full stack", "fullstack", "ios", "android",
                     "developer", "infrastructure", "platform engineer", "web"],
        "data": ["data", "machine learning", "ml", "ai", "research scientist", "research engineer", "quantitative research"],
        "biomedical": ["biomedical", "bioengineering", "clinical", "medical", "biology", "biological", "neural",
                       "neuroscience", "bioinformatics", "biotech"],
        "civil": ["civil", "structural", "construction", "geotechnical", "drilling", "facilities"],
        "robotics": ["robotics", "robot", "autonomy", "autonomous", "controls", "perception", "motion planning", "simulation"],
        "chemical": ["chemical", "chemistry", "chemist", "process engineer", "battery", "electrochemistry"],
        "materials": ["materials", "metallurgy", "metallurgical", "composites", "polymer"],
        "cybersecurity": ["security", "cybersecurity", "offensive", "threat"],
        "energy": ["energy", "power systems", "grid", "battery", "geothermal", "thermal", "charging", "solar"],
        // Business
        "product": ["product manager", "product management", "apm", "product operations", "product designer"],
        "consulting": ["consultant", "consulting", "strategy", "deployment strategist", "forward deployed"],
        "finance": ["finance", "financial", "trading", "trader", "quant", "quantitative", "investment", "fp&a", "treasury"],
        "marketing": ["marketing", "brand", "growth", "content", "communications", "social media"],
        "operations": ["operations", "supply chain", "logistics", "procurement", "sourcing", "planning"],
        "startups": ["generalist", "chief of staff", "founder", "business operations", "bizops"],
        "vc": ["venture", "corporate development", "investments"],
        "accounting": ["accounting", "accountant", "audit", "tax"],
        "sales": ["sales", "account executive", "account manager", "business development", "partnerships",
                  "solutions engineer", "customer success"],
        "analytics": ["analyst", "analytics", "insights", "business intelligence"],
    ]

    /// One-word keywords match whole words only, so "ai" doesn't match "maintain".
    static func has(_ keyword: String, words: Set<String>, text: String) -> Bool {
        let key = keyword.lowercased()
        return key.contains(" ") || key.contains("&") ? text.contains(key) : words.contains(key)
    }

    static func words(in text: String) -> Set<String> {
        Set(text.split { !$0.isLetter && !$0.isNumber && $0 != "-" }.map(String.init)
            .flatMap { word in word.contains("-") ? [word] + word.split(separator: "-").map(String.init) : [word] })
    }
}

// MARK: - US locations

enum USLocation {
    private static let states: Set<String> = [
        "AL", "AK", "AZ", "AR", "CA", "CO", "CT", "DE", "FL", "GA", "HI", "ID", "IL", "IN", "IA", "KS", "KY", "LA",
        "ME", "MD", "MA", "MI", "MN", "MS", "MO", "MT", "NE", "NV", "NH", "NJ", "NM", "NY", "NC", "ND", "OH", "OK",
        "OR", "PA", "RI", "SC", "SD", "TN", "TX", "UT", "VT", "VA", "WA", "WV", "WI", "WY", "DC",
    ]
    private static let names = [
        "united states", "usa", "u.s.", "remote, us", "remote - us", "north america", "california", "new york",
        "texas", "washington", "massachusetts", "colorado", "florida", "illinois", "virginia", "san francisco",
        "seattle", "boston", "chicago", "austin", "los angeles", "palo alto", "mountain view", "menlo park",
        "san jose", "san mateo", "denver", "atlanta", "miami",
    ]

    static func matches(_ location: String) -> Bool {
        let lower = location.lowercased()
        if names.contains(where: { lower.contains($0) }) { return true }
        // "Hawthorne, CA" or "Hybrid - New York, NY"
        let codes = location.split { !$0.isLetter }.map(String.init)
        return codes.contains { $0.count == 2 && states.contains($0) } || codes.contains("US")
    }
}
