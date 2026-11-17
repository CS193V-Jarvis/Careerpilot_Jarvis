import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// The app's AI: Career Pilot's cloud AI (the team's Hermes Agent, HermesAgent.swift) when the
// student has turned it on, and Apple Intelligence on the phone otherwise, or whenever the cloud
// AI fails.
//
// Apple Intelligence runs on the iPhone itself: free, private (nothing leaves the phone) and it
// works offline. It needs iOS 26 and a phone with Apple Intelligence turned on (iPhone 15 Pro or
// newer). With neither, `availability` says why, and the app just leaves the AI parts out.
//
// This file covers two features:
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
    /// Whether the AI parts can show: the cloud AI is on, or Apple Intelligence works here.
    static var availability: AIAvailability {
        HermesAgent.isOn ? .available : appleAvailability
    }

    static var appleAvailability: AIAvailability {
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

    private static let instructions = AIPrompts.eventInstructions

    /// Runs `cloud` when the cloud AI is on. If it fails and Apple Intelligence works here, falls
    /// back to `onPhone`; otherwise the cloud error is shown.
    static func withFallback<T>(_ feature: String, cloud: () async throws -> T,
                                onPhone: () async throws -> T) async throws -> T {
        if HermesAgent.isOn {
            do {
                return try await cloud()
            } catch where appleAvailability == .available {
                print("[CareerAI] \(feature): cloud AI failed, using Apple Intelligence. \(error.localizedDescription)")
            }
        }
        return try await onPhone()
    }

    /// Picks the 3 events that fit best, from up to 15 candidates.
    static func topPicks(from candidates: [MatchedEvent], interests: [String]) async throws -> TopPicksResult {
        let list = Array(candidates.prefix(15))
        let lines = list.map { match in
            let event = match.event
            let about = [event.kind, event.subjects.first].compactMap { $0 }.joined(separator: ", ")
            return AIPrompts.EventLine(title: event.title, whenText: event.whenText, about: about)
        }
        /// Keep only numbers that exist, once each, in case the model repeats one.
        func picks(_ raw: [(number: Int, reason: String)]) -> [TopPick] {
            var used = Set<Int>()
            return raw.compactMap { pick in
                let index = pick.number - 1
                guard list.indices.contains(index), used.insert(index).inserted else { return nil }
                return TopPick(eventID: list[index].event.id, reason: AIDisplay.clean(pick.reason))
            }
        }
        return try await withFallback("Top picks", cloud: {
            let answer = try await HermesAgent.topPicks(interests: interests, events: lines.map {
                HermesAgent.EventLine(title: $0.title, whenText: $0.whenText, about: $0.about)
            })
            return TopPicksResult(headline: AIDisplay.clean(answer.headline),
                                  picks: picks(answer.picks.map { ($0.number, $0.reason) }))
        }, onPhone: {
            try await appleTopPicks(lines: lines, interests: interests, picks: picks)
        })
    }

    private static func appleTopPicks(lines: [AIPrompts.EventLine], interests: [String],
                                      picks: ([(number: Int, reason: String)]) -> [TopPick]) async throws -> TopPicksResult {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let prompt = AIPrompts.topPicksPrompt(interests: interests, events: lines)
            let session = LanguageModelSession(instructions: instructions)
            let answer = try await session.respond(to: prompt, generating: GeneratedTopPicks.self).content
            return TopPicksResult(headline: AIDisplay.clean(answer.headline),
                                  picks: picks(answer.picks.map { ($0.number, $0.reason) }))
        }
        #endif
        throw AIError.unavailable
    }

    /// A short briefing for one event.
    static func brief(for event: CampusEvent, interests: [String]) async throws -> EventBriefResult {
        try await withFallback("Event brief", cloud: {
            let answer = try await HermesAgent.brief(interests: interests, event: HermesAgent.BriefEvent(
                title: event.title, whenText: event.whenText, place: event.place, format: event.format.rawValue,
                types: event.types, details: String(event.details.prefix(AIPrompts.maxDetails))))
            return EventBriefResult(summary: AIDisplay.clean(answer.summary), whyForYou: AIDisplay.clean(answer.whyForYou),
                                    takeaways: answer.takeaways.map(AIDisplay.clean),
                                    questionToAsk: AIDisplay.clean(answer.questionToAsk))
        }, onPhone: {
            try await appleBrief(for: event, interests: interests)
        })
    }

    private static func appleBrief(for event: CampusEvent, interests: [String]) async throws -> EventBriefResult {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let prompt = AIPrompts.briefPrompt(interests: interests, title: event.title, whenText: event.whenText,
                                               place: event.place, format: event.format.rawValue,
                                               types: event.types, details: event.details)
            let session = LanguageModelSession(instructions: instructions)
            let answer = try await session.respond(to: prompt, generating: GeneratedBrief.self).content
            // No AI text the app shows may contain a working link (AIDisplay.swift).
            return EventBriefResult(summary: AIDisplay.clean(answer.summary), whyForYou: AIDisplay.clean(answer.whyForYou),
                                    takeaways: answer.takeaways.map(AIDisplay.clean),
                                    questionToAsk: AIDisplay.clean(answer.questionToAsk))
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
        if #available(iOS 26.0, *), case .available = appleAvailability {
            LanguageModelSession(instructions: instructions).prewarm()
        }
        #endif
    }
}

enum AIError: LocalizedError {
    case unavailable
    var errorDescription: String? { "Apple Intelligence isn’t available on this iPhone." }
}

// The shapes the model fills in (GeneratedTopPicks, GeneratedBrief) are in AIPrompts.swift.
