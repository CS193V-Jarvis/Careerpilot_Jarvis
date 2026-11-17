import SwiftUI

// The Dashboard (Home tab), rebuilt from the website's renderToday() and kept compact:
// a greeting with one "Ask Career Pilot" bar, three numbers at a glance, Today's focus
// (Apple Intelligence; one compact "Needs your attention" row without it), one Today card
// (the next time block with Start / Done / Can't today, and the top 3, with a single + menu),
// and an event worth going to. Start over is in the ⋯ menu.
// The Apple Intelligence parts are in AI/HomeAI.swift and Dashboard/HomeAIViews.swift.
//
// MOCK: On the Olivia demo account, everything here is demo data from CareerStore.swift, and the
// date is fixed at Tuesday, November 10, 2026 (Demo.today). The "Demo account · sample data" tag by the date says so.
// Search the Dashboard files for "MOCK:" to find each place that will change with real data.

/// Which pop-up sheet is open, if any.
enum DashboardSheet: Identifiable {
    case ask(String)
    case focus(blockID: String)
    case followUp(applicationID: String)
    case brief(applicationID: String)
    case stuck(taskID: String)
    case coverLetter(applicationID: String)
    case addTask
    case editTask(taskID: String)
    case addBlock
    case suggestTasks
    case attention
    case aboutDemo

