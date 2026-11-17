import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// Apple Intelligence, through Apple's Foundation Models framework.
//
// The AI model runs on the iPhone itself: free, private (nothing leaves the phone) and it works
// offline. It needs iOS 26 and a phone with Apple Intelligence turned on (iPhone 15 Pro or newer).
// On other phones `availability` says why, and the app just leaves the AI parts out.
//
// The app uses it in two places:
//   1. Top picks: picks 3 of the matching events for you, with a one-line reason each.
//   2. Event briefs: turns a long event description into a short summary, why it fits you,
//      what you'd get out of going, and a question to ask.
//
// Results come back as Swift structs (not free text) using @Generable, so the screens can lay
// them out cleanly. The rest of the app only sees the plain structs below.

enum AIAvailability: Equatable {
    case available
    case unavailable(String)
}

struct EventBriefResult: Equatable {
    let summary: String
    let whyForYou: String
    let takeaways: [String]
    let questionToAsk: String
}

struct TopPick: Equatable {
    let eventID: Int
    let reason: String
}

struct TopPicksResult: Equatable {
    let headline: String
    let picks: [TopPick]
}

enum CareerAI {
    static var availability: AIAvailability {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available:
                return .available
            case .unavailable(let reason):
                switch reason {
                case .deviceNotEligible:
                    return .unavailable("This iPhone doesn’t support Apple Intelligence.")
                case .appleIntelligenceNotEnabled:
                    return .unavailable("Turn on Apple Intelligence in Settings to get AI picks and summaries.")
                case .modelNotReady:
                    return .unavailable("Apple Intelligence is still getting ready. Try again in a few minutes.")
                @unknown default:
                    return .unavailable("Apple Intelligence isn’t available right now.")
                }
            }
        }
        #endif
        return .unavailable("AI picks and summaries need iOS 26 and Apple Intelligence.")
    }

    private static let instructions = """
        You help a college student find campus events that fit their career interests, and get \
        the most out of going. Be specific to the events you are given. Never invent facts that \
        aren't in the text, such as names, times, places or prices. Use plain, friendly language \
        and keep every answer short.
        """

    /// Picks the 3 events that fit best, from up to 15 candidates.
    static func topPicks(from candidates: [MatchedEvent], interests: [String]) async throws -> TopPicksResult {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let list = Array(candidates.prefix(15))
            let lines = list.enumerated().map { index, match in
                let event = match.event
                let about = [event.kind, event.subjects.first].compactMap { $0 }.joined(separator: ", ")
                return "\(index + 1). \(event.title) (\(event.whenText); \(about))"
            }
            let prompt = """
                The student is interested in: \(interests.joined(separator: ", ")).
                Upcoming events that match:
                \(lines.joined(separator: "\n"))
                Pick the 3 events that would help this student most with their interests.
                """
            let session = LanguageModelSession(instructions: instructions)
            let answer = try await session.respond(to: prompt, generating: GeneratedTopPicks.self).content
            // Keep only numbers that exist, once each, in case the model repeats one.
            var used = Set<Int>()
            let picks = answer.picks.compactMap { pick -> TopPick? in
                let index = pick.number - 1
                guard list.indices.contains(index), used.insert(index).inserted else { return nil }
                return TopPick(eventID: list[index].event.id, reason: pick.reason)
            }
            return TopPicksResult(headline: answer.headline, picks: picks)
        }
        #endif
        throw AIError.unavailable
    }

    /// A short briefing for one event.
    static func brief(for event: CampusEvent, interests: [String]) async throws -> EventBriefResult {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            // The on-device model reads about 4,000 tokens at once, so long descriptions are cut short.
            let details = String(event.details.prefix(1500))
            let prompt = """
                The student is interested in: \(interests.joined(separator: ", ")).
                Event: \(event.title)
                When: \(event.whenText)
                Where: \(event.place) (\(event.format.rawValue))
                Type: \(event.types.joined(separator: ", "))
                Description: \(details.isEmpty ? "No description given." : details)
                """
            let session = LanguageModelSession(instructions: instructions)
            let answer = try await session.respond(to: prompt, generating: GeneratedBrief.self).content
            return EventBriefResult(summary: answer.summary, whyForYou: answer.whyForYou,
                                    takeaways: answer.takeaways, questionToAsk: answer.questionToAsk)
        }
        #endif
        throw AIError.unavailable
    }

    /// A readable reason for an Apple Intelligence error, for showing on screen.
    static func describe(_ error: Error) -> String {
        // A known simulator problem: Apple's model reports it's available, but every request fails
        // with this internal error, often when the simulator's iOS version doesn't match the Mac's
        // macOS version. Real iPhones don't have it.
        if String(reflecting: error).contains("ModelManagerError Code=1026") {
            #if targetEnvironment(simulator)
            return "Apple Intelligence isn’t working in this simulator. Use a simulator whose iOS version matches your Mac’s macOS version, restart the Mac, or try on a real iPhone 15 Pro or newer."
            #else
            return "Apple Intelligence’s model isn’t ready on this iPhone. Restart the phone, or turn Apple Intelligence off and on in Settings."
            #endif
        }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), let generation = error as? LanguageModelSession.GenerationError {
            switch generation {
            case .exceededContextWindowSize:
                return "the request was too long for the on-device model."
            case .assetsUnavailable:
                return "Apple Intelligence’s model isn’t downloaded yet. Keep the phone on Wi-Fi and charging, then try again."
            case .guardrailViolation:
                return "Apple’s safety filter blocked this request."
            case .unsupportedLanguageOrLocale:
                return "Apple Intelligence doesn’t support this phone’s language or region. Check Settings → Apple Intelligence & Siri → Language."
            case .rateLimited:
                return "too many requests at once. Wait a moment and try again."
            case .concurrentRequests:
                return "it was already answering something. Try again in a moment."
            default:
                return (generation.errorDescription ?? String(describing: generation))
                    + (generation.failureReason.map { " (\($0))" } ?? "")
            }
        }
        #endif
        if let local = error as? LocalizedError, let text = local.errorDescription { return text }
        return String(describing: error)
    }

    /// Loads the model ahead of time so the first answer comes back faster.
    static func prewarm() {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), case .available = availability {
            LanguageModelSession(instructions: instructions).prewarm()
        }
        #endif
    }
}

enum AIError: LocalizedError {
    case unavailable
    var errorDescription: String? { "Apple Intelligence isn’t available on this iPhone." }
}

// MARK: - What the model fills in

#if canImport(FoundationModels)
@available(iOS 26.0, *)
@Generable
private struct GeneratedTopPicks {
    @Guide(description: "A short, friendly line about the student's week of events, under 12 words")
    var headline: String

    @Guide(description: "The 3 best events for this student", .count(3))
    var picks: [GeneratedPick]
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedPick {
    @Guide(description: "The event's number from the list", .range(1...15))
    var number: Int

    @Guide(description: "Why this event fits the student's interests, under 15 words")
    var reason: String
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedBrief {
    @Guide(description: "What happens at this event, in one or two plain sentences")
    var summary: String

    @Guide(description: "One sentence on why it fits the student, naming one of their interests")
    var whyForYou: String

    @Guide(description: "Three things the student could get out of going, under 10 words each", .count(3))
    var takeaways: [String]

    @Guide(description: "One thoughtful question the student could ask the speaker or organizers")
    var questionToAsk: String
}
#endif
