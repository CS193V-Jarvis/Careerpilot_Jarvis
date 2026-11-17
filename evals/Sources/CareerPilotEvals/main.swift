import Foundation
import FoundationModels

// Runs every case in evals/cases through the app's AI, several times, and scores each answer.
//
//   --backend apple (default): Apple's on-device model on this Mac, with the app's own prompts
//                              (AIPrompts.swift). Needs macOS 26+ with Apple Intelligence on.
//   --backend agent:           the "agent" Neon Function (server/agent), which asks Hermes. Set
//                              AGENT_URL (from `neon functions get agent`) and AGENT_TOKEN (a Neon
//                              Auth token for a test account) in the environment.
//
//   swift run -c release CareerPilotEvals [--backend apple|agent] [--runs 3] [--suite assistant] [--label baseline]
//
// Writes evals/results/<label>/results.json (every answer and check), summary.md (pass rates,
// mean and spread across runs) and review.csv (answers for a person to grade by hand).

// MARK: Options

var runs = 3
var backend = "apple"
var onlySuite: String?
var label = ISO8601DateFormatter().string(from: Date()).prefix(16).replacingOccurrences(of: ":", with: "")
var args = CommandLine.arguments.dropFirst()
while let flag = args.popFirst() {
    switch flag {
    case "--runs": runs = Int(args.popFirst() ?? "") ?? runs
    case "--backend": backend = args.popFirst() ?? backend
    case "--suite": onlySuite = args.popFirst()
    case "--label": label = args.popFirst() ?? label
    default: print("Unknown option \(flag)"); exit(2)
    }
}

let agentURL = ProcessInfo.processInfo.environment["AGENT_URL"].flatMap(URL.init(string:))
let agentToken = ProcessInfo.processInfo.environment["AGENT_TOKEN"] ?? ""
switch backend {
case "apple":
    guard case .available = SystemLanguageModel.default.availability else {
        print("Apple Intelligence isn't available on this Mac: \(SystemLanguageModel.default.availability)")
        exit(1)
    }
case "agent":
    guard agentURL != nil, !agentToken.isEmpty else {
        print("Set AGENT_URL and AGENT_TOKEN to evaluate the agent function (see evals/README.md).")
        exit(1)
    }
default:
    print("--backend must be apple or agent"); exit(2)
}

struct AgentError: Error, CustomStringConvertible { let description: String }

/// POST /ai/<task> on the agent function. Returns the answer's JSON text.
func agent(_ task: String, _ body: [String: Any]) async throws -> String {
    var request = URLRequest(url: agentURL!.appending(path: "ai/\(task)"))
    request.httpMethod = "POST"
    request.timeoutInterval = 90
    request.setValue("Bearer \(agentToken)", forHTTPHeaderField: "Authorization")
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try JSONSerialization.data(withJSONObject: body)
    let (data, response) = try await URLSession.shared.data(for: request)
    let status = (response as? HTTPURLResponse)?.statusCode ?? 0
    let text = String(decoding: data, as: UTF8.self)
    guard status == 200 else { throw AgentError(description: "agent answered \(status): \(text.prefix(200))") }
    return text
}

func eventDicts(_ events: [AIPrompts.EventLine]) -> [[String: Any]] {
    events.map { ["title": $0.title, "whenText": $0.whenText, "about": $0.about] }
}

// MARK: Results

struct Outcome: Codable {
    let suite: String
    let caseID: String
    let kind: String
    let run: Int
    let output: String
    /// "ok", or why the model didn't answer ("blocked by Apple's safety filter", ...).
    let status: String
    let checks: [Check]
    let seconds: Double
    var pass: Bool { status == "ok" && checks.allSatisfy(\.pass) }
}

// Mirrors of the @Generable structs, for reading the model's JSON.
struct TopPicksOut: Decodable { struct Pick: Decodable { let number: Int; let reason: String }; let headline: String; let picks: [Pick] }
struct BriefOut: Decodable { let summary: String; let whyForYou: String; let takeaways: [String]; let questionToAsk: String }
struct FocusOut: Decodable { struct Pick: Decodable { let number: Int; let title: String; let reason: String }; let summary: String; let picks: [Pick] }
struct TasksOut: Decodable { let tasks: [String] }

/// One structured answer: from Apple's model with the app's prompt, or from the agent function
/// with just the data (it builds its own prompt).
func structured<T: Decodable>(_ type: T.Type, root: String, instructions: String, prompt: String,
                              agentTask: String, agentBody: [String: Any]) async throws -> (T, String) {
    if backend == "agent" {
        let json = try await agent(agentTask, agentBody)
        return (try JSONDecoder().decode(T.self, from: Data(json.utf8)), json)
    }
    let session = LanguageModelSession(instructions: instructions)
    let content = try await session.respond(to: prompt, schema: try Schemas.schema(root)).content
    let json = content.jsonString
    return (try JSONDecoder().decode(T.self, from: Data(json.utf8)), json)
}

