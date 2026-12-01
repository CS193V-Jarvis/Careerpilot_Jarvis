import SwiftUI

// Help: a short guide to each tab and common questions, opened from Home's ⋯ menu.
// Kept short and task-focused (what you can do, and how), so people can find an answer fast.

struct HelpSheet: View {
    @Environment(\.dismiss) private var dismiss

    private struct Topic: Identifiable {
        let title: String
        let symbol: String
        let points: [String]
        var id: String { title }
    }

    private let tabs: [Topic] = [
        Topic(title: "Home", symbol: "house", points: [
            "Today shows your next time block and one To do list: the AI’s suggestions, then your own top 3.",
            "Tap + to add a task, plan a time block, or get suggested tasks.",
            "Tap a circle to check something off. Clear completed removes checked items (you can undo it).",
            "Ask Career Pilot at the top answers questions about your job search.",
            "Take the tour, in the ⋯ menu, walks through what each tab does.",
            "A new account starts with Get started: a few first steps. Tap one to go there, and tap its circle when you’ve done it. Hide it any time.",
            "The numbers at the top count your applications, interviews and goals. Until you have one, each says where to add it.",
        ]),
        Topic(title: "Discover", symbol: "sparkle.magnifyingglass", points: [
            "Stanford events that match your interests, best matches first.",
            "Tap an event for details, a short summary and a link to sign up.",
            "People, at the top: the people you meet for coffee chats. Tap Add a person, then Set up a coffee chat to pick its date and time. Write questions in Before the chat, tap We had the chat when it's done, then write what you learned in After the chat.",
        ]),
        Topic(title: "Profile", symbol: "person.crop.circle", points: [
            "The bar at the top shows how complete your profile is and what to add next.",
            "Each card has its own Edit button. Most things are tap to pick, with suggestions from your interests.",
            "Jobs uses your profile to sort roles by Best match.",
        ]),
        Topic(title: "Interview", symbol: "bubble.left.and.bubble.right", points: [
            "Write your stories once, then practice questions and rate how you did.",
            "The questions fit the interests you picked: everyone gets the general ones, plus a set for each field you chose.",
            "Upcoming interviews have a prep brief.",
        ]),
        Topic(title: "Jobs", symbol: "briefcase", points: [
            "Open roles for you: real internships, co-ops and new grad jobs from company careers pages.",
            "Use the filters at the top of See all, swipe right to save a role, left to hide it.",
            "Apply opens the company’s own page. Save to tracker keeps it in Your applications.",
            "Tap an application to move it to another stage or remove it.",
            "Moving one to Interview asks when it is. Not scheduled yet is fine: add or change the date later from its card.",
        ]),
    ]

    private struct Question: Identifiable {
        let question: String
        let answer: String
        var id: String { question }
        init(_ question: String, _ answer: String) { self.question = question; self.answer = answer }
    }

    private let questions: [Question] = [
        Question("Is my data saved?",
         "Yes. Every change is saved on your phone and to your account, so it follows you to another phone. Profile shows whether it’s saved to your account."),
        Question("Why don’t I see AI suggestions?",
         "Turn on Career Pilot’s cloud AI in Profile → Where your AI runs, or use an iPhone 15 Pro or newer with Apple Intelligence turned on in Settings. Without either, the app shows what needs your attention instead."),
        Question("Where does my data go when I use the AI?",
         "With Apple Intelligence, nowhere: it runs on your iPhone. With Career Pilot’s cloud AI, the details a feature needs (your goal, applications, skills, tasks, or the event you opened) go to our server and to Claude, Anthropic’s AI model, to write the answer. Your name isn’t sent. Profile → Where your AI runs has the details, and you can turn it off any time."),
        Question("Can I undo something?",
         "On Home, an Undo bar appears after you remove or clear things. Most editors also have Cancel, and nothing is saved until you tap Save."),
        Question("How do I change how the app looks?",
         "Tap ⋯ at the top right of Home, then Appearance: color theme, text style, and light or dark."),
        Question("Where did the Resume tab go?",
         "It’s hidden for now. Cover letters on Jobs still use your resume details."),
    ]

    var body: some View {
        NavigationStack {
            List {
                Section("What each tab does") {
                    ForEach(tabs) { topic in
                        DisclosureGroup {
                            ForEach(topic.points, id: \.self) { point in
                                Label(point, systemImage: "circle.fill")
                                    .labelStyle(BulletLabelStyle())
                                    .font(.subheadline)
                            }
                        } label: {
                            Label(topic.title, systemImage: topic.symbol)
                                .font(.headline)
                        }
                    }
                }
                Section("Questions") {
                    ForEach(questions) { question in
                        DisclosureGroup {
                            Text(question.answer)
                                .font(.subheadline)
                                .foregroundStyle(Theme.ink2)
                                .fixedSize(horizontal: false, vertical: true)
                        } label: {
                            Text(question.question)
                                .fontWeight(.semibold)
                        }
                    }
                }
            }
            .navigationTitle("Help")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

/// A small dot instead of an icon, for bullet points.
private struct BulletLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Circle()
                .fill(Theme.ink2)
                .frame(width: 5, height: 5)
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 1 }
                .accessibilityHidden(true)
            configuration.title
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
