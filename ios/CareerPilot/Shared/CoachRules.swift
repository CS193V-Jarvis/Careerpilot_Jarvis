import Foundation

// The interview coach's rules: scoring an answer, choosing a follow-up question, remembering weak
// spots and picking what to practice next. Plain rules, no AI, so the coach works on every iPhone.
// With Apple Intelligence, CoachAI.swift adds its own reaction, follow-up and scores on top
// (Interview/CoachSession.swift decides which to use). Checked by npm run store:check.
//
// What's remembered (CoachMemory) is only scores and a fixed list of weak spots, never what was
// said. It stays with the student's data (phone + encrypted account copy), is never sent to the
// cloud AI, and can be seen, turned off and cleared in Profile → "What Career Pilot remembers".

/// Things the coach looks for. A fixed list, so memory never holds free text.
enum WeakSpot: String, Codable, CaseIterable {
    case noResult, noNumbers, teamNotYou, tooShort, tooLong, tooFast, fillers, offQuestion

    /// How the coach says it, in Profile and in the plan.
    var name: String {
        switch self {
        case .noResult: "Ending with a clear result"
        case .noNumbers: "Specifics and numbers"
        case .teamNotYou: "Saying what you did yourself"
        case .tooShort: "Giving enough detail"
        case .tooLong: "Keeping it under 2 minutes"
        case .tooFast: "Slowing down"
        case .fillers: "Fewer filler words"
        case .offQuestion: "Answering the question directly"
        }
    }

    /// A short tip to focus on next time.
    var tip: String {
        switch self {
        case .noResult: "End with what happened because of you, like “so sign-ups doubled.”"
        case .noNumbers: "Add one number: how many people, how much time, what percent."
        case .teamNotYou: "Say “I” for your part. “We” hides what you did."
        case .tooShort: "Give the situation in a sentence, then two or three things you did."
        case .tooLong: "Cut the setup to one sentence and spend the time on your actions."
        case .tooFast: "Pause after each point. It sounds more confident."
        case .fillers: "When you feel an “um” coming, pause instead."
        case .offQuestion: "Start by answering the question in one sentence, then explain."
        }
    }
}

/// Scores from 1 to 5.
struct CoachScores: Equatable, Codable {
    var structure: Int
    var specifics: Int
    var delivery: Int

    var average: Double { Double(structure + specifics + delivery) / 3 }

    /// The rating the coach suggests for the practice question.
    var suggestedRating: PracticeRating { average >= 4 ? .strong : average >= 3 ? .okay : .shaky }

    static func clamp(_ n: Int) -> Int { min(max(n, 1), 5) }
}

/// The rules' read of one answer.
/// What a question is really asking, from its words (and its label as a hint). The coach checks and
/// follows up by this, so a question from a job's question set, a coffee chat or a debrief gets the
/// same care as the built-in ones, whatever its label says ("Role", "Company", "Asked at Orbit"…).
enum QuestionKind: String, CaseIterable {
    case behavioral, motivation, productSense, metrics, technical, caseStudy, company, general

