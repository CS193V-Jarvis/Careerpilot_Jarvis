import SwiftUI

// The Career Profile page: who you are, career goals, what you're looking for, interests, skills,
// strengths and what you want from your next role.
//
// Made to be easy to fill in:
// - "Profile 60% complete" at the top with the next thing to add (ProfileStrength.swift).
// - Each card has its own Edit button that opens a small editor for just that card
//   (ProfileEditors.swift), where you mostly tap suggestions instead of typing.

struct ProfileView: View {
    @Environment(CareerStore.self) private var store
    /// An editor another tab asked to open (the "Goals" number on Home). Cleared once it's shown.
    @Binding var editorRequest: ProfileEditor?
    /// The small editor that's open, if any.
    @State private var editor: ProfileEditor?
    @State private var toast: String?
    @Environment(AuthModel.self) private var auth
    @State private var confirmingSignOut = false
    @State private var unlocking = false
    @State private var aboutDemo = false
    @State private var importingResume = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerCard

                SectionTitle("My progress")
                ProfileDashboardCard()

                ProfileStrengthCard(steps: store.profileSteps) { editor = $0 }

                SectionTitle("Resume")
                ResumeLinkRow()
                resumeImportCard

                sectionHeader("Career goals", editor: .basics)
                goalsCard

                sectionHeader("What I’m looking for", editor: .lookingFor)
                lookingForCard

                sectionHeader("Education", editor: .education)
                educationCard

                sectionHeader("Interests", editor: .interests)
                interestsCard

                sectionHeader("Skills", editor: .skills)
                skillsCard

                sectionHeader("Strengths", editor: .strengths)
                chipsCard(store.strengths, empty: "What are you good at? Tap Edit to pick a few.", editor: .strengths)

                sectionHeader("What I want from my next role", editor: .wants)
                chipsCard(store.wants, empty: "What matters to you in a role? Tap Edit to pick.", editor: .wants)

                SectionTitle("Where your AI runs")
                AIPrivacyCard()

                SectionTitle("What Career Pilot remembers")
                MemoryCard()

                SectionTitle("Check-ins")
                CheckInsCard()

                SectionTitle("Appearance")
                AppearanceCard()

