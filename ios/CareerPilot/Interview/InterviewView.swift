import SwiftUI

// The Interview tab, built around one choice at the top: "Preparing for" a job you're tracking on the
// Jobs tab (your soonest interview by default) or a kind of role. Everything below follows that choice
// (Shared/InterviewPrep.swift):
//   1. Preparing for: the job or role, and a menu to switch
//   2. Next round: when it is, Find prep online, the prep brief, and "How did it go?" afterwards
//   3. The coach, on the best next question for this job
//   4. Readiness for this job
//   5. Questions: asked at this company before, for this kind of role, and behavioral (any interview)
//   6. Stories to use (best fit first) and skills to bring up
// Jobs → a job → "Prepare for the interview" opens this tab on that job.

/// Which pop-up sheet the Interview page has open.
enum InterviewSheet: Identifiable {
    case brief(applicationID: String)
    case interviewDate(applicationID: String)
    case practice(questionID: String)
    case story(storyID: String)
    case addStory
    case coach(questionID: String)
    case agent
    case prep(applicationID: String, roundID: String?)
    case debrief(applicationID: String, roundID: String)

    var id: String {
        switch self {
        case .brief(let id): return "brief-\(id)"
        case .interviewDate(let id): return "date-\(id)"
        case .practice(let id): return "practice-\(id)"
        case .story(let id): return "story-\(id)"
        case .addStory: return "add-story"
        case .coach(let id): return "coach-\(id)"
        case .agent: return "agent"
        case .prep(let id, let r): return "prep-\(id)-\(r ?? "")"
        case .debrief(let id, let r): return "debrief-\(id)-\(r)"
        }
    }
}

struct InterviewView: View {
    @Environment(CareerStore.self) private var store
    @Environment(\.openTab) private var openTab
    @State private var sheet: InterviewSheet?
    @State private var toast: String?
    @State private var makingSet = false
    @State private var setProblem: String?
    @State private var showingNotes = false

    var body: some View {
        let plan = store.prepPlan(store.currentPrepFocus)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                focusCard(plan)

                if let app = plan.application {
                    SectionTitle("Next round")
                    roundCard(plan, app)
                }

                SectionTitle("Interview agent")
                agentCard

                if !plan.chatInsights.isEmpty {
                    SectionTitle("From your coffee chats")
                    chatsCard(plan)
                }

                SectionTitle("Your coach")
                coachCard(plan)

                SectionTitle("Readiness")
                readinessCard(plan)

                if !plan.companyQuestions.isEmpty {
                    SectionTitle("Asked at \(plan.application?.company ?? "this company") before")
                    questionsCard(plan.companyQuestions)
                }
                SectionTitle(tailoredTitle(plan))
                tailoredCard(plan)

                if !plan.roleQuestions.isEmpty {
                    SectionTitle("More for \(plan.guide.id == "general" ? "any role" : plan.guide.name.lowercased() + " roles")")
                    questionsCard(plan.roleQuestions)
                }
                ForEach(store.questionCategories, id: \.self) { category in
                    SectionTitle(category == "Behavioral" ? "Behavioral (every interview)" : category)
                    questionsCard(plan.generalQuestions.filter { $0.category == category })
                }

                if !plan.skillsToLeadWith.isEmpty || !plan.skillsToShow.isEmpty {
                    SectionTitle("Skills to bring up")
                    skillsCard(plan)
                }

                SectionTitle("Stories to use")
                storyBankCard(plan)
            }
            .padding(16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Interview")
        .sheet(item: $sheet) { sheet in
            sheetContent(sheet, plan: plan)
        }
        // Preparing for a crawled job without its post yet: fetch it, so the questions match the post.
        .task(id: plan.application?.id) {
            if let id = plan.application?.id { await JobPostImporter.importIfNeeded(id, store: store) }
        }
        .toast($toast)
    }

    // MARK: Preparing for

