import Foundation

// Dashboard logic that CareerStore.swift doesn't already have: the done count, renaming a top-3 task,
// finished time blocks, and the Dashboard's Undo actions. Adding and removing tasks are addTask(_:) and removeTask(_:),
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

    /// Today's time blocks marked Done, soonest first. They stay on Home's Today, crossed out, until
    /// "Clear completed", like finished tasks (issue #198).
    var finishedBlocksToday: [CalendarBlock] {
        blocks
            .filter { $0.status == .kept && $0.cleared != true && Demo.calendar.isDate($0.start, inSameDayAs: Demo.today) }
            .sorted { $0.start < $1.start }
    }

    /// Unchecking a finished block: it's planned again (and back as Next up if it's the soonest).
    func undoMarkDone(_ blockID: String) {
        guard let i = blocks.firstIndex(where: { $0.id == blockID }) else { return }
        blocks[i].status = .planned
        blocks[i].cleared = nil
    }

    /// "Clear completed" for finished blocks (`cleared: true`), and its Undo (`cleared: false`).
    func setCleared(_ blockIDs: [String], _ cleared: Bool) {
        for i in blocks.indices where blockIDs.contains(blocks[i].id) {
            blocks[i].cleared = cleared ? true : nil
        }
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
