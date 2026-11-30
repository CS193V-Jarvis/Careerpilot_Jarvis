import SwiftUI

// One event's page: the key facts at the top, Apple Intelligence's short version,
// then Stanford's full description and a button to the event's own page (to register or RSVP).
// After registering there, "I registered" marks it, and any registered event at the same time is
// named, like Navigate does for classes (Events/RegisteredEvents.swift, issue #163).

struct EventDetailView: View {
    let match: MatchedEvent
    @Environment(CareerStore.self) private var store
    @State private var brief: BriefState = .loading
    @State private var showingFullDescription = false

    private var event: CampusEvent { match.event }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                photo
                VStack(alignment: .leading, spacing: 10) {
                    if let kind = event.kind {
                        Text(kind.uppercased())
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.ink2)
                    }
                    Text(event.title)
                        .font(.title2.bold())
                        .fixedSize(horizontal: false, vertical: true)
                    MatchTags(tags: Array(match.matches.prefix(3)))
                }
                facts
                overlapWarning
                EventBriefCard(state: brief) { Task { await loadBrief() } }
                description
                if let url = event.url {
                    Link(destination: url) {
                        Label("Open on Stanford Events", systemImage: "arrow.up.right.square")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.solid)
                    Text("Register, RSVP or get directions on the event’s page.")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                        .frame(maxWidth: .infinity)
                }
                registeredCheckbox
            }
            .padding(20)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let url = event.url {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: url)
                }
            }
        }
        .task(id: event.id) { await loadBrief() }
    }

    // MARK: Registered

    /// A checkbox you tick after registering on Stanford's site. The app can't see the real
    /// registration, so it says so.
    private var registeredCheckbox: some View {
        let registered = store.isRegistered(event)
        return Button {
            withAnimation { store.toggleRegistered(event) }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: registered ? "checkmark.square.fill" : "square")
                    .font(.title2)
                    .foregroundStyle(Theme.agent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(registered ? "Registered" : "I registered")
                        .font(.headline)
                    Text(registered ? "It shows with a ✓ on Discover. Tap to undo."
                                    : "Tick this after you register on the event’s page, so Discover marks it and points out clashes.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .card()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("I registered")
        .accessibilityValue(registered ? "Checked" : "Not checked")
        .accessibilityAddTraits(registered ? .isSelected : [])
        .accessibilityHint(registered ? "Unmarks this event" : "Marks this event as registered")
    }

    /// Registered events at the same time. Before you tick "I registered", it's a heads-up.
    @ViewBuilder
    private var overlapWarning: some View {
        let clashes = store.overlaps(with: event)
        if !clashes.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Label(store.isRegistered(event) ? "Overlaps with another event you registered for"
                                                : "You’re registered for something at the same time",
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.awake)
                ForEach(clashes) { other in
                    Text("\(other.title) · \(other.timeText)")
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.awakeSoft, in: RoundedRectangle(cornerRadius: 14))
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder
    private var photo: some View {
        if let url = event.photoURL {
            AsyncImage(url: url) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                Theme.line
            }
            .frame(maxWidth: .infinity)
            .frame(height: 180)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .accessibilityHidden(true)
        }
    }

    private var facts: some View {
        VStack(alignment: .leading, spacing: 12) {
            fact(event.whenText, systemImage: "calendar")
            fact(event.place, systemImage: event.format == .online ? "video" : "mappin.and.ellipse")
            fact(event.format.rawValue, systemImage: "person.2")
            if event.isFree {
                fact("Free", systemImage: "tag")
            }
        }
        .card()
    }

    private func fact(_ text: String, systemImage: String) -> some View {
        Label {
            Text(text).fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: systemImage)
                .foregroundStyle(Theme.agent)
                .frame(width: 24)
        }
    }

    @ViewBuilder
    private var description: some View {
        if !event.details.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("About this event")
                    .font(.title3.bold())
                Text(event.details)
                    .lineLimit(showingFullDescription ? nil : 6)
                    .fixedSize(horizontal: false, vertical: true)
                Button(showingFullDescription ? "Show less" : "Show more") {
                    withAnimation { showingFullDescription.toggle() }
                }
                .font(.subheadline.weight(.semibold))
            }
        }
    }

    private func loadBrief() async {
        guard case .available = CareerAI.availability else {
            if case .unavailable(let reason) = CareerAI.availability { brief = .unavailable(reason) }
            return
        }
        brief = .loading
        do {
            brief = .ready(try await CareerAI.brief(for: event, interests: store.interestSectors.map(\.name)))
        } catch {
            print("[EventBrief] \(CareerAI.describe(error)) | \(String(reflecting: error))")
            brief = .failed(CareerAI.describe(error))
        }
    }
}
