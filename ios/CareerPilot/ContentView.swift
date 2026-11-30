import SwiftUI

/// The tabs along the bottom. Five, so iPhone shows them all (a sixth would add a "More" tab).
/// The Resume page (Resume/ResumeView.swift) opens from the Profile tab, not its own tab.
enum AppTab: Hashable {
    case dashboard, discover, profile, interview, jobs
}

/// Switches tabs from inside a page, like Jobs → "Prepare for the interview" → Interview.
struct OpenTabAction {
    var open: (AppTab) -> Void = { _ in }
    func callAsFunction(_ tab: AppTab) { open(tab) }
}

extension EnvironmentValues {
    @Entry var openTab = OpenTabAction()
}

// The app's main screen: a tab bar with one page per tab.
// All tabs share one CareerStore (created in CareerPilotApp), so a change on one page
// shows up on the others.
struct ContentView: View {
    @State private var tab: AppTab = .dashboard
    /// An editor for Profile to open when it appears, for example the Career goal editor from Home.
    @State private var profileEditorRequest: ProfileEditor?

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                DashboardView(openTab: { tab = $0 },
                              openProfileEditor: { editor in
                                  profileEditorRequest = editor
                                  tab = .profile
                              })
            }
            .tabItem { Label("Home", systemImage: "house") }
            .tag(AppTab.dashboard)

            NavigationStack {
                DiscoverView()
            }
            .tabItem { Label("Discover", systemImage: "sparkle.magnifyingglass") }
            .tag(AppTab.discover)

            NavigationStack {
                ProfileView(editorRequest: $profileEditorRequest)
            }
            .tabItem { Label("Profile", systemImage: "person.crop.circle") }
            .tag(AppTab.profile)

            NavigationStack {
                InterviewView()
            }
            .tabItem { Label("Interview", systemImage: "bubble.left.and.bubble.right") }
            .tag(AppTab.interview)

            NavigationStack {
                JobsView()
            }
            .tabItem { Label("Jobs", systemImage: "briefcase") }
            .tag(AppTab.jobs)
        }
        .environment(\.openTab, OpenTabAction { tab = $0 })
    }
}

/// A placeholder page for a tab that hasn't been built yet.
struct ComingSoonView: View {
    let title: String
    let systemImage: String
    let detail: String

    var body: some View {
        ContentUnavailableView {
            Label("Coming soon", systemImage: systemImage)
        } description: {
            Text(detail)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
        .navigationTitle(title)
    }
}

#Preview {
    ContentView()
        .environment(CareerStore())
        .environment(AuthModel())
}
