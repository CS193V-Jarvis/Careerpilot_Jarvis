import Foundation

// Interview practice logic, from the website's QUESTIONS, renderInterview() and the
// cpractice / cstory / caddstory actions.

// Which questions someone sees: the general ones, plus a set for each field they picked on the
// interests screen (InterestCatalog), plus product questions for product-type areas. Ratings are
// saved by question id, so never change or reuse an id; to retire a question, delete it.

/// One question for the AI-free prep brief and the Interview tab.
private func question(_ id: String, _ category: String, _ text: String, _ tip: String,
                      story: String? = nil) -> PracticeQuestion {
    PracticeQuestion(id: id, category: category, text: text, tip: tip, storyID: story)
}

extension CareerStore {
    /// For everyone. The story links point at the demo's stories; other accounts' stories have other ids.
    static let generalQuestions: [PracticeQuestion] = [
        question("q-why", "Behavioral", "Why do you want this role?",
                 "Connect one thing about the role to one thing you’ve done. Keep it under a minute."),
        question("q1", "Behavioral", "Tell me about a time you led without authority.",
                 "Use STAR. Spend most of the time on what you did, not the setup.", story: "s1"),
        question("q2", "Behavioral", "Tell me about a disagreement with a teammate.",
                 "Show that you listened first. End with what you learned.", story: "s2"),
        question("q3", "Behavioral", "Tell me about a time you failed.",
                 "Pick a real miss. Own it in one sentence, then spend the rest on the fix.", story: "s3"),
    ]

    /// Areas that get the product questions (InterestCatalog ids).
    static let productAreas: Set<String> = ["product", "analytics", "data", "uxdesign", "startups", "edtech", "healthtech"]

    static let productQuestions: [PracticeQuestion] = [
        question("q4", "Product sense", "Pick a product you love. How would you improve it?",
                 "Name the user and their problem, then one change and how you’d know it worked."),
        question("q5", "Product sense", "Design a study app for high school students.",
                 "Clarify the goal first. Pick one user group and one problem before any solutions."),
        question("q6", "Metrics", "How would you know if a new feature was working?",
                 "One main metric, one guardrail metric, and what you’d expect to see in week one."),
        question("q7", "Metrics", "Daily users dropped 10% overnight. What do you do?",
                 "Check that the data is real first. Then split it up: platform, region, new vs. returning users."),
    ]

