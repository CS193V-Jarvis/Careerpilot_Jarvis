import Foundation
import Observation

// The app's data, starting with the same demo data as the website (Olivia's job search).
// Like the website, the demo clock is fixed: it is always Tuesday, November 10, 2026.
// Everything is saved to a file on the phone after each change (see CareerStore+Saving.swift).

enum Stage: String, CaseIterable, Codable {
    case saved, applied, interview, offer, closed

    var name: String { rawValue.capitalized }
}

struct JobApplication: Identifiable, Codable {
    let id: String
    let company: String
    let role: String
    var stage: Stage
    var applied: Date?
    var lastContact: Date?
    var interview: Date?
    var about = ""
    var followedUp = false
    /// The real posting it came from, when it was saved from "Open roles".
    var postingURL: URL? = nil
    /// The crawler's id for the posting ("gh-…", "lv-…", "wd-…"), to fetch its post (JobPostImporter.swift).
    var postingID: String? = nil
    var location: String? = nil
    // Deadlines, rounds and offers (Jobs/ApplicationDetails.swift). Optional so older saves still load.
    /// The last day to apply.
    var deadline: Date? = nil
    /// Each interview round. `interview` above follows the next round (see setRounds).
    var rounds: [InterviewRound]? = nil
    var offer: OfferDetails? = nil
    /// The job post's text, pasted or fetched from `postingURL`, for the Job Reader, cover letters and interview prep.
    var jobText: String? = nil
    /// Notes from recruiter calls (Debrief.swift), newest last. Only the student's own words.
    var callNotes: String? = nil
}

/// Someone met for networking, like a coffee chat. Only what the student needs to follow up: no
/// phone numbers or emails, since it's someone else's information (Jobs/ContactsView.swift).
struct Contact: Identifiable, Codable, Equatable {
    var id = UUID().uuidString
    var name: String
    var company = ""
    var role = ""
    /// "Career fair", "Alum", "Friend's intro"…
    var howMet = ""
    var followUp: Date?
    /// The days they had a coffee chat.
    var chats: [Date] = []
    /// After the chat: what you learned. Cover letters and interview prep use it (ChatInsights.swift).
    var notes = ""
    /// The application it's about, if any.
    var applicationID: String?
    /// The coffee chat set up with them ("Set up a coffee chat", CoffeeChatDate.swift). Optional so
    /// older saves still load.
    var chatDate: Date? = nil
    /// Before the chat: questions to ask and what you know about them. Stays on the phone and in the
    /// encrypted account copy; the AI doesn't use it. Optional so older saves still load.
    var prepNotes: String? = nil
}

/// One interview round, like "Recruiter screen" or "Final round".
struct InterviewRound: Identifiable, Codable, Equatable {
    var id = UUID().uuidString
    var name: String
    var date: Date?
    /// "Phone", "Video", "On site", or blank.
    var format = ""
    var done = false
    var notes = ""
}

enum OfferDecision: String, Codable, CaseIterable {
    case deciding, accepted, declined
    var name: String { rawValue.capitalized }
}

/// What an offer says, typed in by the student. Pay is free text ("$45/hr", "$8k/month").
struct OfferDetails: Codable, Equatable {
    var pay = ""
    var decideBy: Date?
    var start: Date?
    var location = ""
    var benefits = ""
    var notes = ""
    var decision = OfferDecision.deciding
}

struct TopTask: Identifiable, Codable {
    let id: String
    var title: String
    var done = false
}

enum BlockStatus: String, Codable {
    case planned, kept, moved
}

/// A block of time booked on the calendar, like "Application block, 9:00, 90 min".
struct CalendarBlock: Identifiable, Codable {
    /// What a time block is, for the ⓘ on Home and the top of "Plan a time block" (issue #158).
    /// Testers didn't know the term, and asked for an explanation only when they tap for it.
    static let explanation = "A time block is a set time to work on one thing, like sending applications. "
        + "Give it a tiny first step so it's easy to begin. When it's time, tap Start for a focus timer, "
        + "Done when you finish, or Can’t today to move it to tomorrow."

    var id: String
    var start: Date
    var minutes: Int
    var title: String
    var firstStep: String
    var status: BlockStatus = .planned
    /// A kept block taken off Home's Today with "Clear completed" (issue #198). The block itself
    /// stays, so it's still counted as kept. Optional so saves without it still load.
    var cleared: Bool? = nil
}

