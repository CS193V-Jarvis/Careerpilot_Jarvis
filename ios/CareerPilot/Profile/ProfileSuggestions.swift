import Foundation

// Things to tap instead of type on the Career Profile. Roles and skills follow the interests you
// picked (InterestCatalog ids); the rest are common choices. Everything can also be typed in.
//
// Adding an interest area? Add its roles and skills here too (missing ones just show fewer ideas).

enum ProfileSuggestions {
    /// Roles for each interest area, most common first.
    static let roles: [String: [String]] = [
        // STEM
        "software": ["Software Engineer Intern", "iOS Developer Intern", "Backend Engineer Intern", "Full Stack Engineer"],
        "data": ["Data Science Intern", "Machine Learning Engineer Intern", "Data Analyst"],
        "aerospace": ["Aerospace Engineering Intern", "Propulsion Engineer", "Flight Test Engineer"],
        "mechanical": ["Mechanical Engineering Intern", "Product Design Engineer", "Manufacturing Engineer"],
        "electrical": ["Hardware Engineering Intern", "Embedded Systems Engineer", "Electrical Engineer"],
        "biomedical": ["Biomedical Engineering Intern", "Medical Device Engineer"],
        "robotics": ["Robotics Engineering Intern", "Controls Engineer", "Autonomy Software Engineer"],
        "cybersecurity": ["Security Engineering Intern", "Security Analyst"],
        "energy": ["Energy Engineering Intern", "Renewable Energy Analyst"],
        "civil": ["Civil Engineering Intern", "Structural Engineer", "Environmental Engineer"],
        "chemical": ["Chemical Engineering Intern", "Process Engineer"],
        "materials": ["Materials Engineering Intern", "Semiconductor Process Engineer"],
        // Business
        "product": ["Product Manager Intern", "Associate Product Manager", "Product Operations Intern"],
        "consulting": ["Business Analyst Intern", "Consulting Intern", "Strategy Analyst"],
        "finance": ["Investment Banking Summer Analyst", "Financial Analyst Intern", "Sales & Trading Intern"],
        "marketing": ["Marketing Intern", "Growth Marketing Intern", "Brand Marketing Associate"],
        "startups": ["Founder’s Associate", "Startup Generalist", "Chief of Staff Intern"],
        "operations": ["Operations Intern", "Supply Chain Analyst"],
        "analytics": ["Business Analyst", "Analytics Intern"],
        "sales": ["Sales Intern", "Business Development Associate"],
        "vc": ["Venture Capital Intern", "Venture Fellow"],
        "accounting": ["Audit Intern", "Tax Intern", "Accounting Intern"],
        // Health & Medicine
        "medicine": ["Clinical Research Assistant", "Medical Scribe", "Hospital Volunteer"],
        "publichealth": ["Public Health Intern", "Health Policy Intern", "Epidemiology Research Assistant"],
        "healthtech": ["Health Tech Product Intern", "Digital Health Analyst"],
        "pharma": ["Biotech Research Intern", "Regulatory Affairs Intern"],
        "mentalhealth": ["Psychology Research Assistant", "Peer Counselor"],
        "nursing": ["Nursing Assistant", "Patient Care Intern"],
        "globalhealth": ["Global Health Intern", "Program Assistant"],
        // Design & Arts
        "uxdesign": ["UX Design Intern", "Product Designer", "UX Research Intern"],
        "graphic": ["Graphic Design Intern", "Visual Designer"],
        "architecture": ["Architecture Intern", "Interior Design Intern"],
        "film": ["Production Assistant", "Video Editor Intern"],
        "music": ["Music Industry Intern", "Audio Production Intern"],
        "gamedesign": ["Game Design Intern", "Game Developer Intern"],
        "fashion": ["Fashion Merchandising Intern", "Retail Buying Intern"],
        // Media & Writing
        "journalism": ["Reporting Intern", "Editorial Intern", "News Fellow"],
        "pr": ["Communications Intern", "Public Relations Intern"],
        "content": ["Social Media Intern", "Content Creator"],
        "writing": ["Editorial Assistant", "Copywriting Intern"],
        // Law, Policy & Government
        "law": ["Legal Intern", "Paralegal"],
        "policy": ["Policy Intern", "Research Assistant, Policy"],
        "government": ["Government Intern", "Congressional Intern"],
        "international": ["International Affairs Intern"],
        "urban": ["Urban Planning Intern"],
        // Education & Research
        "teaching": ["Teaching Assistant", "Tutor"],
        "edtech": ["EdTech Intern", "Instructional Design Intern"],
        "research": ["Undergraduate Research Assistant", "Lab Assistant"],
        "youth": ["Youth Program Counselor", "Mentor"],
        // Social Impact
        "nonprofit": ["Nonprofit Intern", "Development Associate"],
        "socialjustice": ["Advocacy Intern", "Human Rights Fellow"],
        "sustainability": ["Sustainability Intern", "Climate Policy Intern"],
        "community": ["Community Organizer", "Outreach Coordinator"],
    ]

