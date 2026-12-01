import SwiftUI

// The app starts here. It checks whether someone is signed in, then shows either the
// sign-in screen or the five tabs with that person's saved data.
@main
struct CareerPilotApp: App {
    @State private var auth = AuthModel()

    var body: some Scene {
        WindowGroup {
            AppearanceRoot {
                RootView()
                    .environment(auth)
                    .task { await auth.restore() }
            }
        }
    }
}

/// Applies the look picked on Profile → Appearance to the whole app: text style, Light / Dark,
/// and the theme's main color for buttons, links and switches. (The colors themselves come from Theme.)
struct AppearanceRoot<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        let settings = AppearanceSettings.shared
        content
            .fontDesign(settings.textStyle.design)
            .preferredColorScheme(settings.mode.colorScheme)
            .tint(Theme.agent)
    }
}

/// Picks the screen: a spinner while checking, sign-in, or the app.
struct RootView: View {
    @Environment(AuthModel.self) private var auth
    @Environment(\.scenePhase) private var scenePhase
    @State private var store: CareerStore?
    /// The "Build your profile from your resume" step is done or skipped, for this account (reset at
    /// sign-out, #266).
    @State private var resumeStepDone = false
    /// Setup (resume or interests) was shown this launch, so "You're all set" comes before the app.
    @State private var finishingSetup = false
    /// "Take the tour" was tapped on "You're all set".
    @State private var startsTour = false

    var body: some View {
        switch auth.state {
        case .checking:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.background)
        case .signedOut:
            SignInView()
                // The next account to sign in gets the full setup: finishing or skipping a step for
                // one account mustn't skip it for the next (#266).
                .onAppear {
                    resumeStepDone = false
                    finishingSetup = false
                    startsTour = false
                }
        case .signedIn(let user):
            // Each account has its own saved data on the phone, so the next person
            // to sign in on this phone doesn't see the last person's job search.
            if let store, store.ownerID == user.id {
                if store.cloudStatus == .locked {
                    // No data key on this phone (signed in before encryption was added). The key is
                    // made from the password at sign-in, so sign in again (#242). The data is reloaded
                    // after, so it's checked again with the new key instead of still saying "locked".
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Theme.background)
                        .task {
                            await auth.signOutToMakeDataKey()
                            self.store = nil
                        }
                } else if store.needsInterests && store.cloudStatus == .checking {
                    // A new phone: the account may already have interests saved. Wait for it.
                    ProgressView("Getting your data…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Theme.background)
                } else if store.needsInterests && !resumeStepDone {
                    // A new account: offer to build the profile from a resume first. Interests it
                    // finds are already picked on the next screen (or it's skipped if there are enough).
                    ResumeFlow(context: .onboarding) { _ in withAnimation { resumeStepDone = true } }
                        .environment(store)
                        .onAppear { finishingSetup = true }
                } else if store.needsInterests {
                    // First time: "What are you interested in?" before the app.
                    // A new account's interests at this point can only have come from the resume step.
                    InterestsPicker(initial: store.interests, initialFromResume: !store.interests.isEmpty,
                                    isFirstTime: true, name: store.name) { picks in
                        withAnimation {
                            store.interests = picks
                            store.interestsStepDone = true
                        }
                    }
                    .onAppear { finishingSetup = true }
                } else if finishingSetup {
                    // Setup just ended: show what the picks found, then open the app.
                    AllSetView { takeTour in
                        startsTour = takeTour
                        withAnimation { finishingSetup = false }
                    }
                    .environment(store)
                    .onAppear {
                        // Home's first steps. Set here, not on Continue, so a resume that skips the
                        // interests screen gets them too.
                        if store.getStarted == nil { store.getStarted = GetStarted() }
                    }
                } else {
                    ContentView(startsTour: startsTour)
                        .environment(store)
                        .onChange(of: scenePhase) { _, phase in
                            switch phase {
                            // Back to the front: pick up changes made on another phone.
                            case .active: Task { await store.syncWithAccount() }
                            // Leaving: send a waiting change now instead of in 2 seconds.
                            case .background:
                                // Reminders follow whatever changed while the app was open.
                                Task { await CheckInScheduler.reschedule(for: store) }
                                if store.uploadTask != nil {
                                    store.uploadTask?.cancel()
                                    Task { await store.uploadNow() }
                                }
                            default: break
                            }
                        }
                }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Theme.background)
                    .task(id: user.id) {
                        store = CareerStore.loadSaved(for: user)
                    }
            }
        }
    }
}
