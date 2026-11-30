import Foundation

// What the Interview tab prepares you for (Interview/InterviewView.swift). It starts with one choice,
// "Preparing for": a job you're tracking on the Jobs tab, or a kind of role. Everything below follows it:
// the next round, questions asked at that company before (from debriefs), questions for that kind of role
// (RoleGuides.swift), the behavioral questions every interview has, the stories and skills to bring up,
// and the coach's next question.
//
// The choice is saved as a short key ("job:<id>" or "role:<title>") so an unknown value can never stop
// the saved data from loading. If the job is closed or removed, it falls back to the soonest interview.

enum PrepFocus: Equatable {
    case job(String)
    case role(String)

    var key: String {
        switch self {
        case .job(let id): "job:\(id)"
        case .role(let title): "role:\(title)"
        }
    }

    init?(key: String?) {
        guard let key, let colon = key.firstIndex(of: ":") else { return nil }
        let value = String(key[key.index(after: colon)...])
        guard !value.isEmpty else { return nil }
        switch key[..<colon] {
        case "job": self = .job(value)
        case "role": self = .role(String(value.prefix(80)))
        default: return nil
        }
    }
}

/// The next interview step for a job: a round from its details, or the interview date on the job.
struct PrepRound: Equatable {
    var name: String
    var date: Date?
    /// The round in ApplicationDetails (for "Find prep online" and the debrief), nil for the job's date.
    var roundID: String?
}

struct PrepPlan {
    let focus: PrepFocus?
    let application: JobApplication?
    /// "Orbit" or "Product management".
    let title: String
    /// "Product Intern" or "Any company".
    let subtitle: String
    let guide: RoleGuide
    let nextRound: PrepRound?
    /// Asked at this company before (your debriefs), then what candidates report it asks (company research).
    let companyQuestions: [PracticeQuestion]
    /// For this role, industry and round (QuestionSets.swift): built in, or made with AI.
    let questionSet: QuestionSet
    let tailoredQuestions: [PracticeQuestion]
    /// For this kind of role: the guide's questions, then ones you were asked for similar roles elsewhere.
    let roleQuestions: [PracticeQuestion]
    /// Behavioral and general questions every interview has.
    let generalQuestions: [PracticeQuestion]
    /// Stories that fit, best first (ids).
    let stories: [String]
    let skillsToLeadWith: [String]
    let skillsToShow: [String]
    /// What you learned in coffee chats with people at this company (ChatInsights.swift).
    let chatInsights: [ChatInsight]

    var allQuestions: [PracticeQuestion] { companyQuestions + tailoredQuestions + roleQuestions + generalQuestions }
}

extension CareerStore {
    static let prepMaxAskedPerSection = 8

    /// Jobs you can prepare for: interviews first (soonest first), then applied, then saved. Offers and
    /// closed jobs are left out.
    var prepCandidates: [JobApplication] {
        func order(_ a: JobApplication) -> (Int, Date) {
            switch a.stage {
            case .interview: (0, prepRound(for: a)?.date ?? .distantFuture)
            case .applied: (1, a.applied ?? .distantFuture)
            case .saved: (2, a.deadline ?? .distantFuture)
            case .offer, .closed: (3, .distantFuture)
            }
        }
        return applications.filter { $0.stage != .offer && $0.stage != .closed }
            .sorted { order($0) < order($1) }
    }

    /// Kinds of role to prepare for without a specific job: your profile's roles, then every guide.
    var prepRoleChoices: [String] {
        var seen = Set<String>()
        return (roles + RoleGuides.all.map(\.name)).filter { r in
            let k = r.lowercased().trimmingCharacters(in: .whitespaces)
            return !k.isEmpty && seen.insert(k).inserted
        }
    }

