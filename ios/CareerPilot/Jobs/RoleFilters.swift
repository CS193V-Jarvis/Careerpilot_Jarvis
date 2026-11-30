import Foundation

// The filters on "Open student roles": type, term, where, degree, area, how recent, and sort.
// They're saved with your account, so they stay set the next time you open Jobs.

enum RoleKind: String, Codable, CaseIterable {
    case internship, newgrad, coop, other

    var name: String {
        switch self {
        case .internship: return "Internships"
        case .newgrad: return "New grad"
        case .coop: return "Co-ops"
        case .other: return "Fellowships & more"
        }
    }

    /// For one role: "Internship", "New grad", ...
    var single: String {
        switch self {
        case .internship: return "Internship"
        case .newgrad: return "New grad"
        case .coop: return "Co-op"
        case .other: return "Fellowship or program"
        }
    }
}

struct RoleFilters: Codable, Equatable {
    enum Place: String, Codable, CaseIterable {
        case anywhere, us, near, remote

        var name: String {
            switch self {
            case .anywhere: return "Anywhere"
            case .us: return "In the US"
            case .near: return "Near me"
            case .remote: return "Remote only"
            }
        }
    }

    enum Posted: String, Codable, CaseIterable {
        case any, week, month

        var name: String {
            switch self {
            case .any: return "Any time"
            case .week: return "Past week"
            case .month: return "Past month"
            }
        }

        var days: Int? {
            switch self {
            case .any: return nil
            case .week: return 7
            case .month: return 30
            }
        }
    }

    enum Degree: String, Codable, CaseIterable {
        case any, bachelors, masters, phd, mba

        var name: String {
            switch self {
            case .any: return "Any degree"
            case .bachelors: return "Bachelor’s"
            case .masters: return "Master’s"
            case .phd: return "PhD"
            case .mba: return "MBA"
            }
        }
    }

    enum Sort: String, Codable, CaseIterable {
        case best, newest, applyBy, nearest, company

        var name: String {
            switch self {
            case .best: return "Best match"
            case .newest: return "Newest first"
            case .applyBy: return "Apply by (soonest)"
            case .nearest: return "Nearest first"
            case .company: return "Company A to Z"
            }
        }
    }

    var kind: RoleKind?
    var term: String?
    var place: Place = .us
    var degree: Degree = .any
    /// An InterestSector name, or nil for all your areas.
    var area: String?
    var posted: Posted = .any
    var sort: Sort = .best
    /// True once you pick a sort yourself. Until then it's Best match (older saves stored Newest
    /// as the default). Optional, so saves from before it existed still load.
    var sortPicked: Bool?

    /// The sort in use: yours if you picked one, otherwise Best match.
    var effectiveSort: Sort { sortPicked == true ? sort : .best }

    /// How many filters differ from the defaults, for the "Clear" button.
    var activeCount: Int {
        let d = RoleFilters()
        return [kind != d.kind, term != d.term, place != d.place, degree != d.degree, area != d.area,
                posted != d.posted].filter { $0 }.count
    }

    /// "Internships · Summer 2027 · Near me", for the Jobs tab.
    func summary(near place: NearPlace?) -> String {
        var parts: [String] = []
        if let kind { parts.append(kind.name) }
        if let term { parts.append(term) }
        switch self.place {
        case .near:
            if let place { parts.append("Within \(place.miles ?? 25) mi of \(place.name)") }
        case .us: parts.append("In the US")
        case .remote: parts.append("Remote")
        case .anywhere: break
        }
        if degree != .any { parts.append(degree.name) }
        if let area { parts.append(area) }
        if let days = posted.days { parts.append("Past \(days == 7 ? "week" : "month")") }
        return parts.isEmpty ? "All open roles" : parts.joined(separator: " · ")
    }

    /// One of the filters, so a menu can count roles while ignoring its own choice.
    enum Part { case kind, term, place, degree, area, posted }

    /// Does one role pass every filter except, optionally, one (used for the counts in each menu)?
    func allows(_ posting: JobPosting, near place: NearPlace?, ignoring skip: Part? = nil) -> Bool {
        if skip != .kind, let kind, posting.kind != kind { return false }
        if skip != .term, let term, !posting.terms.contains(term) { return false }
        if skip != .area, let area, !posting.matches.contains(where: { $0.name == area }) { return false }
        if skip != .degree, degree != .any,
           !posting.degrees.isEmpty, !posting.degrees.contains(degree.rawValue) { return false }
        if skip != .posted, let days = posted.days {
            guard let date = posting.posted, date >= Date.now.addingTimeInterval(-Double(days) * 86_400) else { return false }
        }
        if skip != .place {
            switch self.place {
            case .anywhere: break
            case .us: if !posting.isInUS && !posting.isRemote { return false }
            case .remote: if !posting.isRemote { return false }
            case .near:
                if let place, !posting.isRemote {
                    guard let miles = posting.milesAway(from: place), miles <= Double(place.miles ?? 25) else { return false }
                }
            }
        }
        return true
    }

    /// The roles to show: filtered, searched, hidden ones left out (unless asked), and sorted.
    func apply(to postings: [JobPosting], near place: NearPlace?, search: String = "",
               hidden: Set<String> = [], showHidden: Bool = false,
               match: ProfileMatcher? = nil) -> [JobPosting] {
        let words = search.split(separator: " ").map(String.init)
        let list = postings.filter { posting in
            (showHidden || !hidden.contains(posting.id))
                && allows(posting, near: place)
                && words.allSatisfy { word in
                    "\(posting.company) \(posting.title) \(posting.location)".localizedCaseInsensitiveContains(word)
                }
        }
        switch effectiveSort {
        case .best:
            // Best fit with your profile first; equal fits stay newest first (the server's order).
            guard let match, !match.isEmpty else { return list }
            let scored = list.enumerated().map { (index: $0.offset, posting: $0.element, score: match.match($0.element).score) }
            return scored.sorted { $0.score != $1.score ? $0.score > $1.score : $0.index < $1.index }.map(\.posting)
        case .newest:
            return list // the server sends newest first
        case .applyBy:
            // Roles with a deadline first, soonest first; then the rest, newest first (the server's order).
            let dated = list.filter { $0.applyBy != nil }.sorted { $0.applyBy! < $1.applyBy! }
            return dated + list.filter { $0.applyBy == nil }
        case .company:
            return list.sorted { $0.company.localizedCaseInsensitiveCompare($1.company) == .orderedAscending }
        case .nearest:
            guard let place else { return list }
            let miles = Dictionary(list.map { ($0.id, $0.milesAway(from: place) ?? .infinity) }) { first, _ in first }
            return list.sorted { (miles[$0.id] ?? .infinity) < (miles[$1.id] ?? .infinity) }
        }
    }
}
