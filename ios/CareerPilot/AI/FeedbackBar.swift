import SwiftUI

// "Was this helpful?" under an AI answer: 👍, or 👎 and one of a few fixed reasons. Each tap is
// saved with the student's data and can teach the AI a lesson (Shared/AILearning.swift).
// Hidden when the student turned learning off in Profile.

struct FeedbackBar: View {
    let feature: AIFeature
    @Environment(CareerStore.self) private var store
    @State private var answered: Bool?
    @State private var reason: FeedbackReason?

    var body: some View {
        if store.learning.isOn {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Text(answered == nil ? "Helpful?" : thanks)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                    Spacer(minLength: 0)
                    if answered == nil {
                        thumb(up: true)
                        thumb(up: false)
                    }
                }
                if answered == false && reason == nil {
                    // A fixed list, so feedback never holds free text.
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(FeedbackReason.allCases) { r in
                                Button(r.name) { give(false, r) }
                                    .font(.footnote)
                                    .buttonStyle(.bordered)
                            }
                        }
                    }
                }
            }
        }
    }

    private var thanks: String {
        switch (answered, reason) {
        case (true, _): "Thanks!"
        case (false, nil): "What was wrong?"
        default: "Thanks. Career Pilot learns from this (Profile → What Career Pilot remembers)."
        }
    }

    private func thumb(up: Bool) -> some View {
        Button {
            if up { give(true, nil) } else { answered = false }
        } label: {
            Image(systemName: up ? "hand.thumbsup" : "hand.thumbsdown")
                .frame(width: 44, height: 44)
        }
        .foregroundStyle(Theme.ink2)
        .accessibilityLabel(up ? "Helpful" : "Not helpful")
    }

    private func give(_ helpful: Bool, _ why: FeedbackReason?) {
        answered = helpful
        reason = why
        store.recordFeedback(feature, helpful: helpful, reason: why)
    }
}