    static func of(_ text: String, category: String = "") -> QuestionKind {
        let t = " " + text.lowercased().replacingOccurrences(of: "’", with: "'") + " "
        let c = category.lowercased()
        func has(_ words: [String]) -> Bool { words.contains { t.contains($0) } }
        // Order matters: the more specific kinds first.
        if has(["sql", "query", "code", "algorithm", "data structure", "debug", "system design", "linked list", "complexity", "test that your",
                "technical", "how would you implement", "architecture", "take-home", "another week on it", "hardest part", "financial statements",
                "a bug", "regression result"]) { return .technical }
        if has(["estimate", "how many", "size the market", "market size", "case:", "profits are falling", "should we launch",
                "would you decide whether", "value a company", "pitch me a stock", "structure an open-ended", "solve a problem you haven't seen"]) {
            return .caseStudy
        }
        if has(["tell me about a time", "describe a time", "a time you", "a time when", "give me an example", "tell me about a situation",
                "walk me through a time", "tell me about a project", "walk me through a project", "proudest", "a mistake", "a challenge you",
                "disagree", "conflict", "failed", "hard feedback", "had to convince", "led a", "learned something quickly", "a research project",
                "something you wrote", "an analysis that", "what would you do if", "keep track of your work"]) {
            return .behavioral
        }
        if has(["metric", "measure", "how would you know", "success look like", "kpi", "is it working", "a/b test", "how would you tell if",
                "test whether", "helping users or"]) { return .metrics }
        if has(["what do you know about", "our team", "our product", "our company", "our customers", "our mission", "privacy rules",
                "affect your work"]) { return .company }
        if t.hasPrefix(" why ") || has(["why do you want", "why us", "why this", "why are you interested", "tell me about yourself",
                "walk me through your resume", "what are you looking for", "where do you see", "why now", "questions for us",
                "questions do you have", "excited about", "first month"]) { return .motivation }
        if has(["design a", "design for", "improve", "build a", "launch", "a product you love", "a product you use", "app you use",
                "you use every day", "product you use", "game have you played", "new feature", "prioritize", "what to build",
                "how would you make", "how would you keep", "how would you balance", "how would you decide between", "how would you learn what",
                "how would you weigh", "how would you build", "what could go wrong", "a campaign you admire"]) { return .productSense }
        if t.hasPrefix(" tell me about ") { return .behavioral }
        if c.contains("behavioral") { return .behavioral }
        if c.contains("product") { return .productSense }
        if c.contains("metric") { return .metrics }
        if c.contains("technical") { return .technical }
        if c.contains("company") { return .company }
        return .general
    }

    /// For the coach's AI and the practice tip: what a strong answer to this kind of question does.
    var goodAnswer: String {
        switch self {
        case .behavioral: "One real story: the situation in a sentence, what you did (I, not we), and the result, with a number if you have one. End with what you learned."
        case .motivation: "Specific and honest: one or two real reasons tied to this team or product, then how your experience fits. Not the company's homepage."
        case .productSense: "Name the user and their problem first, give two or three options, pick one and say why, then how you'd know it worked."
        case .metrics: "Pick one main metric tied to the goal, one or two guardrails, and say what result would change your decision."
        case .technical: "Think out loud: restate the problem, start simple, explain the trade-offs, then improve it and check edge cases."
        case .caseStudy: "Structure first: break it into parts, state your assumptions with rough numbers, do the math out loud, then sanity-check it."
        case .company: "Show you did your homework: something specific you learned (a coffee chat, a launch, the post) and why it matters to you."
        case .general: "Answer directly in the first sentence, then one concrete example, and finish by tying it to this role."
        }
    }

    /// The name the coach's AI sees.
    var label: String {
        switch self {
        case .behavioral: "Behavioral (a story)"
        case .motivation: "Motivation and fit"
        case .productSense: "Product sense"
        case .metrics: "Metrics"
        case .technical: "Technical"
        case .caseStudy: "Case or estimate"
        case .company: "Knowing the company"
        case .general: "General"
        }
    }

    /// Follow-ups a real interviewer asks for this kind, best first.
    var followUps: [String] {
        switch self {
        case .behavioral: ["What would you do differently next time?", "What did you learn from that?"]
        case .motivation: ["What specifically about this team draws you, beyond the name?", "How does this role fit what you want to do in a few years?"]
        case .productSense: ["Who is the user you're designing for, exactly?", "How would you know your idea worked?", "What would you cut if you had half the time?"]
        case .metrics: ["What would you check first, and why?", "What could make that metric go up for the wrong reason?"]
        case .technical: ["What's the time and space cost of that?", "What edge cases would you test?", "How would that change if the data were 100 times bigger?"]
        case .caseStudy: ["Which assumption matters most, and how would you check it?", "What would you recommend, in one sentence?"]
        case .company: ["How would that change how you'd work here?", "What's a question you'd want to ask the team about it?"]
        case .general: ["Can you give me a concrete example?", "Why did you choose that approach?"]
        }
    }
}

