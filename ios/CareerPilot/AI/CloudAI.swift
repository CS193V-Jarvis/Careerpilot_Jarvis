import Foundation

// Career Pilot's cloud AI: Claude (Anthropic's AI model), reached through the "agent" Neon Function
// (server/agent). The phone sends only the data a feature needs (never a prompt or instructions)
// with the signed-in account's token. The function builds the prompt, asks Claude, checks the
// answer and removes any links.
//
// It's off until the student turns it on in Profile → "Where your AI runs" (AIPrivacyCard.swift),
// because it sends their job-search data off the phone. When it's off, or a request fails, the
// app uses Apple Intelligence on the phone instead (CareerAI.swift).

enum CloudAI {
    /// The agent function for this tier (AppEnvironment).
    static let baseURL = AppEnvironment.current.agentBaseURL

    /// The student's choice, saved on this phone (UserDefaults). Off unless they turn it on.
    static let consentKey = "cloudAIConsent"
    static var isOn: Bool { UserDefaults.standard.bool(forKey: consentKey) }

    /// Who writes the AI's answers, for labels. If the cloud AI can't be reached, Apple Intelligence
    /// answers instead, so the cloud label says so.
    static var sourceName: String { isOn ? "Career Pilot cloud AI" : "Apple Intelligence" }

    /// The signed-in student's name (full and first), taken out of every request (#260, NameScrub).
    /// Kept up to date by CareerStore every time it saves, so a changed name is used right away.
    static var studentNames: [String] {
        get { namesLock.lock(); defer { namesLock.unlock() }; return _studentNames }
        set { namesLock.lock(); _studentNames = newValue; namesLock.unlock() }
    }
    private static let namesLock = NSLock()
    private static var _studentNames: [String] = []

    struct Failure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    // MARK: Requests and answers (the shapes server/agent/src/tasks.ts uses)

    struct ChatMessage: Codable { let role: String; let content: String }
    struct EventLine: Codable { let title: String; let whenText: String; let about: String }
    struct BriefEvent: Codable {
        let title: String, whenText: String, place: String, format: String
        let types: [String], details: String
    }

    struct ChatAnswer: Decodable { let text: String }
    struct PicksAnswer: Decodable {
        struct Pick: Decodable { let number: Int; let reason: String }
        let headline: String
        let picks: [Pick]
    }
    struct BriefAnswer: Decodable { let summary: String, whyForYou: String, takeaways: [String], questionToAsk: String }
    struct FocusAnswer: Decodable {
        struct Pick: Decodable { let number: Int; let title: String; let reason: String }
        let summary: String
        let picks: [Pick]
    }
    struct TasksAnswer: Decodable { let tasks: [String] }
    struct ResumeLine: Codable { let section: String; let text: String }
    struct TailorAnswer: Decodable {
        struct Line: Decodable { let number: Int; let reason: String }
        let keywords: [String]
        let lines: [Line]
        let summary: String
    }

    private struct Assistant: Encodable { let context: String; let messages: [ChatMessage] }
    private struct TopPicks: Encodable { let interests: [String]; let events: [EventLine] }
    private struct Brief: Encodable { let interests: [String]; let event: BriefEvent }
    private struct Focus: Encodable { let context: String; let candidates: [String] }
    private struct Tasks: Encodable { let context: String; let existing: [String] }
    struct PrepAnswer: Decodable {
        struct Item: Decodable, Hashable { let text: String; let source: Int }
        struct Source: Decodable, Hashable { let title: String; let url: URL; let label: String }
        let overview: String
        let tips: [Item]
        let questions: [Item]
        let sources: [Source]
    }
    private struct Prep: Encodable { let company: String; let role: String; let round: String }
    struct QuestionsRequest: Encodable {
        let company: String; let role: String; let round: String; let format: String; let industry: String; let job: String
    }
    struct QuestionsAnswer: Decodable { let questions: [GeneratedQuestion] }
    private struct Tailor: Encodable { let job: String; let summary: String; let lines: [ResumeLine] }

