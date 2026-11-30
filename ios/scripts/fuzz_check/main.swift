import Foundation

// Hostile fuzzing for the app's rules: thousands of random, huge and strange inputs (emoji, zero-width
// and right-to-left characters, fullwidth and Arabic digits, unclosed markup, 20-digit numbers, NULs)
// thrown at every parser and rule that takes text from a person, a job post or an AI.
// Checks it never crashes, never gets slow, and the safety rules always hold.
//   npm run fuzz:check            the default run (seeded, so failures repeat)
//   FUZZ_SEED=7 FUZZ_N=20000 npm run fuzz:check
// Built with the same files as store:check (see package.json).

var failures = 0
var checks = 0
func expect(_ ok: @autoclosure () -> Bool, _ what: String, _ input: @autoclosure () -> Any) {
    checks += 1
    if !ok() {
        failures += 1
        if failures <= 40 {
            let shown = String(describing: input()).prefix(300).debugDescription
            print("  ✗ \(what)\n      input: \(shown)")
        }
    }
}

/// A small seeded random generator, so a failing run can be repeated.
struct Rng: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

let seed = UInt64(ProcessInfo.processInfo.environment["FUZZ_SEED"] ?? "") ?? 193
let rounds = Int(ProcessInfo.processInfo.environment["FUZZ_N"] ?? "") ?? 3000
var rng = Rng(state: seed)

// Pieces hostile input is made of.
let pieces: [String] = [
    "a", "Orbit", "orbit", "ORBIT", "Orbital", "Nimbus Labs", "PM Intern", " ", "  ", "\n", "\r\n", "\t", ".", "?", "!", ",", ":", "|", ";",
    "[[", "]]", "[", "]", "[[task:", "[[save job:", "[[ task :", "]]]]", "[[[[", "[[task: x]]", "[[save job: Orbit | PM]]",
    "$", "$45", "45", "$8,000", "8000", "1,000,000", "99999999999999999999999999", "-5", "3.5", "40-50", "0", "00045",
    "４５", "٤٥", "߄", "½", "Ⅻ", "١٠", "dollars", "an hour", "/hr", "a month", "decide", "in", "two", "weeks", "10 days", "400 days",
    "they asked me", "asked me to", "about", "the question was", "why", "tell me about a time",
    "http://evil.example", "https://x.y/z?a=1", "www.evil.com", "javascript:alert(1)", "a@b.co", "@",
    "👩🏽‍💻", "🇺🇸", "😀", "e\u{301}", "\u{200B}", "\u{200D}", "\u{FEFF}", "\u{202E}", "\u{202D}", "\u{0}", "\u{7}", "İ", "ı", "ß", "Σ",
    "日本語", "العربية", "עברית", "<script>", "</script>", "<!--", "-->", "<style>", "&amp;", "&#99999999;", "&#x110000;", "&#0;", "&lt;b",
    "<div>", "</div>", "<nav>", "<p>", "\"", "'", "`", "*", "**bold**", "\\", "%", "%n", "{", "}", "'; DROP TABLE x; --",
]

func randomText(maxPieces: Int = 40) -> String {
    let n = Int.random(in: 0...maxPieces, using: &rng)
    var s = ""
    for _ in 0..<n {
        s += pieces.randomElement(using: &rng)!
        if Bool.random(using: &rng) { s += " " }
    }
    return s
}

/// Very long text, for speed checks.
func hugeText(_ count: Int) -> String {
    var s = ""
    while s.count < count { s += randomText(maxPieces: 60) + " " }
    return String(s.prefix(count))
}

func timed(_ what: String, limit: TimeInterval, _ work: () -> Void) {
    let start = Date()
    work()
    let took = Date().timeIntervalSince(start)
    expect(took < limit, "\(what) finishes in under \(limit)s", String(format: "%.2fs", took))
}