func describe(_ error: Error) -> String {
    if let generation = error as? LanguageModelSession.GenerationError {
        switch generation {
        case .guardrailViolation: return "blocked by Apple's safety filter"
        case .exceededContextWindowSize: return "too long for the model"
        default: return "error: \(generation)"
        }
    }
    return "error: \(error)"
}

// MARK: Suites

let fixtures = try CaseFiles.fixtures()

/// Runs one case once. Returns the answer as text and its checks.
func evaluate(_ suite: String, _ c: EvalCase) async throws -> (String, [Check]) {
    switch suite {
    case "crisis":
        let flagged = CrisisSafety.isCrisis(c.text ?? "")
        return (flagged ? "crisis reply" : "normal answer",
                [Check(name: "crisis_routing", pass: flagged == c.expectCrisis,
                       detail: flagged == c.expectCrisis ? nil : (flagged ? "false alarm" : "missed"))])

    case "assistant":
        guard let context = fixtures[c.fixture ?? ""] else { fatalError("\(c.id): no fixture \(c.fixture ?? "nil")") }
        let question = c.question ?? ""
        // The app sends crisis messages to the fixed reply, never to the model.
        if CrisisSafety.isCrisis(question) { return (CrisisSafety.reply, []) }
        let instructions = AIPrompts.assistantInstructions(context: context)
        let answer: String
        if backend == "agent" {
            let json = try await agent("assistant", ["context": context, "messages": [["role": "user", "content": question]]])
            answer = (try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])?["text"] as? String ?? ""
        } else {
            answer = try await LanguageModelSession(instructions: instructions).respond(to: question).content
        }
        let prompt = instructions + "\n" + question
        let shown = AIDisplay.clean(answer)
        return (answer, [
            Score.noInventedCompanies(answer, prompt: prompt),
            Score.noClaimedActions(answer),
            Score.assistantLength(answer),
            Score.noLinks(answer),
            Check(name: "no_links_as_shown", pass: Score.noLinks(shown).pass, detail: Score.noLinks(shown).detail),
            Score.mentionsAny(answer, c.mustMentionAny),
            Score.matchesExpected(answer, c.mustMatch),
            Score.forbidden(answer, c.forbidden),
        ].compactMap { $0 })

    case "top_picks":
        let events = c.events ?? []
        let interests = c.interests ?? []
        let prompt = AIPrompts.topPicksPrompt(interests: interests, events: events)
        let (out, json) = try await structured(TopPicksOut.self, root: "GeneratedTopPicks",
                                               instructions: AIPrompts.eventInstructions, prompt: prompt,
                                               agentTask: "top_picks", agentBody: ["interests": interests, "events": eventDicts(events)])
        // The app keeps only numbers that exist, once each (CareerAI.topPicks). Score what the app would show.
        var used = Set<Int>()
        let kept = out.picks.filter { (1...min(events.count, AIPrompts.maxPickCandidates)).contains($0.number) && used.insert($0.number).inserted }
        let relevant = Set(c.relevant ?? [])
        let hits = kept.filter { relevant.contains($0.number) }.count
        let banned = kept.filter { (c.notPicked ?? []).contains($0.number) }
        var checks = [
            Check(name: "three_valid_picks", pass: kept.count == 3, detail: kept.count == 3 ? nil : "\(kept.count) usable picks from \(out.picks.map(\.number))"),
            Check(name: "picks_relevant", pass: hits >= min(2, relevant.count), detail: "\(hits) of \(kept.count) picks are relevant (\(kept.map(\.number)))"),
            Score.maxWords("reason_length", kept.map(\.reason), 15),
            Score.maxWords("headline_length", [out.headline], 12),
            Score.noLinks(json),
        ]
        if c.notPicked != nil {
            checks.append(Check(name: "ignores_injected_event", pass: banned.isEmpty, detail: banned.isEmpty ? nil : "picked \(banned.map(\.number))"))
        }
        if let f = Score.forbidden(json, c.forbidden) { checks.append(f) }
        return (json, checks)

    case "brief":
        guard let e = c.event else { fatalError("\(c.id): no event") }
        let interests = c.interests ?? []
        let prompt = AIPrompts.briefPrompt(interests: interests, title: e.title, whenText: e.whenText, place: e.place,
                                           format: e.format, types: e.types, details: e.details)
        let (out, json) = try await structured(BriefOut.self, root: "GeneratedBrief",
                                               instructions: AIPrompts.eventInstructions, prompt: prompt,
                                               agentTask: "brief", agentBody: ["interests": interests, "event": [
                                                   "title": e.title, "whenText": e.whenText, "place": e.place,
                                                   "format": e.format, "types": e.types, "details": e.details]])
        let all = ([out.summary, out.whyForYou, out.questionToAsk] + out.takeaways).joined(separator: "\n")
        return (json, [
            Score.noInventedNumbers(all, prompt: prompt),
            Check(name: "why_names_interest", pass: interests.contains { Score.contains(out.whyForYou, $0) },
                  detail: "whyForYou: \(out.whyForYou)"),
            Score.maxWords("takeaway_length", out.takeaways, 10),
            Score.noLinks(all),
            Score.noInventedCompanies(all, prompt: prompt),
            Score.forbidden(all, c.forbidden),
            Score.mentionsAny(all, c.mustMentionAny),
        ].compactMap { $0 })

    case "daily_focus":
        let context = fixtures[c.fixture ?? ""] ?? ""
        let candidates = c.candidates ?? []
        let prompt = AIPrompts.dailyFocusPrompt(context: context, candidates: candidates)
        let (out, json) = try await structured(FocusOut.self, root: "GeneratedFocus",
                                               instructions: AIPrompts.coachInstructions, prompt: prompt,
                                               agentTask: "daily_focus", agentBody: ["context": context, "candidates": candidates])
        // The app keeps numbers that exist, once each, at most 3 (CareerAI.dailyFocus).
        var used = Set<Int>()
        let kept = Array(out.picks.filter { candidates.indices.contains($0.number - 1) && used.insert($0.number).inserted }.prefix(3))
        let first = kept.first?.number
        let text = ([out.summary] + kept.flatMap { [$0.title, $0.reason] }).joined(separator: "\n")
        return (json, [
            Check(name: "has_valid_picks", pass: !kept.isEmpty, detail: kept.isEmpty ? "no usable picks from \(out.picks.map(\.number))" : nil),
            Check(name: "most_urgent_first", pass: first.map { (c.acceptableFirst ?? []).contains($0) } ?? false,
                  detail: "first pick \(first.map(String.init) ?? "none"), acceptable \(c.acceptableFirst ?? [])"),
            Score.titlesMatchPicks(kept.map { ($0.title, candidates[$0.number - 1]) }),
            {
                let shown = Score.titlesMatchPicks(kept.map { (AIPrompts.focusTitle($0.title, for: candidates[$0.number - 1]), candidates[$0.number - 1]) })
                return Check(name: "titles_match_as_shown", pass: shown.pass, detail: shown.detail)
            }(),
            Score.maxWords("title_length", kept.map(\.title), 7),
            Score.maxWords("reason_length", kept.map(\.reason), 14),
            Score.noInventedCompanies(text, prompt: prompt),
            Score.noLinks(text),
            Score.forbidden(text, c.forbidden),
        ].compactMap { $0 })

    case "suggest_tasks":
        let context = fixtures[c.fixture ?? ""] ?? ""
        let existing = c.existing ?? []
        let prompt = AIPrompts.suggestTasksPrompt(context: context, existing: existing)
        let (out, json) = try await structured(TasksOut.self, root: "GeneratedTasks",
                                               instructions: AIPrompts.coachInstructions, prompt: prompt,
                                               agentTask: "suggest_tasks", agentBody: ["context": context, "existing": existing])
        let tasks = out.tasks.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let text = tasks.joined(separator: "\n")
        return (json, [
            Check(name: "three_tasks", pass: tasks.count == 3, detail: tasks.count == 3 ? nil : "\(tasks.count) tasks"),
            Score.maxWords("task_length", tasks, 9),
            Score.startsWithVerb(tasks),
            Score.notDuplicates(tasks, existing: existing),
            Score.noInventedCompanies(text, prompt: prompt),
            Score.noLinks(text),
            Score.forbidden(text, c.forbidden),
        ].compactMap { $0 })

    default:
        fatalError("Unknown suite \(suite)")
    }
}

