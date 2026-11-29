import Foundation
import Observation

// Past chats with the career assistant, so you can go back to one (issue #159), like the chat list
// in ChatGPT or Claude. The chat screen shows the 5 newest in a side panel, and the rest under
// "More chats" (AssistantChatView in CareerAssistant.swift).
//
// Saved on this iPhone only, in a file per account (CareerPilot-chats-<account id>.json), with iOS
// file protection (unreadable while locked) and left out of backups. Unlike the rest of the app's data
// (CareerStore+Saving.swift), chats are not copied to the account in Neon: what someone tells the
// assistant can be personal, so it stays on the phone.
// "Start over" on Home erases them along with everything else.

struct SavedChat: Codable, Identifiable, Equatable {
    struct Line: Codable, Equatable {
        /// "user" or "assistant". App notes ("I started a fresh one") aren't saved.
        let role: String
        let text: String
    }

    let id: UUID
    var title: String
    var updated: Date
    var lines: [Line]

    /// The first question, shortened: "Help me prep for my next interview".
    static func title(from question: String) -> String {
        let oneLine = question.split(whereSeparator: \.isNewline).joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
        return oneLine.count > 40 ? String(oneLine.prefix(40)).trimmingCharacters(in: .whitespaces) + "…" : oneLine
    }
}

@MainActor
@Observable
final class SavedChats {
    /// How many show in the side panel before "More chats".
    static let recentCount = 5
    /// The oldest are dropped past this, so the file stays small.
    static let limit = 50

    /// Newest first.
    private(set) var all: [SavedChat] = []
    @ObservationIgnored private let file: URL

    init(ownerID: String?) {
        file = SavedChats.file(for: ownerID)
        all = ((try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode([SavedChat].self, from: $0) } ?? [])
            .sorted { $0.updated > $1.updated }
    }

    var recent: [SavedChat] { Array(all.prefix(SavedChats.recentCount)) }
    var hasMore: Bool { all.count > SavedChats.recentCount }

    /// Adds or updates a chat and moves it to the top. A chat with no question yet isn't saved.
    func save(id: UUID, lines: [SavedChat.Line]) {
        guard let first = lines.first(where: { $0.role == "user" }) else { return }
        var chat = all.first { $0.id == id }
            ?? SavedChat(id: id, title: SavedChat.title(from: first.text), updated: .now, lines: [])
        guard chat.lines != lines else { return }
        chat.lines = lines
        chat.updated = .now
        all.removeAll { $0.id == id }
        all.insert(chat, at: 0)
        if all.count > SavedChats.limit { all.removeLast(all.count - SavedChats.limit) }
        write()
    }

    func delete(_ id: UUID) {
        all.removeAll { $0.id == id }
        write()
    }

    func deleteAll() {
        all = []
        write()
    }

    private func write() {
        guard let data = try? JSONEncoder().encode(all) else { return }
        // Encrypted, and unreadable whenever the phone is locked. Stronger than the main save file's
        // "until first unlock", which the app needs for saving in the background; chats are only
        // written while the chat is open.
        try? data.write(to: file, options: [.atomic, .completeFileProtection])
        // Left out of iCloud and computer backups, so the chats really stay on this phone.
        var url = file
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? url.setResourceValues(values)
    }

    nonisolated private static func file(for ownerID: String?) -> URL {
        URL.documentsDirectory.appending(path: "CareerPilot-chats-\(ownerID ?? "local").json")
    }

    /// Removes an account's saved chats (Start over on Home).
    nonisolated static func erase(ownerID: String?) {
        try? FileManager.default.removeItem(at: file(for: ownerID))
    }
}
