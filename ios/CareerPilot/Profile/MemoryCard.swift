import SwiftUI

// Profile → "What Career Pilot remembers": everything the app learned (CareerMemory.swift), shown
// plainly, with a switch to stop learning and buttons to forget.

struct MemoryCard: View {
    @Environment(CareerStore.self) private var store
    @State private var confirmingForget = false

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
        }
        .card()
    }

    private func summary(_ m: CareerMemory) -> String {
        func n(_ count: Int, _ word: String) -> String { "\(count) \(word)\(count == 1 ? "" : "s")" }
        return "\(n(m.openedIDs.count, "event")) opened · \(n(m.saved.count, "saved event")) · \(n(m.hiddenIDs.count, "hidden event"))"
    }
}
