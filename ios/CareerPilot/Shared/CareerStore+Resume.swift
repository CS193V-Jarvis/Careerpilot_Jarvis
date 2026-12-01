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
        if applications[i].jobText != (trimmed.isEmpty ? nil : trimmed) { jobReads[applicationID] = nil }
        applications[i].jobText = trimmed.isEmpty ? nil : trimmed
    }

    /// Uses the Writer's rewrite of a line in this job's tailored resume (the master resume stays as it is).
    /// Starts a tailored version from the best-fitting lines if there isn't one yet.
    func useRewrite(_ applicationID: String, lineID: String, text: String) {
        guard application(applicationID) != nil, bullets.contains(where: { $0.id == lineID }) else { return }
        var v = tailored[applicationID] ?? TailoredResume(lineIDs: bestLines(for: applicationID).map(\.id), summary: cvSummary,
                                                          keywords: jobRead(for: applicationID)?.keywords ?? [], updated: Demo.today)
        if !v.lineIDs.contains(lineID) { v.lineIDs.append(lineID) }
        var r = v.rewrites ?? [:]
        r[lineID] = String(text.prefix(220))
        v.rewrites = r
        v.updated = Demo.today
        tailored[applicationID] = v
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

    /// A job's tailored resume as plain text. Lines removed from the master resume are skipped.
    func tailoredPlainText(_ applicationID: String) -> String? {
        resumeDoc(for: applicationID)?.plainText
    }

    /// The resume laid out the standard way (DocExport): the master resume when `applicationID` is
    /// nil, or that job's tailored version (nil if there isn't one). Lines keep the master's order
    /// within each job, so the newest work stays first.
    func resumeDoc(for applicationID: String? = nil) -> ResumeDoc? {
        var lines: [(section: String, text: String)]
        var summaryText = cvSummary
        if let applicationID {
            guard let v = tailored[applicationID] else { return nil }
            let chosen = Set(v.lineIDs)
            // The student's own rewording first, then the Writer's rewrite, then the master line.
            lines = bullets.filter { chosen.contains($0.id) }
                .map { ($0.section, v.edits?[$0.id] ?? v.rewrites?[$0.id] ?? $0.text) }
            summaryText = v.summary
        } else {
            lines = bullets.map { ($0.section, $0.text) }
        }
        lines = lines.filter { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }
        return ResumeDoc.make(name: name, contact: resumeContact, summary: summaryText,
                              education: resumeSchools, lines: lines)
    }

    /// The master resume, laid out the standard way.
    var masterResumeDoc: ResumeDoc { resumeDoc() ?? ResumeDoc.make(name: name, contact: resumeContact, summary: cvSummary, education: [], lines: []) }

    /// The education section: the school in bold, the field under it, the (expected) graduation on the right.
    /// The main school first, then the others (#265).
    var resumeSchools: [ResumeDoc.School] {
        ([education] + otherEducation).compactMap(resumeSchool)
    }

    /// Every school on one line, for the AI: "Undergraduate · Economics · Stanford; High school · Lincoln High".
    var educationSummary: String {
        ([education] + otherEducation).filter { !$0.isEmpty }.map(\.summary).joined(separator: "; ")
    }

    private func resumeSchool(_ education: Education) -> ResumeDoc.School? {
        guard !education.isEmpty, education.level != .notInSchool || !education.school.isEmpty else { return nil }
        let school = education.school.isEmpty ? (education.level?.name ?? "") : education.school
        let detail = education.field.isEmpty ? (education.school.isEmpty ? "" : education.level?.name ?? "") : education.field
        var date = education.graduation.trimmingCharacters(in: .whitespaces)
        let thisYear = Calendar.current.component(.year, from: Demo.today)
        if let year = date.split(whereSeparator: { !$0.isNumber }).compactMap({ Int($0) }).first(where: { $0 > 1900 }),
           year >= thisYear, !date.lowercased().contains("expected") {
            date = "Expected " + date
        }
        return school.isEmpty ? nil : ResumeDoc.School(name: school, detail: detail, date: date)
    }

    /// A job's cover letter with the student's name, contact line and today's date on top.
    func letterDoc(_ text: String) -> LetterDoc {
        let date = Demo.today.formatted(.dateTime.month(.wide).day().year())
        return LetterDoc(name: name, contact: resumeContact, date: date, body: text)
    }

    func setResumeContact(_ text: String) {
        resumeContact = String(text.replacingOccurrences(of: "\n", with: " · ")
            .trimmingCharacters(in: .whitespacesAndNewlines).prefix(200))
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

    /// The first draft, without AI. With the job post: names the skills it asks for that the student
    /// has, and the two resume lines that show them best (from the tailored version, if made).
    func coverLetterDraft(for app: JobApplication) -> String {
        let keywords = keywords(for: app)
        let lines = coverLetterLines(for: app)
        let middle: String
        if app.jobText != nil, !lines.isEmpty {
            let matched = Array(keywords.filter { resumeHas($0) }.prefix(3))
            let asks = matched.isEmpty ? "The post describes work I’ve done before." : "The post asks for \(Self.list(matched)), and that’s work I’ve done."
            let examples = lines.enumerated().map { i, line in
                (i == 0 ? "For example, from \(line.section): " : "And from \(line.section): ") + Self.sentence(line.text)
            }.joined(separator: " ")
            middle = "\(asks) \(examples)"
        } else {
            middle = coverLetterHighlight(for: app)
        }
        let why = app.jobText == nil
            ? "[One line on why \(app.company): a product you use, or a recent launch. Tip: paste the job post above, and this letter will match it.]"
            : "[One line on why \(app.company): something in the post that excites you, a product you use, or a recent launch.]"
        return """
        Dear \(app.company) team,

        I’m applying for the \(app.role) role. \(middle)

        \(why)

        I’d love to bring that to your team.

        Best,
        \(name)
        """
    }

    /// The resume lines that fit this job best: the tailored version's (with its rewording), or the
    /// lines that show the post's keywords. At most 2 for the template; more for the AI.
    func coverLetterLines(for app: JobApplication, limit: Int = 2) -> [(section: String, text: String)] {
        let byID = Dictionary(uniqueKeysWithValues: bullets.map { ($0.id, $0) })
        if let version = tailored[app.id] {
            let chosen = version.lineIDs.compactMap { byID[$0] }.map { ($0.section, version.edits?[$0.id] ?? version.rewrites?[$0.id] ?? $0.text) }
            if !chosen.isEmpty { return Array(chosen.prefix(limit)) }
        }
        let ranked = Tailoring.rank(bullets, by: keywords(for: app))
        let fitting = ranked.filter { !$0.hits.isEmpty }.map(\.line)
        let use = fitting.isEmpty ? (bullets.filter(\.strong) + bullets.filter { !$0.strong }) : fitting
        return use.prefix(limit).map { ($0.section, $0.text) }
    }

    private static func sentence(_ text: String) -> String {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.hasSuffix(".") ? t : t + "."
    }

    private static func list(_ items: [String]) -> String {
        switch items.count {
        case 0: return ""
        case 1: return items[0]
        case 2: return "\(items[0]) and \(items[1])"
        default: return items.dropLast().joined(separator: ", ") + " and " + items.last!
        }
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
        let line = String(text.prefix(240)) // ResumeParser.maxLine
        bullets.append(ResumeBullet(id: "b-\(UUID().uuidString)", section: String(section.prefix(100)),
                                    text: line, strong: line.contains(where: \.isNumber)))
        resumeVersion += 1
        resumeUpdated = Demo.today
    }

    /// Changes a line's words. It counts as strong when it has a number in it, like a new line.
    func editBullet(_ bulletID: String, to text: String) {
        guard let i = bullets.firstIndex(where: { $0.id == bulletID }) else { return }
        let line = String(text.prefix(240)) // ResumeParser.maxLine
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
        masterResumeDoc.plainText
    }

    /// Renames one experience's heading on the master resume (#194). Every line under it moves with it;
    /// renaming it to a heading that's already there joins the two.
    func renameResumeSection(_ old: String, to new: String) {
        let name = String(new.trimmingCharacters(in: .whitespacesAndNewlines).prefix(100))
        guard !name.isEmpty, name != old, bullets.contains(where: { $0.section == old }) else { return }
        for i in bullets.indices where bullets[i].section == old {
            bullets[i].section = name
        }
        resumeVersion += 1
        resumeUpdated = Demo.today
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
