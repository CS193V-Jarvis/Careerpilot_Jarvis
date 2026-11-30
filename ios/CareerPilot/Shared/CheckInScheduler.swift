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

    /// Replaces every waiting check-in with this account's current plan.
    static func reschedule(for store: CareerStore) async {
        let plan = CheckIns.plan(for: store, settings: store.checkIns)
        await clearAll()
        guard !plan.isEmpty, await allowed() else { return }
        let center = UNUserNotificationCenter.current()
        let calendar = Calendar.current
        for item in plan {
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

    /// Removes every check-in (waiting and already shown).
    static func clearAll() async {
        let center = UNUserNotificationCenter.current()
        let waiting = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(CheckIns.idPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: waiting)
        let shown = await center.deliveredNotifications().map(\.request.identifier).filter { $0.hasPrefix(CheckIns.idPrefix) }
        center.removeDeliveredNotifications(withIdentifiers: shown)
    }
}
