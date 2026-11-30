import Foundation

// Suggestions for one tracked job (Jobs → a job → Suggested for this role), worked out on the phone
// from the student's own data, the job post (if added) and the role's guide (RoleGuides.swift).
// No AI, so it's instant, free and never invents anything about the student.

struct RoleSuggestions: Equatable {
    /// The one thing to do next, from the application's stage and dates.
    var nextStep: String
    /// Skills the post or role asks for that aren't on the profile or resume yet.
    var skillsToShow: [String]
    /// Skills the student has that the post or role asks for (to lead with).
    var skillsToLeadWith: [String]
    /// Weak master-resume lines worth strengthening, best match first (ids).
    var linesToStrengthen: [String]
    /// Practice questions for this kind of role.
    var questions: [String]
    /// Interview stories whose tags or text fit (ids).
    var stories: [String]
    /// People linked to this job or at the same company (ids), or empty.
    var people: [String]
    /// When nobody is linked: a suggestion to find someone.
    var peopleTip: String?
    let guide: RoleGuide
}

extension CareerStore {
    func suggestions(for applicationID: String) -> RoleSuggestions? {
        guard let app = application(applicationID) else { return nil }
        let guide = RoleGuides.guide(for: app.role)
        // What the job asks for: the post's keywords if added, else the guide's skills.
        let postKeywords = keywords(for: app)
        let wanted = postKeywords.isEmpty ? guide.skills : postKeywords
        let have = skills.map(\.name) + [bullets.map(\.text).joined(separator: " ")]
        let haveText = have.joined(separator: " ")
        let lead = wanted.filter { Tailoring.has($0, in: haveText) }
        let missing = wanted.filter { !Tailoring.has($0, in: haveText) }

        let weak = bullets.filter { !$0.strong }
        let rankedWeak = Tailoring.rank(weak, by: wanted).map(\.line.id)

        let storyText = { (s: Story) in ([s.title, s.situation, s.action, s.result] + s.tags).joined(separator: " ") }
        let fitting = stories.filter { s in wanted.contains { Tailoring.has($0, in: storyText(s)) } }.map(\.id)
        let storyIDs = fitting.isEmpty ? Array(stories.sorted { $0.practiced < $1.practiced }.prefix(2).map(\.id)) : fitting

        let company = app.company.lowercased()
        let people = contacts.filter { $0.applicationID == app.id || (!company.isEmpty && $0.company.lowercased() == company) }.map(\.id)
        let tip = people.isEmpty ? "Find someone at \(app.company) for a coffee chat: an alum, a career fair contact or a friend’s intro." : nil

        return RoleSuggestions(nextStep: nextStep(for: app), skillsToShow: Array(missing.prefix(6)),
                               skillsToLeadWith: Array(lead.prefix(6)), linesToStrengthen: Array(rankedWeak.prefix(3)),
                               questions: guide.questions, stories: Array(storyIDs.prefix(3)), people: people,
                               peopleTip: tip, guide: guide)
    }

    /// The next step for a job, from its stage and dates.
    func nextStep(for app: JobApplication) -> String {
        switch app.stage {
        case .saved:
            if let by = app.deadline {
                let days = Demo.days(from: Demo.today, to: by)
                if days < 0 { return "The deadline has passed. Check the posting to see if it’s still open." }
                let when = days == 0 ? "today" : days == 1 ? "by tomorrow" : "within \(days) days"
                return tailored[app.id] == nil ? "Make a resume version for \(app.company), then apply \(when)." : "Apply \(when): your tailored resume is ready."
            }
            return tailored[app.id] == nil ? "Make a resume version for \(app.company), then apply." : "Apply: your tailored resume is ready."
        case .applied:
            if needsFollowUp(app) { return "No reply in \(Demo.followUpAfterDays)+ days: send a short follow-up." }
            return "Wait for a reply. Meanwhile, practice two questions for this kind of role."
        case .interview:
            if let round = app.rounds?.first(where: { !$0.done }) {
                return "Prepare for the \(round.name.lowercased()): use Find prep online on that round."
            }
            return "Prepare for the interview: practice the questions below and pick two stories."
        case .offer:
            if let by = app.offer?.decideBy, app.offer?.decision == .deciding {
                return "Decide by \(by.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())). Write down your questions for the recruiter."
            }
            return "Take your time with the offer. Fill in its details so you can compare."
        case .closed:
            return "This one’s closed. Note what you learned for next time."
        }
    }
}
