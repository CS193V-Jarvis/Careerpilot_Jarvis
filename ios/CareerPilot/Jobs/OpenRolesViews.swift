import SwiftUI

// "Open roles for you" on the Jobs tab, and the full "Open student roles" list.
//
// Thousands of roles are too many to scroll, so the list is built to narrow down fast:
// - A filter bar pinned at the top: Type, Term, Where, Degree, Area, Posted, Sort. Each menu shows
//   how many roles each choice has. Filters are saved with your account.
// - Short rows instead of big cards. Tap one for the details. Each row has its own Save (bookmark)
//   and Applied buttons, so you can track a role without opening it (PostingActions).
// - Swipe right to save to your tracker, left to hide a role you're not interested in.
// - "Companies" groups the roles by company, so you can scan names instead of titles.

enum OpenRolesState: Equatable {
    case loading
    case ready([JobPosting])
    case failed
    /// The server's rate limit: too many refreshes in a short time.
    case busy
}

// MARK: - On the Jobs tab

/// A few roles that match your filters, and the way into the full list.
struct OpenRolesSection: View {
    let state: OpenRolesState
    let onRetry: () -> Void
    let onEditInterests: () -> Void
    let onSaved: (JobPosting) -> Void
    /// Shows a short message, like "Applied. 2 of 5 this week."
    var onMessage: (String) -> Void = { _ in }
    /// Opens "Add a role", for a role that isn't in this list.
    var onAddRole: () -> Void = {}

    @Environment(CareerStore.self) private var store
    @State private var detail: JobPosting?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    SectionTitle("Open roles for you")
                    Text("Student roles only: internships, co-ops and new grad jobs, live from company careers pages")
                        .fixedSize(horizontal: false, vertical: true)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                    // How fresh the list is, and how to refresh it.
                    if case .ready = state, let updated = JobsAPI.lastUpdated {
                        Text("Updated \(updated.formatted(.relative(presentation: .named))) · Pull down to refresh")
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                }
                Spacer()
                Button("Edit interests", action: onEditInterests)
                    .font(.subheadline)
            }

            if store.interests.isEmpty {
                Text("Pick the areas you’re interested in, and I’ll find open internships and new grad roles in them.")
                    .foregroundStyle(Theme.ink2)
                    .card()
            } else {
                switch state {
                case .loading:
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(0..<3, id: \.self) { _ in
                            Text("Software Engineering Intern, Summer 2027\nCompany · City, State · 3 days ago")
                                .font(.subheadline)
                                .redacted(reason: .placeholder)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Loading open roles")

                case .failed, .busy:
                    VStack(alignment: .leading, spacing: 10) {
                        Text(state == .busy
                             ? "You’ve refreshed a lot in a short time. Open roles only change every couple of hours, so try again later."
                             : "Couldn’t load open roles. Check your connection and try again.")
                            .foregroundStyle(Theme.ink2)
                        Button("Try again", action: onRetry)
                            .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()

                case .ready(let all):
                    let shown = store.roleFilters.apply(to: all, near: store.jobsNear, hidden: Set(store.hiddenRoles),
                                                           match: store.profileMatcher)
                    VStack(alignment: .leading, spacing: 0) {
                        Label(store.roleFilters.summary(near: store.jobsNear), systemImage: "line.3.horizontal.decrease.circle")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.agent)
                            .padding(.bottom, 6)
                        if shown.isEmpty {
                            Text(all.isEmpty
                                 ? "No open student roles in your areas right now. Try adding more interests, or check back in a few days."
                                 : "No roles match your filters. Open the list to change them.")
                                .foregroundStyle(Theme.ink2)
                                .padding(.vertical, 8)
                        }
                        ForEach(shown.prefix(3)) { posting in
                            Divider()
                            Button { detail = posting } label: {
                                PostingRow(posting: posting, place: store.jobsNear,
                                           fit: store.profileMatcher.match(posting).reasons)
                            }
                            .buttonStyle(.plain)
                            PostingActions(posting: posting, onSaved: onSaved, onMessage: onMessage)
                                .padding(.bottom, 8)
                        }
                    }
                    .card()

                    NavigationLink {
                        OpenRolesList(postings: all, onSaved: onSaved)
                    } label: {
                        Label(shown.isEmpty ? "Change filters" : "See all \(shown.count.formatted()) roles",
                              systemImage: "list.bullet")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                }
            }

            // For a role found somewhere else: a friend's referral, a career fair, another site.
            HStack(spacing: 4) {
                Text("Not in this list?")
                    .foregroundStyle(Theme.ink2)
                Button("Add a role yourself", action: onAddRole)
                    .fontWeight(.semibold)
            }
            .font(.subheadline)
            .frame(minHeight: 44)
        }
        .sheet(item: $detail) { posting in
            PostingDetailSheet(posting: posting, onSaved: onSaved)
        }
    }
}

