import Foundation

// A short guide for each kind of role a student can look for (Profile → What I'm looking for → Roles):
// what the job is, skills it asks for, example resume lines, common interview questions and what to do
// this week. Written by the team, not by AI, so it's the same for everyone and can be checked.
// A role is matched to a guide by its words ("Associate PM Intern" → Product management).
// Example resume lines have [brackets] where the student puts their own facts; they're never added
// to a resume as-is.

struct RoleGuide: Identifiable, Equatable {
    let id: String
    let name: String
    /// Words that point to this guide in a role's title (whole words, lowercase).
    let words: [String]
    let about: String
    let skills: [String]
    let exampleLines: [String]
    let questions: [String]
    let thisWeek: [String]
    /// InterestCatalog ids, for Discover and Jobs.
    let interestIDs: [String]
}

enum RoleGuides {
    static let all: [RoleGuide] = [
        RoleGuide(
            id: "product", name: "Product management",
            words: ["product manager", "pm", "apm", "product management", "product owner", "product"],
            about: "Product managers decide what a team builds and why: they talk to users, set priorities, write specs and work with engineers and designers to ship.",
            skills: ["User research", "Writing specs", "Prioritization", "SQL", "A/B testing", "Roadmap", "Stakeholders"],
            exampleLines: ["Interviewed [number] users and turned the findings into [a decision or roadmap]",
                           "Led a [number]-person team to ship [product], reaching [number] users",
                           "Ran an A/B test on [feature] that changed [metric] by [number]%"],
            questions: ["Tell me about a product you love and how you'd improve it.",
                        "How would you decide what to build next with limited time?",
                        "Tell me about a time you disagreed with a teammate. What happened?",
                        "How would you measure whether a new feature is working?"],
            thisWeek: ["Pick an app you use and write a one-page improvement idea", "Practice one product-sense question out loud",
                       "Find a PM alum for a coffee chat"],
            interestIDs: ["product", "startups", "uxdesign"]),
        RoleGuide(
            id: "software", name: "Software engineering",
            words: ["software", "engineer", "swe", "developer", "backend", "frontend", "full stack", "ios", "android", "mobile", "web"],
            about: "Software engineers design, build and test the code behind products, working in a team with code reviews and shared tools.",
            skills: ["Python", "Java", "JavaScript", "Data structures", "Algorithms", "Git", "Testing", "SQL"],
            exampleLines: ["Built [feature] in [language] used by [number] people",
                           "Cut [page load / run time] from [x] to [y] by [what you changed]",
                           "Wrote tests that caught [number] bugs before release"],
            questions: ["Walk me through a project you built. What would you change now?",
                        "Reverse a linked list (or a similar coding problem), talking through your approach.",
                        "Tell me about a bug that was hard to find. How did you find it?",
                        "How would you design a simple URL shortener?"],
            thisWeek: ["Solve 3 practice problems and explain each out loud", "Clean up the README of your best project",
                       "Ask an engineer alum how their team interviews"],
            interestIDs: ["software", "data"]),
        RoleGuide(
            id: "data", name: "Data and analytics",
            words: ["data", "analyst", "product analyst", "analytics", "data science", "data scientist", "machine learning", "ml", "business intelligence", "quantitative"],
            about: "Data roles turn raw data into answers: cleaning it, analyzing it with SQL or Python, and explaining what it means for decisions.",
            skills: ["SQL", "Python", "Excel", "Statistics", "Tableau", "Data visualization", "A/B testing"],
            exampleLines: ["Analyzed [number] rows of [data] in [tool] and found [insight]",
                           "Built a dashboard in [tool] that [team] used to [decision]",
                           "Cleaned and merged [number] data sources, cutting report time by [number]%"],
            questions: ["Write a SQL query to find the top 5 customers by spending last month.",
                        "How would you tell if a change in a metric is real or just noise?",
                        "Tell me about an analysis that changed someone's mind.",
                        "How would you explain a regression result to someone without a stats background?"],
            thisWeek: ["Do 5 SQL practice questions", "Turn one class project into a one-page analysis with a chart",
                       "Find an analytics talk on Discover"],
            interestIDs: ["data", "analytics"]),
        RoleGuide(
            id: "design", name: "UX and product design",
            words: ["designer", "design", "ux", "ui", "user experience", "interaction", "visual"],
            about: "Designers shape how a product looks and works: researching users, sketching flows, prototyping and testing designs with people.",
            skills: ["Figma", "User research", "Prototyping", "Wireframes", "Usability testing", "Accessibility"],
            exampleLines: ["Redesigned [flow] after testing with [number] users, cutting [steps or errors] by [number]",
                           "Built a clickable prototype in Figma for [product]",
                           "Ran [number] usability tests and shared the findings with [team]"],
            questions: ["Walk me through a project in your portfolio, from problem to final design.",
                        "How do you handle feedback you disagree with?",
                        "Design an alarm clock for someone who can't see.",
                        "How do you know a design worked?"],
            thisWeek: ["Write up one portfolio project as problem, process, result", "Run a 15-minute usability test with a friend",
                       "Find a design critique or talk on Discover"],
            interestIDs: ["uxdesign", "graphic", "product"]),
        RoleGuide(
            id: "consulting", name: "Consulting and strategy",
            words: ["consultant", "consulting", "strategy", "business analyst", "advisory"],
            about: "Consultants help companies solve business problems: breaking them into parts, analyzing data and presenting clear recommendations.",
            skills: ["Problem solving", "Excel", "PowerPoint", "Market research", "Communication", "Financial modeling"],
            exampleLines: ["Recommended [decision] to [client or club] based on [analysis], leading to [result]",
                           "Built an Excel model of [thing] to compare [number] options",
                           "Presented findings to [audience] of [number] people"],
            questions: ["Case: a coffee chain's profits are falling. How would you find out why?",
                        "Estimate how many bikes are on campus.",
                        "Tell me about a time you led a team through a hard problem.",
                        "Why consulting, and why our firm?"],
            thisWeek: ["Practice one case out loud with a friend", "Do one market-sizing question a day",
                       "Go to a consulting info session"],
            interestIDs: ["consulting", "finance"]),
        RoleGuide(
            id: "finance", name: "Finance and banking",
            words: ["finance", "financial", "banking", "investment", "analyst", "trading", "equity", "accounting", "fp&a"],
            about: "Finance roles analyze money decisions: valuing companies, modeling budgets, or helping clients invest and raise money.",
            skills: ["Excel", "Financial modeling", "Accounting", "Valuation", "PowerPoint", "Attention to detail"],
            exampleLines: ["Built a [DCF / budget] model for [company or club] covering [number] years",
                           "Managed a [budget] of $[amount] for [organization]",
                           "Researched [number] companies and pitched [stock] to [group]"],
            questions: ["Walk me through the three financial statements.",
                        "How would you value a company?",
                        "Pitch me a stock.",
                        "Tell me about a time you made a mistake with numbers. What did you do?"],
            thisWeek: ["Review the three statements and how they connect", "Follow one company's news for a week",
                       "Find a finance alum for a coffee chat"],
            interestIDs: ["finance", "accounting", "vc"]),
        RoleGuide(
            id: "marketing", name: "Marketing and growth",
            words: ["marketing", "growth", "brand", "content", "social media", "communications", "pr", "sales"],
            about: "Marketing roles help the right people find and choose a product: researching audiences, writing content and measuring what works.",
            skills: ["Content writing", "Social media", "Market research", "Analytics", "A/B testing", "Communication"],
            exampleLines: ["Grew [account or newsletter] from [number] to [number] followers in [time]",
                           "Wrote [number] posts that reached [number] people",
                           "Tested [number] versions of [email or ad], raising [metric] by [number]%"],
            questions: ["How would you launch our product to college students?",
                        "Tell me about a campaign you admire and why it worked.",
                        "How would you measure if a campaign worked?",
                        "Tell me about something you wrote that got a strong response."],
            thisWeek: ["Write a one-page launch idea for a product you like", "Collect 3 pieces of your writing in one place",
                       "Find a marketing talk on Discover"],
            interestIDs: ["marketing", "pr", "content"]),
        RoleGuide(
            id: "research", name: "Research",
            words: ["research", "researcher", "research assistant", "lab", "scientist", "fellow"],
            about: "Research roles answer open questions carefully: reading past work, running studies or experiments, and writing up what they found.",
            skills: ["Research", "Statistics", "Writing", "Python", "Literature review", "Lab skills"],
            exampleLines: ["Ran [number] experiments on [topic] and found [result]",
                           "Coded [number] survey responses and found [number] themes",
                           "Co-wrote [paper or poster] presented at [event]"],
            questions: ["Tell me about a research project: your question, method and what you found.",
                        "What would you do if your results didn't support your idea?",
                        "Why this lab, and which of our papers interests you?",
                        "How do you keep track of your work?"],
            thisWeek: ["Read one recent paper from a lab you like and write 3 questions", "Email one professor about their work",
                       "Find a research symposium on Discover"],
            interestIDs: ["research"]),
    ]

