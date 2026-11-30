import SwiftUI

// How Apple Intelligence shows up on screen. Same rules everywhere:
// - It's clearly labeled (AILabel), so AI text is never mistaken for the event's own words.
// - It never blocks anything: the page works while it's thinking, with a placeholder in its spot.
// - If it can't run, the AI part quietly steps aside, and the rest of the page still works.

// MARK: - Top picks (Discover)

enum TopPicksState: Equatable {
    case loading
    case ready(TopPicksResult)
    case failed
}

/// "Recommended for you": three events Apple Intelligence chose from your matches, each with a short
/// reason, as compact cards you swipe through sideways (they used to be stacked, which took a lot of
/// the screen).
struct TopPicksCard: View {
    let state: TopPicksState
    /// Looks up an event by id, to show its title and date.
    let event: (Int) -> MatchedEvent?
    let onRefresh: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Narrow enough that the next card peeks in, so it's clear you can swipe.
    private var cardWidth: CGFloat { typeSize.isAccessibilitySize ? 300 : 240 }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Recommended for you")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    AILabel()
                }
                Spacer()
                if state != .loading {
                    Button(action: onRefresh) {
                        Image(systemName: "arrow.clockwise")
                            .font(.subheadline.weight(.semibold))
                            .frame(width: 44, height: 44)
                    }
                    .foregroundStyle(Theme.agent)
                    .accessibilityLabel("Recommend again")
                }
            }

            switch state {
            case .loading:
                cards { ForEach(0..<3, id: \.self) { _ in placeholderCard } }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Loading recommendations")
            case .ready(let result):
                cards {
                    ForEach(result.picks, id: \.eventID) { pick in
                        if let match = event(pick.eventID) {
                            NavigationLink(value: match.event.id) {
                                pickCard(match: match, reason: pick.reason)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            case .failed:
                Text("Couldn’t recommend events right now. Tap ↻ to try again, or pick a day below.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
            }
        }
    }

    /// A row that scrolls sideways and stops on each card.
    private func cards<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(alignment: .top, spacing: 10) {
                content()
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        // Lets the cards run to the screen's edge instead of stopping at the page's padding.
        .scrollClipDisabled()
    }

    private func pickCard(match: MatchedEvent, reason: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(match.event.whenText)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.agent)
            Text(match.event.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
            Text(reason)
                .font(.caption)
                .foregroundStyle(Theme.ink2)
                .multilineTextAlignment(.leading)
                .lineLimit(typeSize.isAccessibilitySize ? nil : 3)
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(width: cardWidth, alignment: .leading)
        .frame(minHeight: 120, alignment: .top)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))
        .contentShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }

    /// A gray card where a recommendation will appear.
    private var placeholderCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Tue, Dec 2 · 4:00 PM").font(.caption)
            Text("An event title that takes up a line").font(.subheadline)
            Text("Why it fits you, in a short sentence or two").font(.caption)
        }
        .padding(12)
        .frame(width: cardWidth, alignment: .leading)
        .frame(minHeight: 120, alignment: .top)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
        .redacted(reason: .placeholder)
    }
}

// MARK: - Event brief (event page)

enum BriefState: Equatable {
    case loading
    case ready(EventBriefResult)
    case failed(String)
    case unavailable(String)
}

/// "Career Pilot AI": the short version of an event. Condensed to start, a few lines of what it is,
/// so the page stays short; "Show more" adds why it fits you, what you'd get from it, and a question
/// to ask. Shown above Stanford's full description.
struct EventBriefCard: View {
    let state: BriefState
    let onRetry: () -> Void
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Label("Career Pilot AI", systemImage: "sparkles")
                    .font(.headline)
                    .foregroundStyle(Theme.agent)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                // Which AI wrote it, small, so it's still clearly labeled.
                Text(CloudAI.sourceName)
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
            }

            switch state {
            case .loading:
                VStack(alignment: .leading, spacing: 6) {
                    Text(CloudAI.isOn ? "Summarizing this event…" : "Summarizing this event on your iPhone…")
                        .foregroundStyle(Theme.ink2)
                    Text("A two sentence summary of what happens at the event goes here for now.")
                }
                .font(.subheadline)
                .redacted(reason: .placeholder)
                .accessibilityLabel("Loading summary")

            case .ready(let brief):
                Text(brief.summary)
                    .font(.subheadline)
                    .lineLimit(expanded ? nil : 3)
                    .fixedSize(horizontal: false, vertical: true)
                if expanded {
                    details(brief)
                }
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() }
                } label: {
                    Label(expanded ? "Show less" : "Show more", systemImage: expanded ? "chevron.up" : "chevron.down")
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                }
                .accessibilityHint(expanded ? "Hides the details"
                                            : "Why it fits you, what you’d get from it, and a question to ask")

            case .failed(let reason):
                Text("Couldn’t summarize this one. The full description is below.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                Text("Reason: \(reason)")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                    .textSelection(.enabled)
                Button("Try again", action: onRetry)
                    .buttonStyle(.bordered)

            case .unavailable(let reason):
                Text(reason)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.agentSoft, in: RoundedRectangle(cornerRadius: 16))
    }

    /// The rest, after Show more.
    private func details(_ brief: EventBriefResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            section("Why it’s for you", systemImage: "person.fill.checkmark") {
                Text(brief.whyForYou)
            }
            section("What you could get out of it", systemImage: "checklist") {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(brief.takeaways, id: \.self) { item in
                        Label(item, systemImage: "checkmark.circle")
                            .labelStyle(TakeawayLabelStyle())
                    }
                }
            }
            section("A question to ask", systemImage: "questionmark.bubble") {
                Text("“\(brief.questionToAsk)”")
                    .italic()
            }
            Text(CloudAI.isOn ? "Written by Career Pilot’s cloud AI (or Apple Intelligence if it was unreachable). Check the details below before you go." : "Written on your iPhone by Apple Intelligence. Check the details below before you go.")
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
        }
        .font(.subheadline)
    }

    private func section(_ title: String, systemImage: String,
                         @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.agent)
            content()
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// A check icon lined up with the first line of a wrapping takeaway.
private struct TakeawayLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            configuration.icon
                .foregroundStyle(Theme.kept)
            configuration.title
        }
    }
}