struct CareerGoal: Identifiable {
    let title: String
    let value: Int
    let max: Int
    let note: String
    var id: String { title }
    var inProgress: Bool { value < max }
    var progress: Double { max == 0 ? 1 : Double(value) / Double(max) }
}

struct Skill: Identifiable, Codable {
    var id = UUID()
    var name: String
    /// 1 = Learning, 2 = Comfortable, 3 = Strong
    var level: Int

    static let levelNames = ["Learning", "Comfortable", "Strong"]
    var levelName: String { Skill.levelNames[min(max(level, 1), 3) - 1] }
}

/// One line on the resume. A weak line has a suggested stronger version.
struct ResumeBullet: Identifiable, Codable {
    let id: String
    /// The experience it's under, like "Product Lead, StudyLoop" (renamed with renameResumeSection).
    var section: String
    var text: String
    var strong: Bool
    var suggestion: String?
}

struct Story: Identifiable, Codable {
    let id: String
    var title: String
    var tags: [String]
    var practiced: Int
    var situation: String
    var action: String
    var result: String
}

/// A company research result (the server's prep search): an overview, tips and reported questions, each
/// pointing at one of the sources (numbered from 1; 0 means general advice).
struct CompanyResearch: Codable, Equatable {
    struct Item: Codable, Equatable, Hashable { let text: String; let source: Int }
    struct Source: Codable, Equatable, Hashable { let title: String; let url: URL; let label: String }
    /// The round it was searched for ("Recruiter screen").
    var round: String
    var found: Date
    var overview: String
    var tips: [Item]
    var questions: [Item]
    var sources: [Source]

    var isEmpty: Bool { overview.isEmpty && tips.isEmpty && questions.isEmpty }
    /// Searched within the last 30 days: interview formats change, so an older one is searched again.
    func isFresh(_ today: Date) -> Bool { today.timeIntervalSince(found) < 30 * 86_400 }
}

struct PracticeQuestion: Identifiable {
    let id: String
    let category: String
    let text: String
    let tip: String
    var storyID: String?
}

enum PracticeRating: String, CaseIterable, Codable {
    case shaky, okay, strong
    var name: String { rawValue.capitalized }
}

/// Something on the Dashboard's "Needs your attention" list.
struct AttentionItem: Identifiable {
    enum Action {
        case followUp, brief, coverLetter
    }
    let id: String
    let text: String
    let action: Action
    let applicationID: String
}

enum Demo {
    static let calendar = Calendar(identifier: .gregorian)

    /// Builds a date from text like "2026-11-10" and an optional time like "14:00".
    static func date(_ day: String, _ time: String = "00:00") -> Date {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.date(from: "\(day) \(time)") ?? .now
    }

    /// True while the shared demo account is signed in (set in CareerStore.loadSaved). The demo
    /// always happens on the same Tuesday so it looks the same every time; real accounts use real dates.
    static var isOn = true
    static let demoToday = date("2026-11-10")

    /// "Today" for the app: the demo's fixed Tuesday on the demo account, otherwise the real date.
    static var today: Date { isOn ? demoToday : calendar.startOfDay(for: .now) }

    /// The Monday this week started, for "this week" counts.
    static var weekStart: Date {
        if isOn { return date("2026-11-09") }
        var mondays = calendar
        mondays.firstWeekday = 2
        return mondays.dateInterval(of: .weekOfYear, for: .now)?.start ?? calendar.startOfDay(for: .now)
    }

    static let followUpAfterDays = 7

    static func days(from start: Date, to end: Date) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: end)).day ?? 0
    }
}

// @MainActor: the data is only read and changed on the main thread (where SwiftUI runs),
// which lets the save-on-every-change code below hand it safely between threads.
@MainActor
@Observable
final class CareerStore {
    /// The signed-in account this data belongs to (nil in previews). Picks the save file.
    @ObservationIgnored var ownerID: String?
    /// True only in tests and previews that use the Olivia demo data. No signed-in account is the demo
    /// any more (#79).
    @ObservationIgnored var isDemoAccount = false
    /// The first name on the account, used when an account starts over.
    @ObservationIgnored var ownerFirstName = ""
    /// True once this account's data was started empty. Saves from before new accounts started
    /// empty don't have it, so those get emptied once (see loadSaved).
    @ObservationIgnored var startedEmpty = false
    /// When this data was last changed (distantPast until the first real change). Decides which
    /// copy wins, the phone's or the account's, when they differ (see CloudSave.swift).
    @ObservationIgnored var savedAt = Date.distantPast
    /// The save waiting to go to the account, a couple of seconds after the last change.
    @ObservationIgnored var uploadTask: Task<Void, Never>?
    /// Set while the account's copy is being applied, so it isn't counted as a new change.
    @ObservationIgnored var ignoreNextChange = false
    /// Whether this data is saved to the account, for the Profile tab.
    var cloudStatus: CloudStatus = .checking

