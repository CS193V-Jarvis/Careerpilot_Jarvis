import SwiftUI

// Screens for role guides (RoleGuides.swift) and a tracked job's suggestions (RoleSuggestions.swift).

/// The guide for a kind of role, opened from a role chip in Profile.
struct RoleGuideView: View {
    let role: String
    @Environment(CareerStore.self) private var store

    var body: some View {
        let guide = RoleGuides.guide(for: role)
        List {
            Section {
                Text(guide.about)
                if guide.id == "general" {
                    Text("There’s no specific guide for “\(role)” yet, so these tips work for any role.")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
            } header: {
                Text(guide.name)
            }
            Section {
                ChipList(items: guide.skills.map { has($0) ? "✓ \($0)" : $0 }, tint: .agent)
            } header: {
                Text("Skills it asks for")
            } footer: {
                Text("✓ means it’s on your profile or resume already.")
            }
            Section {
                ForEach(guide.exampleLines, id: \.self) { Text($0) }
            } header: {
                Text("Example resume lines")
            } footer: {
                Text("Replace the [brackets] with what you really did. Never add numbers that aren’t true.")
            }
            Section("Questions you might get") {
                ForEach(guide.questions, id: \.self) { Text($0) }
            }
            Section("This week") {
                ForEach(guide.thisWeek, id: \.self) { item in
                    Button {
                        store.addTask(item)
                    } label: {
                        HStack {
                            Text(item).foregroundStyle(Theme.ink)
                            Spacer()
                            Image(systemName: store.topThree.contains { $0.title == item } ? "checkmark" : "plus.circle")
                                .foregroundStyle(Theme.agent)
                        }
                    }
                    .disabled(store.topThree.count >= CareerStore.topTaskLimit || store.topThree.contains { $0.title == item })
                    .accessibilityHint("Adds it to today’s top 3 on Home")
                }
            }
        }
        .navigationTitle(role)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func has(_ skill: String) -> Bool {
        Tailoring.has(skill, in: store.skills.map(\.name).joined(separator: " ") + " " + store.bullets.map(\.text).joined(separator: " "))
    }
}

/// Suggestions for one tracked job.
struct RoleSuggestionsView: View {
    let applicationID: String
    @Environment(CareerStore.self) private var store
    @State private var tailoring = false

    var body: some View {
        if let s = store.suggestions(for: applicationID), let app = store.application(applicationID) {
            List {
                Section("Next step") {
                    Text(s.nextStep)
                    if app.stage == .saved || app.stage == .applied {
                        Button("Tailor my resume for \(app.company)") { tailoring = true }
                    }
                }
                if !s.skillsToLeadWith.isEmpty || !s.skillsToShow.isEmpty {
                    Section {
                        if !s.skillsToLeadWith.isEmpty {
                            Text("Lead with").font(.footnote).foregroundStyle(Theme.ink2)
                            ChipList(items: s.skillsToLeadWith, tint: .kept)
                        }
                        if !s.skillsToShow.isEmpty {
                            Text("Not on your profile or resume yet").font(.footnote).foregroundStyle(Theme.ink2)
                            ChipList(items: s.skillsToShow)
                        }
                    } header: {
                        Text(app.jobText == nil ? "Skills for \(s.guide.name.lowercased())" : "Skills from the job post")
                    } footer: {
                        Text("Add one only if you really have it. If not, it’s something to learn or ask about.")
                    }
                }
                if !s.linesToStrengthen.isEmpty {
                    Section {
                        ForEach(s.linesToStrengthen, id: \.self) { id in
                            if let line = store.bullets.first(where: { $0.id == id }) { Text(line.text) }
                        }
                    } header: {
                        Text("Resume lines to strengthen")
                    } footer: {
                        Text("Add what changed, with a number if you have one. Edit them on the Resume page in Profile.")
                    }
                }
                Section("Practice questions for this kind of role") {
                    ForEach(s.questions, id: \.self) { Text($0) }
                }
                if !s.stories.isEmpty {
                    Section("Stories to use") {
                        ForEach(s.stories, id: \.self) { id in
                            if let story = store.stories.first(where: { $0.id == id }) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(story.title)
                                    Text("Practiced \(story.practiced) time\(story.practiced == 1 ? "" : "s")")
                                        .font(.caption).foregroundStyle(Theme.ink2)
                                }
                            }
                        }
                    }
                }
                Section("People") {
                    ForEach(s.people, id: \.self) { id in
                        if let c = store.contact(id) {
                            NavigationLink(c.name) { ContactForm(contactID: id) }
                        }
                    }
                    if let tip = s.peopleTip {
                        Text(tip).foregroundStyle(Theme.ink2)
                        Button("Add someone") {
                            let id = store.addContact(name: "New contact", company: app.company)
                            store.updateContact(id) { $0.applicationID = app.id }
                        }
                    }
                }
                Section {
                    NavigationLink("Guide: \(s.guide.name)") { RoleGuideView(role: app.role) }
                } footer: {
                    Text("Worked out on your phone from your profile, resume and this job. Nothing is sent anywhere.")
                }
            }
            .navigationTitle("Suggested for \(app.company)")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $tailoring) { TailorSheet(applicationID: applicationID) }
        } else {
            ContentUnavailableView("This role was removed", systemImage: "briefcase")
        }
    }
}
