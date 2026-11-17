import SwiftUI

// The pop-up sheets the Dashboard opens. Each matches a sheet on the website.

/// The AI career assistant's answer to one question (see CareerAssistant.swift).
/// Until the AI backend is connected, it says so instead of making up an answer.
struct AskSheet: View {
    let question: String
    var assistant = CareerAssistant()
    @Environment(\.dismiss) private var dismiss
    /// nil while waiting for the answer.
    @State private var reply: AssistantReply?
    /// Goes up on "Try again", which asks again.
    @State private var attempt = 0

    var body: some View {
        NavigationStack {
            // Scrolls, so a long question or answer at a large text size isn't cut off.
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("You asked")
                        .font(.caption.bold())
                        .foregroundStyle(Theme.ink2)
                    Text(question)
                        .font(.title3)
                    replyView
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .task(id: attempt) { await getReply() }
            .navigationTitle("AI career assistant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        // Can be dragged to full height, for large text sizes.
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder
    private var replyView: some View {
        switch reply {
        case nil:
            HStack(spacing: 8) {
                ProgressView()
                Text("Thinking…")
                    .foregroundStyle(Theme.ink2)
            }
            .accessibilityElement(children: .combine)
        case .answer(let text):
            AgentNote(text: text)
        case .notConnected:
            AgentNote(title: "Not connected yet",
                      text: "A response will be generated once the AI backend is connected.")
        case .failed:
            VStack(alignment: .leading, spacing: 12) {
                AgentNote(title: "Couldn’t get an answer",
                          text: "The AI assistant didn’t respond. Check your connection and try again.")
                Button("Try again") {
                    reply = nil
                    attempt += 1
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }
        case .safety:
            VStack(alignment: .leading, spacing: 12) {
                AgentNote(title: "You’re not alone", text: CareerAssistant.crisisReply)
                Link("Call 988", destination: URL(string: "tel:988")!)
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(Theme.onAccent)
                Link("Text 988", destination: URL(string: "sms:988")!)
                    .buttonStyle(.bordered)
                Link("Text HOME to 741741", destination: URL(string: "sms:741741")!)
                    .buttonStyle(.bordered)
            }
            .controlSize(.large)
        }
    }

    private func getReply() async {
        let result = await assistant.reply(to: question)
        reply = result
        // A backend answer arrives after a wait, so VoiceOver reads it out when it does.
        switch result {
        case .answer(let text): AccessibilityNotification.Announcement(text).post()
        case .failed: AccessibilityNotification.Announcement("Couldn’t get an answer.").post()
        case .notConnected, .safety: break
        }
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
    // CareerStore.swift. Once the backend can research a company, both should come from it.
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
    @Environment(\.dismiss) private var dismiss

    // Same rules as the website's STUCK_STEPS: the first pattern that matches the task wins.
    // MOCK: fixed steps picked by keywords in the task. Once the AI backend is connected, it can
    // write steps for the actual task instead; keep these as the offline fallback.
    private static let rules: [(pattern: String, steps: [String])] = [
        ("email|message|write to|reach out|ask", ["Open a blank email to them.", "Write one sentence: what you need and by when.", "Add one line of context (the role, the deadline).", "Read it once and send it. Done beats perfect."]),
        ("resume|cv|cover letter", ["Open the file and the job post side by side.", "Highlight 3 words the post repeats.", "Rewrite one bullet to use one of them.", "Save. One better bullet is real progress."]),
        ("stud|exam|midterm|problem set|pset|homework|read", ["Pick one topic or question, not the whole thing.", "Set a 25-minute focus session.", "Do one problem or one page. Write down where you got stuck.", "Decide the next problem before you stop."]),
        ("interview|stor(y|ies)|prep", ["Pick one past project you’re proud of.", "Write one line each: situation, task, action, result.", "Say it out loud once, under 2 minutes.", "Pick the next story."]),
    ]
    private static let fallback = ["Write one line: what does “done” look like?", "Open whatever you need to start.", "Do just the first 2 minutes.", "Decide the next small step, then keep going or stop."]

    private var steps: [String] {
        let match = Self.rules.first(where: { task.title.range(of: $0.pattern, options: [.regularExpression, .caseInsensitive]) != nil })
        return match?.steps ?? Self.fallback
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
                }
            }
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

/// Everything on the "Needs your attention" list, opened from the compact row on the Dashboard.
/// Each item's button opens its draft or brief.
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

/// "About this demo", opened from the Dashboard's "Demo data" badge: says plainly what is sample data,
/// and holds the developer-only Reset the demo, kept off the main page.
struct AboutDemoSheet: View {
    let onReset: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var confirmingReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section("What you’re seeing") {
                    Label("Everything in Career Pilot is sample data for a demo student, Talia.",
                          systemImage: "person.crop.circle")
                    Label("The date is fixed at Tuesday, November 10, 2026.", systemImage: "calendar")
                    Label("Drafts are never really sent, and nothing is connected to a real calendar or email yet.",
                          systemImage: "envelope")
                    Label("The AI career assistant isn’t connected yet, so it doesn’t give answers.",
                          systemImage: "sparkles")
                }
                Section {
                    Button("Reset the demo", role: .destructive) { confirmingReset = true }
                } header: {
                    Text("Developer · demo only")
                } footer: {
                    Text("Erases your changes on every page and puts back Talia’s demo data.")
                }
            }
            .navigationTitle("About this demo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Start the demo over?", isPresented: $confirmingReset, titleVisibility: .visible) {
                Button("Reset the demo", role: .destructive) {
                    onReset()
                    dismiss()
                }
            } message: {
                Text("This erases your changes on every page and puts back Talia’s demo data.")
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// Add a task to today's top 3, or edit (and remove) one.
struct TopTaskSheet: View {
    /// The task being edited, or nil when adding.
    let task: TopTask?
    /// When adding to a full list: the finished task the new one will replace.
    let replacing: TopTask?
    let onSave: (String) -> Void
    var onRemove: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var title: String

    init(task: TopTask?, replacing: TopTask?, onSave: @escaping (String) -> Void,
         onRemove: (() -> Void)? = nil) {
        self.task = task
        self.replacing = replacing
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
                    // Plain text field, like the Dashboard's ask bar. Titles over 80 characters are
                    // cut when saved (addTopTask / renameTopTask), not while typing.
                    // ink2 placeholder (6.32:1) instead of iOS's light gray (1.74:1), WCAG 1.4.3.
                    TextField("Task", text: $title,
                              prompt: Text("e.g. Email Prof. Lee about a letter").foregroundStyle(Theme.ink2))
                        .submitLabel(.done)
                        .onSubmit(save)
                        .accessibilityLabel("Task")
                } footer: {
                    // Says what will happen before it happens (Nielsen: error prevention).
                    if let replacing {
                        Text("Your top 3 is full, so this replaces “\(replacing.title)”, which is done.")
                    } else {
                        Text("Keep it small enough to finish today.")
                    }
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
            .navigationTitle(task == nil ? "Add to top 3" : "Edit task")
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
        onSave(title)
        dismiss()
    }
}