    var name = "Olivia"
    var goalTitle = "Land a PM internship"

    // Career Profile
    var headline = "Junior, Cognitive Science · aiming for product management"
    var roles = ["Product Manager Intern", "Associate PM Intern"]
    var industries = ["EdTech", "Health tech", "Consumer apps"]
    var locations = ["San Francisco Bay Area", "Remote"]
    /// When you want to start, like ["Spring 2027", "Summer 2027"]. More than one is fine (#114).
    var startTerms = ["Summer 2027"]
    /// The first start term, for places that need just one. Setting it replaces them all.
    var startDate: String {
        get { startTerms.first ?? "" }
        set { startTerms = newValue.isEmpty ? [] : [newValue] }
    }
    /// Optional; see Education. The demo student is a Cognitive Science junior.
    var education = Education(level: .undergrad, school: "Stanford University", field: "Cognitive Science", graduation: "2028")
    /// More schools beyond the main one, like a high school or a bootcamp (#265). Newest first.
    var otherEducation: [Education] = []
    /// Areas picked on the "What are you interested in?" screen (InterestCatalog ids), in pick order.
    var interests = ["product", "analytics", "startups", "marketing", "data"]
    /// Set once someone has been through the interests screen after signing up, with any number of
    /// picks (none is fine). Before, the screen came back until there were 5.
    var interestsStepDone = true
    /// The city or ZIP typed on Jobs, for showing open roles near you. Stays on the phone.
    var jobsNear: NearPlace?
    /// The filters on "Open student roles", remembered between visits.
    var roleFilters = RoleFilters()
    /// Open roles you swiped away ("Hide"), by id.
    var hiddenRoles: [String] = []
    /// Stanford events you ticked "I registered" on (Events/RegisteredEvents.swift).
    var registeredEvents: [RegisteredEvent] = []
    /// What the app learned from what you open and save, for ranking Discover (CareerMemory.swift).
    var memory = CareerMemory()
    /// Reminders on the phone (CheckIns.swift). Off until the student turns them on.
    var checkIns = CheckInSettings()
    /// Questions interviewers really asked, from debriefs (Debrief.swift), for practice.
    var askedQuestions: [AskedQuestion] = []
    /// What the Interview tab prepares for (InterviewPrep.swift): "job:<id>" or "role:<title>".
    var prepFocusKey: String?
    /// Interview question sets made with AI, by PrepFocus.key (QuestionSets.swift).
    var questionSets: [String: QuestionSet] = [:]
    /// The Job Reader's AI reads of job posts, by job id (JobReader.swift).
    var jobReads: [String: JobRead] = [:]
    /// Cover letters the Writer drafted, by job id (Writer.swift).
    var coverLetters: [String: CoverLetterDraft] = [:]
    /// Whether the app keeps learning. They can turn it off in Profile; saving events still works.
    var rememberActivity = true
    /// What the interview coach remembers: scores and weak spots, never what was said (CoachRules.swift).
    var coaching = CoachMemory()
    /// The look picked in Appearance, saved with the account so it follows you to another phone.
    /// nil until you change it (the phone's current look is used).
    var appearance: SavedAppearance?
    /// The "Get started" steps on Home for a new account (Dashboard/GetStartedCard.swift). nil: not shown.
    var getStarted: GetStarted?
    var skills = [
        Skill(name: "User research", level: 3),
        Skill(name: "Writing specs", level: 3),
        Skill(name: "SQL", level: 2),
        Skill(name: "Figma", level: 2),
        Skill(name: "Data analysis", level: 2),
        Skill(name: "Python", level: 1),
    ]
    var strengths = [
        "Turns messy feedback into a clear plan",
        "Calm in group projects",
        "Explains technical ideas simply",
    ]
    var wants = [
        "Mentorship from a senior PM",
        "Ship something real by August",
        "Hybrid, 2 to 3 days in the office",
    ]

