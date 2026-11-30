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
    case editSummary
    case importResume
    case tailor(applicationID: String)
    case newTailorJob

    var id: String {
        switch self {
        case .strengthen(let id): return "strengthen-\(id)"
        case .coverLetter(let id): return "cover-\(id)"
        case .addLine: return "add-line"
        case .editLine(let id): return "edit-\(id)"
        case .editSummary: return "edit-summary"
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
                SectionTitle("Summary")
                cvSummaryCard
                ForEach(store.resumeSections, id: \.self) { section in
                    SectionTitle(section)
                    sectionCard(section)
                }
                HStack {
                    Button("Add a resume line") { sheet = .addLine }
                        .buttonStyle(ChipStyle())
                    Button("Import from a file") { sheet = .importResume }
                        .buttonStyle(ChipStyle())
                }
                if !store.bullets.isEmpty {
                    Text("Press and hold a line to edit or remove it.")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                // Always here, so tailoring is easy to find, even before any role is saved.
                SectionTitle("Tailor for a role")
                if store.tailorApplication != nil {
                    tailorCard
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Paste a job description and see which of its keywords your resume already has, then make a version of your resume for that job. Nothing is made up: keywords come only from the post.")
                            .foregroundStyle(Theme.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                        Button {
                            sheet = .newTailorJob
                        } label: {
                            Label("Tailor for a job", systemImage: "doc.text.magnifyingglass")
                                .frame(maxWidth: .infinity, minHeight: 36)
                        }
                        .buttonStyle(.bordered)
                        Text("Or open a role on Jobs and tap Tailor my resume for this role.")
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
                }
                SectionTitle("Cover letters")
                coverLettersCard
            }
            .padding(16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Resume")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: store.resumePlainText, subject: Text("Resume")) {
                    Label("Share as text", systemImage: "square.and.arrow.up")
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
                        Text(bullet.text)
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

    // MARK: Tailor for a role

    @ViewBuilder
    private var tailorCard: some View {
        if let app = store.tailorApplication {
            let keywords = store.keywords(for: app)
            let found = keywords.filter { store.resumeHas($0) }
            let missing = keywords.filter { !store.resumeHas($0) }
            VStack(alignment: .leading, spacing: 8) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(store.tailorableApplications) { option in
                            Button(option.company) { store.tailorID = option.id }
                                .buttonStyle(SelectableChipStyle(selected: option.id == app.id))
                        }
                    }
                }
                if keywords.isEmpty {
                    Text("Add the \(app.company) job post to see its keywords and make a version of your resume for it.")
                        .foregroundStyle(Theme.ink2)
                        .padding(.top, 4)
                } else {
                Text("\(found.count) of \(keywords.count) keywords from the \(app.company) post")
                    .fontWeight(.semibold)
                    .padding(.top, 4)
                ProgressView(value: Double(found.count), total: Double(max(keywords.count, 1)))
                    .tint(Theme.agent)
                if !found.isEmpty {
                    Text("Already on your resume")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                        .padding(.top, 6)
                    ChipList(items: found, tint: .kept)
                }
                if !missing.isEmpty {
                    Text("Missing")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                        .padding(.top, 6)
                    ChipList(items: missing)
                    Text("Add one only where it’s true. Never list a skill you don’t have.")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                }
                Button(store.tailored[app.id] == nil ? (keywords.isEmpty ? "Add the job post" : "Make a version for \(app.company)")
                                                     : "Edit the \(app.company) version") {
                    sheet = .tailor(applicationID: app.id)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(Theme.onAccent)
                .padding(.top, 6)
            }
            .card()
        }
    }

    // MARK: Cover letters

    private var coverLettersCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            if store.activeApplications.isEmpty {
                Text("Add a role on the Jobs tab and it shows up here, ready for a cover letter.")
                    .foregroundStyle(Theme.ink2)
            }
            ForEach(store.activeApplications) { app in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(app.company)
                            .fontWeight(.medium)
                        Text(app.role)
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                        Text(app.stage == .saved ? (app.coverLetter == nil ? "Not written yet" : "Draft saved")
                                                 : (app.coverLetter == nil ? "Applied" : "Applied · your letter is saved"))
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                    Spacer()
                    // Always editable: your edits are kept, also after you've applied.
                    Button(app.coverLetter == nil ? "Draft it" : "Edit") { sheet = .coverLetter(applicationID: app.id) }
                        .buttonStyle(ChipStyle())
                }
            }
            Text("I write the first draft from your profile and resume. You edit it (your edits are saved) and send it.")
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
        }
        .card()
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
            }
        case .coverLetter(let applicationID):
            if let app = store.application(applicationID) {
                DraftSheet(title: "Cover letter: \(app.company)",
                           initialText: store.coverLetterText(for: app),
                           templateText: store.coverLetterDraft(for: app),
                           confirmTitle: app.stage == .saved ? "Copy, then mark as applied" : "Copy",
                           onSave: { store.saveCoverLetter(applicationID, $0) }) {
                    if app.stage == .saved {
                        store.markApplied(applicationID)
                        toast = "\(app.company) moved to Applied."
                    } else {
                        toast = "Copied."
                    }
                }
            }
        case .editLine(let bulletID):
            if let bullet = store.bullets.first(where: { $0.id == bulletID }) {
                EditTextSheet(title: "Edit line", initialText: bullet.text,
                              footer: "Say what you did and what changed, with a number if you have one.") { text in
                    guard !text.isEmpty else { return }
                    store.editBullet(bulletID, to: text)
                    toast = "Saved as version \(store.resumeVersion)."
                }
            }
        case .editSummary:
            EditTextSheet(title: "Summary", initialText: store.cvSummary,
                          footer: "Only what’s true. Tailored versions for each job start from this.", maxLength: 400) { text in
                store.setSummary(text)
                toast = "Summary saved."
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
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Now") {
                    Text(bullet.text)
                        .foregroundStyle(Theme.ink2)
                }
                if let suggestion = bullet.suggestion {
                    Section("Suggested") {
                        Text(suggestion)
                    }
                }
                Section {
                    TextField("Your version", text: $text, axis: .vertical)
                } header: {
                    Text("Your version")
                } footer: {
                    Text("Only use it if the numbers are true. Change them to what really happened.")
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
                        onUse(String(value.prefix(160)))
                        dismiss()
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if text.isEmpty { text = bullet.suggestion ?? bullet.text }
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

/// "Tailor for a job": the company and role, so there's a tracker entry to tailor for.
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
                    Text("It’s added to your Jobs tracker as Saved. Next, paste the job description.")
                }
            }
            .navigationTitle("Tailor for a job")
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
