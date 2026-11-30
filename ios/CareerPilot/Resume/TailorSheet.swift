import SwiftUI

// Tailor the master resume for one job: add the job post (paste it, or fetch it from the saved
// posting), see its keywords, pick which master lines to use, and adjust the summary. Saved for that
// job and shareable as text. Works without AI; the cloud AI (if turned on) can suggest picks.

struct TailorSheet: View {
    let applicationID: String
    @Environment(CareerStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var pasting = ""
    @State private var editingPost = false
    @State private var fetching = false
    @State private var problem: String?
    @State private var chosen: [String] = []
    @State private var summary = ""
    @State private var started = false
    @State private var ai: AIState = .idle
    @State private var saved = false
    /// Lines reworded for this job only (line id → text).
    @State private var edits: [String: String] = [:]
    @State private var editingLine: String?
    /// The Writer's rewrites saved for this job (kept when you save).
    private var rewrites: [String: String] { store.tailored[applicationID]?.rewrites ?? [:] }

    private enum AIState: Equatable {
        case idle, working, failed(String)
        case done(reasons: [String: String], summary: String)
    }

    var body: some View {
        NavigationStack {
            if let app = store.application(applicationID) {
                form(app)
                    .navigationTitle("Tailor for \(app.company)")
                    .navigationBarTitleDisplayMode(.inline)
                    .sheet(item: Binding(get: { editingLine.map(TailorTarget.init) }, set: { editingLine = $0?.id })) { target in
                let master = store.bullets.first { $0.id == target.id }?.text ?? ""
                EditTextSheet(title: "Edit for this job", initialText: edits[target.id] ?? rewrites[target.id] ?? master,
                              footer: "Only for this job’s version. Keep it true: same facts, words that fit the post.") { text in
                    let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    edits[target.id] = t.isEmpty || t == master ? nil : t
                    if !chosen.contains(target.id) { chosen.append(target.id) }
                    saved = false
                }
            }
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                        ToolbarItem(placement: .confirmationAction) {
                            Button(saved ? "Saved" : "Save") { save(app) }
                                .disabled(chosen.isEmpty || saved)
                        }
                    }
                    .onAppear { start(app) }
                    .onChange(of: summary) { if summary != store.tailored[applicationID]?.summary { saved = false } }
                    .task {
                        // A crawled job without its post: fetch it, then pick lines for its keywords.
                        if await JobPostImporter.importIfNeeded(app.id, store: store), store.tailored[applicationID] == nil {
                            resetPicks()
                        }
                    }
            }
        }
    }