    /// Skills for each interest area, most useful first.
    static let skills: [String: [String]] = [
        "software": ["Python", "Swift", "Java", "JavaScript", "Git", "SQL"],
        "data": ["Python", "SQL", "Statistics", "Machine learning", "Excel", "Tableau"],
        "aerospace": ["CAD", "MATLAB", "Thermodynamics", "Python"],
        "mechanical": ["CAD", "SolidWorks", "MATLAB", "Prototyping"],
        "electrical": ["Circuit design", "C", "MATLAB", "Soldering"],
        "biomedical": ["MATLAB", "Lab techniques", "CAD", "Data analysis"],
        "robotics": ["Python", "C++", "ROS", "Controls"],
        "cybersecurity": ["Networking", "Linux", "Python", "Security tools"],
        "energy": ["Excel", "MATLAB", "Energy modeling"],
        "civil": ["AutoCAD", "Structural analysis", "Excel"],
        "chemical": ["Lab techniques", "MATLAB", "Process modeling"],
        "materials": ["Lab techniques", "Microscopy", "Data analysis"],
        "product": ["User research", "Writing specs", "Figma", "SQL", "Prioritizing"],
        "consulting": ["Excel", "PowerPoint", "Market research", "Presenting"],
        "finance": ["Excel", "Financial modeling", "Accounting basics", "PowerPoint"],
        "marketing": ["Copywriting", "Social media", "Google Analytics", "Canva"],
        "startups": ["Wearing many hats", "Pitching", "Excel", "Customer interviews"],
        "operations": ["Excel", "Process improvement", "Project management"],
        "analytics": ["SQL", "Excel", "Tableau", "Data analysis"],
        "sales": ["Cold outreach", "Presenting", "CRM tools", "Negotiation"],
        "vc": ["Market research", "Financial modeling", "Pitch evaluation"],
        "accounting": ["Excel", "Accounting basics", "QuickBooks"],
        "medicine": ["Patient care", "Medical terminology", "CPR certified", "Lab techniques"],
        "publichealth": ["Data analysis", "Survey design", "R", "Research"],
        "healthtech": ["User research", "SQL", "Health data"],
        "pharma": ["Lab techniques", "Data analysis", "Scientific writing"],
        "mentalhealth": ["Active listening", "Research methods", "SPSS"],
        "nursing": ["Patient care", "CPR certified", "Medical terminology"],
        "globalhealth": ["Research", "Spanish", "Program planning"],
        "uxdesign": ["Figma", "User research", "Prototyping", "Wireframing"],
        "graphic": ["Adobe Illustrator", "Photoshop", "Typography", "Canva"],
        "architecture": ["AutoCAD", "Rhino", "SketchUp", "Model making"],
        "film": ["Premiere Pro", "Final Cut Pro", "Storyboarding", "Camera work"],
        "music": ["Logic Pro", "Ableton", "Audio editing"],
        "gamedesign": ["Unity", "C#", "Level design", "Blender"],
        "fashion": ["Trend research", "Merchandising", "Adobe Illustrator"],
        "journalism": ["Interviewing", "AP style", "Fact-checking", "Writing"],
        "pr": ["Writing", "Media relations", "Social media"],
        "content": ["Video editing", "Social media", "Canva", "Copywriting"],
        "writing": ["Writing", "Editing", "Research"],
        "law": ["Legal research", "Writing", "Public speaking"],
        "policy": ["Policy research", "Writing", "Data analysis"],
        "government": ["Writing", "Research", "Public speaking"],
        "international": ["Foreign language", "Research", "Writing"],
        "urban": ["GIS", "AutoCAD", "Data analysis"],
        "teaching": ["Lesson planning", "Public speaking", "Tutoring"],
        "edtech": ["Instructional design", "User research", "Figma"],
        "research": ["Research methods", "Data analysis", "Scientific writing", "R"],
        "youth": ["Mentoring", "Event planning", "CPR certified"],
        "nonprofit": ["Grant writing", "Event planning", "Fundraising"],
        "socialjustice": ["Advocacy", "Research", "Community outreach"],
        "sustainability": ["Data analysis", "Carbon accounting", "Policy research"],
        "community": ["Community outreach", "Event planning", "Public speaking"],
    ]

    static let industries = [
        "Tech", "Health care", "Finance", "Consulting", "Education", "Government", "Nonprofit",
        "Media & entertainment", "Gaming", "Aerospace & defense", "Energy & climate", "Biotech & pharma",
        "Consumer & retail", "Manufacturing", "Transportation", "Law", "Real estate", "Sports",
        "Arts & design", "EdTech", "Health tech", "Fintech",
    ]

    static let locations = [
        "Remote", "San Francisco Bay Area", "Palo Alto", "San Francisco", "Los Angeles", "Seattle",
        "New York", "Boston", "Austin", "Chicago", "Washington, DC", "Denver", "Anywhere in the US",
    ]

    /// When you want to start, nearest first.
    static let terms = [
        "Summer 2026", "Fall 2026", "Winter 2027", "Spring 2027", "Summer 2027", "Fall 2027",
        "After graduation", "Not sure yet",
    ]

    static let strengths = [
        "Calm under pressure", "Clear writer", "Fast learner", "Good with data", "Organized",
        "Team player", "Takes initiative", "Creative problem solver", "Good listener", "Public speaking",
        "Detail-oriented", "Leads groups", "Curious", "Reliable", "Empathetic", "Adapts quickly",
    ]

    static let wants = [
        "Mentorship", "Real ownership of a project", "A path to a full-time offer", "Learning new skills",
        "A mission I care about", "Hybrid or remote", "Flexible hours", "Small team", "Structure and training",
        "Pay that covers rent", "Close to home", "Visa sponsorship",
    ]

    static let goals = [
        "Land a summer internship", "Get a full-time offer", "Land my first research position",
        "Switch into a new field", "Find a part-time job during school",
    ]

    /// Roles from your interests (first picks first), without ones you already have.
    static func roles(for interests: [String], excluding chosen: [String]) -> [String] {
        unique(interests.flatMap { roles[$0] ?? [] }, excluding: chosen)
    }

    static func skills(for interests: [String], excluding chosen: [String]) -> [String] {
        unique(interests.flatMap { skills[$0] ?? [] }, excluding: chosen)
    }

    private static func unique(_ list: [String], excluding chosen: [String]) -> [String] {
        var seen = Set(chosen.map { $0.lowercased() })
        return list.filter { seen.insert($0.lowercased()).inserted }
    }
}
