import Foundation

// The areas people can pick on the "What are you interested in?" screen, and the popular
// roles each one suggests on the Jobs tab.
//
// Adding more: add a case to InterestField for a whole new field (like Healthcare or Design),
// then add its areas to `sectors` below. Each area lists related areas (shown after you pick it)
// and a few roles with companies known for hiring them. The companies are examples to look
// into, not live job postings.

enum InterestField: String, CaseIterable, Identifiable {
    case stem, business

    var id: String { rawValue }

    var name: String {
        switch self {
        case .stem: return "STEM"
        case .business: return "Business"
        }
    }

    var symbol: String {
        switch self {
        case .stem: return "atom"
        case .business: return "briefcase"
        }
    }
}

/// A popular role in an area, with companies known for hiring it.
struct SuggestedRole: Identifiable {
    let title: String
    let companies: [String]
    var id: String { title }
}

/// One tile on the interests screen, like "Aerospace & Astronautics".
struct InterestSector: Identifiable {
    let id: String
    let name: String
    let field: InterestField
    let symbol: String
    /// Areas to show after this one is picked, like "similar artists".
    let related: [String]
    let roles: [SuggestedRole]
}

enum InterestCatalog {
    /// How many areas someone has to pick before continuing.
    static let minimumPicks = 5

    /// The areas shown before anything is picked. The rest appear as related areas or with "Show all".
    static let starters: Set<String> = [
        "aerospace", "mechanical", "software", "data", "biomedical", "electrical",
        "product", "consulting", "finance", "marketing",
    ]

    static func sector(_ id: String) -> InterestSector? {
        sectors.first { $0.id == id }
    }

    static func sectors(in field: InterestField) -> [InterestSector] {
        sectors.filter { $0.field == field }
    }

