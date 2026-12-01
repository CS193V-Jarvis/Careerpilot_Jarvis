import Foundation

// Check-ins: reminders on the phone at the right time, worked out from the student's own timeline
// (CareerStore+Timeline.swift) and applications. Profile → Check-ins turns them on.
//
// What they remind about:
//   - a weekly plan, on the day and hour picked (default Sunday 6 PM)
//   - an application deadline, the day before at 9 AM (and the morning of, if it's still open)
//   - an interview round, the evening before at 6 PM
//   - an offer decision, two days before at 9 AM
//   - a follow-up: an application with no reply after 7 days, or a coffee-chat follow-up date, at 9 AM
//
// Privacy: by default a reminder only says what kind it is ("An application deadline is tomorrow"),
// since it shows on the lock screen. "Show details" adds the company. Nothing leaves the phone:
// these are local notifications, and the demo account never gets any (its dates are made up).
// iOS keeps at most 64 waiting per app, so the soonest `maxPending` are scheduled.

struct CheckInSettings: Codable, Equatable {
    var enabled = false
    var weeklyPlan = true
    /// 1 = Sunday … 7 = Saturday (Calendar's weekday).
    var weekday = 1
    /// 0–23.
    var hour = 18
    var deadlines = true
    var interviews = true
    var offers = true
    var followUps = true
    /// Company names on the lock screen.
    var showDetails = false

    init() {}

    /// Missing keys (a copy saved by an older or newer version) use the defaults, so loading never fails.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = CheckInSettings.defaults
        enabled = (try? c.decodeIfPresent(Bool.self, forKey: .enabled)) ?? d.enabled
        weeklyPlan = (try? c.decodeIfPresent(Bool.self, forKey: .weeklyPlan)) ?? d.weeklyPlan
        weekday = (try? c.decodeIfPresent(Int.self, forKey: .weekday)) ?? d.weekday
        hour = (try? c.decodeIfPresent(Int.self, forKey: .hour)) ?? d.hour
        deadlines = (try? c.decodeIfPresent(Bool.self, forKey: .deadlines)) ?? d.deadlines
        interviews = (try? c.decodeIfPresent(Bool.self, forKey: .interviews)) ?? d.interviews
        offers = (try? c.decodeIfPresent(Bool.self, forKey: .offers)) ?? d.offers
        followUps = (try? c.decodeIfPresent(Bool.self, forKey: .followUps)) ?? d.followUps
        showDetails = (try? c.decodeIfPresent(Bool.self, forKey: .showDetails)) ?? d.showDetails
    }

    private static let defaults = CheckInSettings()
}

/// One reminder to schedule.
struct CheckIn: Equatable, Identifiable {
    enum Kind: String { case weekly, deadline, interview, offer, followUp }
    /// Stable, so rescheduling replaces rather than duplicates. Starts with `CheckIns.idPrefix`.
    let id: String
    let kind: Kind
    let date: Date
    let title: String
    let body: String
    /// For the weekly plan: repeats every week (date gives the weekday and time).
    var repeatsWeekly = false
}

enum CheckIns {
    static let idPrefix = "checkin-"
    static let maxPending = 60
    static let morningHour = 9
    static let eveningHour = 18

    /// Everything to schedule, soonest first, at most `maxPending`. `now` is the real time.
    @MainActor static func plan(for store: CareerStore, settings: CheckInSettings, now: Date = .now,
                     calendar: Calendar = .current) -> [CheckIn] {
        guard settings.enabled, !store.isDemoAccount else { return [] }
        var list: [CheckIn] = []

        func at(_ day: Date, hour: Int, daysBefore: Int = 0) -> Date? {
            guard let shifted = calendar.date(byAdding: .day, value: -daysBefore, to: calendar.startOfDay(for: day))
            else { return nil }
            return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: shifted)
        }
        /// For a date-only value (a deadline, an offer's decide-by), saved as midnight where it was picked:
        /// the nearest midnight here, so it's still the same day after a move to another time zone
        /// (Nov 20 picked in New York is Nov 19, 9 PM in California; that's still Nov 20).
        func dayOnly(_ date: Date) -> Date {
            calendar.startOfDay(for: date.addingTimeInterval(12 * 3600))
        }
        /// The first of these times that's still ahead.
        func firstAhead(_ times: [Date?]) -> Date? { times.compactMap { $0 }.first { $0 > now } }
        // Nothing more than a year ahead: those are typos or placeholder dates, and they'd crowd out
        // real reminders.
        let horizon = calendar.date(byAdding: .year, value: 1, to: now) ?? now
        func add(_ id: String, _ kind: CheckIn.Kind, _ date: Date?, _ title: String, _ detailed: String, _ plain: String) {
            guard let date, date > now, date < horizon else { return }
            list.append(CheckIn(id: idPrefix + id, kind: kind, date: date, title: title,
                                body: settings.showDetails ? detailed : plain))
        }

