import SwiftUI

// "Set up a coffee chat" on a person's page (ContactsView.swift): the date and time of the chat,
// like an interview's date on Jobs (InterviewDate.swift). It shows on Discover → People and in
// Profile's "Next:" line, and Check-ins can remind you the morning of (CheckIns.swift).

struct CoffeeChatDateSheet: View {
    let contactID: String
    @Environment(CareerStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var date = CoffeeChatDateSheet.startingPoint

    /// Where the pickers start when there's no date yet: tomorrow at noon. Only a starting point;
    /// nothing is saved until Save.
    static var startingPoint: Date {
        let tomorrow = Demo.calendar.date(byAdding: .day, value: 1, to: Demo.today) ?? Demo.today
        return Demo.calendar.date(bySettingHour: 12, minute: 0, second: 0, of: tomorrow) ?? tomorrow
    }

    /// "Thu, Dec 3, 12:00 PM".
    static func when(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute())
    }

    var body: some View {
        let person = store.contact(contactID)
        NavigationStack {
            Form {
                Section {
                    DatePicker("Date", selection: $date, in: Demo.today..., displayedComponents: .date)
                    DatePicker("Time", selection: $date, displayedComponents: .hourAndMinute)
                } header: {
                    Text("When is your coffee chat with \(person?.name ?? "them")?")
                        .textCase(nil)
                } footer: {
                    Text("It shows on Discover → People, and Check-ins can remind you that morning. You can change it any time.")
                }
                if person?.chatDate != nil {
                    Section {
                        Button("Remove the date", role: .destructive) {
                            store.setChatDate(contactID, nil)
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle("Coffee chat date")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.setChatDate(contactID, date)
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear { if let saved = person?.chatDate { date = saved } }
    }
}
