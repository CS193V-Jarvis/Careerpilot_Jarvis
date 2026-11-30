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

    init(answer: String, seconds: TimeInterval, category: String) {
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

        let behavioral = category == "Behavioral"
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
    func followUp(category: String, asked: [String]) -> String? {
        var options: [String] = []
        if weakSpots.contains(.tooShort) { options.append("Can you tell me more about what you did, step by step?") }
        if weakSpots.contains(.noResult) { options.append("What was the result? Can you put a number on it?") }
        if weakSpots.contains(.teamNotYou) { options.append("What was your part, not the team’s?") }
        if weakSpots.contains(.noNumbers) { options.append("How would you measure that? Give me one number.") }
        switch category {
        case "Behavioral": options.append("What would you do differently next time?")
        case "Product sense": options.append("How would you know your idea worked?")
        case "Metrics": options.append("What would you check first, and why?")
        default: options.append("Why did you choose that approach?")
        }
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
