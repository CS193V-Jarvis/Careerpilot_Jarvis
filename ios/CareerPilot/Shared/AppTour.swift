import SwiftUI

// The app tour: offered on "You're all set" after setup, and any time from ⋯ on Home.
// It walks through the real tabs one at a time. Each tab shows a short card just above the tab
// bar with Back, Next and Skip, and people can still scroll and tap around the page underneath.
// ContentView runs it (which step, which tab). The words match the Help screen (HelpSheet.swift).

struct TourStep {
    let tab: AppTab
    let title: String
    let systemImage: String
    let text: String
}

enum AppTour {
    static let steps: [TourStep] = [
        TourStep(tab: .dashboard, title: "Home", systemImage: "house",
                 text: "Your day at a glance: first steps to try, your To do list, and Ask Career Pilot, your AI career assistant. Tap + to add a task."),
        TourStep(tab: .discover, title: "Discover", systemImage: "sparkle.magnifyingglass",
                 text: "Events and people. Events: Stanford events that match your interests. People: plan coffee chats, with notes before and what you learned after."),
        TourStep(tab: .profile, title: "Profile", systemImage: "person.crop.circle",
                 text: "Your goal, skills and interests. Each card has its own Edit button, and the more you add, the better Jobs sorts roles for you."),
        TourStep(tab: .interview, title: "Interview", systemImage: "bubble.left.and.bubble.right",
                 text: "Write your stories once, then practice common questions and rate how you did."),
        TourStep(tab: .jobs, title: "Jobs", systemImage: "briefcase",
                 text: "Open roles from company careers pages, picked from your interests. Save one to track it from Saved to Offer."),
    ]
}

/// The card for one step of the tour.
struct TourCard: View {
    let step: TourStep
    let number: Int
    let count: Int
    /// nil on the first step.
    let onBack: (() -> Void)?
    let onNext: () -> Void
    let onSkip: () -> Void

    private var isLast: Bool { number == count }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tour · \(number) of \(count)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.ink2)
                .monospacedDigit()
            Label(step.title, systemImage: step.systemImage)
                .font(.headline)
                .foregroundStyle(Theme.agent)
                .accessibilityAddTraits(.isHeader)
            Text(step.text)
                .font(.subheadline)
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            // One row of buttons; stacked at the largest text sizes.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    skipButton
                    Spacer(minLength: 0)
                    backButton
                    nextButton
                }
                VStack(alignment: .leading, spacing: 4) {
                    nextButton
                    backButton
                    skipButton
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border))
        .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
        .accessibilityElement(children: .contain)
        // VoiceOver reads the new step when the tour moves to another tab (WCAG 4.1.3 Status Messages).
        .onAppear {
            AccessibilityNotification.Announcement("Tour, \(number) of \(count): \(step.title). \(step.text)").post()
        }
    }

    private var skipButton: some View {
        Button(isLast ? "Close" : "Skip tour", action: onSkip)
            .font(.subheadline)
            .foregroundStyle(Theme.ink2)
            .frame(minHeight: 44)
    }

    @ViewBuilder
    private var backButton: some View {
        if let onBack {
            Button("Back", action: onBack)
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: 44)
        }
    }

    private var nextButton: some View {
        Button(action: onNext) {
            Text(isLast ? "Done" : "Next")
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 20)
                .frame(minHeight: 44)
                .background(Theme.agent, in: Capsule())
                .foregroundStyle(Theme.onAccent)
        }
        .accessibilityHint(isLast ? "Ends the tour and goes to Home" : "Goes to the next tab")
    }
}

#Preview {
    TourCard(step: AppTour.steps[1], number: 2, count: AppTour.steps.count,
             onBack: {}, onNext: {}, onSkip: {})
        .padding()
        .background(Theme.background)
}
