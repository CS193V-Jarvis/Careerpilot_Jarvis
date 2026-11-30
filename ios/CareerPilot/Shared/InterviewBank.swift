import Foundation

// The interview agent's built-in side (Interview/InterviewAgentView.swift): the four interviewers,
// their questions, and answer drafts built from the student's own stories. Used when neither
// Claude nor Apple Intelligence is available, so a mock interview works on every iPhone.
// Plain code, checked by npm run store:check.

enum InterviewPersona: String, CaseIterable, Identifiable, Codable {
    case recruiter, manager, caseProduct = "case", technical

    var id: String { rawValue }

    var name: String {
        switch self {
        case .recruiter: "Recruiter screen"
        case .manager: "Hiring manager"
        case .caseProduct: "Case / product"
        case .technical: "Technical"
        }
    }

    var about: String {
        switch self {
        case .recruiter: "Tell me about yourself, why this company, what you're looking for."
        case .manager: "Behavioral questions, and digs into your stories."
        case .caseProduct: "Product sense, metrics and business cases."
        case .technical: "Role-specific technical questions, talked through."
        }
    }

    var symbol: String {
        switch self {
        case .recruiter: "phone"
        case .manager: "person.crop.rectangle"
        case .caseProduct: "chart.bar.doc.horizontal"
        case .technical: "chevron.left.forwardslash.chevron.right"
        }
    }

    /// The built-in questions, in order.
    var questions: [String] {
        switch self {
        case .recruiter: [
            "Tell me about yourself.",
            "What interests you about this role?",
            "Why this company?",
            "What are you looking for in your next role?",
            "What's your timeline, and when could you start?",
            "What questions do you have for me?",
        ]
        case .manager: [
            "Tell me about a time you led without formal authority.",
            "Tell me about a time you disagreed with a teammate. What happened?",
            "Tell me about a time you failed, and what you did next.",
            "Describe a project you're proud of. What was your part?",
            "Tell me about a time you had to learn something quickly.",
            "How do you decide what to work on when everything feels urgent?",
        ]
        case .caseProduct: [
            "Pick a product you use every day. How would you improve it?",
            "Daily active users dropped 10% overnight. What do you check first?",
            "How would you know if a new feature was working?",
            "Design an app to help first-year students find study groups.",
            "Should a coffee chain launch a subscription? How would you decide?",
            "Estimate how many people use a campus library on a weekday.",
        ]
        case .technical: [
            "Walk me through a technical project you're proud of. What choices did you make?",
            "Explain a concept from your field to someone who isn't technical.",
            "Something you built is suddenly slow. How do you find out why?",
            "Tell me about a bug or problem that took you a long time to solve.",
            "How do you test that your work is correct?",
            "What would you want to learn in your first month here?",
        ]
        }
    }

    static let closing = "That's all my questions. Thanks for your time today. You can ask for help with any answer above, or start again."
}

/// A drafted answer the student could give.
struct DraftAnswer: Equatable {
    var answer: String
    /// The title of the student's story it used, if any.
    var story: String?
    var tips: [String]
}

enum InterviewBank {
    /// The interviewer's next line without AI: a short thanks, then the next question, then the closing.
    static func nextTurn(persona: InterviewPersona, asked: Int) -> String {
        let questions = persona.questions
        guard asked < questions.count else { return InterviewPersona.closing }
        return asked == 0 ? "Hi, thanks for making time today. \(questions[0])" : "Thanks. \(questions[asked])"
    }

    /// An answer built from the student's own words, with [brackets] for what they should fill in.
    static func draft(question: String, persona: InterviewPersona, stories: [Story], headline: String,
                      goal: String, lines: [String]) -> DraftAnswer {
        let q = question.lowercased()
        if q.contains("about yourself") || q.contains("looking for") {
            let me = headline.isEmpty ? "[who you are in one line]" : lowerFirst(headline)
            let did = lines.first.map { lowerFirst($0) } ?? "[one thing you did that you're proud of]"
            let want = goal.isEmpty ? "[the role you want]" : lowerFirst(goal)
            return DraftAnswer(answer: "Sure. I'm \(me). Most recently, I \(stripI(did)). I'm looking for \(want), because [why it matters to you].",
                               story: nil, tips: ["Keep it under a minute: now, then what you've done, then what's next."])
        }
        if persona == .caseProduct {
            return DraftAnswer(answer: "Let me make sure I understand the goal first: [restate it]. I'd start by asking who the user is and what problem matters most. Then I'd look at [two or three options], pick one based on [a clear reason], and measure success with [one main metric].",
                               story: nil, tips: ["Say your structure out loud before the details.", "Ask one clarifying question first."])
        }
        guard let story = bestStory(for: question, in: stories) else {
            return DraftAnswer(answer: "In [the situation], I was responsible for [your part]. I [two or three things you did]. As a result, [what changed, with a number if you have one]. What I learned was [one lesson].",
                               story: nil, tips: ["Add a story in your story bank, and I can draft from it."])
        }
        let situation = story.situation.isEmpty ? "[the situation]" : sentence(story.situation)
        let action = story.action.isEmpty ? "[what you did]" : stripI(lowerFirst(story.action))
        let result = story.result.isEmpty ? "[what changed]" : lowerFirst(story.result)
        return DraftAnswer(answer: "\(situation) I \(action). As a result, \(result). What I learned was [one lesson you'd take to this role].",
                           story: story.title,
                           tips: ["Spend most of the time on what you did, not the setup.", "End with the result and what you learned."])
    }

    /// The story whose words overlap the question most; the first story if none do.
    static func bestStory(for question: String, in stories: [Story]) -> Story? {
        let q = words(question)
        return stories.max { score($0, q) < score($1, q) }
    }

    /// Words count as the same when their first 4 letters match ("failed", "failure"), and tags count double.
    private static func score(_ s: Story, _ q: Set<String>) -> Int {
        let body = words("\(s.title) \(s.situation) \(s.action) \(s.result)")
        let tags = Set(s.tags.flatMap { words($0) })
        return q.filter { body.contains($0) }.count + q.filter { tags.contains($0) }.count * 2
    }

    /// Lowercase word stems (first 4 letters), without common question words.
    static func words(_ text: String) -> Set<String> {
        let stop: Set<String> = ["tell", "me", "about", "a", "the", "time", "you", "your", "what", "and", "how", "did", "do", "when", "with", "to", "of", "in", "it", "is", "i", "that", "this", "were", "was"]
        return Set(text.lowercased().split { !$0.isLetter }.map(String.init).filter { $0.count > 2 && !stop.contains($0) }
            .map { String($0.prefix(4)) })
    }

    private static func lowerFirst(_ s: String) -> String {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "."))
        guard let first = t.first else { return t }
        // Keep "I", acronyms and names as they are.
        if t.count > 1, t[t.index(after: t.startIndex)].isUppercase { return t }
        return first.lowercased() + t.dropFirst()
    }

    private static func stripI(_ s: String) -> String {
        s.hasPrefix("i ") ? String(s.dropFirst(2)) : s.hasPrefix("I ") ? String(s.dropFirst(2)) : s
    }

    private static func sentence(_ s: String) -> String {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.hasSuffix(".") ? t : t + "."
    }
}
