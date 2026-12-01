import SwiftUI

// "Build my profile from my resume" (issue #129): the first step after signing up, and
// "Update from my resume" on Profile.
//
// 1. Choose how: a resume file (PDF, photo; from Files, Google Drive, email…), a camera scan of a
//    paper resume, or pasted text. (No "Using LinkedIn?" tips any more, issue #205.)
// 2. Reading: the text is read on this phone (ResumeText.swift), then ResumeParser finds
//    education, skills, titles and places. Apple Intelligence adds suggestions if it's on
//    (ResumeAI.swift); "Skip suggestions" goes on without waiting.
// 3. Review: everything found, as chips that are on. Tap one to turn it off (it stays, so tap again to
//    turn it back on, #191), + to add your own; ✨ marks suggestions
//    to check. One button adds it all (ResumeApply.swift).
// Nothing is uploaded except what the student adds to their profile (saved and encrypted like the rest).

struct ResumeFlow: View {
    enum Context { case onboarding, profile }

    let context: Context
    /// Called with how many things were added (0 if they skipped).
    let onFinish: (Int) -> Void

    @Environment(CareerStore.self) private var store

    private enum Phase: Equatable { case choose, reading, review }
    @State private var phase = Phase.choose
    @State private var status = ""
    @State private var problem: String?
    @State private var pasting = false
    @State private var pasted = ""
    @State private var choosingFile = false
    @State private var scanning = false
    @State fileprivate var findings = ResumeFindings()
    @State private var canSkipAI = false
    @State private var skipAI = false
    @State private var newRole = ""
    @State private var newSkill = ""
    @State private var newStrength = ""
    @State private var newIndustry = ""
    @State private var newLocation = ""
    /// Schools added on the review, like a high school (#265). Kept in findings.moreEducation too.
    @State private var moreSchools: [EducationSheet.OtherSchool] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch phase {
                    case .choose: choose
                    case .reading: reading
                    case .review: review
                    }
                }
                .padding(20)
                .frame(maxWidth: 560, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.background)
            .foregroundStyle(Theme.ink)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(context == .onboarding ? "" : "Update from my resume")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(context == .onboarding ? "Skip" : "Cancel") { onFinish(0) }
                }
            }
            .fileImporter(isPresented: $choosingFile, allowedContentTypes: ResumeText.fileTypes) { result in
                if case .success(let url) = result { read { try await ResumeText.from(file: url) } }
            }
            .fullScreenCover(isPresented: $scanning) {
                DocumentScanner(onScan: { pages in
                    scanning = false
                    read { try await ResumeText.recognize(pages) }
                }, onCancel: { scanning = false })
                .ignoresSafeArea()
            }
        }
    }

    // MARK: 1. Choose how

    private var choose: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(context == .onboarding ? "Let’s build your profile" : "Add from your resume")
                    .font(.title.bold())
                Text(context == .onboarding
                     ? "The fastest way is your resume. Career Pilot reads it and fills in your education, skills, experience and interests. You check everything before it’s added."
                     : "Career Pilot reads it and offers only what’s new. You check everything before it’s added.")
                    .foregroundStyle(Theme.ink2)
            }

            option("Choose my resume", detail: "A PDF or a photo, from Files, Google Drive, email…", symbol: "doc.text") {
                problem = nil
                choosingFile = true
            }
            if DocumentScanner.isAvailable {
                option("Scan a paper resume", detail: "Use the camera; the text is read on this iPhone", symbol: "doc.viewfinder") {
                    problem = nil
                    scanning = true
                }
            }
            option("Paste text", detail: "For example your LinkedIn About and Experience", symbol: "doc.on.clipboard") {
                problem = nil
                withAnimation { pasting.toggle() }
            }
            if pasting { pasteBox }

            if let problem {
                Label(problem, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(Theme.error)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Label("Your resume is read on this iPhone and isn’t saved or sent anywhere. Only what you choose to add becomes part of your profile.",
                  systemImage: "lock")
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)

            if context == .onboarding {
                Button("Skip, I’ll fill it in myself") { onFinish(0) }
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
    }

    private func option(_ title: String, detail: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.title2)
                    .foregroundStyle(Theme.agent)
                    .frame(width: 32)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline).foregroundStyle(Theme.ink)
                    Text(detail).font(.subheadline).foregroundStyle(Theme.ink2).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(Theme.ink2).accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .card()
    }

    private var pasteBox: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Paste your resume or LinkedIn text here", text: $pasted, axis: .vertical)
                .lineLimit(6...14)
                .padding(10)
                .background(Theme.background, in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border))
            HStack {
                PasteButton(payloadType: String.self) { strings in
                    pasted = strings.joined(separator: "\n")
                }
                .labelStyle(.titleAndIcon)
                Spacer()
                Button("Read it") { let text = pasted; read { try ResumeText.enough(text) } }
                    .buttonStyle(.borderedProminent)
                    .disabled(pasted.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .card()
    }

    // MARK: 2. Reading

    private var reading: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.large)
            Text(status)
                .foregroundStyle(Theme.ink2)
                .multilineTextAlignment(.center)
            if canSkipAI {
                Button("Skip suggestions") { skipAI = true }
                    .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 280)
        .accessibilityElement(children: .combine)
    }

    private func read(_ load: @escaping () async throws -> String) {
        problem = nil
        status = "Reading your resume…"
        canSkipAI = false
        skipAI = false
        moreSchools = []
        withAnimation { phase = .reading }
        Task {
            do {
                let text = try await load()
                status = "Finding your education, skills and experience…"
                let parsed = ResumeParser.parse(text)
                var ai: AISuggestions?
                if ResumeAI.isAvailable {
                    status = "Apple Intelligence is adding suggestions…"
                    ai = await suggestions(for: text)
                }
                findings = ResumeFindings.build(parsed: parsed, ai: ai, existing: store.profileBasics)
                withAnimation { phase = .review }
            } catch {
                problem = error.localizedDescription
                withAnimation { phase = .choose }
            }
        }
    }

    /// Apple Intelligence's extras, unless it's slow and they tap "Skip suggestions" (or 30 s pass).
    private func suggestions(for text: String) async -> AISuggestions? {
        let wait = AIWait()
        let ai = Task { @MainActor in
            wait.result = try? await ResumeAI.suggestions(for: text)
            wait.done = true
        }
        let started = Date.now
        while !wait.done {
            let waited = Date.now.timeIntervalSince(started)
            if waited > 5 { canSkipAI = true }
            if skipAI || waited > 30 {
                ai.cancel()
                return nil
            }
            try? await Task.sleep(for: .milliseconds(250))
        }
        return wait.result
    }

    // MARK: 3. Review

    @ViewBuilder
    private var review: some View {
        if findings.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Nothing new found").font(.title2.bold())
                Text(context == .profile
                     ? "Your profile already has everything this resume shows."
                     : "Career Pilot couldn’t find education, skills or experience in that. Try the PDF of your resume, or paste the text.")
                    .foregroundStyle(Theme.ink2)
                Button("Try again") { withAnimation { phase = .choose } }
                    .buttonStyle(.borderedProminent)
            }
        } else {
            VStack(alignment: .leading, spacing: 6) {
                Text("Here’s what we found").font(.title.bold())
                Text("Everything with a ✓ gets added. Tap one to leave it out, and tap it again to put it back. Type to add your own."
                     + (hasSuggestions ? " ✨ means Career Pilot worked it out from your experience, so check it." : ""))
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !findings.headline.isEmpty { headlineCard }
            if !findings.education.isEmpty || store.education.isEmpty { educationCard }
            moreSchoolsSection
            if !findings.startTerms.isEmpty || store.startTerms.isEmpty { startCard }
            chips("Roles you’d fit", \.roles, add: $newRole, placeholder: "Add a role")
            chips("Interests", \.areas, label: { InterestCatalog.sector($0)?.name ?? $0 }, extra: AnyView(interestMenu))
            chips("Skills (added as “Comfortable”)", \.skills, add: $newSkill, placeholder: "Add a skill")
            chips("Strengths", \.strengths, add: $newStrength, placeholder: "Add a strength")
            chips("Industries", \.industries, add: $newIndustry, placeholder: "Add an industry")
            chips("Where you’d like to work", \.locations, add: $newLocation, placeholder: "Add a city, or Remote")
            storiesCard
            linesCard

            Button {
                onFinish(store.add(findings))
            } label: {
                Text(findings.count == 0 ? "Done" : "Add \(findings.count) to my profile")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Theme.agent, in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(Theme.onAccent)
            }
            .padding(.top, 4)
            Button("Start over") { withAnimation { phase = .choose } }
                .frame(maxWidth: .infinity, minHeight: 44)
        }
    }

    private var hasSuggestions: Bool {
        [findings.roles, findings.areas, findings.skills, findings.strengths, findings.industries, findings.locations]
            .contains { $0.contains(where: \.suggested) } || findings.usedAI
    }

    private var headlineCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Headline").font(.headline)
            TextField("A line about you", text: $findings.headline)
                .padding(10)
                .background(Theme.background, in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border))
            if !store.headline.isEmpty {
                Toggle("Replace “\(store.headline)”", isOn: $findings.useHeadline)
                    .font(.subheadline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var educationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Education").font(.headline)
            FlowLayout(spacing: 8) {
                ForEach(Education.Level.allCases) { level in
                    Button(level.name) {
                        findings.education.level = findings.education.level == level ? nil : level
                        findings.useEducation = true
                    }
                    .buttonStyle(SelectableChipStyle(selected: findings.education.level == level))
                }
            }
            if findings.education.level != .notInSchool {
                field("Major, program or focus (optional)", text: $findings.education.field)
            }
            field("School or program (optional)", text: $findings.education.school)
            field(findings.education.level == .notInSchool ? "Year you finished (optional)" : "When you finish (optional)",
                  text: $findings.education.graduation)
            if !store.education.isEmpty {
                Toggle("Replace “\(store.education.summary)”", isOn: $findings.useEducation)
                    .font(.subheadline)
                // Off doesn't throw it away: it's kept next to the one already there (#265).
                if !findings.education.isEmpty {
                    Text(findings.useEducation ? "This replaces the school on your profile."
                                               : "Kept as another school, next to the one on your profile.")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    /// More schools, like your high school as well as college (#265).
    @ViewBuilder
    private var moreSchoolsSection: some View {
        ForEach($moreSchools) { $school in
            VStack(alignment: .leading, spacing: 6) {
                EducationFields(education: $school.education, title: "Another school")
                Button("Remove this school", role: .destructive) {
                    withAnimation { moreSchools.removeAll { $0.id == school.id } }
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
            }
        }
        Button {
            withAnimation { moreSchools.append(EducationSheet.OtherSchool(education: Education())) }
        } label: {
            Label("Add another school", systemImage: "plus")
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        // On the button, which is always there, so removing the last school still updates the findings.
        .onChange(of: moreSchools.map(\.education)) { _, schools in findings.moreEducation = schools }
    }

    /// Interests come from the app's list (they drive Jobs and Discover), so they're picked, not typed (#265).
    private var interestMenu: some View {
        Menu {
            ForEach(InterestField.allCases) { field in
                let options = InterestCatalog.sectors(in: field).filter { sector in
                    !store.interests.contains(sector.id)
                        && !findings.areas.contains { $0.text == sector.id && $0.picked }
                }
                if !options.isEmpty {
                    Section(field.name) {
                        ForEach(options) { sector in
                            Button(sector.name) { addInterest(sector.id) }
                        }
                    }
                }
            }
        } label: {
            Label("Add an interest", systemImage: "plus")
                .frame(minHeight: 44)
        }
    }

    private func addInterest(_ id: String) {
        withAnimation {
            if let i = findings.areas.firstIndex(where: { $0.text == id }) {
                findings.areas[i].picked = true
            } else {
                findings.areas.append(.init(text: id, suggested: false))
            }
        }
    }

    private var startCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("When could you start? Pick any that work.").font(.headline)
            FlowLayout(spacing: 8) {
                ForEach(ProfileSuggestions.terms, id: \.self) { term in
                    // Terms already on the profile show as picked; change those on Profile (#114).
                    let onProfile = store.startTerms.contains(term)
                    let picked = onProfile || findings.startTerms.contains(term)
                    Button(term) {
                        if let i = findings.startTerms.firstIndex(of: term) { findings.startTerms.remove(at: i) }
                        else { findings.startTerms.append(term) }
                        findings.useStartTerm = true
                    }
                    .buttonStyle(SelectableChipStyle(selected: picked))
                    .disabled(onProfile)
                    .accessibilityAddTraits(picked ? .isSelected : [])
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func field(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .padding(10)
            .background(Theme.background, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border))
    }

    /// A section of chips: tap one to turn it off or back on (#191); an "Add" field or other way to
    /// add your own (`extra`, like Interests' menu) under them (#265).
    @ViewBuilder
    private func chips(_ title: String, _ path: WritableKeyPath<ResumeFindings, [ResumeFindings.Item]>,
                       add: Binding<String>? = nil, placeholder: String = "",
                       label: @escaping (String) -> String = { $0 },
                       extra: AnyView? = nil) -> some View {
        let items = findings[keyPath: path]
        if !items.isEmpty || add != nil || extra != nil {
            VStack(alignment: .leading, spacing: 10) {
                Text(title).font(.headline)
                if !items.isEmpty {
                    FlowLayout(spacing: 8) {
                        ForEach(items) { item in
                            Button {
                                withAnimation {
                                    if let i = findings[keyPath: path].firstIndex(where: { $0.id == item.id }) {
                                        findings[keyPath: path][i].picked.toggle()
                                    }
                                }
                            } label: {
                                chip(label(item.text), suggested: item.suggested, picked: item.picked)
                            }
                            .buttonStyle(.plain)
                            // VoiceOver: "Product Manager Intern. Selected. Suggested by Career Pilot. Tap to leave it out."
                            .accessibilityLabel(label(item.text))
                            .accessibilityAddTraits(item.picked ? [.isButton, .isSelected] : .isButton)
                            .accessibilityHint((item.suggested ? "Suggested by Career Pilot. " : "From your resume. ")
                                               + (item.picked ? "Tap to leave it out." : "Tap to add it."))
                        }
                    }
                }
                if let add {
                    HStack {
                        TextField(placeholder, text: add)
                            .submitLabel(.done)
                            .onSubmit { addItem(add, to: path) }
                            .padding(10)
                            .background(Theme.background, in: RoundedRectangle(cornerRadius: 10))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border))
                        Button("Add") { addItem(add, to: path) }
                            .disabled(add.wrappedValue.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
                if let extra { extra }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
    }

    /// On: filled, with a check. Off: an outline with a +, so it's clear it can be added back (#191).
    private func chip(_ text: String, suggested: Bool, picked: Bool) -> some View {
        HStack(spacing: 6) {
            if suggested { Image(systemName: "sparkles").font(.caption).accessibilityHidden(true) }
            Text(text)
            Image(systemName: picked ? "checkmark" : "plus").font(.caption.weight(.bold)).accessibilityHidden(true)
        }
        .font(.subheadline)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(picked ? (suggested ? Theme.agentSoft : Theme.background) : Color.clear, in: Capsule())
        .overlay(Capsule().strokeBorder(picked ? (suggested ? Color.clear : Theme.border) : Theme.border,
                                        style: StrokeStyle(lineWidth: 1, dash: picked ? [] : [4, 3])))
        .foregroundStyle(picked ? (suggested ? Theme.agent : Theme.ink) : Theme.ink2)
        .frame(minHeight: 44)
    }

    private func addItem(_ text: Binding<String>, to path: WritableKeyPath<ResumeFindings, [ResumeFindings.Item]>) {
        let t = text.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        // Typing one that's already there but turned off turns it back on.
        if let i = findings[keyPath: path].firstIndex(where: { $0.text.caseInsensitiveCompare(t) == .orderedSame }) {
            withAnimation { findings[keyPath: path][i].picked = true }
            text.wrappedValue = ""
            return
        }
        withAnimation { findings[keyPath: path].append(.init(text: String(t.prefix(60)), suggested: false)) }
        text.wrappedValue = ""
    }

    @ViewBuilder
    private var storiesCard: some View {
        if !findings.stories.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Draft stories for Interview prep").font(.headline)
                ForEach($findings.stories) { $story in
                    Button {
                        story.included.toggle()
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: story.included ? "checkmark.square.fill" : "square")
                                .font(.title3)
                                .foregroundStyle(story.included ? Theme.agent : Theme.ink2)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(story.title).foregroundStyle(Theme.ink)
                                Text(story.action).font(.subheadline).foregroundStyle(Theme.ink2).lineLimit(3)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .multilineTextAlignment(.leading)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(story.included ? .isSelected : [])
                }
                Text("They’re drafts: finish them in Interview prep.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
    }
}

extension ResumeFlow {
    /// Lines for the master CV (the Resume page), under each experience's heading (#194). All on;
    /// tap one to leave it out.
    @ViewBuilder
    var linesCard: some View {
        if !findings.lines.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Lines for your resume page").font(.headline)
                ForEach(lineSections, id: \.self) { section in
                    Text(section)
                        .font(.subheadline.weight(.semibold))
                        .padding(.top, 4)
                        .accessibilityAddTraits(.isHeader)
                    ForEach($findings.lines) { $line in
                        if line.section == section {
                            lineRow($line)
                        }
                    }
                }
                Text("Copied word for word from your resume. Edit headings and lines on the Resume page in Profile.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
    }

    /// The experiences the lines are under, in the order they first appear.
    var lineSections: [String] {
        var seen: [String] = []
        for line in findings.lines where !seen.contains(line.section) { seen.append(line.section) }
        return seen
    }

    private func lineRow(_ line: Binding<LineDraft>) -> some View {
        Button {
            line.wrappedValue.included.toggle()
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: line.wrappedValue.included ? "checkmark.square.fill" : "square")
                    .font(.title3)
                    .foregroundStyle(line.wrappedValue.included ? Theme.agent : Theme.ink2)
                Text(line.wrappedValue.text)
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .multilineTextAlignment(.leading)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(line.wrappedValue.included ? .isSelected : [])
    }
}

/// Holds Apple Intelligence's answer while the screen keeps checking for "Skip suggestions".
@MainActor
private final class AIWait {
    var result: AISuggestions?
    var done = false
}
