import Foundation
import Observation

// The app's data, starting with the same demo data as the website (Talia's job search).
// Like the website, the demo clock is fixed: it is always Tuesday, November 10, 2026.
// Nothing is saved yet, so closing the app resets it. Saving is a later step.

enum Stage: String {
    case saved, applied, interview, offer, closed
}

struct JobApplication: Identifiable {
    let id: String
    let company: String
    let role: String
    var stage: Stage
    var applied: Date?
    var lastContact: Date?
    var interview: Date?
    var about = ""
    var followedUp = false
}

struct TopTask: Identifiable {
    let id: String
    var title: String
    var done = false
}

enum BlockStatus {
    case planned, kept, moved
}

/// A block of time booked on the calendar, like "Application block, 9:00, 90 min".
struct CalendarBlock: Identifiable {
    var id: String
    var start: Date
    var minutes: Int
    var title: String
    var firstStep: String
    var status: BlockStatus = .planned
}

struct CareerGoal {
    let title: String
    let value: Int
    let max: Int
    var inProgress: Bool { value < max }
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

    static let today = date("2026-11-10")
    static let weekStart = date("2026-11-09")
    static let followUpAfterDays = 7

    static func days(from start: Date, to end: Date) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: end)).day ?? 0
    }
}

@Observable
final class CareerStore {
    var name = "Talia"
    var goalTitle = "Land a PM internship"
    var storyCount = 3
    var practicedQuestions = 0
    let questionCount = 7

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

    // MARK: Numbers the Dashboard shows

    var activeApplications: [JobApplication] {
        applications.filter { $0.stage != .closed }
    }

    var sentThisWeek: Int {
        applications.filter { ($0.applied ?? .distantPast) >= Demo.weekStart }.count
    }

    var upcomingInterviews: [JobApplication] {
        applications
            .filter { $0.stage == .interview && ($0.interview ?? .distantPast) >= Demo.today }
            .sorted { ($0.interview ?? .distantPast) < ($1.interview ?? .distantPast) }
    }

    /// Goals are measured from the data, not ticked off by hand (same as the website).
    var careerGoals: [CareerGoal] {
        let path: [Stage] = [.saved, .applied, .interview, .offer]
        let furthest = activeApplications.compactMap { path.firstIndex(of: $0.stage) }.max() ?? 0
        return [
            CareerGoal(title: goalTitle, value: furthest, max: 3),
            CareerGoal(title: "Have 5 interview stories ready", value: min(5, storyCount), max: 5),
            CareerGoal(title: "Practice every interview question", value: practicedQuestions, max: questionCount),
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

    func toggle(_ taskID: String) {
        guard let i = topThree.firstIndex(where: { $0.id == taskID }) else { return }
        topThree[i].done.toggle()
    }

    func markFollowUpSent(_ applicationID: String) {
        guard let i = applications.firstIndex(where: { $0.id == applicationID }) else { return }
        applications[i].followedUp = true
        applications[i].lastContact = Demo.today
    }
}