    var id: String {
        switch self {
        case .ask(let question): return "ask-\(question)"
        case .focus(let id): return "focus-\(id)"
        case .followUp(let id): return "follow-\(id)"
        case .brief(let id): return "brief-\(id)"
        case .stuck(let id): return "stuck-\(id)"
        case .coverLetter(let id): return "cover-\(id)"
        case .addTask: return "add-task"
        case .editTask(let id): return "edit-\(id)"
        case .addBlock: return "add-block"
        case .suggestTasks: return "suggest-tasks"
        case .attention: return "attention"
        case .aboutDemo: return "about-demo"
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

    @Environment(CareerStore.self) private var store
    @State private var sheet: DashboardSheet?
    @State private var toast: String?
    @State private var confirmingReset = false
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
                statsRow
                if let focus {
                    TodayFocusCard(state: focus, candidates: store.focusCandidates,
                                   onAction: run, onRefresh: { Task { await loadFocus() } })
                } else if let first = store.attentionItems.first {
                    // Without Apple Intelligence, this covers the same things as Today's focus.
                    attentionRow(first)
                }
                todayCard
                EventForYouCard(state: weekEvent) { openTab(.discover) }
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
                 ? "This erases your changes on every page and puts back Olivia’s demo data."
                 : "This erases everything you’ve added on every page. Your account stays.")
        }
        .sheet(item: $sheet) { sheet in
            sheetContent(sheet)
        }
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
        case .stuck(let id): sheet = .stuck(taskID: id)
        case .practice: openTab(.interview)
        }
    }

    // MARK: Demo label

    /// Shown only on the Olivia demo account, next to the date: says the page is sample data and opens
    /// "About this demo". It's on the page, not in the top bar, where iOS 26 shrinks it to a lone icon.
    /// Dark text on pale amber: 14:1 in light mode, 11:1 in dark mode.
    private var demoBadge: some View {
        Button { sheet = .aboutDemo } label: {
            HStack(spacing: 4) {
                Text("Demo account · sample data")
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.bold))
            }
            .font(.caption.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Theme.awakeSoft, in: Capsule())
            .foregroundStyle(Theme.ink)
            .frame(minHeight: 44) // tap area
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Demo account with sample data")
        .accessibilityHint("Explains the sample data in this demo")
    }

    // MARK: Header: greeting and the assistant

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                // MOCK: the fixed demo date (Demo.today), and always "Good morning" to match it.
                // Once real dates are used, pick morning / afternoon / evening from the time of day.
                HStack(alignment: .center, spacing: 8) {
                    Text(Demo.today.formatted(.dateTime.weekday(.wide).month(.wide).day()).uppercased())
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.ink2)
                    Spacer(minLength: 0)
                    if store.isDemoAccount {
                        demoBadge
                    }
                }
                Text("Good morning, \(store.name)")
                    .font(.title.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            // One tap opens the assistant chat, which has its own suggested questions.
            Button {
                sheet = .ask("")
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
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            // Same words as on screen, so Voice Control users can say what they see (WCAG 2.5.3).
            .accessibilityLabel("Ask Career Pilot anything")
            .accessibilityHint("Opens a chat with your AI career assistant")
        }
    }

    // MARK: Numbers at a glance

    /// Three numbers in one row; one above another at the largest text sizes.
    private var statsRow: some View {
        let goals = store.careerGoals.filter(\.inProgress)
        return rowLayout(spacing: 0) {
            stat(store.activeApplications.count, "Applications", tabName: "Jobs") { openTab(.jobs) }
            statDivider
            stat(store.upcomingInterviews.count, "Interviews", tabName: "Interview") { openTab(.interview) }
            statDivider
            stat(goals.count, "Goals", tabName: "Profile") { openTab(.profile) }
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
            Divider().frame(height: 36)
        }
    }

    private func stat(_ number: Int, _ label: String, tabName: String,
                      action: @escaping () -> Void) -> some View {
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
        .accessibilityHint("Opens the \(tabName) tab")
    }

    // MARK: Needs your attention (without Apple Intelligence)

    /// One compact row with the most important item. Tapping it opens the full list.
    private func attentionRow(_ item: AttentionItem) -> some View {
        let more = store.attentionItems.count - 1
        return Button { sheet = .attention } label: {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.awake)
                Text(item.text)
                    .font(.subheadline)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if more > 0 {
                    // Dark text on pale amber: amber text would be too faint (3.09:1).
                    Text("+\(more)")
                        .font(.footnote.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Theme.awakeSoft, in: Capsule())
                        .foregroundStyle(Theme.ink)
                }
                Image(systemName: "chevron.right")
                    .font(.footnote.bold())
                    .foregroundStyle(Theme.ink2)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(minHeight: 44)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Needs your attention: \(item.text)\(more > 0 ? " And \(more) more." : "")")
        .accessibilityHint("Shows what needs your attention")
        .accessibilityAddTraits(.isButton)
    }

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
                    if !store.topThree.isEmpty {
                        Text("\(store.topThreeDoneCount) of \(store.topThree.count) done")
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink2)
                            .monospacedDigit()
                    }
                }
                Spacer()
                addMenu
            }
            if let block = store.nextBlock {
                nextBlockSection(block)
                Divider()
            }
            if store.topThree.isEmpty {
                Text(store.nextBlock == nil
                     ? "Nothing planned yet. Tap + to add a task or plan a time block."
                     : "No tasks yet. Tap + to add up to three.")
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(store.topThree) { task in
                    taskRow(task)
                }
            }
        }
        .card()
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

    /// The next time block: when, what, its first step, and Start / Done / Can't today.
    private func nextBlockSection(_ block: CalendarBlock) -> some View {
        let time = block.start.formatted(date: .omitted, time: .shortened)
        let large = typeSize.isAccessibilitySize
        return VStack(alignment: .leading, spacing: 10) {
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

    /// One checklist row: checkbox, task (tap to edit), and "I'm stuck".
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

            // At the largest text sizes, "I'm stuck" moves under the task name.
            rowLayout(spacing: 8) {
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
                if !task.done {
                    Button("I’m stuck") { sheet = .stuck(taskID: task.id) }
                        .buttonStyle(TapTargetTextStyle())
                        .font(.subheadline)
                        .foregroundStyle(Theme.agent)
                        // Starts with the visible words, for Voice Control (WCAG 2.5.3).
                        .accessibilityLabel("I’m stuck on: \(task.title)")
                        .accessibilityHint("Breaks it into four small steps")
                }
            }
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
        // MOCK: the follow-up and cover letter are templates (CareerStore+Resume.swift), and "Approve and
        // send" / "I sent it" only update the app's data. Nothing is emailed.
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
                show("Planned for \(start.formatted(date: .omitted, time: .shortened)).")
            }
        case .attention:
            AttentionSheet(onAction: openAttention)
        case .aboutDemo:
            AboutDemoSheet()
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

extension Theme {
    /// Text on filled blue buttons (.borderedProminent). SwiftUI uses white, which is only 2.87:1 on the
    /// lighter dark-mode blue. This is white in light mode (6.10:1) and near-black in dark mode (6.57:1),
    /// so both pass WCAG 1.4.3 Contrast (4.5:1). Kept here so Theme.swift stays unchanged.
    static let onAccent = Color(light: 0xFFFFFF, dark: 0x0E1118)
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

/// For text-only buttons like "I'm stuck" and "Can't today": the text looks the same,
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
