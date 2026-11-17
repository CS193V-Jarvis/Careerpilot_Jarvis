import SwiftUI

// "Open roles for you" on the Jobs tab: real student postings from company careers pages
// (see JobPostings.swift), with a full list you can search and filter.

enum OpenRolesState: Equatable {
    case loading
    case ready([JobPosting])
    case failed
}

/// The few newest roles, with a link to all of them.
struct OpenRolesSection: View {
    let state: OpenRolesState
    let onRetry: () -> Void
    let onEditInterests: () -> Void
    let onSaved: (JobPosting) -> Void

    @Environment(CareerStore.self) private var store
    @State private var choosingPlace = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    SectionTitle("Open roles for you")
                    Text("Student roles only: internships, co-ops and new grad jobs, live from company careers pages")
                        .fixedSize(horizontal: false, vertical: true)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                Spacer()
                Button("Edit interests", action: onEditInterests)
                    .font(.subheadline)
            }
            if !store.interests.isEmpty {
                NearPlaceButton(place: store.jobsNear) { choosingPlace = true }
            }

            if store.interests.isEmpty {
                Text("Pick the areas you’re interested in, and I’ll find open internships and new grad roles in them.")
                    .foregroundStyle(Theme.ink2)
                    .card()
            } else {
                switch state {
                case .loading:
                    ForEach(0..<2, id: \.self) { _ in
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Company name")
                                .font(.headline)
                            Text("Software Engineering Intern, Summer 2027\nCity, State · Posted 3 days ago")
                                .font(.subheadline)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .redacted(reason: .placeholder)
                        .card()
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Loading open roles")

                case .failed:
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Couldn’t load open roles. Check your connection and try again.")
                            .foregroundStyle(Theme.ink2)
                        Button("Try again", action: onRetry)
                            .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()

                case .ready(let all):
                    let place = store.jobsNear
                    let usingPlace = place?.miles != nil
                    let near = OpenRolesList.sorted(all.filter { $0.isNear(place) }, near: place)
                    let preview = usingPlace ? near : (all.filter(\.isInUS).isEmpty ? all : all.filter(\.isInUS))
                    if all.isEmpty {
                        Text("No open student roles in your areas right now. Try adding more interests, or check back in a few days.")
                            .foregroundStyle(Theme.ink2)
                            .card()
                    } else {
                        if near.isEmpty, let place, let miles = place.miles {
                            Text("No roles in your areas within \(miles) mi of \(place.name) right now. Try a bigger distance.")
                                .foregroundStyle(Theme.ink2)
                                .card()
                        }
                        ForEach(preview.prefix(3)) { posting in
                            PostingCard(posting: posting, place: place, saved: store.hasSaved(posting)) {
                                onSaved(posting)
                            }
                        }
                        NavigationLink {
                            OpenRolesList(postings: all, picks: store.interestSectors, onSaved: onSaved)
                        } label: {
                            Label(usingPlace ? "See all \(near.count) roles near you" : "See all \(all.count) open roles",
                                  systemImage: "list.bullet")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                    }
                }
            }
        }
        .sheet(isPresented: $choosingPlace) {
            NearPlaceSheet(initial: store.jobsNear) { store.jobsNear = $0 }
        }
    }
}

/// One real posting: who, what, where, and buttons to apply or save it.
struct PostingCard: View {
    let posting: JobPosting
    var place: NearPlace? = nil
    let saved: Bool
    let onSave: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            MatchTags(tags: posting.matches)
            Text(posting.company)
                .font(.headline)
            Text(posting.title)
                .fixedSize(horizontal: false, vertical: true)
            Text([posting.location, posting.distanceText(from: place), posting.postedText]
                    .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "))
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Link(destination: posting.url) {
                    Label("Apply", systemImage: "arrow.up.right.square")
                }
                .buttonStyle(.borderedProminent)
                .accessibilityHint("Opens the posting on \(posting.company)’s careers page")

                if saved {
                    Label("Saved", systemImage: "checkmark")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.kept)
                        .frame(minHeight: 44)
                } else {
                    Button(action: onSave) {
                        Label("Save to tracker", systemImage: "plus")
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

/// Every open role, with search, an area filter, and either "near you" or a US-only switch.
struct OpenRolesList: View {
    let postings: [JobPosting]
    let picks: [InterestSector]
    let onSaved: (JobPosting) -> Void

    @Environment(CareerStore.self) private var store
    @State private var search = ""
    @State private var area: String?
    @State private var usOnly = true
    @State private var choosingPlace = false

    private var usingPlace: Bool { store.jobsNear?.miles != nil }

    private var shown: [JobPosting] {
        let place = store.jobsNear
        let list = postings.filter { posting in
            posting.isNear(place)
                && (usingPlace || !usOnly || posting.isInUS)
                && (area == nil || posting.matches.contains { $0.name == area })
                && (search.isEmpty || "\(posting.company) \(posting.title) \(posting.location)"
                        .localizedCaseInsensitiveContains(search))
        }
        return Self.sorted(list, near: place)
    }

    /// Nearest first when a distance is set (remote roles after), otherwise newest first as sent.
    static func sorted(_ list: [JobPosting], near place: NearPlace?) -> [JobPosting] {
        guard let place, place.miles != nil else { return list }
        let distances = Dictionary(list.map { ($0.id, $0.milesAway(from: place) ?? .infinity) }) { first, _ in first }
        return list.sorted { (distances[$0.id] ?? .infinity) < (distances[$1.id] ?? .infinity) }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    NearPlaceButton(place: store.jobsNear) { choosingPlace = true }
                    if !usingPlace {
                        Toggle("In the US only", isOn: $usOnly)
                            .frame(minHeight: 44)
                    }
                }
                .card()
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        Button("All areas") { area = nil }
                            .buttonStyle(SelectableChipStyle(selected: area == nil))
                        ForEach(picks) { pick in
                            Button(pick.name) { area = pick.name }
                                .buttonStyle(SelectableChipStyle(selected: area == pick.name))
                        }
                    }
                }
                Text(shown.count == 1 ? "1 student role" : "\(shown.count) student roles")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                if shown.isEmpty {
                    Text(usingPlace ? "Nothing matches near you. Try another area or a bigger distance."
                                    : "Nothing matches. Try another area, or turn off “In the US only”.")
                        .foregroundStyle(Theme.ink2)
                        .card()
                }
                ForEach(shown) { posting in
                    PostingCard(posting: posting, place: store.jobsNear, saved: store.hasSaved(posting)) {
                        onSaved(posting)
                    }
                }
                Text("Only student roles are shown: internships, co-ops, new grad and entry-level jobs, apprenticeships and fellowships. Senior roles are left out. Roles come from company careers pages and from the Simplify and Pitt CSC internship and new grad lists on GitHub. Postings can close at any time. You always apply on the company’s site.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Open student roles")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $search, prompt: "Company, role or city")
        .sheet(isPresented: $choosingPlace) {
            NearPlaceSheet(initial: store.jobsNear) { store.jobsNear = $0 }
        }
    }
}
