import SwiftUI

// "Get started" on Home: a few first steps for a new account, so Home isn't an empty page right
// after setup. Tapping a step opens where it's done; people check it off themselves with its
// circle, like the To do list. The card goes away when every step is checked, or with Hide.
// Saved with the account (CareerStore+Saving.swift), so it follows them to another phone.

struct GetStarted: Codable, Equatable {
    enum Step: String, Codable, CaseIterable {
        case jobs, discover, goal, ask
    }
    /// Steps checked off with their circle.
    var done: Set<Step> = []
    /// "Hide" was tapped.
    var dismissed = false
}

extension CareerStore {
    /// True while Home shows the Get started card. Accounts set up before it existed have none.
    var showsGetStarted: Bool {
        guard let getStarted, !getStarted.dismissed else { return false }
        return !GetStarted.Step.allCases.allSatisfy(isDone)
    }

    func isDone(_ step: GetStarted.Step) -> Bool {
        getStarted?.done.contains(step) == true
    }

    /// Checks a step off, or back on.
    func toggleGetStarted(_ step: GetStarted.Step) {
        guard var value = getStarted else { return }
        if value.done.contains(step) { value.done.remove(step) } else { value.done.insert(step) }
        getStarted = value
    }

    func dismissGetStarted() {
        getStarted?.dismissed = true
    }
}

struct GetStartedCard: View {
    @Environment(CareerStore.self) private var store
    let open: (GetStarted.Step) -> Void
    /// The last step was just checked off, so the card is going away. Home offers Undo.
    var onFinished: (GetStarted.Step) -> Void = { _ in }

    private var steps: [GetStarted.Step] { GetStarted.Step.allCases }

    var body: some View {
        let doneCount = steps.filter(store.isDone).count
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text("Get started")
                    .font(.title3.bold())
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text("\(doneCount) of \(steps.count) done")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                    .monospacedDigit()
            }
            Text("A few first steps. Tap one to go there, and tap its circle when you’re done.")
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 4)

            ForEach(steps, id: \.self) { step in
                row(step)
                if step != steps.last {
                    Divider()
                }
            }

            Button("Hide") {
                withAnimation { store.dismissGetStarted() }
            }
            .font(.subheadline.weight(.semibold))
            .frame(minHeight: 44)
            .accessibilityHint("Hides these first steps")
        }
        .card()
        .accessibilityElement(children: .contain)
    }

    private func row(_ step: GetStarted.Step) -> some View {
        let done = store.isDone(step)
        return HStack(spacing: 4) {
            // The circle checks the step off; the rest of the row opens where it's done.
            Button {
                withAnimation { store.toggleGetStarted(step) }
                if !store.showsGetStarted { onFinished(step) }
            } label: {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(done ? Theme.agent : Theme.ink2)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(done ? "Uncheck \(title(step))" : "Check off \(title(step))")
            .accessibilityValue(done ? "Done" : "Not done")

            Button {
                open(step)
            } label: {
                stepLabel(step, done: done)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(title(step))
            .accessibilityHint(detail(step))
        }
    }

    private func stepLabel(_ step: GetStarted.Step, done: Bool) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title(step))
                    .fontWeight(.semibold)
                    .strikethrough(done)
                    .foregroundStyle(done ? Theme.ink2 : Theme.ink)
                Text(detail(step))
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.ink2)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 8)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }

    private func title(_ step: GetStarted.Step) -> String {
        switch step {
        case .jobs: return "See roles that match your interests"
        case .discover: return "Find an event to go to"
        case .goal: return "Set your career goal"
        case .ask: return "Ask Career Pilot a question"
        }
    }

    private func detail(_ step: GetStarted.Step) -> String {
        switch step {
        case .jobs: return "Open student roles in the areas you picked, on Jobs."
        case .discover: return "Stanford events that fit your interests, on Discover."
        case .goal: return "Like “Land a summer internship.” Opens the Career goal editor."
        case .ask: return "Your AI career assistant. Ask what to do first."
        }
    }
}

#Preview {
    let store = CareerStore()
    store.getStarted = GetStarted(done: [.jobs])
    store.goalTitle = ""
    return GetStartedCard { _ in }
        .environment(store)
        .padding()
        .background(Theme.background)
}
