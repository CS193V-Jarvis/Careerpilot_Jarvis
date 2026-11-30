import SwiftUI
import UIKit

// Jobs → a job → "What they're looking for": the Job Reader's read of the post (JobReader.swift), with
// ✓ on what your resume already shows, then the Writer (Writer.swift): rewrites of your best-fitting
// resume lines for this job, and the cover letter.

struct JobReadView: View {
    let applicationID: String
    @Environment(CareerStore.self) private var store
    @State private var reading = false
    @State private var fetching = false
    @State private var rewriting = false
    @State private var rewrites: [LineRewrite] = []
    @State private var problem: String?
    @State private var writingLetter = false

    var body: some View {
        if let app = store.application(applicationID) {
            List {
                if let read = store.jobRead(for: applicationID) {
                    readSections(read)
                    writerSection(app)
                } else {
                    noPost(app)
                }
                if let problem {
                    Section { Label(problem, systemImage: "exclamationmark.circle").foregroundStyle(Theme.error) }
                }
            }
            .navigationTitle("What \(app.company) wants")
            .navigationBarTitleDisplayMode(.inline)
            .task { await JobPostImporter.importIfNeeded(applicationID, store: store) }
            .sheet(isPresented: $writingLetter) { CoverLetterSheet(applicationID: applicationID) }
        } else {
            ContentUnavailableView("This role was removed", systemImage: "briefcase")
        }
    }

    // MARK: The Job Reader

    @ViewBuilder
    private func readSections(_ read: JobRead) -> some View {
        Section {
            if !read.lookingFor.isEmpty { Text(read.lookingFor) }
            HStack(spacing: 6) {
                if !read.level.isEmpty { Tag(text: read.level, color: Theme.agent) }
                ForEach(read.values, id: \.self) { Tag(text: $0, color: Theme.ink2) }
            }
            if JobAgents.aiAvailable {
                Button {
                    Task { await readWithAI() }
                } label: {
                    if reading { HStack { ProgressView(); Text("Reading the post…") } }
                    else { Label(read.source == "Built in" ? "Read it more closely with AI" : "Read it again", systemImage: "sparkles") }
                }
                .disabled(reading)
            }
        } header: {
            Text("What they’re looking for")
        } footer: {
            Text(read.source == "Built in"
                 ? "Read from the post’s own sections on this iPhone."
                 : "Read by \(read.source) from the post only (nothing about you), then checked against the post.")
        }
        listSection("Must-haves", read.mustHave, mark: true)
        listSection("Nice to have", read.niceToHave, mark: true)
        listSection("What you’d do", read.responsibilities, mark: false)
        if !read.keywords.isEmpty {
            let split = store.split(read.keywords)
            Section {
                if !split.have.isEmpty {
                    Text("On your resume").font(.footnote).foregroundStyle(Theme.ink2)
                    ChipList(items: split.have.map { "✓ \($0)" }, tint: .kept)
                }
                if !split.missing.isEmpty {
                    Text("Not on your resume yet").font(.footnote).foregroundStyle(Theme.ink2)
                    ChipList(items: split.missing)
                }
            } header: {
                Text("Keywords to use")
            } footer: {
                Text("Use the post’s exact words where they’re true for you. Add a missing one only if you really have it.")
            }
        }
    }

