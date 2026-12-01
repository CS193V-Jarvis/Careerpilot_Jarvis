import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// The interview coach's Apple Intelligence part, on this iPhone only (never the cloud AI, even when
// it's on). After each answer it reacts in a sentence, asks a follow-up like a real interviewer
// would, and scores structure and specifics. Delivery is always scored by the rules
// (CoachRules.swift), from pace, length and filler words, since the transcript can't show tone.
// Without Apple Intelligence, the rules do all of it (Interview/CoachSession.swift).

struct CoachTurn: Equatable {
    /// One or two sentences the coach says about the answer.
    var reaction: String
    /// The next question, or nil when this question is done.
    var followUp: String?
    var structure: Int
    var specifics: Int
    var weakSpots: [WeakSpot]
}

enum CoachAI {
    static var isAvailable: Bool { CareerAI.appleAvailability == .available }

    /// Most follow-ups per question, so a session stays short (3 answers in all).
    static let maxFollowUps = 2

    /// `turns`: the questions asked so far and the student's answers, oldest first.
    static func react(question: PracticeQuestion, turns: [(asked: String, answer: String)],
                      focus: [WeakSpot], followUpsLeft: Int) async throws -> CoachTurn {
        #if canImport(FoundationModels) && !CAREERPILOT_EVALS
        if #available(iOS 26.0, *), isAvailable {
            let session = LanguageModelSession(instructions: instructions)
            // The question's kind and what a good answer has (CoachRules.swift), then the question's own tip.
            let kind = QuestionKind.of(question.text, category: question.category)
            let prompt = OnPhonePrompts.coachPrompt(category: kind.label, question: question.text,
                                                    tip: kind.goodAnswer + (question.tip.isEmpty ? "" : "\nAlso: \(question.tip)"),
                                                    focus: focus.map(\.name), followUpsLeft: followUpsLeft,
                                                    turns: turns.map { ($0.asked, NotesAI.trimmed(String($0.answer.prefix(2500)))) })
            let a = try await session.respond(to: prompt, generating: GeneratedCoachTurn.self).content
            let reaction = NotesAI.tidy([a.reaction], max: 1).first ?? ""
            let follow = NotesAI.tidy([a.followUp], max: 1).first
            return CoachTurn(reaction: reaction,
                             followUp: followUpsLeft > 0 && (follow?.count ?? 0) > 8 ? follow : nil,
                             structure: CoachScores.clamp(a.structure), specifics: CoachScores.clamp(a.specifics),
                             weakSpots: OnPhoneChecks.weakSpotCodes(a.weakSpots).compactMap(WeakSpot.init(rawValue:)))
        }
        #endif
        throw AIError.unavailable
    }

    static let instructions = OnPhonePrompts.coachInstructions
}

// What the model fills in (GeneratedCoachTurn) is in OnPhonePrompts.swift.
