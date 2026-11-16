import SwiftUI

// The pop-up sheets the Dashboard opens. Each matches a sheet on the website.

/// Placeholder until the AI chat is built.
struct AskSheet: View {
    let question: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("You asked")
                    .font(.caption.bold())
                    .foregroundStyle(Theme.ink2)
                Text(question)
                    .font(.title3)
                Text("The AI career assistant is coming in a later step. For now, this is where its answer will appear.")
                    .foregroundStyle(Theme.ink2)
                Spacer()
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .navigationTitle("AI career assistant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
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

/// A follow-up email the agent drafts. Nothing is actually sent in the demo.
struct FollowUpSheet: View {
    let application: JobApplication
    let name: String
    let onSend: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("To") {
                    Text("\(application.company) recruiting")
                }
                Section("Message") {
                    TextEditor(text: $draft)
                        .frame(minHeight: 220)
                }
            }
            .navigationTitle("Follow up: \(application.company)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Approve and send") {
                        onSend()
                        dismiss()
                    }
                }
            }
            .onAppear {
                if draft.isEmpty { draft = defaultDraft }
            }
        }
    }

    private var defaultDraft: String {
        let applied = application.applied?.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()) ?? "recently"
        return """
        Hi,

        I applied for the \(application.role) role on \(applied) and wanted to check in. I’m still very excited about it, especially the chance to work on [one thing about the team].

        Is there anything else I can send to help? Thanks for your time.

        Best,
        \(name)
        """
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
    @Environment(\.dismiss) private var dismiss

    // Same rules as the website's STUCK_STEPS: the first pattern that matches the task wins.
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
