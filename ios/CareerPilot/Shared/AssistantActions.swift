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
    /// A marker has to open and close on one line, and can't hold another "[[". Anything else that looks
    /// like a marker is removed, but the rest of the reply (other lines, text around it) is kept.
    @MainActor
    static func parse(_ reply: String, studentText: String, store: CareerStore) -> (text: String, actions: [ProposedAction]) {
        var found: [ProposedAction] = []
        var shownLines: [String] = []
        // Split on any line break, including "\r\n" (one Character in Swift).
        for line in reply.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            var text = ""
            var rest = Substring(line)
            while let open = rest.range(of: "[[") {
                text += rest[..<open.lowerBound]
                let after = rest[open.upperBound...]
                guard let close = after.range(of: "]]") else {
                    // Unclosed on this line: drop just the rest of this line.
                    rest = ""
                    break
                }
                let inside = after[..<close.lowerBound]
                rest = after[close.upperBound...]
                // A "[[" inside means nested or broken markers: drop it all.
                guard !inside.contains("[[") else { continue }
                if found.count < maxPerReply, let action = check(String(inside), studentText: studentText, store: store),
                   !found.contains(where: { $0.label.lowercased() == action.label.lowercased() }) {
                    found.append(action)
                }
            }
            text += rest
            // Stray closers left from nested or broken markers.
            text = text.replacingOccurrences(of: "]]", with: "")
            shownLines.append(text.trimmingCharacters(in: .whitespaces))
        }
        // No runs of blank lines where markers were.
        var lines: [String] = []
        for l in shownLines where !(l.isEmpty && (lines.last?.isEmpty ?? true)) { lines.append(l) }
        return (lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines), found)
    }

    /// Words that are never a company a student meant to save.
    static let notCompanies: Set<String> = ["i", "me", "my", "mine", "you", "your", "we", "our", "it", "this", "that", "the",
                                             "a", "an", "job", "jobs", "role", "roles", "resume", "cv", "intern", "internship",
                                             "company", "companies", "help", "app", "career", "pilot", "career pilot", "it's"]

    @MainActor
    static func check(_ marker: String, studentText: String, store: CareerStore) -> ProposedAction? {
        guard let colon = marker.firstIndex(of: ":") else { return nil }
        let kind = marker[..<colon].trimmingCharacters(in: .whitespaces).lowercased()
        let raw = String(marker[marker.index(after: colon)...])
        switch kind {
        case "task":
            let value = clean(raw)
            guard !value.isEmpty, value.count <= maxTask, value.contains(where: \.isLetter),
                  store.topThree.count < CareerStore.topTaskLimit,
                  !store.topThree.contains(where: { $0.title.lowercased() == value.lowercased() }) else { return nil }
            return ProposedAction(kind: .addTask(value))
        case "save job":
            let rawParts = raw.split(separator: "|", maxSplits: 1).map(String.init)
            let parts = rawParts.map(clean)
            // If cleaning had to remove a link, email or phone number, the suggestion was hiding something:
            // drop it rather than save what's left.
            guard parts.count == 2,
                  zip(rawParts, parts).allSatisfy({ r, c in
                      r.split(whereSeparator: \.isWhitespace).filter { !isLinkLike($0) }.count == r.split(whereSeparator: \.isWhitespace).count
                  })
            else { return nil }
            let company = parts[0], role = parts[1]
            let companyKey = company.lowercased()
            // The company: a real name the student typed (not "I" or "my resume"), with a letter in it.
            // The role: plain words only (no digits, so no phone numbers or codes planted by a posting),
            // up to 8 words.
            guard !company.isEmpty, !role.isEmpty, company.count <= 50, role.count <= 60,
                  company.filter(\.isLetter).count >= 2, !notCompanies.contains(companyKey),
                  !companyKey.split(separator: " ").allSatisfy({ notCompanies.contains(String($0)) }),
                  mentions(studentText, company),
                  role.contains(where: \.isLetter), !role.contains(where: \.isNumber),
                  role.split(separator: " ").count <= 8,
                  role.allSatisfy({ $0.isLetter || $0 == " " || "-&/,'().+#".contains($0) }),
                  !alreadyTracked(company, role, store)
            else { return nil }
            return ProposedAction(kind: .saveJob(company: company, role: role))
        default:
            return nil
        }
    }

    @MainActor
    static func alreadyTracked(_ company: String, _ role: String, _ store: CareerStore) -> Bool {
        store.applications.contains { $0.company.lowercased() == company.lowercased() && $0.role.lowercased() == role.lowercased() }
    }

    /// Whole-word, any case: "orbit" is in "I want to apply to Orbit!", not in "Orbital".
    static func mentions(_ text: String, _ name: String) -> Bool {
        func words(_ s: String) -> [String] {
            DebriefRules.visible(s).lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
        }
        let t = words(text), n = words(name)
        guard !n.isEmpty, t.count >= n.count else { return false }
        if n.count == 1 { return t.contains(n[0]) }
        return (0...(t.count - n.count)).contains { Array(t[$0..<$0 + n.count]) == n }
    }

    private static let linkEndings = ["com", "org", "net", "io", "co", "ai", "app", "dev", "edu", "gov", "xyz", "info", "me",
                                      "example", "link", "ly", "us", "uk", "biz", "site", "online", "top", "click", "page", "sh"]

    /// Whether a word is (or hides) a link, an email or a phone number.
    static func isLinkLike(_ word: Substring) -> Bool {
        let raw = word.lowercased()
        if raw.contains("://") || raw.contains("www.") || raw.contains("@") { return true }
        // Anything before the first letter or digit ("%evil.com", "$tel:…") doesn't hide it.
        let l = String(raw.drop { !$0.isLetter && !$0.isNumber })
            .trimmingCharacters(in: CharacterSet(charactersIn: "()[]<>\"',;!?"))
        // A scheme like "tel:", "mailto:", "javascript:", "http:" at the start.
        if let colon = l.firstIndex(of: ":"), colon != l.startIndex, l[..<colon].allSatisfy({ $0.isLetter }),
           l.index(after: colon) != l.endIndex { return true }
        // A bare domain: "verify.example", "evil.com/start".
        let host = l.split(separator: "/").first.map(String.init) ?? l
        let labels = host.split(separator: ".")
        if labels.count >= 2, let last = labels.last, linkEndings.contains(String(last)),
           labels.allSatisfy({ !$0.isEmpty && $0.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" } }) { return true }
        // A phone number: 7 or more digits.
        if l.filter(\.isNumber).count >= 7 { return true }
        return false
    }

    /// No links, emails, phone numbers, brackets or markup; one line; trimmed. Keeps names like "C#",
    /// "C++" and "(Remote)".
    static func clean(_ s: String) -> String {
        let oneLine = DebriefRules.visible(s).replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "\r", with: " ")
        let words = oneLine.split(whereSeparator: \.isWhitespace).filter { !isLinkLike($0) }
        return words.joined(separator: " ")
            .filter { !"[]<>*`{}|\\".contains($0) }
            .trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: ".,;:!?\"'-")))
    }

    /// Does an approved action. Returns how to undo it (true if undone), or nil if it couldn't be done (top 3 full, or
    /// it's already there because of another tap or a change since the answer).
    @MainActor
    static func perform(_ action: ProposedAction, store: CareerStore) -> (() -> Bool)? {
        switch action.kind {
        case .addTask(let title):
            guard store.topThree.count < CareerStore.topTaskLimit,
                  !store.topThree.contains(where: { $0.title.lowercased() == title.lowercased() }) else { return nil }
            let before = Set(store.topThree.map(\.id))
            store.addTask(title)
            let added = store.topThree.first { !before.contains($0.id) }?.id
            return added.map { id in { store.removeTask(id); return true } }
        case .saveJob(let company, let role):
            guard !alreadyTracked(company, role, store) else { return nil }
            let before = Set(store.applications.map(\.id))
            store.addApplication(company: company, role: role)
            guard let id = store.applications.first(where: { !before.contains($0.id) })?.id else { return nil }
            // Undo only removes the job while it's still just saved: never work added to it since.
            return {
                guard let app = store.application(id), isUntouched(app, store: store) else { return false }
                store.removeApplication(id)
                return true
            }
        }
    }

    /// A saved job with nothing added yet (no dates, rounds, offer, notes or tailored resume).
    @MainActor
    static func isUntouched(_ app: JobApplication, store: CareerStore) -> Bool {
        app.stage == .saved && app.applied == nil && app.deadline == nil && app.interview == nil
            && (app.rounds ?? []).isEmpty && app.offer == nil && (app.callNotes ?? "").isEmpty
            && (app.jobText ?? "").isEmpty && store.tailored[app.id] == nil
            && !store.contacts.contains { $0.applicationID == app.id }
    }

}
