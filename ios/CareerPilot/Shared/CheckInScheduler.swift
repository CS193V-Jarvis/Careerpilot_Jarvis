import Foundation
import UserNotifications

// Puts the check-ins from CheckIns.plan on the phone as local notifications (nothing is sent to a
// server). Called when check-ins are turned on or changed, and each time the app goes to the
// background, so the reminders follow whatever changed while it was open. Signing out removes them,
// so the next person on the phone never sees someone else's reminders.

@MainActor
enum CheckInScheduler {
    /// Asks for permission (the first time only, iOS shows its own prompt). True if allowed.
    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let current = await center.notificationSettings()
        switch current.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return true
        case .denied: return false
        default: return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        }
    }

    /// Whether notifications are allowed for the app in Settings.
    static func allowed() async -> Bool {
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        return status == .authorized || status == .provisional || status == .ephemeral
    }

    /// True when iOS hasn't asked yet (so the app should ask, not send the student to Settings).
    static func notAskedYet() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .notDetermined
    }

    // One change at a time: each reschedule or clear waits for the one before, and a newer request
    // makes an older one stop between steps. Otherwise two quick changes could interleave (one clearing
    // while the other is still adding) and leave reminders the student turned off.
    private static var latest = 0
    private static var running: Task<Void, Never>?

    private static func enqueue(_ work: @escaping @MainActor (_ isCurrent: @escaping () -> Bool) async -> Void) async {
        latest += 1
        let mine = latest
        let previous = running
        let task = Task { @MainActor in
            await previous?.value
            guard mine == latest else { return }
            await work { mine == latest }
        }
        running = task
        await task.value
    }

    /// Replaces every waiting check-in with this account's current plan (worked out when it runs, so it
    /// always uses the newest settings).
    static func reschedule(for store: CareerStore) async {
        await enqueue { [weak store] isCurrent in
            await removeAll()
            guard let store, isCurrent() else { return }
            let plan = CheckIns.plan(for: store, settings: store.checkIns)
            guard !plan.isEmpty, await allowed(), isCurrent() else { return }
            let center = UNUserNotificationCenter.current()
            let calendar = Calendar.current
            for item in plan {
                guard isCurrent() else { return }
                let content = UNMutableNotificationContent()
                content.title = item.title
                content.body = item.body
                content.sound = .default
                content.threadIdentifier = "checkins"
                let parts: DateComponents = item.repeatsWeekly
                    ? calendar.dateComponents([.weekday, .hour, .minute], from: item.date)
                    : calendar.dateComponents([.year, .month, .day, .hour, .minute], from: item.date)
                let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: item.repeatsWeekly)
                try? await center.add(UNNotificationRequest(identifier: item.id, content: content, trigger: trigger))
            }
        }
    }

    /// Removes every check-in, after any reschedule that's running (sign-out, session ended).
    static func clearAll() async {
        await enqueue { _ in await removeAll() }
    }

    private static func removeAll() async {
        let center = UNUserNotificationCenter.current()
        let waiting = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(CheckIns.idPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: waiting)
        let shown = await center.deliveredNotifications().map(\.request.identifier).filter { $0.hasPrefix(CheckIns.idPrefix) }
        center.removeDeliveredNotifications(withIdentifiers: shown)
    }
}
