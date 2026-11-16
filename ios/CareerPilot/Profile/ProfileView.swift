import SwiftUI

// The Career Profile page, rebuilt from the website's renderProfile():
// who you are, career goals, what you're looking for, skills, strengths
// and what you want from your next role.

struct ProfileView: View {
    @Environment(CareerStore.self) private var store
    @State private var editing = false
    @State private var addingSkill = false
    @State private var toast: String?
    @Environment(AuthModel.self) private var auth
    @State private var confirmingSignOut = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerCard

                SectionTitle("Career goals")
                goalsCard

                SectionTitle("What I’m looking for")
                lookingForCard

                SectionTitle("Skills")
                skillsCard

                SectionTitle("Strengths")
                bulletCard(store.strengths)

                SectionTitle("What I want from my next role")
                bulletCard(store.wants)

                agentNote

                SectionTitle("Account")
                accountCard
            }
            .padding(16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Career Profile")
        .sheet(isPresented: $editing) {
            EditProfileSheet { toast = "Profile saved." }
                .environment(store)
        }
        .sheet(isPresented: $addingSkill) {
            AddSkillSheet { name in
                store.addSkill(name)
                toast = "Added. Tap the dots to set your level."
            }
        }
        .toast($toast)
    }

    // MARK: Account

    private var accountCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let user = auth.user {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Signed in as")
                        .font(.caption.bold())
                        .foregroundStyle(Theme.ink2)
                    Text(user.email)
                }
            }
            Button("Sign out", role: .destructive) { confirmingSignOut = true }
                .confirmationDialog("Sign out of Career Pilot?", isPresented: $confirmingSignOut,
                                    titleVisibility: .visible) {
                    Button("Sign out", role: .destructive) {
                        Task { await auth.signOut() }
                    }
                } message: {
                    Text("Your data stays saved on this phone for when you sign back in.")
                }
        }
        .card()
    }

    // MARK: Header

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Text(String(store.name.prefix(1)))
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(Theme.agent, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.name)
                        .font(.title3.bold())
                    Text(store.headline)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Destination")
                    .font(.caption.bold())
                    .foregroundStyle(Theme.agent)
                Text(store.goalTitle)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.agentSoft, in: RoundedRectangle(cornerRadius: 12))
        }
        .card()
    }

    // MARK: Career goals

    private var goalsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(store.careerGoals) { goal in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(goal.title)
                            .fontWeight(.semibold)
                        Spacer()
                        Text(goal.inProgress ? "\(Int((goal.progress * 100).rounded()))%" : "Done ✓")
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink2)
                            .monospacedDigit()
                    }
                    ProgressView(value: goal.progress)
                        .tint(goal.inProgress ? Theme.agent : Theme.kept)
                    Text(goal.note)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
            }
        }
        .card()
    }

    // MARK: What I'm looking for

    private var lookingForCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            label("Roles")
            ChipList(items: store.roles, tint: .agent)
            label("Industries").padding(.top, 6)
            ChipList(items: store.industries)
            label("Locations").padding(.top, 6)
            ChipList(items: store.locations)
            label("Start").padding(.top, 6)
            Text(store.startDate)
            Button("Edit") { editing = true }
                .buttonStyle(.bordered)
                .padding(.top, 8)
        }
        .card()
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(Theme.ink2)
    }

    // MARK: Skills

    private var skillsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(store.skills) { skill in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(skill.name)
                        Text(skill.levelName)
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                    Spacer()
                    Button {
                        withAnimation { store.cycleSkill(skill.id) }
                    } label: {
                        HStack(spacing: 5) {
                            ForEach(1...3, id: \.self) { dot in
                                Circle()
                                    .fill(dot <= skill.level ? Theme.agent : Theme.line)
                                    .frame(width: 12, height: 12)
                            }
                        }
                        .padding(8)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(skill.name): level \(skill.level) of 3. Tap to change.")
                }
            }
            Button("Add a skill") { addingSkill = true }
                .buttonStyle(.bordered)
            Text("Tap the dots to change a level. Be honest: I use this to match roles, not to impress anyone.")
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
        }
        .card()
    }

    // MARK: Strengths and wants

    private func bulletCard(_ items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(items, id: \.self) { item in
                Text(item)
            }
        }
        .card()
    }

    private var agentNote: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Career Pilot")
                .font(.caption.bold())
                .foregroundStyle(Theme.agent)
            Text("I use your profile to pick roles, tailor your resume and prep you for interviews.")
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.agentSoft, in: RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Sheets

/// Edit name, headline and what you're looking for. Lists are separated by commas, like the website.
struct EditProfileSheet: View {
    let onSave: () -> Void
    @Environment(CareerStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var headline = ""
    @State private var roles = ""
    @State private var industries = ""
    @State private var locations = ""
    @State private var startDate = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                    TextField("Headline", text: $headline, axis: .vertical)
                }
                Section {
                    TextField("Roles", text: $roles, axis: .vertical)
                    TextField("Industries", text: $industries, axis: .vertical)
                    TextField("Locations", text: $locations, axis: .vertical)
                    TextField("Start", text: $startDate)
                } header: {
                    Text("What you’re looking for")
                } footer: {
                    Text("Separate items with commas.")
                }
            }
            .navigationTitle("Edit profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                        onSave()
                        dismiss()
                    }
                }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        name = store.name
        headline = store.headline
        roles = store.roles.joined(separator: ", ")
        industries = store.industries.joined(separator: ", ")
        locations = store.locations.joined(separator: ", ")
        startDate = store.startDate
    }

    private func save() {
        store.name = trimmed(name) ?? store.name
        store.headline = trimmed(headline) ?? store.headline
        store.roles = splitList(roles)
        store.industries = splitList(industries)
        store.locations = splitList(locations)
        store.startDate = trimmed(startDate) ?? store.startDate
    }

    private func trimmed(_ text: String) -> String? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    private func splitList(_ text: String) -> [String] {
        text.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}

struct AddSkillSheet: View {
    let onAdd: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            Form {
                TextField("e.g. Prototyping", text: $name)
                    .focused($focused)
                    .submitLabel(.done)
                    .onSubmit(add)
            }
            .navigationTitle("Add a skill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add", action: add)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear { focused = true }
        }
        .presentationDetents([.medium])
    }

    private func add() {
        let value = name.trimmingCharacters(in: .whitespaces)
        guard !value.isEmpty else { return }
        onAdd(value)
        dismiss()
    }
}

#Preview {
    NavigationStack {
        ProfileView()
    }
    .environment(CareerStore())
    .environment(AuthModel())
}