    /// One set per interest field, titled with the field's name.
    static func fieldQuestions(_ field: InterestField) -> [PracticeQuestion] {
        let c = field.name
        switch field {
        case .stem: return [
            question("stem1", c, "Walk me through a technical project you’re proud of.",
                     "Say what it does in one sentence, then your part, one hard choice, and the result."),
            question("stem2", c, "Tell me about a bug or problem that took you a long time to solve.",
                     "Show how you narrowed it down step by step, not just the fix."),
            question("stem3", c, "Explain something technical you know well to someone outside your field.",
                     "Start with why it matters, use one everyday comparison, and skip the jargon."),
        ]
        case .business: return [
            question("biz1", c, "Tell me about a time you used numbers to make a decision.",
                     "Name the decision, the one number that mattered most, and what happened."),
            question("biz2", c, "Estimate how many coffee shops there are in San Francisco.",
                     "Say your assumptions out loud, round freely, and sanity-check the answer at the end."),
            question("biz3", c, "Pick a company you admire. What should it do next?",
                     "One clear recommendation, two reasons, and one risk you’d watch."),
        ]
        case .health: return [
            question("health1", c, "Why do you want to work in health care?",
                     "Use one real moment that shaped you, then connect it to this role."),
            question("health2", c, "Tell me about a time you supported someone who was stressed or upset.",
                     "Focus on how you listened and what you did, and keep their privacy."),
            question("health3", c, "What would you do if you saw a colleague skip a safety step?",
                     "Patient safety comes first. Say how you’d raise it respectfully and who you’d tell."),
        ]
        case .design: return [
            question("design1", c, "Walk me through a project in your portfolio.",
                     "The problem, who it was for, one decision you changed after feedback, and the result."),
            question("design2", c, "Tell me about feedback on your work you disagreed with.",
                     "Show you took it seriously, what you tested, and where you landed."),
            question("design3", c, "How do you know a design is working?",
                     "Name who you’d watch use it and one thing you’d measure."),
        ]
        case .media: return [
            question("media1", c, "Pitch me a story you’d like to work on.",
                     "Who it’s for, why now, and the first person you’d talk to. Under a minute."),
            question("media2", c, "Tell me about a time you worked to a tight deadline.",
                     "Say what you cut, what you kept, and how you checked your facts."),
            question("media3", c, "Explain a complicated topic to a general audience.",
                     "Lead with what it means for the reader, then one example."),
        ]
        case .law: return [
            question("law1", c, "Why this area of law or policy?",
                     "Tie it to something you’ve worked on or seen, not just an interest."),
            question("law2", c, "Argue the other side of an issue you care about.",
                     "Give the strongest version of the view you disagree with, fairly."),
            question("law3", c, "How would you research a question you know nothing about?",
                     "Where you’d start, how you’d judge sources, and when you’d ask for help."),
        ]
        case .education: return [
            question("edu1", c, "How would you help a student who’s stuck on a hard idea?",
                     "Find out what they already understand first, then try one new way in."),
            question("edu2", c, "Tell me about your research or a project you dug deep on.",
                     "Your question, your method in one sentence, what you found, and what’s next."),
            question("edu3", c, "What do you do when a group isn’t engaged?",
                     "Give a real example and one change you made that worked."),
        ]
        case .impact: return [
            question("impact1", c, "Why this cause?",
                     "Be specific and personal, and connect it to what this organization does."),
            question("impact2", c, "Tell me about working with people whose background was different from yours.",
                     "Show what you learned from them, not just that you helped."),
            question("impact3", c, "How would you know if a program was making a difference?",
                     "Name who it’s for, one outcome you’d track, and how you’d hear from them."),
        ]
        }
    }

    /// Every question, to find one by id.
    static let allQuestions: [PracticeQuestion] =
        CareerStore.generalQuestions + CareerStore.productQuestions + InterestField.allCases.flatMap(CareerStore.fieldQuestions)

    /// This person's questions, in the order the Interview tab shows them.
    var practiceQuestions: [PracticeQuestion] {
        let sectors = interestSectors
        let fields = Set(sectors.map(\.field))
        let product = sectors.contains { CareerStore.productAreas.contains($0.id) }
        return CareerStore.generalQuestions
            + (product ? CareerStore.productQuestions : [])
            + InterestField.allCases.filter(fields.contains).flatMap(CareerStore.fieldQuestions)
    }

    /// Question categories in the order they first appear.
    var questionCategories: [String] {
        var seen: [String] = []
        for question in practiceQuestions where !seen.contains(question.category) {
            seen.append(question.category)
        }
        return seen
    }

    /// How many of this person's questions have been practiced (ratings for questions no longer
    /// shown, after a change of interests, don't count).
    var practicedCount: Int {
        practiceQuestions.filter { practice[$0.id] != nil }.count
    }

    /// Three questions for a prep brief: why this role, then the first question of each of their
    /// sets, then the next general ones.
    var briefQuestions: [PracticeQuestion] {
        let general = CareerStore.generalQuestions
        let firsts = Dictionary(grouping: practiceQuestions.filter { $0.category != "Behavioral" }, by: \.category)
            .values.compactMap(\.first)
        let ordered = questionCategories.compactMap { category in firsts.first { $0.category == category } }
        return Array(([general[0]] + ordered + general.dropFirst()).prefix(3))
    }

    var strongAnswerCount: Int {
        practiceQuestions.filter { practice[$0.id] == .strong }.count
    }

    func story(_ id: String?) -> Story? {
        guard let id else { return nil }
        return stories.first { $0.id == id }
    }

    // MARK: Actions

    /// Saves how a practice answer felt. Practicing a question also counts for its linked story.
    func rate(_ questionID: String, _ rating: PracticeRating) {
        practice[questionID] = rating
        if let storyID = CareerStore.allQuestions.first(where: { $0.id == questionID })?.storyID,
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
