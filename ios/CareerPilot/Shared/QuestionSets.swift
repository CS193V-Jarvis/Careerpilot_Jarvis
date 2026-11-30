import Foundation

// Interview questions for one job and round: the role, the industry and the kind of round.
// The Interview tab shows them first, and the coach practices them (InterviewPrep.swift).
//
//   - Built in (always there, instant, free): from the role's guide (RoleGuides.swift), the industry
//     (found in the job post, the job title, the company name and the student's profile industries) and
//     the kind of round (a screen, technical, case, behavioral or final round).
//   - Made with AI (Interview tab → "Make a set with AI"): Claude when cloud AI is on, otherwise Apple
//     Intelligence on the phone (QuestionAI.swift). Only the company, role, round, industry and job post
//     are sent, never anything about the student. The answer is checked here before it's kept:
//     known kinds only, real questions, no links, no repeats, at most 10.

struct GeneratedQuestion: Codable, Equatable {
    var text: String
    /// One of QuestionSets.kinds.
    var kind: String
    /// Why they'd ask it, in a few words (shown under the question as the tip).
    var why: String

    init(text: String, kind: String, why: String) { self.text = text; self.kind = kind; self.why = why }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        text = try c.decode(String.self, forKey: .text)
        kind = (try? c.decodeIfPresent(String.self, forKey: .kind)) ?? "role"
        why = (try? c.decodeIfPresent(String.self, forKey: .why)) ?? ""
    }
}

struct QuestionSet: Codable, Equatable {
    /// What the set is for: PrepFocus.key ("job:<id>" or "role:<title>").
    var key: String
    /// The round it was made for, so a new round can get a new set.
    var round: String
    var made: Date
    /// "Claude", "Apple Intelligence" or "Built in".
    var source: String
    /// The industry it used, or "".
    var industry: String
    var questions: [GeneratedQuestion]

    init(key: String, round: String, made: Date, source: String, industry: String, questions: [GeneratedQuestion]) {
        self.key = key; self.round = round; self.made = made; self.source = source; self.industry = industry; self.questions = questions
    }

    /// Missing keys (older copies) use defaults, so loading never fails.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        key = (try? c.decodeIfPresent(String.self, forKey: .key)) ?? ""
        round = (try? c.decodeIfPresent(String.self, forKey: .round)) ?? ""
        made = (try? c.decodeIfPresent(Date.self, forKey: .made)) ?? .distantPast
        source = (try? c.decodeIfPresent(String.self, forKey: .source)) ?? "Built in"
        industry = (try? c.decodeIfPresent(String.self, forKey: .industry)) ?? ""
        questions = (try? c.decodeIfPresent([GeneratedQuestion].self, forKey: .questions)) ?? []
    }
}

/// A short guide for an industry: words that point to it and questions interviewers in it often ask.
struct IndustryGuide: Equatable {
    let id: String
    let name: String
    let words: [String]
    let questions: [String]
}

/// What kind of round it is, from its name and format.
enum RoundKind: String {
    case screen, technical, caseStudy, behavioral, final, takeHome, general
}

enum QuestionSets {
    static let kinds = ["role", "industry", "company", "round", "behavioral", "technical"]
    static let maxQuestions = 10
    static let maxSets = 30

