import SwiftUI

/// The tabs along the bottom. There are six, so iPhone shows the first four plus "More",
/// and the last two (Interview and Jobs) are inside More.
enum AppTab: Hashable {
    case dashboard, discover, profile, resume, interview, jobs
}

// The app's main screen: a tab bar with one page per tab.
// All tabs share one CareerStore (created in CareerPilotApp), so a change on one page
// shows up on the others.
struct ContentView: View {
    @State private var tab: AppTab = .dashboard

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                DashboardView(openTab: { tab = $0 })
            }
            .tabItem { Label("Home", systemImage: "house") }
            .tag(AppTab.dashboard)

            NavigationStack {
                DiscoverView()
            }
            .tabItem { Label("Discover", systemImage: "sparkle.magnifyingglass") }
            .tag(AppTab.discover)

            NavigationStack {
                ProfileView()
            }
            .tabItem { Label("Profile", systemImage: "person.crop.circle") }
            .tag(AppTab.profile)

            NavigationStack {
                ResumeView()
            }
            .tabItem { Label("Resume", systemImage: "doc.text") }
            .tag(AppTab.resume)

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
