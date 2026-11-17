import Foundation

// Dashboard logic that CareerStore.swift doesn't already have: the done count, renaming a top-3 task,
// and the Dashboard's Undo actions. Adding and removing tasks are addTask(_:) and removeTask(_:),
// and checking one off is toggle(_:), all in CareerStore.swift.
//
// These only change `topThree` and `blocks`, which are already saved (see CareerStore+Saving.swift),
// so nothing else needs to change for them to be remembered.

extension CareerStore {
    var topThreeDoneCount: Int {
        topThree.filter(\.done).count
    }

    /// Renames a task. An empty title leaves it as it was; long titles are cut to 80 characters.
    func renameTopTask(_ taskID: String, to title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let i = topThree.firstIndex(where: { $0.id == taskID }) else { return }
        topThree[i].title = String(trimmed.prefix(80))
    }

    /// Undo for removeTask(_:): puts the task back where it was.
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
}
