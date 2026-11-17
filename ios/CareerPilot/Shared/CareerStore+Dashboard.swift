import Foundation

// Dashboard logic: adding, renaming and removing tasks in "Today's top 3" (from the website's
// addTop3()), and the Dashboard's Undo actions. Checking a task off is toggle(_:) in CareerStore.swift.
//
// These only change `topThree` and `blocks`, which are already saved (see CareerStore+Saving.swift),
// so nothing else needs to change for them to be remembered.

extension CareerStore {
    static let topThreeLimit = 3
    static let topTaskMaxLength = 80

    var topThreeDoneCount: Int {
        topThree.filter(\.done).count
    }

    /// There's room when the list isn't full, or when a finished task can make room.
    var canAddTopTask: Bool {
        topThree.count < CareerStore.topThreeLimit || topThree.contains(where: \.done)
    }

    // MARK: Actions

    /// Adds a task. If the list is full, the first finished task makes room (same as the website).
    /// Returns false if the title is empty or there is no room.
    @discardableResult
    func addTopTask(_ title: String) -> Bool {
        guard let title = CareerStore.cleanTaskTitle(title), canAddTopTask else { return false }
        if topThree.count >= CareerStore.topThreeLimit, let i = topThree.firstIndex(where: \.done) {
            topThree.remove(at: i)
        }
        topThree.append(TopTask(id: "t-\(UUID().uuidString)", title: title))
        return true
    }

    /// Renames a task. An empty title leaves it as it was.
    func renameTopTask(_ taskID: String, to title: String) {
        guard let title = CareerStore.cleanTaskTitle(title),
              let i = topThree.firstIndex(where: { $0.id == taskID }) else { return }
        topThree[i].title = title
    }

    func removeTopTask(_ taskID: String) {
        topThree.removeAll { $0.id == taskID }
    }

    /// Undo for removeTopTask: puts the task back where it was.
    func restoreTopTask(_ task: TopTask, at index: Int) {
        guard !topThree.contains(where: { $0.id == task.id }) else { return }
        topThree.insert(task, at: min(max(index, 0), topThree.count))
    }

    /// Undo for "Can't today" (moveToTomorrow in CareerStore.swift): removes tomorrow's copy
    /// and puts the original block back on today's plan.
    func undoMoveToTomorrow(_ blockID: String) {
        blocks.removeAll { $0.id == blockID + "-moved" }
        if let i = blocks.firstIndex(where: { $0.id == blockID }) {
            blocks[i].status = .planned
        }
    }

    /// Trims spaces and cuts long titles to 80 characters. Returns nil if nothing is left.
    private static func cleanTaskTitle(_ title: String) -> String? {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : String(trimmed.prefix(topTaskMaxLength))
    }
}
