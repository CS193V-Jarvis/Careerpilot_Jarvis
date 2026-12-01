import SwiftUI

// The Career Profile's editors: one small sheet per card, mostly tapping instead of typing.
// - ChipPicker: your picks (tap to remove), suggestions (tap to add), and "Add your own".
// - BasicsSheet: name, headline and career goal.
// - LookingForSheet: roles, industries, locations and when you want to start.
// - ListSheet: strengths, or what you want from your next role.
// - SkillsSheet: your skills with a clear level each, and suggested skills from your interests.
// - EducationSheet: school, if any. Every part is optional, and "Not in school" is an answer too.
// Each sheet edits a copy and only changes your profile when you tap Save.

// MARK: - Chip picker

/// Pick from suggestions, remove by tapping, or type your own.
struct ChipPicker: View {
    let title: String
    @Binding var selected: [String]
    let suggestions: [String]
    var placeholder = "Add your own"

    @State private var custom = ""

    private var notChosen: [String] {
        let chosen = Set(selected.map { $0.lowercased() })
        return suggestions.filter { !chosen.contains($0.lowercased()) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            if selected.isEmpty {
                Text("Nothing picked yet. Tap a suggestion below or add your own.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
            } else {
                FlowLayout(spacing: 8) {
                    ForEach(selected, id: \.self) { item in
                        Button {
                            withAnimation { selected.removeAll { $0 == item } }
                        } label: {
                            chip(item, systemImage: "xmark", filled: true)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Remove \(item)")
                    }
                }
            }
            if !notChosen.isEmpty {
                Text("Suggestions")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink2)
                    .padding(.top, 4)
                FlowLayout(spacing: 8) {
                    ForEach(notChosen, id: \.self) { item in
                        Button {
                            withAnimation { selected.append(item) }
                        } label: {
                            chip(item, systemImage: "plus", filled: false)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Add \(item)")
                    }
                }
            }
            HStack {
                TextField(placeholder, text: $custom)
                    .submitLabel(.done)
                    .onSubmit(addCustom)
                    .padding(10)
                    .background(Theme.background, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border))
                Button("Add", action: addCustom)
                    .disabled(custom.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
    }

    private func addCustom() {
        let value = custom.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        if !selected.contains(where: { $0.caseInsensitiveCompare(value) == .orderedSame }) {
            withAnimation { selected.append(String(value.prefix(60))) }
        }
        custom = ""
    }

    private func chip(_ text: String, systemImage: String, filled: Bool) -> some View {
        HStack(spacing: 4) {
            Text(text)
            Image(systemName: systemImage)
                .font(.caption2.weight(.bold))
        }
        .font(.subheadline.weight(filled ? .semibold : .regular))
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .foregroundStyle(filled ? Theme.onAccent : Theme.ink)
        .background(filled ? Theme.agent : Theme.background, in: Capsule())
        .overlay(Capsule().strokeBorder(filled ? Color.clear : Theme.border))
        .frame(minHeight: 44)
        .contentShape(Capsule())
    }
}

/// The frame every profile editor shares: a scrolling page with Cancel and Save.
private struct EditorPage<Content: View>: View {
    let title: String
    let onSave: () -> Void
    @ViewBuilder let content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    content
                }
                .padding(16)
            }
            .background(Theme.background)
            .foregroundStyle(Theme.ink)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave()
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Basics

struct BasicsSheet: View {
    let onSaved: () -> Void
    @Environment(CareerStore.self) private var store
    @State private var name = ""
    @State private var headline = ""
    @State private var goal = ""
    @State private var loaded = false

    var body: some View {
        EditorPage(title: "About you", onSave: save) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Name")
                    .font(.headline)
                field("Your name", text: $name)
                Text("Headline")
                    .font(.headline)
                    .padding(.top, 6)
                field("e.g. Junior, Economics · aiming for consulting", text: $headline)
            }
            .padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))

            VStack(alignment: .leading, spacing: 10) {
                Text("Career goal")
                    .font(.headline)
                field("e.g. Land a summer internship", text: $goal)
                FlowLayout(spacing: 8) {
                    ForEach(ProfileSuggestions.goals, id: \.self) { idea in
                        Button(idea) { goal = idea }
                            .buttonStyle(SelectableChipStyle(selected: goal == idea))
                    }
                }
            }
            .padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            name = store.name
            headline = store.headline
            goal = store.goalTitle
        }
    }

    private func field(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text, axis: .vertical)
            .padding(10)
            .background(Theme.background, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border))
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedName.isEmpty { store.name = String(trimmedName.prefix(40)) }
        store.headline = headline.trimmingCharacters(in: .whitespacesAndNewlines)
        store.goalTitle = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        onSaved()
    }
}