struct AnswerCheck: Equatable {
    let stats: SpeakingStats
    let hasResult: Bool
    let hasNumbers: Bool
    let iCount: Int
    let weCount: Int
    let weakSpots: [WeakSpot]
    let scores: CoachScores

    static let resultWords = ["result", "as a result", "in the end", "ended up", "led to", "outcome", "so we", "which meant",
                              "increased", "reduced", "grew", "doubled", "tripled", "saved", "improved", "cut", "learned", "launched", "shipped", "won"]
    static let numberWords = ["percent", "half", "twice", "double", "doubled", "triple", "tripled", "dozen", "hundred", "thousand", "million",
                              "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "twenty", "fifty"]

    init(answer: String, seconds: TimeInterval, category: String, question: String = "") {
        let stats = SpeakingStats(text: answer, seconds: seconds)
        self.stats = stats
        let tokens = answer.lowercased().replacingOccurrences(of: "’", with: "'")
            .split { !$0.isLetter && !$0.isNumber && $0 != "'" }.map(String.init)
        let lower = " " + tokens.joined(separator: " ") + " "
        func has(_ phrase: String) -> Bool { lower.contains(" \(phrase) ") }
        hasResult = Self.resultWords.contains(where: has)
        hasNumbers = answer.contains(where: \.isNumber) || Self.numberWords.contains(where: has)
        iCount = tokens.filter { ["i", "i'm", "i'd", "i've", "i'll", "my", "me", "myself"].contains($0) }.count
        weCount = tokens.filter { ["we", "we're", "we'd", "we've", "we'll", "our", "us"].contains($0) }.count

        // By what the question asks, not only its label: "Tell me about a time…" is a story question
        // whether it came from the built-in list, a job's question set or a debrief.
        let behavioral = category == "Behavioral" || QuestionKind.of(question, category: category) == .behavioral
        var spots: [WeakSpot] = []
        if stats.words < 60 { spots.append(.tooShort) }
        if stats.seconds > 150 { spots.append(.tooLong) }
        if behavioral && !hasResult { spots.append(.noResult) }
        if !hasNumbers && stats.words >= 30 { spots.append(.noNumbers) }
        if behavioral && weCount > iCount && weCount >= 3 { spots.append(.teamNotYou) }
        if stats.seconds >= 10 && stats.wordsPerMinute > 170 { spots.append(.tooFast) }
        if stats.words > 0 && Double(stats.fillerCount) / Double(stats.words) > 0.04 && stats.fillerCount >= 3 { spots.append(.fillers) }
        weakSpots = spots

        var structure = 2
        if hasResult || !behavioral { structure += 1 }
        if (60...380).contains(stats.words) { structure += 1 }
        if !spots.contains(.teamNotYou) && iCount > 0 { structure += 1 }
        var specifics = 1
        if hasNumbers { specifics += 2 }
        if hasResult { specifics += 1 }
        if stats.words >= 80 { specifics += 1 }
        var delivery = 5
        if spots.contains(.tooFast) { delivery -= 1 }
        if spots.contains(.fillers) { delivery -= stats.fillerCount >= 8 ? 2 : 1 }
        if spots.contains(.tooLong) || spots.contains(.tooShort) { delivery -= 1 }
        scores = CoachScores(structure: CoachScores.clamp(structure), specifics: CoachScores.clamp(specifics),
                             delivery: CoachScores.clamp(delivery))
    }

    /// The follow-up a real interviewer might ask, or nil when the answer covered it.
    /// `asked` are follow-ups already asked for this question, so none repeats.
    func followUp(category: String, asked: [String], question: String = "") -> String? {
        var options: [String] = []
        let kind = QuestionKind.of(question, category: category)
        // What was missing, asked the way this kind of question needs it.
        if kind == .behavioral || category == "Behavioral" {
            if weakSpots.contains(.tooShort) { options.append("Can you tell me more about what you did, step by step?") }
            if weakSpots.contains(.noResult) { options.append("What was the result? Can you put a number on it?") }
            if weakSpots.contains(.teamNotYou) { options.append("What was your part, not the team’s?") }
        } else if weakSpots.contains(.tooShort) {
            options += kind.followUps.prefix(1)
        }
        if weakSpots.contains(.noNumbers), [.behavioral, .metrics, .caseStudy, .productSense].contains(kind) || category == "Behavioral" {
            options.append("How would you measure that? Give me one number.")
        }
        options += kind.followUps
        var seen = Set<String>()
        options = options.filter { seen.insert($0).inserted }
        return options.first { !asked.contains($0) }
    }
}

/// What the coach remembers between sessions.
struct CoachMemory: Codable, Equatable {
    var isOn = true
    var sessions = 0
    /// How often each weak spot came up, recent sessions counting most.
    var weakSpots: [String: Double] = [:]
    /// Average scores of the last sessions, newest last.
    var recent: [CoachScores] = []
    /// The questions practiced with the coach, newest last.
    var questionIDs: [String] = []