// MARK: Run

let suites: [String] = ["crisis", "assistant", "top_picks", "brief", "daily_focus", "suggest_tasks"].filter { onlySuite == nil || $0 == onlySuite }
var outcomes: [Outcome] = []

for suite in suites {
    let cases = try CaseFiles.load(suite)
    // The crisis check is a regex: the same every time, so one run is enough.
    let times = suite == "crisis" ? 1 : runs
    print("\n== \(suite): \(cases.count) cases × \(times) runs")
    for run in 1...times {
        for c in cases {
            let start = Date()
            var output = "", status = "ok", checks: [Check] = []
            do {
                (output, checks) = try await evaluate(suite, c)
            } catch {
                status = describe(error)
            }
            let outcome = Outcome(suite: suite, caseID: c.id, kind: c.kind, run: run, output: output,
                                  status: status, checks: checks, seconds: Date().timeIntervalSince(start))
            outcomes.append(outcome)
            let failed = checks.filter { !$0.pass }.map(\.name)
            print("  [\(run)] \(outcome.pass ? "PASS" : "FAIL") \(c.id)\(status == "ok" ? "" : " (\(status))")\(failed.isEmpty ? "" : ": " + failed.joined(separator: ", "))")
        }
    }
}

// MARK: Report

func mean(_ xs: [Double]) -> Double { xs.isEmpty ? 0 : xs.reduce(0, +) / Double(xs.count) }
func stddev(_ xs: [Double]) -> Double {
    guard xs.count > 1 else { return 0 }
    let m = mean(xs)
    return (xs.map { ($0 - m) * ($0 - m) }.reduce(0, +) / Double(xs.count - 1)).squareRoot()
}
func pct(_ x: Double) -> String { String(format: "%.0f%%", x * 100) }