    private func focusCard(_ plan: PrepPlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Preparing for")
                .font(.caption.bold())
                .foregroundStyle(Theme.ink2)
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(plan.title)
                        .font(.title2.bold())
                    Text(plan.subtitle)
                        .foregroundStyle(Theme.ink2)
                }
                Spacer(minLength: 8)
                focusMenu
            }
            let others = store.prepCandidates.filter { $0.id != plan.application?.id && $0.stage == .interview && store.prepRound(for: $0)?.date != nil }
            if !others.isEmpty {
                Divider()
                Text("Also coming up").font(.caption.bold()).foregroundStyle(Theme.ink2)
                ForEach(others.prefix(3)) { app in
                    Button {
                        store.setPrepFocus(.job(app.id))
                    } label: {
                        HStack {
                            Text("\(app.company) · \(store.prepRound(for: app).map { "\($0.name), \(whenText($0.date).lowercased())" } ?? "")")
                                .foregroundStyle(Theme.ink)
                                .multilineTextAlignment(.leading)
                            Spacer()
                            Text("Switch").font(.footnote.weight(.semibold))
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            if plan.application == nil {
                if store.prepCandidates.isEmpty {
                    Text("Add a job you’re applying to, and this page prepares you for that company and role.")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Go to Jobs") { openTab(.jobs) }
                        .buttonStyle(.bordered)
                } else {
                    Text("General practice for this kind of role. Pick a job to see its rounds and what that company asked before.")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var focusMenu: some View {
        Menu {
            let jobs = store.prepCandidates
            if !jobs.isEmpty {
                Section("Your jobs") {
                    ForEach(jobs) { app in
                        Button {
                            store.setPrepFocus(.job(app.id))
                        } label: {
                            let round = store.prepRound(for: app)
                            Text("\(app.company), \(app.role)")
                            Text(round.flatMap { r in r.date.map { "\(r.name) · \(whenText($0))" } } ?? app.stage.name)
                        }
                    }
                }
            }
            Section("A kind of role") {
                ForEach(store.prepRoleChoices, id: \.self) { role in
                    Button(role) { store.setPrepFocus(.role(role)) }
                }
            }
        } label: {
            Label("Change", systemImage: "arrow.triangle.2.circlepath")
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: 44)
        }
        .accessibilityLabel("Change what you’re preparing for")
    }

    // MARK: Next round

    private func roundCard(_ plan: PrepPlan, _ app: JobApplication) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if let round = plan.nextRound {
                if let date = round.date {
                    Text(whenText(date))
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Theme.agentSoft, in: Capsule())
                        .foregroundStyle(Theme.agent)
                }
                Text(round.name).font(.headline)
                if let date = round.date {
                    Text(date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day().hour().minute()))
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
                HStack(spacing: 8) {
                    Button("Find prep online") { sheet = .prep(applicationID: app.id, roundID: round.roundID) }
                        .buttonStyle(.borderedProminent)
                        .foregroundStyle(Theme.onAccent)
                    Button("Prep brief") { sheet = .brief(applicationID: app.id) }
                        .buttonStyle(.bordered)
                }
                // No rounds: the date is the interview's own (Jobs/InterviewDate.swift), so change it here.
                // With rounds, each round's date is changed in Rounds, deadline and offer.
                if round.roundID == nil {
                    Button("Change date") { sheet = .interviewDate(applicationID: app.id) }
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                        .accessibilityLabel("Change the \(app.company) interview date")
                }
                if let roundID = round.roundID {
                    Button("Done? How did it go?") { sheet = .debrief(applicationID: app.id, roundID: roundID) }
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                }
            } else {
                Text(app.stage == .interview
                     ? "No upcoming round has a date yet. Add the date, or your rounds, so this page can count down to them."
                     : "No interview yet. Practice now, so you’re ready when \(app.company) calls.")
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                // At Interview with no date and no rounds: "Date not set", so make adding it easy.
                if app.stage == .interview && (app.rounds ?? []).isEmpty {
                    Button("Add the date") { sheet = .interviewDate(applicationID: app.id) }
                        .buttonStyle(.borderedProminent)
                        .foregroundStyle(Theme.onAccent)
                        .accessibilityLabel("Add the \(app.company) interview date")
                }
            }
            if let roundID = plan.nextRound?.roundID,
               let notes = app.rounds?.first(where: { $0.id == roundID })?.notes, !notes.isEmpty {
                DisclosureGroup("Your prep notes for this round", isExpanded: $showingNotes) {
                    Text(notes)
                        .font(.callout)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 4)
                }
                .font(.subheadline.weight(.semibold))
            }
            NavigationLink("Rounds, deadline and offer for \(app.company)") {
                ApplicationDetailsForm(applicationID: app.id)
            }
            .font(.subheadline)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func whenText(_ date: Date?) -> String {
        guard let date else { return "" }
        let days = Demo.days(from: Demo.today, to: date)
        switch days {
        case ..<0: return "Passed"
        case 0: return "Today"
        case 1: return "Tomorrow"
        default: return "In \(days) days"
        }
    }

    // MARK: Questions for this role, industry and round

    private func tailoredTitle(_ plan: PrepPlan) -> String {
        let role = plan.application?.role ?? (plan.guide.id == "general" ? "" : plan.guide.name.lowercased())
        if let round = plan.nextRound?.name, plan.application != nil { return "For your \(round.lowercased())" }
        return role.isEmpty ? "Questions to practice" : "For \(role)"
    }

    private func tailoredCard(_ plan: PrepPlan) -> some View {
        let set = plan.questionSet
        return VStack(alignment: .leading, spacing: 12) {
            Text([set.source == "Built in" ? "Picked for" : "Made by \(set.source) for",
                  [plan.application?.role ?? plan.title, set.industry.isEmpty ? nil : set.industry.lowercased(),
                   plan.nextRound?.name.lowercased()].compactMap { $0 }.joined(separator: " · ")].joined(separator: " "))
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
            questionsList(plan.tailoredQuestions)
            if QuestionAI.isAvailable {
                Button {
                    Task { await makeSet(plan) }
                } label: {
                    if makingSet {
                        HStack { ProgressView(); Text("Making questions…") }
                    } else {
                        Label(set.source == "Built in" ? "Make a set with AI" : "Make a new set", systemImage: "sparkles")
                    }
                }
                .buttonStyle(.bordered)
                .disabled(makingSet)
                Text(CloudAI.isOn
                     ? "Uses Claude with only this job’s company, role, round and post. Nothing about you is sent."
                     : "Made on this iPhone with Apple Intelligence from this job’s role, round and post.")
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if plan.application?.jobText == nil, let app = plan.application {
                Text("Add \(app.company)’s job post (Jobs → the job → Tailor my resume) for questions that match it.")
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let setProblem {
                Label(setProblem, systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(Theme.error)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func makeSet(_ plan: PrepPlan) async {
        makingSet = true
        setProblem = nil
        defer { makingSet = false }
        do {
            let set = try await QuestionAI.makeSet(for: plan.focus, store: store)
            store.saveQuestionSet(set)
            toast = "\(set.questions.count) new questions."
        } catch {
            setProblem = "Couldn’t make questions right now. The ones here still fit this job."
        }
    }

    // MARK: Coffee chats

    private func chatsCard(_ plan: PrepPlan) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(plan.chatInsights) { insight in
                VStack(alignment: .leading, spacing: 4) {
                    Text(insight.role.isEmpty ? insight.firstName : "\(insight.firstName) · \(insight.role)")
                        .font(.subheadline.weight(.semibold))
                    ForEach(insight.points, id: \.self) { Text("• \($0)").font(.callout) }
                }
            }
            Text("Bring one of these up in the interview: it shows you did your homework. Mention who told you only if they’re fine with it.")
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    // MARK: Readiness

    private func readinessCard(_ plan: PrepPlan) -> some View {
        let r = store.readiness(plan)
        let ready = plan.stories.prefix(3).compactMap { store.story($0) }.filter { $0.practiced > 0 }.count
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 16) {
                stat("\(r.practiced)/\(r.total)", "questions practiced")
                stat("\(r.strong)", "feel strong")
                stat("\(ready)/\(min(3, plan.stories.count))", "top stories practiced")
            }
            // One segment per question: green = strong, blue = practiced, grey = not yet.
            HStack(spacing: 3) {
                ForEach(plan.allQuestions) { question in
                    Capsule()
                        .fill(color(for: store.practice[question.id]))
                        .frame(height: 6)
                }
            }
            .accessibilityHidden(true)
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

    private func questionsCard(_ questions: [PracticeQuestion]) -> some View {
        questionsList(questions).card()
    }

    private func questionsList(_ questions: [PracticeQuestion]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(questions) { question in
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
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Skills and stories

    private func skillsCard(_ plan: PrepPlan) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if !plan.skillsToLeadWith.isEmpty {
                Text("You have these: work them into your answers").font(.footnote).foregroundStyle(Theme.ink2)
                ChipList(items: plan.skillsToLeadWith, tint: .kept)
            }
            if !plan.skillsToShow.isEmpty {
                Text("They’ll look for these: have an example, or a plan to learn").font(.footnote).foregroundStyle(Theme.ink2)
                ChipList(items: plan.skillsToShow)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func storyBankCard(_ plan: PrepPlan) -> some View {
        let best = Set(plan.stories.prefix(3))
        return VStack(alignment: .leading, spacing: 14) {
            ForEach(plan.stories.compactMap { store.story($0) }) { story in
                Button {
                    sheet = .story(storyID: story.id)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(story.title).foregroundStyle(Theme.ink)
                                if best.contains(story.id) {
                                    Text("Good fit").font(.caption2.bold()).foregroundStyle(Theme.agent)
                                }
                            }
                            Text("\(story.tags.joined(separator: " · ")) · practiced \(story.practiced)×")
                                .font(.footnote)
                                .foregroundStyle(Theme.ink2)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.bold())
                            .foregroundStyle(Theme.ink2)
                    }
                    .frame(minHeight: 44)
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

    private func coachCard(_ plan: PrepPlan) -> some View {
        let next = store.nextCoachQuestion(in: plan)
        let memory = store.coaching
        return VStack(alignment: .leading, spacing: 10) {
            Text("A mock interview out loud\(plan.application.map { " for \($0.company)" } ?? ""): the coach asks, listens, asks follow-ups like a real interviewer, then scores you and plans what’s next.")
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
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
    private func sheetContent(_ sheet: InterviewSheet, plan: PrepPlan) -> some View {
        switch sheet {
        case .brief(let applicationID):
            if let app = store.application(applicationID) {
                BriefSheet(application: app)
            }
        case .interviewDate(let applicationID):
            if let app = store.application(applicationID) {
                InterviewDateSheet(application: app)
            }
        case .practice(let questionID):
            if let question = plan.allQuestions.first(where: { $0.id == questionID }) {
                PracticeSheet(question: question, story: store.story(question.storyID ?? plan.stories.first),
                              onCoach: { self.sheet = .coach(questionID: questionID) }) { rating in
                    rated(questionID, rating)
                }
            }
        case .agent:
            InterviewAgentSetup(applicationID: plan.application?.id ?? "")
                .environment(store)
                .interactiveDismissDisabled()
        case .coach(let questionID):
            if let question = plan.allQuestions.first(where: { $0.id == questionID }) {
                CoachSessionView(question: question, applicationID: plan.application?.id) { rating in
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
        case .prep(let applicationID, let roundID):
            if let app = store.application(applicationID) {
                let roundName = roundID.flatMap { id in app.rounds?.first { $0.id == id }?.name } ?? "Interview"
                PrepSearchSheet(company: app.company, role: app.role, round: roundName) { text in
                    guard let roundID, var rounds = store.application(applicationID)?.rounds,
                          let i = rounds.firstIndex(where: { $0.id == roundID }) else { return }
                    rounds[i].notes = String((rounds[i].notes.isEmpty ? text : rounds[i].notes + "\n\n" + text).prefix(2000))
                    store.setRounds(applicationID, rounds)
                }
            }
        case .debrief(let applicationID, let roundID):
            DebriefSheet(applicationID: applicationID, kind: .interview(roundID: roundID))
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
