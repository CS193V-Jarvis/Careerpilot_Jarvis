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
struct FocusSheet: View {
    let block: CalendarBlock
    let onFinish: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var startedAt = Date()

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let left = max(0, block.minutes * 60 - Int(context.date.timeIntervalSince(startedAt)))
                    Text(String(format: "%d:%02d", left / 60, left % 60))
                        .font(.system(size: 64, weight: .bold, design: .rounded))
                        .monospacedDigit()
                }
                Text("Time left")
                    .foregroundStyle(Theme.ink2)
                FirstStepBox(text: block.firstStep)
                Button {
                    onFinish()
                    dismiss()
                } label: {
                    Text("Finish")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                Spacer()
            }
            .padding()
            .navigationTitle(block.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

/// The interview prep brief.
struct BriefSheet: View {
    let application: JobApplication
    @Environment(\.dismiss) private var dismiss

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
                    }
                } header: {
                    if thinking {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Writing steps for this task…")
                        }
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
