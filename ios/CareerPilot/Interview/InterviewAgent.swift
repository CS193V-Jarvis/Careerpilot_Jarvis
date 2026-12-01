import Foundation
import Observation
#if canImport(FoundationModels)
import FoundationModels
#endif

// The interview agent: a mock interviewer you chat with (recruiter, hiring manager, case/product
// or technical), which can also draft an answer from your own stories and resume lines.
// Which AI answers, in order:
//   1. Claude through our server (the agent function), when the cloud AI is on;
//   2. Apple Intelligence on the phone;
//   3. the built-in interviewer (InterviewBank), so it works on every iPhone.
// Drafts never invent: numbers the student didn't write become "[your number]" (checked on the
// server and again here), and crisis messages get the fixed 988 reply instead of AI.

@MainActor
@Observable
final class InterviewAgent {
    struct Message: Identifiable, Equatable {
        enum Role { case interviewer, student, note }
        let id = UUID()
        let role: Role
        let text: String
    }

    enum Source: String { case claude = "Claude", apple = "Apple Intelligence", builtIn = "Built-in questions" }

    /// Looking up how the company runs this kind of interview (the prep search; cloud AI only).
    enum CompanyState: Equatable {
        case general            // no company picked
        case needsCloud         // a company, but the cloud AI is off
        case searching
        case found              // see `prep`
        case nothingFound
    }
    private(set) var companyState: CompanyState = .general
    private(set) var prep: CloudAI.PrepAnswer?

    /// The round to search for, by interviewer.
    var round: String {
        switch persona {
        case .recruiter: "Recruiter screen"
        case .manager: "Behavioral interview with the hiring manager"
        case .caseProduct: "Product sense or case interview"
        case .technical: "Technical interview"
        }
    }

    private var prepContext: CloudAI.CompanyPrep? {
        guard let prep else { return nil }
        return .init(overview: prep.overview, tips: prep.tips.map(\.text), questions: prep.questions.map(\.text))
    }

    let persona: InterviewPersona
    let role: String
    let company: String
    let job: String
    private(set) var messages: [Message] = []
    private(set) var thinking = false
    private(set) var source: Source = .builtIn
    private(set) var finished = false
    /// Drafts by interviewer message id.
    private(set) var drafts: [UUID: DraftAnswer] = [:]
    private(set) var drafting: UUID?
    private(set) var problem: String?
    private var asked = 0

    /// Gets the company research for a round: saved for this job, or searched and saved
    /// (CareerStore.research(for:round:)), so the coach and this interview share one search.
    private let research: ((String) async -> CompanyResearch?)?

    init(persona: InterviewPersona, role: String, company: String, job: String,
         research: ((String) async -> CompanyResearch?)? = nil) {
        self.persona = persona
        self.role = role
        self.company = company
        self.job = job
        self.research = research
    }

    var lastQuestion: Message? { messages.last { $0.role == .interviewer } }

    func start() async {
        guard messages.isEmpty, !thinking else { return }
        await lookUpCompany()
        await nextTurn()
    }

    /// The company research for this round: saved for the job, or one search (it counts toward the
    /// 20 a day). Only the company, role and round name are sent for it.
    private func lookUpCompany() async {
        guard !company.isEmpty else { companyState = .general; return }
        if let research {
            companyState = .searching
            if let saved = await research(round), !saved.isEmpty {
                prep = CloudAI.PrepAnswer(saved)
                companyState = .found
            } else {
                companyState = CloudAI.isOn ? .nothingFound : .needsCloud
            }
            return
        }
        guard CloudAI.isOn else { companyState = .needsCloud; return }
        companyState = .searching
        if let found = try? await CloudAI.prep(company: company, role: role.isEmpty ? "intern" : role, round: round),
           !(found.questions.isEmpty && found.tips.isEmpty && found.sources.isEmpty) {
            prep = found
            companyState = .found
        } else {
            companyState = .nothingFound
        }
    }

    func answer(_ text: String) async {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, !thinking, !finished else { return }
        messages.append(Message(role: .student, text: t))
        if CrisisSafety.isCrisis(t) {
            messages.append(Message(role: .note, text: CrisisSafety.reply))
            finished = true
            return
        }
        await nextTurn()
    }

