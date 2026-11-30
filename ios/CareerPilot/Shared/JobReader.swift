import Foundation

// The Job Reader: reads one job post and says what the team is looking for. It feeds the Writer
// (Writer.swift: cover letters and resume lines), resume tailoring and interview questions.
//
// Two ways, both checked against the post:
//   - Rules (always, on the phone, free): the post's own sections ("Requirements", "Preferred",
//     "What you'll do"…), its keywords (Tailoring.swift), the job's level and what the team values.
//   - AI (JobAgents.swift): Claude when cloud AI is on, otherwise Apple Intelligence. It reads only
//     the post, the company and the role, never anything about the student. Its answer is checked
//     here: keywords must be in the post, requirements must share words with it, numbers must come
//     from it, and there are no links.

struct JobRead: Codable, Equatable {
    /// One or two sentences: who they want and why.
    var lookingFor: String
    var mustHave: [String]
    var niceToHave: [String]
    var responsibilities: [String]
    /// Words from the post to use, copied as the post writes them.
    var keywords: [String]
    /// What the team values ("ownership", "moving fast"…).
    var values: [String]
    /// "Internship", "New grad", "Early career" or "".
    var level: String
    /// "Built in", "Claude" or "Apple Intelligence".
    var source: String

    init(lookingFor: String, mustHave: [String], niceToHave: [String], responsibilities: [String],
         keywords: [String], values: [String], level: String, source: String) {
        self.lookingFor = lookingFor; self.mustHave = mustHave; self.niceToHave = niceToHave
        self.responsibilities = responsibilities; self.keywords = keywords; self.values = values
        self.level = level; self.source = source
    }

    /// Missing keys (older copies) use defaults, so loading never fails.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func list(_ k: CodingKeys) -> [String] { (try? c.decodeIfPresent([String].self, forKey: k)) ?? [] }
        lookingFor = (try? c.decodeIfPresent(String.self, forKey: .lookingFor)) ?? ""
        mustHave = list(.mustHave); niceToHave = list(.niceToHave); responsibilities = list(.responsibilities)
        keywords = list(.keywords); values = list(.values)
        level = (try? c.decodeIfPresent(String.self, forKey: .level)) ?? ""
        source = (try? c.decodeIfPresent(String.self, forKey: .source)) ?? "Built in"
    }
}

enum JobReader {
    static let maxMust = 8, maxNice = 6, maxDo = 6, maxKeywords = 15, maxValues = 4

    private static let mustHeadings = ["requirements", "required", "qualifications", "basic qualifications", "minimum qualifications",
                                       "what you'll need", "what you need", "you have", "you'll have", "who you are", "about you",
                                       "what we're looking for", "what we are looking for", "must have", "must-have", "skills"]
    private static let niceHeadings = ["preferred", "preferred qualifications", "nice to have", "nice-to-have", "bonus", "bonus points",
                                       "plus", "pluses", "extra credit", "even better"]
    private static let doHeadings = ["responsibilities", "what you'll do", "what you will do", "the role", "your role", "in this role",
                                     "your impact", "day to day", "day-to-day", "what you'll work on", "the job", "key responsibilities"]
    private static let valueWords: [(String, [String])] = [
        ("Ownership", ["ownership", "own ", "self-starter", "take initiative", "proactive"]),
        ("Moving fast", ["fast-paced", "fast paced", "move fast", "scrappy", "startup"]),
        ("Teamwork", ["collaborat", "cross-functional", "team player", "teamwork"]),
        ("Curiosity", ["curious", "curiosity", "eager to learn", "growth mindset", "learn quickly"]),
        ("Customers first", ["customer", "user-focused", "user focused", "empathy"]),
        ("Clear communication", ["communication skills", "communicate", "written and verbal", "storytelling"]),
        ("Data-driven", ["data-driven", "data driven", "metrics", "analytical"]),
        ("Mission", ["mission", "impact on the world", "passionate about"]),
    ]

