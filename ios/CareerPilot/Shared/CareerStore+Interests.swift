import Foundation

// The areas picked on the interests screen. Jobs uses them to find open roles.

extension CareerStore {
    /// A new account picks its interests before seeing the app. The demo account already has them.
    var needsInterests: Bool {
        !isDemoAccount && interests.count < InterestCatalog.minimumPicks
    }

    var interestSectors: [InterestSector] {
        interests.compactMap(InterestCatalog.sector)
    }
}
