import Foundation

// Resume and cover letter logic, from the website's renderResume(), keyHit() and coverDraft().

extension CareerStore {
    /// Keywords each job post repeats (demo data). Tailoring only suggests words; you decide what's true.
    static let jobKeywords: [String: [String]] = [
        "a1": ["user research", "roadmap", "A/B testing", "SQL", "stakeholders"],
        "a2": ["metrics", "SQL", "roadmap", "user interviews", "launch"],
        "a3": ["user research", "Figma", "metrics", "healthcare", "privacy"],
        "a4": ["students", "user research", "roadmap", "launch", "education"],
    ]

    var strongBulletCount: Int {
        bullets.filter(\.strong).count
    }

    /// Resume sections in the order they first appear.
    var resumeSections: [String] {
        var seen: [String] = []
        for bullet in bullets where !seen.contains(bullet.section) {
            seen.append(bullet.section)
        }
        return seen
    }

    /// Open applications, to tailor the resume for.
    var tailorableApplications: [JobApplication] {
        applications.filter { $0.stage != .closed }
    }

    /// The keywords of a job's post: from its text if they added it, else the demo's list.
    func keywords(for app: JobApplication) -> [String] {
        if let text = app.jobText, !text.isEmpty {
            return Tailoring.keywords(in: text, studentSkills: skills.map(\.name))
        }
        return isDemoAccount ? CareerStore.jobKeywords[app.id] ?? [] : []
    }

