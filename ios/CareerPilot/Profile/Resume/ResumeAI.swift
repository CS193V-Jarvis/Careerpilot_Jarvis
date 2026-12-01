import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// Apple Intelligence's extras for "Build my profile from my resume", on top of what ResumeParser
// reads without AI: a headline, roles that fit, industries, strengths, a start term, interest
// areas, and draft interview stories. Runs on this iPhone, so the resume never leaves it (even with
// the cloud AI turned on). Without Apple Intelligence, the review just has no ✨ extras.

enum ResumeAI {
    static var isAvailable: Bool { CareerAI.appleAvailability == .available }

    /// The on-device model reads a few pages at most; a resume fits.
    static let maxCharacters = 5000

    static func suggestions(for resume: String) async throws -> AISuggestions {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), isAvailable {
            let areas = InterestCatalog.sectors
            let session = LanguageModelSession(instructions: instructions)
            let answer = try await session.respond(to: prompt(resume: String(resume.prefix(maxCharacters)), areas: areas),
                                                   generating: GeneratedProfile.self).content
            var s = convert(answer, areas: areas)
            // A story with a number the resume doesn't have is made up (evals: resume_profile/sparse).
            s.stories.removeAll { story in
                !OnPhoneChecks.inventedNumbers([story.title, story.situation, story.action, story.result].joined(separator: " "),
                                               source: resume).isEmpty
            }
            return s
        }
        #endif
        throw AIError.unavailable
    }

    static let instructions = OnPhonePrompts.resumeInstructions

    static func prompt(resume: String, areas: [InterestSector]) -> String {
        OnPhonePrompts.resumePrompt(resume: resume, areaNames: areas.map(\.name))
    }

    #if canImport(FoundationModels)
    @available(iOS 26.0, *)
    static func convert(_ a: GeneratedProfile, areas: [InterestSector]) -> AISuggestions {
        func clean(_ text: String, _ limit: Int = 60) -> String {
            var t = AIDisplay.clean(text).trimmingCharacters(in: .whitespacesAndNewlines)
            while let last = t.last, ".,;".contains(last) { t.removeLast() } // keeps "C++" and "C#"
            return String(t.prefix(limit))
        }
        var s = AISuggestions()
        s.headline = clean(a.headline, 90)
        let level = a.educationLevel.lowercased()
        s.educationLevel = level.contains("high school") ? .highSchool
            : level.contains("community") ? .communityCollege
            : level.contains("undergrad") || level.contains("bachelor") ? .undergrad
            : level.contains("grad") || level.contains("master") || level.contains("phd") ? .grad
            : level.contains("bootcamp") || level.contains("certificate") ? .bootcamp
            : level.contains("not in school") ? .notInSchool : nil
        s.school = clean(a.school, 80)
        s.field = clean(a.fieldOfStudy, 80)
        s.graduation = clean(a.graduation, 20)
        s.startTerm = clean(a.startTerm, 30)
        s.roles = a.roles.map { clean($0) }
        s.industries = a.industries.map { clean($0) }
        s.locations = a.locations.map { clean($0) }
        s.skills = a.skills.map { clean($0, 40) }
        s.strengths = a.strengths.map { clean($0, 80) }
        s.areaIDs = a.areaNumbers.compactMap { areas.indices.contains($0 - 1) ? areas[$0 - 1].id : nil }
        s.stories = a.stories.compactMap { story in
            let title = clean(story.title, 70)
            guard !title.isEmpty, !story.action.isEmpty else { return nil }
            return StoryDraft(title: title, situation: AIDisplay.clean(story.situation),
                              action: AIDisplay.clean(story.action), result: AIDisplay.clean(story.result))
        }
        return s
    }
    #endif
}

// What the model fills in (GeneratedProfile, GeneratedStory) is in AI/OnPhonePrompts.swift.
