import SwiftUI

// The pop-up sheets the Dashboard opens. Each matches a sheet on the website.

/// The AI career assistant: a chat with Apple Intelligence that knows your job search.
/// (The chat itself is in AI/CareerAssistant.swift.)
struct AskSheet: View {
    let question: String
    @Environment(CareerStore.self) private var store

    var body: some View {
        AssistantChatView(firstQuestion: question, store: store)
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
    }
}

/// A countdown for a calendar block, like the website's focus session.
/// It finishes by itself at 0:00, and asks before Close ends it early.
struct FocusSheet: View {
    let block: CalendarBlock
    /// Called when the session is finished; `timeUp` is true when the timer reached 0:00.
    let onFinish: (_ timeUp: Bool) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var startedAt = Date()
    @State private var confirmingClose = false
    /// 64pt at the default text size, and grows with the text setting like Large Title does.
    @ScaledMetric(relativeTo: .largeTitle) private var timerSize: CGFloat = 64

    var body: some View {
        NavigationStack {
            // Scrolls, so the Finish button stays reachable at large text sizes.
            ScrollView {
                VStack(spacing: 20) {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        let left = max(0, block.minutes * 60 - Int(context.date.timeIntervalSince(startedAt)))
                        Text(String(format: "%d:%02d", left / 60, left % 60))
                            .font(.system(size: timerSize, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            // Shrinks a little rather than wrapping onto two lines on narrow phones.
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            // VoiceOver: "Time left, 89 minutes 59 seconds" instead of "89:59".
                            .accessibilityLabel("Time left")
                            .accessibilityValue("\(left / 60) minutes \(left % 60) seconds")
                            .accessibilityAddTraits(.updatesFrequently)
                    }
                    Text("Time left")
                        .foregroundStyle(Theme.ink2)
                        .accessibilityHidden(true) // already part of the timer's label
                    FirstStepBox(text: block.firstStep)
                    Button {
                        finish(timeUp: false)
                    } label: {
                        Text("Finish")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(Theme.onAccent)
                    .controlSize(.large)
                }
                .padding()
            }
            .navigationTitle(block.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { confirmingClose = true }
                }
            }
            // Ending early is a choice, not an accident (Nielsen: error prevention).
            .confirmationDialog("End this session?", isPresented: $confirmingClose, titleVisibility: .visible) {
                Button("Mark it done") { finish(timeUp: false) }
                Button("End without marking done", role: .destructive) { dismiss() }
                Button("Keep going", role: .cancel) {}
            } message: {
                Text("The timer stops when you close it.")
            }
            // Finishes by itself when the time is up. Stops waiting if the sheet closes first.
            .task {
                try? await Task.sleep(for: .seconds(block.minutes * 60))
                guard !Task.isCancelled else { return }
                finish(timeUp: true)
            }
        }
        // Swiping the sheet down would end the session without asking, so only Close and Finish can.
        .interactiveDismissDisabled()
    }

    private func finish(timeUp: Bool) {
        onFinish(timeUp)
        dismiss()
    }
}

#Preview("Focus timer, 1 minute") {
    // A 1-minute block, to watch the timer finish by itself without waiting 90 minutes.
    FocusSheet(block: CalendarBlock(id: "preview", start: .now, minutes: 1, title: "Preview block",
                                    firstStep: "Open the cover letter draft and edit the first line.")) { _ in }
}

/// The interview prep brief.
struct BriefSheet: View {
    let application: JobApplication
    @Environment(\.dismiss) private var dismiss

    // MOCK: the same three questions for every company, and "About them" is demo text from
    // CareerStore.swift. Once the app can research a company, both should come from that.
    private var questions: [String] {
        [
            "Tell me about a product you love. How would you improve it?",
            "Tell me about a time you had to choose between two good ideas.",
            "How would you know if a new \(application.company) feature was working?",
        ]
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(application.role)
                    if let date = application.interview {
                        Text(date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute()))
                    }
                }
                Section("About them") {
                    Text(application.about)
                }
                Section("Questions to expect") {
                    ForEach(questions, id: \.self) { Text($0) }
                }
                Section {
                    Text("Before: have 2 stories ready (situation, task, action, result). After: I’ll draft a thank-you note.")
                        .foregroundStyle(Theme.ink2)
                }
            }
            .navigationTitle("Interview brief: \(application.company)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

/// "I'm stuck": breaks a top-3 task into four small steps.
struct StuckSheet: View {
    let task: TopTask
    /// Your job search, for Apple Intelligence to write steps for this exact task.
    var context = ""
    @Environment(\.dismiss) private var dismiss
    /// Steps from Apple Intelligence, when it's available. Until then (or without it), the fixed steps show.
    @State private var aiSteps: [String]?
    @State private var thinking = false

    // Same rules as the website's STUCK_STEPS: the first pattern that matches the task wins.
    // MOCK: fixed steps picked by keywords in the task. They show while Apple Intelligence writes
    // steps for the actual task, and on iPhones without it.
    private static let rules: [(pattern: String, steps: [String])] = [
        ("email|message|write to|reach out|ask", ["Open a blank email to them.", "Write one sentence: what you need and by when.", "Add one line of context (the role, the deadline).", "Read it once and send it. Done beats perfect."]),
        ("resume|cv|cover letter", ["Open the file and the job post side by side.", "Highlight 3 words the post repeats.", "Rewrite one bullet to use one of them.", "Save. One better bullet is real progress."]),
        ("stud|exam|midterm|problem set|pset|homework|read", ["Pick one topic or question, not the whole thing.", "Set a 25-minute focus session.", "Do one problem or one page. Write down where you got stuck.", "Decide the next problem before you stop."]),
        ("interview|stor(y|ies)|prep", ["Pick one past project you’re proud of.", "Write one line each: situation, task, action, result.", "Say it out loud once, under 2 minutes.", "Pick the next story."]),
    ]
    private static let fallback = ["Write one line: what does “done” look like?", "Open whatever you need to start.", "Do just the first 2 minutes.", "Decide the next small step, then keep going or stop."]

    private var steps: [String] {
        if let aiSteps, !aiSteps.isEmpty { return aiSteps }
        let match = Self.rules.first(where: { task.title.range(of: $0.pattern, options: [.regularExpression, .caseInsensitive]) != nil })
        return match?.steps ?? Self.fallback
    }

    private func loadAISteps() async {
        guard aiSteps == nil, case .available = CareerAI.availability else { return }
        thinking = true
        aiSteps = try? await CareerAI.stuckSteps(for: task.title, context: context)
        thinking = false
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(task.title)
                        .foregroundStyle(Theme.ink2)
                }
                Section {
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(index + 1)")
                                .font(.headline)
                                .foregroundStyle(Theme.agent)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(step)
                                if index == 0 {
                                    Text("About 2 minutes")
                                        .font(.footnote)
                                        .foregroundStyle(Theme.ink2)
                                }
                            }
                        }
                        // Read as one item: "Step 1 of 4. Open a blank email to them. About 2 minutes."
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Step \(index + 1) of \(steps.count). \(step)\(index == 0 ? " About 2 minutes." : "")")
                    }
                } header: {
                    if thinking {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Writing steps for this task…")
                        }
                        .accessibilityElement(children: .combine)
                    } else if aiSteps != nil {
                        AILabel(text: "Steps by Apple Intelligence")
                    }
                }
            }
            .animation(.default, value: aiSteps)
            .task { await loadAISteps() }
            .navigationTitle("Let’s make it smaller")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// Everything on the "Needs your attention" list, opened from the compact row on the Dashboard