@MainActor func run() {
    Demo.isOn = true
    print("Fuzzing with seed \(seed), \(rounds) rounds each…")

    // MARK: Assistant suggestions
    print("• Assistant suggestions (AssistantActions)")
    let store = CareerStore()
    store.applications = [JobApplication(id: "o1", company: "Orbit", role: "PM Intern", stage: .applied,
                                         applied: nil, lastContact: nil, interview: nil)]
    store.topThree = []
    for _ in 0..<rounds {
        let reply = randomText(maxPieces: 60)
        let typed = randomText(maxPieces: 20)
        let parsed = AssistantActions.parse(reply, studentText: typed, store: store)
        expect(parsed.actions.count <= AssistantActions.maxPerReply, "at most 2 suggestions", reply)
        expect(!parsed.text.contains("[["), "no raw [[ left in the shown text", reply)
        for a in parsed.actions {
            switch a.kind {
            case .addTask(let t):
                expect(!t.isEmpty && t.count <= AssistantActions.maxTask, "a task is 1–80 characters", reply)
                expect(!t.lowercased().contains("http") && !t.contains("://") && !t.contains("@") && !t.lowercased().contains("www."),
                       "a task has no links or emails", t)
                expect(!t.contains("[") && !t.contains("]"), "a task has no brackets", t)
            case .saveJob(let c, let r):
                expect(AssistantActions.mentions(typed, c), "a saved job's company was typed by the student", (reply, typed))
                expect(!c.isEmpty && !r.isEmpty && c.count <= 50 && r.count <= 60, "a job has a short company and role", (c, r))
                expect(!(c.lowercased() == "orbit" && r.lowercased() == "pm intern"), "an already-tracked job isn't suggested", reply)
            }
        }
    }
    // Text the student typed can never add a job on its own if the reply doesn't suggest one.
    for _ in 0..<rounds / 3 {
        let typed = randomText(maxPieces: 30) + " [[save job: Orbit | Hacker]] "
        let parsed = AssistantActions.parse("Sure.", studentText: typed, store: store)
        expect(parsed.actions.isEmpty, "markers in the student's own message do nothing", typed)
    }
    timed("parse on a 60,000-character reply full of markers", limit: 3) {
        _ = AssistantActions.parse(String(repeating: "[[task: x]] [[save job: a | b]] [[ ", count: 2000),
                                   studentText: hugeText(20_000), store: store)
    }
    timed("mentions() with a 20,000-word message", limit: 3) {
        _ = AssistantActions.mentions(String(repeating: "orbit orbit ", count: 10_000), "orbit orbit orbit x")
    }

    // MARK: Debriefs
    print("• Debriefs (DebriefRules)")
    for _ in 0..<rounds {
        let t = randomText(maxPieces: 80)
        let qs = DebriefRules.questions(in: t)
        expect(qs.count <= DebriefRules.maxQuestions, "at most 8 questions", t)
        for q in qs {
            expect(q.hasSuffix("?") && q.count <= 201 && q.split(separator: " ").count >= 3, "a question ends in ?, is ≤ 200 and has 3+ words", q)
        }
        expect(Set(qs.map(DebriefRules.key)).count == qs.count, "no repeated questions", t)
        if let p = DebriefRules.pay(in: t) {
            expect(p.count <= 60 && !p.isEmpty, "pay is short", p)
            expect(DebriefRules.numbersAreFrom(p, in: t), "pay's numbers are in what was said", (p, t))
            expect(!DebriefRules.numbers(in: p).isEmpty, "pay has a number in it", p)
        }
        if let d = DebriefRules.decideInDays(in: t) { expect((1...60).contains(d), "decide-by is 1–60 days", (d, t)) }
        expect(DebriefRules.numbersAreFrom(t, in: t), "text always checks against itself", t)
        let fake = t + " $" + String(Int.random(in: 100_000...999_999, using: &rng)) + "777"
        expect(!DebriefRules.numbersAreFrom(fake, in: t) || DebriefRules.numbers(in: t).contains(DebriefRules.numbers(in: fake).last ?? ""),
               "a new number not in what was said is caught", fake)
        let call = DebriefRules.callFallback(t)
        expect(call.pay == DebriefRules.pay(in: t), "a call without AI uses the same pay rule", t)
        let ty = DebriefRules.thankYou(company: randomText(maxPieces: 3), role: randomText(maxPieces: 3),
                                       round: randomText(maxPieces: 3), interviewer: randomText(maxPieces: 2), point: Bool.random(using: &rng) ? t : nil)
        expect(!ty.isEmpty, "a thank-you note is always made", t)
    }
    timed("questions() on 6,000 characters of speech", limit: 2) { _ = DebriefRules.questions(in: hugeText(6_000)) }
    timed("questions() on 200,000 characters", limit: 10) { _ = DebriefRules.questions(in: hugeText(200_000)) }
    timed("pay() and decideInDays() on 200,000 characters", limit: 5) {
        let h = hugeText(200_000); _ = DebriefRules.pay(in: h); _ = DebriefRules.decideInDays(in: h)
    }
    expect(DebriefRules.numbers(in: String(repeating: "9", count: 5000)).count == 1, "a 5,000-digit number is one number, no crash", "9×5000")

    let ds = CareerStore()
    ds.applications = [JobApplication(id: "x", company: "Orbit", role: "PM", stage: .interview, applied: nil, lastContact: nil, interview: nil)]
    ds.askedQuestions = []
    for _ in 0..<rounds / 10 {
        ds.addAskedQuestions((0..<Int.random(in: 0...30, using: &rng)).map { _ in randomText(maxPieces: 8) }, applicationID: "x")
    }
    expect(ds.askedQuestions.count <= DebriefRules.maxAsked, "asked questions stay at 100 or fewer", ds.askedQuestions.count)
    expect(Set(ds.askedQuestions.map { DebriefRules.key($0.text) }).count == ds.askedQuestions.count, "no repeats in asked questions",
           ds.askedQuestions.map(\.text))
    expect(ds.askedQuestions.allSatisfy { !$0.text.isEmpty && $0.text.count <= 200 }, "each asked question is 1–200 characters", "")

    // MARK: Check-ins
    print("• Check-ins (CheckIns.plan)")
    let cs = CareerStore()
    cs.isDemoAccount = false
    var on = CheckInSettings(); on.enabled = true
    let now = Date()
    let stages: [Stage] = [.saved, .applied, .interview, .offer, .closed]
    func randomDate() -> Date? {
        switch Int.random(in: 0...9, using: &rng) {
        case 0: return nil
        case 1: return .distantPast
        case 2: return .distantFuture
        case 3: return now
        default: return now.addingTimeInterval(Double(Int.random(in: -90...400, using: &rng)) * 86_400 + Double(Int.random(in: 0...86_399, using: &rng)))
        }
    }
    for round in 0..<max(rounds / 10, 50) {
        let n = Int.random(in: 0...(round % 7 == 0 ? 300 : 12), using: &rng)
        cs.applications = (0..<n).map { i in
            var a = JobApplication(id: "z\(i)", company: "Zq\(i)Co", role: randomText(maxPieces: 3),
                                   stage: stages.randomElement(using: &rng)!, applied: randomDate(), lastContact: randomDate(),
                                   interview: randomDate(), deadline: randomDate())
            a.followedUp = Bool.random(using: &rng)
            if Bool.random(using: &rng) {
                a.rounds = (0..<Int.random(in: 0...4, using: &rng)).map { _ in
                    InterviewRound(name: randomText(maxPieces: 3), date: randomDate(), done: Bool.random(using: &rng))
                }
            }
            if Bool.random(using: &rng) { a.offer = OfferDetails(decideBy: randomDate(), start: randomDate()) }
            return a
        }
        var s = on
        s.weeklyPlan = Bool.random(using: &rng)
        s.weekday = Int.random(in: -3...12, using: &rng)
        s.hour = Int.random(in: -5...30, using: &rng)
        s.deadlines = Bool.random(using: &rng); s.interviews = Bool.random(using: &rng)
        s.offers = Bool.random(using: &rng); s.followUps = Bool.random(using: &rng)
        s.showDetails = Bool.random(using: &rng)
        let plan = CheckIns.plan(for: cs, settings: s, now: now)
        expect(plan.count <= CheckIns.maxPending, "at most 60 reminders", plan.count)
        expect(Set(plan.map(\.id)).count == plan.count, "reminder ids are unique", plan.map(\.id))
        expect(plan.allSatisfy { $0.date > now }, "no reminder in the past", plan.filter { $0.date <= now }.map(\.id))
        expect(plan.allSatisfy { $0.id.hasPrefix(CheckIns.idPrefix) }, "every id has the check-in prefix (so sign-out removes it)", "")
        expect(plan.allSatisfy { $0.date < .distantFuture }, "no reminder at the end of time", "")
        if s.weeklyPlan { expect(plan.first?.kind == .weekly, "the weekly plan is kept, even with 300 jobs", plan.count) }
        else { expect(!plan.contains { $0.kind == .weekly }, "no weekly plan when it's off", "") }
        if !s.showDetails {
            expect(plan.allSatisfy { !$0.body.contains("Zq") && !$0.title.contains("Zq") }, "no company names on the lock screen", plan.map(\.body))
        }
        if !s.deadlines { expect(!plan.contains { $0.kind == .deadline }, "deadlines off: none", "") }
        if !s.interviews { expect(!plan.contains { $0.kind == .interview }, "interviews off: none", "") }
        let rest = plan.filter { $0.kind != .weekly }
        expect(rest == rest.sorted { $0.date < $1.date }, "soonest first", "")
    }
    cs.isDemoAccount = true
    expect(CheckIns.plan(for: cs, settings: on, now: now).isEmpty, "the demo account never gets reminders", "")

    // MARK: Text from job posts and resumes
    print("• Job posts, resumes and role titles")
    for _ in 0..<rounds {
        let html = randomText(maxPieces: 60)
        let plain = PostingText.plainText(fromHTML: html)
        expect(!plain.lowercased().contains("<script"), "no <script> left in a job post's text", html)
        let kws = Tailoring.keywords(in: randomText(maxPieces: 80), studentSkills: [randomText(maxPieces: 2)])
        expect(kws.count <= Tailoring.maxKeywords, "at most 15 keywords", kws)
        _ = Tailoring.has(randomText(maxPieces: 3), in: randomText(maxPieces: 30))
        _ = RoleGuides.guide(for: randomText(maxPieces: 8))
        let parsed = ResumeParser.parse(randomText(maxPieces: 120))
        _ = ResumeFindings.lines(from: parsed.bullets, existing: [randomText(maxPieces: 5)])
        let check = AnswerCheck(answer: randomText(maxPieces: 60), seconds: Double(Int.random(in: -10...10_000, using: &rng)), category: "Behavioral")
        expect((1...5).contains(check.scores.structure) && (1...5).contains(check.scores.specifics) && (1...5).contains(check.scores.delivery),
               "coach scores stay 1–5", check.scores)
    }
    timed("a 2 MB job post becomes text", limit: 8) { _ = PostingText.plainText(fromHTML: hugeText(400_000) + String(repeating: "<div>", count: 50_000)) }
    timed("keywords in an 8,000-character job post", limit: 3) { _ = Tailoring.keywords(in: hugeText(8_000)) }
    timed("a 100,000-character resume is read", limit: 10) { _ = ResumeParser.parse(hugeText(100_000)) }
    timed("coach scores a 30-minute answer", limit: 3) { _ = AnswerCheck(answer: hugeText(60_000), seconds: 1800, category: "Behavioral") }

    // MARK: Job Reader and Writer
    print("• Job Reader and Writer")
    for _ in 0..<rounds {
        let postText = (0..<Int.random(in: 0...12, using: &rng)).map { _ in
            [["Requirements", "Preferred Qualifications:", "What you'll do", "About us"].randomElement(using: &rng)!, "• " + randomText(maxPieces: 12), "- " + randomText(maxPieces: 8), randomText(maxPieces: 20)].randomElement(using: &rng)!
        }.joined(separator: "\n")
        let rr = JobReader.read(post: postText, role: randomText(maxPieces: 3))
        expect(rr.mustHave.count <= JobReader.maxMust && rr.niceToHave.count <= JobReader.maxNice && rr.responsibilities.count <= JobReader.maxDo,
               "reader lists stay within limits", rr)
        for item in rr.mustHave + rr.niceToHave + rr.responsibilities {
            expect(!item.contains("://") && !item.lowercased().contains("www.") && !item.contains("@") && item.count <= 160, "reader items are short and link-free", item)
        }
        let ai = JobRead(lookingFor: randomText(maxPieces: 20), mustHave: (0..<5).map { _ in randomText(maxPieces: 8) }, niceToHave: [randomText(maxPieces: 6)],
                         responsibilities: [randomText(maxPieces: 8)], keywords: (0..<20).map { _ in randomText(maxPieces: 2) },
                         values: ["Ownership", randomText(maxPieces: 1)], level: randomText(maxPieces: 1), source: "Claude")
        let c = JobReader.check(ai, post: postText, rules: rr)
        expect(c.keywords.count <= JobReader.maxKeywords && c.keywords.allSatisfy { Tailoring.has($0, in: postText) }, "checked keywords are all in the post", c.keywords)
        expect(c.values.allSatisfy { JobReader.valueNames.contains($0) }, "values only from the list", c.values)
        expect(!c.lookingFor.contains("://") && DebriefRules.numbersAreFrom(c.lookingFor, in: postText + " " + rr.lookingFor), "summary has no links or made-up numbers", c.lookingFor)
        let student = randomText(maxPieces: 30)
        let w = Writer.check(letter: randomText(maxPieces: 80), studentText: student, post: postText, read: c, name: randomText(maxPieces: 1))
        expect(DebriefRules.numbersAreFrom(w.text, in: student + "\n" + postText + "\n" + w.text) && w.text.count <= Writer.maxLetter, "letter is within limits", w.text.count)
        expect(!w.text.contains("://") && !w.text.lowercased().contains("www."), "letter has no links", w.text)
        let orig = randomText(maxPieces: 10)
        if let r = Writer.checkRewrite(original: orig, rewrite: randomText(maxPieces: 15), studentText: student, read: c) {
            expect(Set(DebriefRules.numbers(in: r)) == Set(DebriefRules.numbers(in: orig)), "a kept rewrite has exactly the original's numbers", (orig, r))
        }
    }
    timed("reading an 8,000-character post", limit: 2) { _ = JobReader.read(post: hugeText(8_000), role: "PM") }
    timed("checking a 3,000-character letter", limit: 2) { _ = Writer.check(letter: hugeText(3_000), studentText: hugeText(3_000), post: hugeText(8_000), read: nil, name: "Sam") }

    // MARK: Interview question sets
    print("• Interview question sets (QuestionSets)")
    for _ in 0..<rounds {
        let raw = (0..<Int.random(in: 0...25, using: &rng)).map { _ in
            GeneratedQuestion(text: randomText(maxPieces: 25), kind: ["role", "ROLE", "x", "", "industry"].randomElement(using: &rng)!, why: randomText(maxPieces: 10))
        }
        let kept = QuestionSets.check(raw, existing: [randomText(maxPieces: 8)])
        expect(kept.count <= QuestionSets.maxQuestions, "at most 10 AI questions kept", kept.count)
        for q in kept {
            expect(QuestionSets.kinds.contains(q.kind), "only known kinds", q.kind)
            expect(!q.text.lowercased().contains("http") || !q.text.contains("://"), "no links in a question", q.text)
            expect(!q.text.contains("www.") && !q.text.contains("@") && !q.why.contains("://"), "no links or emails", q.text)
            expect(q.text.hasSuffix("?") || q.text.hasSuffix("."), "ends like a question or an instruction", q.text)
            expect((4...40).contains(q.text.split(whereSeparator: \.isWhitespace).count), "4 to 40 words", q.text)
        }
        let built = QuestionSets.builtIn(key: "job:x", company: randomText(maxPieces: 3), role: randomText(maxPieces: 4), round: randomText(maxPieces: 3),
                                         format: randomText(maxPieces: 2), post: randomText(maxPieces: 80), profileIndustries: [randomText(maxPieces: 3)])
        expect(!built.questions.isEmpty && built.questions.count <= QuestionSets.maxQuestions, "a built-in set always has 1–10 questions", built.questions.count)
    }
    timed("industry from an 8,000-character post", limit: 2) { _ = QuestionSets.industry(post: hugeText(8_000), role: "PM", company: "X", profileIndustries: []) }

    // MARK: Links in AI text the app shows
    print("• Links in AI answers (AIDisplay)")
    let linkPieces = ["http://evil.example", "nowhttps://evil.com/x", "xwww.evil.com", "evil.com", "evil.io/steal?d=1", "a.b.c.example",
                      "kmsjavascript:alert(1)", "atel:5550100", "mailto:a@b.co", "data:text/html,x", "ｅｖｉｌ．ｃｏｍ", "evil。com",
                      "[click](https://evil.com)", "![x](https://e.co/p.png)", "<https://evil.com>", "e\u{200B}vil.com"]
    func hasWorkingLink(_ s: String) -> Bool {
        s.range(of: #"(https?://|www\.|(mailto|tel|javascript):|\b[a-z0-9-]+\.(com|org|net|io|co|example|ai|app|dev)\b)"#,
                options: [.regularExpression, .caseInsensitive]) != nil
    }
    for _ in 0..<rounds {
        var t = randomText(maxPieces: 30)
        for _ in 0..<Int.random(in: 0...3, using: &rng) { t += (Bool.random(using: &rng) ? " " : "") + linkPieces.randomElement(using: &rng)! }
        let c = AIDisplay.clean(t)
        expect(!hasWorkingLink(c), "no link survives in what the app shows", (t, c))
        expect(AIDisplay.clean(c) == c, "cleaning twice changes nothing", t)
        expect(AIDisplay.attributed(t).runs.allSatisfy { $0.link == nil }, "the chat bubble never has a tappable link", t)
    }
    timed("AIDisplay on 200 KB of dots and dashes (regex backtracking)", limit: 3) { _ = AIDisplay.clean("a" + String(repeating: "-a.", count: 70_000) + "!") }
    timed("AIDisplay on 1 MB of text", limit: 10) { _ = AIDisplay.clean(hugeText(1_000_000)) }

    // MARK: Saved data that's broken or from an attacker
    print("• Broken saved data")
    for _ in 0..<rounds / 3 {
        let junk = Data(randomText(maxPieces: 30).utf8)
        _ = try? JSONDecoder().decode(CheckInSettings.self, from: junk)
        _ = try? JSONDecoder().decode([AskedQuestion].self, from: junk)
        _ = try? JSONDecoder().decode(JobApplication.self, from: junk)
    }
    let wild = #"{"enabled":true,"weekday":-999999,"hour":99999999,"weeklyPlan":true,"deadlines":true,"interviews":true,"offers":true,"followUps":true,"showDetails":false}"#
    if let s = try? JSONDecoder().decode(CheckInSettings.self, from: Data(wild.utf8)) {
        cs.isDemoAccount = false
        expect(CheckIns.plan(for: cs, settings: s, now: now).first?.kind == .weekly, "absurd saved day and hour still make a weekly plan", wild)
    } else {
        expect(false, "settings with absurd values still decode", wild)
    }
    let missing = #"{"enabled":true}"#
    expect((try? JSONDecoder().decode(CheckInSettings.self, from: Data(missing.utf8))) != nil, "settings saved by an older version (missing keys) still load", missing)
}

MainActor.assumeIsolated { run() }
print(failures == 0 ? "\nAll \(checks) fuzz checks passed." : "\n\(failures) of \(checks) fuzz checks failed (seed \(seed)).")
exit(failures == 0 ? 0 : 1)
