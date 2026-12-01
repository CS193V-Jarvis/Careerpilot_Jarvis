import Foundation

// Tests for ResumeFindings: merging, no repeats, and not offering what the profile already has.
func runFindingsTests() {
    let now = ISO8601DateFormatter().date(from: "2026-11-19T12:00:00Z")!
    let student = ResumeParser.parse("""
    EDUCATION
    Stanford University — B.S. in Computer Science, expected June 2027
    EXPERIENCE
    Software Engineering Intern | Acme Health | Jun 2025 – Sep 2025
    • Built a check-in feature used by 12 clinics, cutting wait times by 20%
    SKILLS
    Python, Swift, SQL, Figma
    """, now: now)

    print("9. Findings for a new account (nothing on the profile yet)")
    let fresh = ResumeFindings.build(parsed: student, ai: nil, existing: ProfileBasics())
    check(fresh.headline == "Computer Science student · class of 2027", "headline from education", fresh.headline)
    check(fresh.useHeadline && fresh.useEducation, "uses headline and education (profile has none)", (fresh.useHeadline, fresh.useEducation))
    check(fresh.roles.first == .init(id: fresh.roles.first!.id, text: "Software Engineering Intern", suggested: false), "the internship they had comes first, not marked suggested", fresh.roles)
    check(fresh.roles.dropFirst().allSatisfy(\.suggested), "other roles are marked suggested", fresh.roles)
    check(fresh.areas.first?.text == "software", "top area software", fresh.areas.map(\.text))
    check(fresh.skills.map(\.text).prefix(4) == ["Python", "Swift", "SQL", "Figma"], "skills in resume order", fresh.skills.map(\.text))
    check(fresh.stories.count == 1 && fresh.stories[0].action.contains("12 clinics"), "a draft story from the bullet with a number", fresh.stories)
    check(fresh.stories.first?.situation == "As Software Engineering Intern at Acme Health", "story says where it happened", fresh.stories.first?.situation ?? "")
    check(!fresh.usedAI && fresh.strengths.isEmpty, "no AI: no strengths guessed", fresh.strengths)

    print("10. Findings when the profile already has some of it")
    var existing = ProfileBasics()
    existing.headline = "CS @ Stanford"
    existing.education = student.education
    existing.skills = ["python", "SQL"]
    existing.interests = ["software"]
    let update = ResumeFindings.build(parsed: student, ai: nil, existing: existing)
    check(!update.useHeadline, "keeps their own headline unless they choose otherwise", update.useHeadline)
    check(update.education.isEmpty, "same education isn't offered again", update.education.summary)
    check(!update.skills.contains { ["python", "sql"].contains($0.text.lowercased()) }, "skills they have aren't offered again (any case)", update.skills.map(\.text))
    check(!update.areas.contains { $0.text == "software" }, "interest they have isn't offered again", update.areas.map(\.text))

    // #265: a school saved as "another school" (any capitals or spacing) isn't offered again either.
    var other = ProfileBasics()
    other.education = Education(level: .highSchool, school: "Lincoln High")
    var saved = student.education
    saved.school = "  " + saved.school.uppercased() + " "
    other.otherEducation = [saved]
    let again = ResumeFindings.build(parsed: student, ai: nil, existing: other)
    check(again.education.isEmpty, "a school in their other schools isn't offered again", again.education.summary)
    var withSchool = ResumeFindings()
    withSchool.moreEducation = [Education(level: .highSchool, school: "Lincoln High"), Education()]
    check(withSchool.count == 1, "an added school counts; an empty one doesn't", withSchool.count)

    print("11. Merging Apple Intelligence's suggestions")
    var ai = AISuggestions()
    ai.headline = "CS junior building health apps"
    ai.skills = ["python", "Leadership", "Swift"]
    ai.strengths = ["Turns feedback into features"]
    ai.industries = ["Health tech"]
    ai.startTerm = "Summer 2026"
    ai.stories = [StoryDraft(title: "Cutting clinic wait times", situation: "Clinics had long check-in lines.",
                             action: "I built a check-in feature in Swift.", result: "Wait times fell 20%.")]
    let merged = ResumeFindings.build(parsed: student, ai: ai, existing: ProfileBasics())
    check(merged.headline == "CS junior building health apps", "AI headline used", merged.headline)
    let skills = merged.skills.map { "\($0.text)\($0.suggested ? "✨" : "")" }
    check(skills == ["Python", "Swift", "SQL", "Figma", "Leadership✨"], "AI adds only new skills, marked ✨", skills)
    check(merged.strengths.map(\.text) == ["Turns feedback into features"] && merged.strengths[0].suggested, "AI strength, marked ✨", merged.strengths)
    check(merged.industries.map(\.text) == ["Health tech"], "AI industry", merged.industries)
    check(merged.startTerms == ["Summer 2026"], "AI start term (one of the start terms, #114)", merged.startTerms)
    check(merged.stories.map(\.title) == ["Cutting clinic wait times"], "AI story replaces the plain draft", merged.stories.map(\.title))
    check(merged.usedAI, "marks that AI helped", merged.usedAI)

    print("12. Someone not in school")
    let changer = ResumeParser.parse("""
    EXPERIENCE
    UX Design Fellow — Austin Design Collective
    EDUCATION
    University of Texas at Austin — B.A., Biology, 2015
    """, now: now)
    let c = ResumeFindings.build(parsed: changer, ai: nil, existing: ProfileBasics())
    check(c.education.level == .notInSchool && c.education.field.isEmpty, "Not in school, no major", c.education.summary)
    check(c.headline == "UX Design Fellow", "headline is their latest title", c.headline)
    check(c.roles.first?.text == "UX Design Fellow", "fellowship offered as a role", c.roles.map(\.text))

    print("13. Empty")
    let none = ResumeFindings.build(parsed: ResumeParser.parse("hello", now: now), ai: nil, existing: ProfileBasics())
    check(none.isEmpty && none.count == 0, "nothing to add", none.count)
}