        for item in store.timeline where !item.done {
            let company = store.application(item.applicationID)?.company ?? ""
            switch item.kind {
            case .deadline where settings.deadlines:
                let day = dayOnly(item.date)
                add("deadline-\(item.id)", .deadline, at(day, hour: morningHour, daysBefore: 1),
                    "Deadline tomorrow", "Apply to \(company) by tomorrow.", "An application deadline is tomorrow.")
                add("deadline-today-\(item.id)", .deadline, at(day, hour: morningHour),
                    "Deadline today", "Today is the last day to apply to \(company).", "An application is due today.")
            case .round where settings.interviews:
                add("round-\(item.id)", .interview, at(item.date, hour: eveningHour, daysBefore: 1),
                    "Interview tomorrow", "\(item.title). Pick two stories and practice one question.",
                    "You have an interview tomorrow. Pick two stories and practice one question.")
            case .offerDecision where settings.offers:
                // 2 days before; if that's passed (a decision due tomorrow or today), the first time still ahead.
                let day = dayOnly(item.date)
                let when = firstAhead([at(day, hour: morningHour, daysBefore: 2), at(day, hour: morningHour, daysBefore: 1),
                                       at(day, hour: morningHour)])
                let left = when.map { Demo.days(from: $0, to: day) } ?? 2
                let soon = left <= 0 ? "today" : left == 1 ? "tomorrow" : "in \(left) days"
                add("offer-\(item.id)", .offer, when,
                    "Offer decision \(soon)", "Decide on the \(company) offer by \(day.formatted(.dateTime.weekday(.wide))).",
                    "An offer decision is due \(soon).")
            case .coffeeChat where settings.followUps:
                let person = item.contactID.flatMap { store.contact($0)?.name } ?? "someone"
                add("chat-\(item.id)", .followUp, at(item.date, hour: morningHour),
                    "Coffee chat today", "Your coffee chat with \(person) is today. Read your notes before you go.",
                    "You have a coffee chat today.")
            case .followUp where settings.followUps:
                let person = item.contactID.flatMap { store.contact($0)?.name } ?? company
                add("contact-\(item.id)", .followUp, at(item.date, hour: morningHour),
                    "Follow up today", "Send \(person) a short follow-up.", "You planned a follow-up for today.")
            default:
                break
            }
        }

        if settings.followUps {
            // Applications with no reply: the morning a follow-up becomes due (or tomorrow, if it's already due).
            for app in store.applications where app.stage == .applied && !app.followedUp {
                guard let last = app.lastContact,
                      let due = calendar.date(byAdding: .day, value: Demo.followUpAfterDays, to: last) else { continue }
                // Due already: today at 9 if that's still ahead, else tomorrow at 9. (Not always "tomorrow",
                // or opening the app every morning would push it back forever.)
                let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) ?? now
                let when = store.needsFollowUp(app) || due <= now
                    ? firstAhead([at(now, hour: morningHour), at(tomorrow, hour: morningHour)])
                    : at(due, hour: morningHour)
                add("apply-\(app.id)", .followUp, when, "Time to follow up",
                    "No reply from \(app.company) in \(Demo.followUpAfterDays) days. A short note helps.",
                    "An application has had no reply for \(Demo.followUpAfterDays) days.")
            }
        }

        list.sort { $0.date < $1.date }
        var result = Array(list.prefix(settings.weeklyPlan ? maxPending - 1 : maxPending))

        if settings.weeklyPlan {
            var parts = DateComponents()
            parts.weekday = min(max(settings.weekday, 1), 7)
            parts.hour = min(max(settings.hour, 0), 23)
            parts.minute = 0
            if let next = calendar.nextDate(after: now, matching: parts, matchingPolicy: .nextTime) {
                result.insert(CheckIn(id: idPrefix + "weekly", kind: .weekly, date: next, title: "Plan your week",
                                      body: "Pick this week’s top 3 and see what’s coming up.", repeatsWeekly: true), at: 0)
            }
        }
        return result
    }
}
