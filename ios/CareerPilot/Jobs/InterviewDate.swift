import SwiftUI

// When an interview is. The app never guesses: it asks when an application moves to Interview
// (StageSheet), and the date can be added or changed later from the job card on Jobs, the
// Interview tab and the prep brief. Until there's a date, those say "Date not set", and nothing
// that depends on the date (countdowns, Today's focus, "Needs your attention") uses it.

/// The date and time pickers. Used inside StageSheet's navigation and in InterviewDateSheet.
struct InterviewDateForm: View {
    let company: String
    /// The date already saved, if any.
    let current: Date?
    /// The date picked, or nil for "Not scheduled yet" / "Remove the date".
    let onSave: (Date?) -> Void

    @State private var date: Date

    init(company: String, current: Date?, onSave: @escaping (Date?) -> Void) {
        self.company = company
        self.current = current
        self.onSave = onSave
        _date = State(initialValue: current ?? InterviewDateForm.startingPoint)
    }

    /// Where the pickers start when there's no date yet: tomorrow at 10 AM. Only a starting point;
    /// nothing is saved until Save.
    static var startingPoint: Date {
        let tomorrow = Demo.calendar.date(byAdding: .day, value: 1, to: Demo.today) ?? Demo.today
        return Demo.calendar.date(bySettingHour: 10, minute: 0, second: 0, of: tomorrow) ?? tomorrow
    }

    var body: some View {
        Form {
            Section {
                DatePicker("Date", selection: $date, in: Demo.today..., displayedComponents: .date)
                DatePicker("Time", selection: $date, displayedComponents: .hourAndMinute)
            } header: {
                Text("When is the \(company) interview?")
                    .textCase(nil)
            } footer: {
                Text("Home and the Interview tab count down to it. You can change it any time.")
            }
            Section {
                Button(current == nil ? "Not scheduled yet" : "Remove the date") {
                    onSave(nil)
                }
            } footer: {
                if current == nil {
                    Text("It still counts as an interview. Add the date when you have it.")
                }
            }
        }
        .navigationTitle("Interview date")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { onSave(date) }
            }
        }
    }
}

/// The date on its own sheet, for adding or changing it after the move to Interview.
struct InterviewDateSheet: View {
    let application: JobApplication
    @Environment(CareerStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            InterviewDateForm(company: application.company, current: application.interview) { date in
                store.setInterviewDate(application.id, date)
                dismiss()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

extension JobApplication {
    /// "Mon, Dec 7, 10:00 AM", or nil when the date isn't set.
    var interviewText: String? {
        interview?.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute())
    }
}
