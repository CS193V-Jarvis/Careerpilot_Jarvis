import SwiftUI

// The interview agent's screens (logic in InterviewAgent.swift): pick an interviewer and a role,
// then a chat. Answer by typing or speaking; "Help me answer" drafts an answer from your own
// stories and resume lines, which you can use, edit and say back.

struct InterviewAgentSetup: View {
    @Environment(CareerStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var persona: InterviewPersona = .manager
    /// The job to interview for ("" = general practice). Starts as the job the Interview tab is preparing for.
    @State var applicationID = ""
    @State private var started: InterviewAgent?

    var body: some View {
        NavigationStack {
            Form {
                Section("Who's interviewing you?") {
                    ForEach(InterviewPersona.allCases) { p in
                        Button {
                            persona = p
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: p.symbol).frame(width: 24).foregroundStyle(Theme.agent)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(p.name).foregroundStyle(Theme.ink)
                                    Text(p.about).font(.footnote).foregroundStyle(Theme.ink2)
                                }
                                Spacer()
                                if persona == p { Image(systemName: "checkmark").foregroundStyle(Theme.agent) }
                            }
                        }
                        .accessibilityAddTraits(persona == p ? .isSelected : [])
                    }
                }
                Section {
                    Picker("For", selection: $applicationID) {
                        Text("General practice").tag("")
                        ForEach(store.activeApplications) { app in Text("\(app.company) · \(app.role)").tag(app.id) }
                    }
                } footer: {
                    Text(CloudAI.isOn
                         ? "The interviewer is Claude, through Career Pilot's cloud AI. For a saved role, it first searches trusted sites for how that company runs this interview (only the company, role and round name are sent; one of your 20 prep searches a day). It gets the role and its job post. Your stories and resume lines are sent only when you tap Help me answer."
                         : "The interviewer runs on this iPhone (Apple Intelligence, or built-in questions without it).")
                }
                Section {
                    Button {
                        let app = store.application(applicationID)
                        let id = applicationID
                        started = InterviewAgent(persona: persona, role: app?.role ?? "", company: app?.company ?? "", job: app?.jobText ?? "",
                                                 research: { round in await store.research(for: id, round: round) })
                    } label: {
                        Label("Start the interview", systemImage: "play.fill")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .listRowBackground(Theme.agent)
                }
            }
            .navigationTitle("Interview agent")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
            .navigationDestination(item: $started) { agent in
                InterviewChatView(agent: agent)
            }
        }
    }
}

extension InterviewAgent: Hashable {
    nonisolated static func == (a: InterviewAgent, b: InterviewAgent) -> Bool { a === b }
    nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}