    static let industries: [IndustryGuide] = [
        IndustryGuide(id: "fintech", name: "Fintech and finance",
                      words: ["fintech", "finance", "financial", "bank", "banking", "payments", "payment", "trading", "investment", "insurance", "lending", "credit", "crypto"],
                      questions: ["How would you build trust with users who are nervous about money?",
                                  "How do rules like privacy and fraud prevention change how you'd build a product here?",
                                  "What's a finance product you use, and what would you change about it?"]),
        IndustryGuide(id: "health", name: "Healthcare and biotech",
                      words: ["health", "healthcare", "medical", "clinical", "hospital", "patient", "patients", "biotech", "pharma", "therapeutics", "wellness"],
                      questions: ["How would you design for patients and doctors, who want different things?",
                                  "How do privacy rules for health data affect your work?",
                                  "Tell me about a time accuracy mattered more than speed."]),
        IndustryGuide(id: "education", name: "Education",
                      words: ["education", "edtech", "learning", "students", "school", "schools", "teachers", "university", "tutoring"],
                      questions: ["How would you know if students are actually learning, not just using the product?",
                                  "How would you design for both teachers and students?",
                                  "What did a good teacher or class do for you, and how would a product do that?"]),
        IndustryGuide(id: "consumer", name: "Consumer apps and media",
                      words: ["consumer", "social", "media", "content", "creator", "creators", "streaming", "entertainment", "music", "video", "community"],
                      questions: ["What app do you use every day, and why do you keep coming back?",
                                  "How would you grow a new feature from 1,000 to 100,000 users?",
                                  "How would you keep a community safe without making it less fun?"]),
        IndustryGuide(id: "enterprise", name: "Enterprise and B2B software",
                      words: ["enterprise", "b2b", "saas", "platform", "developer", "developers", "api", "cloud", "infrastructure", "workflow", "businesses"],
                      questions: ["How would you learn what a business customer needs when the buyer isn't the user?",
                                  "How would you decide between a feature one big customer wants and one many small ones want?",
                                  "How would you explain our product to someone who's never used it?"]),
        IndustryGuide(id: "commerce", name: "Retail and e-commerce",
                      words: ["retail", "ecommerce", "e-commerce", "shopping", "marketplace", "store", "stores", "commerce", "delivery", "logistics", "supply"],
                      questions: ["How would you make checkout faster without losing trust?",
                                  "What would you measure to know if a marketplace is healthy for buyers and sellers?",
                                  "Tell me about a time you used data about what people bought."]),
        IndustryGuide(id: "climate", name: "Climate and energy",
                      words: ["climate", "energy", "solar", "battery", "batteries", "sustainability", "sustainable", "carbon", "renewable", "electric", "ev"],
                      questions: ["Why do you want to work on climate, and what have you done about it so far?",
                                  "How would you weigh a bigger impact against a faster business?",
                                  "What climate technology are you most excited about, and why?"]),
        IndustryGuide(id: "ai", name: "AI and machine learning",
                      words: ["ai", "machine learning", "ml", "llm", "models", "artificial intelligence", "deep learning", "nlp", "computer vision"],
                      questions: ["How would you tell if an AI feature is helping users or just impressive?",
                                  "What could go wrong with an AI feature, and how would you catch it early?",
                                  "Explain how a model like this works to someone without a technical background."]),
        IndustryGuide(id: "gaming", name: "Games",
                      words: ["game", "games", "gaming", "studio", "esports", "play", "players"],
                      questions: ["What game have you played a lot, and what keeps players coming back to it?",
                                  "How would you balance making money with keeping players happy?",
                                  "How would you test whether a new level or feature is fun?"]),
        IndustryGuide(id: "public", name: "Government and nonprofits",
                      words: ["government", "public", "nonprofit", "non-profit", "civic", "policy", "foundation", "ngo", "city", "county", "federal"],
                      questions: ["Why do you want to do this work in the public or nonprofit sector?",
                                  "How would you measure success when profit isn't the goal?",
                                  "Tell me about a time you worked with people who had very different goals."]),
    ]

    /// The industry for a job: words in its post, title or company, then the student's profile industries.
    static func industry(post: String, role: String, company: String, profileIndustries: [String]) -> IndustryGuide? {
        func words(_ s: String) -> String {
            " " + DebriefRules.visible(s).lowercased().map { $0.isLetter || $0.isNumber || $0 == "-" ? $0 : " " }
                .reduce(into: "") { $0.append($1) } + " "
        }
        let jobText = words(post + " " + role + " " + company)
        var best: (IndustryGuide, Int)?
        for guide in industries {
            let score = guide.words.reduce(0) { n, w in
                n + jobText.components(separatedBy: " \(w) ").count - 1
            }
            if score > 0, score > (best?.1 ?? 0) { best = (guide, score) }
        }
        if let best { return best.0 }
        let profile = words(profileIndustries.joined(separator: " "))
        return industries.first { g in g.words.contains { profile.contains(" \($0) ") } }
    }

    static func roundKind(name: String, format: String) -> RoundKind {
        let t = (name + " " + format).lowercased()
        if t.contains("take-home") || t.contains("take home") { return .takeHome }
        if ["technical", "coding", "sql", "system design", "whiteboard"].contains(where: t.contains) { return .technical }
        if ["case", "market sizing", "product sense"].contains(where: t.contains) { return .caseStudy }
        if ["behavioral", "culture", "values", "fit"].contains(where: t.contains) { return .behavioral }
        if ["final", "onsite", "on site", "on-site", "superday"].contains(where: t.contains) { return .final }
        if ["screen", "recruiter", "phone", "intro", "first"].contains(where: t.contains) { return .screen }
        return .general
    }

    static func roundQuestions(_ kind: RoundKind, company: String, role: String) -> [String] {
        let at = company.isEmpty ? "here" : "at \(company)"
        switch kind {
        case .screen:
            return ["Walk me through your resume.", "Why do you want to work \(at)?", "What are you looking for in your next role?"]
        case .technical:
            return ["Walk me through how you'd solve a problem you haven't seen before, out loud.",
                    "Tell me about the hardest technical problem you've worked on.", "How do you test that your work is right?"]
        case .caseStudy:
            return ["How would you decide whether to launch a new product \(at)?",
                    "How would you estimate the number of people who'd use a new feature?", "Walk me through how you'd structure an open-ended problem."]
        case .behavioral:
            return ["Tell me about a time you had to learn something quickly.", "Tell me about a time you got hard feedback.",
                    "Tell me about a time you had to convince someone."]
        case .final:
            return ["Why \(company.isEmpty ? "us" : company), and why now?", "What would you want to work on in your first month?",
                    "What questions do you have for us?"]
        case .takeHome:
            return ["Walk me through the choices you made in your take-home.", "What would you do with another week on it?",
                    "What was the hardest part, and how did you decide?"]
        case .general:
            return ["Why are you interested in this \(role.isEmpty ? "role" : role) role?", "What questions do you have for us?"]
        }
    }