    // Interview Prep (see CareerStore+Interview.swift for the questions and logic)
    var stories: [Story] = [
        Story(id: "s1", title: "Growing StudyLoop to 600 users", tags: ["Leadership", "Impact"], practiced: 2,
              situation: "Our class app had 40 users and no plan.",
              action: "I ran 18 interviews, cut 5 features and focused on shared study rooms.",
              result: "600 weekly users by finals."),
        Story(id: "s2", title: "Disagreeing with a teammate on scope", tags: ["Conflict", "Teamwork"], practiced: 1,
              situation: "Two of us wanted different features for the demo.",
              action: "I suggested we test both with 5 users each and let the results decide.",
              result: "We shipped one, and my teammate presented the findings."),
        Story(id: "s3", title: "Missing a deadline and recovering", tags: ["Failure", "Growth"], practiced: 0,
              situation: "I underestimated a research write-up by a week.",
              action: "I told my professor early, split it into parts and sent the first part on time.",
              result: "Finished 4 days late with her OK. I now pad my estimates by 50%."),
    ]
    /// How each practice question felt last time, by question id.
    var practice: [String: PracticeRating] = [:]

    var applications: [JobApplication] = [
        JobApplication(id: "a1", company: "Lumen Labs", role: "Product Manager Intern", stage: .saved),
        JobApplication(id: "a2", company: "Northwind", role: "Associate PM Intern", stage: .applied,
                       applied: Demo.date("2026-10-30"), lastContact: Demo.date("2026-10-30")),
        JobApplication(id: "a3", company: "Kestrel Health", role: "Product Intern", stage: .applied,
                       applied: Demo.date("2026-11-09"), lastContact: Demo.date("2026-11-09")),
        JobApplication(id: "a4", company: "Orbit Learning", role: "PM Intern", stage: .interview,
                       applied: Demo.date("2026-10-21"), lastContact: Demo.date("2026-11-05"),
                       interview: Demo.date("2026-11-13", "14:00"),
                       about: "Makes study tools for high schools. Recently launched a tutoring marketplace and is growing fast in Texas and Florida."),
        JobApplication(id: "a5", company: "Brightpath", role: "APM Intern", stage: .closed,
                       applied: Demo.date("2026-10-12"), lastContact: Demo.date("2026-10-28")),
        JobApplication(id: "a6", company: "Pinecone Health", role: "Product Intern", stage: .applied,
                       applied: Demo.date("2026-10-27"), lastContact: Demo.date("2026-11-06")),
        JobApplication(id: "a7", company: "Fieldnote", role: "APM Intern", stage: .interview,
                       applied: Demo.date("2026-10-24"), lastContact: Demo.date("2026-11-09"),
                       interview: Demo.date("2026-11-17", "11:00"),
                       about: "Makes note-taking software for research teams. Just raised a Series A and is hiring its first product interns."),
        JobApplication(id: "a8", company: "Copperline", role: "Product Analyst Intern", stage: .applied,
                       applied: Demo.date("2026-11-02"), lastContact: Demo.date("2026-11-07")),
        JobApplication(id: "a9", company: "Juniper Labs", role: "PM Intern", stage: .saved),
    ]

    var topThree: [TopTask] = [
        TopTask(id: "t1", title: "Edit the Lumen Labs cover letter"),
        TopTask(id: "t2", title: "Email Prof. Lee about a recommendation letter"),
        TopTask(id: "t3", title: "Prep 2 interview stories"),
    ]

    var blocks: [CalendarBlock] = [
        CalendarBlock(id: "c3", start: Demo.date("2026-11-10", "09:00"), minutes: 90,
                      title: "Application block",
                      firstStep: "Open the cover letter draft I wrote and edit the first line."),
    ]

