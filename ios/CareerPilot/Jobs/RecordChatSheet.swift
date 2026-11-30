import SwiftUI

// "Record a chat" on a coffee chat, like a meeting-notes app but all on this iPhone:
// 1. Confirm the person agreed to be recorded (required before the Record button works).
// 2. Record while jotting your own notes. Speech becomes text on the phone; audio is never saved.
// 3. Apple Intelligence (on the phone) turns your notes and the transcript into key points, your
//    to-dos and a follow-up date. You check them, then save them to this person's notes.
// The full transcript isn't kept: it's the other person's words. Without Apple Intelligence you can
// choose to add it to the notes yourself.

struct RecordChatSheet: View {
    let contactID: String
    @Environment(CareerStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    @State private var recorder = LiveTranscriber()
    @State private var agreed = false
    @State private var myNotes = ""
    @State private var notes: ChatNotes?
    @State private var summarizing = false
    @State private var problem: String?
    @State private var useFollowUp = true
    @State private var includeTranscript = false
    @State private var confirmingDiscard = false

    static let notesLimit = 2000

    private var person: Contact? { store.contact(contactID) }
    private var name: String { person.map { $0.name.split(separator: " ").first.map(String.init) ?? $0.name } ?? "They" }
    private var isCrisis: Bool { CrisisSafety.isCrisis(recorder.text + " " + myNotes) }

    var body: some View {
        NavigationStack {
            Form {
                if recorder.state == .idle {
                    consentSection
                }
                recordSection
                Section {
                    TextField("Rough notes while you talk: advice, names, next steps", text: $myNotes, axis: .vertical)
                        .lineLimit(3...8)
                } header: {
                    Text("Your notes")
                }
                if recorder.state == .stopped || (!myNotes.isEmpty && recorder.state == .idle) {
                    notesSection
                }
            }
            .navigationTitle("Chat with \(name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if recorder.text.isEmpty && myNotes.isEmpty { close() } else { confirmingDiscard = true }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(recorder.state == .recording || saveText.isEmpty)
                }
            }
            .confirmationDialog("Throw away this chat?", isPresented: $confirmingDiscard, titleVisibility: .visible) {
                Button("Throw away", role: .destructive) { close() }
            } message: {
                Text("Your notes and the transcript haven’t been saved.")
            }
            .interactiveDismissDisabled(recorder.state == .recording || !recorder.text.isEmpty || !myNotes.isEmpty)
        }
        // No background recording: leaving the app stops it, and what was heard so far stays.
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { recorder.stop() }
        }
        .onDisappear { recorder.reset(); LiveTranscriber.deactivateAudio() }
    }

    // MARK: Sections

    private var consentSection: some View {
        Section {
            Toggle("\(name) agreed to be recorded", isOn: $agreed)
        } header: {
            Text("Ask first")
        } footer: {
            Text("In California and many other places, everyone in a conversation has to agree to a recording. Don’t record job interviews or recruiter calls: take notes instead. Speech is turned into text on this iPhone, and the audio is never saved.")
        }
    }

    @ViewBuilder
    private var recordSection: some View {
        Section {
            if !LiveTranscriber.supported {
                Label("This iPhone can’t turn speech into text on the phone. You can still type your notes.", systemImage: "mic.slash")
                    .foregroundStyle(Theme.ink2)
            } else {
                HStack {
                    recordButton
                    Spacer()
                    if recorder.state != .idle {
                        TimelineView(.periodic(from: .now, by: 1)) { context in
                            Text(Duration.seconds(recorder.elapsed(at: context.date)).formatted(.time(pattern: .minuteSecond)))
                                .monospacedDigit()
                                .foregroundStyle(recorder.state == .recording ? Theme.error : Theme.ink2)
                        }
                    }
                }
                if !recorder.text.isEmpty {
                    Text(recorder.text)
                        .font(.callout)
                        .foregroundStyle(Theme.ink2)
                        .textSelection(.enabled)
                        .frame(maxHeight: 220, alignment: .bottom)
                }
            }
            if let problem = recorder.problem ?? problem {
                Label(problem, systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(Theme.error)
            }
        } header: {
            Text("Recording")
        } footer: {
            if recorder.state == .recording {
                Text("Keep Career Pilot open: recording stops if you leave the app.")
            }
        }
    }

    private var recordButton: some View {
        Button {
            if recorder.state == .recording {
                recorder.stop()
            } else {
                notes = nil
                Task { await recorder.start() }
            }
        } label: {
            Label(recorder.state == .recording ? "Stop" : recorder.state == .stopped ? "Record more" : "Record",
                  systemImage: recorder.state == .recording ? "stop.circle.fill" : "record.circle")
                .font(.headline)
        }
        .tint(Theme.error)
        .disabled(!agreed && recorder.state == .idle || recorder.state == .starting)
        .accessibilityHint(agreed || recorder.state != .idle ? "" : "First confirm they agreed to be recorded")
    }

    @ViewBuilder
    private var notesSection: some View {
        Section {
            if isCrisis {
                AgentNote(text: CrisisSafety.reply)
            } else if let notes {
                if !notes.points.isEmpty {
                    bulletList("Key points", notes.points)
                }
                if !notes.todos.isEmpty {
                    bulletList("Your to-dos", notes.todos)
                }
                if let days = notes.followUpInDays {
                    Toggle("Follow up in \(days) day\(days == 1 ? "" : "s")", isOn: $useFollowUp)
                }
            } else if NotesAI.isAvailable, !recorder.text.isEmpty || !myNotes.isEmpty {
                Button {
                    Task { await summarize() }
                } label: {
                    if summarizing {
                        HStack { ProgressView(); Text("Making notes…") }
                    } else {
                        Label("Make notes with Apple Intelligence", systemImage: "sparkles")
                    }
                }
                .disabled(summarizing)
            } else if !recorder.text.isEmpty {
                Toggle("Add the transcript to \(name)’s notes", isOn: $includeTranscript)
            }
        } header: {
            Text("Notes to save")
        } footer: {
            Text(notes == nil && !NotesAI.isAvailable
                 ? "Apple Intelligence isn’t on this iPhone, so your own notes are saved. The transcript is only kept if you add it."
                 : "Check these before saving. They’re made on this iPhone and saved to \(name)’s notes. The transcript isn’t kept.")
        }
    }

    private func bulletList(_ title: String, _ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption.bold()).foregroundStyle(Theme.ink2)
            ForEach(lines, id: \.self) { Text("• \($0)") }
        }
    }

    // MARK: Actions

    private func summarize() async {
        summarizing = true
        problem = nil
        defer { summarizing = false }
        do {
            notes = try await NotesAI.chatNotes(transcript: recorder.text, myNotes: myNotes, person: person?.name ?? "")
        } catch {
            problem = "Couldn’t make notes. Your notes and the transcript are still here."
        }
    }

    /// What gets added to the person's notes.
    private var saveText: String {
        var parts: [String] = []
        if let notes, !isCrisis {
            if !notes.points.isEmpty { parts.append(notes.points.map { "• \($0)" }.joined(separator: "\n")) }
            if !notes.todos.isEmpty { parts.append("To do:\n" + notes.todos.map { "• \($0)" }.joined(separator: "\n")) }
        }
        let mine = myNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !mine.isEmpty { parts.append("My notes: \(mine)") }
        if includeTranscript, notes == nil, !recorder.text.isEmpty { parts.append("Transcript: \(recorder.text)") }
        guard !parts.isEmpty else { return "" }
        let date = Demo.today.formatted(.dateTime.month(.abbreviated).day())
        return "Chat on \(date)\n" + parts.joined(separator: "\n")
    }

    private func save() {
        recorder.stop()
        let block = saveText
        guard !block.isEmpty else { return }
        let existing = (person?.notes ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let combined = existing.isEmpty ? block : existing + "\n\n" + block
        // A person's notes hold 2,000 characters. Never cut what's already there.
        guard combined.count <= Self.notesLimit else {
            problem = "That’s more than \(name)’s notes can hold (2,000 characters). Shorten your notes\(includeTranscript ? ", leave out the transcript" : ""), or clear old notes first."
            return
        }
        let days = useFollowUp ? notes?.followUpInDays : nil
        store.logChat(contactID)
        store.updateContact(contactID) { c in
            c.notes = combined
            if let days { c.followUp = Demo.calendar.date(byAdding: .day, value: days, to: Demo.today) }
        }
        close()
    }

    private func close() {
        recorder.reset()
        LiveTranscriber.deactivateAudio()
        dismiss()
    }
}
