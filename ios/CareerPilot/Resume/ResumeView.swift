import SwiftUI

// The Resume page (opened from Profile): the master resume, then tailoring and cover letters.
// The master resume holds everything the student has done: a short summary and every line, grouped
// by job. They type it here or import it from a resume file (Profile/Resume/ResumeFlow.swift), and
// it stays encrypted with the rest of their data. Tailored versions for each job start from it.

/// Which pop-up sheet the Resume page has open.
enum ResumeSheet: Identifiable {
    case strengthen(bulletID: String)
    case coverLetter(applicationID: String)
    case addLine
    case editLine(bulletID: String)
    case editSection(String)
    case editSummary
    case editContact
    case importResume
    case tailor(applicationID: String)
    case newTailorJob

    var id: String {
        switch self {
        case .strengthen(let id): return "strengthen-\(id)"
        case .coverLetter(let id): return "cover-\(id)"
        case .addLine: return "add-line"
        case .editLine(let id): return "edit-\(id)"
        case .editSection(let name): return "section-\(name)"
        case .editSummary: return "edit-summary"
        case .editContact: return "edit-contact"
        case .importResume: return "import"
        case .tailor(let id): return "tailor-\(id)"
        case .newTailorJob: return "new-tailor-job"
        }
    }
}

struct ResumeView: View {
    @Environment(CareerStore.self) private var store
    @State private var sheet: ResumeSheet?
    @State private var toast: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                summaryCard
                SectionTitle("Contact line")
                contactCard
                SectionTitle("Summary")
                cvSummaryCard
                // Each experience is its own section, with its heading and its lines edited separately (#194).
                ForEach(store.resumeSections, id: \.self) { section in
                    HStack(alignment: .firstTextBaseline) {
                        SectionTitle(section)
                        Spacer(minLength: 8)
                        Button("Edit") { sheet = .editSection(section) }
                            .font(.subheadline.weight(.semibold))
                            .frame(minHeight: 44)
                            .accessibilityLabel("Edit the heading \(section)")
                    }
                    sectionCard(section)
                }
                HStack {
                    Button("Add a resume line") { sheet = .addLine }
                        .buttonStyle(ChipStyle())
                    Button("Import from a file") { sheet = .importResume }
                        .buttonStyle(ChipStyle())
                }
                if !store.bullets.isEmpty {
                    Text("Tap Edit to change an experience’s heading, or tap a line to edit it. Press and hold a line to remove it.")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                // One place to draft both documents for each role: a resume made for that job, and a cover letter.
                SectionTitle("Draft documents")
                documentsCard
            }
            .padding(16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Resume")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareDocumentMenu(document: .resume(store.masterResumeDoc), title: "Resume - \(store.name)") {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
                .disabled(store.bullets.isEmpty && store.cvSummary.isEmpty)
            }
        }
        .sheet(item: $sheet) { sheet in
            sheetContent(sheet)
        }
        .toast($toast)
    }

    // MARK: Summary

    private var summaryCard: some View {
        let strong = store.strongBulletCount
        let total = store.bullets.count
        let allStrong = strong == total
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Resume · version \(store.resumeVersion)")
                        .font(.headline)
                    Text("Updated \(store.resumeUpdated.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
                Spacer()
                if total > 0 {
                    Text("\(strong)/\(total) strong")
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(allStrong ? Theme.keptSoft : Theme.awakeSoft, in: Capsule())
                        .foregroundStyle(allStrong ? Theme.kept : Theme.awake)
                }
            }
            if total == 0 {
                Text("No resume lines yet.")
                    .foregroundStyle(Theme.ink2)
            } else {
                // One segment per line: green when it's strong.
                HStack(spacing: 4) {
                    ForEach(store.bullets) { bullet in
                        Capsule()
                            .fill(bullet.strong ? Theme.kept : Theme.line)
                            .frame(height: 6)
                    }
                }
            }
            Text("A strong line says what you did and what changed, with a number if you have one.")
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
        }
        .card()
    }

    // MARK: Summary

    private var contactCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            if store.resumeContact.isEmpty {
                Text("Your email, phone, city and LinkedIn. It goes under your name on the resume and cover letters you share.")
                    .foregroundStyle(Theme.ink2)
                Button("Add your contact line") { sheet = .editContact }
                    .buttonStyle(.bordered)
            } else {
                Text(store.resumeContact)
                Button("Edit") { sheet = .editContact }
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
            }
        }
        .card()
    }

    private var cvSummaryCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            if store.cvSummary.isEmpty {
                Text("Two lines on who you are and what you’ve done. It goes at the top of your resume.")
                    .foregroundStyle(Theme.ink2)
                Button("Write a summary") { sheet = .editSummary }
                    .buttonStyle(.bordered)
            } else {
                Text(store.cvSummary)
                Button("Edit") { sheet = .editSummary }
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
            }
        }
        .card()
    }

    // MARK: Resume lines

    private func sectionCard(_ section: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(store.bullets.filter { $0.section == section }) { bullet in
                HStack(alignment: .top, spacing: 10) {
                    Capsule()
                        .fill(bullet.strong ? Theme.kept : Theme.awake)
                        .frame(width: 4)
                    VStack(alignment: .leading, spacing: 6) {
                        // Tap a line to edit it, like a task on Home.
                        Button { sheet = .editLine(bulletID: bullet.id) } label: {
                            Text(bullet.text)
                                .foregroundStyle(Theme.ink)
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Edits this line")
                        if !bullet.strong {
                            Text(bullet.suggestion != nil
                                 ? "Says what you were responsible for, not what changed"
                                 : "Try adding what changed, with a number if you have one")
                                .font(.footnote)
                                .foregroundStyle(Theme.ink2)
                            Button("Make it stronger") { sheet = .strengthen(bulletID: bullet.id) }
                                .buttonStyle(ChipStyle())
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .contentShape(Rectangle())
                .contextMenu {
                    Button {
                        sheet = .editLine(bulletID: bullet.id)
                    } label: {
                        Label("Edit", systemImage: "pencil")
                    }
                    Button(role: .destructive) {
                        withAnimation { store.removeBullet(bullet.id) }
                    } label: {
                        Label("Remove", systemImage: "trash")
                    }
                }
            }
        }
        .card()
    }

    // MARK: Draft documents

    private var documentsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("For each role: a resume made for that job, from your master resume and the job post, and a cover letter. Your edits are saved.")
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                sheet = .newTailorJob
            } label: {
                Label("Add a job", systemImage: "plus")
                    .frame(maxWidth: .infinity, minHeight: 36)
            }
            .buttonStyle(.bordered)
            if store.activeApplications.isEmpty {
                Text("Or save a role on the Jobs tab, and it shows up here.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            ForEach(store.activeApplications) { app in
                Divider()
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(app.company).fontWeight(.semibold)
                        Text(app.role).font(.footnote).foregroundStyle(Theme.ink2)
                    }
                    documentRow(icon: "doc.text", title: "Resume for this role", status: resumeStatus(app),
                                button: store.tailored[app.id] == nil ? "Make it" : "Edit") {
                        sheet = .tailor(applicationID: app.id)
                    } extra: {
                        if let doc = store.resumeDoc(for: app.id) {
                            ShareDocumentMenu(document: .resume(doc), title: "Resume - \(store.name) - \(app.company)") {
                                Label("Share", systemImage: "square.and.arrow.up").labelStyle(.iconOnly)
                            }
                            .frame(minWidth: 44, minHeight: 44)
                            .accessibilityLabel("Share the \(app.company) resume")
                        }
                    }
                    documentRow(icon: "envelope", title: "Cover letter", status: coverStatus(app),
                                button: store.coverLetters[app.id] == nil ? "Draft it" : "Edit") {
                        sheet = .coverLetter(applicationID: app.id)
                    } extra: {
                        if let letter = store.coverLetters[app.id]?.text, !letter.isEmpty {
                            ShareDocumentMenu(document: .letter(store.letterDoc(letter)), title: "Cover letter - \(store.name) - \(app.company)") {
                                Label("Share", systemImage: "square.and.arrow.up").labelStyle(.iconOnly)
                            }
                            .frame(minWidth: 44, minHeight: 44)
                            .accessibilityLabel("Share the \(app.company) cover letter")
                        }
                    }
                }
            }
        }
        .card()
    }

    private func documentRow<Extra: View>(icon: String, title: String, status: String, button: String,
                                          action: @escaping () -> Void, @ViewBuilder extra: () -> Extra) -> some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(Theme.agent)
                .frame(width: 22)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.medium))
                Text(status).font(.footnote).foregroundStyle(Theme.ink2)
            }
            Spacer()
            extra()
            Button(button, action: action)
                .buttonStyle(ChipStyle())
        }
    }

    private func resumeStatus(_ app: JobApplication) -> String {
        let keywords = store.keywords(for: app)
        if let version = store.tailored[app.id] {
            let text = store.tailoredPlainText(app.id) ?? ""
            let found = version.keywords.filter { Tailoring.has($0, in: text) }.count
            return version.keywords.isEmpty ? "Made" : "Made · \(found) of \(version.keywords.count) keywords"
        }
        if keywords.isEmpty { return "Not made yet · add the job post" }
        let found = keywords.filter { store.resumeHas($0) }.count
        return "Not made yet · \(found) of \(keywords.count) keywords already on your resume"
    }

    private func coverStatus(_ app: JobApplication) -> String {
        switch (app.stage == .saved, store.coverLetters[app.id] != nil) {
        case (true, false): return "Not written yet"
        case (true, true): return "Draft saved"
        case (false, false): return "Applied"
        case (false, true): return "Applied · your letter is saved"
        }
    }

    // MARK: Sheets

    @ViewBuilder
    private func sheetContent(_ sheet: ResumeSheet) -> some View {
        switch sheet {
        case .strengthen(let bulletID):
            if let bullet = store.bullets.first(where: { $0.id == bulletID }) {
                StrengthenSheet(bullet: bullet) { text in
                    store.strengthen(bulletID, to: text)
                    toast = "Saved as version \(store.resumeVersion)."
                }
                .environment(store)
            }
        case .coverLetter(let applicationID):
            if let app = store.application(applicationID) {
                CoverLetterSheet(applicationID: applicationID) {
                    store.markApplied(applicationID)
                    toast = "\(app.company) moved to Applied."
                }
            }
        case .editLine(let bulletID):
            if let bullet = store.bullets.first(where: { $0.id == bulletID }) {
                EditTextSheet(title: "Edit line", initialText: bullet.text,
                              footer: "Say what you did and what changed, with a number if you have one.",
                              maxLength: 240) { text in
                    guard !text.isEmpty else { return }
                    store.editBullet(bulletID, to: text)
                    toast = "Saved as version \(store.resumeVersion)."
                }
            }
        case .editSection(let section):
            EditTextSheet(title: "Heading", initialText: section,
                          footer: "The role and where, like “Product Lead, StudyLoop”. The lines under it stay the same.",
                          maxLength: 100) { text in
                guard !text.isEmpty else { return }
                store.renameResumeSection(section, to: text)
                toast = "Heading saved. Saved as version \(store.resumeVersion)."
            }
        case .editSummary:
            EditTextSheet(title: "Summary", initialText: store.cvSummary,
                          footer: "Only what’s true. Tailored versions for each job start from this.", maxLength: 400) { text in
                store.setSummary(text)
                toast = "Summary saved."
            }
        case .editContact:
            EditTextSheet(title: "Contact line", initialText: store.resumeContact,
                          footer: "Like: you@school.edu · (650) 555-0100 · Stanford, CA · linkedin.com/in/you. It goes under your name on every resume and cover letter you share.",
                          maxLength: 200) { text in
                store.setResumeContact(text)
                toast = "Contact line saved."
            }
        case .tailor(let applicationID):
            TailorSheet(applicationID: applicationID)
        case .newTailorJob:
            // A new role in the tracker (stage Saved), then straight into tailoring, where you paste the post.
            NewTailorJobSheet { company, role in
                store.addApplication(company: company, role: role)
                if let app = store.applications.last {
                    store.tailorID = app.id
                    // Swap this sheet for the tailoring one once it has closed.
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.sheet = .tailor(applicationID: app.id) }
                }
            }
        case .importResume:
            ResumeFlow(context: .profile) { added in
                self.sheet = nil
                if added > 0 { toast = "Added \(added) \(added == 1 ? "thing" : "things")." }
            }
        case .addLine:
            AddResumeLineSheet(sections: store.resumeSections) { section, text in
                store.addBullet(section: section, text: text)
                toast = "Added. Saved as version \(store.resumeVersion)."
            }
        }
    }
}