    /// The student's data without their name: coaching doesn't need it, so it never leaves the
    /// phone. (The server removes it again, in case an older app version sends it.) Their name
    /// anywhere else in a request is taken out in `call` (NameScrub, #260).
    static func minimized(_ context: String) -> String {
        context.replacingOccurrences(of: #"(?m)^Name: .*$"#, with: "Name: the student.", options: .regularExpression)
    }

    static func assistant(context: String, messages: [ChatMessage]) async throws -> String {
        try await call("assistant", Assistant(context: minimized(context), messages: messages), as: ChatAnswer.self).text
    }
    static func topPicks(interests: [String], events: [EventLine]) async throws -> PicksAnswer {
        try await call("top_picks", TopPicks(interests: interests, events: events), as: PicksAnswer.self)
    }
    static func brief(interests: [String], event: BriefEvent) async throws -> BriefAnswer {
        try await call("brief", Brief(interests: interests, event: event), as: BriefAnswer.self)
    }
    static func dailyFocus(context: String, candidates: [String]) async throws -> FocusAnswer {
        try await call("daily_focus", Focus(context: minimized(context), candidates: candidates), as: FocusAnswer.self)
    }
    static func suggestTasks(context: String, existing: [String]) async throws -> [String] {
        try await call("suggest_tasks", Tasks(context: minimized(context), existing: existing), as: TasksAnswer.self).tasks
    }

    /// Which master resume lines fit a job post, and a summary for it. Lines are numbered from 1 in
    /// the order sent. The server checks keywords are in the post and the summary adds no new numbers.
    static func tailor(job: String, summary: String, lines: [ResumeLine]) async throws -> TailorAnswer {
        try await call("tailor", Tailor(job: job, summary: summary, lines: Array(lines.prefix(40))), as: TailorAnswer.self)
    }

    /// Interview prep found with web search on the server's list of trusted sites. Sends only the
    /// company, role and round name. Every link is checked on the server; sources are numbered from 1
    /// and 0 means general advice.
    static func prep(company: String, role: String, round: String) async throws -> PrepAnswer {
        try await call("prep", Prep(company: company, role: role, round: round), as: PrepAnswer.self)
    }

    // MARK: Interview agent

    struct InterviewLine: Codable { let role: String; let content: String }
    struct StoryData: Encodable { let title: String; let situation: String; let action: String; let result: String }
    /// What the prep search found about how the company interviews, passed along (the server fences it).
    struct CompanyPrep: Encodable { let overview: String; let tips: [String]; let questions: [String] }
    private struct Interview: Encodable {
        let persona: String; let role: String; let company: String; let job: String; let messages: [InterviewLine]
        let prep: CompanyPrep?
    }
    private struct InterviewDraft: Encodable {
        let persona: String; let question: String; let role: String; let company: String
        let stories: [StoryData]; let lines: [String]; let attempt: String; let prep: CompanyPrep?
    }
    struct DraftAnswerBody: Decodable {
        let answer: String; let story: String; let tips: [String]
        /// The server found a crisis message: `answer` is the fixed crisis reply, to show word for word.
        var crisis: Bool? = nil
    }

    /// The mock interviewer's next turn. Sends only the role, company, job post and this conversation.
    static func interview(persona: String, role: String, company: String, job: String, messages: [InterviewLine],
                          prep: CompanyPrep? = nil) async throws -> String {
        try await call("interview", Interview(persona: persona, role: role, company: company, job: String(job.prefix(3000)),
                                              messages: Array(messages.suffix(16)), prep: prep), as: ChatAnswer.self).text
    }

    /// A drafted answer, from the student's own stories and resume lines (sent only when they ask).
    static func interviewDraft(persona: String, question: String, role: String, company: String,
                               stories: [StoryData], lines: [String], attempt: String,
                               prep: CompanyPrep? = nil) async throws -> DraftAnswerBody {
        try await call("interview_draft", InterviewDraft(persona: persona, question: question, role: role, company: company,
                                                         stories: Array(stories.prefix(12)), lines: Array(lines.prefix(40)),
                                                         attempt: String(attempt.prefix(2000)), prep: prep), as: DraftAnswerBody.self)
    }


    // MARK: Interview coach

    struct CoachTurnData: Codable { let asked: String; let answer: String }
    /// Everything the coach gets for one question. Sent only during a coaching session the student started.
    struct CoachRequest: Encodable {
        let question: String; let category: String; let tip: String
        let company: String; let role: String; let job: String; let prep: CompanyPrep?
        let focus: [String]; let stories: [StoryData]; let lines: [String]
        let turns: [CoachTurnData]
        var followUpsLeft = 0
    }
    struct CoachTurnAnswer: Decodable {
        let reaction: String; let followUp: String; let structure: Int; let specifics: Int; let weakSpots: [String]
        var crisis: Bool? = nil
    }
    struct CoachReviewAnswer: Decodable {
        let strengths: [String]; let topFix: String; let stronger: String; let structure: Int; let specifics: Int
        var crisis: Bool? = nil
    }

    /// The coach's reaction to the latest answer and its follow-up, from Claude with the job and company in view.
    static func coachTurn(_ request: CoachRequest) async throws -> CoachTurnAnswer {
        try await call("coach_turn", request, as: CoachTurnAnswer.self)
    }

    /// After the question: strengths, the one fix, and a stronger answer built from the student's own facts.
    static func coachReview(_ request: CoachRequest) async throws -> CoachReviewAnswer {
        try await call("coach_review", request, as: CoachReviewAnswer.self)
    }

    /// Interview questions for a role, industry and round (QuestionAI.swift). Nothing about the student.
    static func interviewQuestions(_ request: QuestionsRequest) async throws -> [GeneratedQuestion] {
        try await call("interview_questions", request, as: QuestionsAnswer.self).questions
    }

    /// The job agents' tasks (JobAgents.swift): read_job, write_cover_letter, rewrite_lines.
    static func agent<Body: Encodable, Answer: Decodable>(_ task: String, _ body: Body, as: Answer.Type) async throws -> Answer {
        try await call(task, body, as: Answer.self)
    }

    // MARK: Calling the function

    private struct ErrorBody: Decodable { let error: String }

    private static func call<Body: Encodable, Answer: Decodable>(_ task: String, _ body: Body, as: Answer.Type) async throws -> Answer {
        let token = try await AuthToken.current()
        var request = URLRequest(url: baseURL.appending(path: "ai/\(task)"))
        request.httpMethod = "POST"
        request.timeoutInterval = 50
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        // The student's name is taken out of every piece of text, not only the "Name:" line (#260).
        request.httpBody = NameScrub.scrubJSON(try JSONEncoder().encode(body), names: studentNames)
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else {
            let message = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error
            throw Failure(message: message ?? "Career Pilot's cloud AI isn't answering (\(status)).")
        }
        return try JSONDecoder().decode(Answer.self, from: data)
    }
}