    /// The saved choice if it still makes sense; otherwise the soonest interview, then any job you're
    /// tracking, then your first profile role. Nil only for an account with no jobs and no roles.
    var currentPrepFocus: PrepFocus? {
        if let saved = PrepFocus(key: prepFocusKey) {
            switch saved {
            case .job(let id):
                if let app = application(id), app.stage != .offer, app.stage != .closed { return saved }
            case .role:
                return saved
            }
        }
        if let first = prepCandidates.first { return .job(first.id) }
        if let role = roles.first(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }) { return .role(role) }
        return nil
    }

    func setPrepFocus(_ focus: PrepFocus?) { prepFocusKey = focus?.key }

    /// The next round still to come for a job, or its interview date.
    func prepRound(for app: JobApplication) -> PrepRound? {
        let today = Demo.today
        if let round = (app.rounds ?? []).filter({ !$0.done })
            .sorted(by: { ($0.date ?? .distantFuture) < ($1.date ?? .distantFuture) })
            .first(where: { ($0.date ?? .distantFuture) >= today }) {
            return PrepRound(name: round.name, date: round.date, roundID: round.id)
        }
        if (app.rounds ?? []).isEmpty, let date = app.interview, date >= today, app.stage == .interview {
            return PrepRound(name: "Interview", date: date, roundID: nil)
        }
        return nil
    }

    func prepPlan(_ focus: PrepFocus?) -> PrepPlan {
        var app: JobApplication?
        var roleTitle = ""
        switch focus {
        case .job(let id): app = application(id); roleTitle = app?.role ?? ""
        case .role(let title): roleTitle = title
        case nil: break
        }
        let guide = RoleGuides.all.first { $0.name.lowercased() == roleTitle.lowercased() } ?? RoleGuides.guide(for: roleTitle)

        // Asked before: at this company, and for the same kind of role at other companies.
        let companyKey = app?.company.lowercased()
        let atCompany = askedQuestions.filter { q in
            companyKey != nil && (q.applicationID == app?.id || q.company.lowercased() == companyKey)
        }
        let similar = askedQuestions.filter { q in
            !atCompany.contains(q) && application(q.applicationID).map { RoleGuides.guide(for: $0.role).id == guide.id } == true
        }
        func asked(_ q: AskedQuestion, _ category: String) -> PracticeQuestion {
            PracticeQuestion(id: "aq-\(q.id)", category: category, text: q.text,
                             tip: "You were asked this at \(q.company). Answer with one real example and what changed.", storyID: nil)
        }
        let fromDebriefs = atCompany.prefix(Self.prepMaxAskedPerSection).map { asked($0, "Asked at \($0.company)") }
        // Then what candidates report about this company's interviews (the company research, saved per job).
        let reported = (app.flatMap { companyResearch[$0.id] }?.questions ?? []).enumerated().compactMap { i, item -> PracticeQuestion? in
            guard let app, !fromDebriefs.contains(where: { DebriefRules.sameQuestion($0.text, item.text) }) else { return nil }
            return PracticeQuestion(id: "rq-\(app.id)-" + String(DebriefRules.key(item.text).prefix(60)), category: "Reported at \(app.company)",
                                    text: item.text, tip: "Candidates report \(app.company) asks this. Answer with one real example and what changed.",
                                    storyID: nil)
        }
        let companyQuestions = fromDebriefs + reported.prefix(Self.prepMaxAskedPerSection)
        let guideQuestions = guide.questions.enumerated().map { i, text in
            PracticeQuestion(id: "rg-\(guide.id)-\(i)", category: guide.name, text: text,
                             tip: "Tie your answer to what \(guide.name.lowercased()) roles need: \(guide.skills.prefix(3).joined(separator: ", ")).",
                             storyID: nil)
        }
        // The set for this role, industry and round. Ids come from the words, so a question keeps its
        // practice rating when the set is made again.
        let set = questionSet(for: focus)
        let shownBefore = companyQuestions.map(\.text)
        var tailored = set.questions.filter { q in !shownBefore.contains { DebriefRules.sameQuestion($0, q.text) } }.map { q in
            PracticeQuestion(id: "gq-" + String(DebriefRules.key(q.text).prefix(80)), category: q.kind.capitalized,
                             text: q.text, tip: QuestionKind.of(q.text, category: q.kind).goodAnswer + (q.why.isEmpty ? "" : " (\(q.why).)"),
                             storyID: nil)
        }
        // Coffee chats: a question that uses what you learned, first, since it's the most specific.
        let insights = app.map { chatInsights(for: $0.id) } ?? []
        if let app, let first = insights.first, let point = first.points.first {
            tailored.insert(PracticeQuestion(id: "cc-\(app.id)", category: "Company",
                                             text: "What do you know about our team, and why does it fit you?",
                                             tip: "Use what \(first.firstName) told you: \(point)", storyID: nil), at: 0)
        }
        let inSet = tailored.map(\.text)
        let roleQuestions = (guideQuestions + similar.prefix(Self.prepMaxAskedPerSection).map { asked($0, "Asked for similar roles") })
            .filter { q in !inSet.contains { DebriefRules.sameQuestion($0, q.text) } }

        // Stories and skills: from the job's suggestions when there's a job, else from the guide.
        var stories: [String] = []
        var lead: [String] = []
        var missing: [String] = []
        if let app, let s = suggestions(for: app.id) {
            stories = s.stories
            lead = s.skillsToLeadWith
            missing = s.skillsToShow
        } else {
            let haveText = (skills.map(\.name) + bullets.map(\.text)).joined(separator: " ")
            lead = Array(guide.skills.filter { Tailoring.has($0, in: haveText) }.prefix(6))
            missing = Array(guide.skills.filter { !Tailoring.has($0, in: haveText) }.prefix(6))
            let storyText = { (s: Story) in ([s.title, s.situation, s.action, s.result] + s.tags).joined(separator: " ") }
            stories = storyIDs(fitting: guide.skills, storyText: storyText)
        }
        // Every story is still there, the fitting ones first.
        stories += self.stories.map(\.id).filter { !stories.contains($0) }

        let title: String
        let subtitle: String
        if let app {
            title = app.company
            subtitle = app.role
        } else if case .role(let r) = focus {
            title = r
            subtitle = "Any company"
        } else {
            title = "Any interview"
            subtitle = "Add a job on the Jobs tab to prepare for it"
        }
        return PrepPlan(focus: focus, application: app, title: title, subtitle: subtitle, guide: guide,
                        nextRound: app.flatMap(prepRound(for:)), companyQuestions: Array(companyQuestions),
                        questionSet: set, tailoredQuestions: tailored,
                        // General questions, plus the sets for the fields they picked (CareerStore+Interview.swift).
                        roleQuestions: roleQuestions, generalQuestions: practiceQuestions,
                        stories: stories, skillsToLeadWith: lead, skillsToShow: missing, chatInsights: insights)
    }

    private func storyIDs(fitting skills: [String], storyText: (Story) -> String) -> [String] {
        let fitting = self.stories.filter { s in skills.contains { Tailoring.has($0, in: storyText(s)) } }
        return fitting.sorted { $0.practiced < $1.practiced }.map(\.id)
    }

    /// The coach's next question for this plan: not practiced yet first, then shaky ones; questions asked
    /// at the company come before the role's, which come before the general ones; least recently coached.
    func nextCoachQuestion(in plan: PrepPlan) -> PracticeQuestion {
        let sections = [plan.companyQuestions, plan.tailoredQuestions, plan.roleQuestions, plan.generalQuestions]
        var best: (PracticeQuestion, (Int, Int, Int))?
        for (s, list) in sections.enumerated() {
            for q in list {
                let rating = switch practice[q.id] { case nil: 0; case .shaky: 1; case .okay: 2; case .strong: 3 }
                let recency = coaching.questionIDs.lastIndex(of: q.id).map { $0 + 1 } ?? 0
                let rank = (rating, recency, s)
                if best == nil || rank < best!.1 { best = (q, rank) }
            }
        }
        return best?.0 ?? nextCoachQuestion
    }

    /// How many of the plan's questions you've practiced, and how many feel strong.
    func readiness(_ plan: PrepPlan) -> (practiced: Int, strong: Int, total: Int) {
        let ids = plan.allQuestions.map(\.id)
        return (ids.filter { practice[$0] != nil }.count, ids.filter { practice[$0] == .strong }.count, ids.count)
    }
}
