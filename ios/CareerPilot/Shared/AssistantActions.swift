import Foundation

// Suggestions the assistant can make that the student approves with a tap (CareerAssistant.swift).
// The AI never changes anything itself. It may end a reply with up to 2 markers:
//     [[task: Send a follow-up to Orbit]]
//     [[save job: Orbit | Product Intern]]
// The app takes them out of the reply, checks each one, and shows a button for each that passes.
// Nothing happens until the student taps it, and a tap can be undone.
//
// Checks (so text from job postings or a bad answer can't add things on its own):
//   - only these two kinds; anything else in [[ ]] is dropped
//   - a task: short, no links, not already in the top 3, and only when the top 3 has room
//   - a job: the company must be one the student typed in this chat, and not already tracked
//   - at most 2 per reply

struct ProposedAction: Identifiable, Equatable {
    enum Kind: Equatable {
        case addTask(String)
        case saveJob(company: String, role: String)
    }
    let id = UUID()
    let kind: Kind

    var label: String {
        switch kind {
        case .addTask(let title): "Add to top 3: \(title)"
        case .saveJob(let company, let role): "Save to Jobs: \(company), \(role)"
        }
    }

    static func == (a: Self, b: Self) -> Bool { a.kind == b.kind }
}

enum AssistantActions {
    static let maxPerReply = 2
    static let maxTask = 80

    /// The reply without its markers, and the actions that passed the checks.
    @MainActor
    static func parse(_ reply: String, studentText: String, store: CareerStore) -> (text: String, actions: [ProposedAction]) {
        var text = ""
        var found: [ProposedAction] = []
        var rest = Substring(reply)
        while let open = rest.range(of: "[[") {
            text += rest[..<open.lowerBound]
            guard let close = rest[open.upperBound...].range(of: "]]") else {
                // An unclosed marker: drop the rest of the line.
                rest = rest[open.upperBound...]
                if let newline = rest.firstIndex(of: "\n") { rest = rest[newline...] } else { rest = "" }
                continue
            }
            let inside = String(rest[open.upperBound..<close.lowerBound])
            rest = rest[close.upperBound...]
            if found.count < maxPerReply, let action = check(inside, studentText: studentText, store: store),
               !found.contains(where: { $0.label.lowercased() == action.label.lowercased() }) {
                found.append(action)
            }
        }
        text += rest
        let cleaned = text.split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return (cleaned, found)
    }

    @MainActor
    static func check(_ marker: String, studentText: String, store: CareerStore) -> ProposedAction? {
        guard let colon = marker.firstIndex(of: ":") else { return nil }
        let kind = marker[..<colon].trimmingCharacters(in: .whitespaces).lowercased()
        let value = clean(String(marker[marker.index(after: colon)...]))
        guard !value.isEmpty else { return nil }
        switch kind {
        case "task":
            guard value.count <= maxTask, store.topThree.count < CareerStore.topTaskLimit,
                  !store.topThree.contains(where: { $0.title.lowercased() == value.lowercased() }) else { return nil }
            return ProposedAction(kind: .addTask(value))
        case "save job":
            let parts = value.split(separator: "|", maxSplits: 1).map { clean(String($0)) }
            guard parts.count == 2, !parts[0].isEmpty, !parts[1].isEmpty,
                  parts[0].count <= 50, parts[1].count <= 60,
                  mentions(studentText, parts[0]),
                  !store.applications.contains(where: { $0.company.lowercased() == parts[0].lowercased()
                                                        && $0.role.lowercased() == parts[1].lowercased() })
            else { return nil }
            return ProposedAction(kind: .saveJob(company: parts[0], role: parts[1]))
        default:
            return nil
        }
    }

    /// Whole-word, any case: "orbit" is in "I want to apply to Orbit!", not in "Orbital".
    static func mentions(_ text: String, _ name: String) -> Bool {
        func words(_ s: String) -> [String] { s.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init) }
        let t = words(text), n = words(name)
        guard !n.isEmpty, t.count >= n.count else { return false }
        return (0...(t.count - n.count)).contains { Array(t[$0..<$0 + n.count]) == n }
    }

    /// No links, no brackets or markup, one line, trimmed.
    static func clean(_ s: String) -> String {
        let oneLine = s.replacingOccurrences(of: "\n", with: " ")
        let words = oneLine.split(separator: " ").filter { w in
            let l = w.lowercased()
            return !(l.contains("http") || l.contains("www.") || l.contains("://") || l.contains("@"))
        }
        return words.joined(separator: " ")
            .filter { !"[]<>*`".contains($0) }
            .trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters.subtracting(CharacterSet(charactersIn: ")"))))
    }

    /// Does an approved action. Returns how to undo it.
    @MainActor
    static func perform(_ action: ProposedAction, store: CareerStore) -> (() -> Void)? {
        switch action.kind {
        case .addTask(let title):
            guard store.topThree.count < CareerStore.topTaskLimit else { return nil }
            let before = Set(store.topThree.map(\.id))
            store.addTask(title)
            let added = store.topThree.first { !before.contains($0.id) }?.id
            return added.map { id in { store.removeTask(id) } }
        case .saveJob(let company, let role):
            let before = Set(store.applications.map(\.id))
            store.addApplication(company: company, role: role)
            let added = store.applications.first { !before.contains($0.id) }?.id
            return added.map { id in { store.removeApplication(id) } }
        }
    }

    /// Added to the assistant's instructions (app and server): how to suggest an action.
    static let instructions = """
        If a clear next step would help, you may end your answer with at most 2 suggestions on their own lines, \
        exactly like [[task: Send a follow-up to Orbit]] for a short to-do for today's top 3, or \
        [[save job: Orbit | Product Intern]] to track a job, only when the student named that company in their message. \
        The student taps to approve each one; nothing happens without them. Otherwise don't use [[ ]].
        """
}