/// (shown when Apple Intelligence isn't available). Each item's button opens its draft or brief.
struct AttentionSheet: View {
    let onAction: (AttentionItem) -> Void
    @Environment(CareerStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if store.attentionItems.isEmpty {
                    Text("Nothing needs your attention right now.")
                        .foregroundStyle(Theme.ink2)
                }
                ForEach(store.attentionItems) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(item.text)
                        Button(item.buttonTitle) { onAction(item) }
                            .buttonStyle(TapTargetChipStyle())
                            .accessibilityLabel(item.spokenTitle(company: store.application(item.applicationID)?.company ?? ""))
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Needs your attention")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

extension AttentionItem {
    /// The button's text, like "Draft follow-up".
    var buttonTitle: String {
        switch action {
        case .followUp: return "Draft follow-up"
        case .brief: return "Open brief"
        case .coverLetter: return "Draft cover letter"
        }
    }

    /// What VoiceOver says, with the company, since "Draft follow-up" alone doesn't say who it's for.
    /// Each one starts with the button's visible text, so Voice Control users can say what they see
    /// ("Tap Open brief") and it still works (WCAG 2.5.3 Label in Name).
    func spokenTitle(company: String) -> String {
        switch action {
        case .followUp: return "Draft follow-up to \(company)"
        case .brief: return "Open brief for \(company) interview"
        case .coverLetter: return "Draft cover letter for \(company)"
        }
    }
}

/// "About this demo", opened from the Dashboard's "Demo account · sample data" tag (Olivia demo account only):
/// says plainly what is sample data. Reset the demo is in the ⋯ menu.
struct AboutDemoSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label("Everything in this account is sample data for a demo student, Olivia.",
                          systemImage: "person.crop.circle")
                    Label("The date is fixed at Tuesday, November 10, 2026.", systemImage: "calendar")
                    Label("Drafts are never really sent, and nothing is connected to a real calendar or email.",
                          systemImage: "envelope")
                    Label("AI features use Apple Intelligence on this iPhone when it’s available. Its answers are based on the sample data.",
                          systemImage: "sparkles")
                } header: {
                    Text("What you’re seeing")
                } footer: {
                    Text("To start the demo over, use Reset the demo in the ⋯ menu on Home.")
                }
            }
            .navigationTitle("About this demo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// Add a task to today's top 3, or edit (and remove) one.
struct TopTaskSheet: View {
    /// The task being edited, or nil when adding.
    let task: TopTask?
    let onSave: (String) -> Void
    var onRemove: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var title: String

    init(task: TopTask?, onSave: @escaping (String) -> Void, onRemove: (() -> Void)? = nil) {
        self.task = task
        self.onSave = onSave
        self.onRemove = onRemove
        // Starts with the task's current title when editing, empty when adding.
        _title = State(initialValue: task?.title ?? "")
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    // A plain text field: no focus set by code and no rewriting while typing, which kept
                    // the field from taking text. Titles over 80 characters are cut when saved.
                    // ink2 placeholder (6.32:1) instead of iOS's light gray (1.74:1), WCAG 1.4.3.
                    TextField("Task", text: $title,
                              prompt: Text("e.g. Email Prof. Lee about a letter").foregroundStyle(Theme.ink2))
                        .submitLabel(.done)
                        .onSubmit(save)
                } footer: {
                    Text("Keep it small enough to finish today.")
                }
                if let onRemove {
                    Section {
                        Button("Remove from top 3", role: .destructive) {
                            onRemove()
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(task == nil ? "Add a task" : "Edit task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(task == nil ? "Add" : "Save", action: save)
                        .disabled(!canSave)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func save() {
        guard canSave else { return }
        onSave(String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80)))
        dismiss()
    }
}