/// A chip that looks selected or not, for picking one option from a row.
struct SelectableChipStyle: ButtonStyle {
    let selected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(selected ? Theme.agent : Theme.background, in: Capsule())
            .overlay(Capsule().strokeBorder(selected ? Color.clear : Theme.border))
            .foregroundStyle(selected ? Theme.onAccent : Theme.ink)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// "Make it stronger": shows the current line, a suggestion, and lets you write your own version.
struct StrengthenSheet: View {
    let bullet: ResumeBullet
    let onUse: (String) -> Void
    @Environment(CareerStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var aiVersion: String?
    @State private var working = false
    @State private var problem: String?

    /// The demo's written suggestion, or one from the rules (ResumeCoach).
    private var suggestion: String? { bullet.suggestion ?? ResumeCoach.suggestion(for: bullet.text) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Now") {
                    Text(bullet.text)
                        .foregroundStyle(Theme.ink2)
                }
                let tips = ResumeCoach.tips(for: bullet.text)
                if !tips.isEmpty {
                    Section("What would make it stronger") {
                        ForEach(tips, id: \.self) { Label($0, systemImage: "lightbulb").font(.subheadline) }
                    }
                }
                if let suggestion {
                    Section {
                        Text(suggestion)
                        Button("Use this as my version") { text = suggestion }
                    } header: {
                        Text("Suggested")
                    } footer: {
                        Text("Fill in the [brackets] with what really happened.")
                    }
                }
                if JobAgents.aiAvailable {
                    Section {
                        if let aiVersion {
                            Text(aiVersion)
                            Button("Use this as my version") { text = aiVersion }
                        }
                        Button {
                            Task {
                                working = true; problem = nil
                                defer { working = false }
                                do { aiVersion = try await JobAgents.strengthen(bullet.text, store: store) }
                                catch { problem = error.localizedDescription }
                            }
                        } label: {
                            if working { HStack { ProgressView(); Text("Rewriting…") } }
                            else { Label(aiVersion == nil ? "Make it stronger with AI" : "Try another", systemImage: "wand.and.stars") }
                        }
                        .disabled(working)
                        if let problem { Text(problem).font(.footnote).foregroundStyle(Theme.error) }
                    } header: {
                        Text("With AI")
                    } footer: {
                        Text("Keeps your numbers and facts; it can’t add numbers or skills you don’t have.")
                    }
                }
                Section {
                    TextField("Your version", text: $text, axis: .vertical)
                } header: {
                    Text("Your version")
                } footer: {
                    Text("Only use it if it’s true. Change any number to what really happened.")
                }
            }
            .navigationTitle("Make it stronger")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Keep mine") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Use this") {
                        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !value.isEmpty else { return }
                        onUse(String(value.prefix(240)))
                        dismiss()
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                              || text.trimmingCharacters(in: .whitespacesAndNewlines) == bullet.text)
                }
            }
            .onAppear {
                if text.isEmpty { text = suggestion ?? bullet.text }
            }
        }
    }
}

#Preview {
    NavigationStack {
        ResumeView()
    }
    .environment(CareerStore())
}

/// "Add a job" under Draft documents: the company and role, so there's a tracker entry to draft for.
struct NewTailorJobSheet: View {
    let onContinue: (_ company: String, _ role: String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var company = ""
    @State private var role = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Company", text: $company)
                    TextField("Role, like Product Manager Intern", text: $role)
                } footer: {
                    Text("It’s added to your Jobs tracker as Saved. Next, paste the job description to make its resume; then draft its cover letter.")
                }
            }
            .navigationTitle("Add a job")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Next") {
                        onContinue(company.trimmingCharacters(in: .whitespaces), role.trimmingCharacters(in: .whitespaces))
                        dismiss()
                    }
                    .disabled(company.trimmingCharacters(in: .whitespaces).isEmpty || role.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
