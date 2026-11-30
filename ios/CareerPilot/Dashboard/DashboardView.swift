import SwiftUI

// The Dashboard (Home tab), rebuilt from the website's renderToday() and kept compact:
// a greeting with one "Ask Career Pilot" bar, three numbers at a glance, one Today card (the next time
// block with Start / Done / Can't today, then one To do list: Apple Intelligence's picks, or what needs
// your attention without it, followed by your top 3; a single + menu), and an event worth going to. Start over is in the ⋯ menu.
// The Apple Intelligence parts are in AI/HomeAI.swift and Dashboard/HomeAIViews.swift.
//
// MOCK: On the Olivia demo account, everything here is demo data from CareerStore.swift, and the
// date is fixed at Tuesday, November 10, 2026 (Demo.today). Other accounts use the real date. "About this demo" on the Profile tab says so.
// Search for "PLACEHOLDER" and "MOCK:" to find each place that shows sample data; each is labeled on screen.

/// Which pop-up sheet is open, if any.
enum DashboardSheet: Identifiable {
    case ask(String)
    case focus(blockID: String)
    case followUp(applicationID: String)
    case brief(applicationID: String)
    case coverLetter(applicationID: String)
    case newCoverLetter
    case addTask
    case editTask(taskID: String)
    case addBlock
    case suggestTasks
    case attention

    var id: String {
        switch self {
        case .ask(let question): return "ask-\(question)"
        case .focus(let id): return "focus-\(id)"
        case .followUp(let id): return "follow-\(id)"
        case .brief(let id): return "brief-\(id)"
        case .coverLetter(let id): return "cover-\(id)"
        case .newCoverLetter: return "new-cover-letter"
        case .addTask: return "add-task"
        case .editTask(let id): return "edit-\(id)"
        case .addBlock: return "add-block"
        case .suggestTasks: return "suggest-tasks"
        case .attention: return "attention"
        }
    }
}

/// Something that was just changed and can be undone from the Undo bar.
struct PendingUndo: Identifiable {
    let id = UUID()
    let message: String
    let undo: () -> Void
}

struct DashboardView: View {
    /// Switches to another tab, for example when a number at the top is tapped.
    var openTab: (AppTab) -> Void = { _ in }
    /// Opens Profile with one of its editors showing, for example the Career goal editor from "Goals".
    var openProfileEditor: (ProfileEditor) -> Void = { _ in }
    /// Opens the app-wide assistant chat (ContentView). Without it, Home opens its own chat sheet.
    var openChat: (() -> Void)?
    /// Starts the app tour (Shared/AppTour.swift), from the ⋯ menu.
    var startTour: () -> Void = {}

