import Foundation

// What you learned in coffee chats, used where it helps: the cover letter (Writer.swift) and the
// Interview tab (InterviewPrep.swift). It comes from each person's notes (Jobs → Coffee chats), which
// is where "Record a chat" saves its key points and to-dos. The transcript itself isn't kept: it's the
// other person's words.
//
// People's names stay on the phone. When the Writer uses a chat on Claude, the person's name (and any
// other name in the notes that matches theirs) is replaced with "[their name]", and the phone puts the
// first name back into the draft.

struct ChatInsight: Equatable, Identifiable {
    var id: String { contactID }
    let contactID: String
    let firstName: String
    let role: String
    /// Key points from their notes, newest chat first, short.
    let points: [String]
}

enum ChatInsights {
    static let maxPeople = 3
    static let maxPoints = 5

    /// The points in a person's notes: bullet lines ("• …", "- …") and "My notes:" text, without the
    /// "Chat on …" and "To do:" headers. Plain notes with no bullets count as one point per sentence.
    static func points(in notes: String) -> [String] {
        var out: [String] = []
        var inTodos = false
        for raw in notes.split(whereSeparator: \.isNewline) {
            var line = raw.trimmingCharacters(in: .whitespaces)
            let lower = line.lowercased()
            if lower.hasPrefix("chat on ") || lower.isEmpty { inTodos = false; continue }
            if lower.hasPrefix("to do") { inTodos = true; continue }
            // "My notes:" ends a to-do list (it's what the chat screen saves after the to-dos).
            if lower.hasPrefix("my notes:") { line = String(line.dropFirst("my notes:".count)); inTodos = false }
            if inTodos { continue } // your own to-dos aren't things you learned
            if lower.hasPrefix("transcript:") { continue }
            line = line.trimmingCharacters(in: CharacterSet(charactersIn: "•-* \t"))
            for sentence in Writer.sentences(line) {
                let s = sentence.trimmingCharacters(in: .whitespacesAndNewlines)
                if s.split(separator: " ").count >= 3 && !out.contains(s) { out.append(String(s.prefix(160))) }
            }
        }
        return out
    }

    /// Replaces the person's names (full name and each part of it) with "[their name]".
    static func withoutNames(_ text: String, names: [String]) -> String {
        var t = text
        let parts = names.flatMap { n in [n] + n.split(separator: " ").map(String.init) }
            .filter { $0.count >= 2 }
            .sorted { $0.count > $1.count }
        for p in parts {
            t = t.replacingOccurrences(of: "\\b\(NSRegularExpression.escapedPattern(for: p))\\b", with: "[their name]",
                                       options: [.regularExpression, .caseInsensitive])
        }
        return t.replacingOccurrences(of: "[their name] [their name]", with: "[their name]")
    }
}

extension CareerStore {
    /// What you learned from people at this job's company (linked to the job, or same company),
    /// most recent chat first. Empty when there's nothing.
    func chatInsights(for applicationID: String) -> [ChatInsight] {
        guard let app = application(applicationID) else { return [] }
        let company = app.company.lowercased().trimmingCharacters(in: .whitespaces)
        let people = contacts.filter { c in
            c.applicationID == app.id || (!company.isEmpty && c.company.lowercased().trimmingCharacters(in: .whitespaces) == company)
        }
        .sorted { ($0.chats.max() ?? .distantPast) > ($1.chats.max() ?? .distantPast) }
        return people.compactMap { c in
            let points = ChatInsights.points(in: c.learnedText)
            guard !points.isEmpty else { return nil }
            let first = c.name.split(separator: " ").first.map(String.init) ?? c.name
            return ChatInsight(contactID: c.id, firstName: first, role: c.role, points: Array(points.prefix(ChatInsights.maxPoints)))
        }
        .prefix(ChatInsights.maxPeople).map { $0 }
    }

    /// The chat points to send the cloud Writer: no names, short.
    func chatNotesForWriter(_ applicationID: String) -> [String] {
        let names = contacts.map(\.name)
        return chatInsights(for: applicationID).flatMap { i in
            i.points.prefix(3).map { "From a chat with \(i.role.isEmpty ? "someone" : "a \(i.role)") there: \(ChatInsights.withoutNames($0, names: names))" }
        }
    }
}
