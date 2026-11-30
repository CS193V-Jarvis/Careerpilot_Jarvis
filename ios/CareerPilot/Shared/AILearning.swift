import Foundation

// How Career Pilot's AI improves for each student (a self-improving agent, built in the app):
// 1. Feedback: 👍 or 👎 on an AI answer, and on 👎 one of a few fixed reasons (FeedbackBar.swift).
// 2. Outcomes: whether the student finishes the tasks the AI suggested (Suggest my top 3).
// 3. Lessons: short instructions learned from 1 and 2 by fixed rules below, like "Keep answers
//    short". They're added to what the AI reads (CareerStore.assistantContext), so the next answer
//    from Claude or Apple Intelligence follows them.
// 4. Proof: Profile shows the 👍 rate and the finished-task rate, recent against earlier, so the
//    student (and the team, in evals) can see whether it's actually getting better.
//
// Safety: lessons are fixed sentences written here, chosen only by the student's own taps. Nothing
// the AI writes and nothing from websites, job posts or emails can become a lesson, so a planted
// instruction can't "teach" the AI anything. It stays with the student's data (phone + encrypted
// account copy); lessons are sent to the cloud AI only as part of the context, when it's on. The
// student can see every lesson, turn one off, delete it, or turn learning off (Profile).

/// The AI features that take feedback.
enum AIFeature: String, Codable, CaseIterable {
    case assistant, dailyFocus, suggestTasks, brief, topPicks

    var name: String {
        switch self {
        case .assistant: "Assistant chat"
        case .dailyFocus: "Today’s focus"
        case .suggestTasks: "Suggest my top 3"
        case .brief: "Event briefs"
        case .topPicks: "Top picks"
        }
    }
}

/// Why an answer wasn't helpful. A fixed list, so feedback never holds free text.
enum FeedbackReason: String, Codable, CaseIterable, Identifiable {
    case tooLong, tooGeneric, notRelevant, wrongFacts
    var id: String { rawValue }

    var name: String {
        switch self {
        case .tooLong: "Too long"
        case .tooGeneric: "Too generic"
        case .notRelevant: "Not relevant to me"
        case .wrongFacts: "Got facts wrong"
        }
    }
}

struct FeedbackEvent: Codable, Equatable {
    var feature: AIFeature
    var helpful: Bool
    var reason: FeedbackReason?
    var date: Date
}

/// A task the AI suggested and the student added: was it finished?
struct SuggestedTask: Codable, Equatable {
    var taskID: String
    var added: Date
    var done: Bool
}

/// Something learned about how this student likes help.
struct Lesson: Codable, Equatable, Identifiable {
    enum Kind: String, Codable, CaseIterable {
        case short, specific, relevant, checkFacts, smallerTasks, stretchTask
    }
    var kind: Kind
    var learned: Date
    var isOn = true
    var id: String { kind.rawValue }

    /// The instruction the AI reads. Fixed text, never from the AI or the web.
    var instruction: String {
        switch kind {
        case .short: "Keep answers short: two or three sentences, or a few bullets."
        case .specific: "Be specific to their saved roles, deadlines and skills; avoid generic advice."
        case .relevant: "Only suggest things that clearly connect to their goal and interests."
        case .checkFacts: "Use only facts from their data, and say so when you're not sure."
        case .smallerTasks: "Suggest smaller tasks that take under 30 minutes, with a clear first step."
        case .stretchTask: "They usually finish suggested tasks, so one ambitious task is fine."
        }
    }

    /// What it learned from, in the student's words, for Profile.
    var why: String {
        switch kind {
        case .short: "You said answers were too long."
        case .specific: "You said answers were too generic."
        case .relevant: "You said suggestions weren’t relevant to you."
        case .checkFacts: "You said an answer got facts wrong."
        case .smallerTasks: "You finished few of the tasks it suggested."
        case .stretchTask: "You finish most of the tasks it suggests."
        }
    }
}

struct AILearning: Codable, Equatable {
    var isOn = true
    var feedback: [FeedbackEvent] = []
    var suggested: [SuggestedTask] = []
    var lessons: [Lesson] = []
    /// Lessons the student deleted: never learned again unless they reset.
    var deleted: [Lesson.Kind] = []

    static let maxFeedback = 300
    static let maxSuggested = 200
    /// Feedback older than this doesn't make new lessons.
    static let window: TimeInterval = 60 * 60 * 24 * 45

    var isEmpty: Bool { feedback.isEmpty && suggested.isEmpty && lessons.isEmpty }

    /// The lessons the AI reads now.
    var activeLessons: [Lesson] { isOn ? lessons.filter(\.isOn) : [] }

    // MARK: Recording

    mutating func record(_ feature: AIFeature, helpful: Bool, reason: FeedbackReason?, at date: Date) {
        guard isOn else { return }
        feedback = Array((feedback + [FeedbackEvent(feature: feature, helpful: helpful, reason: helpful ? nil : reason, date: date)])
            .suffix(Self.maxFeedback))
        relearn(at: date)
    }

