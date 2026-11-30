import SwiftUI

// "You're all set": shown once, right after a new account finishes setup (CareerPilotApp.swift),
// so people see what their picks found before landing in the app. The counts load in the
// background and the buttons work right away. If loading fails, it just leaves the counts out.

struct AllSetView: View {
    @Environment(CareerStore.self) private var store
    /// Called with true for "Take the tour", false for "Skip, go to Home".
    let onDone: (Bool) -> Void

    private enum Found {
        case loading
        case loaded(roles: Int?, events: Int?)
    }
    @State private var found: Found = .loading

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(Theme.agent)
                        .accessibilityHidden(true) // decorative
                    VStack(alignment: .leading, spacing: 8) {
                        Text(store.name.isEmpty ? "You’re all set" : "You’re all set, \(store.name)")
                            .font(.title.bold())
                            .accessibilityAddTraits(.isHeader)
                        if !interestNames.isEmpty {
                            Text("Your picks: \(interestNames)")
                                .foregroundStyle(Theme.ink2)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)

                    foundSection
                        .card()

                    Text("The tour shows what each tab does, one at a time. It takes about a minute, and you can take it again from ⋯ on Home.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 48)
                .padding(.bottom, 16)
            }
            buttons
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .task { await loadCounts() }
    }

    private var interestNames: String {
        store.interestSectors.map(\.name).formatted(.list(type: .and))
    }

    @ViewBuilder
    private var foundSection: some View {
        switch found {
        case .loading:
            HStack(spacing: 12) {
                ProgressView()
                Text("Finding roles and events for you…")
                    .foregroundStyle(Theme.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        case .loaded(let roles, let events):
            VStack(alignment: .leading, spacing: 12) {
                if let roles {
                    foundLine(systemImage: "briefcase", text: roles == 1 ? "1 open role" : "\(roles) open roles",
                              detail: "On Jobs, newest first")
                }
                if let events {
                    foundLine(systemImage: "sparkle.magnifyingglass",
                              text: events == 1 ? "1 upcoming event" : "\(events) upcoming events",
                              detail: "On Discover, in the next 3 weeks")
                }
                if roles == nil && events == nil {
                    // Picking interests is optional, so there may be none yet.
                    Text(store.interestSectors.isEmpty
                         ? "No interests picked yet. Add some on Profile any time, and Jobs and Discover fill in from them."
                         : "Your Jobs and Discover tabs are built from what you picked.")
                        .foregroundStyle(Theme.ink2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func foundLine(systemImage: String, text: String, detail: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(Theme.agent)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(text).font(.headline)
                Text(detail).font(.footnote).foregroundStyle(Theme.ink2)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var buttons: some View {
        VStack(spacing: 4) {
            Button {
                onDone(true)
            } label: {
                Text("Take the tour")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Theme.agent, in: RoundedRectangle(cornerRadius: 12))
                    // White would be too faint on the lighter dark-mode theme colors.
                    .foregroundStyle(Theme.onAccent)
            }
            Button("Skip, go to Home") {
                onDone(false)
            }
            .fontWeight(.semibold)
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background(Theme.background)
    }

    /// Both lists are cached for 15 minutes, so Jobs and Discover open with them already loaded.
    private func loadCounts() async {
        let sectors = store.interestSectors
        guard !sectors.isEmpty else {
            found = .loaded(roles: nil, events: nil)
            return
        }
        // Both at once. Tasks made here stay on the main actor, like the rest of the store's code.
        let roles = Task { try? await JobsAPI.openRoles(for: sectors).count }
        let events = Task { (try? await EventsAPI.upcoming()).map { EventMatcher.match($0, to: sectors).count } }
        let roleCount = await roles.value
        let eventCount = await events.value
        withAnimation {
            // Zero isn't worth announcing here; Jobs and Discover explain an empty list.
            found = .loaded(roles: roleCount.flatMap { $0 > 0 ? $0 : nil },
                            events: eventCount.flatMap { $0 > 0 ? $0 : nil })
        }
    }
}

#Preview {
    AllSetView { _ in }
        .environment(CareerStore())
}