// MARK: - The full list

struct OpenRolesList: View {
    let postings: [JobPosting]
    let onSaved: (JobPosting) -> Void

    enum Mode: String, CaseIterable { case roles = "Roles", companies = "Companies" }

    @Environment(CareerStore.self) private var store
    @State private var search = ""
    @State private var mode = Mode.roles
    @State private var showHidden = false
    @State private var choosingPlace = false
    @State private var detail: JobPosting?

    private var shown: [JobPosting] {
        store.roleFilters.apply(to: postings, near: store.jobsNear, search: search,
                                hidden: Set(store.hiddenRoles), showHidden: showHidden, match: store.profileMatcher)
    }

    var body: some View {
        let list = shown
        List {
            Section {
                if list.isEmpty {
                    emptyState
                } else if mode == .roles {
                    ForEach(list) { posting in
                        row(posting)
                    }
                } else {
                    ForEach(companies(in: list)) { group in
                        NavigationLink {
                            CompanyRolesList(company: group.name, postings: group.roles, onSaved: onSaved)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(group.name)
                                    .font(.headline)
                                Text(companyLine(group.roles))
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.ink2)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            } header: {
                header(count: list.count)
            } footer: {
                Text("Only student roles: internships, co-ops, new grad and entry-level jobs, apprenticeships and fellowships. From company careers pages and the Simplify and Pitt CSC lists on GitHub. Postings can close at any time; you always apply on the company’s site.")
            }
        }
        .listStyle(.plain)
        .safeAreaInset(edge: .top, spacing: 0) {
            FilterBar(postings: postings, choosePlace: { choosingPlace = true })
        }
        .navigationTitle("Open student roles")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $search, prompt: "Company, role or city")
        .sheet(isPresented: $choosingPlace) {
            NearPlaceSheet(initial: store.jobsNear) { place in
                store.jobsNear = place
                store.roleFilters.place = place == nil ? .us : .near
                if place == nil && store.roleFilters.sort == .nearest { store.roleFilters.sort = .newest }
            }
        }
        .sheet(item: $detail) { posting in
            PostingDetailSheet(posting: posting, onSaved: onSaved)
        }
    }

    private func header(count: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Show", selection: $mode) {
                ForEach(Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            HStack {
                Text(count == 1 ? "1 role" : "\(count.formatted()) roles")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Spacer()
                if !store.hiddenRoles.isEmpty {
                    Button(showHidden ? "Hide hidden" : "Show \(store.hiddenRoles.count) hidden") {
                        showHidden.toggle()
                    }
                    .font(.subheadline)
                }
            }
            if mode == .roles && count > 0 {
                Text("Swipe right to save, left to hide.")
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
            }
        }
        .textCase(nil)
        .padding(.vertical, 4)
    }

    private func row(_ posting: JobPosting) -> some View {
        let hidden = store.hiddenRoles.contains(posting.id)
        return VStack(alignment: .leading, spacing: 4) {
            Button { detail = posting } label: {
                PostingRow(posting: posting, place: store.jobsNear,
                           fit: store.profileMatcher.match(posting).reasons)
            }
            .buttonStyle(.plain)
            PostingActions(posting: posting, onSaved: onSaved, onMessage: announceForVoiceOver)
                .padding(.bottom, 4)
        }
        .opacity(hidden ? 0.5 : 1)
        .swipeActions(edge: .leading) {
            if !store.hasSaved(posting) {
                Button { onSaved(posting) } label: { Label("Save", systemImage: "bookmark") }
                    .tint(Theme.kept)
            }
        }
        .swipeActions(edge: .trailing) {
            if hidden {
                Button { store.unhide(posting) } label: { Label("Unhide", systemImage: "eye") }
                    .tint(Theme.agent)
            } else {
                Button { withAnimation { store.hide(posting) } } label: { Label("Hide", systemImage: "eye.slash") }
                    .tint(.gray)
            }
        }
    }

    @ViewBuilder private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(search.isEmpty ? "No roles match these filters." : "No roles match “\(search)” with these filters.")
                .font(.headline)
            if store.roleFilters.activeCount > 0 {
                Button("Clear all filters") { store.roleFilters = RoleFilters(sort: store.roleFilters.sort, sortPicked: store.roleFilters.sortPicked) }
                    .buttonStyle(.bordered)
            }
        }
        .padding(.vertical, 12)
    }

    struct CompanyGroup: Identifiable {
        let name: String
        let roles: [JobPosting]
        var id: String { name }
    }

    private func companies(in list: [JobPosting]) -> [CompanyGroup] {
        Dictionary(grouping: list) { $0.company }
            .map { CompanyGroup(name: $0.key, roles: $0.value) }
            .sorted { $0.roles.count != $1.roles.count ? $0.roles.count > $1.roles.count
                                                        : $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func companyLine(_ roles: [JobPosting]) -> String {
        var parts = [roles.count == 1 ? "1 role" : "\(roles.count) roles"]
        if let newest = roles.compactMap({ $0.posted }).max(),
           let text = JobPosting.ago(newest) { parts.append("newest \(text)") }
        return parts.joined(separator: " · ")
    }
}

/// One company's roles, from the Companies view.
struct CompanyRolesList: View {
    let company: String
    let postings: [JobPosting]
    let onSaved: (JobPosting) -> Void

    @Environment(CareerStore.self) private var store
    @State private var detail: JobPosting?

    var body: some View {
        List(postings) { posting in
            VStack(alignment: .leading, spacing: 4) {
                Button { detail = posting } label: {
                    PostingRow(posting: posting, place: store.jobsNear, showCompany: false,
                               fit: store.profileMatcher.match(posting).reasons)
                }
                .buttonStyle(.plain)
                PostingActions(posting: posting, onSaved: onSaved, onMessage: announceForVoiceOver)
                    .padding(.bottom, 4)
            }
        }
        .listStyle(.plain)
        .navigationTitle(company)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $detail) { posting in
            PostingDetailSheet(posting: posting, onSaved: onSaved)
        }
    }
}

