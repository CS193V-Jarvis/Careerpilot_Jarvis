import Foundation

// Tailoring the master resume to one job, on the phone (no AI needed):
// 1. Keywords: skills and job words the post uses, most-repeated first. Only words that really
//    appear in the post count, so nothing is made up.
// 2. Which master resume lines show those keywords, best first. The student picks the lines and
//    edits the summary; the tailored version is saved for that job (TailoredResume).
// The cloud AI can suggest more (CloudAI.tailor), and its answer is checked the same way.

/// One job's version of the resume: which master lines, in what order, and its own summary.
struct TailoredResume: Codable, Equatable {
    var lineIDs: [String]
    var summary: String
    var keywords: [String]
    var updated: Date
    /// Lines the student reworded for this job by hand (TailorSheet), by line id. Wins over `rewrites`.
    /// Optional, so versions saved before this existed still load.
    var edits: [String: String]? = nil
    /// Lines the Writer rewrote for this job (Writer.swift), by line id. The master resume isn't changed.
    var rewrites: [String: String]? = nil
}

enum Tailoring {
    /// Words many job posts ask for, beyond the skill lists in ProfileSuggestions.
    static let jobWords = [
        "user research", "user interviews", "roadmap", "stakeholders", "cross-functional", "A/B testing",
        "metrics", "KPIs", "launch", "experimentation", "prototyping", "wireframes", "agile", "scrum",
        "customer discovery", "go-to-market", "market research", "competitive analysis", "data analysis",
        "dashboards", "SQL", "Excel", "Python", "R", "Tableau", "Figma", "JavaScript", "TypeScript", "Swift",
        "Java", "C++", "machine learning", "statistics", "communication", "leadership", "teamwork",
        "presentations", "writing", "project management", "budgeting", "financial modeling", "research",
        "healthcare", "education", "privacy", "security", "accessibility", "mentorship", "fundraising",
    ]

    /// The most keywords a post can give, so the screen stays readable.
    static let maxKeywords = 15
    /// The longest job post kept (characters). Longer ones are cut.
    static let maxJobText = 8000

    /// Keywords from `vocabulary` (plus the student's own skills) that appear in the post,
    /// most-repeated first, then in the order the post first uses them.
    static func keywords(in job: String, studentSkills: [String] = []) -> [String] {
        let text = " " + normalized(String(job.prefix(maxJobText))) + " "
        guard text.count > 2 else { return [] }
        var seen = Set<String>()
        var found: [(word: String, key: String, hits: [Range<Int>])] = []
        for word in studentSkills + jobWords + vocabulary {
            let key = normalized(word)
            guard key.count >= 1, !seen.contains(key) else { continue }
            seen.insert(key)
            let hits = occurrences(of: key, in: text)
            if !hits.isEmpty { found.append((word, key, hits)) }
        }
        // A keyword inside a longer one that was also found ("research" in "user research") only
        // counts where it appears on its own.
        let ranked: [(word: String, count: Int, first: Int)] = found.compactMap { item in
            let covered = found.filter { $0.key != item.key && $0.key.contains(item.key) }.flatMap(\.hits)
            let alone = item.hits.filter { hit in !covered.contains { $0.contains(hit.lowerBound) && $0.contains(hit.upperBound - 1) } }
            return alone.isEmpty ? nil : (item.word, alone.count, alone[0].lowerBound)
        }
        return ranked.sorted { $0.count == $1.count ? $0.first < $1.first : $0.count > $1.count }
            .prefix(maxKeywords).map(\.word)
    }

    /// Whether `text` uses the keyword (whole words, and a plural "s" is fine).
    static func has(_ keyword: String, in text: String) -> Bool {
        !occurrences(of: normalized(keyword), in: " " + normalized(text) + " ").isEmpty
    }

    /// Master resume lines with the keywords each one shows, most keywords first (then their order).
    static func rank(_ lines: [ResumeBullet], by keywords: [String]) -> [(line: ResumeBullet, hits: [String])] {
        let scored = lines.enumerated().map { (i, line) in (i, line, keywords.filter { has($0, in: line.text) }) }
        return scored.sorted { $0.2.count == $1.2.count ? $0.0 < $1.0 : $0.2.count > $1.2.count }.map { ($0.1, $0.2) }
    }

    /// A first tailored version: lines that show a keyword (best first), then the rest, up to 8.
    static func draft(lines: [ResumeBullet], summary: String, keywords: [String]) -> TailoredResume {
        let ranked = rank(lines, by: keywords)
        let useful = ranked.filter { !$0.hits.isEmpty }.map(\.line.id)
        let ids = useful.isEmpty ? ranked.map(\.line.id) : useful
        return TailoredResume(lineIDs: Array(ids.prefix(8)), summary: summary, keywords: keywords, updated: Demo.today)
    }

    // MARK: Text matching

    /// Every skill the app knows (ProfileSuggestions), once each.
    static let vocabulary: [String] = {
        var seen = Set<String>()
        return ProfileSuggestions.skills.values.flatMap { $0 }.filter { seen.insert($0.lowercased()).inserted }
    }()

    /// Lowercased, with punctuation (except + # / . inside words, for C++, C#, A/B, Node.js) turned into spaces.
    static func normalized(_ s: String) -> String {
        var out = ""
        var lastSpace = true
        for ch in s.lowercased() {
            if ch.isLetter || ch.isNumber || "+#/".contains(ch) {
                out.append(ch); lastSpace = false
            } else if ch == "." || ch == "-", !lastSpace {
                out.append(ch)
            } else if !lastSpace {
                out.append(" "); lastSpace = true
            }
        }
        // A sentence's full stop or a dash at the end of a word isn't part of it.
        return out.split(separator: " ").map { $0.trimmingCharacters(in: CharacterSet(charactersIn: ".-")) }
            .filter { !$0.isEmpty }.joined(separator: " ")
    }

    /// Where the keyword is in `text` (both normalized, `text` padded with spaces), as whole words:
    /// character positions of the word itself, without the spaces around it.
    private static func occurrences(of key: String, in text: String) -> [Range<Int>] {
        guard !key.isEmpty else { return [] }
        var hits: [Range<Int>] = []
        for form in [key, key + "s", key + "es"] {
            var start = text.startIndex
            while let r = text.range(of: " " + form + " ", range: start..<text.endIndex) {
                let from = text.distance(from: text.startIndex, to: r.lowerBound) + 1
                hits.append(from..<(from + form.count))
                start = text.index(before: r.upperBound) // the space after can start the next match
            }
        }
        return hits.sorted { $0.lowerBound < $1.lowerBound }
    }
}
