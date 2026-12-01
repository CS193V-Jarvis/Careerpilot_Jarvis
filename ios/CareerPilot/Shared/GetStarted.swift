import Foundation

// The "Get started" steps on a new account's Home (Dashboard/GetStartedCard.swift shows them).
// No SwiftUI here, so the store checks (ios/scripts/store_check) can compile it.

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
