import SwiftUI

// The one cover letter screen, opened from Home (+ → Draft a cover letter, or Needs your
// attention), Jobs and Profile → Resume → Draft documents. Everything in one place:
// 1. the role (a saved one, or a new job: company and role, added to the tracker as Saved);
// 2. the job post: paste it, or get it from the saved posting. Once it's added, the first draft
//    is rewritten to match it, unless you've already edited the letter;
// 3. the letter: edit it (every edit is saved), "Write it from the job post with AI", Copy.

struct CoverLetterSheet: View {
    /// The role to write for, or nil to pick one first (from Home).
    @State var applicationID: String?
    @Environment(CareerStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var newCompany = ""
    @State private var newRole = ""
    @State private var pasting = ""
    @State private var editingPost = false
    @State private var fetching = false
    @State private var problem: String?
    @State private var text = ""
    @State private var loaded = false
    @State private var writing = false
    @State private var beforeAI: String?
    @State private var copied = false

    var body: some View {
        NavigationStack {
            Group {
                if let id = applicationID, let app = store.application(id) {
                    editor(app)
                } else {
                    picker
                }
            }
            .navigationTitle("Cover letter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
    }

    // MARK: 1. Which role

    private var picker: some View {
        Form {
            if !store.activeApplications.isEmpty {
                Section("A role you saved") {
                    ForEach(store.activeApplications) { app in
                        Button {
                            applicationID = app.id
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(app.company).foregroundStyle(Theme.ink)
                                Text(app.role + (app.coverLetter == nil ? "" : " · draft saved")).font(.footnote).foregroundStyle(Theme.ink2)
                            }
                        }
                    }
                }
            }
            Section {
                TextField("Company", text: $newCompany)
                TextField("Role, like Product Manager Intern", text: $newRole)
                Button("Next") {
                    store.addApplication(company: newCompany.trimmingCharacters(in: .whitespaces),
                                         role: newRole.trimmingCharacters(in: .whitespaces))
                    applicationID = store.applications.last?.id
                }
                .disabled(newCompany.trimmingCharacters(in: .whitespaces).isEmpty || newRole.trimmingCharacters(in: .whitespaces).isEmpty)
            } header: {
                Text("Or a new job")
            } footer: {
                Text("It’s added to your Jobs tracker as Saved.")
            }
        }
    }

    // MARK: 2 and 3. The job post and the letter

    private func editor(_ app: JobApplication) -> some View {
        Form {
            Section {
                Text("\(app.company) · \(app.role)").fontWeight(.semibold)
            }
            postSection(app)
            aiSection(app)
            Section {
                TextEditor(text: $text)
                    .frame(minHeight: 280)
                    .onChange(of: text) { _, new in if loaded { store.saveCoverLetter(app.id, new) } }
            } header: {
                Text("Your letter")
            } footer: {
                Text("Your edits are saved. Career Pilot doesn’t send email: copy it into the application or your email.")
            }
            Section {
                if app.stage == .saved {
                    Button("Copy, then mark as applied") {
                        UIPasteboard.general.string = text
                        store.markApplied(app.id)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
                Button("Copy") { UIPasteboard.general.string = text; copied = true }
                Button("Start over from the template") { text = store.coverLetterDraft(for: app) }
                    .disabled(text == store.coverLetterDraft(for: app))
            } footer: {
                if copied { Label("Copied.", systemImage: "checkmark.circle").foregroundStyle(Theme.kept) }
            }
        }
        .onAppear {
            guard !loaded else { return }
            text = store.coverLetterText(for: app)
            loaded = true
        }
    }

    @ViewBuilder
    private func postSection(_ app: JobApplication) -> some View {
        Section {
            if let post = app.jobText, !editingPost {
                Text(post.prefix(240) + (post.count > 240 ? "…" : ""))
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Button("Change the job post") { pasting = post; editingPost = true }
            } else {
                TextEditor(text: $pasting)
                    .frame(minHeight: 110)
                    .overlay(alignment: .topLeading) {
                        if pasting.isEmpty {
                            Text("Paste the job description here")
                                .foregroundStyle(Theme.ink2).padding(.top, 8).padding(.leading, 5).allowsHitTesting(false)
                        }
                    }
                Button("Use this job post") { usePost(app, pasting) }
                    .disabled(pasting.trimmingCharacters(in: .whitespacesAndNewlines).count < 50)
                if let url = app.postingURL {
                    Button {
                        Task {
                            fetching = true
                            problem = nil
                            defer { fetching = false }
                            do { usePost(app, try await PostingText.fetch(url)) } catch { problem = error.localizedDescription }
                        }
                    } label: {
                        if fetching { ProgressView() } else { Label("Get it from the saved posting", systemImage: "arrow.down.doc") }
                    }
                    .disabled(fetching)
                }
            }
            if let problem {
                Label(problem, systemImage: "exclamationmark.triangle").font(.footnote).foregroundStyle(Theme.awake)
            }
        } header: {
            Text("Job post")
        } footer: {
            if app.jobText == nil {
                Text("With the post, the letter names what the job asks for and your resume lines that show it.")
            }
        }
    }

    @ViewBuilder
    private func aiSection(_ app: JobApplication) -> some View {
        let reason = CoverLetterAI.unavailableReason(for: app)
        Section {
            if let reason, app.jobText != nil {
                Label(reason, systemImage: "info.circle").font(.footnote).foregroundStyle(Theme.ink2)
            } else if reason == nil {
                Button {
                    Task {
                        writing = true
                        problem = nil
                        defer { writing = false }
                        do {
                            let letter = try await CoverLetterAI.write(for: app, store: store)
                            beforeAI = text
                            text = letter
                        } catch {
                            problem = "Couldn’t write it right now. Your letter is unchanged."
                        }
                    }
                } label: {
                    if writing { HStack { ProgressView(); Text("Writing from the job post…") } }
                    else { Label("Write it from the job post with AI", systemImage: "wand.and.stars") }
                }
                .disabled(writing)
                if let before = beforeAI {
                    Button("Undo the AI version") { text = before; beforeAI = nil }
                }
            }
        } footer: {
            if reason == nil {
                Text("Uses the job post and your own resume lines and stories. Check every line is true, and fill in any [brackets].")
            }
        }
    }

    /// Saves the post, and rewrites the first draft to match it unless the letter was already edited.
    private func usePost(_ app: JobApplication, _ post: String) {
        let untouched = text == store.coverLetterDraft(for: app) || text.isEmpty
        store.setJobText(app.id, post)
        editingPost = false
        if untouched, let updated = store.application(app.id) {
            text = store.coverLetterDraft(for: updated)
        }
    }
}

/// Lets a cover letter sheet be presented for an application id.
struct CoverLetterTarget: Identifiable { let id: String }
