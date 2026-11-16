import Foundation

// The "Picked for you" feed on the Jobs tab, built from the areas picked on the interests screen.

/// One suggested role in the feed.
struct RoleSuggestion: Identifiable {
    let sector: InterestSector
    let role: SuggestedRole
    var id: String { "\(sector.id)-\(role.id)" }
}

extension CareerStore {
    /// A new account picks its interests before seeing the app. The demo account already has them.
    var needsInterests: Bool {
        !isDemoAccount && interests.count < InterestCatalog.minimumPicks
    }

    var interestSectors: [InterestSector] {
        interests.compactMap(InterestCatalog.sector)
    }

    /// Popular roles from the picked areas, taking turns between areas (first pick first),
    /// so the top of the feed covers several areas instead of three roles from one.
    var roleSuggestions: [RoleSuggestion] {
        let sectors = interestSectors
        let rounds = sectors.map(\.roles.count).max() ?? 0
        var result: [RoleSuggestion] = []
        for round in 0..<rounds {
            for sector in sectors where round < sector.roles.count {
                let role = sector.roles[round]
                // Skip roles already in the tracker.
                if !applications.contains(where: { $0.role == role.title }) {
                    result.append(RoleSuggestion(sector: sector, role: role))
                }
            }
        }
        return result
    }
}
