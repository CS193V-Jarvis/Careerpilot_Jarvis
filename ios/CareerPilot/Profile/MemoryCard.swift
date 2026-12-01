import SwiftUI

// Profile → "What Career Pilot remembers": everything the app learned, in two parts, Discover
// (CareerMemory.swift) and Interview practice (CoachRules.swift). Each says in one line what's
// remembered and where it goes, then has a switch to stop and a button to forget (#195).

struct MemoryCard: View {
    @Environment(CareerStore.self) private var store
    @State private var confirmingForget = false
    @State private var confirmingForgetCoaching = false

    var body: some View {
        @Bindable var store = store
        let memory = store.memory
        VStack(alignment: .leading, spacing: 12) {
            Text("Discover").font(.headline)
            Text("The events you open and save, to put the best ones first. Stays on your phone and your encrypted account copy; never sent to the AI.")
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
            Toggle("Learn from what I open and save", isOn: $store.rememberActivity)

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
            coachingSection
        }
        .card()
    }

    /// The interview coach's memory (CoachRules.swift): scores and weak spots, never what was said.
    @ViewBuilder
    private var coachingSection: some View {
        @Bindable var store = store
        Text("Interview practice").font(.headline)
        // Accurate to CloudAI.CoachRequest: scores stay on the phone; "focus" (what you're working on)
        // goes with each coaching request, so to Claude when the cloud AI is on.
        Text("Your scores and what you’re working on, never what you said. Scores stay on your phone. What you’re working on helps the coach focus, so it goes to the cloud AI when that’s on.")
            .font(.subheadline)
            .foregroundStyle(Theme.ink2)
            .fixedSize(horizontal: false, vertical: true)
        Toggle("Remember my interview practice", isOn: $store.coaching.isOn)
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
