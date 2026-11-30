import SwiftUI

// The Job Tracker page, rebuilt from the website's renderJobs():
// this week's progress, real open roles for your interests (JobPostings.swift), your applications
// by stage, and adding roles.

/// Which pop-up sheet the Job Tracker has open.
enum JobsSheet: Identifiable {
    case stage(applicationID: String)
    case coverLetter(applicationID: String)
    case followUp(applicationID: String)
    case brief(applicationID: String)
    case interviewDate(applicationID: String)
    case addRole
    case editInterests

    var id: String {
        switch self {
        case .stage(let id): return "stage-\(id)"
        case .coverLetter(let id): return "cover-\(id)"
        case .followUp(let id): return "follow-\(id)"
        case .brief(let id): return "brief-\(id)"
        case .interviewDate(let id): return "date-\(id)"
        case .addRole: return "add-role"
        case .editInterests: return "edit-interests"
        }
    }
}

struct JobsView: View {
    @Environment(CareerStore.self) private var store
    /// `nil` shows "Active": every application that isn't closed.
    @State private var filter: Stage?
    @State private var sheet: JobsSheet?
    @State private var toast: String?
    @State private var openRoles: OpenRolesState = .loading

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                summaryCard
                NavigationLink {
                    ApplicationTimelineView()
                } label: {
                    Label(timelineLabel, systemImage: "calendar.day.timeline.left")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.agent)
                .card()
                NavigationLink {
                    ContactsView()
                } label: {
                    Label(contactsLabel, systemImage: "cup.and.saucer")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.agent)
                .card()
                OpenRolesSection(state: openRoles,
                                 onRetry: { Task { await loadOpenRoles(refresh: true) } },
                                 onEditInterests: { sheet = .editInterests },
                                 onSaved: { save($0) },
                                 onMessage: { toast = $0 },
                                 onAddRole: { sheet = .addRole })
                SectionTitle("Your applications")
                    .padding(.top, 8)
                filterChips
                let list = store.jobs(in: filter)
                if list.isEmpty {
                    emptyApplications
                } else {
                    ForEach(list) { app in
                        jobCard(app)
                    }
                }
                Button {
                    sheet = .addRole
                } label: {
                    Label("Add a role", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(Theme.onAccent)
                Text("Tap a role to move it to another stage. After \(Demo.followUpAfterDays) days with no reply, I draft a follow-up for you to approve.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Jobs")
        .sheet(item: $sheet) { sheet in
            sheetContent(sheet)
        }
        .toast($toast)
        .task(id: store.interests) { await loadOpenRoles() }
        .refreshable { await loadOpenRoles(refresh: true) }
    }

    private func loadOpenRoles(refresh: Bool = false) async {
        let picks = store.interestSectors
        guard !picks.isEmpty else { return }
        // Keep showing the current list while a pull-to-refresh runs; otherwise show placeholders.
        if case .ready = openRoles, refresh {} else { openRoles = .loading }
        do {
            openRoles = .ready(try await JobsAPI.openRoles(for: picks, refresh: refresh))
        } catch is CancellationError {
        } catch is TooManyRequests {
            openRoles = .busy
        } catch {
            openRoles = .failed
        }
    }

    // MARK: This week

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 16) {
                stat("\(store.sentThisWeek)/\(store.weeklyApplyTarget)", "applied this week")
                stat("\(store.followUpsThisWeek)/\(store.weeklyFollowUpTarget)", "follow-ups")
                stat("\(store.totalSent)", "sent in total")
            }
            // One segment per application in this week's target.
            HStack(spacing: 4) {
                ForEach(0..<store.weeklyApplyTarget, id: \.self) { index in
                    Capsule()
                        .fill(index < store.sentThisWeek ? Theme.kept : Theme.line)
                        .frame(height: 6)
                }
            }
        }
        .card()
    }

    private func stat(_ number: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(number)
                .font(.title2.bold())
                .monospacedDigit()
            Text(label)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: No applications

    /// What "Your applications" shows when the list is empty (issue #161). Plain text and an icon on the
    /// page, with no card or border: the old "Nothing here yet." in a white bordered box looked like a
    /// text field, so a tester tried to type in it. It says what to do instead.
    private var emptyApplications: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "tray")
                .font(.title2)
                .foregroundStyle(Theme.ink2)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    // "Active" leaves out Closed, so someone whose roles are all closed has some, just none active.
                    Text(filter.map { "Nothing in \($0.name) yet" }
                         ?? (store.applications.isEmpty ? "No applications yet" : "No active applications"))
                        .font(.headline)
                    // With no filter, "Add a role" is the button right below, so there isn't a second one here.
                    Text(filter == nil
                         ? "Save a role from Open roles above, or add one with Add a role below."
                         : "Tap a role to move it to another stage, or show all your roles.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
                .fixedSize(horizontal: false, vertical: true)
                // VoiceOver reads the title and the line as one message.
                .accessibilityElement(children: .combine)

                if filter != nil {
                    Button("Show all") { withAnimation { filter = nil } }
                        .buttonStyle(.bordered)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
    }

    // MARK: Filters

    private var filterChips: some View {
        let options: [Stage?] = [nil] + Stage.allCases.map { Optional($0) }
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                ForEach(options, id: \.self) { stage in
                    Button("\(stage?.name ?? "Active") \(store.count(in: stage))") {
                        withAnimation { filter = stage }
                    }
                    .buttonStyle(SelectableChipStyle(selected: filter == stage))
                }
            }
        }
    }

    // MARK: Job cards

    private func jobCard(_ app: JobApplication) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                sheet = .stage(applicationID: app.id)
            } label: {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        StageBadge(stage: app.stage)
                        Text(app.company)
                            .fontWeight(.semibold)
                            .foregroundStyle(Theme.ink)
                            .padding(.top, 2)
                        Text(app.role)
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink2)
                        if let location = app.location {
                            Text(location)
                                .font(.footnote)
                                .foregroundStyle(Theme.ink2)
                        }
                        Text(store.statusLine(for: app))
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.bold())
                        .foregroundStyle(Theme.ink2)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if app.stage == .saved {
                HStack(spacing: 10) {
                    if let link = app.postingURL?.safeWebLink {
                        Link(destination: link) {
                            Label("Open posting", systemImage: "arrow.up.right.square")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    Button("Draft cover letter") { sheet = .coverLetter(applicationID: app.id) }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
            } else if store.needsFollowUp(app) {
                Button("Draft follow-up") { sheet = .followUp(applicationID: app.id) }
                    .buttonStyle(ChipStyle())
            } else if app.stage == .interview {
                HStack(spacing: 10) {
                    Button("Prep brief") { sheet = .brief(applicationID: app.id) }
                        .buttonStyle(ChipStyle())
                    Button(app.interview == nil ? "Add date" : "Change date") {
                        sheet = .interviewDate(applicationID: app.id)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .accessibilityLabel(app.interview == nil ? "Add the \(app.company) interview date"
                                                             : "Change the \(app.company) interview date")
                }
            }
        }
        .card()
    }

    private var contactsLabel: String {
        let due = store.contacts.filter { ($0.followUp ?? .distantFuture) <= Demo.today }.count
        if due > 0 { return "Coffee chats · \(due) follow-up\(due == 1 ? "" : "s") due" }
        return store.contacts.isEmpty ? "Coffee chats: people you’ve met" : "Coffee chats · \(store.contacts.count) people"
    }

    private var timelineLabel: String {
        guard let next = store.nextTimelineItem else { return "Timeline: every date, week by week" }
        let days = Demo.days(from: Demo.today, to: next.date)
        let when = days == 0 ? "today" : days == 1 ? "tomorrow" : "in \(days) days"
        return "Timeline · next: \(next.title), \(when)"
    }

    private func save(_ posting: JobPosting) {
        var saved: String?
        withAnimation {
            saved = store.save(posting)
            filter = nil
        }
        toast = "Saved \(posting.company) to your tracker."
        // Bring in the full job post now, for resume keywords and interview questions.
        if let saved { Task { await JobPostImporter.importIfNeeded(saved, store: store) } }
    }

    // MARK: Sheets

    @ViewBuilder
    private func sheetContent(_ sheet: JobsSheet) -> some View {
        switch sheet {
        case .stage(let applicationID):
            if let app = store.application(applicationID) {
                StageSheet(application: app) { stage in
                    toast = store.setStage(applicationID, to: stage)
                } onInterview: { date in
                    toast = store.setStage(applicationID, to: .interview, interviewDate: date)
                } onRemove: {
                    store.removeApplication(applicationID)
                    toast = "Removed."
                }
            }
        case .coverLetter(let applicationID):
            CoverLetterSheet(applicationID: applicationID) {
                toast = "Copied. " + store.setStage(applicationID, to: .applied)
            }
        case .followUp(let applicationID):
            if let app = store.application(applicationID) {
                DraftSheet(title: "Follow up: \(app.company)", to: "\(app.company) recruiting",
                           initialText: store.followUpDraft(for: app), confirmTitle: "Copy, then mark as sent") {
                    store.markFollowUpSent(applicationID)
                    toast = "Copied and marked as sent. \(store.followUpsThisWeek) of \(store.weeklyFollowUpTarget) follow-ups this week."
                }
            }
        case .brief(let applicationID):
            if let app = store.application(applicationID) {
                BriefSheet(application: app)
            }
        case .interviewDate(let applicationID):
            if let app = store.application(applicationID) {
                InterviewDateSheet(application: app)
            }
        case .editInterests:
            InterestsPicker(initial: store.interests) { picks in
                store.interests = picks
                toast = "Interests saved. Your picks are updated."
            }
        case .addRole:
            AddRoleSheet { company, role in
                store.addApplication(company: company, role: role)
                filter = nil
                toast = "Saved. Want me to draft the cover letter?"
            }
        }
    }
}

// MARK: - Pieces

/// The small colored stage label at the top of a job card.
struct StageBadge: View {
    let stage: Stage

    var body: some View {
        Text(stage.name)
            .font(.caption.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(background, in: Capsule())
            .foregroundStyle(foreground)
    }

    private var background: Color {
        switch stage {
        case .saved, .closed: return Theme.background
        case .applied: return Theme.agentSoft
        case .interview: return Theme.awakeSoft
        case .offer: return Theme.keptSoft
        }
    }

    private var foreground: Color {
        switch stage {
        case .saved, .closed: return Theme.ink2
        case .applied: return Theme.agent
        case .interview: return Theme.awake
        case .offer: return Theme.kept
        }
    }
}

/// Tap a job to move it to another stage, or remove it. Moving to Interview asks for the date first.
struct StageSheet: View {
    let application: JobApplication
    let onMove: (Stage) -> Void
    /// Moved to Interview, with the date picked (nil: not scheduled yet).
    let onInterview: (Date?) -> Void
    let onRemove: () -> Void
    @State private var confirmingRemove = false
    @State private var askingDate = false
    @State private var tailoring = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openTab) private var openTab
    @Environment(CareerStore.self) private var store

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(subtitle)
                        .foregroundStyle(Theme.ink2)
                }
                if application.stage != .offer && application.stage != .closed {
                    Section {
                        Button {
                            store.setPrepFocus(.job(application.id))
                            dismiss()
                            openTab(.interview)
                        } label: {
                            Label(application.stage == .interview ? "Prepare for the interview" : "Practice for this role",
                                  systemImage: "bubble.left.and.bubble.right")
                                .fontWeight(.semibold)
                        }
                    } footer: {
                        Text("Opens the Interview tab set to \(application.company): its rounds, questions for this kind of role, and the stories to use.")
                    }
                }
                Section {
                    NavigationLink("What they’re looking for") {
                        JobReadView(applicationID: application.id)
                    }
                    NavigationLink("Find someone for a coffee chat") {
                        ChatTargetsView(applicationID: application.id)
                    }
                    NavigationLink("Suggested for this role") {
                        RoleSuggestionsView(applicationID: application.id)
                    }
                    NavigationLink("Deadline, interview rounds and offer") {
                        ApplicationDetailsForm(applicationID: application.id)
                    }
                    Button("Tailor my resume for this role") { tailoring = true }
                        .sheet(isPresented: $tailoring) { TailorSheet(applicationID: application.id) }
                }
                Section("Move to") {
                    ForEach(Stage.allCases, id: \.self) { stage in
                        Button {
                            if stage == .interview && application.stage != .interview {
                                askingDate = true
                            } else {
                                if stage != application.stage { onMove(stage) }
                                dismiss()
                            }
                        } label: {
                            HStack {
                                Text(stage.name)
                                    .foregroundStyle(Theme.ink)
                                Spacer()
                                if stage == application.stage {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Theme.agent)
                                }
                            }
                        }
                    }
                }
                Section {
                    Button("Remove", role: .destructive) { confirmingRemove = true }
                        .confirmationDialog("Remove \(application.company) from your tracker?",
                                            isPresented: $confirmingRemove, titleVisibility: .visible) {
                            Button("Remove", role: .destructive) {
                                onRemove()
                                dismiss()
                            }
                        } message: {
                            Text("Its notes and dates go too. To keep it but stop tracking, move it to Closed instead.")
                        }
                }
            }
            .navigationTitle(application.company)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .navigationDestination(isPresented: $askingDate) {
                InterviewDateForm(company: application.company, current: application.interview) { date in
                    onInterview(date)
                    dismiss()
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var subtitle: String {
        guard let applied = application.applied else { return application.role }
        return "\(application.role) · applied \(applied.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))"
    }
}

struct AddRoleSheet: View {
    let onSave: (String, String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var company = ""
    @State private var role = ""

    private var canSave: Bool {
        !company.trimmingCharacters(in: .whitespaces).isEmpty && !role.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Company, e.g. Northwind", text: $company)
                    TextField("Role, e.g. Product Manager Intern", text: $role)
                } footer: {
                    Text("You choose where to apply. I help with the drafts.")
                }
            }
            .navigationTitle("Add a role")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(company.trimmingCharacters(in: .whitespaces), role.trimmingCharacters(in: .whitespaces))
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

#Preview {
    NavigationStack {
        JobsView()
    }
    .environment(CareerStore())
}