    // Resume & Cover Letters (see CareerStore+Resume.swift for the logic)
    /// The master resume's short summary at the top. The lines below it are `bullets`.
    var cvSummary = "Cognitive Science junior who turns user research into product decisions. Led a class app to 600 weekly users."
    var resumeVersion = 4
    var resumeUpdated = Demo.date("2026-11-06")
    var bullets: [ResumeBullet] = [
        ResumeBullet(id: "b1", section: "Product Lead, StudyLoop (class project)",
                     text: "Led a 4-person team that grew a campus study app to 600 weekly users.", strong: true),
        ResumeBullet(id: "b2", section: "Product Lead, StudyLoop (class project)",
                     text: "Ran 18 user interviews and turned them into a prioritized roadmap.", strong: true),
        ResumeBullet(id: "b3", section: "Research Assistant, Learning Lab",
                     text: "Helped with research on student motivation.", strong: false,
                     suggestion: "Coded 240 survey responses on student motivation and found 3 themes the lab used in its next study."),
        ResumeBullet(id: "b4", section: "Barista, Campus Café",
                     text: "Responsible for customer service.", strong: false,
                     suggestion: "Served 150+ customers a shift and trained 3 new hires for the morning rush."),
        ResumeBullet(id: "b5", section: "Skills",
                     text: "User research · SQL · Figma · Writing specs · Python (basic)", strong: true),
    ]
    /// The contact line under the name on a shared resume or letter ("email · phone · city · LinkedIn").
    /// Starts from the sign-in email; the student can change it on the Resume page.
    var resumeContact = "olivia@stanford.edu · (650) 555-0142 · Stanford, CA · linkedin.com/in/olivia"
    /// What candidates and career guides report about each job's company interviews (a web search on the
    /// server), by application id. Shared by the interview coach and the interview agent: one search per job.
    var companyResearch: [String: CompanyResearch] = [:]
    /// From "Tailor my resume" (removed): kept so saved data still loads and saves unchanged.
    var tailorID = "a1"
    /// Each job's tailored resume from before the feature was removed, by application id. Not shown
    /// or used any more; removing a job still deletes its version.
    var tailored: [String: TailoredResume] = [:]

    /// People met for coffee chats and networking (CareerStore+Contacts.swift).
    var contacts: [Contact] = [
        Contact(id: "p1", name: "Maya Chen", company: "Lumen Labs", role: "Product Manager", howMet: "Alum",
                followUp: Demo.date("2026-11-12"), chats: [Demo.date("2026-11-03")],
                notes: "Said the PM intern team looks for user research. Offered to refer me.", applicationID: "a1"),
        Contact(id: "p2", name: "Jordan Park", company: "Kestrel Health", role: "Designer", howMet: "Career fair"),
    ]

    // Job Tracker (see CareerStore+Jobs.swift for the logic)
    let weeklyApplyTarget = 5
    let weeklyFollowUpTarget = 3
    /// The days follow-ups were sent, to count this week's.
    var followUpsSent: [Date] = []

    // MARK: Numbers the Dashboard shows

    var activeApplications: [JobApplication] {
        applications.filter { $0.stage != .closed }
    }

    var sentThisWeek: Int {
        applications.filter { ($0.applied ?? .distantPast) >= Demo.weekStart }.count
    }

    /// At the Interview stage with no date yet. They count as interviews, but nothing that needs
    /// a date (countdowns, Today's focus, "Needs your attention") uses them.
    var unscheduledInterviews: [JobApplication] {
        applications.filter { $0.stage == .interview && $0.interview == nil }
    }

    /// Interviews with a date, today or later, soonest first.
    var upcomingInterviews: [JobApplication] {
        applications
            .filter { $0.stage == .interview && ($0.interview ?? .distantPast) >= Demo.today }
            .sorted { ($0.interview ?? .distantPast) < ($1.interview ?? .distantPast) }
    }

    /// Goals are measured from the data, not ticked off by hand (same as the website).
    var careerGoals: [CareerGoal] {
        let path: [Stage] = [.saved, .applied, .interview, .offer]
        let furthest = activeApplications.compactMap { path.firstIndex(of: $0.stage) }.max() ?? 0
        let main = CareerGoal(title: goalTitle.isEmpty ? "Get to an offer" : goalTitle, value: furthest, max: 3,
                              note: "Furthest stage so far: \(path[furthest].rawValue.capitalized)")
        // Your own account only shows the goal you set. The demo also shows two built-in ones.
        guard isDemoAccount else { return goalTitle.isEmpty ? [] : [main] }
        return [
            main,
            CareerGoal(title: "Have 5 interview stories ready", value: min(5, stories.count), max: 5,
                       note: "\(stories.count) of 5 stories"),
            CareerGoal(title: "Practice every interview question", value: practicedCount,
                       max: practiceQuestions.count,
                       note: "\(practicedCount) of \(practiceQuestions.count) practiced"),
        ]
    }

