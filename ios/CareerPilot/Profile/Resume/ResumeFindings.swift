import Foundation

// What "Build my profile from my resume" offers to add, for the review screen (ResumeFlow.swift).
//
// It merges two sources:
// - ResumeParser: what the resume says (found on every iPhone, no AI).
// - Apple Intelligence, when it's on (ResumeAI.swift): smarter extras like strengths, industries,
//   roles that fit, and draft interview stories.
// Things the resume states are plain chips; anything worked out (by the AI, or from the interest
// areas) is marked suggested (✨), so the student knows to check it. Nothing the profile already
// has is offered again. Plain Foundation, so `npm run resume:check` tests it too.

/// What's already on the profile, so the review only offers what's new.
struct ProfileBasics {
    var headline = ""
    var education = Education()
    /// More schools already on the profile (#265), so they aren't offered again.
    var otherEducation: [Education] = []
    var startTerms: [String] = []
    var roles: [String] = []
    var industries: [String] = []
    var locations: [String] = []
    var interests: [String] = []
    var skills: [String] = []
    var strengths: [String] = []
    var storyTitles: [String] = []
    /// The lines already on the master CV, so an import doesn't add them twice.
    var resumeLines: [String] = []
}

/// What Apple Intelligence suggested, in plain types (ResumeAI.swift fills it in).
struct AISuggestions {
    var headline = ""
    var educationLevel: Education.Level?
    var school = ""
    var field = ""
    var graduation = ""
    var startTerm = ""
    var roles: [String] = []
    var industries: [String] = []
    var locations: [String] = []
    var areaIDs: [String] = []
    var skills: [String] = []
    var strengths: [String] = []
    var stories: [StoryDraft] = []
}

struct StoryDraft: Identifiable, Equatable {
    var id = UUID()
    var title: String
    var situation: String
    var action: String
    var result: String
    var included = true
}

/// A line from the resume's experience or projects, offered for the master CV.
struct LineDraft: Identifiable, Equatable {
    var id = UUID()
    /// The job it was under, like "Research Assistant, Learning Lab".
    var section: String
    var text: String
    var included = true
}

struct ResumeFindings: Equatable {
    struct Item: Identifiable, Equatable {
        var id = UUID()
        var text: String
        /// Worked out rather than written in the resume: shown with ✨ so the student checks it.
        var suggested: Bool
        /// On: added to the profile. Tapping a chip turns it off or back on, and it stays on the
        /// screen either way, so changing your mind is one more tap (#191).
        var picked = true
    }

    var headline = ""
    /// Replace the headline already on the profile? On when there's none.
    var useHeadline = true
    var education = Education()
    var useEducation = true
    /// Schools the student adds on the review, like their high school (#265).
    var moreEducation: [Education] = []
    /// Start terms picked on the review, added to the ones already on the profile (#114).
    var startTerms: [String] = []
    var useStartTerm = true
    var roles: [Item] = []
    var industries: [Item] = []
    var locations: [Item] = []
    var skills: [Item] = []
    var strengths: [Item] = []
    /// InterestCatalog ids.
    var areas: [Item] = []
    var stories: [StoryDraft] = []
    /// Experience and project lines for the master CV (the Resume page).
    var lines: [LineDraft] = []
    /// Whether Apple Intelligence helped (for the "✨ Suggested" note).
    var usedAI = false

    /// How many things would be added or changed.
    var count: Int {
        // In parts, with types, so the compiler doesn't time out working out one long expression.
        // The found school counts either way: it replaces the profile's, or (Replace off) it's added as another school.
        let flags: [Bool] = [useHeadline && !headline.isEmpty, !education.isEmpty, useStartTerm && !startTerms.isEmpty]
        let schools: Int = moreEducation.filter { !$0.isEmpty }.count
        // Only the chips that are on (#191).
        let picked: Int = [roles, industries, locations, skills, strengths, areas].map { $0.filter(\.picked).count }.reduce(0, +)
        let included: Int = stories.filter(\.included).count + lines.filter(\.included).count
        return flags.filter { $0 }.count + picked + included + schools
    }

    var isEmpty: Bool {
        headline.isEmpty && education.isEmpty && startTerms.isEmpty && roles.isEmpty && industries.isEmpty
            && locations.isEmpty && skills.isEmpty && strengths.isEmpty && areas.isEmpty && stories.isEmpty
            && lines.isEmpty
    }

    // MARK: - Building

