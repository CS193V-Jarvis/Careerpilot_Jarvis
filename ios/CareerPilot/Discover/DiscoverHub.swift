import SwiftUI

// The Discover tab: finding events and people. A switch at the top picks Events (Stanford events
// that match your interests, DiscoverView.swift) or People (coffee chats, Jobs/ContactsView.swift).

struct DiscoverHub: View {
    enum Mode: String, CaseIterable {
        case events = "Events"
        case people = "People"
    }
    @State private var mode: Mode = .events

    var body: some View {
        Group {
            switch mode {
            case .events: DiscoverView()
            case .people: ContactsView()
            }
        }
        .safeAreaInset(edge: .top) {
            Picker("Show", selection: $mode) {
                ForEach(Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Theme.background)
        }
        .navigationTitle("Discover")
    }
}
