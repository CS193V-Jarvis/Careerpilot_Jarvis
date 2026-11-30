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
    /// The tour step showing (Shared/AppTour.swift), or nil when there's no tour.
    @State private var tourIndex: Int?

    /// `startsTour`: "Take the tour" was tapped on "You're all set".
    init(startsTour: Bool = false) {
        _tourIndex = State(initialValue: startsTour ? 0 : nil)
    }

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                DashboardView(openTab: { tab = $0 },
                              openProfileEditor: { editor in
                                  profileEditorRequest = editor
                                  tab = .profile
                              },
                              startTour: { goToTourStep(0) })
            }
            .safeAreaInset(edge: .bottom) { tourCard(on: .dashboard) }
            .tabItem { Label("Home", systemImage: "house") }
            .tag(AppTab.dashboard)

            NavigationStack {
                DiscoverView()
            }
            .safeAreaInset(edge: .bottom) { tourCard(on: .discover) }
            .tabItem { Label("Discover", systemImage: "sparkle.magnifyingglass") }
            .tag(AppTab.discover)

            NavigationStack {
                ProfileView(editorRequest: $profileEditorRequest)
            }
            .safeAreaInset(edge: .bottom) { tourCard(on: .profile) }
            .tabItem { Label("Profile", systemImage: "person.crop.circle") }
            .tag(AppTab.profile)

            NavigationStack {
                InterviewView()
            }
            .safeAreaInset(edge: .bottom) { tourCard(on: .interview) }
            .tabItem { Label("Interview", systemImage: "bubble.left.and.bubble.right") }
            .tag(AppTab.interview)

            NavigationStack {
                JobsView()
            }
            .safeAreaInset(edge: .bottom) { tourCard(on: .jobs) }
            .tabItem { Label("Jobs", systemImage: "briefcase") }
            .tag(AppTab.jobs)
        }
        .environment(\.openTab, OpenTabAction { tab = $0 })
        .onChange(of: tab) { _, newTab in
            // Tapping another tab during the tour moves the tour there, so its card always fits the page.
            if tourIndex != nil, let index = AppTour.steps.firstIndex(where: { $0.tab == newTab }) {
                tourIndex = index
            }
        }
    }

    // MARK: Tour

    /// The tour's card, on the tab its current step is about. It sits just above the tab bar.
    @ViewBuilder
    private func tourCard(on tabID: AppTab) -> some View {
        let steps = AppTour.steps
        if let index = tourIndex, steps.indices.contains(index), steps[index].tab == tabID {
            let back: (() -> Void)? = index > 0 ? { goToTourStep(index - 1) } : nil
            TourCard(step: steps[index], number: index + 1, count: steps.count,
                     onBack: back,
                     onNext: { index + 1 < steps.count ? goToTourStep(index + 1) : endTour() },
                     onSkip: endTour)
                .id(index) // a new card per step, so VoiceOver announces each one
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    private func goToTourStep(_ index: Int) {
        withAnimation {
            tourIndex = index
            tab = AppTour.steps[index].tab
        }
    }

    /// Ends on Home, where the Get started steps are.
    private func endTour() {
        withAnimation {
            tourIndex = nil
            tab = .dashboard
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
