import SwiftUI

// The Job Tracker page, rebuilt from the website's renderJobs():
// this week's progress, real open roles for your interests (JobPostings.swift), your applications
// by stage, adding roles, and popular roles to explore.

/// Which pop-up sheet the Job Tracker has open.
enum JobsSheet: Identifiable {
    case stage(applicationID: String)
    case coverLetter(applicationID: String)
    case followUp(applicationID: String)
    case brief(applicationID: String)
    case addRole
    case editInterests

    var id: String {
        switch self {
        case .stage(let id): return "stage-\(id)"
        case .coverLetter(let id): return "cover-\(id)"
        case .followUp(let id): return "follow-\(id)"
        case .brief(let id): return "brief-\(id)"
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
    @State private var showingAllSuggestions = false
    @State private var openRoles: OpenRolesState = .loading

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                summaryCard
                OpenRolesSection(state: openRoles,
                                 onRetry: { Task { await loadOpenRoles(refresh: true) } },
                                 onEditInterests: { sheet = .editInterests },
                                 onSaved: { save($0) })
                SectionTitle("Your applications")
                    .padding(.top, 8)
                filterChips
                let list = store.jobs(in: filter)
                if list.isEmpty {
                    Text("Nothing here yet.")
                        .foregroundStyle(Theme.ink2)
                        .card()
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
                Text("Tap a role to move it to another stage. After \(Demo.followUpAfterDays) days with no reply, I draft a follow-up for you to approve.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                if !store.interests.isEmpty {
                    pickedForYou
                        .padding(.top, 8)
                }
            }
            .padding(16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Job Tracker")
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
                    if let link = app.postingURL {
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
                Button("Prep brief") { sheet = .brief(applicationID: app.id) }
                    .buttonStyle(ChipStyle())
            }
        }
        .card()
    }

    // MARK: Picked for you

    private var pickedForYou: some View {
        let all = store.roleSuggestions
        let list = showingAllSuggestions ? all : Array(all.prefix(6))
        return VStack(alignment: .leading, spacing: 12) {
            SectionTitle("More roles to explore")
            if all.isEmpty {
                Text("You’ve saved every role I had for your interests. Add more interests to see more.")
                    .foregroundStyle(Theme.ink2)
                    .card()
            } else {
                ForEach(list) { suggestion in
                    suggestionCard(suggestion)
                }
                if all.count > list.count || showingAllSuggestions {
                    Button(showingAllSuggestions ? "Show fewer" : "Show \(all.count - list.count) more") {
                        withAnimation { showingAllSuggestions.toggle() }
                    }
                    .font(.subheadline)
                }
                Text("Popular roles in your areas, with companies known for hiring them. These are ideas, not open postings.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
        }
    }

    private func suggestionCard(_ suggestion: RoleSuggestion) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(suggestion.sector.name, systemImage: suggestion.sector.symbol)
                .font(.caption.bold())
                .foregroundStyle(Theme.agent)
            Text(suggestion.role.title)
                .font(.headline)
            Text("Companies that hire for this: \(suggestion.role.companies.joined(separator: ", "))")
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
            Menu {
                Section("Save it at") {
                    ForEach(suggestion.role.companies, id: \.self) { company in
                        Button(company) { save(suggestion.role.title, at: company) }
                    }
                }
            } label: {
                Label("Save to tracker", systemImage: "plus")
            }
            .menuStyle(.button)
            .buttonStyle(ChipStyle())
            .padding(.top, 2)
        }
        .card()
    }

    private func save(_ posting: JobPosting) {
        withAnimation {
            store.save(posting)
            filter = nil
        }
        toast = "Saved \(posting.company) to your tracker."
    }

    private func save(_ role: String, at company: String) {
        withAnimation {
            store.addApplication(company: company, role: role)
            filter = nil
        }
        toast = "Saved \(role) at \(company)."
    }

    // MARK: Sheets

    @ViewBuilder
    private func sheetContent(_ sheet: JobsSheet) -> some View {
        switch sheet {
        case .stage(let applicationID):
            if let app = store.application(applicationID) {
                StageSheet(application: app) { stage in
                    toast = store.setStage(applicationID, to: stage)
                } onRemove: {
                    store.removeApplication(applicationID)
                    toast = "Removed."
                }
            }
        case .coverLetter(let applicationID):
            if let app = store.application(applicationID) {
                DraftSheet(title: "Cover letter: \(app.company)", initialText: store.coverLetterDraft(for: app),
                           confirmTitle: "I sent it, mark as applied") {
                    toast = store.setStage(applicationID, to: .applied)
                }
            }
        case .followUp(let applicationID):
            if let app = store.application(applicationID) {
                DraftSheet(title: "Follow up: \(app.company)", to: "\(app.company) recruiting",
                           initialText: store.followUpDraft(for: app), confirmTitle: "Approve and send") {
                    store.markFollowUpSent(applicationID)
                    toast = "Sent. \(store.followUpsThisWeek) of \(store.weeklyFollowUpTarget) follow-ups this week."
                }
            }
        case .brief(let applicationID):
            if let app = store.application(applicationID) {
                BriefSheet(application: app)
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

/// Tap a job to move it to another stage, or remove it.
struct StageSheet: View {
    let application: JobApplication
    let onMove: (Stage) -> Void
    let onRemove: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(subtitle)
                        .foregroundStyle(Theme.ink2)
                }
                Section("Move to") {
                    ForEach(Stage.allCases, id: \.self) { stage in
                        Button {
                            if stage != application.stage { onMove(stage) }
                            dismiss()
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
                    Button("Remove", role: .destructive) {
                        onRemove()
                        dismiss()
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