    /// The rules' read of a post. `studentSkills` helps pick keywords (Tailoring.keywords).
    static func read(post: String, role: String, studentSkills: [String] = []) -> JobRead {
        let text = DebriefRules.visible(post)
        var must: [String] = [], nice: [String] = [], todo: [String] = []
        var current: Int? = nil // 0 must, 1 nice, 2 do
        for rawLine in text.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty else { continue }
            let bare = line.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ":•-*· ")).replacingOccurrences(of: "’", with: "'")
            // A heading is a short line naming a section.
            // A heading is a short line naming a section; a bullet ("•", "-", "*") never is.
            let isBullet = ["•", "-", "*", "·", "–"].contains { line.hasPrefix($0) }
            if bare.count <= 60, line.split(separator: " ").count <= 8, !isBullet {
                if niceHeadings.contains(where: { bare == $0 || bare.hasPrefix($0 + " ") || bare.hasSuffix(" " + $0) }) { current = 1; continue }
                if doHeadings.contains(where: { bare == $0 || bare.hasPrefix($0 + " ") || bare.hasSuffix(" " + $0) }) { current = 2; continue }
                if mustHeadings.contains(where: { bare == $0 || bare.hasPrefix($0 + " ") || bare.hasSuffix(" " + $0) }) { current = 0; continue }
                if line.hasSuffix(":") || (line.split(separator: " ").count <= 4 && !line.contains(".")) { current = nil; continue }
            }
            guard let section = current else { continue }
            let item = tidy(line)
            guard item.split(separator: " ").count >= 2 else { continue }
            switch section {
            case 0 where must.count < maxMust: must.append(item)
            case 1 where nice.count < maxNice: nice.append(item)
            case 2 where todo.count < maxDo: todo.append(item)
            default: break
            }
        }
        let lower = " " + text.lowercased() + " "
        let values = valueWords.filter { _, words in words.contains { lower.contains($0) } }.map(\.0).prefix(maxValues)
        let level: String
        if lower.contains("intern") { level = "Internship" }
        else if lower.contains("new grad") || lower.contains("new graduate") || lower.contains("university graduate") { level = "New grad" }
        else if lower.contains("entry level") || lower.contains("entry-level") || lower.contains("early career") { level = "Early career" }
        else { level = "" }
        let keywords = Array(Tailoring.keywords(in: text, studentSkills: studentSkills).prefix(maxKeywords))
        let top = (keywords.prefix(3)).joined(separator: ", ")
        // The title can come from a careers page or be typed in: no links in what's shown.
        let role = String(AssistantActions.clean(role).prefix(80))
        let lookingFor = keywords.isEmpty
            ? ""
            : "Someone for \(role.isEmpty ? "this role" : role) who brings \(top)\(values.first.map { ", and who values \($0.lowercased())" } ?? "")."
        return JobRead(lookingFor: lookingFor, mustHave: must, niceToHave: nice, responsibilities: todo,
                       keywords: keywords, values: Array(values), level: level, source: "Built in")
    }

    /// A list item without its bullet, trimmed, under 160 characters.
    static func tidy(_ s: String) -> String {
        // No links, emails or phone numbers from the post (it's someone else's text).
        let words = DebriefRules.visible(s).split(whereSeparator: \.isWhitespace).filter { !AssistantActions.isLinkLike($0) }
        let t = words.joined(separator: " ").trimmingCharacters(in: CharacterSet(charactersIn: "•-*·–— \t")).trimmingCharacters(in: .whitespaces)
        return t.count > 160 ? String(t.prefix(157)) + "…" : t
    }

    /// Words of 4+ letters, for "does this share a real word with the post?".
    private static let shortTerms: Set<String> = ["sql", "c++", "c#", "go", "r", "aws", "gcp", "ios", "ui", "ux", "ml", "ai"]

    private static func words(_ s: String) -> Set<String> {
        let lower = DebriefRules.visible(s).lowercased()
        let parts = lower.split { c in !c.isLetter && !c.isNumber && c != "+" && c != "#" }
        var out = Set<String>()
        for p in parts {
            let w = String(p)
            if w.count >= 4 || shortTerms.contains(w) { out.insert(w) }
        }
        return out
    }

    /// Checks an AI read against the post. Rule items fill any list the AI left empty.
    static func check(_ ai: JobRead, post: String, rules: JobRead) -> JobRead {
        let postWords = words(post)
        func ok(_ item: String) -> Bool {
            let raw = DebriefRules.visible(item).split(whereSeparator: \.isWhitespace)
            guard raw.allSatisfy({ !AssistantActions.isLinkLike($0) }) else { return false }
            return !words(item).isDisjoint(with: postWords) && DebriefRules.numbersAreFrom(item, in: post)
        }
        func list(_ items: [String], _ limit: Int, _ fallback: [String]) -> [String] {
            var out: [String] = []
            for i in items.map(tidy) where !i.isEmpty && ok(i) && !out.contains(where: { $0.lowercased() == i.lowercased() }) {
                out.append(i)
                if out.count == limit { break }
            }
            return out.isEmpty ? fallback : out
        }
        let keywords = ai.keywords.map { AssistantActions.clean($0) }.filter { !$0.isEmpty && $0.count <= 40 && Tailoring.has($0, in: post) }
        var seen = Set<String>()
        let uniqueKeywords = (keywords + rules.keywords).filter { seen.insert($0.lowercased()).inserted }.prefix(maxKeywords)
        let summary = AssistantActions.clean(ai.lookingFor)
        let lookingFor = !summary.isEmpty && summary.count <= 400 && DebriefRules.numbersAreFrom(summary, in: post)
            && DebriefRules.visible(ai.lookingFor).split(whereSeparator: \.isWhitespace).allSatisfy({ !AssistantActions.isLinkLike($0) })
            ? summary + (summary.hasSuffix(".") ? "" : ".") : rules.lookingFor
        let allowedValues = Set(valueWords.map(\.0))
        let values = ai.values.filter { allowedValues.contains($0) }
        return JobRead(lookingFor: lookingFor,
                       mustHave: list(ai.mustHave, maxMust, rules.mustHave),
                       niceToHave: list(ai.niceToHave, maxNice, rules.niceToHave),
                       responsibilities: list(ai.responsibilities, maxDo, rules.responsibilities),
                       keywords: Array(uniqueKeywords),
                       values: values.isEmpty ? rules.values : Array(values.prefix(maxValues)),
                       level: ["Internship", "New grad", "Early career"].contains(ai.level) ? ai.level : rules.level,
                       source: ai.source)
    }

    static let valueNames = valueWords.map(\.0)
}