// MARK: - What you're looking for

struct LookingForSheet: View {
    let onSaved: () -> Void
    @Environment(CareerStore.self) private var store
    @State private var roles: [String] = []
    @State private var industries: [String] = []
    @State private var locations: [String] = []
    @State private var starts: [String] = []
    @State private var loaded = false

    var body: some View {
        EditorPage(title: "What you’re looking for", onSave: save) {
            ChipPicker(title: "Roles", selected: $roles,
                       suggestions: ProfileSuggestions.roles(for: store.interests, excluding: []),
                       placeholder: "Add a role, e.g. Research Intern")
            ChipPicker(title: "Industries", selected: $industries, suggestions: ProfileSuggestions.industries,
                       placeholder: "Add an industry")
            ChipPicker(title: "Locations", selected: $locations, suggestions: locationIdeas,
                       placeholder: "Add a city")
            VStack(alignment: .leading, spacing: 10) {
                Text("When could you start? Pick any that work.")
                    .font(.headline)
                FlowLayout(spacing: 8) {
                    ForEach(ProfileSuggestions.terms, id: \.self) { term in
                        let picked = starts.contains(term)
                        Button(term) {
                            if let i = starts.firstIndex(of: term) { starts.remove(at: i) } else { starts.append(term) }
                        }
                        .buttonStyle(SelectableChipStyle(selected: picked))
                        .accessibilityAddTraits(picked ? .isSelected : [])
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            roles = store.roles
            industries = store.industries
            locations = store.locations
            starts = store.startTerms
        }
    }

    /// The city you set for "near me" on Jobs goes first.
    private var locationIdeas: [String] {
        guard let near = store.jobsNear?.name else { return ProfileSuggestions.locations }
        return [near] + ProfileSuggestions.locations.filter { $0 != near }
    }

    private func save() {
        store.roles = roles
        store.industries = industries
        store.locations = locations
        // In the order of the list (Summer 2026 … After graduation), not the order tapped.
        store.startTerms = ProfileSuggestions.terms.filter(starts.contains) + starts.filter { !ProfileSuggestions.terms.contains($0) }
        onSaved()
    }
}

// MARK: - Strengths and wants

struct ListSheet: View {
    enum Kind { case strengths, wants }

    let kind: Kind
    let onSaved: () -> Void
    @Environment(CareerStore.self) private var store
    @State private var items: [String] = []
    @State private var loaded = false

    var body: some View {
        EditorPage(title: kind == .strengths ? "Strengths" : "What you want", onSave: save) {
            ChipPicker(title: kind == .strengths ? "Your strengths" : "What you want from your next role",
                       selected: $items,
                       suggestions: kind == .strengths ? ProfileSuggestions.strengths : ProfileSuggestions.wants,
                       placeholder: kind == .strengths ? "e.g. Calm in group projects" : "e.g. Mentorship from a senior PM")
            Text(kind == .strengths
                 ? "Pick the ones that sound like you. Career Pilot uses them in cover letters and interview prep."
                 : "Pick what matters most. Career Pilot uses it to choose which roles to point out.")
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            items = kind == .strengths ? store.strengths : store.wants
        }
    }

    private func save() {
        if kind == .strengths { store.strengths = items } else { store.wants = items }
        onSaved()
    }
}

// MARK: - Skills

struct SkillsSheet: View {
    let onSaved: () -> Void
    @Environment(CareerStore.self) private var store
    @State private var skills: [Skill] = []
    @State private var custom = ""
    @State private var loaded = false

    var body: some View {
        EditorPage(title: "Skills", onSave: save) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Your skills")
                    .font(.headline)
                if skills.isEmpty {
                    Text("No skills yet. Add some from the suggestions below.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
                ForEach($skills) { $skill in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(skill.name)
                                .fontWeight(.semibold)
                            Spacer()
                            Button {
                                withAnimation { skills.removeAll { $0.id == skill.id } }
                            } label: {
                                Image(systemName: "trash")
                                    .frame(width: 44, height: 44)
                            }
                            .foregroundStyle(Theme.ink2)
                            .accessibilityLabel("Remove \(skill.name)")
                        }
                        Picker("Level for \(skill.name)", selection: $skill.level) {
                            ForEach(1...3, id: \.self) { level in
                                Text(Skill.levelNames[level - 1]).tag(level)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    if skill.id != skills.last?.id { Divider() }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))

            let ideas = ProfileSuggestions.skills(for: store.interests, excluding: skills.map(\.name))
            VStack(alignment: .leading, spacing: 10) {
                Text("Suggested for your interests")
                    .font(.headline)
                if ideas.isEmpty {
                    Text("Pick some interests to see suggested skills.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
                FlowLayout(spacing: 8) {
                    ForEach(ideas, id: \.self) { idea in
                        Button {
                            withAnimation { skills.append(Skill(name: idea, level: 1)) }
                        } label: {
                            Label(idea, systemImage: "plus")
                        }
                        .buttonStyle(SelectableChipStyle(selected: false))
                        .accessibilityLabel("Add \(idea)")
                    }
                }
                HStack {
                    TextField("Add your own skill", text: $custom)
                        .submitLabel(.done)
                        .onSubmit(addCustom)
                        .padding(10)
                        .background(Theme.background, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border))
                    Button("Add", action: addCustom)
                        .disabled(custom.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            skills = store.skills
        }
    }

    private func addCustom() {
        let value = custom.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        if !skills.contains(where: { $0.name.caseInsensitiveCompare(value) == .orderedSame }) {
            withAnimation { skills.append(Skill(name: String(value.prefix(40)), level: 1)) }
        }
        custom = ""
    }

    private func save() {
        store.skills = skills
        onSaved()
    }
}

// MARK: - Education

struct EducationSheet: View {
    let onSaved: () -> Void
    @Environment(CareerStore.self) private var store
    @State private var education = Education()
    /// More schools, like a high school or a bootcamp (#265). Each row has its own id so removing
    /// one doesn't mix up the others while editing.
    @State private var others: [OtherSchool] = []
    @State private var loaded = false

    struct OtherSchool: Identifiable {
        let id = UUID()
        var education: Education
    }

    var body: some View {
        EditorPage(title: "Education", onSave: save) {
            EducationFields(education: $education, title: "Where are you now?")

            ForEach($others) { $other in
                VStack(alignment: .leading, spacing: 6) {
                    EducationFields(education: $other.education, title: "Another school")
                    Button("Remove this school", role: .destructive) {
                        withAnimation { others.removeAll { $0.id == other.id } }
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 44)
                }
            }

            Button {
                withAnimation { others.append(OtherSchool(education: Education())) }
            } label: {
                Label("Add another school", systemImage: "plus")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            education = store.education
            others = store.otherEducation.map { OtherSchool(education: $0) }
        }
    }

    private func save() {
        store.education = education.cleaned
        // Empty rows (added, never filled in) aren't kept.
        store.otherEducation = others.map(\.education.cleaned).filter { !$0.isEmpty }
        onSaved()
    }
}

/// One school: the level chips, then major, school and year. Used for the main school and each other one.
struct EducationFields: View {
    @Binding var education: Education
    let title: String

    /// A major or program only makes sense for some levels.
    private var asksForField: Bool {
        switch education.level {
        case .notInSchool, nil: false
        default: true
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            FlowLayout(spacing: 8) {
                ForEach(Education.Level.allCases) { level in
                    Button(level.name) {
                        education.level = education.level == level ? nil : level
                    }
                    .buttonStyle(SelectableChipStyle(selected: education.level == level))
                }
            }
            if asksForField {
                Text("Major, program or focus (optional)")
                    .font(.headline)
                    .padding(.top, 6)
                field("e.g. Economics, Nursing, Undeclared", text: $education.field)
            }
            Text(education.level == .notInSchool ? "Last school or program (optional)" : "School or program (optional)")
                .font(.headline)
                .padding(.top, 6)
            field("e.g. Stanford, De Anza College, App Academy", text: $education.school)
            Text(education.level == .notInSchool ? "Year you finished (optional)" : "When you finish (optional)")
                .font(.headline)
                .padding(.top, 6)
            field("e.g. 2028 or May 2027", text: $education.graduation)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
    }

    private func field(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .padding(10)
            .background(Theme.background, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border))
    }
}
