import SwiftUI

// The Discover tab: finding events and people. A switch under the Discover title picks Events
// (Stanford events that match your interests, DiscoverView.swift) or People (coffee chats,
// Jobs/ContactsView.swift). It's the first thing in each page, so it sits under the large title.

struct DiscoverHub: View {
    enum Mode: String, CaseIterable {
        case events = "Events"
        case people = "People"
    }
    @State private var mode: Mode = .events

    var body: some View {
        Group {
            switch mode {
            case .events: DiscoverView(switcher: AnyView(switcher))
            case .people: ContactsView(switcher: AnyView(switcher))
            }
        }
        .navigationTitle("Discover")
    }

    private var switcher: some View {
        Picker("Show", selection: $mode) {
            ForEach(Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
        }
        .pickerStyle(.segmented)
        .accessibilityLabel("Show events or people")
    }
}
