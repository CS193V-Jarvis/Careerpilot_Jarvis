import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// The two job agents, each with its own instructions and its own checks:
//   Job Reader (JobReader.swift)  reads a post: what they're looking for, must-haves, nice-to-haves,
//                                 what you'd do, keywords, values, level. Gets only the post, company
//                                 and role, never anything about the student.
//   Writer (Writer.swift)         drafts a cover letter and rewrites resume lines for the job, from the
//                                 student's master resume and the Reader's read. Never gets the name.
// Each runs on Claude when cloud AI is on (server/agent tasks read_job, write_cover_letter,
// rewrite_lines), otherwise on Apple Intelligence on the phone, otherwise the rules alone.

enum JobAgents {
    static var aiAvailable: Bool { CloudAI.isOn || CareerAI.appleAvailability == .available }

    /// Asks the server; on failure, Apple Intelligence on the phone takes over if it can. If neither
    /// works, the server's reason is shown (an older server answers "Unknown task" for the agents).
    @MainActor
    private static func cloudThenPhone<T>(_ cloud: () async throws -> T, phone: () async throws -> T) async throws -> (T, String) {
        var cloudError: Error?
        if CloudAI.isOn {
            do { return (try await cloud(), "Claude") } catch { cloudError = error }
        }
        if CareerAI.appleAvailability == .available || cloudError == nil {
            return (try await phone(), "Apple Intelligence")
        }
        throw explain(cloudError!)
    }

    static func explain(_ error: Error) -> Error {
        let message = error.localizedDescription
        if message.contains("Unknown task") {
            return CloudAI.Failure(message: "Career Pilot’s server doesn’t have this AI agent yet. Redeploy the agent function (server/agent), then try again.")
        }
        return CloudAI.Failure(message: message)
    }
    static let maxPost = 4000

    // MARK: Job Reader

    struct ReadRequest: Encodable { let company: String; let role: String; let job: String }
    struct ReadAnswer: Decodable {
        let lookingFor: String?; let mustHave: [String]?; let niceToHave: [String]?; let responsibilities: [String]?
        let keywords: [String]?; let values: [String]?; let level: String?
    }

    @MainActor
    static func read(_ applicationID: String, store: CareerStore) async throws -> JobRead {
        guard let app = store.application(applicationID), let post = app.jobText, !post.isEmpty else { throw AIError.unavailable }
        let rules = JobReader.read(post: post, role: app.role, studentSkills: store.skills.map(\.name))
        let request = ReadRequest(company: String(app.company.prefix(60)), role: String(app.role.prefix(80)), job: String(post.prefix(maxPost)))
        let (a, source) = try await cloudThenPhone({ try await CloudAI.agent("read_job", request, as: ReadAnswer.self) },
                                                   phone: { try await readOnDevice(request) })
        let ai = JobRead(lookingFor: a.lookingFor ?? "", mustHave: a.mustHave ?? [], niceToHave: a.niceToHave ?? [],
                         responsibilities: a.responsibilities ?? [], keywords: a.keywords ?? [], values: a.values ?? [],
                         level: a.level ?? "", source: source)
        return JobReader.check(ai, post: post, rules: rules)
    }

    static var readerInstructions: String { JobAgentPrompts.readerInstructions(valueNames: JobReader.valueNames) }

