import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// "Write it from the job post with AI" in a cover letter draft. Claude through our server when the
// cloud AI is on, else Apple Intelligence on the phone. Either way: only the student's own facts
// (numbers they didn't write become "[your number]"), no links, and their name is filled in here,
// on the phone; it's never sent.

enum CoverLetterAI {
    /// Why the AI button can't be used for this role, or nil when it can.
    @MainActor
    static func unavailableReason(for app: JobApplication) -> String? {
        if app.jobText == nil { return "Add the job post (Profile → Resume → Draft documents → Resume for this role) to write the letter from it with AI." }
        if !CloudAI.isOn && CareerAI.appleAvailability != .available { return "Turn on the cloud AI (Profile → Where your AI runs) to write it from the job post with AI." }
        return nil
    }

    @MainActor
    static func write(for app: JobApplication, store: CareerStore) async throws -> String {
        guard let job = app.jobText else { throw AIError.unavailable }
        let lines = store.coverLetterLines(for: app, limit: 6).map(\.text)
        let stories = store.stories
        let source = ([store.cvSummary, job] + lines + stories.flatMap { [$0.situation, $0.action, $0.result] }).joined(separator: " ")
        var letter: String?
        if CloudAI.isOn {
            letter = try? await CloudAI.coverLetter(company: app.company, role: app.role, job: job, summary: store.cvSummary, lines: lines,
                                                    stories: stories.map { .init(title: $0.title, situation: $0.situation, action: $0.action, result: $0.result) })
        }
        #if canImport(FoundationModels) && !CAREERPILOT_EVALS
        if letter == nil, #available(iOS 26.0, *), CareerAI.appleAvailability == .available {
            let session = LanguageModelSession(instructions: OnPhonePrompts.coverLetterInstructions)
            let prompt = OnPhonePrompts.coverLetterPrompt(company: app.company, role: app.role, job: job, lines: lines,
                                                          stories: stories.map { "\($0.title): \($0.action). \($0.result)" })
            letter = try await session.respond(to: prompt, generating: GeneratedCoverLetter.self).content.letter
        }
        #endif
        guard let letter, !letter.isEmpty else { throw AIError.unavailable }
        let checked = OnPhoneChecks.placeholderInventedNumbers(AIDisplay.clean(letter), source: source)
        return store.name.isEmpty ? checked : checked.replacingOccurrences(of: "[Your name]", with: store.name)
    }
}
