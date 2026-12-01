import SwiftUI

// One event's page, arranged so what you act on is on the first screen without scrolling:
//   the title and key facts (two short lines), Open on Stanford Events (to register or RSVP) and
//   "I registered" right under it, any clash with another registered event, Career Pilot AI's short
//   version (a few lines, with Show more), then Stanford's full description.
// "I registered" marks the event, and any registered event at the same time is named, like Navigate
// does for classes (Events/RegisteredEvents.swift, issue #163).

struct EventDetailView: View {
    let match: MatchedEvent
    @Environment(CareerStore.self) private var store
    @State private var brief: BriefState = .loading
    @State private var showingFullDescription = false

    @Environment(\.dismiss) private var dismiss

    private var event: CampusEvent { match.event }
    private var tagNames: [String] { match.matches.map(\.name) }
    private var savedEvent: SavedEvent { SavedEvent(id: event.id, title: event.title, start: event.start, url: event.url) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                photo
                VStack(alignment: .leading, spacing: 6) {
                    if let kind = event.kind {
                        Text(kind.uppercased())
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.ink2)
                    }
                    Text(event.title)
                        .font(.title3.bold())
                        .fixedSize(horizontal: false, vertical: true)
                    facts
                }
                actions
                overlapWarning
                EventBriefCard(state: brief) { Task { await loadBrief() } }
                description
            }
            .padding(16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    store.toggleSaved(savedEvent, tags: tagNames, kind: event.kind)
                } label: {
                    Label(store.isSaved(event.id) ? "Saved" : "Save",
                          systemImage: store.isSaved(event.id) ? "bookmark.fill" : "bookmark")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if let url = event.url?.safeWebLink {
                        ShareLink(item: url)
                    }
                    Button {
                        store.hideEvent(event.id, tags: tagNames, kind: event.kind)
                        dismiss()
                    } label: {
                        Label("Not for me", systemImage: "hand.thumbsdown")
                    }
                } label: {
                    Label("More", systemImage: "ellipsis.circle")
                }
            }
        }
        .task(id: event.id) {
            // Memory: opening an event counts its tags once (Profile → What Career Pilot remembers).
            store.rememberOpened(tags: tagNames, kind: event.kind, eventID: event.id)
            await loadBrief()
        }
    }

    // MARK: Register

    /// Open on Stanford Events (to register or RSVP), with "I registered" right under it, so both are
    /// on the first screen.
    private var actions: some View {
        VStack(spacing: 8) {
            // https only (Shared/SafeLinks.swift), like every other link the app opens.
            if let url = event.url?.safeWebLink {
                Link(destination: url) {
                    Label("Register on Stanford Events", systemImage: "arrow.up.right.square")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.agent)
                .foregroundStyle(Theme.onAccent)
                .accessibilityHint("Opens the event’s page to register, RSVP or get directions")
            }
            registeredCheckbox
        }
    }

    /// A checkbox you tick after registering on Stanford's site. The app can't see the real
    /// registration, so the line under it says so.
    private var registeredCheckbox: some View {
        let registered = store.isRegistered(event)
        return Button {
            withAnimation { store.toggleRegistered(event) }
        } label: {
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: registered ? "checkmark.square.fill" : "square")
                    .font(.title3)
                    .foregroundStyle(Theme.agent)
                VStack(alignment: .leading, spacing: 1) {
                    Text(registered ? "Registered" : "I registered")
                        .font(.subheadline.weight(.semibold))
                    Text(registered ? "Marked on Discover. Tap to undo." : "Tick after you register, to mark it on Discover.")
                        .font(.caption)
                        .foregroundStyle(Theme.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 48)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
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
            // Short, so the buttons below still fit on the first screen.
            .frame(height: 120)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .accessibilityHidden(true)
        }
    }

    /// The key facts in two short lines: when, and where · how · Free.
    private var facts: some View {
        let more = [event.place.isEmpty ? nil : event.place,
                    event.format == .inPerson ? nil : event.format.rawValue,
                    event.isFree ? "Free" : nil].compactMap { $0 }
        return VStack(alignment: .leading, spacing: 4) {
            fact(event.whenText, systemImage: "calendar")
            if !more.isEmpty {
                fact(more.joined(separator: " · "),
                     systemImage: event.format == .online ? "video" : "mappin.and.ellipse")
            }
        }
        .font(.subheadline)
        .foregroundStyle(Theme.ink2)
    }

    private func fact(_ text: String, systemImage: String) -> some View {
        Label {
            Text(text).fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: systemImage)
                .foregroundStyle(Theme.agent)
                .frame(width: 20)
        }
    }

    @ViewBuilder
    private var description: some View {
        if !event.details.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("About this event")
                    .font(.headline)
                Text(event.details)
                    .lineLimit(showingFullDescription ? nil : 4)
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