    private static func readOnDevice(_ r: ReadRequest) async throws -> ReadAnswer {
        #if canImport(FoundationModels) && !CAREERPILOT_EVALS
        if #available(iOS 26.0, *), CareerAI.appleAvailability == .available {
            let session = LanguageModelSession(instructions: readerInstructions)
            let prompt = JobAgentPrompts.readerPrompt(company: r.company, role: r.role, job: r.job)
            let a = try await session.respond(to: prompt, generating: GeneratedJobRead.self).content
            return ReadAnswer(lookingFor: a.lookingFor, mustHave: a.mustHave, niceToHave: a.niceToHave,
                              responsibilities: a.responsibilities, keywords: a.keywords, values: a.values, level: a.level)
        }
        #endif
        throw AIError.unavailable
    }

    // MARK: Writer

    struct Line: Encodable { let section: String; let text: String }
    struct WriteRequest: Encodable {
        let company: String; let role: String; let job: String
        let lookingFor: String; let mustHave: [String]; let keywords: [String]
        let summary: String; let lines: [Line]; let skills: [String]; let education: String
        /// What the student learned in coffee chats at this company, with names replaced by "[their name]".
        let chatNotes: [String]
    }
    struct LetterAnswer: Decodable { let letter: String }
    struct NumberedLine: Encodable { let number: Int; let text: String }
    struct RewriteRequest: Encodable {
        let company: String; let role: String; let keywords: [String]; let mustHave: [String]
        let lines: [NumberedLine]; let skills: [String]
    }
    struct RewriteAnswer: Decodable {
        struct Item: Decodable { let number: Int; let text: String }
        let lines: [Item]
    }

    @MainActor
    private static func writeRequest(_ app: JobApplication, store: CareerStore) -> WriteRequest {
        let read = store.jobRead(for: app.id)
        return WriteRequest(company: String(app.company.prefix(60)), role: String(app.role.prefix(80)),
                            job: String((app.jobText ?? "").prefix(maxPost)),
                            lookingFor: read?.lookingFor ?? "", mustHave: read?.mustHave ?? [], keywords: read?.keywords ?? [],
                            summary: String(store.cvSummary.prefix(400)),
                            lines: store.bestLines(for: app.id, limit: 8).map { Line(section: String($0.section.prefix(60)), text: String($0.text.prefix(200))) },
                            skills: Array(store.skills.map(\.name).prefix(20)), education: String(store.educationSummary.prefix(200)),
                            chatNotes: Array(store.chatNotesForWriter(app.id).prefix(6)))
    }

    /// A cover letter for a job, checked (Writer.check). The name is filled in on the phone.
    @MainActor
    static func coverLetter(_ applicationID: String, store: CareerStore) async throws -> CoverLetterDraft {
        guard let app = store.application(applicationID) else { throw AIError.unavailable }
        let request = writeRequest(app, store: store)
        let (letter, source) = try await cloudThenPhone({ try await CloudAI.agent("write_cover_letter", request, as: LetterAnswer.self).letter },
                                                        phone: { try await letterOnDevice(request) })
        guard !letter.isEmpty else { throw AIError.unavailable }
        let insights = store.chatInsights(for: applicationID)
        let checked = Writer.check(letter: letter, studentText: store.studentText + "\n" + insights.flatMap(\.points).joined(separator: "\n"),
                                   post: app.jobText ?? "", read: store.jobRead(for: applicationID), name: store.name,
                                   contactName: insights.count == 1 ? insights[0].firstName : nil)
        return CoverLetterDraft(text: checked.text, made: Demo.today, source: source, checks: checked.checks)
    }

    /// "Make it stronger with AI" on the Resume page: one line, rewritten by the Writer with the same
    /// checks (it keeps the line's numbers and can't add skills). Not tied to a job.
    @MainActor
    static func strengthen(_ line: String, store: CareerStore) async throws -> String {
        let request = RewriteRequest(company: "", role: String(store.goalTitle.prefix(80)), keywords: [], mustHave: [],
                                     lines: [NumberedLine(number: 1, text: String(line.prefix(200)))],
                                     skills: Array(store.skills.map(\.name).prefix(20)))
        let (answer, _) = try await cloudThenPhone({ try await CloudAI.agent("rewrite_lines", request, as: RewriteAnswer.self).lines },
                                                   phone: { try await rewritesOnDevice(request) })
        guard let text = answer.first(where: { $0.number == 1 }).flatMap({
            Writer.checkRewrite(original: line, rewrite: $0.text, studentText: store.studentText, read: nil)
        }) else { throw CloudAI.Failure(message: "The AI’s version didn’t pass the checks (it can’t add numbers or skills you don’t have). Try the suggestion above.") }
        return text
    }

    static let writerInstructions = JobAgentPrompts.writerInstructions
    static let letterTask = JobAgentPrompts.letterTask
    static let rewriteTask = JobAgentPrompts.rewriteTask

    static func writerPrompt(_ r: WriteRequest) -> String {
        JobAgentPrompts.writerPrompt(role: r.role, company: r.company, job: r.job, lookingFor: r.lookingFor,
                                     mustHave: r.mustHave, keywords: r.keywords, summary: r.summary, education: r.education,
                                     skills: r.skills, lines: r.lines.map { ($0.text, $0.section) }, chatNotes: r.chatNotes)
    }

    private static func letterOnDevice(_ r: WriteRequest) async throws -> String {
        #if canImport(FoundationModels) && !CAREERPILOT_EVALS
        if #available(iOS 26.0, *), CareerAI.appleAvailability == .available {
            let session = LanguageModelSession(instructions: writerInstructions)
            return try await session.respond(to: writerPrompt(r) + "\n\n" + letterTask).content
        }
        #endif
        throw AIError.unavailable
    }

    private static func rewritesOnDevice(_ r: RewriteRequest) async throws -> [RewriteAnswer.Item] {
        #if canImport(FoundationModels) && !CAREERPILOT_EVALS
        if #available(iOS 26.0, *), CareerAI.appleAvailability == .available {
            let session = LanguageModelSession(instructions: writerInstructions)
            let prompt = """
                Role: \(r.role) at \(r.company)
                Keywords from the post: \(r.keywords.joined(separator: ", "))
                Must-haves: \(r.mustHave.joined(separator: "; "))
                The student's skills: \(r.skills.joined(separator: ", "))
                Their lines:
                \(r.lines.map { "\($0.number). \($0.text)" }.joined(separator: "\n"))

                \(rewriteTask)
                """
            let a = try await session.respond(to: prompt, generating: GeneratedRewrites.self).content
            return a.lines.map { RewriteAnswer.Item(number: $0.number, text: $0.text) }
        }
        #endif
        throw AIError.unavailable
    }
}
