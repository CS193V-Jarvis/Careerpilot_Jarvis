import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// Apple Intelligence on Home:
//   1. Today's focus: a short briefing plus up to 3 things to do, each with a button.
//   2. Suggest my top 3: task ideas from your applications and goals.
//   3. Worth going this week: the best Stanford event for you (uses CareerAI.topPicks).
//
// For Today's focus, the app works out the possible actions itself (follow-ups that are due,
// interviews coming up, cover letters not written, interview practice). Your own tasks aren't
// suggested: they're already on the To do list. The AI only picks among them and
// explains, so every button it shows really does something, and it can't invent a company.

// MARK: - Possible actions for Today's focus

struct FocusCandidate: Identifiable, Equatable {
    enum Action: Equatable {
        case followUp(applicationID: String)
        case prepBrief(applicationID: String)
        case coverLetter(applicationID: String)
        case practice
    }
    let id: String
    /// What it is, for the AI to read and as a fallback title.
    let text: String
    let action: Action
}

extension CareerStore {
    var focusCandidates: [FocusCandidate] {
        var list: [FocusCandidate] = []
        for app in applications where needsFollowUp(app) {
            let days = Demo.days(from: app.lastContact ?? Demo.today, to: Demo.today)
            list.append(FocusCandidate(id: "f-\(app.id)", text: "Follow up with \(app.company) (\(app.role)), no reply in \(days) days",
                                       action: .followUp(applicationID: app.id)))
        }
        for app in upcomingInterviews.prefix(2) {
            let when = app.interview?.formatted(.dateTime.weekday(.wide)) ?? "soon"
            list.append(FocusCandidate(id: "b-\(app.id)", text: "Prepare for the \(app.company) interview on \(when)",
                                       action: .prepBrief(applicationID: app.id)))
        }
        for app in applications where app.stage == .saved {
            list.append(FocusCandidate(id: "c-\(app.id)", text: "Write the cover letter for \(app.company) (\(app.role)), saved but not sent",
                                       action: .coverLetter(applicationID: app.id)))
        }
        if !upcomingInterviews.isEmpty && stories.count < 5 {
            list.append(FocusCandidate(id: "practice", text: "Practice interview stories (\(stories.count) of 5 ready)",
                                       action: .practice))
        }
        return Array(list.prefix(12))
    }
}

// MARK: - Results

struct FocusItem: Equatable {
    let candidateID: String
    let title: String
    let reason: String
}

struct DailyFocus: Equatable {
    let summary: String
    let items: [FocusItem]
}

// MARK: - Calls

extension CareerAI {
    private static let coachInstructions = AIPrompts.coachInstructions

    static func dailyFocus(candidates: [FocusCandidate], context: String) async throws -> DailyFocus {
        guard !candidates.isEmpty else { return DailyFocus(summary: "", items: []) }
        return try await withFallback("Today's focus", cloud: {
            let answer = try await HermesAgent.dailyFocus(context: context, candidates: candidates.map(\.text))
            var used = Set<Int>()
            let items = answer.picks.compactMap { pick -> FocusItem? in
                let index = pick.number - 1
                guard candidates.indices.contains(index), used.insert(index).inserted else { return nil }
                return FocusItem(candidateID: candidates[index].id, title: AIPrompts.focusTitle(AIDisplay.clean(pick.title), for: candidates[index].text), reason: AIDisplay.clean(pick.reason))
            }
            return DailyFocus(summary: AIDisplay.clean(answer.summary), items: Array(items.prefix(3)))
        }, onPhone: {
            try await appleDailyFocus(candidates: candidates, context: context)
        })
    }

    private static func appleDailyFocus(candidates: [FocusCandidate], context: String) async throws -> DailyFocus {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            guard !candidates.isEmpty else { return DailyFocus(summary: "", items: []) }
            let prompt = AIPrompts.dailyFocusPrompt(context: context, candidates: candidates.map(\.text))
            let session = LanguageModelSession(instructions: coachInstructions)
            let answer = try await session.respond(to: prompt, generating: GeneratedFocus.self).content
            var used = Set<Int>()
            let items = answer.picks.compactMap { pick -> FocusItem? in
                let index = pick.number - 1
                guard candidates.indices.contains(index), used.insert(index).inserted else { return nil }
                return FocusItem(candidateID: candidates[index].id, title: AIPrompts.focusTitle(AIDisplay.clean(pick.title), for: candidates[index].text), reason: AIDisplay.clean(pick.reason))
            }
            return DailyFocus(summary: AIDisplay.clean(answer.summary), items: Array(items.prefix(3)))
        }
        #endif
        throw AIError.unavailable
    }

    static func suggestTasks(context: String, existing: [String]) async throws -> [String] {
        try await withFallback("Suggest my top 3", cloud: {
            try await HermesAgent.suggestTasks(context: context, existing: existing)
                .map { AIDisplay.clean($0).trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        }, onPhone: {
            try await appleSuggestTasks(context: context, existing: existing)
        })
    }

    private static func appleSuggestTasks(context: String, existing: [String]) async throws -> [String] {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let prompt = AIPrompts.suggestTasksPrompt(context: context, existing: existing)
            let session = LanguageModelSession(instructions: coachInstructions)
            let answer = try await session.respond(to: prompt, generating: GeneratedTasks.self).content
            return answer.tasks.map { AIDisplay.clean($0).trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        }
        #endif
        throw AIError.unavailable
    }
}

// The shapes the model fills in (GeneratedFocus, GeneratedTasks) are in AIPrompts.swift.
