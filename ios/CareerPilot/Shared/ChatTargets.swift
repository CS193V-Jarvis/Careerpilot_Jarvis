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
    /// The person's title and team to search for, from the job's title: "AI Engineering Intern,
    /// Operational Safety [Summer 2027]" → ("AI Engineer", "Operational Safety"). Level, term and
    /// degree words are dropped (people aren't titled "intern"). Falls back to the role guide's title.
    static func roleParts(_ role: String) -> (title: String, team: String) {
        let levelWords: Set<String> = ["intern", "interns", "internship", "internships", "co-op", "coop", "new", "grad", "graduate", "graduates",
                                       "university", "college", "summer", "fall", "spring", "winter", "bs", "ms", "phd", "mba", "ba", "ma",
                                       "student", "students", "junior", "entry", "level", "entry-level", "early", "career", "apprentice",
                                       "trainee", "i", "ii", "iii", "2025", "2026", "2027", "2028", "2029", "and", "master's", "masters",
                                       "bachelor's", "bachelors", "high", "school", "&"]
        let titleWords: Set<String> = ["engineer", "engineering", "manager", "management", "scientist", "science", "analyst", "analytics",
                                       "designer", "design", "researcher", "research", "developer", "development", "consultant",
                                       "consulting", "marketing", "product", "data", "software", "sales", "recruiter", "specialist",
                                       "strategist", "strategy", "operations", "finance", "accountant", "associate", "architect", "ux",
                                       "learning", "ml", "ai", "robotics", "hardware", "systems", "security", "infrastructure", "owner"]
        // Words a person's title ends in. A title that doesn't ("Machine Learning", "Strategic Finance")
        // gets one, so the search finds people, not pages about the field.
        let personWords: Set<String> = ["engineer", "manager", "scientist", "analyst", "designer", "researcher", "developer",
                                        "consultant", "specialist", "strategist", "associate", "architect", "owner", "lead",
                                        "recruiter", "accountant", "planner", "director", "partner", "technician"]
        let normal: [String: String] = ["engineering": "Engineer", "science": "Scientist", "design": "Designer", "management": "Manager",
                                        "analytics": "Analyst", "development": "Developer", "research": "Researcher", "consulting": "Consultant",
                                        "strategy": "Strategist"]
        let visible = DebriefRules.visible(role)
        let segments = visible.split(omittingEmptySubsequences: true) { ",|()[]{}–—:;".contains($0) }
            .flatMap { $0.components(separatedBy: " - ") }
            .map { seg -> [String] in
                seg.split(whereSeparator: { $0.isWhitespace || $0 == "/" }).map(String.init)
                    .filter { w in !levelWords.contains(w.lowercased().trimmingCharacters(in: .punctuationCharacters)) }
                    .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: ".,'\"")) }
                    .filter { !$0.isEmpty }
            }
            .filter { !$0.isEmpty }
        var title: [String]?
        var team: [String]?
        for seg in segments {
            let lower = seg.map { $0.lowercased() }
            if title == nil, lower.contains(where: titleWords.contains) { title = seg; continue }
            if team == nil, seg.count <= 4, title != nil || segments.count > 1 { team = seg }
        }
        var words = title ?? []
        // A field on its own ("Product", "Data") isn't a person's title: use the field's usual one.
        let fields: Set<String> = ["product", "data", "software", "design", "marketing", "finance", "sales", "operations", "strategy", "ux", "research", "consulting"]
        if words.count == 1, fields.contains(words[0].lowercased()) {
            let t = jobTitle(for: RoleGuides.guide(for: words[0]).id)
            words = t.isEmpty ? words : t.split(separator: " ").map(String.init)
        }
        if let last = words.last, let n = normal[last.lowercased()] { words[words.count - 1] = n }
        if let last = words.last?.lowercased(), !personWords.contains(last) {
            let lower = Set(words.map { $0.lowercased() })
            if !lower.isDisjoint(with: ["finance", "operations", "strategic", "planning", "business", "accounting"]) { words.append("Analyst") }
            else if !lower.isDisjoint(with: ["marketing", "product", "program"]) { words.append("Manager") }
            else { words.append("Engineer") }
        }
        // No title at all ("PhD, Conflict Behavior"): the first part is the team.
        if title == nil, team == nil, let first = segments.first, first.count <= 5 { team = first }
        let cleanTitle = cleanWords(words.joined(separator: " "), max: 5)
        let fallback = title == nil && team != nil ? "" : jobTitle(for: RoleGuides.guide(for: role).id)
        let teamText = cleanWords((team ?? []).joined(separator: " "), max: 4)
        return (cleanTitle.isEmpty ? fallback : cleanTitle, teamText.lowercased() == cleanTitle.lowercased() ? "" : teamText)
    }

    /// Who to look for, from the job's own title and team (roleParts) and whether it's an internship.
    static func targets(role: String, company: String, school: String) -> [ChatTarget] {
        let parts = roleParts(role)
        // Never the raw posting title ("2027 Summer Intern MS"): only the person's title found in it.
        let title = parts.title
        let team = parts.team
        let lower = role.lowercased()
        let isIntern = lower.contains("intern") || lower.contains("co-op")
        let schoolName = cleanWords(school, max: 4)
        let what = [title, team].filter { !$0.isEmpty }.joined(separator: " ")
        guard !title.isEmpty || !team.isEmpty else {
            return [ChatTarget(key: "recruiter", who: "A university recruiter at \(company)",
                               why: "Knows the timeline and what they screen for. Keep it short and specific.",
                               searchWords: "university recruiter")]
        }
        let a = { (word: String) -> String in "AEIOUaeiou".contains(word.first ?? "x") ? "An \(word)" : "A \(word)" }
        var out: [ChatTarget] = []
        if !schoolName.isEmpty {
            out.append(ChatTarget(key: "alum", who: title.isEmpty ? "\(a(schoolName)) alum at \(company)"
                                    : "\(a(schoolName)) alum working as \(a(title).lowercased().prefix(1) + a(title).dropFirst()) at \(company)",
                                  why: "You share a school, so they’re the most likely to say yes.",
                                  searchWords: "\(title.isEmpty ? team : title) \(schoolName)"))
        }
        if !team.isEmpty {
            out.append(ChatTarget(key: "team", who: "Someone on the \(team) team",
                                  why: "They know this exact team: what it works on and who it hires.",
                                  searchWords: what))
        }
        if !title.isEmpty {
        out.append(ChatTarget(key: "early", who: "\(a(title)) 1 to 3 years in",
                              why: "Close to where you’re starting, and remembers what the interviews were like.",
                              searchWords: title))
        }
        if isIntern && !title.isEmpty {
            out.append(ChatTarget(key: "intern", who: "Someone who was \(a(title).lowercased().prefix(1) + a(title).dropFirst()) intern there",
                                  why: "Knows exactly what the internship and its interviews are like.",
                                  searchWords: "\(title) intern"))
        }
        out.append(ChatTarget(key: "manager", who: title.isEmpty ? "A manager on the \(team) team" : "A manager of \(title)s\(team.isEmpty ? "" : " on \(team)")",
                              why: "Hires for this role. Ask what makes someone great in it, not for a job.",
                              searchWords: "manager \(what)"))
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

    /// People you know in the same kind of role at other companies: good for advice and a mock
    /// interview even when they can't refer you.
    func peopleInSameRole(for applicationID: String) -> [Contact] {
        guard let app = application(applicationID) else { return [] }
        let guide = RoleGuides.guide(for: app.role).id
        let here = Set(knownPeople(for: applicationID).map(\.id))
        guard guide != "general" else { return [] }
        return contacts.filter { c in !here.contains(c.id) && !c.role.isEmpty && RoleGuides.guide(for: c.role).id == guide }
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
