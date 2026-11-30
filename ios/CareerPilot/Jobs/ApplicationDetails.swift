import SwiftUI

// One application's dates: the deadline to apply, each interview round, and the offer's details.
// Opened from a job's sheet on the Jobs tab, or from a step on the timeline.

struct ApplicationDetailsForm: View {
    let applicationID: String
    @Environment(CareerStore.self) private var store
    @State private var addingCall = false

    var body: some View {
        if let app = store.application(applicationID) {
            Form {
                deadlineSection(app)
                roundsSection(app)
                callsSection(app)
                if app.stage == .offer || app.offer != nil {
                    offerSection(app)
                }
            }
            .navigationTitle(app.company)
            .navigationBarTitleDisplayMode(.inline)
        } else {
            ContentUnavailableView("This role was removed", systemImage: "briefcase")
        }
    }

    // MARK: Deadline

    private func deadlineSection(_ app: JobApplication) -> some View {
        Section {
            Toggle("Has a deadline", isOn: Binding(
                get: { app.deadline != nil },
                set: { on in store.updateApplication(applicationID) { $0.deadline = on ? Demo.calendar.date(byAdding: .day, value: 7, to: Demo.today) : nil } }
            ))
            if let deadline = app.deadline {
                DatePicker("Apply by", selection: Binding(
                    get: { deadline },
                    set: { date in store.updateApplication(applicationID) { $0.deadline = date } }
                ), displayedComponents: .date)
            }
        } header: {
            Text("Application")
        } footer: {
            Text("Copy it from the posting. It shows on your timeline until you apply.")
        }
    }

    // MARK: Rounds

    private func roundsSection(_ app: JobApplication) -> some View {
        let rounds = app.rounds ?? []
        return Section {
            ForEach(rounds) { round in
                NavigationLink {
                    RoundForm(applicationID: applicationID, roundID: round.id)
                } label: {
                    HStack {
                        Image(systemName: round.done ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(round.done ? Theme.kept : Theme.ink2)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(round.name)
                            Text(roundSubtitle(round))
                                .font(.footnote)
                                .foregroundStyle(Theme.ink2)
                        }
                    }
                }
            }
            .onDelete { offsets in
                var list = rounds
                list.remove(atOffsets: offsets)
                store.setRounds(applicationID, list)
            }
            .onMove { from, to in
                var list = rounds
                list.move(fromOffsets: from, toOffset: to)
                store.setRounds(applicationID, list)
            }
            Menu {
                ForEach(Self.roundNames, id: \.self) { name in
                    Button(name) { addRound(name, to: rounds, app: app) }
                }
            } label: {
                Label("Add a round", systemImage: "plus")
            }
        } header: {
            Text("Interview rounds")
        } footer: {
            Text(rounds.isEmpty
                 ? "Most roles have 2 to 4: a screen, one or two interviews, then a final round."
                 : "Swipe to remove a round. Home and Interview prep use the next one that isn’t done.")
        }
    }

    static let roundNames = ["Recruiter screen", "Hiring manager", "Technical interview", "Case interview",
                             "Take-home task", "Behavioral interview", "Final round", "Other"]

    private func addRound(_ name: String, to rounds: [InterviewRound], app: JobApplication) {
        // The first round takes the interview date the app already has, if any.
        let date = rounds.isEmpty ? app.interview : nil
        store.setRounds(applicationID, rounds + [InterviewRound(name: name, date: date)])
    }

