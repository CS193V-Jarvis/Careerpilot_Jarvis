import SwiftUI

// The Resume & Cover Letters page, rebuilt from the website's renderResume():
// a resume summary, every line grouped by section (weak ones can be made stronger),
// tailoring to a job post, and a cover letter for each open application.

/// Which pop-up sheet the Resume page has open.
enum ResumeSheet: Identifiable {
    case strengthen(bulletID: String)
    case coverLetter(applicationID: String)
    case addLine

    var id: String {
        switch self {
        case .strengthen(let id): return "strengthen-\(id)"
        case .coverLetter(let id): return "cover-\(id)"
        case .addLine: return "add-line"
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
                ForEach(store.resumeSections, id: \.self) { section in
                    SectionTitle(section)
                    sectionCard(section)
                }
                HStack {
                    Button("Add a resume line") { sheet = .addLine }
                        .buttonStyle(ChipStyle())
                    if !store.bullets.isEmpty {
                        Text("Press and hold a line to remove it.")
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                }
                if store.tailorApplication != nil {
                    SectionTitle("Tailor for a role")
                    tailorCard
                }
                SectionTitle("Cover letters")
                coverLettersCard
            }
            .padding(16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Resume")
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
            let keywords = CareerStore.jobKeywords[app.id] ?? []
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
                        Text(app.stage == .saved ? "Not written yet" : "Sent with the application")
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                    Spacer()
                    if app.stage == .saved {
                        Button("Draft it") { sheet = .coverLetter(applicationID: app.id) }
                            .buttonStyle(ChipStyle())
                    } else {
                        Text("Sent")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.kept)
                    }
                }
            }
            Text("I write the first draft from your profile and resume. You edit and send it.")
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
                           initialText: store.coverLetterDraft(for: app),
                           confirmTitle: "I sent it, mark as applied") {
                    store.markApplied(applicationID)
                    toast = "\(app.company) moved to Applied."
                }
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