    static func build(parsed: ParsedResume, ai: AISuggestions?, existing: ProfileBasics) -> ResumeFindings {
        var f = ResumeFindings()
        f.usedAI = ai != nil

        // Education: what the resume says wins; the AI fills in what's missing.
        var education = parsed.education
        if let ai {
            if education.level == nil { education.level = ai.educationLevel }
            if education.school.isEmpty { education.school = ai.school }
            if education.field.isEmpty { education.field = ai.field }
            if education.graduation.isEmpty { education.graduation = ai.graduation }
        }
        if education.level == .notInSchool { education.field = "" }
        let knownSchools = [existing.education] + existing.otherEducation
        f.education = knownSchools.contains(where: { $0.isSame(as: education) }) ? Education() : education
        f.useEducation = existing.education.isEmpty

        let headline = (ai?.headline.isEmpty == false ? ai!.headline : defaultHeadline(education, titles: parsed.titles))
        f.headline = sameText(headline, existing.headline) ? "" : headline
        f.useHeadline = existing.headline.isEmpty

        // The AI's guess, if it isn't one of their terms already. Picked terms are added, never replaced.
        let start = ai?.startTerm ?? ""
        f.startTerms = start.isEmpty || existing.startTerms.contains(where: { sameText($0, start) }) ? [] : [start]
        f.useStartTerm = true

        // Interest areas: from the resume's words, then the AI's picks.
        f.areas = items(found: [], suggested: parsed.areaIDs + (ai?.areaIDs ?? []), existing: existing.interests, limit: 6)

        // Roles: internships and fellowships they've had (they'd look for the next one), then roles
        // that fit their areas and the AI's ideas.
        let held = parsed.titles.filter { title in
            let l = title.lowercased()
            return ["intern", "fellow", "apprentice", "co-op", "research assistant"].contains { l.contains($0) }
        }
        let areaRoles = f.areas.prefix(3).compactMap { ProfileSuggestions.roles[$0.text]?.first }
        f.roles = items(found: Array(held.prefix(3)), suggested: (ai?.roles ?? []) + areaRoles, existing: existing.roles, limit: 5)

        f.industries = items(found: [], suggested: ai?.industries ?? [], existing: existing.industries, limit: 4)
        f.locations = items(found: parsed.locations, suggested: ai?.locations ?? [], existing: existing.locations, limit: 3)
        f.skills = items(found: parsed.skills, suggested: ai?.skills ?? [], existing: existing.skills, limit: 15)
        f.strengths = items(found: [], suggested: ai?.strengths ?? [], existing: existing.strengths, limit: 4)

        // Stories: the AI's drafts, or (without it) bullets with a number in them, which usually
        // make the best "tell me about a time" answers.
        let known = Set(existing.storyTitles.map { $0.lowercased() })
        var stories = ai?.stories ?? []
        if stories.isEmpty {
            stories = parsed.bullets.filter { $0.text.rangeOfCharacter(from: .decimalDigits) != nil }.prefix(2).map { b in
                let context = b.title.isEmpty ? "" : "As \(b.title)" + (b.organization.isEmpty ? "" : " at \(b.organization)")
                return StoryDraft(title: shortTitle(b.text), situation: context, action: b.text, result: "")
            }
        }
        f.stories = stories.filter { !$0.title.isEmpty && !known.contains($0.title.lowercased()) }.prefix(3).map { $0 }

        // Master CV lines: the resume's own words, grouped by the job they were under. Never the AI's.
        f.lines = lines(from: parsed.bullets, existing: existing.resumeLines)
        return f
    }

    /// The resume's bullets as master CV lines, skipping ones the CV already has.
    static func lines(from bullets: [Bullet], existing: [String], limit: Int = 30) -> [LineDraft] {
        var seen = existing
        var out: [LineDraft] = []
        for b in bullets {
            let text = ResumeParser.shortened(b.text.trimmingCharacters(in: .whitespacesAndNewlines), to: ResumeParser.maxLine)
            // At least 3 words (skips fragments like dates or headings), and not a repeat. Lines that
            // differ only in capitals, spaces or end punctuation count as the same line.
            let words = text.split(whereSeparator: \.isWhitespace).count
            guard words >= 3, !seen.contains(where: { sameLine($0, text) }) else { continue }
            seen.append(text)
            // Each job's or project's own header, so every experience gets its own section, even two
            // with the same title (#194). Then the recognized title and organization, if there's no header.
            let named = [b.title, b.organization].filter { !$0.isEmpty }.joined(separator: ", ")
            let section = !b.header.isEmpty ? b.header : !named.isEmpty ? named : "Projects and activities"
            out.append(LineDraft(section: ResumeParser.shortened(section, to: ResumeParser.maxHeader), text: text))
            if out.count == limit { break }
        }
        return out
    }

    /// "Computer Science student · class of 2027", "High school student · class of 2028", or the
    /// latest job title for someone not in school. Empty if there's nothing to go on.
    static func defaultHeadline(_ e: Education, titles: [String]) -> String {
        let year = e.graduation.split(separator: " ").last.map(String.init) ?? ""
        let classOf = year.count == 4 && year.allSatisfy(\.isNumber) ? " · class of \(year)" : ""
        switch e.level {
        case .highSchool: return "High school student" + classOf
        case .communityCollege, .undergrad, .grad:
            if !e.field.isEmpty { return "\(e.field) student" + classOf }
            return (e.level == .grad ? "Graduate student" : "College student") + classOf
        case .bootcamp: return e.school.isEmpty ? "Bootcamp graduate" : "\(e.school) graduate"
        case .notInSchool, nil: return titles.first ?? ""
        }
    }

    static func shortTitle(_ bullet: String) -> String {
        let words = bullet.split(separator: " ").prefix(7).joined(separator: " ")
        return words.trimmingCharacters(in: .punctuationCharacters.union(.whitespaces))
    }

    /// The new items, found ones first, without repeats or what the profile has (any letter case).
    static func items(found: [String], suggested: [String], existing: [String], limit: Int) -> [Item] {
        var seen = Set(existing.map { $0.lowercased() })
        var out: [Item] = []
        for (text, isSuggested) in found.map({ ($0, false) }) + suggested.map({ ($0, true) }) {
            let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !t.isEmpty, seen.insert(t.lowercased()).inserted else { continue }
            out.append(Item(text: t, suggested: isSuggested))
            if out.count == limit { break }
        }
        return out
    }

    static func sameLine(_ a: String, _ b: String) -> Bool {
        let key = { (s: String) in s.lowercased().filter { $0.isLetter || $0.isNumber } }
        return key(a) == key(b)
    }

    static func sameText(_ a: String, _ b: String) -> Bool {
        a.trimmingCharacters(in: .whitespaces).caseInsensitiveCompare(b.trimmingCharacters(in: .whitespaces)) == .orderedSame
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}