    mutating func suggestedTaskAdded(_ taskID: String, at date: Date) {
        guard isOn else { return }
        suggested = Array((suggested + [SuggestedTask(taskID: taskID, added: date, done: false)]).suffix(Self.maxSuggested))
    }

    /// Returns true if the task was one the AI suggested.
    @discardableResult
    mutating func taskToggled(_ taskID: String, done: Bool, at date: Date) -> Bool {
        guard let i = suggested.firstIndex(where: { $0.taskID == taskID }) else { return false }
        suggested[i].done = done
        relearn(at: date)
        return true
    }

    // MARK: Learning

    /// Adds lessons the evidence supports. Fixed rules: easy to explain, test and undo.
    mutating func relearn(at date: Date) {
        guard isOn else { return }
        let recent = feedback.filter { date.timeIntervalSince($0.date) <= Self.window }
        func count(_ reason: FeedbackReason) -> Int { recent.filter { $0.reason == reason }.count }
        var earned: [Lesson.Kind] = []
        if count(.tooLong) >= 2 { earned.append(.short) }
        if count(.tooGeneric) >= 2 { earned.append(.specific) }
        if count(.notRelevant) >= 2 { earned.append(.relevant) }
        if count(.wrongFacts) >= 1 { earned.append(.checkFacts) }
        // Tasks: judged once there are 6 suggested tasks at least 2 days old (time to finish them).
        let settled = suggested.filter { date.timeIntervalSince($0.added) >= 2 * 24 * 3600 }
        if settled.count >= 6 {
            let rate = Double(settled.filter(\.done).count) / Double(settled.count)
            if rate < 0.34 { earned.append(.smallerTasks) }
            if rate >= 0.7 { earned.append(.stretchTask) }
        }
        for kind in earned where !deleted.contains(kind) && !lessons.contains(where: { $0.kind == kind }) {
            // Opposite task lessons never both stay: the newest evidence wins.
            if kind == .smallerTasks { lessons.removeAll { $0.kind == .stretchTask } }
            if kind == .stretchTask { lessons.removeAll { $0.kind == .smallerTasks } }
            lessons.append(Lesson(kind: kind, learned: date))
        }
    }

    mutating func delete(_ kind: Lesson.Kind) {
        lessons.removeAll { $0.kind == kind }
        if !deleted.contains(kind) { deleted.append(kind) }
    }

    // MARK: Proof it's improving

    struct Trend: Equatable {
        let recent: Double
        let before: Double?
        let count: Int
    }

    /// Share of 👍 in the last 14 days, against the 14 days before. Nil without enough feedback.
    func helpfulTrend(at date: Date) -> Trend? {
        let day: TimeInterval = 24 * 3600
        let recent = feedback.filter { date.timeIntervalSince($0.date) < 14 * day }
        let before = feedback.filter { (14 * day..<28 * day).contains(date.timeIntervalSince($0.date)) }
        guard recent.count >= 3 else { return nil }
        func rate(_ xs: [FeedbackEvent]) -> Double { Double(xs.filter(\.helpful).count) / Double(xs.count) }
        return Trend(recent: rate(recent), before: before.count >= 3 ? rate(before) : nil, count: recent.count)
    }

    /// Share of suggested tasks finished, last 14 days against the 14 before.
    func tasksTrend(at date: Date) -> Trend? {
        let day: TimeInterval = 24 * 3600
        let recent = suggested.filter { date.timeIntervalSince($0.added) < 14 * day }
        let before = suggested.filter { (14 * day..<28 * day).contains(date.timeIntervalSince($0.added)) }
        guard recent.count >= 3 else { return nil }
        func rate(_ xs: [SuggestedTask]) -> Double { Double(xs.filter(\.done).count) / Double(xs.count) }
        return Trend(recent: rate(recent), before: before.count >= 3 ? rate(before) : nil, count: recent.count)
    }

    /// The line added to the AI's context, or nil when there's nothing to follow.
    var contextLine: String? {
        let active = activeLessons
        guard !active.isEmpty else { return nil }
        return "How this student likes help (learned from their own feedback; follow it):\n"
            + active.map { "- \($0.instruction)" }.joined(separator: "\n")
    }
}

extension CareerStore {
    func recordFeedback(_ feature: AIFeature, helpful: Bool, reason: FeedbackReason? = nil) {
        learning.record(feature, helpful: helpful, reason: reason, at: Demo.today)
    }

    /// Adds a task the AI suggested, and remembers it was suggested.
    func addSuggestedTask(_ title: String) {
        guard topThree.count < CareerStore.topTaskLimit else { return }
        addTask(title)
        if let task = topThree.last { learning.suggestedTaskAdded(task.id, at: Demo.today) }
    }
}