    @ViewBuilder
    private func listSection(_ title: String, _ items: [String], mark: Bool) -> some View {
        if !items.isEmpty {
            let have = mark ? Set(store.split(items).have) : []
            Section(title) {
                ForEach(items, id: \.self) { item in
                    Label {
                        Text(item)
                    } icon: {
                        Image(systemName: have.contains(item) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(have.contains(item) ? Theme.kept : Theme.ink2)
                    }
                    .accessibilityValue(have.contains(item) ? "On your resume" : "")
                }
            }
        }
    }

    // MARK: The Writer

    @ViewBuilder
    private func writerSection(_ app: JobApplication) -> some View {
        Section {
            Button { writingLetter = true } label: { Label("Draft a cover letter", systemImage: "envelope.open") }
            if JobAgents.aiAvailable && !store.bullets.isEmpty {
                Button {
                    Task { await rewrite() }
                } label: {
                    if rewriting { HStack { ProgressView(); Text("Rewriting your lines…") } }
                    else { Label("Rewrite my resume lines for this job", systemImage: "wand.and.stars") }
                }
                .disabled(rewriting)
            }
            ForEach(rewrites) { r in
                VStack(alignment: .leading, spacing: 6) {
                    Text(r.text)
                    Text("Was: \(r.original)").font(.caption).foregroundStyle(Theme.ink2)
                    if !r.uses.isEmpty {
                        Text("Uses: \(r.uses.joined(separator: ", "))").font(.caption).foregroundStyle(Theme.agent)
                    }
                    HStack {
                        Button("Use for \(app.company)") {
                            store.useRewrite(applicationID, lineID: r.lineID, text: r.text)
                            rewrites.removeAll { $0.lineID == r.lineID }
                        }
                        .buttonStyle(.borderedProminent)
                        Button("Skip") { rewrites.removeAll { $0.lineID == r.lineID } }
                            .buttonStyle(.bordered)
                    }
                    .font(.footnote)
                }
                .padding(.vertical, 4)
            }
        } header: {
            Text("The Writer")
        } footer: {
            Text("Uses only what’s on your master resume. Rewrites keep your numbers and go into this job’s tailored resume; your master resume doesn’t change.")
        }
    }

    @ViewBuilder
    private func noPost(_ app: JobApplication) -> some View {
        Section {
            if fetching || app.postingURL != nil && app.jobText == nil {
                HStack { ProgressView(); Text("Getting the job post…") }
            }
            Text("Add \(app.company)’s job post to see what they’re looking for. Paste it on Jobs → the job → Tailor my resume.")
                .foregroundStyle(Theme.ink2)
        }
    }

    // MARK: Actions

    private func readWithAI() async {
        reading = true; problem = nil
        defer { reading = false }
        do {
            store.jobReads[applicationID] = try await JobAgents.read(applicationID, store: store)
        } catch {
            problem = "Couldn’t read it with AI right now (\(error.localizedDescription)). The read above still comes from the post."
        }
    }

    private func rewrite() async {
        rewriting = true; problem = nil
        defer { rewriting = false }
        do {
            rewrites = try await JobAgents.rewrites(applicationID, store: store)
            if rewrites.isEmpty { problem = "No rewrites passed the checks this time (they can’t add numbers or skills you don’t have)." }
        } catch {
            problem = "Couldn’t rewrite lines right now. \(error.localizedDescription)"
        }
    }
}

/// The cover letter for one job: the Writer's draft (or the template), editable, with what to check
/// before sending.
struct CoverLetterSheet: View {
    let applicationID: String
    /// Shown as the last button (e.g. "Copy, then mark as applied"); nil hides it.
    var onSent: (() -> Void)? = nil
    @Environment(CareerStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var checks: [String] = []
    @State private var source = "Template"
    @State private var writing = false
    @State private var problem: String?
    @State private var started = false
    @State private var pasting = ""

    var body: some View {
        NavigationStack {
            if let app = store.application(applicationID) {
                Form {
                    // No post yet (a job added by hand, or one that couldn't be fetched): paste it here,
                    // so the letter can match it. The template then starts over from the post.
                    if app.jobText == nil {
                        Section {
                            TextEditor(text: $pasting)
                                .frame(minHeight: 100)
                                .overlay(alignment: .topLeading) {
                                    if pasting.isEmpty {
                                        Text("Paste the job description here").foregroundStyle(Theme.ink2)
                                            .padding(.top, 8).padding(.leading, 5).allowsHitTesting(false)
                                    }
                                }
                            Button("Use this job post") {
                                let untouched = source == "Template"
                                store.setJobText(applicationID, pasting)
                                if untouched, let draft = store.coverLetter(for: applicationID) {
                                    text = draft.text; checks = draft.checks; source = draft.source
                                }
                            }
                            .disabled(pasting.trimmingCharacters(in: .whitespacesAndNewlines).count < 50)
                        } header: {
                            Text("Job post")
                        } footer: {
                            Text("With the post, the letter names what \(app.company) is looking for, and the Writer can draft from it.")
                        }
                    }
                    Section {
                        TextEditor(text: $text)
                            .frame(minHeight: 280)
                            .onChange(of: text) { _, v in if v.count > Writer.maxLetter { text = String(v.prefix(Writer.maxLetter)) } }
                    } footer: {
                        Text(source == "Template" ? "A starting point from your resume and the post. Edit it in your own words."
                                                  : "Drafted by \(source) from your master resume and what \(app.company) is looking for, then checked.")
                    }
                    if !checks.isEmpty {
                        Section("Check before sending") {
                            ForEach(checks, id: \.self) { Label($0, systemImage: "exclamationmark.triangle").font(.footnote) }
                        }
                    }
                    Section {
                        if JobAgents.aiAvailable {
                            Button {
                                Task { await write() }
                            } label: {
                                if writing { HStack { ProgressView(); Text("Writing…") } }
                                else { Label(source == "Template" ? "Write it with the Writer" : "Write a new draft", systemImage: "sparkles") }
                            }
                            .disabled(writing)
                        }
                        ShareDocumentMenu(document: .letter(store.letterDoc(text)), title: "Cover letter - \(store.name) - \(app.company)") {
                            Label("Share as Word, PDF or text", systemImage: "square.and.arrow.up")
                        }
                        if let onSent {
                            Button("Copy, then mark as applied") {
                                UIPasteboard.general.string = text
                                save()
                                onSent()
                                dismiss()
                            }
                        }
                    } footer: {
                        Text(CloudAI.isOn ? "The Writer gets your resume lines, skills and education, never your name." : "Written on this iPhone.")
                    }
                    if let problem {
                        Section { Label(problem, systemImage: "exclamationmark.circle").foregroundStyle(Theme.error) }
                    }
                }
                .navigationTitle("Cover letter: \(app.company)")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("Save") { save(); dismiss() } }
                }
                .onAppear {
                    guard !started, let draft = store.coverLetter(for: applicationID) else { return }
                    started = true
                    text = draft.text; checks = draft.checks; source = draft.source
                }
                .task { await JobPostImporter.importIfNeeded(applicationID, store: store) }
            }
        }
    }

    private func save() {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        store.coverLetters[applicationID] = CoverLetterDraft(text: text, made: Demo.today, source: source, checks: checks)
    }

    private func write() async {
        writing = true; problem = nil
        defer { writing = false }
        do {
            let draft = try await JobAgents.coverLetter(applicationID, store: store)
            text = draft.text; checks = draft.checks; source = draft.source
        } catch {
            problem = "Couldn’t write a draft right now. \(error.localizedDescription) Your letter is still here."
        }
    }
}
