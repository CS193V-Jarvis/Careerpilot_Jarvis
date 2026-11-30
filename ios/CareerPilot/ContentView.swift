import SwiftUI

/// The tabs along the bottom. Five, so iPhone shows them all (a sixth would add a "More" tab).
/// The Resume page (Resume/ResumeView.swift) opens from the Profile tab, not its own tab.
enum AppTab: Hashable, CaseIterable {
    case dashboard, discover, profile, interview, jobs

    /// The name on the tab bar.
    var name: String {
        switch self {
        case .dashboard: "Home"
        case .discover: "Discover"
        case .profile: "Profile"
        case .interview: "Interview"
        case .jobs: "Jobs"
        }
    }

    var symbol: String {
        switch self {
        case .dashboard: "house"
        case .discover: "sparkle.magnifyingglass"
        case .profile: "person.crop.circle"
        case .interview: "bubble.left.and.bubble.right"
        case .jobs: "briefcase"
        }
    }

    /// The tabs an AI answer points to, in the order it names them: "the Jobs tab", "on Profile",
    /// "open Discover", "Profile → Where your AI runs". Only the tab's name with a capital letter
    /// counts, so "your interview on Friday" or "to discover more" aren't links.
    static func mentioned(in text: String) -> [AppTab] {
        let found = allCases.compactMap { tab -> (AppTab, String.Index)? in
            let name = NSRegularExpression.escapedPattern(for: tab.name)
            let pattern = "\\b(?:[Tt]he|[Oo]n|[Ii]n|[Tt]o|[Oo]pen|[Gg]o to|[Cc]heck|[Vv]isit|[Uu]se)\\s+\\*{0,2}\(name)\\*{0,2}\\b"
                + "|\\b\(name)\\*{0,2}\\s+(?:[Tt]ab|→|->)"
            guard let range = text.range(of: pattern, options: .regularExpression) else { return nil }
            return (tab, range.lowerBound)
        }
        return found.sorted { $0.1 < $1.1 }.map(\.0)
    }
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
    @Environment(CareerStore.self) private var store
    @State private var tab: AppTab = .dashboard
    /// An editor for Profile to open when it appears, for example the Career goal editor from Home.
    @State private var profileEditorRequest: ProfileEditor?
    /// The tour step showing (Shared/AppTour.swift), or nil when there's no tour.
    @State private var tourIndex: Int?

    /// `startsTour`: "Take the tour" was tapped on "You're all set".
    init(startsTour: Bool = false) {
        _tourIndex = State(initialValue: startsTour ? 0 : nil)
    }

    // The assistant chat, reachable from every tab (issue #167). One conversation for the whole app,
    // so moving between tabs doesn't lose it. At half height the page behind it still works, so you
    // can read the steps and do them; "Go to Jobs" under an answer switches tab and shrinks the chat.
    @State private var chat: AssistantChat?
    @State private var showingChat = false
    @State private var chatHeight: PresentationDetent = .large

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                DashboardView(openTab: { tab = $0 },
                              openProfileEditor: { editor in
                                  profileEditorRequest = editor
                                  tab = .profile
                              },
                              openChat: openChat,
                              startTour: { goToTourStep(0) })
            }
            .safeAreaInset(edge: .bottom) { tourCard(on: .dashboard) }
            .tabItem { Label("Home", systemImage: "house") }
            .tag(AppTab.dashboard)

            NavigationStack {
                DiscoverHub()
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
        .overlay(alignment: .bottomTrailing) {
            if !showingChat && tourIndex == nil { chatButton }
        }
        .sheet(isPresented: $showingChat) {
            if let chat {
                AssistantChatView(firstQuestion: "", store: store, chat: chat) { next in
                    withAnimation {
                        tab = next
                        chatHeight = .medium
                    }
                }
                .presentationDetents([.medium, .large], selection: $chatHeight)
                // At half height, the tab behind the chat can still be scrolled and tapped.
                .presentationBackgroundInteraction(.enabled(upThrough: .medium))
                .presentationDragIndicator(.visible)
            }
        }
        .environment(\.openTab, OpenTabAction { tab = $0 })
        .onChange(of: tab) { _, newTab in
            // Tapping another tab during the tour moves the tour there, so its card always fits the page.
            if tourIndex != nil, let index = AppTour.steps.firstIndex(where: { $0.tab == newTab }) {
                tourIndex = index
            }
        }
    }

    /// The small ✨ button above the tab bar, on every tab.
    private var chatButton: some View {
        Button(action: openChat) {
            Image(systemName: "sparkles")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.onAccent)
                .frame(width: 52, height: 52)
                .background(Theme.agent, in: Circle())
                .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
        }
        .padding(.trailing, 16)
        // Clears the tab bar (about 49 points) with a little space.
        .padding(.bottom, 60)
        .accessibilityLabel("Ask Career Pilot")
        .accessibilityHint("Opens the AI career assistant. It stays open while you use the app.")
    }

    /// Opens the chat, full height. Picks up the latest data if the chat hasn't started yet.
    private func openChat() {
        if let chat {
            if chat.messages.isEmpty { chat.startOver(context: store.assistantContext) }
        } else {
            chat = AssistantChat(context: store.assistantContext, store: store)
        }
        chatHeight = .large
        showingChat = true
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