// MARK: - Filter bar

/// The row of filter menus pinned above the list.
struct FilterBar: View {
    let postings: [JobPosting]
    let choosePlace: () -> Void

    @Environment(CareerStore.self) private var store

    var body: some View {
        @Bindable var store = store
        let filters = store.roleFilters
        let near = store.jobsNear
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if filters.activeCount > 0 {
                    Button {
                        withAnimation { store.roleFilters = RoleFilters(sort: filters.sort, sortPicked: filters.sortPicked) }
                    } label: {
                        Label("Clear \(filters.activeCount)", systemImage: "xmark")
                    }
                    .buttonStyle(FilterPillStyle(active: true))
                }

                Menu {
                    Picker("Type", selection: $store.roleFilters.kind) {
                        Text("All types \(count(.kind, { _ in true }))").tag(RoleKind?.none)
                        ForEach(RoleKind.allCases, id: \.self) { kind in
                            Text("\(kind.name) \(count(.kind, { $0.kind == kind }))").tag(Optional(kind))
                        }
                    }
                } label: { pill(filters.kind?.name ?? "Type", active: filters.kind != nil) }

                Menu {
                    Picker("Term", selection: $store.roleFilters.term) {
                        Text("Any term").tag(String?.none)
                        // Your start term from Profile, first, for one tap.
                        if let start = profileStart {
                            Text("Your start: \(start) \(count(.term, { $0.terms.contains(start) }))").tag(Optional(start))
                        }
                        ForEach(terms.filter { $0 != profileStart }, id: \.self) { term in
                            Text("\(term) \(count(.term, { $0.terms.contains(term) }))").tag(Optional(term))
                        }
                    }
                } label: { pill(filters.term ?? "Term", active: filters.term != nil) }

                Menu {
                    Picker("Where", selection: $store.roleFilters.place) {
                        ForEach([RoleFilters.Place.anywhere, .us, .remote], id: \.self) { place in
                            Text(place.name).tag(place)
                        }
                        if near != nil {
                            Text("Within \(near?.miles ?? 25) mi of \(near?.name ?? "")").tag(RoleFilters.Place.near)
                        }
                    }
                    Button(near == nil ? "Near a city or ZIP…" : "Change city or distance…", action: choosePlace)
                } label: {
                    pill(filters.place == .near ? "Within \(near?.miles ?? 25) mi" : filters.place.name,
                         active: filters.place != RoleFilters().place)
                }

                Menu {
                    Picker("Your degree", selection: $store.roleFilters.degree) {
                        ForEach(RoleFilters.Degree.allCases, id: \.self) { Text($0.name).tag($0) }
                    }
                } label: { pill(filters.degree == .any ? "Degree" : filters.degree.name, active: filters.degree != .any) }

                if store.interestSectors.count > 1 {
                    Menu {
                        Picker("Area", selection: $store.roleFilters.area) {
                            Text("All your areas").tag(String?.none)
                            ForEach(store.interestSectors) { sector in
                                Text("\(sector.name) \(count(.area, { posting in posting.matches.contains { tag in tag.name == sector.name } }))")
                                    .tag(Optional(sector.name))
                            }
                        }
                    } label: { pill(filters.area ?? "Area", active: filters.area != nil) }
                }

                Menu {
                    Picker("Posted", selection: $store.roleFilters.posted) {
                        ForEach(RoleFilters.Posted.allCases, id: \.self) { Text($0.name).tag($0) }
                    }
                } label: { pill(filters.posted == .any ? "Posted" : filters.posted.name, active: filters.posted != .any) }

                Menu {
                    Picker("Sort", selection: Binding(
                        get: { store.roleFilters.effectiveSort },
                        set: { store.roleFilters.sort = $0; store.roleFilters.sortPicked = true }
                    )) {
                        ForEach(RoleFilters.Sort.allCases.filter { $0 != .nearest || near != nil }, id: \.self) {
                            Text($0.name).tag($0)
                        }
                    }
                } label: {
                    Label(filters.effectiveSort.name, systemImage: "arrow.up.arrow.down")
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .background(.bar)
        .onChange(of: store.roleFilters.place) { _, place in
            // "Near me" with no city yet: ask for one.
            if place == .near && store.jobsNear == nil { choosePlace() }
        }
    }

    /// Your start term from Profile, when it's a term roles list (like "Summer 2027").
    private var profileStart: String? {
        let start = store.startDate
        return terms.contains(start) ? start : nil
    }

    /// Terms in the data, in date order, most common first within a year.
    private var terms: [String] {
        var counts: [String: Int] = [:]
        for posting in postings { for term in posting.terms { counts[term, default: 0] += 1 } }
        let seasons = ["Winter": 0, "Spring": 1, "Summer": 2, "Fall": 3]
        func order(_ term: String) -> Int {
            let parts = term.split(separator: " ")
            return (Int(parts.last ?? "") ?? 0) * 10 + (seasons[String(parts.first ?? "")] ?? 0)
        }
        return counts.filter { $0.value >= 3 }.keys.sorted { order($0) < order($1) }
    }

    /// "(1,204)": how many roles a choice would show, keeping your other filters.
    private func count(_ part: RoleFilters.Part, _ test: (JobPosting) -> Bool) -> String {
        let hidden = Set(store.hiddenRoles)
        let n = postings.filter { !hidden.contains($0.id) && test($0)
            && store.roleFilters.allows($0, near: store.jobsNear, ignoring: part) }.count
        return "(\(n.formatted()))"
    }

    private func pill(_ text: String, active: Bool) -> some View {
        HStack(spacing: 4) {
            Text(text)
                .lineLimit(1)
            Image(systemName: "chevron.down")
                .font(.caption2.weight(.bold))
        }
        .modifier(FilterPillLook(active: active))
    }
}

private struct FilterPillLook: ViewModifier {
    let active: Bool