    /// Drafts an answer to an interviewer question, from the student's own stories and lines.
    func draft(for question: Message, stories: [Story], lines: [String], headline: String, goal: String, attempt: String) async {
        guard drafting == nil else { return }
        // A crisis message in the reply box gets the fixed reply and never reaches an AI (issue #219).
        // Not cleaned: the number check would turn 988 and 741741 into "[your number]".
        if CrisisSafety.isCrisis(attempt) {
            drafts[question.id] = Self.crisisDraft
            return
        }
        drafting = question.id
        problem = nil
        defer { drafting = nil }
        let source = ([question.text, attempt] + lines + stories.flatMap { [$0.title, $0.situation, $0.action, $0.result] }).joined(separator: " ")
        if CloudAI.isOn {
            do {
                let d = try await CloudAI.interviewDraft(
                    persona: persona.rawValue, question: question.text, role: role, company: company,
                    stories: stories.map { .init(title: $0.title, situation: $0.situation, action: $0.action, result: $0.result) },
                    lines: lines, attempt: attempt, prep: prepContext)
                if d.crisis == true { drafts[question.id] = Self.crisisDraft; return }
                drafts[question.id] = clean(DraftAnswer(answer: d.answer, story: d.story.isEmpty ? nil : d.story, tips: d.tips), source: source)
                return
            } catch {
                problem = nil // fall through to the phone
            }
        }
        #if canImport(FoundationModels) && !CAREERPILOT_EVALS
        if #available(iOS 26.0, *), CareerAI.appleAvailability == .available {
            do {
                let session = LanguageModelSession(instructions: OnPhonePrompts.draftInstructions)
                let prompt = OnPhonePrompts.draftPrompt(question: question.text,
                                                        stories: stories.map { ($0.title, $0.situation, $0.action, $0.result) },
                                                        lines: lines, attempt: attempt)
                let a = try await session.respond(to: prompt, generating: GeneratedDraftAnswer.self).content
                let titles = Set(stories.map(\.title))
                drafts[question.id] = clean(DraftAnswer(answer: a.answer, story: titles.contains(a.story) ? a.story : nil,
                                                        tips: NotesAI.tidy(a.tips, max: 3)), source: source)
                return
            } catch {}
        }
        #endif
        drafts[question.id] = InterviewBank.draft(question: question.text, persona: persona, stories: stories,
                                                  headline: headline, goal: goal, lines: lines)
    }

    /// The fixed crisis reply as a draft, word for word (CrisisSafety.swift).
    static let crisisDraft = DraftAnswer(answer: CrisisSafety.reply, story: nil, tips: [])

    // MARK: - Private

    private func clean(_ d: DraftAnswer, source: String) -> DraftAnswer {
        var out = d
        out.answer = OnPhoneChecks.placeholderInventedNumbers(AIDisplay.clean(d.answer), source: source)
        out.tips = d.tips.map(AIDisplay.clean)
        return out
    }

    private func nextTurn() async {
        thinking = true
        defer { thinking = false }
        let text = await interviewerLine()
        messages.append(Message(role: .interviewer, text: text))
        asked += 1
        if text == InterviewPersona.closing || asked > 8 { finished = true }
    }

    private func interviewerLine() async -> String {
        if CloudAI.isOn {
            let lines = messages.compactMap { m -> CloudAI.InterviewLine? in
                switch m.role {
                case .interviewer: .init(role: "assistant", content: m.text)
                case .student: .init(role: "user", content: m.text)
                case .note: nil
                }
            }
            if let text = try? await CloudAI.interview(persona: persona.rawValue, role: role, company: company, job: job,
                                                       messages: lines, prep: prepContext),
               !text.isEmpty {
                source = .claude
                return AIDisplay.clean(text)
            }
        }
        #if canImport(FoundationModels) && !CAREERPILOT_EVALS
        if #available(iOS 26.0, *), CareerAI.appleAvailability == .available {
            var turns: [(interviewer: String, student: String)] = []
            var pending: String?
            for m in messages {
                if m.role == .interviewer { pending = m.text }
                if m.role == .student, let q = pending { turns.append((q, String(m.text.prefix(1200)))); pending = nil }
            }
            let session = LanguageModelSession(instructions: OnPhonePrompts.interviewerInstructions(
                persona: persona.rawValue, role: role, company: company, reported: prep?.questions.map(\.text) ?? []))
            if let text = try? await session.respond(to: OnPhonePrompts.interviewerPrompt(turns: Array(turns.suffix(6)))).content,
               !text.isEmpty {
                source = .apple
                return AIDisplay.clean(text)
            }
        }
        #endif
        source = .builtIn
        return InterviewBank.nextTurn(persona: persona, asked: asked)
    }
}
