import Foundation

// Career Pilot's memory: what the app learns from how the student uses it, so Discover can rank
// events for them. It's kept with the rest of their data (on the phone, and in their encrypted
// account copy), never sent to the cloud AI, and they can see it, turn it off or clear it in
// Profile → "What Career Pilot remembers".
//
// It only counts things, like "opened 4 events tagged Startups". No event text is kept, except the
// title and date of events they saved, so the Saved list still works after an event leaves the feed.

/// An event the student saved for later.
struct SavedEvent: Codable, Equatable, Identifiable {
    let id: Int
    let title: String
    let start: Date
    let url: URL?
}

struct CareerMemory: Codable, Equatable {
    /// How often each interest tag (like "Startups") was on an event they opened or saved.
    var tagCounts: [String: Int] = [:]
    /// The same for kinds of event (like "Workshop" or "Lecture/Presentation/Talk").
    var kindCounts: [String: Int] = [:]
    var saved: [SavedEvent] = []
    /// Events they said aren't for them. Hidden from Discover.
    var hiddenIDs: [Int] = []
    /// Events already counted as opened, so opening one again doesn't count twice. Newest last.
    var openedIDs: [Int] = []

    var isEmpty: Bool { tagCounts.isEmpty && kindCounts.isEmpty && saved.isEmpty && hiddenIDs.isEmpty }

    /// Most-counted first, for showing in Profile.
    var topTags: [String] {
        tagCounts.filter { $0.value > 0 }.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }.map(\.key)
    }

    // Caps, so the memory stays small however long it's used.
    static let maxIDs = 300
    static let maxSaved = 100
    static let maxCount = 50
}

extension CareerStore {
    /// Opening an event: counts its tags and kind once.
    func rememberOpened(tags: [String], kind: String?, eventID: Int) {
        guard rememberActivity, !memory.openedIDs.contains(eventID) else { return }
        memory.openedIDs = Array((memory.openedIDs + [eventID]).suffix(CareerMemory.maxIDs))
        count(tags: tags, kind: kind, by: 1)
    }

    func isSaved(_ eventID: Int) -> Bool { memory.saved.contains { $0.id == eventID } }

    /// Saving counts more than opening. Saving works even with memory off (it's a list they made).
    func toggleSaved(_ event: SavedEvent, tags: [String], kind: String?) {
        if isSaved(event.id) {
            memory.saved.removeAll { $0.id == event.id }
        } else {
            memory.saved = Array((memory.saved + [event]).suffix(CareerMemory.maxSaved))
            memory.hiddenIDs.removeAll { $0 == event.id }
            if rememberActivity { count(tags: tags, kind: kind, by: 2) }
        }
    }

    /// "Not for me": hides the event and counts its tags down a little.
    func hideEvent(_ eventID: Int, tags: [String], kind: String?) {
        if !memory.hiddenIDs.contains(eventID) {
            memory.hiddenIDs = Array((memory.hiddenIDs + [eventID]).suffix(CareerMemory.maxIDs))
        }
        memory.saved.removeAll { $0.id == eventID }
        if rememberActivity { count(tags: tags, kind: kind, by: -1) }
    }

    func unhideEvent(_ eventID: Int) {
        memory.hiddenIDs.removeAll { $0 == eventID }
    }

    /// Clears what was learned. Saved events stay unless `includingSaved`.
    func forgetMemory(includingSaved: Bool) {
        let saved = memory.saved
        memory = CareerMemory()
        if !includingSaved { memory.saved = saved }
    }

    private func count(tags: [String], kind: String?, by n: Int) {
        for tag in Set(tags) {
            memory.tagCounts[tag] = min(max((memory.tagCounts[tag] ?? 0) + n, 0), CareerMemory.maxCount)
        }
        if let kind {
            memory.kindCounts[kind] = min(max((memory.kindCounts[kind] ?? 0) + n, 0), CareerMemory.maxCount)
        }
        memory.tagCounts = memory.tagCounts.filter { $0.value > 0 }
        memory.kindCounts = memory.kindCounts.filter { $0.value > 0 }
    }
}