    func setJobText(_ applicationID: String, _ text: String) {
        let trimmed = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Tailoring.maxJobText))
        guard let i = applications.firstIndex(where: { $0.id == applicationID }) else { return }
        applications[i].jobText = trimmed.isEmpty ? nil : trimmed
    }

    func saveTailored(_ applicationID: String, _ version: TailoredResume) {
        let known = Set(bullets.map(\.id))
        var v = version
        v.lineIDs = v.lineIDs.filter { known.contains($0) }
        v.summary = String(v.summary.prefix(400))
        // Only rewordings of chosen lines that really differ from the master line.
        let master = Dictionary(uniqueKeysWithValues: bullets.map { ($0.id, $0.text) })
        let edits = (v.edits ?? [:]).compactMapValues { text -> String? in
            let t = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(200))
            return t.isEmpty ? nil : t
        }.filter { v.lineIDs.contains($0.key) && master[$0.key] != $0.value }
        v.edits = edits.isEmpty ? nil : edits
        v.updated = Demo.today
        tailored[applicationID] = v
    }

    /// The cover letter to show: the one the student edited, or a fresh template.
    func coverLetterText(for app: JobApplication) -> String {
        app.coverLetter ?? coverLetterDraft(for: app)
    }

    /// Keeps the student's edits to a cover letter. An unchanged template isn't stored.
    func saveCoverLetter(_ applicationID: String, _ text: String) {
        guard let i = applications.firstIndex(where: { $0.id == applicationID }) else { return }
        let trimmed = String(text.prefix(6000))
        applications[i].coverLetter = trimmed == coverLetterDraft(for: applications[i]) || trimmed.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : trimmed
    }

    /// A job's tailored resume as plain text. Lines removed from the master resume are skipped.
    func tailoredPlainText(_ applicationID: String) -> String? {
        guard let v = tailored[applicationID] else { return nil }
        let byID = Dictionary(uniqueKeysWithValues: bullets.map { ($0.id, $0) })
        let chosen = v.lineIDs.compactMap { byID[$0] }
        var parts = [name]
        if !headline.isEmpty { parts.append(headline) }
        if !v.summary.isEmpty { parts.append("\n" + v.summary) }
        if !education.isEmpty { parts.append("\nEDUCATION\n" + education.summary) }
        var sections: [String] = []
        for line in chosen where !sections.contains(line.section) { sections.append(line.section) }
        for section in sections {
            parts.append("\n" + section.uppercased())
            parts += chosen.filter { $0.section == section }.map { "• " + (v.edits?[$0.id] ?? $0.text) }
        }
        return parts.joined(separator: "\n")
    }

    /// The application the tailor card shows, falling back to the first one if the chosen one closed.
    var tailorApplication: JobApplication? {
        tailorableApplications.first { $0.id == tailorID } ?? tailorableApplications.first
    }

    /// Whether a keyword already appears on the resume (same rules as the website).
    func resumeHas(_ keyword: String) -> Bool {
        let resume = bullets.map(\.text).joined(separator: " ").lowercased()
        var word = keyword.lowercased()
        if word.hasSuffix("s") { word.removeLast() }
        if resume.contains(word) { return true }
        if keyword == "user interviews" && resume.contains("interview") { return true }
        if keyword == "students" && resume.contains("student") { return true }
        return false
    }

    // MARK: Drafts

    func coverLetterDraft(for app: JobApplication) -> String {
        """
        Dear \(app.company) team,

        I’m applying for the \(app.role) role. \(coverLetterHighlight(for: app))

        [One line on why this company: a product you use, or a recent launch.]

        I’d love to bring that to your team.

        Best,
        \(name)
        """
    }

    /// The "what I've done" part of a cover letter. The demo account uses Olivia's story; everyone
    /// else gets their strongest resume line, or a blank to fill in.
    private func coverLetterHighlight(for app: JobApplication) -> String {
        if isDemoAccount {
            return "Last spring I led a 4-person class project that grew a campus study app to 600 weekly users, and I ran the interviews that shaped what we built next. That mix of talking to users and shipping is why \(app.company)’s work stands out to me."
        }
        if let line = bullets.first(where: \.strong) ?? bullets.first {
            let text = line.text.hasSuffix(".") ? line.text : line.text + "."
            return "One thing I’m proud of, from \(line.section): \(text) That’s the kind of work I want to keep doing at \(app.company)."
        }
        return "[Two lines on something you did that fits this role, with a number if you have one.]"
    }

    func followUpDraft(for app: JobApplication) -> String {
        let applied = app.applied?.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()) ?? "recently"
        return """
        Hi,

        I applied for the \(app.role) role on \(applied) and wanted to check in. I’m still very excited about it, especially the chance to work on [one thing about the team].

        Is there anything else I can send to help? Thanks for your time.

        Best,
        \(name)
        """
    }

    // MARK: Actions

    /// Replaces a weak resume line with your version and bumps the resume version.
    func strengthen(_ bulletID: String, to text: String) {
        guard let i = bullets.firstIndex(where: { $0.id == bulletID }) else { return }
        bullets[i].text = text
        bullets[i].strong = true
        resumeVersion += 1
        resumeUpdated = Demo.today
    }

    /// Adds a line you wrote. It counts as strong if it has a number in it, since a strong line
    /// says what changed, with a number if you have one.
    func addBullet(section: String, text: String) {
        let line = String(text.prefix(160))
        bullets.append(ResumeBullet(id: "b-\(UUID().uuidString)", section: String(section.prefix(60)),
                                    text: line, strong: line.contains(where: \.isNumber)))
        resumeVersion += 1
        resumeUpdated = Demo.today
    }

    /// Changes a line's words. It counts as strong when it has a number in it, like a new line.
    func editBullet(_ bulletID: String, to text: String) {
        guard let i = bullets.firstIndex(where: { $0.id == bulletID }) else { return }
        let line = String(text.prefix(160))
        guard line != bullets[i].text else { return }
        bullets[i].text = line
        bullets[i].strong = bullets[i].strong || line.contains(where: \.isNumber)
        if bullets[i].strong { bullets[i].suggestion = nil }
        resumeVersion += 1
        resumeUpdated = Demo.today
    }

    func setSummary(_ text: String) {
        let summary = String(text.prefix(400))
        guard summary != cvSummary else { return }
        cvSummary = summary
        resumeVersion += 1
        resumeUpdated = Demo.today
    }

    /// The master resume as plain text, to paste into a document or a job site.
    var resumePlainText: String {
        var parts = [name]
        if !headline.isEmpty { parts.append(headline) }
        if !cvSummary.isEmpty { parts.append("\n" + cvSummary) }
        if !education.isEmpty { parts.append("\nEDUCATION\n" + education.summary) }
        for section in resumeSections {
            parts.append("\n" + section.uppercased())
            parts += bullets.filter { $0.section == section }.map { "• " + $0.text }
        }
        return parts.joined(separator: "\n")
    }

    func removeBullet(_ bulletID: String) {
        bullets.removeAll { $0.id == bulletID }
        resumeVersion += 1
        resumeUpdated = Demo.today
    }

    /// "Copy, then mark as applied": moves a saved application to Applied.
    func markApplied(_ applicationID: String) {
        setStage(applicationID, to: .applied)
    }
}
