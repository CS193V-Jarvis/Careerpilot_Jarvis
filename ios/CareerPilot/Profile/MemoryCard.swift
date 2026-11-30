import SwiftUI

// Profile → "What Career Pilot remembers": everything the app learned (CareerMemory.swift), shown
// plainly, with a switch to stop learning and buttons to forget.

struct MemoryCard: View {
    @Environment(CareerStore.self) private var store
    @State private var confirmingForget = false
    @State private var confirmingForgetCoaching = false
    @State private var confirmingForgetLearning = false

    var body: some View {
        @Bindable var store = store
        let memory = store.memory
        VStack(alignment: .leading, spacing: 12) {
            Toggle("Learn from what I open and save", isOn: $store.rememberActivity)
            Text("Used only to rank events on Discover. It stays with your data on this phone and your encrypted account copy, and it’s never sent to the cloud AI.")
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)

            if memory.isEmpty {
                Text("Nothing yet. Open or save a few events on Discover.")
                    .foregroundStyle(Theme.ink2)
            } else {
                if !memory.topTags.isEmpty {
                    Text("Events you open most")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.ink2)
                    ChipList(items: Array(memory.topTags.prefix(6)), tint: .agent)
                }
                Text(summary(memory))
                    .font(.subheadline)
                if !memory.hiddenIDs.isEmpty {
                    Button("Show events I hid again") {
                        store.memory.hiddenIDs = []
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
                }
                Button("Forget what Career Pilot learned", role: .destructive) { confirmingForget = true }
                    .frame(minHeight: 44)
                    .confirmationDialog("Forget what Career Pilot learned?", isPresented: $confirmingForget,
                                        titleVisibility: .visible) {
                        Button("Forget, keep my saved events", role: .destructive) { store.forgetMemory(includingSaved: false) }
                        Button("Forget everything, saved events too", role: .destructive) { store.forgetMemory(includingSaved: true) }
                    } message: {
                        Text("Discover goes back to ranking by your interests and profile. This can’t be undone.")
                    }
            }

            Divider().padding(.vertical, 4)
            learningSection

            Divider().padding(.vertical, 4)
            coachingSection
        }
        .card()
    }

    /// How the AI improves for this student (AILearning.swift): lessons, and whether it's working.
    @ViewBuilder
    private var learningSection: some View {
        @Bindable var store = store
        Toggle("Let the AI learn from my feedback", isOn: $store.learning.isOn)
        Text("When you tap 👍 or 👎 on an AI answer, or finish a task it suggested, Career Pilot learns how you like help. Lessons are fixed sentences chosen by your own taps, never by the AI or anything on the web. They’re added to what the AI reads, so they’re sent to the cloud AI only when it’s on.")
            .font(.footnote)
            .foregroundStyle(Theme.ink2)
            .fixedSize(horizontal: false, vertical: true)
        let learning = store.learning
        if learning.lessons.isEmpty {
            Text(learning.feedback.isEmpty ? "No feedback yet. Tap 👍 or 👎 under an AI answer." : "No lessons yet. It needs a little more feedback.")
                .foregroundStyle(Theme.ink2)
        } else {
            Text("What it learned")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.ink2)
            ForEach(learning.lessons) { lesson in
                VStack(alignment: .leading, spacing: 4) {
                    Toggle(lesson.instruction, isOn: Binding(
                        get: { store.learning.lessons.first { $0.kind == lesson.kind }?.isOn ?? false },
                        set: { on in if let i = store.learning.lessons.firstIndex(where: { $0.kind == lesson.kind }) { store.learning.lessons[i].isOn = on } }))
                    HStack {
                        Text(lesson.why)
                            .font(.caption)
                            .foregroundStyle(Theme.ink2)
                        Spacer()
                        Button("Delete", role: .destructive) { store.learning.delete(lesson.kind) }
                            .font(.caption.weight(.semibold))
                            .frame(minHeight: 44)
                    }
                }
            }
        }
        if let helpful = learning.helpfulTrend(at: Demo.today) {
            Text(trendLine("Answers you found helpful", helpful))
                .font(.subheadline)
        }
        if let tasks = learning.tasksTrend(at: Demo.today) {
            Text(trendLine("Suggested tasks you finished", tasks))
                .font(.subheadline)
        }
        if !learning.isEmpty {
            Button("Forget my AI feedback and lessons", role: .destructive) { confirmingForgetLearning = true }
                .frame(minHeight: 44)
                .confirmationDialog("Forget your AI feedback and lessons?", isPresented: $confirmingForgetLearning,
                                    titleVisibility: .visible) {
                    Button("Forget", role: .destructive) {
                        let on = store.learning.isOn
                        store.learning = AILearning()
                        store.learning.isOn = on
                    }
                } message: {
                    Text("The AI goes back to its defaults. This can’t be undone.")
                }
        }
    }

    private func trendLine(_ what: String, _ t: AILearning.Trend) -> String {
        let now = Int((t.recent * 100).rounded())
        guard let before = t.before else { return "\(what): \(now)% in the last 2 weeks." }
        let then = Int((before * 100).rounded())
        let change = now > then ? "up from \(then)%" : now < then ? "down from \(then)%" : "same as before"
        return "\(what): \(now)% in the last 2 weeks, \(change)."
    }

    /// The interview coach's memory (CoachRules.swift): scores and weak spots, never what was said.
    @ViewBuilder
    private var coachingSection: some View {
        @Bindable var store = store
        Toggle("Remember my interview practice", isOn: $store.coaching.isOn)
        Text("The coach keeps only your scores and the things to work on, never what you said, to focus your next session. Never sent to the cloud AI.")
            .font(.footnote)
            .foregroundStyle(Theme.ink2)
            .fixedSize(horizontal: false, vertical: true)
        let coaching = store.coaching
        if coaching.isEmpty {
            Text("No coaching sessions yet.")
                .foregroundStyle(Theme.ink2)
        } else {
            Text("\(coaching.sessions) coaching session\(coaching.sessions == 1 ? "" : "s")\(coaching.trend.map { " · \($0)" } ?? "")")
                .font(.subheadline)
            if !coaching.focus.isEmpty {
                Text("Working on")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.ink2)
                ChipList(items: coaching.focus.prefix(4).map(\.name), tint: .agent)
            }
            Button("Forget my interview practice", role: .destructive) { confirmingForgetCoaching = true }
                .frame(minHeight: 44)
                .confirmationDialog("Forget your interview practice?", isPresented: $confirmingForgetCoaching,
                                    titleVisibility: .visible) {
                    Button("Forget", role: .destructive) {
                        let on = store.coaching.isOn
                        store.coaching = CoachMemory()
                        store.coaching.isOn = on
                    }
                } message: {
                    Text("Your coach starts fresh. Your ratings on each question stay. This can’t be undone.")
                }
        }
    }

    private func summary(_ m: CareerMemory) -> String {
        func n(_ count: Int, _ word: String) -> String { "\(count) \(word)\(count == 1 ? "" : "s")" }
        return "\(n(m.openedIDs.count, "event")) opened · \(n(m.saved.count, "saved event")) · \(n(m.hiddenIDs.count, "hidden event"))"
    }
}
