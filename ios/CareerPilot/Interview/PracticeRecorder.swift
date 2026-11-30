import SwiftUI

// "Record my answer" in interview practice (#104): say your answer out loud, then see it as text with
// your pace, length and filler words (no AI needed), plus coaching from Apple Intelligence where the
// iPhone has it. All on this iPhone: the audio is never saved, and the transcript is gone when the
// practice sheet closes.

struct PracticeRecorder: View {
    let question: PracticeQuestion
    @Environment(\.scenePhase) private var scenePhase

    @State private var recorder = LiveTranscriber()
    @State private var feedback: PracticeFeedback?
    @State private var coaching = false
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !LiveTranscriber.supported {
                Label("This iPhone can’t turn speech into text on the phone, so answer out loud without recording.", systemImage: "mic.slash")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            } else {
                HStack {
                    Button {
                        if recorder.state == .recording {
                            recorder.stop()
                            Task { await coach() }
                        } else {
                            feedback = nil
                            problem = nil
                            recorder.reset()
                            Task { await recorder.start() }
                        }
                    } label: {
                        Label(recorder.state == .recording ? "Stop" : recorder.state == .stopped ? "Try again" : "Record my answer",
                              systemImage: recorder.state == .recording ? "stop.circle.fill" : "mic.circle")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(recorder.state == .recording ? Theme.error : Theme.agent)
                    .disabled(recorder.state == .starting)
                    Spacer()
                    if recorder.state == .recording {
                        TimelineView(.periodic(from: .now, by: 1)) { context in
                            Text(Duration.seconds(recorder.elapsed(at: context.date)).formatted(.time(pattern: .minuteSecond)))
                                .monospacedDigit()
                                .foregroundStyle(Theme.error)
                        }
                    }
                }
                if recorder.state == .idle {
                    Text("Only text is kept while this is open. The audio is never saved.")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                if !recorder.text.isEmpty {
                    Text(recorder.text)
                        .font(.callout)
                        .foregroundStyle(Theme.ink2)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.ink2.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                }
                if recorder.state == .stopped, !recorder.text.isEmpty {
                    results
                }
            }
            if let problem = recorder.problem ?? problem {
                Label(problem, systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(Theme.error)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { recorder.stop() }
        }
        .onDisappear { recorder.reset() }
    }

    @ViewBuilder
    private var results: some View {
        if CrisisSafety.isCrisis(recorder.text) {
            AgentNote(text: CrisisSafety.reply)
        } else {
            let stats = SpeakingStats(text: recorder.text, seconds: recorder.elapsed())
            VStack(alignment: .leading, spacing: 4) {
                Text("How it sounded").font(.caption.bold()).foregroundStyle(Theme.ink2)
                Text("• \(stats.lengthNote)")
                Text("• \(stats.paceNote)")
                if stats.fillerCount > 0 {
                    let list = stats.fillers.sorted { $0.value > $1.value }.map { "“\($0.key)” \($0.value)×" }.joined(separator: ", ")
                    Text("• Filler words: \(list). Pausing instead sounds more confident.")
                } else {
                    Text("• No filler words. Nice.")
                }
            }
            if coaching {
                HStack { ProgressView(); Text("Apple Intelligence is reading your answer…").font(.footnote) }
            } else if let feedback {
                VStack(alignment: .leading, spacing: 4) {
                    if !feedback.worked.isEmpty {
                        Text("What worked").font(.caption.bold()).foregroundStyle(Theme.ink2)
                        ForEach(feedback.worked, id: \.self) { Text("• \($0)") }
                    }
                    if !feedback.tryNext.isEmpty {
                        Text("Try next time").font(.caption.bold()).foregroundStyle(Theme.ink2).padding(.top, 4)
                        ForEach(feedback.tryNext, id: \.self) { Text("• \($0)") }
                    }
                    Text("Apple Intelligence, on this iPhone")
                        .font(.caption2)
                        .foregroundStyle(Theme.ink2)
                }
            }
        }
    }

    private func coach() async {
        guard NotesAI.isAvailable, recorder.text.split(separator: " ").count >= 15,
              !CrisisSafety.isCrisis(recorder.text) else { return }
        coaching = true
        defer { coaching = false }
        do {
            feedback = try await NotesAI.practiceFeedback(question: question.text, answer: recorder.text)
        } catch {
            problem = "Couldn’t get coaching this time. Your pace and filler words are above."
        }
    }
}