    func body(content: Content) -> some View {
        content
            .font(.subheadline.weight(active ? .semibold : .regular))
            .padding(.horizontal, 12)
            .frame(minHeight: 36)
            .foregroundStyle(active ? Theme.onAccent : Theme.ink)
            .background(active ? Theme.agent : Theme.card, in: Capsule())
            .overlay(Capsule().strokeBorder(active ? Color.clear : Theme.border))
            .contentShape(Capsule())
    }
}

private struct FilterPillStyle: ButtonStyle {
    let active: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .modifier(FilterPillLook(active: active))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

// MARK: - Rows and details

/// A short row: title, company and place, and what kind of role it is.
struct PostingRow: View {
    let posting: JobPosting
    let place: NearPlace?
    var showCompany = true
    /// Why it fits your profile, like ["Product Manager Intern", "Summer 2027"] (ProfileMatch.swift).
    var fit: [String] = []
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Two lines normally; as many as needed at the largest text sizes, so nothing is cut off.
    private var lines: Int? { typeSize.isAccessibilitySize ? nil : 2 }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(posting.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 3)
                Text([showCompany ? posting.company : nil, posting.location.isEmpty ? nil : posting.location]
                        .compactMap { $0 }.joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(lines)
                Text(meta)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(lines)
                if !fit.isEmpty {
                    Label("Fits: \(fit.joined(separator: " · "))", systemImage: "checkmark.seal")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.agent)
                        .lineLimit(lines)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }

