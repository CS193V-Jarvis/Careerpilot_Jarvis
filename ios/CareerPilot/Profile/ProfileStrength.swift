import SwiftUI

// "Profile 60% complete": a short checklist at the top of the Career Profile, so a new profile
// guides you instead of starting blank. The button always offers the next thing to add.

/// Which editor a checklist step opens.
enum ProfileEditor: String, Identifiable {
    case basics, lookingFor, education, skills, strengths, wants, interests
    var id: String { rawValue }
}

struct ProfileStep: Identifiable {
    let id: String
    let done: Bool
    /// What's left, like "Add 2 more skills".
    let todo: String
    let editor: ProfileEditor
}

extension CareerStore {
    var profileSteps: [ProfileStep] {
        let skillsLeft = max(0, 3 - skills.count)
        let strengthsLeft = max(0, 2 - strengths.count)
        let wantsLeft = max(0, 2 - wants.count)
        return [
            ProfileStep(id: "headline", done: !headline.isEmpty, todo: "Add a headline", editor: .basics),
            ProfileStep(id: "goal", done: !goalTitle.isEmpty, todo: "Set your career goal", editor: .basics),
            ProfileStep(id: "interests", done: interests.count >= InterestCatalog.minimumPicks,
                        todo: "Pick your interests", editor: .interests),
            ProfileStep(id: "roles", done: !roles.isEmpty, todo: "Pick the roles you want", editor: .lookingFor),
            ProfileStep(id: "where", done: !locations.isEmpty, todo: "Pick where you want to work", editor: .lookingFor),
            ProfileStep(id: "start", done: !startDate.isEmpty, todo: "Pick when you want to start", editor: .lookingFor),
            // Any answer counts, including "Not in school".
            ProfileStep(id: "education", done: education.level != nil, todo: "Add your education (or say you’re not in school)",
                        editor: .education),
            ProfileStep(id: "skills", done: skillsLeft == 0,
                        todo: skillsLeft == 1 ? "Add 1 more skill" : "Add \(skillsLeft) more skills", editor: .skills),
            ProfileStep(id: "strengths", done: strengthsLeft == 0,
                        todo: strengthsLeft == 1 ? "Add 1 more strength" : "Add \(strengthsLeft) strengths",
                        editor: .strengths),
            ProfileStep(id: "wants", done: wantsLeft == 0, todo: "Say what you want from your next role", editor: .wants),
        ]
    }
}

struct ProfileStrengthCard: View {
    let steps: [ProfileStep]
    let open: (ProfileEditor) -> Void

    private var doneCount: Int { steps.filter(\.done).count }
    private var percent: Int { steps.isEmpty ? 100 : Int((Double(doneCount) / Double(steps.count) * 100).rounded()) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(percent == 100 ? "Your profile is complete" : "Profile \(percent)% complete")
                    .font(.headline)
                Spacer()
                Text("\(doneCount) of \(steps.count)")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                    .monospacedDigit()
            }
            ProgressView(value: Double(doneCount), total: Double(max(steps.count, 1)))
                .tint(percent == 100 ? Theme.kept : Theme.agent)
            if let next = steps.first(where: { !$0.done }) {
                Button {
                    open(next.editor)
                } label: {
                    HStack {
                        Text("Next: \(next.todo)")
                            .fontWeight(.semibold)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.bold))
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.agent)
                Text("A fuller profile means better job picks, cover letters and interview prep.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            } else {
                Text("Career Pilot has what it needs to pick roles and tailor your applications.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
        }
        .card()
        .accessibilityElement(children: .contain)
    }
}