extension CareerStore {
    /// Everything the student wrote about themselves, for "do they have this?" checks.
    var studentText: String {
        ([cvSummary, headline] + skills.map(\.name) + bullets.map(\.text) + stories.flatMap { [$0.title, $0.situation, $0.action, $0.result] })
            .joined(separator: "\n")
    }

    /// The read for a job: a saved AI read if there is one, otherwise the rules' read of its post.
    /// Nil when the job has no post yet.
    func jobRead(for applicationID: String) -> JobRead? {
        guard let app = application(applicationID), let post = app.jobText, !post.isEmpty else { return nil }
        if let saved = jobReads[applicationID] { return saved }
        return JobReader.read(post: post, role: app.role, studentSkills: skills.map(\.name))
    }

    /// Splits a list into what the student already shows and what they don't. A short item (a keyword)
    /// counts if it's anywhere in what they wrote; a requirement sentence counts if it names one of their
    /// skills.
    func split(_ items: [String]) -> (have: [String], missing: [String]) {
        let mine = studentText
        let skillNames = skills.map(\.name).filter { !$0.isEmpty }
        let have = items.filter { item in
            item.split(separator: " ").count <= 3 ? Tailoring.has(item, in: mine) : skillNames.contains { Tailoring.has($0, in: item) }
        }
        return (have, items.filter { !have.contains($0) })
    }
}
