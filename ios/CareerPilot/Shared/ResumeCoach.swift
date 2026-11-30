import Foundation

// "Make it stronger" on the Resume page, without AI: a stronger version of a resume line and what
// it's still missing. It starts with a strong verb instead of "Responsible for" or "Helped with",
// and when the line has no result it adds a [bracket] to fill in with what really changed.
// Nothing is made up: the brackets are for the student. Checked by npm run store:check.

enum ResumeCoach {
    /// Weak openings and the strong verb that usually replaces them.
    static let openings: [(weak: String, strong: String)] = [
        ("responsible for managing", "Managed"), ("responsible for leading", "Led"), ("responsible for running", "Ran"),
        ("responsible for creating", "Created"), ("responsible for building", "Built"), ("responsible for writing", "Wrote"),
        ("responsible for organizing", "Organized"), ("responsible for training", "Trained"), ("responsible for handling", "Handled"),
        ("responsible for", "Owned"), ("in charge of", "Led"), ("tasked with", "Delivered"),
        ("helped with", "Contributed to"), ("helped to", "Helped"), ("assisted with", "Supported"), ("assisted in", "Supported"),
        ("worked on", "Built"), ("worked with", "Partnered with"), ("participated in", "Contributed to"),
        ("was part of", "Contributed to"), ("involved in", "Contributed to"), ("duties included", "Handled"),
    ]

    /// Words that show a result (what changed).
    static let resultWords = ["increas", "grew", "grow", "reduc", "cut ", "saved", "improv", "raised", "launched", "shipped",
                              "won", "doubled", "tripled", "led to", "resulting", "so that", "boost", "achiev", "drove"]

    /// A stronger version of the line, or nil if it's already strong (a strong verb, a result and a number).
    static func suggestion(for line: String) -> String? {
        var text = line.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "."))
        guard !text.isEmpty else { return nil }
        let lower = text.lowercased()
        for (weak, strong) in openings where lower.hasPrefix(weak) {
            text = strong + text.dropFirst(weak.count)
            break
        }
        // Capitalize the first word.
        text = text.prefix(1).uppercased() + text.dropFirst()
        let hasNumber = text.contains(where: \.isNumber)
        let hasResult = resultWords.contains { text.lowercased().contains($0) }
        if !hasResult {
            text += hasNumber ? ", [what changed because of it]" : ", [what changed, with a number: how many, how much, what percent]"
        } else if !hasNumber {
            text += " [add a number: by how much?]"
        }
        let result = text + "."
        return result == line.trimmingCharacters(in: .whitespacesAndNewlines) || result == line + "." ? nil : result
    }

    /// What the line is missing, in plain words.
    static func tips(for line: String) -> [String] {
        let lower = line.lowercased()
        var tips: [String] = []
        if openings.contains(where: { lower.hasPrefix($0.weak) }) {
            tips.append("Start with a strong verb for what you did, not what you were responsible for.")
        }
        if !resultWords.contains(where: { lower.contains($0) }) {
            tips.append("Say what changed because of you.")
        }
        if !line.contains(where: \.isNumber) {
            tips.append("Add one true number: people, hours, money, percent or how many.")
        }
        if line.split(separator: " ").count > 28 {
            tips.append("Keep it to one line: under about 25 words.")
        }
        return tips
    }
}