    static let sectors: [InterestSector] = [
        // MARK: STEM
        InterestSector(id: "aerospace", name: "Aerospace & Astronautics", field: .stem, symbol: "airplane",
                       related: ["mechanical", "robotics", "materials", "electrical", "energy"],
                       roles: [
                           SuggestedRole(title: "Propulsion Engineer", companies: ["SpaceX", "Blue Origin", "Rocket Lab"]),
                           SuggestedRole(title: "Flight Test Engineer", companies: ["Boeing", "Lockheed Martin", "Joby Aviation"]),
                           SuggestedRole(title: "Spacecraft Systems Engineer", companies: ["NASA JPL", "Northrop Grumman", "Planet"]),
                       ]),
        InterestSector(id: "mechanical", name: "Mechanical Engineering", field: .stem, symbol: "gearshape.2",
                       related: ["aerospace", "robotics", "energy", "materials", "operations"],
                       roles: [
                           SuggestedRole(title: "Mechanical Design Engineer", companies: ["Apple", "Tesla", "Medtronic"]),
                           SuggestedRole(title: "Product Design Engineer", companies: ["Google", "Dyson", "Garmin"]),
                           SuggestedRole(title: "Manufacturing Engineer", companies: ["Tesla", "GE Aerospace", "Boeing"]),
                       ]),
        InterestSector(id: "electrical", name: "Electrical & Computer Engineering", field: .stem, symbol: "bolt",
                       related: ["software", "robotics", "energy", "materials"],
                       roles: [
                           SuggestedRole(title: "Hardware Engineer", companies: ["Apple", "NVIDIA", "Intel"]),
                           SuggestedRole(title: "Embedded Systems Engineer", companies: ["Tesla", "Garmin", "Qualcomm"]),
                           SuggestedRole(title: "Power Systems Engineer", companies: ["Siemens", "PG&E", "Tesla"]),
                       ]),
        InterestSector(id: "software", name: "Software Engineering", field: .stem, symbol: "chevron.left.forwardslash.chevron.right",
                       related: ["data", "cybersecurity", "product", "electrical"],
                       roles: [
                           SuggestedRole(title: "Software Engineer", companies: ["Google", "Microsoft", "Stripe"]),
                           SuggestedRole(title: "iOS Developer", companies: ["Apple", "Airbnb", "Duolingo"]),
                           SuggestedRole(title: "Backend Engineer", companies: ["Amazon", "Netflix", "Databricks"]),
                       ]),
        InterestSector(id: "data", name: "Data Science & AI", field: .stem, symbol: "brain",
                       related: ["software", "analytics", "finance", "biomedical"],
                       roles: [
                           SuggestedRole(title: "Data Scientist", companies: ["Meta", "Spotify", "Airbnb"]),
                           SuggestedRole(title: "Machine Learning Engineer", companies: ["OpenAI", "Google DeepMind", "NVIDIA"]),
                           SuggestedRole(title: "Data Analyst", companies: ["LinkedIn", "Uber", "Capital One"]),
                       ]),
        InterestSector(id: "biomedical", name: "Biomedical Engineering", field: .stem, symbol: "heart.text.square",
                       related: ["data", "chemical", "mechanical", "materials"],
                       roles: [
                           SuggestedRole(title: "Medical Device Engineer", companies: ["Medtronic", "Stryker", "Boston Scientific"]),
                           SuggestedRole(title: "Clinical Research Associate", companies: ["IQVIA", "Genentech", "Pfizer"]),
                           SuggestedRole(title: "Bioinformatics Scientist", companies: ["Illumina", "Moderna", "Broad Institute"]),
                       ]),
        InterestSector(id: "civil", name: "Civil & Environmental", field: .stem, symbol: "building.2",
                       related: ["energy", "mechanical", "materials"],
                       roles: [
                           SuggestedRole(title: "Structural Engineer", companies: ["AECOM", "Arup", "Jacobs"]),
                           SuggestedRole(title: "Environmental Engineer", companies: ["Tetra Tech", "WSP", "Stantec"]),
                           SuggestedRole(title: "Transportation Engineer", companies: ["Kimley-Horn", "HNTB", "Caltrans"]),
                       ]),
        InterestSector(id: "robotics", name: "Robotics & Automation", field: .stem, symbol: "cpu",
                       related: ["mechanical", "electrical", "software", "aerospace"],
                       roles: [
                           SuggestedRole(title: "Robotics Engineer", companies: ["Boston Dynamics", "Amazon Robotics", "Intuitive Surgical"]),
                           SuggestedRole(title: "Controls Engineer", companies: ["Tesla", "Waymo", "Zoox"]),
                           SuggestedRole(title: "Autonomy Software Engineer", companies: ["Waymo", "Aurora", "Skydio"]),
                       ]),
        InterestSector(id: "chemical", name: "Chemical Engineering", field: .stem, symbol: "flask",
                       related: ["materials", "energy", "biomedical"],
                       roles: [
                           SuggestedRole(title: "Process Engineer", companies: ["Dow", "ExxonMobil", "Intel"]),
                           SuggestedRole(title: "Battery Engineer", companies: ["Tesla", "QuantumScape", "Panasonic"]),
                           SuggestedRole(title: "Quality Engineer", companies: ["Pfizer", "3M", "Johnson & Johnson"]),
                       ]),
        InterestSector(id: "materials", name: "Materials Science", field: .stem, symbol: "cube",
                       related: ["chemical", "aerospace", "electrical"],
                       roles: [
                           SuggestedRole(title: "Materials Engineer", companies: ["Apple", "Boeing", "Corning"]),
                           SuggestedRole(title: "Semiconductor Process Engineer", companies: ["TSMC", "Intel", "Applied Materials"]),
                           SuggestedRole(title: "Failure Analysis Engineer", companies: ["SpaceX", "Lam Research", "RTX"]),
                       ]),
        InterestSector(id: "cybersecurity", name: "Cybersecurity", field: .stem, symbol: "lock.shield",
                       related: ["software", "data", "consulting"],
                       roles: [
                           SuggestedRole(title: "Security Engineer", companies: ["Google", "CrowdStrike", "Cloudflare"]),
                           SuggestedRole(title: "Security Analyst", companies: ["Palo Alto Networks", "Deloitte", "JPMorgan Chase"]),
                           SuggestedRole(title: "Penetration Tester", companies: ["Mandiant", "IBM", "Booz Allen Hamilton"]),
                       ]),
        InterestSector(id: "energy", name: "Energy & Climate Tech", field: .stem, symbol: "leaf",
                       related: ["electrical", "chemical", "civil", "mechanical"],
                       roles: [
                           SuggestedRole(title: "Renewable Energy Engineer", companies: ["NextEra Energy", "First Solar", "Tesla"]),
                           SuggestedRole(title: "Energy Analyst", companies: ["RMI", "Wood Mackenzie", "McKinsey"]),
                           SuggestedRole(title: "Grid Engineer", companies: ["PG&E", "Fluence", "Southern California Edison"]),
                       ]),

        // MARK: Business
        InterestSector(id: "product", name: "Product Management", field: .business, symbol: "lightbulb",
                       related: ["software", "marketing", "startups", "analytics"],
                       roles: [
                           SuggestedRole(title: "Associate Product Manager", companies: ["Google", "Meta", "Uber"]),
                           SuggestedRole(title: "Product Manager Intern", companies: ["Microsoft", "Salesforce", "Adobe"]),
                           SuggestedRole(title: "Product Operations Associate", companies: ["Stripe", "Figma", "Notion"]),
                       ]),
        InterestSector(id: "consulting", name: "Consulting", field: .business, symbol: "person.2",
                       related: ["finance", "analytics", "operations", "accounting"],
                       roles: [
                           SuggestedRole(title: "Business Analyst", companies: ["McKinsey", "Bain", "BCG"]),
                           SuggestedRole(title: "Technology Consultant", companies: ["Accenture", "Deloitte", "IBM"]),
                           SuggestedRole(title: "Strategy Analyst", companies: ["EY-Parthenon", "Oliver Wyman", "L.E.K. Consulting"]),
                       ]),
        InterestSector(id: "finance", name: "Finance & Banking", field: .business, symbol: "banknote",
                       related: ["vc", "accounting", "consulting", "data"],
                       roles: [
                           SuggestedRole(title: "Investment Banking Analyst", companies: ["Goldman Sachs", "Morgan Stanley", "J.P. Morgan"]),
                           SuggestedRole(title: "Financial Analyst", companies: ["Apple", "Amazon", "Visa"]),
                           SuggestedRole(title: "Sales & Trading Analyst", companies: ["Citi", "Bank of America", "Jane Street"]),
                       ]),
        InterestSector(id: "marketing", name: "Marketing", field: .business, symbol: "megaphone",
                       related: ["product", "sales", "analytics", "startups"],
                       roles: [
                           SuggestedRole(title: "Brand Marketing Associate", companies: ["Procter & Gamble", "Nike", "Spotify"]),
                           SuggestedRole(title: "Growth Marketing Analyst", companies: ["Duolingo", "DoorDash", "HubSpot"]),
                           SuggestedRole(title: "Content Strategist", companies: ["Netflix", "Canva", "The New York Times"]),
                       ]),
        InterestSector(id: "operations", name: "Operations & Supply Chain", field: .business, symbol: "shippingbox",
                       related: ["consulting", "analytics", "mechanical"],
                       roles: [
                           SuggestedRole(title: "Operations Analyst", companies: ["Amazon", "Target", "FedEx"]),
                           SuggestedRole(title: "Supply Chain Analyst", companies: ["Apple", "Walmart", "Procter & Gamble"]),
                           SuggestedRole(title: "Business Operations Associate", companies: ["Uber", "Instacart", "Zipline"]),
                       ]),
        InterestSector(id: "startups", name: "Startups & Entrepreneurship", field: .business, symbol: "sparkles",
                       related: ["product", "vc", "marketing", "sales"],
                       roles: [
                           SuggestedRole(title: "Founder’s Associate", companies: ["An early-stage startup"]),
                           SuggestedRole(title: "Business Development Associate", companies: ["Ramp", "Brex", "Rippling"]),
                           SuggestedRole(title: "Startup Generalist", companies: ["A Y Combinator startup"]),
                       ]),
        InterestSector(id: "vc", name: "Venture Capital", field: .business, symbol: "chart.line.uptrend.xyaxis",
                       related: ["finance", "startups", "consulting"],
                       roles: [
                           SuggestedRole(title: "Venture Capital Analyst", companies: ["Andreessen Horowitz", "Sequoia Capital", "General Catalyst"]),
                           SuggestedRole(title: "Private Equity Associate", companies: ["Blackstone", "KKR", "Bain Capital"]),
                           SuggestedRole(title: "Venture Fellow", companies: ["Contrary", "Dorm Room Fund", "Kleiner Perkins"]),
                       ]),
        InterestSector(id: "accounting", name: "Accounting", field: .business, symbol: "doc.text.magnifyingglass",
                       related: ["finance", "consulting", "analytics"],
                       roles: [
                           SuggestedRole(title: "Audit Associate", companies: ["Deloitte", "PwC", "EY", "KPMG"]),
                           SuggestedRole(title: "Tax Associate", companies: ["PwC", "KPMG", "EY"]),
                           SuggestedRole(title: "Staff Accountant", companies: ["Google", "Netflix", "Nike"]),
                       ]),
        InterestSector(id: "sales", name: "Sales & Business Development", field: .business, symbol: "dollarsign.circle",
                       related: ["marketing", "startups", "product"],
                       roles: [
                           SuggestedRole(title: "Sales Development Representative", companies: ["Salesforce", "HubSpot", "Datadog"]),
                           SuggestedRole(title: "Account Executive", companies: ["Oracle", "Snowflake", "Gong"]),
                           SuggestedRole(title: "Partnerships Associate", companies: ["Spotify", "Shopify", "Airbnb"]),
                       ]),
        InterestSector(id: "analytics", name: "Business Analytics", field: .business, symbol: "chart.bar",
                       related: ["data", "consulting", "operations", "finance"],
                       roles: [
                           SuggestedRole(title: "Business Intelligence Analyst", companies: ["Microsoft", "Capital One", "Target"]),
                           SuggestedRole(title: "Analytics Consultant", companies: ["Accenture", "ZS Associates", "Deloitte"]),
                           SuggestedRole(title: "Pricing Analyst", companies: ["Amazon", "Expedia", "Southwest Airlines"]),
                       ]),
    ]
}
