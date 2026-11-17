import Foundation

// How the interests you picked (InterestCatalog: STEM and Business areas) find Stanford events.
//
// - Each field matches some of Stanford's event subjects (events.stanford.edu uses subjects like
//   "Engineering/Technology" or "Business").
// - Each area has a few words to look for in an event's title, tags and description.
//
// Adding an area to InterestCatalog? Add its words to `keywords` below too.

extension InterestField {
    var eventSubjects: [String] {
        switch self {
        case .stem: return ["Engineering/Technology", "Science"]
        case .business: return ["Business", "Career Development"]
        }
    }

    /// Tile and tag color (hex), matching the interests screen.
    var color: UInt32 {
        switch self {
        case .stem: return 0x3550E6
        case .business: return 0x1F7A50
        }
    }
}

extension InterestSector {
    /// Words to look for in events. Single words match whole words only ("art" doesn't match "start").
    var keywords: [String] {
        InterestSector.keywords[id] ?? [name]
    }

    private static let keywords: [String: [String]] = [
        // STEM
        "aerospace": ["aerospace", "aeronautics", "astronautics", "spacecraft", "rocket", "satellite"],
        "mechanical": ["mechanical", "manufacturing", "mechatronics"],
        "electrical": ["electrical", "hardware", "circuits", "chips", "semiconductor"],
        "software": ["software", "coding", "programming", "computer science", "developer"],
        "data": ["AI", "machine learning", "artificial intelligence", "data science", "data"],
        "biomedical": ["biomedical", "bioengineering", "medical device", "medical devices"],
        "civil": ["civil engineering", "infrastructure", "structural", "transportation"],
        "robotics": ["robotics", "robot", "robots", "autonomy", "automation"],
        "chemical": ["chemical engineering", "chemistry", "catalysis"],
        "materials": ["materials science", "materials", "nanotechnology"],
        "cybersecurity": ["cybersecurity", "cyber", "security", "privacy"],
        "energy": ["energy", "climate", "solar", "battery", "batteries", "sustainability"],
        // Business
        "product": ["product management", "product manager", "design thinking"],
        "consulting": ["consulting", "consultant", "strategy"],
        "finance": ["finance", "investing", "banking", "economics", "financial"],
        "marketing": ["marketing", "brand", "advertising"],
        "operations": ["operations", "supply chain", "logistics"],
        "startups": ["startup", "startups", "entrepreneur", "entrepreneurship", "founder", "founders"],
        "vc": ["venture capital", "VC", "investor", "investors"],
        "accounting": ["accounting", "audit", "tax"],
        "sales": ["sales", "business development", "partnerships"],
        "analytics": ["analytics", "data analysis", "business intelligence"],
    ]
}

/// A label on an event saying what it matched: one of your areas, or a whole field.
struct MatchTag: Hashable {
    let name: String
    let color: UInt32
}
