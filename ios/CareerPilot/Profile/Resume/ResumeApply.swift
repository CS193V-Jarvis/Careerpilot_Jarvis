import Foundation

// Saving what the student kept on the review screen (ResumeFlow.swift) into their profile.
// Lists only grow (nothing is removed or replaced; resume lines join the master CV); the headline, education and start term change
// only if the review says to (on by default when the profile doesn't have one yet).

extension CareerStore {
    /// What the profile already has, so the review only offers what's new.
    var profileBasics: ProfileBasics {
        ProfileBasics(headline: headline, education: education, startTerms: startTerms, roles: roles,
                      industries: industries, locations: locations, interests: interests,
                      skills: skills.map(\.name), strengths: strengths, storyTitles: stories.map(\.title),
                      resumeLines: bullets.map(\.text))
    }

    /// Adds the findings the student kept. Returns how many things were added or changed.
    @discardableResult
    func add(_ f: ResumeFindings) -> Int {
        let count = f.count
        if f.useHeadline, !f.headline.isEmpty { headline = f.headline }
        if f.useEducation, !f.education.isEmpty {
            var e = f.education
            if e.level == .notInSchool { e.field = "" }
            education = e
        }
        // Added to the start terms already there (#114).
        if f.useStartTerm { startTerms += f.startTerms.filter { !startTerms.contains($0) } }
        // Only the chips left on (#191).
        roles += f.roles.filter(\.picked).map(\.text)
        industries += f.industries.filter(\.picked).map(\.text)
        locations += f.locations.filter(\.picked).map(\.text)
        interests += f.areas.filter(\.picked).map(\.text).filter { InterestCatalog.sector($0) != nil && !interests.contains($0) }
        skills += f.skills.filter(\.picked).map { Skill(name: $0.text, level: 2) } // "Comfortable"; they can change it in Skills
        strengths += f.strengths.filter(\.picked).map(\.text)
        stories += f.stories.filter(\.included).map {
            Story(id: UUID().uuidString, title: $0.title, tags: [], practiced: 0,
                  situation: $0.situation, action: $0.action, result: $0.result)
        }
        let lines = f.lines.filter(\.included)
        for line in lines {
            bullets.append(ResumeBullet(id: "b-\(UUID().uuidString)", section: line.section, text: line.text,
                                        strong: line.text.contains(where: \.isNumber)))
        }
        if !lines.isEmpty {
            resumeVersion += 1
            resumeUpdated = Demo.today
        }
        return count
    }
}
