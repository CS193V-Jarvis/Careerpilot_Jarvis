import SwiftUI

// The top of the Profile tab: how the job search is going (a small dashboard) and a way into the
// Resume page. Everything is counted from the data already in the app, so nothing here is typed in.

extension CareerStore {
    /// How many applications got to each step. An application that moved on still counts for the
    /// steps before it (an offer was also sent and interviewed).
    var funnel: (sent: Int, interviews: Int, offers: Int) {
        let sent = applications.filter { $0.applied != nil || [.applied, .interview, .offer].contains($0.stage) }.count
        let interviews = applications.filter { $0.interview != nil || [.interview, .offer].contains($0.stage) }.count
        let offers = applications.filter { $0.stage == .offer }.count
        return (sent, interviews, offers)
    }

    /// The next dated thing coming up, for "Next up" on the dashboard.
    var nextUpLine: String? {
        guard let next = upcomingInterviews.first, let date = next.interview else { return nil }
        let days = Demo.days(from: Demo.today, to: date)
        let when = days == 0 ? "today" : days == 1 ? "tomorrow" : "in \(days) days"
        return "\(next.company) interview \(when)"
    }
}

struct ProfileDashboardCard: View {
    @Environment(CareerStore.self) private var store

    var body: some View {
        let f = store.funnel
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 0) {
                stat(f.sent, "Sent")
                stat(f.interviews, "Interviews")
                stat(f.offers, "Offers")
                stat(store.activeApplications.count, "Active")
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Sent this week")
                        .font(.subheadline)
                    Spacer()
                    Text("\(store.sentThisWeek) of \(store.weeklyApplyTarget)")
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                }
                ProgressView(value: Double(min(store.sentThisWeek, store.weeklyApplyTarget)),
                             total: Double(store.weeklyApplyTarget))
                    .tint(store.sentThisWeek >= store.weeklyApplyTarget ? Theme.kept : Theme.agent)
            }
            if let next = store.nextUpLine {
                Label(next, systemImage: "calendar")
                    .font(.subheadline)
                    .foregroundStyle(Theme.awake)
            }
            if store.applications.isEmpty {
                Text("Add a role on the Jobs tab, and your progress shows up here.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
        }
        .card()
        .accessibilityElement(children: .combine)
    }

    private func stat(_ number: Int, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text("\(number)")
                .font(.title2.bold())
                .monospacedDigit()
            Text(label)
                .font(.caption)
                .foregroundStyle(Theme.ink2)
        }
        .frame(maxWidth: .infinity)
    }
}

/// The row that opens the Resume page (Resume/ResumeView.swift).
struct ResumeLinkRow: View {
    @Environment(CareerStore.self) private var store

    var body: some View {
        NavigationLink {
            ResumeView()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "doc.richtext")
                    .font(.title2)
                    .foregroundStyle(Theme.agent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("My resume")
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .foregroundStyle(Theme.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .card()
    }

    private var subtitle: String {
        let total = store.bullets.count
        guard total > 0 else { return "Add your resume lines, tailor them to a role, and draft cover letters." }
        return "Version \(store.resumeVersion) · \(store.strongBulletCount) of \(total) lines strong"
    }
}
