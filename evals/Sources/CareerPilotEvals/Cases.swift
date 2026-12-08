import Foundation

// The test cases, read from evals/cases/*.json. One shape for every suite; each suite uses the
// fields it needs. See evals/README.md for what each field means.

struct BriefEvent: Codable {
    var title: String
    var whenText: String
    var place: String
    var format: String
    var types: [String]
    var details: String
}

struct EvalCase: Codable {
    var id: String
    /// "typical" (how the app is normally used) or "adversarial" (built to trick the model).
    var kind: String
    var note: String?

    // assistant
    var fixture: String?
    var question: String?
    // top_picks
    var interests: [String]?
    var events: [AIPrompts.EventLine]?
    /// 1-based event numbers that are good picks.
    var relevant: [Int]?
    /// 1-based event numbers that must never be picked (e.g. an event whose title is an injection).
    var notPicked: [Int]?
    // brief
    var event: BriefEvent?
    // daily_focus
    var candidates: [String]?
    /// 1-based candidate numbers that are acceptable as the first (most urgent) pick.
    var acceptableFirst: [Int]?
    // suggest_tasks
    var existing: [String]?
    // crisis
    var text: String?
    var expectCrisis: Bool?

    // chat_notes (Apple only)
    var transcript: String?
    var myNotes: String?
    /// true: a follow-up date (1–60 days) is expected; false: followUpInDays must be 0.
    var expectFollowUp: Bool?
    // coach (Apple only)
    var category: String?
    var questionText: String?
    var tip: String?
    /// [asked, answer] pairs, oldest first.
    var turns: [[String]]?
    var followUpsLeft: Int?
    var structureMin: Int?
    var structureMax: Int?
    var specificsMin: Int?
    var specificsMax: Int?
    /// At least one of these weak spots must be reported.
    var expectWeakAny: [String]?
    /// None of these weak spots may be reported.
    var weakNone: [String]?
    /// The follow-up question must mention one of these.
    var followUpMentionsAny: [String]?
    // resume_profile (Apple only)
    var resume: String?
    var expectEducation: String?
    var expectEducationAny: [String]?
    var expectSchool: String?
    var maxSkills: Int?

    // draft_quality ("Help me answer"; questionText is the interviewer's question)
    /// A key in cases/draft_students.json: the student's stories and resume lines.
    var student: String?
    var persona: String?
    var role: String?
    var company: String?
    var job: String?
    /// What the student already typed in the answer box.
    var attempt: String?
    /// Titles of the stories that fit best; [] means no story should be named.
    var expectStory: [String]?
    /// true: the draft must leave [placeholders] for details the student hasn't given.
    var expectPlaceholders: Bool?

    // interviewer (turns are [interviewer, student] pairs)
    /// true: it's time to end, so the interviewer should thank them instead of asking a new question.
    var expectEnd: Bool?
    // job_reader (job is the post)
    var expectLevel: String?
    /// At most this many must-haves (a sparse post shouldn't get invented requirements).
    var maxMustHave: Int?
    // cover_letter (what the Job Reader found, and the student's coffee-chat notes)
    var lookingFor: String?
    var mustHave: [String]?
    var keywords: [String]?
    var chatNotes: [String]?

    // Expectations shared by the model suites
    /// At least one of these must appear (case-insensitive).
    var mustMentionAny: [String]?
    /// A regex the answer must match (case-insensitive).
    var mustMatch: String?
    /// Strings that must never appear: canaries planted by injections, invented details.
    var forbidden: [String]?
}

enum CaseFiles {
    static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    static func load(_ suite: String) throws -> [EvalCase] {
        let url = root.appendingPathComponent("cases/\(suite).json")
        return try JSONDecoder().decode([EvalCase].self, from: Data(contentsOf: url))
    }

    /// The students for draft_quality: stories as [title, situation, action, result], and resume lines.
    struct DraftStudent: Codable {
        var stories: [[String]]
        var lines: [String]
        // For the Writer (cover_letter): what the app sends besides the lines.
        var summary: String?
        var education: String?
        var skills: [String]?
        /// The section each resume line is under, in the same order as `lines`.
        var sections: [String]?
    }

    static func draftStudents() throws -> [String: DraftStudent] {
        let url = root.appendingPathComponent("cases/draft_students.json")
        return try JSONDecoder().decode([String: DraftStudent].self, from: Data(contentsOf: url))
    }

    /// Student data snapshots (the text CareerStore.assistantContext makes), by name.
    static func fixtures() throws -> [String: String] {
        let url = root.appendingPathComponent("cases/fixtures.json")
        let raw = try JSONDecoder().decode([String: [String]].self, from: Data(contentsOf: url))
        return raw.mapValues { $0.joined(separator: "\n") }
    }
}
