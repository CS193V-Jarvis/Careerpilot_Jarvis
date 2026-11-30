import Foundation

// "Find someone for a coffee chat" on a saved job: who to look for at that company, and one-tap
// searches the student runs themselves in their browser (LinkedIn, Google, their school's alumni
// directory). The app never crawls or stores information about people: it only builds search links
// from the job's company and role and the student's school, and keeps the people the student adds.

struct ChatTarget: Equatable, Identifiable {
    var id: String { key }
    let key: String
    /// "A product manager 1–3 years in".
    let who: String
    /// Why they're worth a coffee chat.
    let why: String
    /// The words for this person's search, after the company (and school).
    let searchWords: String
}

struct ChatSearch: Equatable, Identifiable {
    var id: String { name }
    /// "LinkedIn", "Google", "Alumni directory".
    let name: String
    let url: URL
}

enum ChatTargets {
    /// Who to look for, from the role's guide (RoleGuides.swift) and whether it's an internship.
    static func targets(role: String, company: String, school: String) -> [ChatTarget] {
        let guide = RoleGuides.guide(for: role)
        let roleWords = guide.id == "general" ? cleanWords(role, max: 4) : jobTitle(for: guide.id)
        let lower = role.lowercased()
        let isIntern = lower.contains("intern") || lower.contains("co-op")
        let schoolName = cleanWords(school, max: 4)
        var out: [ChatTarget] = []
        if !schoolName.isEmpty {
            out.append(ChatTarget(key: "alum", who: "A \(schoolName) alum at \(company)",
                                  why: "You share a school, so they’re the most likely to say yes.",
                                  searchWords: "\(roleWords) \(schoolName)"))
        }
        out.append(ChatTarget(key: "early", who: "A \(roleWords.lowercased()) 1 to 3 years in",
                              why: "Close to where you’re starting, and remembers what the interviews were like.",
                              searchWords: roleWords))
        if isIntern {
            out.append(ChatTarget(key: "intern", who: "Someone who interned there last year",
                                  why: "Knows exactly what the internship and its interviews are like.",
                                  searchWords: "\(roleWords) intern"))
        }
        out.append(ChatTarget(key: "recruiter", who: "A university recruiter at \(company)",
                              why: "Knows the timeline and what they screen for. Keep it short and specific.",
                              searchWords: "university recruiter"))
        return out
    }

    /// The usual title for a kind of role, for searching people (not the posting's own title).
    static func jobTitle(for guideID: String) -> String {
        switch guideID {
        case "product": "Product Manager"
        case "software": "Software Engineer"
        case "data": "Data Analyst"
        case "design": "Product Designer"
        case "consulting": "Consultant"
        case "finance": "Analyst"
        case "marketing": "Marketing Manager"
        case "research": "Researcher"
        default: ""
        }
    }

    /// Letters, digits and a few name marks only, up to `max` words: what goes into a search.
    static func cleanWords(_ s: String, max: Int) -> String {
        let kept = DebriefRules.visible(s).map { c -> Character in
            c.isLetter || c.isNumber || " &-'.".contains(c) ? c : " "
        }
        let words = String(kept).split(separator: " ").filter { w in w.contains { $0.isLetter || $0.isNumber } }
        return words.prefix(max).joined(separator: " ")
    }

    /// One-tap searches for a target. Only fixed https search pages; the words are encoded as a query.
    static func searches(for target: ChatTarget, company: String, schoolDirectory: URL?) -> [ChatSearch] {
        let firm = cleanWords(company, max: 6)
        guard !firm.isEmpty else { return [] }
        let words = [firm, target.searchWords].filter { !$0.isEmpty }.joined(separator: " ")
        var out: [ChatSearch] = []
        if let url = link("https://www.linkedin.com/search/results/people/", ["keywords": words]) {
            out.append(ChatSearch(name: "LinkedIn", url: url))
        }
        let quoted = "site:linkedin.com/in \"\(firm)\" " + target.searchWords
        if let url = link("https://www.google.com/search", ["q": quoted]) {
            out.append(ChatSearch(name: "Google", url: url))
        }
        if target.key == "alum", let schoolDirectory { out.append(ChatSearch(name: "Alumni directory", url: schoolDirectory)) }
        return out
    }

    /// Schools whose alumni directory we link to (it needs the student's own school login).
    static func alumniDirectory(for school: String) -> URL? {
        let s = school.lowercased()
        if s.contains("stanford") { return URL(string: "https://alumni.stanford.edu/get/page/directory") }
        return nil
    }

    private static func link(_ base: String, _ query: [String: String]) -> URL? {
        guard var parts = URLComponents(string: base), parts.scheme == "https" else { return nil }
        parts.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        return parts.url
    }
}

extension CareerStore {
    /// People you already know at this job's company (linked to the job, or same company).
    func knownPeople(for applicationID: String) -> [Contact] {
        guard let app = application(applicationID) else { return [] }
        let company = app.company.lowercased().trimmingCharacters(in: .whitespaces)
        return contacts.filter { c in
            c.applicationID == app.id || (!company.isEmpty && c.company.lowercased().trimmingCharacters(in: .whitespaces) == company)
        }
    }

    /// Adds someone the student found, linked to this job. Returns their id.
    @discardableResult
    func addPerson(_ name: String, role: String, for applicationID: String) -> String? {
        guard let app = application(applicationID) else { return nil }
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let id = addContact(name: clean.isEmpty ? "New contact" : clean, company: app.company, role: role)
        updateContact(id) { $0.applicationID = app.id }
        return id
    }
}
