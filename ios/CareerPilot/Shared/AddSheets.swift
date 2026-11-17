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

/// Plan a block of time today. It shows up as "Next up" on the Dashboard.
struct AddBlockSheet: View {
    let onAdd: (_ title: String, _ start: Date, _ minutes: Int, _ firstStep: String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var start = Demo.calendar.date(bySettingHour: 18, minute: 0, second: 0, of: Demo.today) ?? Demo.today
    @State private var minutes = 60
    @State private var firstStep = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("What it's for, e.g. Application block", text: $title)
                    DatePicker("Start", selection: $start, displayedComponents: .hourAndMinute)
                    Stepper("\(minutes) min", value: $minutes, in: 15...240, step: 15)
                } footer: {
                    if isInPast {
                        Label("That time has already passed today. Pick a later time.", systemImage: "exclamationmark.circle")
                            .foregroundStyle(Theme.error)
                    }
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
                        onAdd(clean(title), todayAt(start), minutes, clean(firstStep))
                        dismiss()
                    }
                    .disabled(clean(title).isEmpty || clean(firstStep).isEmpty || isInPast)
                }
            }
        }
    }

    private func clean(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// A start time that has already passed today (real accounts; the demo's day is fixed).
    private var isInPast: Bool {
        !Demo.isOn && todayAt(start) < Date.now
    }

    /// The block goes on the app's "today" (the real date, or the demo's fixed Tuesday on the demo).
    private func todayAt(_ time: Date) -> Date {
        let parts = Demo.calendar.dateComponents([.hour, .minute], from: time)
        return Demo.calendar.date(bySettingHour: parts.hour ?? 18, minute: parts.minute ?? 0, second: 0,
                                  of: Demo.today) ?? Demo.today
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