    @ViewBuilder
    private func form(_ app: JobApplication) -> some View {
        let keywords = store.keywords(for: app)
        Form {
            if saved, let text = store.tailoredPlainText(applicationID) {
                Section {
                    Label("Saved for \(app.company)", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(Theme.agent)
                    ShareDocumentMenu(text: text, title: "Resume - \(store.name) - \(app.company)", isResume: true) {
                        Label("Share as Word, PDF or text", systemImage: "square.and.arrow.up")
                    }
                } footer: {
                    Text("It’s on the Resume page under this job too. Paste it into a document or the application form.")
                }
            }
            postSection(app)
            if !keywords.isEmpty { keywordSection(keywords) }
            linesSection(keywords)
            summarySection
            aiSection(app)
        }
    }

    // MARK: Job post

    @ViewBuilder
    private func postSection(_ app: JobApplication) -> some View {
        Section {
            if let text = app.jobText, !editingPost {
                Text(text.prefix(280) + (text.count > 280 ? "…" : ""))
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Button("Change the job post") {
                    pasting = text
                    editingPost = true
                }
            } else {
                TextEditor(text: $pasting)
                    .frame(minHeight: 140)
                    .overlay(alignment: .topLeading) {
                        if pasting.isEmpty {
                            Text("Paste the job description here")
                                .foregroundStyle(Theme.ink2)
                                .padding(.top, 8).padding(.leading, 5)
                                .allowsHitTesting(false)
                        }
                    }
                Button("Use this job post") {
                    store.setJobText(applicationID, pasting)
                    editingPost = false
                    resetPicks()
                }
                .disabled(pasting.trimmingCharacters(in: .whitespacesAndNewlines).count < 50)
                if let url = app.postingURL {
                    Button {
                        Task { await fetch(url) }
                    } label: {
                        if fetching { ProgressView() } else { Label("Get it from the saved posting", systemImage: "arrow.down.doc") }
                    }
                    .disabled(fetching)
                }
            }
            if let problem {
                Label(problem, systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(Theme.awake)
            }
        } header: {
            Text("Job post")
        } footer: {
            if app.jobText == nil && store.keywords(for: app).isEmpty {
                Text("Keywords come only from words in the post, so nothing is made up. It stays on this phone unless you ask the cloud AI.")
            }
        }
    }

    // MARK: Keywords

    private func keywordSection(_ keywords: [String]) -> some View {
        let lines = store.bullets.filter { chosen.contains($0.id) }.map(\.text).joined(separator: " ") + " " + summary
        let shown = keywords.filter { Tailoring.has($0, in: lines) }
        let missing = keywords.filter { !Tailoring.has($0, in: lines) }
        return Section {
            Text("\(shown.count) of \(keywords.count) keywords in this version")
                .fontWeight(.semibold)
            ProgressView(value: Double(shown.count), total: Double(max(keywords.count, 1)))
                .tint(Theme.agent)
            if !shown.isEmpty { ChipList(items: shown, tint: .kept) }
            if !missing.isEmpty {
                Text("Not in this version yet").font(.footnote).foregroundStyle(Theme.ink2)
                ChipList(items: missing)
            }
        } header: {
            Text("Keywords")
        } footer: {
            Text("Add a missing one only where it’s true. Never list a skill you don’t have.")
        }
    }

    // MARK: Lines

    private func linesSection(_ keywords: [String]) -> some View {
        let reasons: [String: String] = if case .done(let r, _) = ai { r } else { [:] }
        return Section {
            if store.bullets.isEmpty {
                Text("Your master resume has no lines yet. Add them on the Resume page first.")
                    .foregroundStyle(Theme.ink2)
            }
            ForEach(Tailoring.rank(store.bullets, by: keywords), id: \.line.id) { item in
                Button {
                    toggle(item.line.id)
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: chosen.contains(item.line.id) ? "checkmark.square.fill" : "square")
                            .foregroundStyle(chosen.contains(item.line.id) ? Theme.agent : Theme.ink2)
                            .font(.title3)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(edits[item.line.id] ?? rewrites[item.line.id] ?? item.line.text).foregroundStyle(Theme.ink)
                            if edits[item.line.id] != nil {
                                Text("Reworded for this job").font(.caption).foregroundStyle(Theme.agent)
                            } else if rewrites[item.line.id] != nil {
                                Text("The Writer’s wording for this job").font(.caption).foregroundStyle(Theme.agent)
                            }
                            Text(item.hits.isEmpty ? item.line.section : "\(item.line.section) · shows \(item.hits.joined(separator: ", "))")
                                .font(.caption)
                                .foregroundStyle(Theme.ink2)
                            if let why = reasons[item.line.id] {
                                Label(why, systemImage: "sparkles")
                                    .font(.caption)
                                    .foregroundStyle(Theme.agent)
                            }
                        }
                        .multilineTextAlignment(.leading)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen.contains(item.line.id) ? .isSelected : [])
                .contextMenu {
                    Button("Edit for this job", systemImage: "pencil") { editingLine = item.line.id }
                    if edits[item.line.id] != nil {
                        Button("Use the master wording", systemImage: "arrow.uturn.backward") {
                            edits[item.line.id] = nil
                            saved = false
                        }
                    }
                }
                .swipeActions(edge: .trailing) {
                    Button("Edit") { editingLine = item.line.id }.tint(Theme.agent)
                }
            }
        } header: {
            Text("Lines to use (\(chosen.count))")
        } footer: {
            Text("Lines that show the post’s keywords come first. Swipe left or press and hold a line to reword it for this job only; your master resume stays the same.")
        }
    }

