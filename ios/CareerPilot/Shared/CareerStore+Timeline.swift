import Foundation

// Every dated step of every application (deadlines, applying, each interview round, offer dates and
// coffee-chat follow-ups) in one list, soonest first. Check-ins (CheckIns.swift) make reminders from it,
// and Profile's "Next:" line shows the next one. There's no Timeline screen any more; it was removed
// to keep the Jobs tab simpler.

/// One dated step on the timeline.
struct TimelineItem: Identifiable {
    enum Kind { case deadline, applied, round, offerDecision, start, followUp, coffeeChat }
    let id: String
    let applicationID: String
    let date: Date
    let kind: Kind
    let title: String
    let detail: String
    /// Done or in the past (shown greyed out).
    let done: Bool
    /// For a follow-up: the person (Contact) it's with.
    var contactID: String? = nil
}

extension CareerStore {
    var timeline: [TimelineItem] {
        var items: [TimelineItem] = []
        for app in applications {
            // Past the interviews (an offer, or closed): its interview steps are done, whatever the date.
            let pastInterviews = app.stage == .offer || app.stage == .closed
            let who = "\(app.company) · \(app.role)"
            if let date = app.deadline {
                items.append(TimelineItem(id: "d-\(app.id)", applicationID: app.id, date: date, kind: .deadline,
                                          title: "Apply to \(app.company)", detail: who,
                                          done: app.stage != .saved || date < Demo.today))
            }
            if let date = app.applied {
                items.append(TimelineItem(id: "a-\(app.id)", applicationID: app.id, date: date, kind: .applied,
                                          title: "Applied to \(app.company)", detail: app.role, done: true))
            }
            let rounds = app.rounds ?? []
            if rounds.isEmpty, let date = app.interview {
                items.append(TimelineItem(id: "i-\(app.id)", applicationID: app.id, date: date, kind: .round,
                                          title: "\(app.company) interview", detail: app.role,
                                          done: pastInterviews || date < Demo.today))
            }
            for (n, round) in rounds.enumerated() {
                guard let date = round.date else { continue }
                let format = round.format.isEmpty ? "" : " · \(round.format)"
                items.append(TimelineItem(id: "r-\(round.id)", applicationID: app.id, date: date, kind: .round,
                                          title: "\(app.company): \(round.name)",
                                          detail: "Round \(n + 1) of \(rounds.count)\(format)",
                                          done: pastInterviews || round.done || date < Demo.today))
            }
            if let offer = app.offer {
                if let date = offer.decideBy {
                    items.append(TimelineItem(id: "o-\(app.id)", applicationID: app.id, date: date, kind: .offerDecision,
                                              title: "Decide on the \(app.company) offer",
                                              detail: offer.pay.isEmpty ? app.role : "\(app.role) · \(offer.pay)",
                                              done: offer.decision != .deciding))
                }
                if let date = offer.start, offer.decision != .declined {
                    items.append(TimelineItem(id: "s-\(app.id)", applicationID: app.id, date: date, kind: .start,
                                              title: "Start at \(app.company)", detail: app.role, done: date < Demo.today))
                }
            }
        }
        for contact in contacts {
            for chat in contact.meetings ?? [] {
                items.append(TimelineItem(id: "c-\(chat.id)", applicationID: contact.applicationID ?? "", date: chat.date,
                                          kind: .coffeeChat, title: "Coffee chat with \(contact.name)",
                                          detail: contact.company.isEmpty ? "Coffee chat" : "Coffee chat · \(contact.company)",
                                          done: chat.finished != nil || chat.date < Demo.today, contactID: contact.id))
            }
            guard let date = contact.followUp else { continue }
            let at = contact.company.isEmpty ? "" : " (\(contact.company))"
            items.append(TimelineItem(id: "p-\(contact.id)", applicationID: contact.applicationID ?? "", date: date,
                                      kind: .followUp, title: "Follow up with \(contact.name)\(at)",
                                      detail: contact.howMet.isEmpty ? "Coffee chat" : "Coffee chat · \(contact.howMet)",
                                      done: false, contactID: contact.id))
        }
        return items.sorted { $0.date < $1.date }
    }

    /// The next step that isn't done, from today on.
    var nextTimelineItem: TimelineItem? {
        timeline.first { !$0.done && $0.date >= Demo.today }
    }

    // MARK: Actions

    /// Changes one application with `change`.
    func updateApplication(_ id: String, _ change: (inout JobApplication) -> Void) {
        guard let i = applications.firstIndex(where: { $0.id == id }) else { return }
        change(&applications[i])
    }

    /// Saves the rounds, and points `interview` (used by Home, Interview prep and briefs) at the
    /// next round that isn't done yet.
    func setRounds(_ id: String, _ rounds: [InterviewRound]) {
        updateApplication(id) { app in
            app.rounds = rounds.isEmpty ? nil : rounds
            let dated = rounds.filter { $0.date != nil }
            if let next = dated.filter({ !$0.done }).compactMap(\.date).min() ?? dated.compactMap(\.date).max() {
                app.interview = next
            }
        }
        // A round with a date on a saved or applied job means an interview is coming: move it to
        // Interview, so Home, check-ins and the Interview tab all pick it up. The Interview tab then
        // follows the soonest interview again (a choice made before is cleared).
        guard let app = application(id), app.stage == .saved || app.stage == .applied,
              rounds.contains(where: { !$0.done && ($0.date ?? .distantPast) >= Demo.today }) else { return }
        updateApplication(id) { a in
            a.stage = .interview
            if a.applied == nil { a.applied = Demo.today }
            if a.lastContact == nil { a.lastContact = Demo.today }
        }
        prepFocusKey = nil
    }
}

extension Date {
    /// The Monday the week starts on, for grouping by week.
    var weekStart: Date {
        var mondays = Demo.calendar
        mondays.firstWeekday = 2
        return mondays.dateInterval(of: .weekOfYear, for: self)?.start ?? Demo.calendar.startOfDay(for: self)
    }
}
