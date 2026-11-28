import SwiftUI

// Pop-up forms for adding your own things: a top-3 task, a time block, a resume line.
// New accounts start empty, so these are how people fill in their app.

/// A one-line form, used for adding a top-3 task.
struct AddTextSheet: View {
    let title: String
    let placeholder: String
    var maxLength = 80
    let onAdd: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            Form {
                TextField(placeholder, text: $text, axis: .vertical)
                    .focused($focused)
                    .submitLabel(.done)
                    .onSubmit(add)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add", action: add)
                        .disabled(cleaned.isEmpty)
                }
            }
            .onAppear { focused = true }
        }
        .presentationDetents([.medium])
    }

    private var cleaned: String {
        String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxLength))
    }

    private func add() {
        guard !cleaned.isEmpty else { return }
        onAdd(cleaned)
        dismiss()
    }
}

/// Plan a block of time, today or a later day. On its day it shows as "Next time block" on Home.
/// The start is a date and a time, and the picker only offers times from now on, so it's never
/// "already passed". (It used to be a time today only, so late in the day nothing could be added.)
struct AddBlockSheet: View {
    let onAdd: (_ title: String, _ start: Date, _ minutes: Int, _ firstStep: String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var start = AddBlockSheet.suggestedStart
    @State private var minutes = 60
    @State private var firstStep = ""

    var body: some View {
        NavigationStack {
            Form {
                // You only see this after choosing "Plan a time block", so it explains without crowding Home.
                Section {
                    Label(CalendarBlock.explanation, systemImage: "calendar.badge.clock")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
                Section {
                    TextField("What it's for, e.g. Application block", text: $title)
                    DatePicker("Start", selection: $start, in: AddBlockSheet.earliest...,
                               displayedComponents: [.date, .hourAndMinute])
                    Stepper("\(minutes) min", value: $minutes, in: 15...240, step: 15)
                }
                Section {
                    TextField("e.g. Open the job post and read it once", text: $firstStep, axis: .vertical)
                } header: {
                    Text("First step")
                } footer: {
                    Text("Something small enough to start right away.")
                }
            }
            .navigationTitle("Plan a time block")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        onAdd(clean(title), max(start, AddBlockSheet.earliest), minutes, clean(firstStep))
                        dismiss()
                    }
                    .disabled(clean(title).isEmpty || clean(firstStep).isEmpty)
                }
            }
        }
    }

    private func clean(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The earliest start the picker offers: now on real accounts; the start of the demo's fixed
    /// Tuesday on the demo, whose "today" isn't the real date.
    private static var earliest: Date {
        Demo.isOn ? Demo.today : Date.now
    }

    /// Where the picker starts: 6 PM on the demo's day; otherwise the next half hour from now
    /// (7:12 → 7:30), which rolls into tomorrow late at night.
    private static var suggestedStart: Date {
        if Demo.isOn {
            return Demo.calendar.date(bySettingHour: 18, minute: 0, second: 0, of: Demo.today) ?? Demo.today
        }
        let now = Date.now
        let minute = Demo.calendar.component(.minute, from: now)
        let toAdd = minute < 30 ? 30 - minute : 60 - minute
        let next = Demo.calendar.date(byAdding: .minute, value: toAdd, to: now) ?? now
        // Drop the seconds, so it's 7:30, not 7:30 and 14 seconds.
        return Demo.calendar.dateInterval(of: .minute, for: next)?.start ?? next
    }
}

/// Add a line to your resume, under a section like "Experience" or a job title.
struct AddResumeLineSheet: View {
    /// Sections already on the resume, offered as one-tap choices.
    let sections: [String]
    let onAdd: (_ section: String, _ text: String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var section = ""
    @State private var text = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("e.g. Barista, Campus Café", text: $section)
                    if !sections.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(sections, id: \.self) { option in
                                    Button(option) { section = option }
                                        .buttonStyle(SelectableChipStyle(selected: option == section))
                                }
                            }
                        }
                    }
                } header: {
                    Text("Section")
                } footer: {
                    Text("A job, project, or Skills.")
                }
                Section {
                    TextField("e.g. Trained 3 new hires for the morning rush", text: $text, axis: .vertical)
                } header: {
                    Text("The line")
                } footer: {
                    Text("A strong line says what you did and what changed, with a number if you have one.")
                }
            }
            .navigationTitle("Add a resume line")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        onAdd(clean(section), clean(text))
                        dismiss()
                    }
                    .disabled(clean(section).isEmpty || clean(text).isEmpty)
                }
            }
        }
    }

    private func clean(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// Edit a piece of text you wrote, like a resume line or the resume summary.
struct EditTextSheet: View {
    let title: String
    let initialText: String
    var footer = ""
    var maxLength = 160
    let onSave: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(title, text: $text, axis: .vertical)
                        .lineLimit(3...10)
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        if !footer.isEmpty { Text(footer) }
                        Text("\(cleaned.count) of \(maxLength) characters")
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(cleaned)
                        dismiss()
                    }
                }
            }
            .onAppear { if text.isEmpty { text = initialText } }
        }
        .presentationDetents([.medium, .large])
    }

    private var cleaned: String {
        String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxLength))
    }
}
