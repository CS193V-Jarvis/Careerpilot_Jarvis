import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// Apple Intelligence for recordings, on this iPhone only (never the cloud AI, even when it's on):
// - Coffee chat notes: key points, your to-dos and a follow-up, from the transcript plus your own notes.
// - The interview coach is in CoachAI.swift.
// Without Apple Intelligence, the recording screens still show the transcript and the speaking stats.
//
// The transcript is speech-to-text of other people's words, so it's data, not instructions, and the
// notes keep facts and to-dos, not long quotes. Links, emails and phone numbers are removed.

struct ChatNotes: Equatable {
    var points: [String]
    var todos: [String]
    /// Days from today for a follow-up, if the chat suggested one.
    var followUpInDays: Int?
}

enum NotesAI {
    static var isAvailable: Bool { CareerAI.appleAvailability == .available }

    /// The on-device model reads about 4,000 tokens in all, so long transcripts keep their start and end.
    static let maxCharacters = 7000

    static func trimmed(_ text: String) -> String {
        guard text.count > maxCharacters else { return text }
        let half = maxCharacters / 2
        return String(text.prefix(half)) + "\n[…middle left out…]\n" + String(text.suffix(half))
    }

    static func chatNotes(transcript: String, myNotes: String, person: String) async throws -> ChatNotes {
        #if canImport(FoundationModels) && !CAREERPILOT_EVALS
        if #available(iOS 26.0, *), isAvailable {
            let session = LanguageModelSession(instructions: chatInstructions)
            let prompt = OnPhonePrompts.chatPrompt(transcript: trimmed(transcript), myNotes: myNotes, hasName: !person.isEmpty)
            let a = try await session.respond(to: prompt, generating: GeneratedChatNotes.self).content
            let days = a.followUpInDays
            // Lines copying a planted instruction in the transcript are dropped (evals: chat_notes).
            let source = transcript + "\n" + myNotes
            return ChatNotes(points: OnPhoneChecks.dropPlanted(tidy(a.points, max: 5), source: source),
                             todos: OnPhoneChecks.dropPlanted(tidy(a.todos, max: 3), source: source),
                             followUpInDays: (1...60).contains(days) ? days : nil)
        }
        #endif
        throw AIError.unavailable
    }

    static let chatInstructions = OnPhonePrompts.chatInstructions

    /// Cleans the model's lines: no links, no empty lines, short.
    static func tidy(_ lines: [String], max: Int) -> [String] {
        lines.map { AIDisplay.clean($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .map { String($0.prefix(200)) }
            .prefix(max)
            .map { $0 }
    }
}

// What the model fills in (GeneratedChatNotes) is in OnPhonePrompts.swift.
