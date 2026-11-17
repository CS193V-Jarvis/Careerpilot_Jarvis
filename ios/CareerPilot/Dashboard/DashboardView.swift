import SwiftUI

// The Dashboard (Home tab), rebuilt from the website's renderToday() and kept compact so the most
// actionable things fit on one screen without scrolling:
// greeting, the AI assistant's ask bar, two stat cards, the next block, one "needs your attention"
// row, and today's top 3.
//
// Moved off this page: Reset the demo is in "About this demo" (the Demo data badge, top right).
//
// MOCK: Everything this page shows is Talia's demo data from CareerStore.swift, and the date is fixed
// at Tuesday, November 10, 2026 (Demo.today). The "Demo data" badge tells users so. Search the
// Dashboard files for "MOCK:" to find each place that will change once the backend is connected.

/// Which pop-up sheet is open, if any.
enum DashboardSheet: Identifiable {
    case ask(String)
    case focus(blockID: String)
    case followUp(applicationID: String)
    case brief(applicationID: String)
    case stuck(taskID: String)
    case coverLetter(applicationID: String)
    case attention
    case settings
    case addTask
    case editTask(taskID: String)

    var id: String {
        switch self {
        case .ask(let question): return "ask-\(question)"
        case .focus(let id): return "focus-\(id)"
        case .followUp(let id): return "follow-\(id)"
        case .brief(let id): return "brief-\(id)"
        case .stuck(let id): return "stuck-\(id)"
        case .coverLetter(let id): return "cover-\(id)"
        case .attention: return "attention"
        case .settings: return "settings"
        case .addTask: return "add-task"
        case .editTask(let id): return "edit-\(id)"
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
    /// Switches to another tab, for example when a stat card is tapped.
    var openTab: (AppTab) -> Void = { _ in }

    @Environment(CareerStore.self) private var store
    @State private var sheet: DashboardSheet?
    @State private var question = ""
    @State private var toast: String?
    /// The change the Undo bar at the bottom can undo, if any.
    @State private var pendingUndo: PendingUndo?
    /// The text size chosen in Settings, so rows can stack at the largest sizes.
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                greeting
                askBar
                statCards
                nextUpCard
                if let first = store.attentionItems.first {
                    attentionRow(first)
                }
                topThreeCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        // A small title, so the greeting is the one big heading on the page.
        .navigationTitle("Home")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                demoBadge
            }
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
    }

    // MARK: Demo label

    /// Labels the page as sample data, and opens "About this demo" (which also has Reset the demo).
    /// Dark text on pale amber: 14:1 in light mode, 11:1 in dark mode.
    private var demoBadge: some View {
        Button { sheet = .settings } label: {
            Label("Demo data", systemImage: "info.circle")
                .labelStyle(.titleAndIcon)
                .font(.caption.bold())
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Theme.awakeSoft, in: Capsule())
                .foregroundStyle(Theme.ink)
                .frame(minHeight: 44) // tap area
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Demo data")
        .accessibilityHint("Explains the sample data and lets you reset the demo")
    }

    // MARK: Greeting

    private var greeting: some View {
        // MOCK: always "Good morning", because the demo clock is fixed at the morning of Nov 10.
        // Once real dates are used, pick morning / afternoon / evening from the time of day.
        Text("Good morning, \(store.name)")
            .font(.title.bold())
            .accessibilityAddTraits(.isHeader)
    }

    // MARK: Ask bar (AI career assistant)

