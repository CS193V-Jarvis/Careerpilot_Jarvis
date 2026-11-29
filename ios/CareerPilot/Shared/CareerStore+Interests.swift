import Foundation

// The areas picked on the interests screen. Jobs uses them to find open roles.

extension CareerStore {
    /// A new account sees the interests screen once before the app. Picking is optional: Continue or
    /// Skip with any number of picks, and it doesn't come back. The demo account already has interests.
    var needsInterests: Bool {
        !isDemoAccount && !interestsStepDone
    }

    var interestSectors: [InterestSector] {
        interests.compactMap(InterestCatalog.sector)
    }
}