    /// The next career block still planned for today.
    var nextBlock: CalendarBlock? {
        blocks
            .filter { $0.status == .planned && Demo.calendar.isDate($0.start, inSameDayAs: Demo.today) }
            .min { $0.start < $1.start }
    }

    var attentionItems: [AttentionItem] {
        var items: [AttentionItem] = []
        for app in applications where needsFollowUp(app) {
            let days = Demo.days(from: app.lastContact ?? Demo.today, to: Demo.today)
            items.append(AttentionItem(id: "f-\(app.id)", text: "\(app.company) hasn’t replied in \(days) days.",
                                       action: .followUp, applicationID: app.id))
        }
        if let next = upcomingInterviews.first, let date = next.interview {
            let days = Demo.days(from: Demo.today, to: date)
            let when = days == 1 ? "tomorrow" : "in \(days) days"
            items.append(AttentionItem(id: "b-\(next.id)", text: "\(next.company) interview \(when). Your prep brief is ready.",
                                       action: .brief, applicationID: next.id))
        }
        for app in applications where app.stage == .saved {
            items.append(AttentionItem(id: "c-\(app.id)", text: "\(app.company) is saved but not sent yet.",
                                       action: .coverLetter, applicationID: app.id))
        }
        return Array(items.prefix(2))
    }

    func needsFollowUp(_ app: JobApplication) -> Bool {
        guard app.stage == .applied, !app.followedUp, let last = app.lastContact else { return false }
        return Demo.days(from: last, to: Demo.today) >= Demo.followUpAfterDays
    }

    func application(_ id: String) -> JobApplication? {
        applications.first { $0.id == id }
    }

    // MARK: Actions

    /// Tapping a skill's dots steps it Learning → Comfortable → Strong → Learning.
    func cycleSkill(_ skillID: UUID) {
        guard let i = skills.firstIndex(where: { $0.id == skillID }) else { return }
        skills[i].level = skills[i].level % 3 + 1
    }

    func addSkill(_ name: String) {
        skills.append(Skill(name: String(name.prefix(40)), level: 1))
    }

    /// 1 = Learning, 2 = Comfortable, 3 = Strong.
    func setSkillLevel(_ skillID: UUID, to level: Int) {
        guard let i = skills.firstIndex(where: { $0.id == skillID }) else { return }
        skills[i].level = min(max(level, 1), 3)
    }

    func removeSkill(_ skillID: UUID) {
        skills.removeAll { $0.id == skillID }
    }

    func markDone(_ blockID: String) {
        guard let i = blocks.firstIndex(where: { $0.id == blockID }) else { return }
        blocks[i].status = .kept
    }

    /// "Can't today": moves the block to 6pm tomorrow.
    func moveToTomorrow(_ blockID: String) {
        guard let i = blocks.firstIndex(where: { $0.id == blockID }) else { return }
        blocks[i].status = .moved
        let tomorrow = Demo.calendar.date(byAdding: .day, value: 1, to: Demo.today) ?? Demo.today
        var moved = blocks[i]
        moved.id = blockID + "-moved"
        moved.status = .planned
        moved.start = Demo.calendar.date(bySettingHour: 18, minute: 0, second: 0, of: tomorrow) ?? tomorrow
        blocks.append(moved)
    }

    /// Today's top 3 holds at most three tasks.
    static let topTaskLimit = 3

    func addTask(_ title: String) {
        guard topThree.count < CareerStore.topTaskLimit else { return }
        topThree.append(TopTask(id: "t-\(UUID().uuidString)", title: String(title.prefix(80))))
    }

    func removeTask(_ taskID: String) {
        topThree.removeAll { $0.id == taskID }
    }

    /// Plans a block of time today, like "Application block, 9:00, 90 min".
    func addBlock(title: String, start: Date, minutes: Int, firstStep: String) {
        blocks.append(CalendarBlock(id: "c-\(UUID().uuidString)", start: start, minutes: minutes,
                                    title: String(title.prefix(60)), firstStep: String(firstStep.prefix(120))))
    }

    func toggle(_ taskID: String) {
        guard let i = topThree.firstIndex(where: { $0.id == taskID }) else { return }
        topThree[i].done.toggle()
    }

    func markFollowUpSent(_ applicationID: String) {
        guard let i = applications.firstIndex(where: { $0.id == applicationID }) else { return }
        applications[i].followedUp = true
        applications[i].lastContact = Demo.today
        followUpsSent.append(Demo.today)
    }
}
