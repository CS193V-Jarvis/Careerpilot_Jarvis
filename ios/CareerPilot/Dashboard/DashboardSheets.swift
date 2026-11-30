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
    @Environment(CareerStore.self) private var store
    @State private var editingDate = false

    /// The saved copy, so a date added here shows right away.
    private var current: JobApplication { store.application(application.id) ?? application }

    // "About them" is sample text on the demo account (labeled on screen). The questions are common
    // ones for the person's interests (CareerStore.briefQuestions), not written for this company.

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(application.role)
                    HStack {
                        Text(current.interviewText ?? "Date not set")
                            .foregroundStyle(current.interview == nil ? Theme.ink2 : Theme.ink)
                        Spacer()
                        Button(current.interview == nil ? "Add date" : "Change") { editingDate = true }
                            .accessibilityLabel(current.interview == nil ? "Add the interview date" : "Change the interview date")
                    }
                }
                Section {
                    if application.about.isEmpty {
                        Text("No notes yet. Career Pilot doesn’t look companies up yet, so check \(application.company)’s careers page and recent news before the interview.")
                            .foregroundStyle(Theme.ink2)
                    } else {
                        Text(application.about)
                    }
                } header: {
                    Text("About them")
                } footer: {
                    if !application.about.isEmpty && store.isDemoAccount {
                        Label("Sample notes on the demo account.", systemImage: "info.circle")
                    }
                }
                questionsSection
                Section {
                    Text("Before: have 2 stories ready (situation, task, action, result). After: send a short thank-you note.")
                        .foregroundStyle(Theme.ink2)
                }
            }
            .sheet(isPresented: $editingDate) { InterviewDateSheet(application: current) }
            .navigationTitle("Interview brief: \(application.company)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    // MARK: Questions

    private var questionsSection: some View {
        Section {
            ForEach(store.briefQuestions) { questionRow($0.text, tip: $0.tip) }
        } header: {
            Text("Common questions")
        } footer: {
            Label("Common questions for your interests, not written for \(application.company). Practice more on the Interview tab.",
                  systemImage: "info.circle")
        }
    }

    private func questionRow(_ question: String, tip: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(question)
            if !tip.isEmpty {
                Text(tip)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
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

/// "About this demo", opened from the Profile tab (Olivia demo account only):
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
                    Label("AI features use Career Pilot’s cloud AI if you turn it on in Profile, and Apple Intelligence on this iPhone otherwise. Answers are based on the sample data.",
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
