import Foundation

// How well an open role fits your Career Profile, for "Best match" and the "Fits:" line on each role.
// Simple matching on the phone (no AI, nothing sent anywhere):
// - Roles you want: every key word of one of your roles is in the job title ("Product Manager Intern"
//   fits "Product Manager Intern, Summer 2027"); some key words count a little.
// - When you want to start: the role's term is one of yours ("Spring 2027", "Summer 2027"); "After graduation"
//   fits new grad roles. Any of your terms counts the same (#114).
// - Locations: the role is in one of your places ("San Francisco Bay Area" covers Palo Alto, San Jose, …),
//   remote when you picked Remote, or in the US when you picked "Anywhere in the US".
// - Skills: a skill of yours is in the job title ("Python", "Figma").
// Roles that match more of your interest areas get a small extra nudge.

struct ProfileMatcher {
    let roles: [String]
    let skills: [String]
    let locations: [String]
    let start: [String]

    /// Words that don't say what a role is ("Intern", "Summer", "2027").
    private static let filler: Set<String> = [
        "intern", "interns", "internship", "summer", "fall", "spring", "winter", "new", "grad", "graduate",
        "entry", "level", "the", "and", "of", "a", "an", "for", "in", "to", "co", "op", "coop", "program",
    ]

    /// Places that count as the Bay Area.
    private static let bayArea = [
        "san francisco", "palo alto", "mountain view", "menlo park", "san jose", "san mateo", "sunnyvale",
        "santa clara", "cupertino", "redwood city", "foster city", "oakland", "berkeley", "fremont",
        "burlingame", "san carlos", "emeryville", "south san francisco", "bay area", "stanford",
    ]

    /// Other ways a place is written in job locations.
    private static let aliases: [String: [String]] = [
        "washington, dc": ["washington, dc", "washington dc", "district of columbia", "d.c."],
        "new york": ["new york", "nyc", "brooklyn", "manhattan"],
        "los angeles": ["los angeles", "santa monica", "culver city"],
        "seattle": ["seattle", "bellevue", "redmond"],
        "boston": ["boston", "cambridge, ma", "cambridge, massachusetts"],
    ]

    var isEmpty: Bool { roles.isEmpty && skills.isEmpty && locations.isEmpty && start.isEmpty }

    /// A score (higher fits better) and the reasons, like ["Product Manager Intern", "Summer 2027"].
    func match(_ posting: JobPosting) -> (score: Double, reasons: [String]) {
        guard !isEmpty else { return (0, []) }
        var score = 0.0
        var reasons: [String] = []
        let title = posting.title.lowercased()
        let titleWords = Self.words(title)

        // Roles you want: the best one counts.
        var bestRole: (Double, String)?
        for role in roles {
            let key = Self.words(role.lowercased()).subtracting(Self.filler)
            guard !key.isEmpty else { continue }
            let found = key.intersection(titleWords).count
            let points: Double = found == key.count ? 5 : (key.count >= 2 && found * 2 >= key.count ? 2 : 0)
            if points > (bestRole?.0 ?? 0) { bestRole = (points, role) }
        }
        if let best = bestRole {
            score += best.0
            reasons.append(best.0 >= 5 ? best.1 : "Like \(best.1)")
        }

        // When you want to start: any of your terms.
        if !start.isEmpty {
            if let term = start.first(where: { mine in posting.terms.contains { $0.caseInsensitiveCompare(mine) == .orderedSame } }) {
                score += 3
                reasons.append(term)
            } else if start.contains("After graduation") && posting.kind == .newgrad {
                score += 2
                reasons.append("New grad")
            }
        }

        // Locations: the first of yours that fits.
        let place = posting.location.lowercased()
        for location in locations {
            let lower = location.lowercased()
            let fits: Bool
            switch lower {
            case "remote": fits = posting.isRemote
            case "anywhere in the us": fits = posting.isInUS
            case "san francisco bay area", "bay area": fits = Self.bayArea.contains { place.contains($0) }
            default: fits = (Self.aliases[lower] ?? [lower]).contains { place.contains($0) }
            }
            if fits {
                score += lower == "anywhere in the us" ? 1 : 2
                reasons.append(location)
                break
            }
        }

        // Skills in the title (up to two).
        let skillHits = skills.filter { skill in
            let lower = skill.lowercased()
            return lower.contains(" ") ? title.contains(lower) : titleWords.contains(lower)
        }.prefix(2)
        score += Double(skillHits.count)
        reasons.append(contentsOf: skillHits)

        // A small nudge for matching more than one of your interest areas.
        score += Double(max(0, posting.matches.count - 1)) * 0.5
        return (score, reasons)
    }

    private static func words(_ text: String) -> Set<String> {
        Set(text.split { !$0.isLetter && !$0.isNumber && $0 != "+" && $0 != "#" }.map(String.init))
    }
}

extension CareerStore {
    /// Matches open roles against this profile (roles, skills, locations, start).
    var profileMatcher: ProfileMatcher {
        ProfileMatcher(roles: roles, skills: skills.map(\.name), locations: locations, start: startTerms)
    }
}
