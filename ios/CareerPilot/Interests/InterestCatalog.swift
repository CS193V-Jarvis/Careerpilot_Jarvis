import Foundation

// The areas people can pick on the "What are you interested in?" screen. Jobs (open roles) and
// Discover (Stanford events) are both built from the picks.
//
// Adding more:
// - A new area: add an InterestSector below with a unique id. Then give it words to look for:
//   in Events/InterestEvents.swift (`keywords`, for events) and in server/jobs/src/match.ts
//   (`titleWords`, for job titles), then `node ios/scripts/make_area_keywords.mjs`, and deploy
//   (`npm run dev:deploy`, then `npm run prod:deploy`).
// - A new field: add a case to InterestField (name, symbol, tile colors here; event subjects in
//   Events/InterestEvents.swift), then its areas.
// Area ids are saved in people's data, so don't rename an existing one.

enum InterestField: String, CaseIterable, Identifiable {
    case stem, business, health, design, media, law, education, impact

    var id: String { rawValue }

    var name: String {
        switch self {
        case .stem: return "STEM"
        case .business: return "Business"
        case .health: return "Health & Medicine"
        case .design: return "Design & Arts"
        case .media: return "Media & Writing"
        case .law: return "Law, Policy & Government"
        case .education: return "Education & Research"
        case .impact: return "Social Impact"
        }
    }

    var symbol: String {
        switch self {
        case .stem: return "atom"
        case .business: return "briefcase"
        case .health: return "cross.case"
        case .design: return "paintpalette"
        case .media: return "newspaper"
        case .law: return "building.columns"
        case .education: return "graduationcap"
        case .impact: return "hand.raised"
        }
    }

    /// Deep tile colors (hex) that keep white text readable (4.5:1 or more) in light and dark mode.
    var tileColors: [UInt32] {
        switch self {
        case .stem: return [0x3550E6, 0x0E7C86, 0x5B3FD1, 0x1F6FB2]
        case .business: return [0x1F7A50, 0xB4532A, 0x8A3FA0, 0x8A6200]
        case .health: return [0xB3261E, 0x9C2E5F, 0xA23B00, 0x8E2C48]
        case .design: return [0x7B2FA6, 0xA3326E, 0x5B3FD1, 0x6A3D9A]
        case .media: return [0x1F5F99, 0x7A4B00, 0x52525E, 0x0F6A8B]
        case .law: return [0x2E4A7D, 0x5A4632, 0x3D5A5A, 0x4A3F6B]
        case .education: return [0x0B6E6E, 0x2F6B2F, 0x7A5200, 0x1D5F8A]
        case .impact: return [0x2E7D32, 0x8A3FA0, 0x00695C, 0xA14A1E]
        }
    }
}

/// One tile on the interests screen, like "Aerospace & Astronautics".
struct InterestSector: Identifiable {
    let id: String
    let name: String
    let field: InterestField
    let symbol: String
    /// Areas suggested after this one is picked, like "similar artists". Can be in other fields.
    let related: [String]
}

enum InterestCatalog {
    /// How many areas someone has to pick before continuing.
    static let minimumPicks = 5

    static func sector(_ id: String) -> InterestSector? {
        byID[id]
    }

    static func sectors(in field: InterestField) -> [InterestSector] {
        sectors.filter { $0.field == field }
    }

    private static let byID: [String: InterestSector] = {
        var all: [String: InterestSector] = [:]
        for sector in sectors { all[sector.id] = sector }
        return all
    }()