                SectionTitle("Account")
                accountCard
            }
            .padding(16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Profile")
        .toolbar {
            // Small and at the top, like the account icon in Handshake: who's signed in, and Sign out.
            // The Account card at the bottom has the same Sign out for anyone who scrolls there.
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if let email = auth.user?.email {
                        // Plain text in a menu shows as a line you can read but not tap.
                        Section { Text("Signed in as \(email)") }
                    }
                    Button(role: .destructive) {
                        confirmingSignOut = true
                    } label: {
                        Label("Sign out", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                } label: {
                    Label("Account", systemImage: "person.crop.circle")
                }
                .accessibilityHint("Shows who's signed in, and Sign out")
            }
        }
        .signOutConfirmation(isPresented: $confirmingSignOut)
        .sheet(item: $editor) { editor in
            editorSheet(editor)
        }
        // `initial: true` covers the first visit, when Profile is created after the request is made.
        .onChange(of: editorRequest, initial: true) { _, request in
            guard let request else { return }
            editor = request
            editorRequest = nil
        }
        .sheet(isPresented: $importingResume) {
            ResumeFlow(context: .profile) { added in
                importingResume = false
                if added > 0 { toast = "Added \(added) \(added == 1 ? "thing" : "things") to your profile." }
            }
        }
        .toast($toast)
    }

    /// A section title with an Edit button that opens that section's editor.
    private func sectionHeader(_ title: String, editor: ProfileEditor) -> some View {
        HStack(alignment: .firstTextBaseline) {
            SectionTitle(title)
            Spacer()
            Button {
                self.editor = editor
            } label: {
                Label("Edit", systemImage: "pencil")
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
            }
            .accessibilityLabel("Edit \(title)")
        }
    }

    @ViewBuilder
    private func editorSheet(_ editor: ProfileEditor) -> some View {
        switch editor {
        case .basics:
            BasicsSheet { toast = "Saved." }
        case .lookingFor:
            LookingForSheet { toast = "Saved. Your Jobs picks use this." }
        case .education:
            EducationSheet { toast = "Education saved. Jobs uses this." }
        case .skills:
            SkillsSheet { toast = "Skills saved." }
        case .strengths:
            ListSheet(kind: .strengths) { toast = "Strengths saved." }
        case .wants:
            ListSheet(kind: .wants) { toast = "Saved." }
        case .interests:
            InterestsPicker(initial: store.interests) { picks in
                store.interests = picks
                toast = "Interests saved. Jobs and Discover are updated."
            }
        }
    }

    // MARK: Resume and education

    /// Adds to the profile from a resume (Profile/Resume/ResumeFlow.swift).
    private var resumeImportCard: some View {
        Button {
            importingResume = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.title2)
                    .foregroundStyle(Theme.agent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Update from my resume")
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                    Text("A PDF, photo, scan or pasted text. You check everything before it’s added.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .foregroundStyle(Theme.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .card()
        .accessibilityHint("Opens a sheet to read your resume on this iPhone.")
    }

    private var educationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            if store.education.isEmpty {
                Text("In school, in a bootcamp, or not in school? All are fine. Tap Edit to add it.")
                    .foregroundStyle(Theme.ink2)
                Button("Add education") { editor = .education }
                    .buttonStyle(.bordered)
            } else {
                Text(store.education.summary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    // MARK: Interests

    private var interestsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            if store.interestSectors.isEmpty {
                Text("No interests picked yet. Tap Edit to pick some; Jobs and Discover use them.")
                    .foregroundStyle(Theme.ink2)
            } else {
                ChipList(items: store.interestSectors.map(\.name), tint: .agent)
            }
            Text("Your Jobs and Discover tabs are built from these.")
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    // MARK: Account

    /// Whether your data is saved to your account (see CloudSave.swift).
    private var cloudLine: some View {
        let (text, symbol, color): (String, String, Color) = switch store.cloudStatus {
        case .checking: ("Checking your account…", "arrow.triangle.2.circlepath", Theme.ink2)
        case .saving: ("Saving to your account…", "arrow.triangle.2.circlepath", Theme.ink2)
        case .saved: ("Saved to your account, so it’s on any phone you sign in on.", "checkmark.icloud", Theme.kept)
        case .offline: ("Saved on this phone. It’ll save to your account when you’re back online.", "icloud.slash", Theme.ink2)
        case .paused: ("Saved on this phone. Lots of saves in a short time, so your account will catch up in a little while.", "clock", Theme.ink2)
        case .locked: ("Saved on this phone. Unlock your encrypted account copy to keep saving to your account.", "lock", Theme.ink2)
        case .phoneOnly: ("The demo account is saved on this phone only.", "iphone", Theme.ink2)
        }
        return Label(text, systemImage: symbol)
            .font(.footnote)
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var accountCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let user = auth.user {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Signed in as")
                        .font(.caption.bold())
                        .foregroundStyle(Theme.ink2)
                    Text(user.email)
                }
                cloudLine
                SignInMethodsView()
                if store.cloudStatus == .locked {
                    Button("Unlock") { unlocking = true }
                        .buttonStyle(.bordered)
                        .sheet(isPresented: $unlocking) {
                            UnlockDataView { unlocking = false }
                                .environment(store)
                        }
                }
                if AppEnvironment.current == .development {
                    Label("Development server: test accounts only, not the real app.", systemImage: "hammer")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
            }
            if store.isDemoAccount {
                VStack(alignment: .leading, spacing: 4) {
                    Text("This is the shared demo account. It starts with Olivia’s demo job search, and Reset the demo in the ⋯ menu on Home puts it back.")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                    Button("About this demo") { aboutDemo = true }
                        .font(.footnote.weight(.semibold))
                        .frame(minHeight: 44)
                }
                .sheet(isPresented: $aboutDemo) { AboutDemoSheet() }
            }
            Button("Sign out", role: .destructive) { confirmingSignOut = true }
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
                    .background(Theme.solid, in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.name)
                        .font(.title3.bold())
                    if store.headline.isEmpty {
                        Button("Add a headline") { editor = .basics }
                            .font(.subheadline)
                    } else {
                        Text(store.headline)
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink2)
                    }
                }
                Spacer(minLength: 0)
                Button {
                    editor = .basics
                } label: {
                    Image(systemName: "pencil")
                        .font(.body.weight(.semibold))
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Edit name, headline and goal")
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Career goal")
                    .font(.caption.bold())
                    .foregroundStyle(Theme.agent)
                if store.goalTitle.isEmpty {
                    Button("Set your career goal") { editor = .basics }
                } else {
                    Text(store.goalTitle)
                }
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
            if store.careerGoals.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("No goal yet. Set one, and I’ll track how close you are.")
                        .foregroundStyle(Theme.ink2)
                    Button("Set your career goal") { editor = .basics }
                        .buttonStyle(.bordered)
                }
            }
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
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    // MARK: What I'm looking for

    private var lookingForCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            rolesRow
            lookingForRow("Industries", systemImage: "building.2", items: store.industries)
            lookingForRow("Locations", systemImage: "mappin.and.ellipse", items: store.locations)
            lookingForRow("Start", systemImage: "calendar", items: store.startDate.isEmpty ? [] : [store.startDate])
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    /// Each role opens its guide (RoleGuideViews.swift).
    private var rolesRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Roles", systemImage: "briefcase")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.ink2)
            if store.roles.isEmpty {
                Button("Add roles") { editor = .lookingFor }
                    .font(.subheadline)
            } else {
                FlowLayout {
                    ForEach(store.roles, id: \.self) { role in
                        NavigationLink {
                            RoleGuideView(role: role)
                        } label: {
                            Label(role, systemImage: "book")
                                .font(.subheadline)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Theme.agentSoft, in: Capsule())
                                .foregroundStyle(Theme.agent)
                        }
                        .accessibilityHint("Opens a guide to this kind of role")
                    }
                }
                Text("Tap a role for its guide: skills, example lines and questions.")
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
            }
        }
    }

    private func lookingForRow(_ title: String, systemImage: String, items: [String], tint: ChipTint = .plain) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: systemImage)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.ink2)
            if items.isEmpty {
                Button("Add \(title.lowercased())") { editor = .lookingFor }
                    .font(.subheadline)
            } else {
                ChipList(items: items, tint: tint)
            }
        }
    }

    // MARK: Skills

    private var skillsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if store.skills.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("No skills yet. Pick from suggestions based on your interests.")
                        .foregroundStyle(Theme.ink2)
                    Button("Add skills") { editor = .skills }
                        .buttonStyle(.bordered)
                }
            }
            // Strongest first.
            ForEach(store.skills.sorted { $0.level > $1.level }) { skill in
                HStack {
                    Text(skill.name)
                    Spacer()
                    Menu {
                        Picker("Level", selection: Binding(
                            get: { skill.level },
                            set: { level in withAnimation { store.setSkillLevel(skill.id, to: level) } }
                        )) {
                            ForEach(1...3, id: \.self) { level in
                                Text(Skill.levelNames[level - 1]).tag(level)
                            }
                        }
                        Button("Remove", role: .destructive) {
                            withAnimation { store.removeSkill(skill.id) }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            levelDots(skill.level)
                            Text(skill.levelName)
                                .font(.subheadline)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption2.weight(.bold))
                        }
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 10)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .accessibilityLabel("\(skill.name): \(skill.levelName). Change level")
                }
            }
            if !store.skills.isEmpty {
                Text("Tap a level to change it.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func levelDots(_ level: Int) -> some View {
        HStack(spacing: 3) {
            ForEach(1...3, id: \.self) { dot in
                Circle()
                    .fill(dot <= level ? Theme.agent : Theme.line)
                    .frame(width: 8, height: 8)
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: Strengths and wants

    private func chipsCard(_ items: [String], empty: String, editor: ProfileEditor) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if items.isEmpty {
                Text(empty)
                    .foregroundStyle(Theme.ink2)
                Button("Pick some") { self.editor = editor }
                    .buttonStyle(.bordered)
            } else {
                ChipList(items: items)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

#Preview {
    NavigationStack {
        ProfileView(editorRequest: .constant(nil))
    }
    .environment(CareerStore())
    .environment(AuthModel())
}