    @Environment(CareerStore.self) private var store
    @State private var sheet: DashboardSheet?
    @State private var toast: String?
    @State private var confirmingReset = false
    @State private var confirmingSignOut = false
    @State private var showingAppearance = false
    @State private var showingHelp = false
    /// Set by "Got it" on the tip that explains the + button. Remembered on this phone.
    @AppStorage("tips.todayPlus.hidden") private var plusTipHidden = false
    /// Suggestions and attention items you checked off (by id). They stay on the list, crossed out.
    @State private var checkedOff: Set<String> = []
    /// Done suggestions and attention items removed with "Clear completed" (by id).
    @State private var cleared: Set<String> = []
    /// The change the Undo bar at the bottom can undo, if any.
    @State private var pendingUndo: PendingUndo?
    /// nil when Apple Intelligence isn't available, so the AI cards don't show.
    @State private var focus: TodayFocusState?
    @State private var weekEvent: WeekEventState = .none
    /// The text size chosen in Settings, so rows can stack at the largest sizes.
    @Environment(\.dynamicTypeSize) private var typeSize
    private let aiAvailable = CareerAI.availability == .available

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                header
                // The numbers show from the start, so it's clear where applications, interviews and
                // goals go (issue #213). At zero, each says where to add one.
                statsRow
                if store.showsGetStarted {
                    // A new account: first steps to try (Dashboard/GetStartedCard.swift).
                    GetStartedCard(open: openGetStarted) { lastStep in
                        offerUndo("All first steps done.") {
                            withAnimation { store.toggleGetStarted(lastStep) }
                        }
                    }
                        .transition(.opacity)
                }
                todayCard
                EventForYouCard(state: weekEvent) { openTab(.discover) }
                // PLACEHOLDER (labeled): on the shared demo account, everything is sample data.
                if store.isDemoAccount {
                    Label("Demo account: everything here is sample data for a made-up student, Olivia. Its date is fixed at Tuesday, November 10.",
                          systemImage: "info.circle")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 4)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Home")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ButtonWithIcon("Appearance", systemImage: "paintpalette") {
                        showingAppearance = true
                    }
                    ButtonWithIcon("Help", systemImage: "questionmark.circle") {
                        showingHelp = true
                    }
                    ButtonWithIcon("Take the tour", systemImage: "map") {
                        startTour()
                    }
                    ButtonWithIcon(resetTitle, systemImage: "arrow.counterclockwise", role: .destructive) {
                        confirmingReset = true
                    }
                    // Its own section, so it isn't mistaken for Reset. Goes back to Sign in / Create account.
                    Section {
                        ButtonWithIcon("Sign out", systemImage: "rectangle.portrait.and.arrow.right") {
                            confirmingSignOut = true
                        }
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
                 ? "This erases your changes on every page and puts back Olivia’s demo data."
                 : "This erases everything you’ve added on every page. Your account stays.")
        }
        .signOutConfirmation(isPresented: $confirmingSignOut)
        .sheet(item: $sheet) { sheet in
            sheetContent(sheet)
        }
        .sheet(isPresented: $showingAppearance) { AppearanceSheet() }
        .sheet(isPresented: $showingHelp) { HelpSheet() }
        .toast($toast)
        // The Undo bar has no time limit: it stays until Undo, ✕, or the next change replaces it, so
        // everyone has time to reach it (WCAG 2.2.1 Timing Adjustable). It sits in its own space above
        // the tab bar, so the page scrolls above it instead of being covered.
        .safeAreaInset(edge: .bottom) {
            if let pendingUndo {
                UndoBar(message: pendingUndo.message) {
                    pendingUndo.undo()
                    self.pendingUndo = nil
                    show("Undone.")
                } onClose: {
                    withAnimation { self.pendingUndo = nil }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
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
        case .practice: openTab(.interview)
        }
    }

    // MARK: Demo label

    // MARK: Header: greeting and the assistant

    /// "Good morning" on the demo (its fixed day starts in the morning); otherwise by the time of day.
    private var greeting: String {
        guard !Demo.isOn else { return "Good morning" }
        switch Calendar.current.component(.hour, from: .now) {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        default: return "Good evening"
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                // Today's date: the real one, or the demo's fixed Tuesday on the demo account.
                Text(Demo.today.formatted(.dateTime.weekday(.wide).month(.wide).day()).uppercased())
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.ink2)
                Text("\(greeting), \(store.name)")
                    .font(.title.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            // One tap opens the assistant chat, which has its own suggested questions.
            Button {
                openAsk()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(Theme.agent)
                        .accessibilityHidden(true) // decorative
                    Text("Ask Career Pilot anything")
                        .foregroundStyle(Theme.ink2)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(minHeight: 48)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.border))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            // Same words as on screen, so Voice Control users can say what they see (WCAG 2.5.3).
            .accessibilityLabel("Ask Career Pilot anything")
            .accessibilityHint("Opens a chat with your AI career assistant")
        }
    }

    /// Opens the assistant chat.
    /// A blank question opens the app-wide chat when there is one; a ready question gets its own sheet.
    private func openAsk(_ question: String = "") {
        if question.isEmpty, let openChat { openChat() } else { sheet = .ask(question) }
    }

    private func openGetStarted(_ step: GetStarted.Step) {
        switch step {
        case .jobs: openTab(.jobs)
        case .discover: openTab(.discover)
        case .goal: openProfileEditor(.basics)
        case .ask: openAsk()
        }
    }

    // MARK: Numbers at a glance

    /// Three numbers in one row; one above another at the largest text sizes.
    /// Each one is a shortcut (issue #100): the "›" and the line under the label say where it goes,
    /// and at 0 that line says where to add one instead.
    private var statsRow: some View {
        let applications = store.activeApplications.count
        // Interviews without a date yet count too: they're real, the date just isn't known.
        let interviews = store.upcomingInterviews.count + store.unscheduledInterviews.count
        let goals = store.careerGoals.filter(\.inProgress).count
        let noGoal = store.careerGoals.isEmpty
        return rowLayout(spacing: 0) {
            // Applications are added on Jobs ("Add a role").
            stat(applications, "Applications",
                 hint: applications == 0 ? "Add on Jobs" : "See on Jobs",
                 accessibilityHint: applications == 0
                    ? "Opens the Jobs tab, where you add a role" : "Opens the Jobs tab") { openTab(.jobs) }
            statDivider
            // An interview is a role moved to the Interview stage on Jobs, so with none, go there.
            stat(interviews, "Interviews",
                 hint: interviews == 0 ? "Add on Jobs" : "See on Interview",
                 accessibilityHint: interviews == 0
                    ? "Opens the Jobs tab. Move a role to Interview to add one"
                    : "Opens the Interview tab") {
                openTab(interviews == 0 ? .jobs : .interview)
            }
            statDivider
            // With no goal set, open the Career goal editor on Profile instead of just the tab.
            stat(goals, "Goals",
                 hint: noGoal ? "Set one" : "See on Profile",
                 accessibilityHint: noGoal
                    ? "Opens the Career goal editor on Profile" : "Opens the Profile tab") {
                if noGoal { openProfileEditor(.basics) } else { openTab(.profile) }
            }
        }
        .padding(.vertical, 8)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line))
    }

    @ViewBuilder
    private var statDivider: some View {
        if typeSize.isAccessibilitySize {
            Divider().padding(.horizontal, 16)
        } else {
            Divider().frame(height: 48)
        }
    }

    /// One number: the count, its label with a "›", and a line saying where tapping it goes.
    private func stat(_ number: Int, _ label: String, hint: String, accessibilityHint: String,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text("\(number)")
                    .font(.title2.bold())
                    .monospacedDigit()
                HStack(spacing: 2) {
                    Text(label)
                    Image(systemName: "chevron.right")
                        .imageScale(.small)
                }
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
                Text(hint)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tint)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(number) \(label)")
        .accessibilityHint(accessibilityHint)
    }

    // MARK: Needs your attention (without Apple Intelligence)

    /// What the attention list's buttons do (the list itself is AttentionSheet).
    private func openAttention(_ item: AttentionItem) {
        switch item.action {
        case .followUp: sheet = .followUp(applicationID: item.applicationID)
        case .brief: sheet = .brief(applicationID: item.applicationID)
        case .coverLetter: sheet = .coverLetter(applicationID: item.applicationID)
        }
    }

    // MARK: Today: next time block and top 3, in one card

    private var todayCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Today")
                        .font(.title3.bold())
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer()
                addMenu
            }
            if let block = store.nextBlock {
                nextBlockSection(block)
            }
            // Done blocks stay here, crossed out, until Clear completed, like finished tasks (issue #198).
            let finishedBlocks = store.finishedBlocksToday
            if !finishedBlocks.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(finishedBlocks) { finishedBlockRow($0) }
                }
            }
            if store.nextBlock != nil || !finishedBlocks.isEmpty {
                Divider()
            }
            toDoList
            // Not with the Get started card too: one set of tips at a time.
            if !plusTipHidden && !store.showsGetStarted {
                plusTip
            }
        }
        .card()
    }

    /// A short tip that explains what the + button adds. "Got it" hides it.
    private var plusTip: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("What you can add with +", systemImage: "plus.circle")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.agent)
            tipLine("Add a task", "It goes on your To do list (up to 3). Tap a task to edit it, tap its circle when it’s done, or press and hold it to remove it.")
            tipLine("Plan a time block", "Set a time to work on something, with a tiny first step. It shows as Next up, with Start, Done and Can’t today.")
            if aiAvailable {
                tipLine("Suggest tasks", "The AI suggests tasks from your applications and goals. Pick the ones you want.")
            }
            Button("Got it") {
                withAnimation { plusTipHidden = true }
            }
            .font(.subheadline.weight(.semibold))
            .frame(minHeight: 44)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.agentSoft, in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .contain)
    }

    private func tipLine(_ title: String, _ detail: String) -> some View {
        (Text(title).fontWeight(.semibold) + Text(": \(detail)"))
            .font(.footnote)
            .foregroundStyle(Theme.ink)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: To do: one list for today

    /// A Focus pick from Apple Intelligence with the action it points to.
    private struct SuggestedToDo: Identifiable {
        let item: FocusItem
        /// nil once its action is done (for example the follow-up was sent).
        let candidate: FocusCandidate?
        let checked: Bool
        var id: String { item.candidateID }
        var done: Bool { checked || candidate == nil }
        var title: String { item.title.isEmpty ? (candidate?.text ?? "") : item.title }
    }

    /// Apple Intelligence's picks. Done ones stay, crossed out: checked off, or their action was done.
    private var suggestedToDos: [SuggestedToDo] {
        guard case .ready(let daily)? = focus else { return [] }
        let candidates = store.focusCandidates
        return daily.items.filter { !cleared.contains($0.candidateID) }.map { item in
            SuggestedToDo(item: item, candidate: candidates.first { $0.id == item.candidateID },
                          checked: checkedOff.contains(item.candidateID))
        }
    }

    /// One to-do list: Apple Intelligence's picks (or, without it, what needs your attention) first,
    /// then your own tasks.
    private var toDoList: some View {
        let suggested = suggestedToDos
        let attention = focus == nil ? store.attentionItems.filter { !cleared.contains($0.id) } : []
        let total = suggested.count + attention.count + store.topThree.count
        let doneCount = suggested.filter(\.done).count + attention.filter { checkedOff.contains($0.id) }.count
            + store.topThreeDoneCount
        // Clear completed also takes today's finished time blocks off the card.
        let clearCount = doneCount + store.finishedBlocksToday.count
        let loading = focus == .loading
        let empty = suggested.isEmpty && attention.isEmpty && store.topThree.isEmpty && !loading
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 8) {
                Text("To do")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                if focus != nil { AILabel() }
                Spacer()
                if total > 0 {
                    Text("\(doneCount) of \(total) done")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                        .monospacedDigit()
                }
                if let focus, focus != .loading {
                    Button { Task { await loadFocus() } } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.body.weight(.semibold))
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Refresh suggestions")
                }
            }
            if loading {
                Text("Looking at your applications and plan…")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
            } else if case .failed(let reason)? = focus {
                Text("Couldn’t get suggestions. \(reason)")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            } else if case .ready(let daily)? = focus, !suggested.isEmpty, !daily.summary.isEmpty {
                Text(daily.summary)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(suggested) { suggestion in
                    suggestedRow(suggestion)
                }
                ForEach(attention) { item in
                    attentionToDoRow(item)
                }
                ForEach(store.topThree) { task in
                    taskRow(task)
                }
            }
            if empty {
                Text("Nothing to do yet. Tap + to add a task.")
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if clearCount > 0 {
                Button {
                    clearCompleted(suggested: suggested, attention: attention)
                } label: {
                    Label(clearCount == 1 ? "Clear 1 completed" : "Clear \(clearCount) completed", systemImage: "trash")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(TapTargetTextStyle())
                .foregroundStyle(Theme.agent)
                .accessibilityHint("Removes checked-off items from the list. You can undo it.")
            }
        }
    }

    /// Removes everything checked off: your done tasks, done suggestions and today's finished time
    /// blocks, with Undo.
    private func clearCompleted(suggested: [SuggestedToDo], attention: [AttentionItem]) {
        let doneTasks = store.topThree.enumerated().filter { $0.element.done }
        let doneIDs = Set(suggested.filter(\.done).map(\.id) + attention.map(\.id).filter { checkedOff.contains($0) })
        let doneBlocks = store.finishedBlocksToday.map(\.id)
        let count = doneTasks.count + doneIDs.count + doneBlocks.count
        guard count > 0 else { return }
        withAnimation {
            for (_, task) in doneTasks { store.removeTask(task.id) }
            cleared.formUnion(doneIDs)
            store.setCleared(doneBlocks, true)
        }
        offerUndo(count == 1 ? "Cleared 1 completed item." : "Cleared \(count) completed items.") {
            // Put tasks back in their old places, first to last.
            for (index, task) in doneTasks { store.restoreTopTask(task, at: index) }
            cleared.subtract(doneIDs)
            store.setCleared(doneBlocks, false)
        }
    }

    /// A time block marked Done: crossed out with a filled check, like a finished task. Tap the
    /// circle to uncheck it (it's planned again).
    private func finishedBlockRow(_ block: CalendarBlock) -> some View {
        let time = block.start.formatted(date: .omitted, time: .shortened)
        return HStack(alignment: .top, spacing: 8) {
            Button {
                withAnimation { store.undoMarkDone(block.id) }
            } label: {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(Theme.kept)
                    .frame(width: 44, height: 44) // tap area
                    .contentShape(Rectangle())
            }
            // VoiceOver: "Time block: Application block, 9:00 AM. Done. Toggle button."
            .accessibilityLabel("Time block: \(block.title), \(time)")
            .accessibilityValue("Done")
            .accessibilityAddTraits(.isToggle)
            .accessibilityHint("Unchecks it, so it's planned again")

            VStack(alignment: .leading, spacing: 4) {
                Text(block.title)
                    .strikethrough()
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                Label("Time block · \(time), \(block.minutes) min", systemImage: "calendar")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.ink2)
            }
            .padding(.top, 11)
            .accessibilityHidden(true)
            Spacer(minLength: 0)
        }
        .padding(.bottom, 4)
    }

    /// A suggestion, shown like your own tasks: a circle to check it off, the text, a small
    /// "Suggested" tag (so you know Apple Intelligence picked it), why it matters, and its button.
    private func suggestedRow(_ suggestion: SuggestedToDo) -> some View {
        toDoRow(id: suggestion.id, title: suggestion.title, done: suggestion.done,
                tag: ("Suggested", "sparkles", Theme.agent), detail: suggestion.item.reason,
                button: suggestion.candidate.map { TodayFocusCard.buttonTitle($0.action) },
                buttonLabel: nil) {
            if let candidate = suggestion.candidate { run(candidate.action) }
        }
    }

    /// Without Apple Intelligence: something that needs your attention, shown like your own tasks.
    private func attentionToDoRow(_ item: AttentionItem) -> some View {
        toDoRow(id: item.id, title: item.text, done: checkedOff.contains(item.id),
                tag: ("Needs attention", "exclamationmark.circle", Theme.ink2),
                detail: "", button: item.buttonTitle,
                buttonLabel: item.spokenTitle(company: store.application(item.applicationID)?.company ?? "")) {
            openAttention(item)
        }
    }

    /// The shared look for suggestions and attention items: the same circle and text as a task,
    /// crossed out with a filled check when done. Tap the circle to check it off or back on.
    private func toDoRow(id: String, title: String, done: Bool, tag: (String, String, Color), detail: String,
                         button: String?, buttonLabel: String?, action: @escaping () -> Void) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Button {
                withAnimation {
                    if checkedOff.contains(id) { checkedOff.remove(id) } else { checkedOff.insert(id) }
                }
            } label: {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(done ? Theme.kept : Theme.ink2)
                    .frame(width: 44, height: 44) // tap area
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(title)
            .accessibilityValue(done ? "Done" : "Not done")
            .accessibilityAddTraits(.isToggle)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .strikethrough(done)
                    .foregroundStyle(done ? Theme.ink2 : Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityHidden(true)
                Label(tag.0, systemImage: tag.1)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(tag.2)
                if !detail.isEmpty && !done {
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let button, !done {
                    Button(button, action: action)
                        .buttonStyle(TapTargetChipStyle())
                        .accessibilityLabel(buttonLabel ?? button)
                }
            }
            .padding(.top, 11)
            Spacer(minLength: 0)
        }
        .padding(.bottom, 4)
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
            ButtonWithIcon("Draft a cover letter", systemImage: "envelope") { sheet = .newCoverLetter }
        } label: {
            Image(systemName: "plus")
                .font(.body.weight(.semibold))
                .frame(width: 44, height: 44)
                .background(Theme.agentSoft, in: Circle())
                .foregroundStyle(Theme.agent)
        }
        .accessibilityLabel("Add to today")
    }

    /// The next time block: when, what, its first step, and Start / Done / Can't today.
    private func nextBlockSection(_ block: CalendarBlock) -> some View {
        let time = block.start.formatted(date: .omitted, time: .shortened)
        let large = typeSize.isAccessibilitySize
        return VStack(alignment: .leading, spacing: 10) {
            // A small label naming what this is, with an ⓘ that explains it only when tapped (issue #158).
            HStack(spacing: 4) {
                Text("Next time block")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.ink2)
                    .textCase(.uppercase)
                InfoButton(title: "What’s a time block?", text: CalendarBlock.explanation)
            }
            // VoiceOver reads this part as one item:
            // "Next up: Application block, 9:00 AM, 90 minutes. First step: …"
            rowLayout(spacing: 14) {
                VStack(alignment: large ? .leading : .center, spacing: 0) {
                    Text(time)
                        .font(.headline)
                        .monospacedDigit()
                    Text("\(block.minutes) min")
                        .font(.caption)
                        .foregroundStyle(Theme.ink2)
                }
                .frame(minWidth: large ? nil : 72)
                VStack(alignment: .leading, spacing: 2) {
                    Text(block.title)
                        .font(.headline)
                    Text("First step: \(block.firstStep)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                        // Two lines normally; the whole step at large text sizes.
                        .lineLimit(large ? nil : 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Next up: \(block.title), \(time), \(block.minutes) minutes. First step: \(block.firstStep)")

            // Visible buttons rather than a press-and-hold menu, so they're easy to find
            // (Nielsen: recognition rather than recall).
            rowLayout(spacing: 8) {
                Button("Start") { sheet = .focus(blockID: block.id) }
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(Theme.onAccent)
                    .accessibilityHint("Opens a \(block.minutes)-minute focus timer")
                Button("Done") {
                    store.markDone(block.id)
                    show("Kept. Nice work.")
                }
                .buttonStyle(.bordered)
                Button("Can’t today") {
                    let blockID = block.id
                    store.moveToTomorrow(blockID)
                    offerUndo("Moved to tomorrow at 6pm.") {
                        store.undoMoveToTomorrow(blockID)
                    }
                }
                .buttonStyle(TapTargetTextStyle())
                .foregroundStyle(Theme.ink2)
                .accessibilityHint("Moves it to tomorrow at 6pm")
            }
        }
    }

    /// One checklist row: checkbox and task (tap to edit).
    private func taskRow(_ task: TopTask) -> some View {
        HStack(alignment: typeSize.isAccessibilitySize ? .top : .center, spacing: 8) {
            Button {
                withAnimation { store.toggle(task.id) }
            } label: {
                Image(systemName: task.done ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(task.done ? Theme.kept : Theme.ink2)
                    .frame(width: 44, height: 44) // tap area
                    .contentShape(Rectangle())
            }
            // VoiceOver reads the circle as a checkbox: "Edit the Lumen Labs cover letter.
            // Not done. Toggle button." The task name next to it is hidden so it isn't read twice.
            .accessibilityLabel(task.title)
            .accessibilityValue(task.done ? "Done" : "Not done")
            .accessibilityAddTraits(.isToggle)
            // VoiceOver users edit or remove from the Actions rotor (swipe up or down on the checkbox).
            .accessibilityAction(named: "Edit task") { sheet = .editTask(taskID: task.id) }
            .accessibilityAction(named: "Remove task") { removeTask(task) }

            // Tap the task name to edit it, like Reminders. Hidden from VoiceOver (actions above).
            Button { sheet = .editTask(taskID: task.id) } label: {
                Text(task.title)
                    .strikethrough(task.done)
                    .foregroundStyle(task.done ? Theme.ink2 : Theme.ink)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHidden(true)
        }
        // Long-press a row for Edit and Remove, the usual iPhone shortcut.
        .contextMenu {
            Button { sheet = .editTask(taskID: task.id) } label: {
                Label("Edit", systemImage: "pencil")
            }
            Button(role: .destructive) { removeTask(task) } label: {
                Label("Remove", systemImage: "trash")
            }
        }
    }

    /// Removes a task, with Undo.
    private func removeTask(_ task: TopTask) {
        guard let index = store.topThree.firstIndex(where: { $0.id == task.id }) else { return }
        withAnimation { store.removeTask(task.id) }
        offerUndo("Removed “\(task.title)”.") {
            store.restoreTopTask(task, at: index)
        }
    }

    private var resetTitle: String {
        store.isDemoAccount ? "Reset the demo" : "Start over"
    }

    // MARK: Sheets and messages

    @ViewBuilder
    private func sheetContent(_ sheet: DashboardSheet) -> some View {
        switch sheet {
        case .ask(let question):
            AskSheet(question: question)
                .environment(store)
        case .focus(let blockID):
            if let block = store.blocks.first(where: { $0.id == blockID }) {
                FocusSheet(block: block) { timeUp in
                    store.markDone(blockID)
                    show(timeUp ? "Time’s up. Stopping on time counts as a win." : "Kept. Nice work.")
                }
            }
        // MOCK (labeled): the follow-up and cover letter are templates (CareerStore+Resume.swift). The
        // buttons copy the text and update the application; nothing is emailed. DraftSheet says so.
        case .followUp(let applicationID):
            if let app = store.application(applicationID) {
                DraftSheet(title: "Follow up: \(app.company)", to: "\(app.company) recruiting",
                           initialText: store.followUpDraft(for: app), confirmTitle: "Copy, then mark as sent") {
                    store.markFollowUpSent(applicationID)
                    show("Copied. Follow-up to \(app.company) marked as sent.")
                }
            }
        case .coverLetter(let applicationID):
            if let app = store.application(applicationID) {
                CoverLetterSheet(applicationID: applicationID) {
                    store.markApplied(applicationID)
                    show("Copied. \(app.company) moved to Applied.")
                }
            }
        case .newCoverLetter:
            CoverLetterStart()
                .environment(store)
        case .brief(let applicationID):
            if let app = store.application(applicationID) {
                BriefSheet(application: app)
            }
        case .suggestTasks:
            SuggestTasksSheet(context: store.assistantContext, existing: store.topThree.map(\.title),
                              room: CareerStore.topTaskLimit - store.topThree.count) { tasks in
                for task in tasks { store.addTask(task) }
                show(tasks.count == 1 ? "Added to today’s top 3." : "Added \(tasks.count) tasks to today’s top 3.")
            }
        case .addTask:
            TopTaskSheet(task: nil, onSave: { title in
                store.addTask(title)
                show("Added to today’s top 3.")
            })
        case .editTask(let taskID):
            if let task = store.topThree.first(where: { $0.id == taskID }) {
                TopTaskSheet(task: task,
                             onSave: { store.renameTopTask(taskID, to: $0) },
                             onRemove: { removeTask(task) })
            }
        case .addBlock:
            AddBlockSheet { title, start, minutes, firstStep in
                store.addBlock(title: title, start: start, minutes: minutes, firstStep: firstStep)
                // Home only shows today's blocks, so say when a later one will appear.
                if Demo.calendar.isDate(start, inSameDayAs: Demo.today) {
                    show("Planned for \(start.formatted(date: .omitted, time: .shortened)).")
                } else {
                    show("Planned for \(start.formatted(.dateTime.weekday(.wide).month().day().hour().minute())). "
                         + "It shows on Home that day.")
                }
            }
        case .attention:
            AttentionSheet(onAction: openAttention)
        }
    }

    /// Lays out `content` side by side normally, and one above another at the largest text sizes,
    /// so nothing gets squashed (WCAG 1.4.4 Resize Text). Use it like an HStack: `rowLayout { … }`.
    private func rowLayout<Content: View>(spacing: CGFloat? = nil,
                                          @ViewBuilder _ content: () -> Content) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: spacing))
            : AnyLayout(HStackLayout(spacing: spacing))
        return layout(content)
    }

    /// Shows a short message at the bottom and has VoiceOver read it aloud (WCAG 4.1.3 Status Messages).
    private func show(_ message: String) {
        withAnimation { toast = message }
        announce(message)
    }

    /// Shows the Undo bar for a change that just happened (Nielsen: user control and freedom).
    private func offerUndo(_ message: String, undo: @escaping () -> Void) {
        toast = nil
        withAnimation { pendingUndo = PendingUndo(message: message, undo: undo) }
        announce("\(message) Undo is available at the bottom of the screen.")
    }

    /// Has VoiceOver read a message aloud. Without VoiceOver on, this does nothing.
    private func announce(_ message: String) {
        Task { @MainActor in
            // Most messages appear as a sheet or dialog closes. VoiceOver can cut off an announcement
            // while it moves focus back to the page, so wait a moment first.
            try? await Task.sleep(for: .milliseconds(500))
            AccessibilityNotification.Announcement(message).post()
        }
    }
}

// MARK: - Small pieces

/// A small ⓘ that shows a short explanation in a bubble when tapped, and nothing otherwise.
private struct InfoButton: View {
    let title: String
    let text: String
    @State private var showing = false

    var body: some View {
        Button {
            showing = true
        } label: {
            Image(systemName: "info.circle")
                .font(.subheadline)
                .foregroundStyle(Theme.agent)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .popover(isPresented: $showing) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                Text(text)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(idealWidth: 300)
            .foregroundStyle(Theme.ink)
            // A small bubble next to the ⓘ on iPhone too, not a full-screen sheet.
            .presentationCompactAdaptation(.popover)
        }
    }
}

// Tap areas: Apple asks for at least 44×44pt; WCAG 2.5.8 asks for at least 24×24pt.

/// Looks exactly like ChipStyle (the blue pill), but the tappable area is at least 44pt tall.
/// A separate style so the shared ChipStyle, used on other pages, stays unchanged.
struct TapTargetChipStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        ChipStyle().makeBody(configuration: configuration)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
    }
}

/// For text-only buttons like "Can't today": the text looks the same,
/// but the tappable area is at least 44×44pt, and it dims while pressed.
struct TapTargetTextStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}

/// The bar at the bottom after "Can't today" or removing a task: what happened, Undo, and close.
/// Same dark look as the toast. Light text on dark: 15.9:1 in light mode, 14:1 in dark mode.
struct UndoBar: View {
    let message: String
    let onUndo: () -> Void
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Text(message)
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity, alignment: .leading)
            Button("Undo", action: onUndo)
                .font(.subheadline.bold())
                .buttonStyle(TapTargetTextStyle())
                .padding(.horizontal, 8)
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.footnote.bold())
                    .frame(width: 44, height: 44) // tap area
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss")
        }
        .padding(.leading, 16)
        .padding(.trailing, 4)
        .padding(.vertical, 2)
        .background(Theme.ink, in: RoundedRectangle(cornerRadius: 22))
        .foregroundStyle(Theme.card)
        .shadow(color: .black.opacity(0.15), radius: 8, y: 2)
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
        // Read as one item: "First step, 2 minutes. Open the cover letter draft…"
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        DashboardView()
    }
    .environment(CareerStore())
    .environment(AuthModel())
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
