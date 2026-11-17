import SwiftUI

// The Home tab picks one of two Home screens:
// - AIHomeView (AIHomeView.swift) when Apple Intelligence is available: Today's focus, task ideas,
//   "I'm stuck" steps and an event picked for you.
// - StandardHomeView (StandardHomeView.swift, by Talia) when it isn't: a compact Home with visible
//   Start / Done / Can't today buttons, undo, task editing and the full "Needs your attention" list.
//
// Apple Intelligence can be off, still downloading, or not supported on the phone. It's checked
// again whenever the app comes back to the front, so turning it on in Settings switches Home over.

struct DashboardView: View {
    /// Switches to another tab, for example when a number at the top is tapped.
    var openTab: (AppTab) -> Void = { _ in }

    @Environment(\.scenePhase) private var scenePhase
    @State private var aiAvailable = CareerAI.availability == .available

    var body: some View {
        Group {
            if aiAvailable {
                AIHomeView(openTab: openTab)
            } else {
                StandardHomeView(openTab: openTab)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { aiAvailable = CareerAI.availability == .available }
        }
    }
}

#Preview {
    NavigationStack {
        DashboardView()
    }
    .environment(CareerStore())
}