    private var askBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkles")
                .foregroundStyle(Theme.agent)
                .accessibilityHidden(true) // decorative
            // The placeholder is the field's only visible label, so it uses ink2 (6.32:1) instead of
            // iOS's light gray (1.74:1), and VoiceOver's name matches it word for word, so Voice Control
            // users can say what they see (WCAG 1.4.3 Contrast, 2.5.3 Label in Name).
            TextField("Ask your AI career assistant", text: $question,
                      prompt: Text("Ask your AI career assistant").foregroundStyle(Theme.ink2))
                .submitLabel(.send)
                .onSubmit(ask)
                .accessibilityLabel("Ask your AI career assistant")
            Button(action: ask) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
                    .frame(width: 44, height: 44) // tap area; the icon stays the same size
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Ask")
        }
        .padding(.leading, 14)
        .padding(.trailing, 2)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))
    }

    private func ask() {
        let text = question.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        sheet = .ask(text)
        question = ""
    }

    // MARK: Stat cards

    /// Two small cards side by side (stacked at the largest text sizes), the same height.
    private var statCards: some View {
        let interviews = store.upcomingInterviews
        var nextInterview = "None scheduled"
        if let first = interviews.first, let date = first.interview {
            nextInterview = "Next: \(first.company), \(date.formatted(.dateTime.weekday(.abbreviated)))"
        }
        return rowLayout(spacing: 12) {
            statButton("Active applications", store.activeApplications.count,
                       "\(store.sentThisWeek) sent this week", opens: .jobs, tabName: "Jobs")
            statButton("Upcoming interviews", interviews.count, nextInterview,
                       opens: .interview, tabName: "Interview")
        }
        .fixedSize(horizontal: false, vertical: true) // both cards take the taller one's height
        .buttonStyle(.plain)
    }

    /// A stat card that switches tabs. VoiceOver reads it as one item, number first:
    /// "Active applications, 8. 1 sent this week. Button. Opens the Jobs tab."
    private func statButton(_ label: String, _ number: Int, _ detail: String,
                            opens tab: AppTab, tabName: String) -> some View {
        Button { openTab(tab) } label: {
            StatCard(label: label, number: number, detail: detail)
        }
        .accessibilityLabel("\(label), \(number). \(detail)")
        .accessibilityHint("Opens the \(tabName) tab")
    }

    // MARK: Next up

    @ViewBuilder
    private var nextUpCard: some View {
        if let block = store.nextBlock {
            let time = block.start.formatted(date: .omitted, time: .shortened)
            VStack(alignment: .leading, spacing: 10) {
                // VoiceOver reads this part as one item:
                // "Next up: Application block, 9:00 AM, 90 minutes. First step: …"
                VStack(alignment: .leading, spacing: 4) {
                    Text("Next up")
                        .font(.caption.bold())
                        .foregroundStyle(Theme.agent)
                    rowLayout(spacing: 12, alignment: .firstTextBaseline) {
                        Text(time)
                            .font(.system(.title2, design: .rounded, weight: .bold))
                            .monospacedDigit()
                        VStack(alignment: .leading, spacing: 2) {
                            Text(block.title)
                                .font(.headline)
                            Text("\(block.minutes) min · First step: \(block.firstStep)")
                                .font(.footnote)
                                .foregroundStyle(Theme.ink2)
                                // Two lines normally; the whole step at large text sizes.
                                .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                        }
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Next up: \(block.title), \(time), \(block.minutes) minutes. First step: \(block.firstStep)")
                .accessibilityAddTraits(.isHeader)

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
            .card()
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Text("Nothing else on the calendar today.")
                    .font(.headline)
                Text("Rest counts too.")
                    .foregroundStyle(Theme.ink2)
            }
            .accessibilityElement(children: .combine)
            .card()
        }
    }

    // MARK: Needs your attention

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

    // MARK: Today's top 3

    private var topThreeCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            // "1 of 3 done" sits next to the heading, or under it if there isn't room (large text).
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    topThreeHeading
                    Spacer()
                    topThreeCount
                }
                VStack(alignment: .leading, spacing: 2) {
                    topThreeHeading
                    topThreeCount
                }
            }
            .padding(.bottom, 4)
            if store.topThree.isEmpty {
                Text("No top 3 yet.")
                    .foregroundStyle(Theme.ink2)
            }
            ForEach(store.topThree) { task in
                topThreeRow(task)
            }
            // Shown while there's room: fewer than 3 tasks, or a finished one that can make room.
            if store.canAddTopTask {
                Button { sheet = .addTask } label: {
                    Label("Add a task", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.agent)
                        .frame(minHeight: 44, alignment: .leading) // tap area
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .card()
    }

    private var topThreeHeading: some View {
        Text("Today’s top 3")
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private var topThreeCount: some View {
        if !store.topThree.isEmpty {
            Text("\(store.topThreeDoneCount) of \(store.topThree.count) done")
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
                .monospacedDigit()
        }
    }

    /// One checklist row, 44pt tall: checkbox, task, and a small "I'm stuck" icon.
    private func topThreeRow(_ task: TopTask) -> some View {
        HStack(alignment: typeSize.isAccessibilitySize ? .top : .center, spacing: 0) {
            Button {
                withAnimation { store.toggle(task.id) }
            } label: {
                Image(systemName: task.done ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(task.done ? Theme.kept : Theme.ink2)
                    // 44×44 tap area, with the circle lined up with the card's left edge.
                    .frame(minWidth: 44, minHeight: 44, alignment: .leading)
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

            // Tap the task name to edit it, like Reminders. Hidden from VoiceOver, which uses the actions above.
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
                Button { sheet = .stuck(taskID: task.id) } label: {
                    Image(systemName: "lifepreserver")
                        .foregroundStyle(Theme.ink2)
                        .frame(width: 44, height: 44) // tap area
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("I’m stuck on: \(task.title)")
                .accessibilityHint("Breaks it into four small steps")
            }
        }
        // Long-press a row for Edit and Remove, the usual iPhone shortcut.
        .contextMenu {
            Button("Edit", systemImage: "pencil") { sheet = .editTask(taskID: task.id) }
            Button("Remove", systemImage: "trash", role: .destructive) { removeTask(task) }
        }
    }

    /// Removes a task, with Undo.
    private func removeTask(_ task: TopTask) {
        guard let index = store.topThree.firstIndex(where: { $0.id == task.id }) else { return }
        store.removeTopTask(task.id)
        offerUndo("Removed “\(task.title)”.") {
            store.restoreTopTask(task, at: index)
        }
    }

    // MARK: Sheets and toast

    @ViewBuilder
    private func sheetContent(_ sheet: DashboardSheet) -> some View {
        switch sheet {
        case .ask(let question):
            AskSheet(question: question)
        case .focus(let blockID):
            if let block = store.blocks.first(where: { $0.id == blockID }) {
                FocusSheet(block: block) { timeUp in
                    store.markDone(blockID)
                    show(timeUp ? "Time’s up. Stopping on time counts as a win." : "Kept. Nice work.")
                }
            }
        // MOCK: the follow-up and cover letter are templates (CareerStore+Resume.swift), and "Approve and
        // send" / "I sent it" only update the demo data. Nothing is emailed until the backend can send it.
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
                StuckSheet(task: task)
            }
        case .attention:
            AttentionSheet(onAction: openAttention)
        case .settings:
            AboutDemoSheet {
                store.resetDemo()
                show("Demo reset. Everything is back to the start.")
            }
        case .addTask:
            // When the list is full, adding replaces the first finished task (see addTopTask).
            let replacing = store.topThree.count >= CareerStore.topThreeLimit
                ? store.topThree.first(where: \.done) : nil
            TopTaskSheet(task: nil, replacing: replacing, onSave: { title in
                if store.addTopTask(title) { show("Added to your top 3.") }
            })
        case .editTask(let taskID):
            if let task = store.topThree.first(where: { $0.id == taskID }) {
                TopTaskSheet(task: task, replacing: nil,
                             onSave: { store.renameTopTask(taskID, to: $0) },
                             onRemove: { removeTask(task) })
            }
        }
    }

    /// Lays out `content` side by side normally, and one above another at the largest text sizes,
    /// so nothing gets squashed (WCAG 1.4.4 Resize Text). Use it like an HStack: `rowLayout { … }`.
    private func rowLayout<Content: View>(spacing: CGFloat? = nil,
                                          alignment: VerticalAlignment = .center,
                                          @ViewBuilder _ content: () -> Content) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: spacing))
            : AnyLayout(HStackLayout(alignment: alignment, spacing: spacing))
        return layout(content)
    }

    /// Shows a short message at the bottom and has VoiceOver read it aloud (WCAG 4.1.3 Status Messages).
    /// Without VoiceOver on, the announcement does nothing.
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
// These two styles keep a button's look but make the area you can tap at least 44pt.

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

/// A small stat card: the number, what it counts, and one line of detail.
struct StatCard: View {
    let label: String
    let number: Int
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(number)")
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .monospacedDigit()
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.footnote.bold())
                    .foregroundStyle(Theme.ink2)
                    .accessibilityHidden(true) // decorative
            }
            Text(label)
                .font(.subheadline.weight(.semibold))
            Text(detail)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
        }
        // Fills the height its row gives it, so two cards side by side match.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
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
