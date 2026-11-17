import SwiftUI

// The Dashboard, rebuilt from the website's renderToday():
// a greeting with one "Ask Career Pilot" bar, three numbers at a glance, Today's focus
// (Apple Intelligence; "Needs your attention" without it), one Today card (next time block and
// top 3, with a single + menu), and an event worth going to. Start over is in the ⋯ menu.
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
    @State private var toast: String?
    @State private var confirmingReset = false
    /// nil when Apple Intelligence isn't available, so the AI cards don't show.
    @State private var focus: TodayFocusState?
    @State private var weekEvent: WeekEventState = .none
    private let aiAvailable = CareerAI.availability == .available

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                statsRow
                if let focus {
                    TodayFocusCard(state: focus, candidates: store.focusCandidates,
                                   onAction: run, onRefresh: { Task { await loadFocus() } })
                } else if !store.attentionItems.isEmpty {
                    // Without Apple Intelligence, this covers the same things as Today's focus.
                    attentionCard
                }
                todayCard
                EventForYouCard(state: weekEvent) { openTab(.discover) }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Home")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ButtonWithIcon(resetTitle, systemImage: "arrow.counterclockwise", role: .destructive) {
                        confirmingReset = true
                    }
                } label: {
                    Label("More", systemImage: "ellipsis.circle")
                }
            }
        }
        .confirmationDialog(store.isDemoAccount ? "Start the demo over?" : "Erase everything and start over?",
                            isPresented: $confirmingReset, titleVisibility: .visible) {
            Button(resetTitle, role: .destructive) {
                store.startOver()
                show(store.isDemoAccount ? "Demo reset. Everything is back to the start."
                                         : "Started over. Everything is empty again.")
            }
        } message: {
            Text(store.isDemoAccount
                 ? "This erases your changes on every page and puts back Talia’s demo data."
                 : "This erases everything you’ve added on every page. Your account stays.")
        }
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

    // MARK: Header: greeting and the assistant

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Demo.today.formatted(.dateTime.weekday(.wide).month(.wide).day()).uppercased())
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.ink2)
                Text("Good morning, \(store.name)")
                    .font(.largeTitle.bold())
                    .fixedSize(horizontal: false, vertical: true)
            }
            // One tap opens the assistant chat, which has its own suggested questions.
            Button {
                sheet = .ask("")
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(Theme.agent)
                    Text("Ask Career Pilot anything")
                        .foregroundStyle(Theme.ink2)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 50)
                .background(Theme.card, in: Capsule())
                .overlay(Capsule().stroke(Theme.line))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Ask the AI career assistant")
        }
        .padding(.top, 8)
    }

    // MARK: Numbers at a glance

    private var statsRow: some View {
        let goals = store.careerGoals.filter(\.inProgress)
        return HStack(spacing: 0) {
            stat(store.activeApplications.count, "Applications") { openTab(.jobs) }
            Divider().frame(height: 36)
            stat(store.upcomingInterviews.count, "Interviews") { openTab(.interview) }
            Divider().frame(height: 36)
            stat(goals.count, "Goals") { openTab(.profile) }
        }
        .padding(.vertical, 12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line))
    }

    private func stat(_ number: Int, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text("\(number)")
                    .font(.title2.bold())
                    .monospacedDigit()
                Text(label)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(number) \(label)")
    }

    // MARK: Today: next time block and top 3, in one card

    private var todayCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Today")
                    .font(.title3.bold())
                Spacer()
                addMenu
            }
            if let block = store.nextBlock {
                nextBlockRow(block)
                Divider()
            }
            if store.topThree.isEmpty {
                Text(store.nextBlock == nil
                     ? "Nothing planned yet. Tap + to add a task or plan a time block."
                     : "No tasks yet. Tap + to add up to three.")
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(store.topThree) { task in
                taskRow(task)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.line))
    }

    /// The one place to add things to today.
    private var addMenu: some View {
        Menu {
            if store.topThree.count < CareerStore.topTaskLimit {
                ButtonWithIcon("Add a task", systemImage: "checklist") { sheet = .addTask }
                if aiAvailable {
                    ButtonWithIcon("Suggest tasks", systemImage: "sparkles") { sheet = .suggestTasks }
                }
            }
            ButtonWithIcon("Plan a time block", systemImage: "calendar.badge.plus") { sheet = .addBlock }
        } label: {
            Image(systemName: "plus")
                .font(.body.weight(.semibold))
                .frame(width: 44, height: 44)
                .background(Theme.agentSoft, in: Circle())
                .foregroundStyle(Theme.agent)
        }
        .accessibilityLabel("Add to today")
    }

    private func nextBlockRow(_ block: CalendarBlock) -> some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(spacing: 0) {
                Text(block.start.formatted(date: .omitted, time: .shortened))
                    .font(.headline)
                    .monospacedDigit()
                Text("\(block.minutes) min")
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
            }
            .frame(minWidth: 72)
            VStack(alignment: .leading, spacing: 2) {
                Text(block.title)
                    .font(.headline)
                Text("First step: \(block.firstStep)")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
            Menu {
                ButtonWithIcon("Start", systemImage: "play.fill") { sheet = .focus(blockID: block.id) }
                ButtonWithIcon("Done", systemImage: "checkmark") {
                    store.markDone(block.id)
                    show("Kept. Nice work.")
                }
                ButtonWithIcon("Can’t today", systemImage: "arrow.uturn.forward") {
                    store.moveToTomorrow(block.id)
                    show("Moved to tomorrow at 6pm.")
                }
            } label: {
                Text("Start")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 36)
                    .background(Color(light: 0x3550E6, dark: 0x3550E6), in: Capsule())
                    .foregroundStyle(.white)
            } primaryAction: {
                sheet = .focus(blockID: block.id)
            }
            .accessibilityHint("Press and hold for Done or Can’t today")
        }
    }

    private func taskRow(_ task: TopTask) -> some View {
        HStack(spacing: 12) {
            Button {
                withAnimation { store.toggle(task.id) }
            } label: {
                Image(systemName: task.done ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(task.done ? Theme.kept : Theme.ink2)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel(task.done ? "Reopen: \(task.title)" : "Finish: \(task.title)")
            Text(task.title)
                .strikethrough(task.done)
                .foregroundStyle(task.done ? Theme.ink2 : Theme.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
            if !task.done {
                Button("I’m stuck") { sheet = .stuck(taskID: task.id) }
                    .font(.subheadline)
                    .foregroundStyle(Theme.agent)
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

    private var resetTitle: String {
        store.isDemoAccount ? "Reset the demo" : "Start over"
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

/// A menu button with a title and an icon (works the same on every supported iOS version).
private struct ButtonWithIcon: View {
    let title: String
    let systemImage: String
    var role: ButtonRole?
    let action: () -> Void

    init(_ title: String, systemImage: String, role: ButtonRole? = nil, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.role = role
        self.action = action
    }

    var body: some View {
        Button(role: role, action: action) {
            Label(title, systemImage: systemImage)
        }
    }
}
