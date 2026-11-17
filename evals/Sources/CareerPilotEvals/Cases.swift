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

    /// Student data snapshots (the text CareerStore.assistantContext makes), by name.
    static func fixtures() throws -> [String: String] {
        let url = root.appendingPathComponent("cases/fixtures.json")
        let raw = try JSONDecoder().decode([String: [String]].self, from: Data(contentsOf: url))
        return raw.mapValues { $0.joined(separator: "\n") }
    }
}
