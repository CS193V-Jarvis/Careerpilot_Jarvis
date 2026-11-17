import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// Apple Intelligence on Home:
//   1. Today's focus: a short briefing plus up to 3 things to do, each with a button.
//   2. Suggest my top 3: task ideas from your applications and goals.
//   3. "I'm stuck": tiny first steps written for that exact task.
//   4. Worth going this week: the best Stanford event for you (uses CareerAI.topPicks).
//
// For Today's focus, the app works out the possible actions itself (follow-ups that are due,
// interviews coming up, cover letters not written, open tasks). The AI only picks among them and
// explains, so every button it shows really does something, and it can't invent a company.

// MARK: - Possible actions for Today's focus

struct FocusCandidate: Identifiable, Equatable {
    enum Action: Equatable {
        case followUp(applicationID: String)
        case prepBrief(applicationID: String)
        case coverLetter(applicationID: String)
        case stuck(taskID: String)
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
        for task in topThree where !task.done {
            list.append(FocusCandidate(id: "t-\(task.id)", text: "Finish today's task: \(task.title)",
                                       action: .stuck(taskID: task.id)))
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
    private static let coachInstructions = """
        You are Career Pilot, a warm, practical career coach in a college student's job-search app.
        Be specific and short. Use only facts from the data you're given. Never invent companies,
        people or dates.
        """

    static func dailyFocus(candidates: [FocusCandidate], context: String) async throws -> DailyFocus {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            guard !candidates.isEmpty else { return DailyFocus(summary: "", items: []) }
            let list = candidates.enumerated().map { "\($0.offset + 1). \($0.element.text)" }.joined(separator: "\n")
            let prompt = """
                Student data:
                \(context)

                Things they could do today:
                \(list)

                Pick the most important things to do today (up to 3), most urgent first, and write a short briefing.
                """
            let session = LanguageModelSession(instructions: coachInstructions)
            let answer = try await session.respond(to: prompt, generating: GeneratedFocus.self).content
            var used = Set<Int>()
            let items = answer.picks.compactMap { pick -> FocusItem? in
                let index = pick.number - 1
                guard candidates.indices.contains(index), used.insert(index).inserted else { return nil }
                return FocusItem(candidateID: candidates[index].id, title: pick.title, reason: pick.reason)
            }
            return DailyFocus(summary: answer.summary, items: Array(items.prefix(3)))
        }
        #endif
        throw AIError.unavailable
    }

    static func suggestTasks(context: String, existing: [String]) async throws -> [String] {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let prompt = """
                Student data:
                \(context)

                Tasks already on today's list: \(existing.isEmpty ? "none" : existing.joined(separator: "; ")).
                Suggest 3 different tasks for today that move their job search forward, based on their data.
                """
            let session = LanguageModelSession(instructions: coachInstructions)
            let answer = try await session.respond(to: prompt, generating: GeneratedTasks.self).content
            return answer.tasks.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        }
        #endif
        throw AIError.unavailable
    }

    static func stuckSteps(for task: String, context: String) async throws -> [String] {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let prompt = """
                Student data:
                \(context)

                The student is stuck on this task: "\(task)".
                Break it into 4 tiny, concrete steps they can start right now. The first step should take
                about 2 minutes. Mention specific companies or files from their data when it helps.
                """
            let session = LanguageModelSession(instructions: coachInstructions)
            let answer = try await session.respond(to: prompt, generating: GeneratedSteps.self).content
            return answer.steps
        }
        #endif
        throw AIError.unavailable
    }
}

// MARK: - What the model fills in

#if canImport(FoundationModels)
@available(iOS 26.0, *)
@Generable
private struct GeneratedFocus {
    @Guide(description: "One or two short sentences about what matters most today, naming companies or days")
    var summary: String

    @Guide(description: "The most important things to do today, most urgent first", .maximumCount(3))
    var picks: [GeneratedFocusPick]
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedFocusPick {
    @Guide(description: "The number of the thing from the list", .range(1...12))
    var number: Int

    @Guide(description: "A short action title starting with a verb, under 7 words")
    var title: String

    @Guide(description: "Why it matters today, under 14 words")
    var reason: String
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedTasks {
    @Guide(description: "Three tasks, each starting with a verb, under 9 words", .count(3))
    var tasks: [String]
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedSteps {
    @Guide(description: "Four tiny concrete steps, each under 14 words", .count(4))
    var steps: [String]
}
#endif
