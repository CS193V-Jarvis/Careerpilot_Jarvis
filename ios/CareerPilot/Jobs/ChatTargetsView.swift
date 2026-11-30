import SwiftUI

// Jobs → a job → "Find someone for a coffee chat": who to look for at that company, with one-tap
// searches that open in your browser (ChatTargets.swift), the people you already know there, and a
// quick way to add someone you found. Nothing about anyone is looked up or kept until you add them.

struct ChatTargetsView: View {
    let applicationID: String
    @Environment(CareerStore.self) private var store
    @State private var newName = ""
    @State private var newRole = ""
    @State private var added: String?

    var body: some View {
        if let app = store.application(applicationID) {
            let school = store.education.school
            let targets = ChatTargets.targets(role: app.role, company: app.company, school: school)
            let directory = ChatTargets.alumniDirectory(for: school)
            List {
                let known = store.knownPeople(for: applicationID)
                if !known.isEmpty {
                    Section {
                        ForEach(known) { c in
                            NavigationLink { ContactForm(contactID: c.id) } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(c.name)
                                    Text([c.role, c.chats.isEmpty ? "No chat yet" : "Chatted \(c.chats.count)×"].filter { !$0.isEmpty }.joined(separator: " · "))
                                        .font(.caption).foregroundStyle(Theme.ink2)
                                }
                            }
                        }
                    } header: {
                        Text("People you know at \(app.company)")
                    } footer: {
                        Text("Start here: a warm intro beats a cold message.")
                    }
                }
                let sameRole = store.peopleInSameRole(for: applicationID)
                if !sameRole.isEmpty {
                    Section {
                        ForEach(sameRole) { c in
                            NavigationLink { ContactForm(contactID: c.id) } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(c.name)
                                    Text([c.role, c.company].filter { !$0.isEmpty }.joined(separator: " · ")).font(.caption).foregroundStyle(Theme.ink2)
                                }
                            }
                        }
                    } header: {
                        Text("People you know in this kind of role")
                    } footer: {
                        Text("At other companies, but they can tell you what the job is like or give you a practice interview.")
                    }
                }
                ForEach(targets) { target in
                    Section {
                        Text(target.why).foregroundStyle(Theme.ink2)
                        let searches = ChatTargets.searches(for: target, company: app.company, schoolDirectory: directory)
                        HStack(spacing: 8) {
                            ForEach(searches) { search in
                                Link(destination: search.url) {
                                    Label(search.name, systemImage: "magnifyingglass")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(minHeight: 36)
                                }
                                .buttonStyle(.bordered)
                                .accessibilityHint("Opens a search in your browser")
                            }
                        }
                    } header: {
                        Text(target.who)
                    }
                }
                if school.isEmpty {
                    Section {
                        Text("Add your school in Profile → Education to search for alumni first: they’re the most likely to say yes.")
                            .foregroundStyle(Theme.ink2)
                    }
                }
                Section {
                    TextField("Their name", text: $newName)
                        .textContentType(.name)
                    TextField("Their role (optional)", text: $newRole)
                    Button("Add to my coffee chats") {
                        if store.addPerson(String(newName.prefix(60)), role: String(newRole.prefix(60)), for: applicationID) != nil {
                            added = newName.trimmingCharacters(in: .whitespaces)
                            newName = ""; newRole = ""
                        }
                    }
                    .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                    if let added {
                        Label("\(added) added. Draft a request from their page in Coffee chats.", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(Theme.kept)
                    }
                } header: {
                    Text("Found someone?")
                } footer: {
                    Text("Searches open in your browser and you choose who to contact. Career Pilot doesn’t look anyone up or keep anything about people until you add them here.")
                }
            }
            .navigationTitle("Coffee chats at \(app.company)")
            .navigationBarTitleDisplayMode(.inline)
        } else {
            ContentUnavailableView("This role was removed", systemImage: "briefcase")
        }
    }
}