    static let sectors: [InterestSector] = [
        // MARK: STEM
        InterestSector(id: "software", name: "Software Engineering", field: .stem,
                       symbol: "chevron.left.forwardslash.chevron.right",
                       related: ["data", "cybersecurity", "product", "uxdesign", "gamedesign", "edtech"]),
        InterestSector(id: "data", name: "Data Science & AI", field: .stem, symbol: "brain",
                       related: ["software", "analytics", "finance", "healthtech", "research"]),
        InterestSector(id: "aerospace", name: "Aerospace & Astronautics", field: .stem, symbol: "airplane",
                       related: ["mechanical", "robotics", "materials", "electrical", "energy"]),
        InterestSector(id: "mechanical", name: "Mechanical Engineering", field: .stem, symbol: "gearshape.2",
                       related: ["aerospace", "robotics", "energy", "materials", "operations"]),
        InterestSector(id: "electrical", name: "Electrical & Computer Engineering", field: .stem, symbol: "bolt",
                       related: ["software", "robotics", "energy", "materials"]),
        InterestSector(id: "biomedical", name: "Biomedical Engineering", field: .stem, symbol: "heart.text.square",
                       related: ["healthtech", "medicine", "pharma", "chemical", "data"]),
        InterestSector(id: "robotics", name: "Robotics & Automation", field: .stem, symbol: "cpu",
                       related: ["mechanical", "electrical", "software", "aerospace"]),
        InterestSector(id: "cybersecurity", name: "Cybersecurity", field: .stem, symbol: "lock.shield",
                       related: ["software", "data", "policy", "government"]),
        InterestSector(id: "energy", name: "Energy & Climate Tech", field: .stem, symbol: "leaf",
                       related: ["sustainability", "electrical", "chemical", "civil", "policy"]),
        InterestSector(id: "civil", name: "Civil & Environmental", field: .stem, symbol: "building.2",
                       related: ["urban", "energy", "sustainability", "architecture"]),
        InterestSector(id: "chemical", name: "Chemical Engineering", field: .stem, symbol: "flask",
                       related: ["materials", "energy", "pharma", "biomedical"]),
        InterestSector(id: "materials", name: "Materials Science", field: .stem, symbol: "cube",
                       related: ["chemical", "aerospace", "electrical"]),

        // MARK: Business
        InterestSector(id: "product", name: "Product Management", field: .business, symbol: "lightbulb",
                       related: ["software", "uxdesign", "marketing", "startups", "analytics"]),
        InterestSector(id: "consulting", name: "Consulting", field: .business, symbol: "person.2",
                       related: ["finance", "analytics", "operations", "policy"]),
        InterestSector(id: "finance", name: "Finance & Banking", field: .business, symbol: "banknote",
                       related: ["vc", "accounting", "consulting", "data"]),
        InterestSector(id: "marketing", name: "Marketing", field: .business, symbol: "megaphone",
                       related: ["content", "pr", "sales", "analytics", "graphic"]),
        InterestSector(id: "startups", name: "Startups & Entrepreneurship", field: .business, symbol: "sparkles",
                       related: ["product", "vc", "marketing", "sales", "nonprofit"]),
        InterestSector(id: "operations", name: "Operations & Supply Chain", field: .business, symbol: "shippingbox",
                       related: ["consulting", "analytics", "mechanical"]),
        InterestSector(id: "analytics", name: "Business Analytics", field: .business, symbol: "chart.bar",
                       related: ["data", "consulting", "operations", "finance"]),
        InterestSector(id: "sales", name: "Sales & Business Development", field: .business, symbol: "dollarsign.circle",
                       related: ["marketing", "startups", "product"]),
        InterestSector(id: "vc", name: "Venture Capital", field: .business, symbol: "chart.line.uptrend.xyaxis",
                       related: ["finance", "startups", "consulting"]),
        InterestSector(id: "accounting", name: "Accounting", field: .business, symbol: "doc.text.magnifyingglass",
                       related: ["finance", "consulting", "analytics"]),

        // MARK: Health & Medicine
        InterestSector(id: "medicine", name: "Medicine & Pre-Med", field: .health, symbol: "stethoscope",
                       related: ["publichealth", "biomedical", "research", "globalhealth", "nursing"]),
        InterestSector(id: "publichealth", name: "Public Health", field: .health, symbol: "cross.case",
                       related: ["globalhealth", "policy", "data", "medicine", "nonprofit"]),
        InterestSector(id: "healthtech", name: "Health Tech", field: .health, symbol: "waveform.path.ecg",
                       related: ["biomedical", "software", "data", "product", "medicine"]),
        InterestSector(id: "pharma", name: "Biotech & Pharma", field: .health, symbol: "pills",
                       related: ["chemical", "biomedical", "research", "medicine"]),
        InterestSector(id: "mentalhealth", name: "Psychology & Mental Health", field: .health,
                       symbol: "brain.head.profile",
                       related: ["medicine", "publichealth", "youth", "research"]),
        InterestSector(id: "nursing", name: "Nursing & Patient Care", field: .health, symbol: "heart",
                       related: ["medicine", "publichealth", "globalhealth"]),
        InterestSector(id: "globalhealth", name: "Global Health", field: .health, symbol: "globe.americas",
                       related: ["publichealth", "international", "nonprofit", "medicine"]),

        // MARK: Design & Arts
        InterestSector(id: "uxdesign", name: "UX & Product Design", field: .design,
                       symbol: "rectangle.and.pencil.and.ellipsis",
                       related: ["product", "graphic", "software", "gamedesign", "research"]),
        InterestSector(id: "graphic", name: "Graphic & Visual Design", field: .design, symbol: "paintbrush.pointed",
                       related: ["uxdesign", "marketing", "content", "fashion"]),
        InterestSector(id: "architecture", name: "Architecture & Interiors", field: .design, symbol: "ruler",
                       related: ["civil", "urban", "sustainability", "graphic"]),
        InterestSector(id: "film", name: "Film & Video", field: .design, symbol: "film",
                       related: ["content", "music", "journalism", "gamedesign"]),
        InterestSector(id: "music", name: "Music & Audio", field: .design, symbol: "music.note",
                       related: ["film", "content", "gamedesign"]),
        InterestSector(id: "gamedesign", name: "Game Design", field: .design, symbol: "gamecontroller",
                       related: ["software", "uxdesign", "film", "music"]),
        InterestSector(id: "fashion", name: "Fashion & Retail", field: .design, symbol: "tshirt",
                       related: ["graphic", "marketing", "operations"]),

        // MARK: Media & Writing
        InterestSector(id: "journalism", name: "Journalism & News", field: .media, symbol: "newspaper",
                       related: ["writing", "content", "policy", "film"]),
        InterestSector(id: "pr", name: "PR & Communications", field: .media, symbol: "text.bubble",
                       related: ["marketing", "content", "journalism", "policy"]),
        InterestSector(id: "content", name: "Social Media & Content", field: .media, symbol: "video",
                       related: ["marketing", "film", "pr", "graphic"]),
        InterestSector(id: "writing", name: "Writing & Publishing", field: .media, symbol: "pencil.and.outline",
                       related: ["journalism", "pr", "teaching"]),

        // MARK: Law, Policy & Government
        InterestSector(id: "law", name: "Law & Legal", field: .law, symbol: "scalemass",
                       related: ["policy", "government", "socialjustice", "consulting"]),
        InterestSector(id: "policy", name: "Public Policy", field: .law, symbol: "doc.text",
                       related: ["government", "law", "publichealth", "sustainability", "international"]),
        InterestSector(id: "government", name: "Government & Public Service", field: .law, symbol: "building.columns",
                       related: ["policy", "law", "urban", "cybersecurity"]),
        InterestSector(id: "international", name: "International Affairs", field: .law, symbol: "globe",
                       related: ["policy", "globalhealth", "government", "nonprofit"]),
        InterestSector(id: "urban", name: "Urban Planning", field: .law, symbol: "map",
                       related: ["civil", "architecture", "policy", "sustainability"]),

        // MARK: Education & Research
        InterestSector(id: "teaching", name: "Teaching & Tutoring", field: .education, symbol: "graduationcap",
                       related: ["edtech", "youth", "writing", "mentalhealth"]),
        InterestSector(id: "edtech", name: "Education Technology", field: .education, symbol: "laptopcomputer",
                       related: ["teaching", "software", "product", "uxdesign"]),
        InterestSector(id: "research", name: "Academic Research", field: .education, symbol: "magnifyingglass",
                       related: ["data", "medicine", "pharma", "policy"]),
        InterestSector(id: "youth", name: "Youth & Student Programs", field: .education,
                       symbol: "figure.2.and.child.holdinghands",
                       related: ["teaching", "mentalhealth", "community", "nonprofit"]),

        // MARK: Social Impact
        InterestSector(id: "nonprofit", name: "Nonprofits & Philanthropy", field: .impact, symbol: "hand.raised",
                       related: ["socialjustice", "community", "globalhealth", "international"]),
        InterestSector(id: "socialjustice", name: "Social Justice & Human Rights", field: .impact, symbol: "person.3",
                       related: ["law", "policy", "nonprofit", "community"]),
        InterestSector(id: "sustainability", name: "Sustainability & Climate", field: .impact, symbol: "tree",
                       related: ["energy", "policy", "civil", "urban", "nonprofit"]),
        InterestSector(id: "community", name: "Community Organizing", field: .impact, symbol: "house.and.flag",
                       related: ["nonprofit", "socialjustice", "youth", "government"]),
    ]
}
