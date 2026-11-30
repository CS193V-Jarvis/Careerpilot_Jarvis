import SwiftUI

// The Interview Prep page, rebuilt from the website's renderInterview():
// upcoming interviews, readiness, practice questions by category, and the story bank.

/// Which pop-up sheet the Interview page has open.
enum InterviewSheet: Identifiable {
    case brief(applicationID: String)
    case practice(questionID: String)
    case story(storyID: String)
    case addStory
    case coach(questionID: String)
    case agent

    var id: String {
        switch self {
        case .brief(let id): return "brief-\(id)"
        case .practice(let id): return "practice-\(id)"
        case .story(let id): return "story-\(id)"
        case .addStory: return "add-story"
        case .coach(let id): return "coach-\(id)"
        case .agent: return "agent"
        }
    }
}

struct InterviewView: View {
    @Environment(CareerStore.self) private var store
    @State private var sheet: InterviewSheet?
    @State private var toast: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                SectionTitle("Coming up")
                comingUp

                SectionTitle("Interview agent")
                agentCard

                SectionTitle("Your coach")
                coachCard

                SectionTitle("Readiness")
                readinessCard

                ForEach(CareerStore.questionCategories, id: \.self) { category in
                    SectionTitle(category)
                    questionsCard(category)
                }

                SectionTitle("Story bank")
                storyBankCard
            }
            .padding(16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Interview")
        .sheet(item: $sheet) { sheet in
            sheetContent(sheet)
        }
        .toast($toast)
    }

    // MARK: Coming up

    @ViewBuilder
    private var comingUp: some View {
        let interviews = store.upcomingInterviews
        if interviews.isEmpty {
            Text("No interviews scheduled yet. Practice now and you’ll be ready when one comes.")
                .foregroundStyle(Theme.ink2)
                .card()
        } else {
            ForEach(interviews) { app in
                VStack(alignment: .leading, spacing: 8) {
                    Text(whenText(app.interview))
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Theme.agentSoft, in: Capsule())
                        .foregroundStyle(Theme.agent)
                    Text(app.company)
                        .font(.title3.bold())
                    Text("\(app.role) · \(app.interview?.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute()) ?? "")")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                    Button("Open the prep brief") { sheet = .brief(applicationID: app.id) }
                        .buttonStyle(.borderedProminent)
                        .foregroundStyle(Theme.onAccent)
                        .padding(.top, 4)
                }
                .card()
            }
        }
    }

    private func whenText(_ date: Date?) -> String {
        guard let date else { return "" }
        let days = Demo.days(from: Demo.today, to: date)
        switch days {
        case 0: return "Today"
        case 1: return "Tomorrow"
        default: return "In \(days) days"
        }
    }

    // MARK: Readiness

    private var readinessCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 16) {
                stat("\(store.practice.count)/\(CareerStore.questions.count)", "questions practiced")
                stat("\(store.strongAnswerCount)", "feel strong")
                stat("\(store.stories.count)", "stories ready")
            }
            // One segment per question: green = strong, blue = practiced, grey = not yet.
            HStack(spacing: 4) {
                ForEach(CareerStore.questions) { question in
                    Capsule()
                        .fill(color(for: store.practice[question.id]))
                        .frame(height: 6)
                }
            }
        }
        .card()
    }

    private func stat(_ number: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(number)
                .font(.title2.bold())
                .monospacedDigit()
            Text(label)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func color(for rating: PracticeRating?) -> Color {
        switch rating {
        case .strong: return Theme.kept
        case .some: return Theme.agent
        case nil: return Theme.line
        }
    }

    // MARK: Practice questions

    private func questionsCard(_ category: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(CareerStore.questions.filter { $0.category == category }) { question in
                let rating = store.practice[question.id]
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(question.text)
                        Text(rating.map { "Last time: \($0.name)" } ?? "Not practiced yet")
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if rating == nil {
                        Button("Practice") { sheet = .practice(questionID: question.id) }
                            .buttonStyle(ChipStyle())
                    } else {
                        Button("Again") { sheet = .practice(questionID: question.id) }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                    }
                }
            }
        }
        .card()
    }

    // MARK: Story bank

    private var storyBankCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(store.stories) { story in
                Button {
                    sheet = .story(storyID: story.id)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(story.title)
                                .foregroundStyle(Theme.ink)
                            Text("\(story.tags.joined(separator: " · ")) · practiced \(story.practiced)×")
                                .font(.footnote)
                                .foregroundStyle(Theme.ink2)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.bold())
                            .foregroundStyle(Theme.ink2)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Button("Add a story") { sheet = .addStory }
                .buttonStyle(.bordered)
            Text("Five good stories cover most behavioral questions.")
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
        }
        .card()
    }

    // MARK: Interview agent

    private var agentCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("A mock interview in a chat: a recruiter, hiring manager, case or technical interviewer asks and follows up. Stuck? Tap Help me answer for a draft from your own stories.")
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                sheet = .agent
            } label: {
                Label("Start a mock interview", systemImage: "person.wave.2")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.agent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    // MARK: Coach

    private var coachCard: some View {
        let next = store.nextCoachQuestion
        let memory = store.coaching
        return VStack(alignment: .leading, spacing: 10) {
            Text("A mock interview out loud: the coach asks, listens, asks follow-ups like a real interviewer, then scores you and plans what’s next.")
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
            if memory.isOn, !memory.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(memory.sessions) session\(memory.sessions == 1 ? "" : "s")\(memory.trend.map { " · \($0)" } ?? "")")
                        .font(.footnote.weight(.semibold))
                    if let spot = memory.focus.first {
                        Text("Working on: \(spot.name.lowercased())")
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                }
            }
            Button {
                sheet = .coach(questionID: next.id)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Label("Start a session", systemImage: "mic.fill").font(.headline)
                    Text(next.text).font(.footnote).multilineTextAlignment(.leading)
                }
                // White on the blue button: this screen sets dark text for everything, which would
                // otherwise win and leave dark text on blue.
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.agent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func rated(_ questionID: String, _ rating: PracticeRating) {
        store.rate(questionID, rating)
        switch rating {
        case .strong: toast = "Strong. Move on to the next one."
        case .okay: toast = "Okay is a good start. Once more tomorrow will help."
        case .shaky: toast = "Shaky is normal. That’s what practice is for."
        }
    }

    // MARK: Sheets

    @ViewBuilder
    private func sheetContent(_ sheet: InterviewSheet) -> some View {
        switch sheet {
        case .brief(let applicationID):
            if let app = store.application(applicationID) {
                BriefSheet(application: app)
            }
        case .practice(let questionID):
            if let question = CareerStore.questions.first(where: { $0.id == questionID }) {
                PracticeSheet(question: question, story: store.story(question.storyID),
                              onCoach: { self.sheet = .coach(questionID: questionID) }) { rating in
                    rated(questionID, rating)
                }
            }
        case .agent:
            InterviewAgentSetup()
                .environment(store)
                .interactiveDismissDisabled()
        case .coach(let questionID):
            if let question = CareerStore.questions.first(where: { $0.id == questionID }) {
                CoachSessionView(question: question) { rating in
                    rated(questionID, rating)
                }
                .interactiveDismissDisabled()
            }
        case .story(let storyID):
            if let story = store.story(storyID) {
                StorySheet(storyID: storyID) {
                    store.practiceStory(storyID)
                    toast = "Practiced \(story.practiced + 1)×."
                }
            }
        case .addStory:
            AddStorySheet { title, situation, action, result in
                store.addStory(title: title, situation: situation, action: action, result: result)
                toast = "Story saved."
            }
        }
    }
}

// MARK: - Sheets

/// Practice one question out loud, optionally see a tip, then rate how it felt.
struct PracticeSheet: View {
    let question: PracticeQuestion
    let story: Story?
    /// Opens the interview coach on this question.
    var onCoach: (() -> Void)?
    let onRate: (PracticeRating) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var showTip = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(question.category)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                    Text(question.text)
                        .font(.title2.bold())
                    Text("Answer out loud. Aim for under 2 minutes.")
                        .foregroundStyle(Theme.ink2)

                    if let onCoach {
                        Button {
                            onCoach() // swaps this sheet for the coach
                        } label: {
                            Label("Practice with the coach", systemImage: "mic.fill")
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity, minHeight: 32)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.agent)
                    }

                    if showTip {
                        AgentNote(text: tipText)
                    } else {
                        Button("Show a tip") { withAnimation { showTip = true } }
                            .buttonStyle(.bordered)
                    }

                    Text("How did that feel?")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                        .padding(.top, 8)
                    HStack {
                        ForEach(PracticeRating.allCases, id: \.self) { rating in
                            Button {
                                onRate(rating)
                                dismiss()
                            } label: {
                                Text(rating.name)
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .tint(rating == .strong ? Theme.agent : nil)
                        }
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .navigationTitle("Practice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var tipText: String {
        if let story {
            return "\(question.tip)\n\nTry your story: \(story.title)."
        }
        return question.tip
    }
}

/// One story from the story bank: situation, what you did, and the result.
struct StorySheet: View {
    let storyID: String
    let onPracticed: () -> Void
    @Environment(CareerStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    @State private var confirmingDelete = false

    var body: some View {
        NavigationStack {
            if let story = store.story(storyID) {
                List {
                    Section {
                        Text(story.tags.joined(separator: " · "))
                            .foregroundStyle(Theme.ink2)
                    }
                    Section("Situation") { Text(story.situation.isEmpty ? "Not written yet" : story.situation) }
                    Section("What you did") { Text(story.action.isEmpty ? "Not written yet" : story.action) }
                    Section("Result") { Text(story.result.isEmpty ? "Not written yet" : story.result) }
                    Section {
                        Button("I said it out loud") {
                            onPracticed()
                            dismiss()
                        }
                        .fontWeight(.semibold)
                    }
                    Section {
                        Button("Delete this story", role: .destructive) { confirmingDelete = true }
                    }
                }
                .navigationTitle(story.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Edit") { editing = true }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
                .sheet(isPresented: $editing) {
                    AddStorySheet(existing: story) { title, situation, action, result in
                        store.updateStory(storyID, title: title, situation: situation, action: action, result: result)
                    }
                }
                .confirmationDialog("Delete “\(story.title)”?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                    Button("Delete", role: .destructive) {
                        store.removeStory(storyID)
                        dismiss()
                    }
                } message: {
                    Text("This can’t be undone.")
                }
            } else {
                ContentUnavailableView("This story was deleted", systemImage: "book.closed")
            }
        }
    }
}

struct AddStorySheet: View {
    /// The story to edit, or nil to add a new one.
    var existing: Story? = nil
    let onSave: (String, String, String, String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var situation = ""
    @State private var action = ""
    @State private var result = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("e.g. Running the club fundraiser", text: $title)
                } header: {
                    Text("Name it")
                } footer: {
                    Text("One line each is enough.")
                }
                Section("Situation") {
                    TextField("What was going on?", text: $situation, axis: .vertical)
                }
                Section("What you did") {
                    TextField("Your part", text: $action, axis: .vertical)
                }
                Section("Result") {
                    TextField("What changed", text: $result, axis: .vertical)
                }
            }
            .navigationTitle(existing == nil ? "Add a story" : "Edit story")
            .onAppear {
                guard let existing, title.isEmpty else { return }
                title = existing.title
                situation = existing.situation
                action = existing.action
                result = existing.result
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(clean(title, 60), clean(situation, 140), clean(action, 140), clean(result, 140))
                        dismiss()
                    }
                    .disabled(clean(title, 60).isEmpty)
                }
            }
        }
    }

    private func clean(_ text: String, _ limit: Int) -> String {
        String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(limit))
    }
}

#Preview {
    NavigationStack {
        InterviewView()
    }
    .environment(CareerStore())
}