    private func roundSubtitle(_ round: InterviewRound) -> String {
        let when = round.date?.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute()) ?? "No date yet"
        return round.format.isEmpty ? when : "\(when) · \(round.format)"
    }

    // MARK: Recruiter calls

    private func callsSection(_ app: JobApplication) -> some View {
        Section {
            if let notes = app.callNotes, !notes.isEmpty {
                Text(notes).font(.callout).textSelection(.enabled)
                Button("Clear call notes", role: .destructive) {
                    store.updateApplication(applicationID) { $0.callNotes = nil }
                }
            }
            Button {
                addingCall = true
            } label: {
                Label("Add notes from a recruiter call", systemImage: "phone.badge.plus")
            }
        } header: {
            Text("Recruiter calls")
        } footer: {
            Text("After the call, say what they told you. Pay and dates you mention can fill in the offer details.")
        }
        .sheet(isPresented: $addingCall) { DebriefSheet(applicationID: applicationID, kind: .call) }
    }

    // MARK: Offer

    private func offerSection(_ app: JobApplication) -> some View {
        let offer = app.offer ?? OfferDetails()
        func set(_ change: @escaping (inout OfferDetails) -> Void) {
            store.updateApplication(applicationID) { a in
                var o = a.offer ?? OfferDetails()
                change(&o)
                a.offer = o
            }
        }
        func text(_ label: String, _ path: WritableKeyPath<OfferDetails, String>, limit: Int = 80) -> some View {
            TextField(label, text: Binding(get: { offer[keyPath: path] },
                                           set: { v in set { $0[keyPath: path] = String(v.prefix(limit)) } }),
                      axis: .vertical)
        }
        func date(_ label: String, _ path: WritableKeyPath<OfferDetails, Date?>) -> some View {
            Group {
                Toggle(label, isOn: Binding(get: { offer[keyPath: path] != nil },
                                            set: { on in set { $0[keyPath: path] = on ? Demo.today : nil } }))
                if let value = offer[keyPath: path] {
                    DatePicker(label, selection: Binding(get: { value }, set: { d in set { $0[keyPath: path] = d } }),
                               displayedComponents: .date)
                        .labelsHidden()
                }
            }
        }
        return Section {
            text("Pay, like $45/hr or $8,000/month", \.pay, limit: 60)
            text("Location or remote", \.location, limit: 60)
            text("Benefits (housing, relocation, stipend…)", \.benefits, limit: 200)
            date("Decide by", \.decideBy)
            date("Start date", \.start)
            Picker("Decision", selection: Binding(get: { offer.decision }, set: { d in set { $0.decision = d } })) {
                ForEach(OfferDecision.allCases, id: \.self) { Text($0.name).tag($0) }
            }
            text("Notes: questions to ask, what you’d negotiate", \.notes, limit: 500)
        } header: {
            Text("Offer")
        } footer: {
            Text("Only you see this. Take your time: the decision is yours.")
        }
    }
}

/// One round's name, date, format, notes and whether it's done.
struct RoundForm: View {
    let applicationID: String
    let roundID: String
    @Environment(CareerStore.self) private var store
    @State private var findingPrep = false
    @State private var debriefing = false

    var body: some View {
        if let app = store.application(applicationID), let round = app.rounds?.first(where: { $0.id == roundID }) {
            Form {
                Section {
                    TextField("Name", text: binding(round, \.name, limit: 40))
                    Toggle("Has a date", isOn: Binding(
                        get: { round.date != nil },
                        set: { on in update { $0.date = on ? defaultDate : nil } }
                    ))
                    if let date = round.date {
                        DatePicker("When", selection: Binding(get: { date }, set: { d in update { $0.date = d } }))
                    }
                    Picker("Format", selection: binding(round, \.format)) {
                        ForEach(["", "Phone", "Video", "On site", "Take-home"], id: \.self) { Text($0.isEmpty ? "Not sure" : $0).tag($0) }
                    }
                    Toggle("Done", isOn: Binding(get: { round.done }, set: { v in update { $0.done = v } }))
                }
                Section("Notes") {
                    TextField("Who you’ll meet, what to prepare, how it went", text: binding(round, \.notes, limit: 2000), axis: .vertical)
                        .lineLimit(3...12)
                }
                Section {
                    Button {
                        findingPrep = true
                    } label: {
                        Label("Find prep online", systemImage: "magnifyingglass")
                    }
                } footer: {
                    Text("Searches trusted career sites for how \(app.company) runs this kind of round. Sends only the company, role and round name.")
                }
                Section {
                    Button {
                        debriefing = true
                    } label: {
                        Label("How did it go? Make a debrief", systemImage: "mic.badge.plus")
                    }
                } footer: {
                    Text("After the round, say or type what they asked and how it went. Saves the questions for practice and writes a thank-you note.")
                }
                .sheet(isPresented: $debriefing) {
                    DebriefSheet(applicationID: applicationID, kind: .interview(roundID: roundID))
                }
                .sheet(isPresented: $findingPrep) {
                    PrepSearchSheet(company: app.company, role: app.role, round: round.name) { text in
                        update { $0.notes = String(($0.notes.isEmpty ? text : $0.notes + "\n\n" + text).prefix(2000)) }
                    }
                }
            }
            .navigationTitle(round.name)
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var defaultDate: Date {
        let nextWeek = Demo.calendar.date(byAdding: .day, value: 7, to: Demo.today) ?? Demo.today
        return Demo.calendar.date(bySettingHour: 10, minute: 0, second: 0, of: nextWeek) ?? nextWeek
    }

    private func update(_ change: (inout InterviewRound) -> Void) {
        guard var rounds = store.application(applicationID)?.rounds,
              let i = rounds.firstIndex(where: { $0.id == roundID }) else { return }
        change(&rounds[i])
        store.setRounds(applicationID, rounds)
    }

    private func binding(_ round: InterviewRound, _ path: WritableKeyPath<InterviewRound, String>, limit: Int = 40) -> Binding<String> {
        Binding(get: { round[keyPath: path] }, set: { v in update { $0[keyPath: path] = String(v.prefix(limit)) } })
    }
}
