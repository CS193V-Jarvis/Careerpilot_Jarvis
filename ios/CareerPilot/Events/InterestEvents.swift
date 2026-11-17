import Foundation

// How the interests you picked (InterestCatalog) find Stanford events.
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
        case .health: return ["Medicine", "Health/Wellness"]
        case .design: return ["Arts/Media", "Music"]
        case .media: return ["Arts/Media", "Humanities"]
        case .law: return ["Law/Public Policy/Politics", "Public Service/Government", "International Affairs"]
        case .education: return ["Education"]
        case .impact: return ["Social Justice/Human Rights", "Environment/Sustainability", "Diversity/Identity"]
        }
    }

    /// Tag color (hex): the field's first tile color, so tags match the interests screen.
    var color: UInt32 {
        self == .business ? 0x1F7A50 : tileColors[0]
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
        // Health & Medicine
        "medicine": ["medicine", "medical", "pre-med", "premed", "physician", "clinical", "doctor", "MCAT"],
        "publichealth": ["public health", "epidemiology", "health policy", "health equity", "population health"],
        "healthtech": ["health tech", "digital health", "health care innovation", "medtech", "health informatics"],
        "pharma": ["biotech", "biotechnology", "pharmaceutical", "drug discovery", "pharma"],
        "mentalhealth": ["mental health", "psychology", "wellbeing", "well-being", "counseling", "mindfulness"],
        "nursing": ["nursing", "nurse", "patient care"],
        "globalhealth": ["global health"],
        // Design & Arts
        "uxdesign": ["UX", "user experience", "product design", "interaction design", "design thinking", "HCI"],
        "graphic": ["graphic design", "visual design", "illustration", "typography"],
        "architecture": ["architecture", "architectural", "interior design", "built environment"],
        "film": ["film", "cinema", "documentary", "filmmaking", "screening", "video"],
        "music": ["music", "concert", "audio", "composer", "orchestra", "jazz"],
        "gamedesign": ["game design", "video game", "video games", "gaming"],
        "fashion": ["fashion", "apparel", "textile"],
        // Media & Writing
        "journalism": ["journalism", "journalist", "news", "reporting", "newsroom"],
        "pr": ["public relations", "communications", "storytelling"],
        "content": ["social media", "content creator", "creator", "podcast", "YouTube"],
        "writing": ["writing", "writer", "publishing", "poetry", "fiction", "author"],
        // Law, Policy & Government
        "law": ["law", "legal", "lawyer", "attorney", "court", "law school"],
        "policy": ["policy", "public policy", "regulation", "legislation"],
        "government": ["government", "public service", "civic", "democracy", "election", "elections"],
        "international": ["international affairs", "foreign policy", "diplomacy", "geopolitics", "international relations"],
        "urban": ["urban planning", "cities", "housing", "transportation", "urban"],
        // Education & Research
        "teaching": ["teaching", "teacher", "tutoring", "classroom", "pedagogy"],
        "edtech": ["edtech", "education technology", "online learning", "learning sciences"],
        "research": ["research", "undergraduate research", "lab", "symposium", "fellowship"],
        "youth": ["youth", "k-12", "mentoring", "mentorship", "high school"],
        // Social Impact
        "nonprofit": ["nonprofit", "non-profit", "philanthropy", "fundraising", "foundation"],
        "socialjustice": ["social justice", "human rights", "civil rights", "racial justice", "equity", "inclusion"],
        "sustainability": ["sustainability", "climate", "environmental", "conservation", "environment"],
        "community": ["community", "organizing", "volunteer", "volunteering", "activism"],
    ]
}

/// A label on an event saying what it matched: one of your areas, or a whole field.
struct MatchTag: Hashable {
    let name: String
    let color: UInt32
}
