import SwiftUI

// The Dashboard, rebuilt from the website's renderToday():
// greeting, Today's focus (Apple Intelligence), AI career assistant, three stat cards,
// then today's next block, "Needs your attention", today's top 3 and an event worth going to.
// The Apple Intelligence parts are in AI/HomeAI.swift and Dashboard/HomeAIViews.swift.

/// Which pop-up sheet is open, if any.
enum DashboardSheet: Identifiable {
    case ask(String)
    case focus(blockID: String)
    case followUp(applicationID: String)
    case brief(applicationID: String)
    case stuck(taskID: String)
    case coverLetter(applicationID: String)
    case addTask
    case addBlock
    case suggestTasks

    var id: String {
        switch self {
        case .ask(let question): return "ask-\(question)"
        case .focus(let id): return "focus-\(id)"
        case .followUp(let id): return "follow-\(id)"
        case .brief(let id): return "brief-\(id)"
        case .stuck(let id): return "stuck-\(id)"
        case .coverLetter(let id): return "cover-\(id)"
        case .addTask: return "add-task"
        case .addBlock: return "add-block"
        case .suggestTasks: return "suggest-tasks"
        }
    }
}

struct DashboardView: View {
    /// Switches to another tab, for example when a stat card is tapped.
    var openTab: (AppTab) -> Void = { _ in }

    @Environment(CareerStore.self) private var store
    @State private var sheet: DashboardSheet?
    @State private var question = ""
    @State private var toast: String?
    @State private var confirmingReset = false
    /// nil when Apple Intelligence isn't available, so the AI cards don't show.
    @State private var focus: TodayFocusState?
    @State private var weekEvent: WeekEventState = .none
    private let aiAvailable = CareerAI.availability == .available

    private let askIdeas = ["How’s my job search going?", "What are my top 3 today?", "I’m stuck on my cover letter"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                greeting
                if let focus {
                    TodayFocusCard(state: focus, candidates: store.focusCandidates,
                                   onAction: run, onRefresh: { Task { await loadFocus() } })
                }
                assistantCard
                statCards
                SectionTitle("Today")
                nextUpCard
                if store.nextBlock != nil {
                    Button("Plan another time block") { sheet = .addBlock }
                        .font(.subheadline)
                }
                // Today's focus covers the same things, so this only shows without it.
                if focus == nil && !store.attentionItems.isEmpty {
                    attentionCard
                }
                topThreeCard
                EventForYouCard(state: weekEvent) { openTab(.discover) }
                resetButton
            }
            .padding(16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Dashboard")
        .sheet(item: $sheet) { sheet in
            sheetContent(sheet)
        }
        .toast($toast)
        .task {
            guard aiAvailable, focus == nil else { return }
            CareerAI.prewarm()
            await loadFocus()
            await loadWeekEvent()
        }
    }

    // MARK: Apple Intelligence

    private func loadFocus() async {
        guard aiAvailable else { return }
        let candidates = store.focusCandidates
        guard !candidates.isEmpty else {
            focus = .ready(DailyFocus(summary: "", items: []))
            return
        }
        focus = .loading
        do {
            let result = try await CareerAI.dailyFocus(candidates: candidates, context: store.assistantContext)
            withAnimation { focus = .ready(result) }
        } catch {
            focus = .failed(CareerAI.describe(error))
        }
    }

    /// Picks the best matching Stanford event in the next 7 days.
    private func loadWeekEvent() async {
        guard aiAvailable, !store.interestSectors.isEmpty else { return }
        weekEvent = .loading
        do {
            let events = try await EventsAPI.upcoming()
            let weekOut = Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now
            let candidates = EventMatcher.match(events, to: store.interestSectors)
                .filter { $0.event.start < weekOut }
                .sorted { $0.score == $1.score ? $0.event.start < $1.event.start : $0.score > $1.score }
            guard !candidates.isEmpty else { weekEvent = .none; return }
            let picks = try await CareerAI.topPicks(from: candidates, interests: store.interestSectors.map(\.name))
            if let first = picks.picks.first, let match = candidates.first(where: { $0.id == first.eventID }) {
                withAnimation { weekEvent = .ready(match, reason: first.reason) }
            } else {
                weekEvent = .none
            }
        } catch {
            print("[WeekEvent] \(CareerAI.describe(error))")
            weekEvent = .none
        }
    }

    /// Does what a Today's focus button says.
    private func run(_ action: FocusCandidate.Action) {
        switch action {
        case .followUp(let id): sheet = .followUp(applicationID: id)
        case .prepBrief(let id): sheet = .brief(applicationID: id)
        case .coverLetter(let id): sheet = .coverLetter(applicationID: id)
        case .stuck(let id): sheet = .stuck(taskID: id)
        case .practice: openTab(.interview)
        }
    }

    // MARK: Greeting

