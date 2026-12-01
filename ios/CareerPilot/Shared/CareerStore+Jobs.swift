import Foundation

// Job Tracker logic, from the website's renderJobs(), setStage(), appSheet() and addApp().

extension CareerStore {
    var followUpsThisWeek: Int {
        followUpsSent.filter { $0 >= Demo.weekStart }.count
    }

    var totalSent: Int {
        applications.filter { $0.applied != nil }.count
    }

    /// How many applications are in a stage. `nil` means "Active" (everything not closed).
    func count(in stage: Stage?) -> Int {
        guard let stage else { return activeApplications.count }
        return applications.filter { $0.stage == stage }.count
    }

    /// The applications to show for a filter, furthest stage first (same order as the website).
    func jobs(in stage: Stage?) -> [JobApplication] {
        let list = stage.map { s in applications.filter { $0.stage == s } } ?? activeApplications
        let order = Stage.allCases
        return list.sorted { a, b in
            (order.firstIndex(of: a.stage) ?? 0) > (order.firstIndex(of: b.stage) ?? 0)
        }
    }

    /// The grey line under a job: when it was applied, when the interview is, and so on.
    func statusLine(for app: JobApplication) -> String {
        switch app.stage {
        case .interview:
            return app.interviewText.map { "Interview \($0)" } ?? "Interview · date not set"
        case .applied:
            let days = Demo.days(from: app.applied ?? Demo.today, to: Demo.today)
            var line = days == 0 ? "Applied today" : "Applied \(days) day\(days == 1 ? "" : "s") ago"
            if app.followedUp {
                line += " · followed up"
            } else if needsFollowUp(app) {
                line += " · no reply yet"
            }
            return line
        case .offer:
            guard let offer = app.offer else { return "Offer in hand" }
            if offer.decision != .deciding { return "Offer · \(offer.decision.name.lowercased())" }
            if let by = offer.decideBy { return "Offer · decide by \(by.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))" }
            return "Offer in hand"
        case .closed:
            return "Closed. It still counts."
        case .saved:
            if let by = app.deadline {
                let days = Demo.days(from: Demo.today, to: by)
                if days < 0 { return "Saved · the deadline has passed" }
                return "Saved · apply \(days == 0 ? "today" : days == 1 ? "by tomorrow" : "within \(days) days")"
            }
            return "Saved · not applied yet"
        }
    }

    // MARK: Actions

    /// Moves an application to another stage and returns the message to show. `interviewDate` is
    /// the date picked when moving to Interview (nil: not scheduled yet, or keep the one saved).
    @discardableResult
    func setStage(_ applicationID: String, to stage: Stage, interviewDate: Date? = nil) -> String {
        guard let i = applications.firstIndex(where: { $0.id == applicationID }) else { return "" }
        applications[i].stage = stage
        if stage == .applied && applications[i].applied == nil {
            applications[i].applied = Demo.today
            applications[i].lastContact = Demo.today
        }
        // Never a made-up date: only one the person picked (InterviewDate.swift).
        if stage == .interview, let interviewDate {
            applications[i].interview = interviewDate
        }
        switch stage {
        case .closed: return "That one’s closed. It still counts: you put yourself out there."
        case .offer: return "An offer! Take your time deciding; that part is yours."
        case .interview:
            if let when = applications[i].interviewText { return "Interview \(when). Your prep brief is ready." }
            return "Interview! Add the date when you have it."
        case .applied: return "Applied. \(sentThisWeek) of \(weeklyApplyTarget) this week."
        case .saved: return "Updated."
        }
    }

    /// Adds, changes or (with nil) removes an interview's date.
    func setInterviewDate(_ applicationID: String, _ date: Date?) {
        guard let i = applications.firstIndex(where: { $0.id == applicationID }) else { return }
        applications[i].interview = date
    }

    func removeApplication(_ applicationID: String) {
        applications.removeAll { $0.id == applicationID }
        tailored[applicationID] = nil
        questionSets[PrepFocus.job(applicationID).key] = nil
        jobReads[applicationID] = nil
        coverLetters[applicationID] = nil
        companyResearch[applicationID] = nil
        for i in contacts.indices where contacts[i].applicationID == applicationID { contacts[i].applicationID = nil }
    }

    func addApplication(company: String, role: String) {
        let id = "a-\(UUID().uuidString)"
        applications.append(JobApplication(id: id, company: String(company.prefix(50)),
                                           role: String(role.prefix(60)), stage: .saved))
    }

    /// Saves a real posting to the tracker, with its link so you can apply from there.
    /// Returns the tracked job's id (also when it was saved before).
    @discardableResult
    func save(_ posting: JobPosting) -> String? {
        if let existing = applications.first(where: { $0.postingURL == posting.url }) { return existing.id }
        var app = JobApplication(id: "a-\(UUID().uuidString)", company: posting.company,
                                 role: String(posting.title.prefix(80)), stage: .saved)
        app.postingURL = posting.url
        app.location = posting.location.isEmpty ? nil : posting.location
        // The company's apply-by date becomes the application's deadline, so check-ins can remind you.
        app.deadline = posting.applyBy
        app.postingID = posting.id
        applications.append(app)
        return app.id
    }

    func hide(_ posting: JobPosting) {
        if !hiddenRoles.contains(posting.id) { hiddenRoles.append(posting.id) }
    }

    func unhide(_ posting: JobPosting) {
        hiddenRoles.removeAll { $0 == posting.id }
    }

    func hasSaved(_ posting: JobPosting) -> Bool {
        applications.contains { $0.postingURL == posting.url }
    }

    /// The tracker entry for a posting, if it's been saved.
    func application(for posting: JobPosting) -> JobApplication? {
        applications.first { $0.postingURL == posting.url }
    }

    /// Takes a posting back out of the tracker. Only while it's still Saved, so un-bookmarking
    /// never throws away an application you've already sent.
    func unsave(_ posting: JobPosting) {
        applications.removeAll { $0.postingURL == posting.url && $0.stage == .saved }
    }

    /// Saves the posting if needed and moves it to Applied. Returns the message to show.
    @discardableResult
    func markApplied(_ posting: JobPosting) -> String {
        save(posting)
        guard let app = application(for: posting) else { return "" }
        return setStage(app.id, to: .applied)
    }

    /// Undoes "Applied" on a posting: back to Saved, and no longer counted this week.
    func unmarkApplied(_ posting: JobPosting) {
        guard let i = applications.firstIndex(where: { $0.postingURL == posting.url && $0.stage == .applied })
        else { return }
        applications[i].stage = .saved
        applications[i].applied = nil
        applications[i].lastContact = nil
    }
}

extension JobApplication {
    /// "Mon, Dec 7, 10:00 AM", or nil when the date isn't set.
    var interviewText: String? {
        interview?.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute())
    }
}
