import SwiftUI

// "How did it go?" after an interview round, or "Recruiter call notes" on a job.
// The student talks (or types) on their own, after the call. Nothing of the interviewer or recruiter is
// recorded. Speech becomes text on this iPhone (LiveTranscriber) and the audio is never saved.
// Then the app suggests what to save (Debrief.swift, NotesAI.swift), and the student ticks what's right:
//   interview: questions asked → Interview tab practice; how it went → the round's notes; the round is
//              marked done; a thank-you note to copy and a to-do to send it
//   recruiter call: pay, decide-by and start → the job's offer details; the notes → the job's call notes

struct DebriefSheet: View {
    enum Kind: Equatable { case interview(roundID: String), call }

    let applicationID: String
    let kind: Kind
    @Environment(CareerStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    @State private var recorder = LiveTranscriber()
    @State private var typed = ""
    @State private var working = false
    // Interview results
    @State private var interview: InterviewDebriefNotes?
    @State private var keepQuestions: Set<String> = []
    @State private var interviewer = ""
    @State private var addThankYouTask = true
    // Call results
    @State private var call: CallDebriefNotes?
    @State private var usePay = true
    @State private var useDecideBy = true
    @State private var useStart = true
    @State private var problem: String?

    private var app: JobApplication? { store.application(applicationID) }
    private var round: InterviewRound? {
        guard case .interview(let id) = kind else { return nil }
        return app?.rounds?.first { $0.id == id }
    }
    /// Everything the student said or typed.
    private var words: String {
        [typed.trimmingCharacters(in: .whitespacesAndNewlines), recorder.text]
            .filter { !$0.isEmpty }.joined(separator: "\n")
    }
    private var isCrisis: Bool { CrisisSafety.isCrisis(words) }
    private var hasResults: Bool { interview != nil || call != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(kind == .call
                         ? "Right after the call, say what the recruiter told you: pay, dates, next steps."
                         : "Right after the interview, say what they asked and how it went, in your own words.")
                } footer: {
                    Text("Talk on your own after the call. Don’t record the interviewer or recruiter. Speech is turned into text on this iPhone, and the audio is never saved.")
                }
                speakSection
                Section("Or type it") {
                    TextField(kind == .call ? "Pay, decide-by date, start date, next steps…" : "Questions they asked, what went well…",
                              text: $typed, axis: .vertical)
                        .lineLimit(3...10)
                        .onChange(of: typed) { _, v in
                            if v.count > DebriefRules.maxText { typed = String(v.prefix(DebriefRules.maxText)) }
                            // New words: the notes made before don't cover them, so make them again.
                            interview = nil
                            call = nil
                        }
                }
                if isCrisis {
                    Section { AgentNote(text: CrisisSafety.reply) }
                } else if hasResults {
                    if let interview { interviewResults(interview) }
                    if let call { callResults(call) }
                } else if !words.isEmpty && recorder.state != .recording {
                    Section {
                        Button {
                            Task { await makeNotes() }
                        } label: {
                            if working { HStack { ProgressView(); Text("Making notes…") } }
                            else { Label("Make notes", systemImage: "sparkles") }
                        }
                        .disabled(working)
                    } footer: {
                        Text(NotesAI.isAvailable ? "Made on this iPhone with Apple Intelligence. You check everything before it’s saved."
                                                 : "Made on this iPhone. Without Apple Intelligence it finds the questions and numbers you said.")
                    }
                }
                if let problem {
                    Label(problem, systemImage: "exclamationmark.circle").foregroundStyle(Theme.error)
                }
            }
            .navigationTitle(kind == .call ? "Recruiter call" : "How did it go?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { close() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(words.isEmpty || recorder.state == .recording || isCrisis)
                }
            }
            .interactiveDismissDisabled(!words.isEmpty)
        }
        .onChange(of: scenePhase) { _, phase in if phase != .active { recorder.stop() } }
        .onDisappear { recorder.reset() }
    }

    // MARK: Speaking

    @ViewBuilder
    private var speakSection: some View {
        Section {
            if !LiveTranscriber.supported {
                Label("This iPhone can’t turn speech into text on the phone. Type it below.", systemImage: "mic.slash")
                    .foregroundStyle(Theme.ink2)
            } else {
                Button {
                    if recorder.state == .recording { recorder.stop() }
                    else { interview = nil; call = nil; Task { await recorder.start() } }
                } label: {
                    Label(recorder.state == .recording ? "Stop" : recorder.state == .stopped ? "Say more" : "Talk",
                          systemImage: recorder.state == .recording ? "stop.circle.fill" : "mic.circle")
                        .font(.headline)
                }
                .disabled(recorder.state == .starting)
                if !recorder.text.isEmpty {
                    Text(recorder.text).font(.callout).foregroundStyle(Theme.ink2).textSelection(.enabled)
                }
                if let p = recorder.problem {
                    Label(p, systemImage: "exclamationmark.circle").font(.footnote).foregroundStyle(Theme.error)
                }
            }
        }
    }

    // MARK: Results

    @ViewBuilder
    private func interviewResults(_ notes: InterviewDebriefNotes) -> some View {
        Section {
            if notes.questions.isEmpty {
                Text("No questions found. Say them like “They asked me about a time I failed.”")
                    .foregroundStyle(Theme.ink2)
            }
            ForEach(notes.questions, id: \.self) { q in
                Toggle(q, isOn: Binding(get: { keepQuestions.contains(q) },
                                        set: { on in if on { keepQuestions.insert(q) } else { keepQuestions.remove(q) } }))
            }
        } header: {
            Text("Questions they asked")
        } footer: {
            Text("Ticked ones go to “Questions you were asked” on the Interview tab, to practice.")
        }
        if !notes.wentWell.isEmpty || !notes.workOn.isEmpty {
            Section("How it went") {
                ForEach(notes.wentWell, id: \.self) { Label($0, systemImage: "checkmark.circle") }
                ForEach(notes.workOn, id: \.self) { Label($0, systemImage: "arrow.up.circle") }
            }
        }
        if let app, let round {
            Section {
                TextField("Interviewer’s first name (optional)", text: $interviewer)
                    .textContentType(.givenName)
                    .onChange(of: interviewer) { _, v in if v.count > 40 { interviewer = String(v.prefix(40)) } }
                let note = DebriefRules.thankYou(company: app.company, role: app.role, round: round.name,
                                                 interviewer: interviewer, point: notes.wentWell.first)
                Text(note).font(.callout).textSelection(.enabled)
                ShareLink("Copy or send", item: note)
                Toggle("Add “Send a thank-you” to today’s top 3", isOn: $addThankYouTask)
                    .disabled(store.topThree.count >= CareerStore.topTaskLimit)
            } header: {
                Text("Thank-you note")
            } footer: {
                Text("Send it within a day. Fill in the [brackets]; it only uses what you said.")
            }
        }
    }

    @ViewBuilder
    private func callResults(_ notes: CallDebriefNotes) -> some View {
        Section {
            if notes.pay == nil && notes.decideInDays == nil && notes.start == nil {
                Text("No pay or dates found. Your notes are still saved to this job.").foregroundStyle(Theme.ink2)
            }
            if let pay = notes.pay { Toggle("Pay: \(pay)", isOn: $usePay) }
            if let days = notes.decideInDays, let by = Demo.calendar.date(byAdding: .day, value: days, to: Demo.today) {
                Toggle("Decide by \(by.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))", isOn: $useDecideBy)
            }
            if let start = notes.start { Toggle("Start: \(start)", isOn: $useStart) }
            ForEach(notes.nextSteps, id: \.self) { Label($0, systemImage: "arrow.right.circle") }
        } header: {
            Text("Add to this job")
        } footer: {
            Text("Ticked items fill in the offer details, and a decide-by date goes on your timeline. Only numbers you said are used.")
        }
    }

    // MARK: Actions

    private func makeNotes() async {
        working = true
        problem = nil
        defer { working = false }
        recorder.stop()
        switch kind {
        case .interview:
            let notes = await NotesAI.interviewDebrief(words, company: app?.company ?? "", round: round?.name ?? "")
            interview = notes
            keepQuestions = Set(notes.questions)
        case .call:
            call = await NotesAI.callDebrief(words)
        }
    }

    private func save() {
        recorder.stop()
        let said = words
        guard !said.isEmpty else { return }
        guard let app else {
            problem = "This job was removed, so there’s nowhere to save this. Copy your notes first if you need them."
            return
        }
        let date = Demo.today.formatted(.dateTime.month(.abbreviated).day())
        switch kind {
        case .interview(let roundID):
            guard var rounds = app.rounds, let i = rounds.firstIndex(where: { $0.id == roundID }) else {
                problem = "This round was removed, so there’s nowhere to save this. Copy your notes first if you need them."
                return
            }
            var lines = ["Debrief \(date)"]
            var asked: [String] = []
            if let interview {
                asked = interview.questions.filter { keepQuestions.contains($0) }
                if !asked.isEmpty { lines.append("Asked:\n" + asked.map { "• \($0)" }.joined(separator: "\n")) }
                if !interview.wentWell.isEmpty { lines.append("Went well:\n" + interview.wentWell.map { "• \($0)" }.joined(separator: "\n")) }
                if !interview.workOn.isEmpty { lines.append("Work on:\n" + interview.workOn.map { "• \($0)" }.joined(separator: "\n")) }
            }
            // Always keep what you said: the notes above are a summary, not a replacement.
            lines.append("In my words: \(said)")
            guard let combined = DebriefRules.fit(rounds[i].notes, lines.joined(separator: "\n")) else {
                problem = "The round’s notes are full (2,000 characters). Clear some old notes first."
                return
            }
            rounds[i].notes = combined
            rounds[i].done = true
            store.setRounds(app.id, rounds)
            // Only after the round's notes are saved.
            store.addAskedQuestions(asked, applicationID: app.id)
            if interview != nil, addThankYouTask, store.topThree.count < CareerStore.topTaskLimit {
                store.addTask("Send a thank-you to \(app.company)")
            }
        case .call:
            var facts: [String] = []
            if let c = call {
                if let pay = c.pay { facts.append("pay \(pay)") }
                if let start = c.start { facts.append("start \(start)") }
                facts += c.nextSteps
            }
            let block = "Call \(date)" + (facts.isEmpty ? "" : ": " + facts.joined(separator: "; ")) + "\nIn my words: \(said)"
            guard let combined = DebriefRules.fit(app.callNotes ?? "", block) else {
                problem = "This job’s call notes are full (2,000 characters). Clear them first."
                return
            }
            store.updateApplication(app.id) { a in
                a.callNotes = combined
                guard let c = call else { return }
                let wantsOffer = (usePay && c.pay != nil) || (useDecideBy && c.decideInDays != nil) || (useStart && c.start != nil)
                guard wantsOffer else { return }
                var o = a.offer ?? OfferDetails()
                // Never overwrite what the student already typed.
                if usePay, let pay = c.pay, o.pay.isEmpty { o.pay = pay }
                if useDecideBy, let days = c.decideInDays, o.decideBy == nil {
                    o.decideBy = Demo.calendar.date(byAdding: .day, value: days, to: Demo.today)
                }
                if useStart, let start = c.start, o.notes.count + start.count < 480 {
                    o.notes = o.notes.isEmpty ? "Start: \(start)" : o.notes + "\nStart: \(start)"
                }
                a.offer = o
            }
        }
        close()
    }

    private func close() {
        recorder.reset()
        dismiss()
    }
}