struct InterviewChatView: View {
    let agent: InterviewAgent
    @Environment(CareerStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @State private var reply = ""
    @State private var recorder = LiveTranscriber()
    /// Voice mode, like the coach: the interviewer speaks each question, then listens for the answer.
    @AppStorage("agentVoiceMode") private var voiceMode = true
    @State private var voice = CoachVoice()
    @State private var speaking = false
    /// The last interviewer message that was read aloud, so each is spoken once.
    @State private var spokenID: UUID?

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        companyBanner
                        ForEach(agent.messages) { m in
                            bubble(m)
                            if m.role == .interviewer, let draft = agent.drafts[m.id] {
                                draftCard(draft)
                            }
                            if m.role == .interviewer, m.id == agent.lastQuestion?.id, !agent.finished, agent.drafts[m.id] == nil {
                                Button {
                                    Task { await draft(for: m) }
                                } label: {
                                    if agent.drafting == m.id {
                                        HStack { ProgressView(); Text("Drafting from your stories…") }
                                    } else {
                                        Label("Help me answer", systemImage: "wand.and.stars")
                                    }
                                }
                                .buttonStyle(.bordered)
                                .disabled(agent.drafting != nil)
                            }
                        }
                        if agent.thinking {
                            HStack { ProgressView(); Text("The interviewer is thinking…").foregroundStyle(Theme.ink2) }
                        }
                        Color.clear.frame(height: 1).id("end")
                    }
                    .padding()
                }
                .onChange(of: agent.messages.count) { proxy.scrollTo("end", anchor: .bottom) }
                .onChange(of: agent.drafts.count) { proxy.scrollTo("end", anchor: .bottom) }
            }
            inputBar
        }
        .background(Theme.background)
        .navigationTitle(agent.persona.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    voiceMode.toggle()
                    if !voiceMode { voice.stop(); stopListening() }
                } label: {
                    Label(voiceMode ? "Voice mode on" : "Voice mode off",
                          systemImage: voiceMode ? "speaker.wave.2.fill" : "speaker.slash")
                }
            }
            ToolbarItem(placement: .status) {
                Text(agent.source.rawValue).font(.caption).foregroundStyle(Theme.ink2)
            }
        }
        .task { await agent.start() }
        // A new question from the interviewer: in voice mode, say it, then listen for the answer.
        .onChange(of: agent.messages.last?.id) { _, _ in
            guard voiceMode, let last = agent.messages.last, last.role == .interviewer, last.id != spokenID else { return }
            spokenID = last.id
            Task { await speakThenListen(last.text) }
        }
        .onChange(of: scenePhase) { _, phase in if phase != .active { voice.stop(); stopListening() } }
        .onDisappear { voice.stop(); recorder.reset(); LiveTranscriber.deactivateAudio() }
    }

    /// What makes this interview specific to the company, and where it came from.
    @ViewBuilder
    private var companyBanner: some View {
        switch agent.companyState {
        case .general:
            EmptyView()
        case .needsCloud:
            Label("Turn on the cloud AI (Profile → Where your AI runs) for questions specific to \(agent.company).", systemImage: "info.circle")
                .font(.footnote).foregroundStyle(Theme.ink2)
        case .searching:
            HStack { ProgressView(); Text("Looking up how \(agent.company) runs this interview…").font(.footnote).foregroundStyle(Theme.ink2) }
        case .nothingFound:
            Label("No reports found for \(agent.company), so these are general questions for this kind of interview.", systemImage: "info.circle")
                .font(.footnote).foregroundStyle(Theme.ink2)
        case .found:
            if let prep = agent.prep {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Specific to \(agent.company)", systemImage: "building.2").font(.caption.bold()).foregroundStyle(Theme.agent)
                    if !prep.overview.isEmpty { Text(prep.overview).font(.footnote) }
                    if !prep.questions.isEmpty {
                        Text("\(prep.questions.count) question\(prep.questions.count == 1 ? "" : "s") reported by candidates may come up.")
                            .font(.footnote).foregroundStyle(Theme.ink2)
                    }
                    ForEach(Array(prep.sources.enumerated()), id: \.offset) { _, source in
                        if let url = source.url.safeWebLink {
                            Link(destination: url) {
                                Label("\(source.label): \(source.url.host() ?? "")", systemImage: "arrow.up.right.square").font(.caption)
                            }
                        }
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
            }
        }
    }

    private func bubble(_ m: InterviewAgent.Message) -> some View {
        HStack {
            if m.role == .student { Spacer(minLength: 40) }
            VStack(alignment: .leading, spacing: 2) {
                Text(m.role == .interviewer ? "Interviewer" : m.role == .student ? "You" : "Career Pilot")
                    .font(.caption.bold())
                    .foregroundStyle(m.role == .student ? Theme.ink2 : Theme.agent)
                Text(m.text).textSelection(.enabled)
            }
            .padding(10)
            .background(m.role == .student ? Theme.ink2.opacity(0.1) : Theme.agentSoft, in: RoundedRectangle(cornerRadius: 12))
            if m.role != .student { Spacer(minLength: 40) }
        }
    }

    @ViewBuilder
    private func draftCard(_ d: DraftAnswer) -> some View {
        if d == InterviewAgent.crisisDraft {
            // The fixed crisis reply (issue #219): shown as the app's own note, not as an answer to use.
            AgentNote(text: d.answer)
        } else {
            answerCard(d)
        }
    }

    private func answerCard(_ d: DraftAnswer) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("A draft from your own stories", systemImage: "wand.and.stars")
                .font(.caption.bold())
                .foregroundStyle(Theme.agent)
            Text(d.answer).textSelection(.enabled)
            if let story = d.story {
                Text("Uses your story “\(story)”").font(.caption).foregroundStyle(Theme.ink2)
            }
            ForEach(d.tips, id: \.self) { Text("• \($0)").font(.footnote).foregroundStyle(Theme.ink2) }
            if d.answer.contains("[") {
                Text("Fill in the [brackets] with what's true for you.").font(.footnote.weight(.semibold))
            }
            HStack {
                Button("Use as my answer") { reply = d.answer }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.agent)
                    .foregroundStyle(.white)
                Button("Copy") { UIPasteboard.general.string = d.answer }
                    .buttonStyle(.bordered)
                Button {
                    stopListening()
                    Task { await voice.speak(d.answer) }
                } label: {
                    Label("Listen", systemImage: "speaker.wave.2")
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Hear this answer read aloud")
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
    }

    private var inputBar: some View {
        VStack(spacing: 6) {
            if let problem = recorder.problem {
                Text(problem).font(.footnote).foregroundStyle(Theme.error).frame(maxWidth: .infinity, alignment: .leading)
            }
            if agent.finished {
                Text("Interview over. Scroll up for help with any answer, or go back to start another.")
                    .font(.footnote).foregroundStyle(Theme.ink2)
            } else if speaking {
                HStack {
                    Label("The interviewer is speaking…", systemImage: "waveform").foregroundStyle(Theme.ink2)
                    Spacer()
                    Button("Skip") { voice.stop() }
                }
            } else if voiceMode, recorder.state == .recording {
                // Hands-free: say your answer, then tap Done.
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        TimelineView(.periodic(from: .now, by: 1)) { context in
                            Label(Duration.seconds(recorder.elapsed(at: context.date)).formatted(.time(pattern: .minuteSecond)),
                                  systemImage: "mic.fill")
                                .monospacedDigit()
                                .foregroundStyle(Theme.error)
                        }
                        Spacer()
                        Button("Type instead") { stopListening() }.font(.footnote)
                    }
                    if !recorder.text.isEmpty {
                        Text(recorder.text).font(.footnote).foregroundStyle(Theme.ink2).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Button {
                        stopListening()
                        let text = reply
                        reply = ""
                        Task { await agent.answer(text) }
                    } label: {
                        Label("Done answering", systemImage: "checkmark")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.agent)
                    .disabled(recorder.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && reply.isEmpty)
                }
            } else {
                HStack(alignment: .bottom, spacing: 8) {
                    TextField(recorder.state == .recording ? "Listening…" : "Type or tap the mic to answer", text: $reply, axis: .vertical)
                        .lineLimit(1...6)
                        .textFieldStyle(.roundedBorder)
                    if LiveTranscriber.supported {
                        Button {
                            if recorder.state == .recording { stopListening() } else { Task { await recorder.start() } }
                        } label: {
                            Image(systemName: recorder.state == .recording ? "stop.circle.fill" : "mic.circle")
                                .font(.title2)
                                .foregroundStyle(recorder.state == .recording ? Theme.error : Theme.agent)
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel(recorder.state == .recording ? "Stop listening" : "Answer by speaking")
                    }
                    Button {
                        stopListening()
                        let text = reply
                        reply = ""
                        Task { await agent.answer(text) }
                    } label: {
                        Image(systemName: "arrow.up.circle.fill").font(.title2).frame(width: 44, height: 44)
                    }
                    .disabled(reply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || agent.thinking)
                    .accessibilityLabel("Send answer")
                }
                if recorder.state == .recording, !recorder.text.isEmpty {
                    Text(recorder.text).font(.footnote).foregroundStyle(Theme.ink2).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding()
        .background(.bar)
    }

    /// Says the interviewer's line, then (still in voice mode, interview not over) listens for the answer.
    private func speakThenListen(_ text: String) async {
        stopListening()
        speaking = true
        await voice.speak(text)
        speaking = false
        guard voiceMode, !agent.finished, LiveTranscriber.supported, recorder.state != .recording else { return }
        await recorder.start()
    }

    private func stopListening() {
        guard recorder.state == .recording else { return }
        recorder.stop()
        let heard = recorder.text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !heard.isEmpty { reply = reply.isEmpty ? heard : reply + " " + heard }
        recorder.reset()
    }

    private func draft(for question: InterviewAgent.Message) async {
        await agent.draft(for: question, stories: store.stories, lines: store.bullets.map(\.text),
                          headline: store.headline, goal: store.goalTitle, attempt: reply)
    }
}
