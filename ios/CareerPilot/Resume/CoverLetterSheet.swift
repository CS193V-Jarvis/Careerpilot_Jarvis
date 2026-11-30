import SwiftUI

// Home → + → "Draft a cover letter": first pick the role (a saved one, or a new job, which is added
// to the tracker as Saved), then the cover letter screen opens for it (CoverLetterSheet, in
// Jobs/JobReadView.swift: the Writer's draft or the template, the job post, checks, Copy).

struct CoverLetterStart: View {
    @Environment(CareerStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var applicationID: String?
    @State private var newCompany = ""
    @State private var newRole = ""

    var body: some View {
        if let applicationID {
            CoverLetterSheet(applicationID: applicationID) { store.markApplied(applicationID) }
        } else {
            NavigationStack {
                Form {
                    if !store.activeApplications.isEmpty {
                        Section("A role you saved") {
                            ForEach(store.activeApplications) { app in
                                Button {
                                    applicationID = app.id
                                } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(app.company).foregroundStyle(Theme.ink)
                                        Text(app.role + (store.coverLetters[app.id] == nil ? "" : " · draft saved"))
                                            .font(.footnote).foregroundStyle(Theme.ink2)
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
                        Text("It’s added to your Jobs tracker as Saved. Next, paste its job post so the letter matches it.")
                    }
                }
                .navigationTitle("Cover letter")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            }
        }
    }
}