    /// The built-in set: role guide questions, then the industry's, then the round's. No repeats.
    static func builtIn(key: String, company: String, role: String, round: String, format: String,
                        post: String, profileIndustries: [String]) -> QuestionSet {
        let guide = RoleGuides.guide(for: role)
        let industry = industry(post: post, role: role, company: company, profileIndustries: profileIndustries)
        var list: [GeneratedQuestion] = []
        func add(_ texts: [String], _ kind: String, _ why: String) {
            for t in texts where !list.contains(where: { DebriefRules.sameQuestion($0.text, t) }) {
                list.append(GeneratedQuestion(text: t, kind: kind, why: why))
            }
        }
        let kind = roundKind(name: round, format: format)
        add(roundQuestions(kind, company: company, role: role).prefix(2).map { $0 }, "round",
            round.isEmpty ? "Common in first conversations" : "Common in a \(round.lowercased())")
        if let industry { add(industry.questions, "industry", "\(industry.name) interviewers often ask this") }
        add(guide.questions.prefix(3).map { $0 }, "role", guide.id == "general" ? "Asked in most interviews" : "Common for \(guide.name.lowercased()) roles")
        add(roundQuestions(kind, company: company, role: role).dropFirst(2).map { $0 }, "round", "Common in this kind of round")
        return QuestionSet(key: key, round: round, made: Demo.today, source: "Built in", industry: industry?.name ?? "",
                           questions: Array(list.prefix(maxQuestions)))
    }

    /// Checks questions from an AI before they're kept: known kinds, real questions (4 to 40 words,
    /// ending in "?"), no links, emails or phone numbers, no repeats (with each other or `existing`).
    static func check(_ raw: [GeneratedQuestion], existing: [String] = []) -> [GeneratedQuestion] {
        var out: [GeneratedQuestion] = []
        for q in raw {
            var text = AssistantActions.clean(q.text)
            let rawWords = DebriefRules.visible(q.text).split(whereSeparator: \.isWhitespace)
            guard rawWords.allSatisfy({ !AssistantActions.isLinkLike($0) }) else { continue }
            let words = text.split(whereSeparator: \.isWhitespace).count
            guard (4...40).contains(words), text.count <= 220, text.contains(where: \.isLetter) else { continue }
            // clean() trims the end mark: put back "." on an instruction ("Walk me through…"), "?" otherwise.
            let first = text.split(separator: " ").first.map { $0.lowercased() } ?? ""
            let instructions = ["walk", "tell", "describe", "explain", "give", "talk", "show", "share", "pitch", "design", "estimate", "imagine"]
            text += instructions.contains(first) ? "." : "?"
            let kind = kinds.contains(q.kind.lowercased()) ? q.kind.lowercased() : "role"
            let why = String(AssistantActions.clean(q.why).prefix(120))
            guard !out.contains(where: { DebriefRules.sameQuestion($0.text, text) }),
                  !existing.contains(where: { DebriefRules.sameQuestion($0, text) }) else { continue }
            out.append(GeneratedQuestion(text: text, kind: kind, why: why))
            if out.count == maxQuestions { break }
        }
        return out
    }
}

extension CareerStore {
    /// The question set for what you're preparing for: a saved AI set for this round if there is one,
    /// otherwise the built-in set (made fresh, so it follows the job's post and round).
    func questionSet(for focus: PrepFocus?) -> QuestionSet {
        let key = focus?.key ?? "any"
        var company = "", role = "", round = "", format = "", post = ""
        switch focus {
        case .job(let id):
            if let app = application(id) {
                company = app.company; role = app.role; post = app.jobText ?? ""
                if let r = prepRound(for: app) {
                    round = r.name
                    format = r.roundID.flatMap { rid in app.rounds?.first { $0.id == rid }?.format } ?? ""
                }
            }
        case .role(let title): role = title
        case nil: break
        }
        if let saved = questionSets[key], saved.round == round, !saved.questions.isEmpty { return saved }
        return QuestionSets.builtIn(key: key, company: company, role: role, round: round, format: format,
                                    post: post, profileIndustries: industries)
    }

    /// Keeps an AI-made set (newest 30 sets).
    func saveQuestionSet(_ set: QuestionSet) {
        guard !set.questions.isEmpty else { return }
        questionSets[set.key] = set
        if questionSets.count > QuestionSets.maxSets {
            let oldest = questionSets.values.sorted { $0.made < $1.made }.prefix(questionSets.count - QuestionSets.maxSets)
            for s in oldest { questionSets[s.key] = nil }
        }
    }
}
