import SwiftUI

// The coach's screen (CoachSession.swift): the conversation so far, then one big control for what
// happens now: listen, answer, wait, or see your scores and plan.

struct CoachSessionView: View {
    let question: PracticeQuestion
    /// Called with the rating to save when the student finishes.
    let onFinish: (PracticeRating) -> Void
    @Environment(CareerStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("coachSpeaksAloud") private var speakAloud = true
    @State private var session: CoachSession?
    @State private var saved = false

    var body: some View {
        NavigationStack {
            Group {
                if let session {
                    content(session)
                } else {
                    ProgressView()
                }
            }
            .background(Theme.background)
            .navigationTitle("Interview coach")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(session?.phase == .finished ? "Done" : "End") { end() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        speakAloud.toggle()
                        session?.speakAloud = speakAloud
                    } label: {
                        Label(speakAloud ? "Coach speaks" : "Coach is muted",
                              systemImage: speakAloud ? "speaker.wave.2.fill" : "speaker.slash")
                    }
                }
            }
        }
        .task {
            guard session == nil else { return }
            let s = CoachSession(question: question, focus: store.coaching.isOn ? store.coaching.focus : [], speakAloud: speakAloud)
            session = s
        }
        .onChange(of: scenePhase) { _, phase in
            // No background audio: leaving the app stops listening; tap Done to use what was heard.
            if phase != .active { session?.recorder.stop(); session?.skipSpeaking() }
        }
        .onDisappear { session?.cancel() }
    }

    @ViewBuilder
    private func content(_ s: CoachSession) -> some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(question.category)
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                        if s.turns.isEmpty {
                            Text(question.text).font(.title2.bold())
                            if !s.focus.isEmpty {
                                AgentNote(title: "From your last sessions", text: "Working on: \(s.focus.prefix(2).map(\.name).joined(separator: ", ")). \(s.focus[0].tip)")
                            }
                            Text("The coach asks the question out loud, then listens. Answer as if it’s the real interview, and tap Done when you finish. It may ask a follow-up or two. Speech is turned into text on this iPhone, and nothing is saved except your scores.")
                                .font(.subheadline)
                                .foregroundStyle(Theme.ink2)
                        }
                        ForEach(s.turns) { turn in
                            bubble(turn.asked, coach: true)
                            if !turn.answer.isEmpty {
                                bubble(turn.answer, coach: false)
                            }
                            if let reaction = turn.reaction {
                                bubble(reaction, coach: true)
                            }
                        }
                        if s.phase == .listening, !s.recorder.text.isEmpty {
                            bubble(s.recorder.text, coach: false, live: true)
                        }
                        if s.phase == .crisis {
                            AgentNote(text: CrisisSafety.reply)
                        }
                        if s.phase == .finished, let summary = s.summary {
                            results(summary)
                        }
                        Color.clear.frame(height: 1).id("bottom")
                    }
                    .padding()
                }
                .onChange(of: s.turns.count) { proxy.scrollTo("bottom", anchor: .bottom) }
                .onChange(of: s.phase) { proxy.scrollTo("bottom", anchor: .bottom) }
            }
            controls(s)
                .padding()
                .background(.bar)
        }
    }

    private func bubble(_ text: String, coach: Bool, live: Bool = false) -> some View {
        HStack {
            if !coach { Spacer(minLength: 40) }
            VStack(alignment: .leading, spacing: 2) {
                Text(coach ? "Coach" : live ? "You (listening…)" : "You")
                    .font(.caption.bold())
                    .foregroundStyle(coach ? Theme.agent : Theme.ink2)
                Text(text)
                    .foregroundStyle(live ? Theme.ink2 : Theme.ink)
            }
            .padding(10)
            .background(coach ? Theme.agentSoft : Theme.ink2.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
            if coach { Spacer(minLength: 40) }
        }
    }

    @ViewBuilder
    private func controls(_ s: CoachSession) -> some View {
        VStack(spacing: 8) {
            if let notice = s.notice {
                Label(notice, systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(Theme.error)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            switch s.phase {
            case .ready:
                if LiveTranscriber.supported {
                    wide(s.turns.isEmpty ? "Start" : "Try again", "play.fill") { Task { await s.start() } }
                } else {
                    Text("This iPhone can’t turn speech into text on the phone, so the coach can’t listen. Practice from the tips instead.")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
            case .speaking:
                HStack {
                    Label("The coach is speaking…", systemImage: "waveform")
                        .foregroundStyle(Theme.ink2)
                    Spacer()
                    Button("Skip") { s.skipSpeaking() }
                }
            case .listening:
                HStack {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Label(Duration.seconds(s.recorder.elapsed(at: context.date)).formatted(.time(pattern: .minuteSecond)),
                              systemImage: "mic.fill")
                            .monospacedDigit()
                            .foregroundStyle(Theme.error)
                    }
                    Spacer()
                    Text("Aim for under 2 minutes").font(.footnote).foregroundStyle(Theme.ink2)
                }
                wide("Done answering", "checkmark") { Task { await s.doneAnswering() } }
            case .thinking:
                HStack { ProgressView(); Text("The coach is thinking…").foregroundStyle(Theme.ink2) }
                    .frame(maxWidth: .infinity, minHeight: 44)
            case .finished:
                if let summary = s.summary {
                    wide(saved ? "Saved" : "Save as \(summary.scores.suggestedRating.name)", "checkmark.circle") {
                        save(s, summary)
                        end()
                    }
                }
            case .crisis:
                wide("Close", "xmark") { end() }
            }
        }
    }

    private func wide(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.borderedProminent)
        .tint(Theme.agent)
    }

    private func results(_ summary: CoachSession.Summary) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("How you did").font(.headline)
            scoreRow("Structure", summary.scores.structure, "Clear start, your actions, a result")
            scoreRow("Specifics", summary.scores.specifics, "Details, numbers, your own part")
            scoreRow("Delivery", summary.scores.delivery, "Pace, length, filler words")
            if summary.focus.isEmpty {
                Text("Nothing to fix on this one. Try a harder question next.")
            } else {
                Text("Focus next time").font(.subheadline.bold()).padding(.top, 4)
                ForEach(summary.focus.prefix(3), id: \.self) { spot in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(spot.name).fontWeight(.medium)
                        Text(spot.tip).font(.footnote).foregroundStyle(Theme.ink2)
                    }
                }
            }
            let next = store.nextCoachQuestion
            if next.id != question.id {
                Text("Up next: “\(next.text)” Start it from Interview → Your coach.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            Text(summary.usedAI ? "Coached by Apple Intelligence on this iPhone." : "Coached by Career Pilot’s built-in rules, on this iPhone.")
                .font(.caption2)
                .foregroundStyle(Theme.ink2)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.agentSoft, in: RoundedRectangle(cornerRadius: 12))
    }

    private func scoreRow(_ name: String, _ score: Int, _ hint: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(name).fontWeight(.medium)
                Spacer()
                Text("\(score) / 5").monospacedDigit()
            }
            HStack(spacing: 4) {
                ForEach(1...5, id: \.self) { i in
                    Capsule().fill(i <= score ? Theme.agent : Theme.ink2.opacity(0.2)).frame(height: 6)
                }
            }
            .accessibilityHidden(true)
            Text(hint).font(.caption).foregroundStyle(Theme.ink2)
        }
        .accessibilityElement(children: .combine)
    }

    private func save(_ s: CoachSession, _ summary: CoachSession.Summary) {
        guard !saved else { return }
        saved = true
        store.recordCoaching(questionID: question.id, scores: summary.scores, spots: Set(summary.focus))
        onFinish(summary.scores.suggestedRating)
    }

    private func end() {
        session?.cancel()
        dismiss()
    }
}