    /// "Internship · Summer 2027 · 12 mi away · 3 days ago"
    private var meta: String {
        var parts = [posting.kind.single]
        if let term = posting.terms.first { parts.append(term) }
        if let applyBy = posting.applyByText { parts.append(applyBy) }
        if let distance = posting.distanceText(from: place) { parts.append(distance) }
        if let posted = posting.posted, let text = JobPosting.ago(posted) { parts.append(text) }
        return parts.joined(separator: " · ")
    }
}

// MARK: - Save and Applied buttons

/// The two buttons under each open role:
/// - Save (bookmark): empty until you tap it, then filled, and the role is in your tracker as Saved.
///   Tap again to take it out (only while it's still Saved).
/// - Applied: marks it as applied (saving it first if needed), so it counts toward this week.
///   Tap again to undo. Once it's past Applied (Interview, Offer), it shows that stage instead.
struct PostingActions: View {
    let posting: JobPosting
    let onSaved: (JobPosting) -> Void
    let onMessage: (String) -> Void

    @Environment(CareerStore.self) private var store

    var body: some View {
        let stage = store.application(for: posting)?.stage
        HStack(spacing: 8) {
            Button {
                withAnimation {
                    if stage == .saved {
                        store.unsave(posting)
                        onMessage("Removed from your tracker.")
                    } else {
                        onSaved(posting)
                    }
                }
            } label: {
                Label(stage == nil ? "Save" : "Saved", systemImage: stage == nil ? "bookmark" : "bookmark.fill")
            }
            .buttonStyle(SelectableChipStyle(selected: stage != nil))
            // Past Saved, removing it here would lose the application; do that from its card instead.
            .disabled(stage != nil && stage != .saved)
            .accessibilityLabel(stage == nil ? "Save" : "Saved")
            .accessibilityAddTraits(stage == nil ? [] : .isSelected)
            .accessibilityHint(stage == nil ? "Adds this role to your tracker"
                               : stage == .saved ? "Takes it out of your tracker" : "")

            Button {
                withAnimation {
                    if stage == .applied {
                        store.unmarkApplied(posting)
                        onMessage("Moved back to Saved.")
                    } else {
                        onMessage(store.markApplied(posting))
                    }
                }
            } label: {
                Label(appliedTitle(stage), systemImage: isAppliedOrLater(stage) ? "checkmark.circle.fill" : "checkmark.circle")
            }
            .buttonStyle(SelectableChipStyle(selected: isAppliedOrLater(stage)))
            .disabled(isAppliedOrLater(stage) && stage != .applied)
            .accessibilityLabel(appliedTitle(stage))
            .accessibilityAddTraits(isAppliedOrLater(stage) ? .isSelected : [])
            .accessibilityHint(stage == .applied ? "Moves it back to Saved"
                               : isAppliedOrLater(stage) ? "" : "Marks this role as applied")

            Spacer(minLength: 0)
        }
        .font(.subheadline)
    }

    private func isAppliedOrLater(_ stage: Stage?) -> Bool {
        stage == .applied || stage == .interview || stage == .offer || stage == .closed
    }

