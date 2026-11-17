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

/// "Top picks for you": three events Apple Intelligence chose from your matches, with reasons.
struct TopPicksCard: View {
    let state: TopPicksState
    /// Looks up an event by id, to show its title and date.
    let event: (Int) -> MatchedEvent?
    let onRefresh: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Top picks for you")
                        .font(.title3.bold())
                    AILabel()
                }
                Spacer()
                if state != .loading {
                    Button(action: onRefresh) {
                        Image(systemName: "arrow.clockwise")
                            .font(.body.weight(.semibold))
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Pick again")
                }
            }

            switch state {
            case .loading:
                placeholder
            case .ready(let result):
                if !result.headline.isEmpty {
                    Text(result.headline)
                        .font(.body)
                        .foregroundStyle(Theme.ink2)
                }
                ForEach(Array(result.picks.enumerated()), id: \.element.eventID) { index, pick in
                    if let match = event(pick.eventID) {
                        NavigationLink(value: match.event.id) {
                            pickRow(number: index + 1, match: match, reason: pick.reason)
                        }
                        .buttonStyle(.plain)
                    }
                }
            case .failed:
                Text("Couldn’t pick events right now. Tap ↻ to try again, or browse everything below.")
                    .foregroundStyle(Theme.ink2)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.agentSoft, in: RoundedRectangle(cornerRadius: 20))
    }

    private func pickRow(number: Int, match: MatchedEvent, reason: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(Theme.solid, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(match.event.title)
                    .font(.headline)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                Text(match.event.whenText)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                Text(reason)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.ink2)
                .padding(.top, 8)
                .accessibilityHidden(true)
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
        .contentShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }

    /// Gray bars where the picks will appear, so it's clear something is on its way.
    private var placeholder: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Reading this week’s events for you…")
                .foregroundStyle(Theme.ink2)
            ForEach(0..<3, id: \.self) { _ in
                VStack(alignment: .leading, spacing: 6) {
                    Text("An event title that takes up a line")
                        .font(.headline)
                    Text("Why it fits you, in a short sentence")
                        .font(.subheadline)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                .redacted(reason: .placeholder)
            }
        }
        .accessibilityLabel("Loading top picks")
    }
}

// MARK: - Event brief (event page)

enum BriefState: Equatable {
    case loading
    case ready(EventBriefResult)
    case failed(String)
    case unavailable(String)
}

/// The short version of an event: what it is, why it fits you, what you'd get from it,
/// and a question to ask. Shown above Stanford's full description.
struct EventBriefCard: View {
    let state: BriefState
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("The short version")
                    .font(.title3.bold())
                Spacer()
                AILabel()
            }

            switch state {
            case .loading:
                VStack(alignment: .leading, spacing: 8) {
                    Text(HermesAgent.isOn ? "Summarizing this event…" : "Summarizing this event on your iPhone…")
                        .foregroundStyle(Theme.ink2)
                    Text("A two sentence summary of what happens at the event goes here for now.")
                    Text("Why it fits you goes here.")
                }
                .redacted(reason: .placeholder)
                .accessibilityLabel("Loading summary")

            case .ready(let brief):
                Text(brief.summary)
                    .fixedSize(horizontal: false, vertical: true)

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
                Text(HermesAgent.isOn ? "Written by Career Pilot’s cloud AI (or Apple Intelligence if it was unreachable). Check the details below before you go." : "Written on your iPhone by Apple Intelligence. Check the details below before you go.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)

            case .failed(let reason):
                Text("Couldn’t summarize this one. The full description is below.")
                    .foregroundStyle(Theme.ink2)
                Text("Reason: \(reason)")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                    .textSelection(.enabled)
                Button("Try again", action: onRetry)
                    .buttonStyle(.bordered)

            case .unavailable(let reason):
                Text(reason)
                    .foregroundStyle(Theme.ink2)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.agentSoft, in: RoundedRectangle(cornerRadius: 20))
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