    private var greeting: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Good morning, \(store.name)")
                .font(.title.bold())
            Text("Here’s where you stand in your career journey today.")
                .foregroundStyle(Theme.ink2)
        }
    }

    // MARK: AI career assistant

    private var assistantCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Label("AI career assistant", systemImage: "sparkles")
                    .font(.headline)
                    .foregroundStyle(Theme.agent)
                Text("Apple Intelligence, on your iPhone. It knows your applications and plan.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }

            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Theme.ink2)
                TextField("Ask about your job search", text: $question)
                    .submitLabel(.send)
                    .onSubmit(ask)
                Button(action: ask) {
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.title2)
                }
                .accessibilityLabel("Ask")
            }
            .padding(10)
            .background(Theme.background, in: RoundedRectangle(cornerRadius: 12))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(askIdeas, id: \.self) { idea in
                        Button(idea) { sheet = .ask(idea) }
                            .buttonStyle(ChipStyle())
                    }
                }
            }
        }
        .card()
    }

    private func ask() {
        let text = question.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        sheet = .ask(text)
        question = ""
    }

    // MARK: Stat cards

    private var statCards: some View {
        let interviews = store.upcomingInterviews
        let goals = store.careerGoals.filter(\.inProgress)
        var nextInterview = "None scheduled yet"
        if let first = interviews.first, let date = first.interview {
            nextInterview = "Next: \(first.company), \(date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))"
        }
        return VStack(spacing: 10) {
            Button { openTab(.jobs) } label: {
                StatCard(label: "Active applications", number: store.activeApplications.count,
                         detail: "\(store.sentThisWeek) sent this week")
            }
            Button { openTab(.interview) } label: {
                StatCard(label: "Upcoming interviews", number: interviews.count, detail: nextInterview)
            }
            Button { openTab(.profile) } label: {
                StatCard(label: "Career goals in progress", number: goals.count,
                         detail: goals.first?.title
                            ?? (store.careerGoals.isEmpty ? "Set a goal on your Profile" : "All goals reached"))
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: Next up

    @ViewBuilder
    private var nextUpCard: some View {
        if let block = store.nextBlock {
            VStack(alignment: .leading, spacing: 8) {
                Text("Next up")
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Theme.agentSoft, in: Capsule())
                    .foregroundStyle(Theme.agent)
                Text(block.start.formatted(date: .omitted, time: .shortened))
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text(block.title)
                    .font(.headline)
                Text("\(block.minutes) min")
                    .foregroundStyle(Theme.ink2)
                FirstStepBox(text: block.firstStep)
                HStack {
                    Button("Start") { sheet = .focus(blockID: block.id) }
                        .buttonStyle(.borderedProminent)
                    Button("Done") {
                        store.markDone(block.id)
                        show("Kept. Nice work.")
                    }
                    .buttonStyle(.bordered)
                    Button("Can’t today") {
                        store.moveToTomorrow(block.id)
                        show("Moved to tomorrow at 6pm.")
                    }
                    .foregroundStyle(Theme.ink2)
                }
                .padding(.top, 4)
            }
            .card()
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Text("Nothing else on the calendar today.")
                    .font(.headline)
                Text("Rest counts too. Or plan a block of time for your job search.")
                    .foregroundStyle(Theme.ink2)
                Button("Plan a time block") { sheet = .addBlock }
                    .buttonStyle(ChipStyle())
                    .padding(.top, 6)
            }
            .card()
        }
    }

    // MARK: Needs your attention

    private var attentionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Needs your attention")
                .font(.headline)
            ForEach(store.attentionItems) { item in
                HStack(alignment: .top, spacing: 10) {
                    Circle()
                        .fill(Theme.agent)
                        .frame(width: 8, height: 8)
                        .padding(.top, 6)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(item.text)
                        attentionButton(for: item)
                    }
                }
            }
        }
        .card()
    }

    private func attentionButton(for item: AttentionItem) -> some View {
        let title: String
        switch item.action {
        case .followUp: title = "Draft follow-up"
        case .brief: title = "Open brief"
        case .coverLetter: title = "Draft cover letter"
        }
        return Button(title) {
            switch item.action {
            case .followUp: sheet = .followUp(applicationID: item.applicationID)
            case .brief: sheet = .brief(applicationID: item.applicationID)
            case .coverLetter: sheet = .coverLetter(applicationID: item.applicationID)
            }
        }
        .buttonStyle(ChipStyle())
    }

    // MARK: Today's top 3

    private var topThreeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today’s top 3")
                .font(.headline)
            if store.topThree.isEmpty {
                Text("No top 3 yet. Pick up to three things to get done today.")
                    .foregroundStyle(Theme.ink2)
            }
            ForEach(store.topThree) { task in
                HStack(spacing: 10) {
                    Button {
                        withAnimation { store.toggle(task.id) }
                    } label: {
                        Image(systemName: task.done ? "checkmark.circle.fill" : "circle")
                            .font(.title2)
                            .foregroundStyle(task.done ? Theme.kept : Theme.ink2)
                    }
                    .accessibilityLabel(task.done ? "Reopen: \(task.title)" : "Finish: \(task.title)")
                    Text(task.title)
                        .strikethrough(task.done)
                        .foregroundStyle(task.done ? Theme.ink2 : Theme.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if !task.done {
                        Button("I’m stuck") { sheet = .stuck(taskID: task.id) }
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink2)
                    }
                }
                .contextMenu {
                    Button(role: .destructive) {
                        withAnimation { store.removeTask(task.id) }
                    } label: {
                        Label("Remove", systemImage: "trash")
                    }
                }
            }
            if store.topThree.count < CareerStore.topTaskLimit {
                HStack(spacing: 8) {
                    Button("Add a task") { sheet = .addTask }
                        .buttonStyle(ChipStyle())
                    if aiAvailable {
                        Button {
                            sheet = .suggestTasks
                        } label: {
                            Label("Suggest tasks", systemImage: "sparkles")
                        }
                        .buttonStyle(ChipStyle())
                    }
                }
            }
            if !store.topThree.isEmpty {
                Text("Press and hold a task to remove it.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
        }
        .card()
    }

    // MARK: Reset

    private var resetButton: some View {
        let title = store.isDemoAccount ? "Reset the demo" : "Start over"
        return Button(title) { confirmingReset = true }
            .font(.subheadline)
            .foregroundStyle(Theme.ink2)
            .frame(maxWidth: .infinity)
            .padding(.top, 12)
            .confirmationDialog(store.isDemoAccount ? "Start the demo over?" : "Erase everything and start over?",
                                isPresented: $confirmingReset, titleVisibility: .visible) {
                Button(title, role: .destructive) {
                    store.startOver()
                    show(store.isDemoAccount ? "Demo reset. Everything is back to the start."
                                             : "Started over. Everything is empty again.")
                }
            } message: {
                Text(store.isDemoAccount
                     ? "This erases your changes on every page and puts back Talia’s demo data."
                     : "This erases everything you’ve added on every page. Your account stays.")
            }
    }

    // MARK: Sheets and toast

    @ViewBuilder
    private func sheetContent(_ sheet: DashboardSheet) -> some View {
        switch sheet {
        case .ask(let question):
            AskSheet(question: question)
                .environment(store)
        case .focus(let blockID):
            if let block = store.blocks.first(where: { $0.id == blockID }) {
                FocusSheet(block: block) {
                    store.markDone(blockID)
                    show("Kept. Nice work.")
                }
            }
        case .followUp(let applicationID):
            if let app = store.application(applicationID) {
                DraftSheet(title: "Follow up: \(app.company)", to: "\(app.company) recruiting",
                           initialText: store.followUpDraft(for: app), confirmTitle: "Approve and send") {
                    store.markFollowUpSent(applicationID)
                    show("Follow-up to \(app.company) marked as sent.")
                }
            }
        case .coverLetter(let applicationID):
            if let app = store.application(applicationID) {
                DraftSheet(title: "Cover letter: \(app.company)", initialText: store.coverLetterDraft(for: app),
                           confirmTitle: "I sent it, mark as applied") {
                    store.markApplied(applicationID)
                    show("\(app.company) moved to Applied.")
                }
            }
        case .brief(let applicationID):
            if let app = store.application(applicationID) {
                BriefSheet(application: app)
            }
        case .stuck(let taskID):
            if let task = store.topThree.first(where: { $0.id == taskID }) {
                StuckSheet(task: task, context: store.assistantContext)
            }
        case .suggestTasks:
            SuggestTasksSheet(context: store.assistantContext, existing: store.topThree.map(\.title),
                              room: CareerStore.topTaskLimit - store.topThree.count) { tasks in
                for task in tasks { store.addTask(task) }
                show(tasks.count == 1 ? "Added to today’s top 3." : "Added \(tasks.count) tasks to today’s top 3.")
            }
        case .addTask:
            AddTextSheet(title: "Add a task", placeholder: "e.g. Send my resume to Prof. Lee") { title in
                store.addTask(title)
                show("Added to today’s top 3.")
            }
        case .addBlock:
            AddBlockSheet { title, start, minutes, firstStep in
                store.addBlock(title: title, start: start, minutes: minutes, firstStep: firstStep)
                show("Planned for \(start.formatted(date: .omitted, time: .shortened)).")
            }
        }
    }

    private func show(_ message: String) {
        withAnimation { toast = message }
    }
}

// MARK: - Small pieces

struct StatCard: View {
    let label: String
    let number: Int
    let detail: String

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            Spacer()
            Text("\(number)")
                .font(.system(size: 34, weight: .bold, design: .rounded))
            Image(systemName: "chevron.right")
                .font(.footnote.bold())
                .foregroundStyle(Theme.ink2)
        }
        .card()
        .contentShape(Rectangle())
    }
}

struct FirstStepBox: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("First step, 2 minutes")
                .font(.caption.bold())
                .foregroundStyle(Theme.agent)
            Text(text)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.agentSoft, in: RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    NavigationStack {
        DashboardView()
    }
    .environment(CareerStore())
}
