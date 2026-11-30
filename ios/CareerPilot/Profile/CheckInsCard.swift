import SwiftUI
import UIKit

// Profile → Check-ins: turn reminders on, pick the weekly plan's day and hour, choose what to be
// reminded about, and preview what's coming up. The rules are in CheckIns.swift.

struct CheckInsCard: View {
    @Environment(CareerStore.self) private var store
    /// nil until checked; false when notifications are off for the app in Settings.
    @State private var allowed: Bool?
    /// iOS hasn't asked this phone yet (e.g. check-ins were turned on on another phone).
    @State private var notAsked = false
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var store = store
        VStack(alignment: .leading, spacing: 12) {
            if store.isDemoAccount {
                Text("The demo’s dates are made up, so it doesn’t send reminders. Sign in to your own account to use check-ins.")
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Toggle("Remind me on this phone", isOn: Binding(
                    get: { store.checkIns.enabled },
                    set: { on in Task { await turn(on) } }))
                Text("Reminders for deadlines, interviews, offers and follow-ups, plus a weekly plan. They’re made on your phone from your own timeline. Nothing is sent anywhere.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)

                if allowed == false && store.checkIns.enabled && notAsked {
                    Button("Allow notifications on this phone") { Task { await ask() } }
                        .frame(minHeight: 44)
                } else if allowed == false && store.checkIns.enabled {
                    Label("Notifications are off for Career Pilot in Settings.", systemImage: "bell.slash")
                        .font(.footnote.weight(.semibold))
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                    }
                    .frame(minHeight: 44)
                }

                if store.checkIns.enabled {
                    Divider()
                    Toggle("Weekly plan", isOn: $store.checkIns.weeklyPlan)
                    if store.checkIns.weeklyPlan {
                        Picker("Day", selection: $store.checkIns.weekday) {
                            ForEach(1...7, id: \.self) { day in
                                Text(Calendar.current.weekdaySymbols[day - 1]).tag(day)
                            }
                        }
                        Picker("Time", selection: $store.checkIns.hour) {
                            ForEach(6...22, id: \.self) { hour in
                                Text(hourLabel(hour)).tag(hour)
                            }
                        }
                    }
                    Toggle("Application deadlines", isOn: $store.checkIns.deadlines)
                    Toggle("Interviews (the evening before)", isOn: $store.checkIns.interviews)
                    Toggle("Offer decisions", isOn: $store.checkIns.offers)
                    Toggle("Follow-ups", isOn: $store.checkIns.followUps)
                    Toggle("Show company names on the lock screen", isOn: $store.checkIns.showDetails)

                    let upcoming = CheckIns.plan(for: store, settings: store.checkIns).prefix(3)
                    if !upcoming.isEmpty {
                        Divider()
                        Text("Coming up")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.ink2)
                        ForEach(Array(upcoming)) { item in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title).fontWeight(.medium)
                                Text(item.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute()))
                                    .font(.footnote)
                                    .foregroundStyle(Theme.ink2)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
        }
        .card()
        .task { await refresh() }
        // Back from Settings: show the current permission.
        .onChange(of: scenePhase) { _, phase in if phase == .active { Task { await refresh() } } }
        .onChange(of: store.checkIns) { Task { await CheckInScheduler.reschedule(for: store) } }
    }

    /// The switch changes at once (so turning it off while iOS's prompt is up isn't undone later);
    /// permission is asked afterwards.
    private func turn(_ on: Bool) async {
        store.checkIns.enabled = on
        if on { await ask() }
    }

    private func ask() async {
        _ = await CheckInScheduler.requestPermission()
        await refresh()
        await CheckInScheduler.reschedule(for: store)
    }

    private func refresh() async {
        allowed = await CheckInScheduler.allowed()
        notAsked = await CheckInScheduler.notAskedYet()
    }

    private func hourLabel(_ hour: Int) -> String {
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: .now) ?? .now
        return date.formatted(.dateTime.hour())
    }
}
