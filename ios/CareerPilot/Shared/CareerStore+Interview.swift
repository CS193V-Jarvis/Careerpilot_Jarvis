import Foundation

// Interview practice logic, from the website's QUESTIONS, renderInterview() and the
// cpractice / cstory / caddstory actions.

extension CareerStore {
    static let questions: [PracticeQuestion] = [
        PracticeQuestion(id: "q1", category: "Behavioral", text: "Tell me about a time you led without authority.",
                         tip: "Use STAR. Spend most of the time on what you did, not the setup.", storyID: "s1"),
        PracticeQuestion(id: "q2", category: "Behavioral", text: "Tell me about a disagreement with a teammate.",
                         tip: "Show that you listened first. End with what you learned.", storyID: "s2"),
        PracticeQuestion(id: "q3", category: "Behavioral", text: "Tell me about a time you failed.",
                         tip: "Pick a real miss. Own it in one sentence, then spend the rest on the fix.", storyID: "s3"),
        PracticeQuestion(id: "q4", category: "Product sense", text: "Pick a product you love. How would you improve it?",
                         tip: "Name the user and their problem, then one change and how you’d know it worked."),
        PracticeQuestion(id: "q5", category: "Product sense", text: "Design a study app for high school students.",
                         tip: "Clarify the goal first. Pick one user group and one problem before any solutions."),
        PracticeQuestion(id: "q6", category: "Metrics", text: "How would you know if a new feature was working?",
                         tip: "One main metric, one guardrail metric, and what you’d expect to see in week one."),
        PracticeQuestion(id: "q7", category: "Metrics", text: "Daily users dropped 10% overnight. What do you do?",
                         tip: "Check that the data is real first. Then split it up: platform, region, new vs. returning users."),
    ]

    /// Question categories in the order they first appear.
    static var questionCategories: [String] {
        var seen: [String] = []
        for question in questions where !seen.contains(question.category) {
            seen.append(question.category)
        }
        return seen
    }

    var strongAnswerCount: Int {
        practice.values.filter { $0 == .strong }.count
    }

    func story(_ id: String?) -> Story? {
        guard let id else { return nil }
        return stories.first { $0.id == id }
    }

    // MARK: Actions

    /// Saves how a practice answer felt. Practicing a question also counts for its linked story.
    func rate(_ questionID: String, _ rating: PracticeRating) {
        practice[questionID] = rating
        if let storyID = CareerStore.questions.first(where: { $0.id == questionID })?.storyID,
           let i = stories.firstIndex(where: { $0.id == storyID }) {
            stories[i].practiced += 1
        }
    }

    func practiceStory(_ storyID: String) {
        guard let i = stories.firstIndex(where: { $0.id == storyID }) else { return }
        stories[i].practiced += 1
    }

    func addStory(title: String, situation: String, action: String, result: String) {
        stories.append(Story(id: "s\(Int(Date().timeIntervalSince1970))", title: title, tags: ["New"], practiced: 0,
                             situation: situation, action: action, result: result))
    }

    /// Edits a story. Its tags and how often it was practiced stay.
    func updateStory(_ storyID: String, title: String, situation: String, action: String, result: String) {
        guard let i = stories.firstIndex(where: { $0.id == storyID }), !title.isEmpty else { return }
        stories[i].title = String(title.prefix(60))
        stories[i].situation = String(situation.prefix(140))
        stories[i].action = String(action.prefix(140))
        stories[i].result = String(result.prefix(140))
    }

    /// Deletes a story. Practice questions that suggested it just stop suggesting it.
    func removeStory(_ storyID: String) {
        stories.removeAll { $0.id == storyID }
    }
}