    private var summarySection: some View {
        Section {
            TextField("Summary for this job", text: $summary, axis: .vertical)
                .lineLimit(2...6)
        } header: {
            Text("Summary")
        } footer: {
            Text("Starts from your master summary. Change it for this job, using only what’s true.")
        }
    }

    // MARK: Cloud AI

    @ViewBuilder
    private func aiSection(_ app: JobApplication) -> some View {
        if CloudAI.isOn, app.jobText != nil {
            Section {
                switch ai {
                case .idle, .failed:
                    Button {
                        Task { await askAI(app) }
                    } label: {
                        Label("Suggest picks with \(CloudAI.sourceName)", systemImage: "sparkles")
                    }
                    if case .failed(let message) = ai {
                        Text(message).font(.footnote).foregroundStyle(Theme.awake)
                    }
                case .working:
                    HStack { ProgressView(); Text("Reading the post and your lines…").foregroundStyle(Theme.ink2) }
                case .done(_, let suggested):
                    Text("Suggested lines are marked ✨ above.")
                    if !suggested.isEmpty && suggested != summary {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Suggested summary").font(.footnote.weight(.semibold)).foregroundStyle(Theme.ink2)
                            Text(suggested)
                            Button("Use this summary") { summary = suggested }
                        }
                    }
                }
            } footer: {
                Text("Sends the post and your resume lines, without your name. Check every suggestion is true before you use it.")
            }
        }
    }

    // MARK: Actions

    private func start(_ app: JobApplication) {
        guard !started else { return }
        started = true
        if let existing = store.tailored[applicationID] {
            chosen = existing.lineIDs
            summary = existing.summary
            edits = existing.edits ?? [:]
            saved = true
        } else {
            resetPicks()
        }
    }

    private func resetPicks() {
        guard let app = store.application(applicationID) else { return }
        let draft = Tailoring.draft(lines: store.bullets, summary: store.cvSummary, keywords: store.keywords(for: app))
        chosen = draft.lineIDs
        if summary.isEmpty { summary = draft.summary }
        saved = false
        ai = .idle
    }

    private func toggle(_ id: String) {
        if let i = chosen.firstIndex(of: id) { chosen.remove(at: i) } else { chosen.append(id) }
        saved = false
    }

    private func save(_ app: JobApplication) {
        // Keep the master resume's ranking order for the chosen lines.
        let order = Tailoring.rank(store.bullets, by: store.keywords(for: app)).map(\.line.id)
        let ids = order.filter { chosen.contains($0) }
        store.saveTailored(applicationID, TailoredResume(lineIDs: ids, summary: summary,
                                                         keywords: store.keywords(for: app), updated: Demo.today,
                                                         edits: edits, rewrites: store.tailored[applicationID]?.rewrites))
        saved = true
    }

    private func fetch(_ url: URL) async {
        fetching = true
        problem = nil
        do {
            pasting = try await PostingText.fetch(url)
            store.setJobText(applicationID, pasting)
            editingPost = false
            resetPicks()
        } catch {
            problem = error.localizedDescription
        }
        fetching = false
    }

    private func askAI(_ app: JobApplication) async {
        guard let job = app.jobText else { return }
        ai = .working
        let lines = store.bullets
        do {
            let answer = try await CloudAI.tailor(job: job, summary: store.cvSummary,
                                                  lines: lines.map { .init(section: $0.section, text: $0.text) })
            var reasons: [String: String] = [:]
            for pick in answer.lines where pick.number >= 1 && pick.number <= lines.count {
                let id = lines[pick.number - 1].id
                reasons[id] = pick.reason
                if !chosen.contains(id) { chosen.append(id) }
            }
            saved = false
            ai = .done(reasons: reasons, summary: answer.summary)
        } catch {
            ai = .failed(error.localizedDescription)
        }
    }
}