    /// A guide for every role, for roles that don't match one.
    static let general = RoleGuide(
        id: "general", name: "Any role",
        words: [],
        about: "Every application is easier with a clear story: what you've done, what you learned and why this role fits.",
        skills: ["Communication", "Teamwork", "Problem solving", "Writing"],
        exampleLines: ["[What you did] for [who], which [what changed, with a number]",
                       "Led [number] people to [result]"],
        questions: ["Tell me about yourself.", "Why this role, and why us?",
                    "Tell me about a time you failed and what you learned.", "What are you proudest of?"],
        thisWeek: ["Write your 1-minute \"tell me about yourself\"", "Ask one person in this field for a coffee chat"],
        interestIDs: [])

    /// The best guide for a role title: the one with the most (and longest) matching words.
    static func guide(for role: String) -> RoleGuide {
        let text = " " + role.lowercased().map { $0.isLetter || $0.isNumber || $0 == "&" ? $0 : " " }.reduce("") { $0 + String($1) } + " "
        var best: (RoleGuide, Int)?
        for guide in all {
            let score = guide.words.filter { text.contains(" \($0) ") }.map { $0.count }.reduce(0, +)
            if score > 0, score > (best?.1 ?? 0) { best = (guide, score) }
        }
        return best?.0 ?? general
    }
}