    private func appliedTitle(_ stage: Stage?) -> String {
        switch stage {
        case .applied: return "Applied"
        case .interview, .offer, .closed: return stage?.name ?? "Applied"
        default: return "Mark applied"
        }
    }
}

/// Has VoiceOver read a message aloud. Used where there's no toast to show it. Without VoiceOver, does nothing.
func announceForVoiceOver(_ message: String) {
    guard !message.isEmpty else { return }
    Task { @MainActor in
        try? await Task.sleep(for: .milliseconds(300))
        AccessibilityNotification.Announcement(message).post()
    }
}

/// Everything about one role, with Apply, Save and Hide.
struct PostingDetailSheet: View {
    let posting: JobPosting
    let onSaved: (JobPosting) -> Void

    @Environment(CareerStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var tailoringID: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(posting.title)
                            .font(.title3.bold())
                        Text(posting.company)
                            .font(.headline)
                            .foregroundStyle(Theme.ink2)
                        MatchTags(tags: posting.matches)
                    }
                    .padding(.vertical, 4)
                }
                let fit = store.profileMatcher.match(posting).reasons
                if !fit.isEmpty {
                    Section {
                        ForEach(fit, id: \.self) { reason in
                            Label(reason, systemImage: "checkmark.seal")
                                .foregroundStyle(Theme.ink)
                        }
                    } header: {
                        Text("Why it fits your profile")
                    } footer: {
                        Text("From the roles, start date, locations and skills on your Career Profile.")
                    }
                }
                Section {
                    LabeledContent("Type", value: posting.kind.single)
                    if !posting.terms.isEmpty {
                        LabeledContent("Term", value: posting.terms.joined(separator: ", "))
                    }
                    LabeledContent("Location", value: posting.location.isEmpty ? "Not listed" : posting.location)
                    if let distance = posting.distanceText(from: store.jobsNear) {
                        LabeledContent("Distance", value: distance)
                    }
                    if !posting.degrees.isEmpty {
                        LabeledContent("Degrees", value: posting.degrees.map { Self.degreeName($0) }.joined(separator: ", "))
                    }
                    if let posted = posting.posted {
                        LabeledContent("Posted", value: posted.formatted(date: .abbreviated, time: .omitted))
                    }
                    if let applyBy = posting.applyBy {
                        LabeledContent("Apply by", value: applyBy.formatted(date: .abbreviated, time: .omitted))
                    }
                }
                Section {
                    if let url = posting.url.safeWebLink {
                        Link(destination: url) {
                            Label("Apply on \(posting.company)’s site", systemImage: "arrow.up.right.square")
                        }
                    }
                    if store.hasSaved(posting) {
                        Label("Saved to your tracker", systemImage: "bookmark.fill")
                            .foregroundStyle(Theme.kept)
                    } else {
                        Button {
                            onSaved(posting)
                        } label: {
                            Label("Save to tracker", systemImage: "bookmark")
                        }
                    }
                    // Tailoring works on a role in your tracker, so it's saved first if needed.
                    Button {
                        if !store.hasSaved(posting) { onSaved(posting) }
                        tailoringID = store.application(for: posting)?.id
                    } label: {
                        Label("Tailor my resume for this role", systemImage: "doc.text.magnifyingglass")
                    }
                    if store.hiddenRoles.contains(posting.id) {
                        Button {
                            store.unhide(posting)
                        } label: {
                            Label("Show this role again", systemImage: "eye")
                        }
                    } else {
                        Button(role: .destructive) {
                            store.hide(posting)
                            dismiss()
                        } label: {
                            Label("Not interested, hide it", systemImage: "eye.slash")
                        }
                    }
                } footer: {
                    Text("Postings can close at any time. You always apply on the company’s own site.")
                }
            }
            .navigationTitle("Role")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: Binding(get: { tailoringID.map(TailorTarget.init) }, set: { tailoringID = $0?.id })) { target in
                TailorSheet(applicationID: target.id)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private static func degreeName(_ id: String) -> String {
        RoleFilters.Degree(rawValue: id)?.name ?? id
    }
}

/// A tracker entry to tailor the resume for, as a sheet item.
struct TailorTarget: Identifiable { let id: String }