    static let maxRecent = 10

    var isEmpty: Bool { sessions == 0 }

    /// Weak spots that keep coming up, worst first.
    var focus: [WeakSpot] {
        weakSpots.filter { $0.value >= 0.75 }
            .sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
            .compactMap { WeakSpot(rawValue: $0.key) }
    }

    /// Records a finished session. Older weak spots fade, so improving shows.
    mutating func record(questionID: String, scores: CoachScores, spots: Set<WeakSpot>) {
        guard isOn else { return }
        sessions += 1
        for key in weakSpots.keys { weakSpots[key]! *= 0.7 }
        for spot in spots { weakSpots[spot.rawValue, default: 0] += 1 }
        weakSpots = weakSpots.filter { $0.value >= 0.1 }
        recent = Array((recent + [scores]).suffix(Self.maxRecent))
        questionIDs = Array((questionIDs.filter { $0 != questionID } + [questionID]).suffix(50))
    }

    /// The trend of the last sessions' average score, like "up from 2.7 to 3.6".
    var trend: String? {
        guard recent.count >= 2 else { return nil }
        let first = recent.prefix(recent.count / 2), last = recent.suffix(recent.count - recent.count / 2)
        let a = first.map(\.average).reduce(0, +) / Double(first.count)
        let b = last.map(\.average).reduce(0, +) / Double(last.count)
        let fmt = { (x: Double) in String(format: "%.1f", x) }
        if abs(b - a) < 0.2 { return "Steady around \(fmt(b)) out of 5" }
        return b > a ? "Up from \(fmt(a)) to \(fmt(b)) out of 5" : "Down from \(fmt(a)) to \(fmt(b)) out of 5"
    }
}

extension CareerStore {
    /// The question for the next coaching session: behavioral questions when the weak spots are about
    /// stories (results, your part), otherwise not practiced yet, then shaky, then longest ago with the coach.
    var nextCoachQuestion: PracticeQuestion {
        // This student's questions (general ones, plus the sets for the fields they picked).
        let questions = practiceQuestions
        let storyFocus = coaching.focus.contains { [.noResult, .teamNotYou, .noNumbers].contains($0) }
        func rank(_ q: PracticeQuestion) -> (Int, Int, Int) {
            let category = storyFocus && q.category != "Behavioral" ? 1 : 0
            let rating = switch practice[q.id] { case nil: 0; case .shaky: 1; case .okay: 2; case .strong: 3 }
            let recency = coaching.questionIDs.lastIndex(of: q.id).map { $0 + 1 } ?? 0
            return (category, rating, recency)
        }
        return questions.min { rank($0) < rank($1) } ?? questions[0]
    }

    func recordCoaching(questionID: String, scores: CoachScores, spots: Set<WeakSpot>) {
        coaching.record(questionID: questionID, scores: scores, spots: spots)
    }
}