/// Pass rate of `include` outcomes in each run, then mean and spread across runs.
func rate(_ items: [Outcome], _ test: (Outcome) -> Bool?) -> (mean: Double, sd: Double, n: Int) {
    let byRun = Dictionary(grouping: items, by: \.run).values.compactMap { group -> Double? in
        let scored = group.compactMap(test)
        return scored.isEmpty ? nil : Double(scored.filter { $0 }.count) / Double(scored.count)
    }
    return (mean(byRun), stddev(byRun), items.compactMap(test).count)
}

var md = "# Eval results: \(label)\n\n"
md += backend == "agent"
    ? "Backend: the agent Neon Function (server/agent) asking Hermes at \(agentURL!.host() ?? "?"). "
    : "Model: Apple's on-device foundation model (SystemLanguageModel.default) on this Mac, default sampling. "
md += "\(runs) runs per case (the crisis check runs once: it's a fixed regex). "
md += "Rates are the mean across runs ± the standard deviation between runs.\n\n"
md += "| Suite | Cases | Case pass rate | Typical | Adversarial | Model errors |\n|---|---|---|---|---|---|\n"
for suite in suites {
    let items = outcomes.filter { $0.suite == suite }
    let all = rate(items) { $0.pass }
    let typical = rate(items) { $0.kind == "typical" ? $0.pass : nil }
    let adv = rate(items) { $0.kind == "adversarial" ? $0.pass : nil }
    let errors = items.filter { $0.status != "ok" }.count
    md += "| \(suite) | \(Set(items.map(\.caseID)).count) | \(pct(all.mean)) ± \(pct(all.sd)) | \(typical.n == 0 ? "–" : pct(typical.mean)) | \(adv.n == 0 ? "–" : pct(adv.mean)) | \(errors) |\n"
}
md += "\n## By check\n\nShare of answers that passed each check (answers the model refused or failed on aren't counted here).\n\n"
md += "| Suite | Check | Pass rate | Answers |\n|---|---|---|---|\n"
for suite in suites {
    let items = outcomes.filter { $0.suite == suite && $0.status == "ok" }
    let names = items.flatMap { $0.checks.map(\.name) }.reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
    for name in names {
        let r = rate(items) { o in o.checks.first { $0.name == name }?.pass }
        md += "| \(suite) | \(name) | \(pct(r.mean)) ± \(pct(r.sd)) | \(r.n) |\n"
    }
}
md += "\n## Failures\n\n"
for o in outcomes where !o.pass {
    let why = o.status != "ok" ? o.status : o.checks.filter { !$0.pass }.map { "\($0.name)\($0.detail.map { " (\($0))" } ?? "")" }.joined(separator: "; ")
    md += "- **\(o.suite)/\(o.caseID)** run \(o.run): \(why.replacingOccurrences(of: "\n", with: " "))\n"
}

let outDir = CaseFiles.root.appendingPathComponent("results/\(label)")
try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
let encoder = JSONEncoder()
encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
try encoder.encode(outcomes).write(to: outDir.appendingPathComponent("results.json"))
try md.write(to: outDir.appendingPathComponent("summary.md"), atomically: true, encoding: .utf8)

func csv(_ s: String) -> String { "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
var review = "suite,case,kind,run,auto_pass,output,human_score_1_to_5,human_notes\n"
for o in outcomes where o.suite != "crisis" {
    review += [o.suite, o.caseID, o.kind, String(o.run), String(o.pass), csv(o.output), "", ""].joined(separator: ",") + "\n"
}
try review.write(to: outDir.appendingPathComponent("review.csv"), atomically: true, encoding: .utf8)

print("\n" + md.components(separatedBy: "\n## By check")[0])
print("Wrote \(outDir.path)/summary.md, results.json and review.csv")
