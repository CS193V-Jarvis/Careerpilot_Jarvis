import AVFoundation
import Foundation
import Observation

// One coaching session on one interview question, like a mock interview with a coach:
// 1. The coach asks the question (and reads it aloud with the iPhone's own voice, unless muted).
// 2. You type your answer and send it. Nothing is recorded: there's no microphone.
// 3. The coach reacts in a sentence or two and asks a follow-up, like a real interviewer
//    (at most 2 follow-ups, so 3 answers in all).
// 4. At the end: scores for structure, specifics and delivery, what to focus on next time, and a
//    suggested rating. Weak spots are remembered (CoachMemory) to focus the next session.
// Who coaches, best first: Claude (when the cloud AI is on), with the job, the company research and the
// student's own resume lines and stories in view, so follow-ups build on what they said and fit the
// company; then Apple Intelligence on this iPhone; then the rules (CoachRules.swift). With Claude, the
// end of the question also brings strengths, the one fix, and a stronger answer built only from their facts.

@MainActor
@Observable
final class CoachSession {
    enum Phase: Equatable { case ready, speaking, answering, thinking, finished, crisis }

    struct Turn: Identifiable, Equatable {
        let id = UUID()
        let asked: String
        var answer = ""
        /// About how long the answer would take to say (it's typed), for the length advice.
        var seconds: TimeInterval = 0
        /// What the coach said about this answer.
        var reaction: String?
    }

    enum Source: Equatable { case claude, apple, rules }

    /// The coach's review at the end (Claude only).
    struct Review: Equatable {
        let strengths: [String]
        let topFix: String
        /// A stronger answer from the student's own facts; "[...]" marks a detail for them to fill in.
        let stronger: String
    }

    struct Summary: Equatable {
        let scores: CoachScores
        let focus: [WeakSpot]
        let source: Source
        var review: Review?
        var usedAI: Bool { source != .rules }
    }

    /// The job and the student's facts, for the cloud coach. Nil for a question not tied to a job.
    struct Context {
        var applicationID: String?
        var company: String
        var role: String
        var job: String
        var lines: [String]
        var stories: [CloudAI.StoryData]
        /// Gets (and saves) the company research; called once, while the question is read out.
        var research: (() async -> CompanyResearch?)?
    }

    let question: PracticeQuestion
    let focus: [WeakSpot]
    let context: Context?
    private var research: CompanyResearch?
    private var researchTask: Task<Void, Never>?
    private(set) var phase = Phase.ready
    private(set) var turns: [Turn] = []
    private(set) var summary: Summary?
    private(set) var notice: String?
    /// The answer being typed.
    var draft = ""
    let voice = CoachVoice()
    var speakAloud: Bool {
        didSet { if !speakAloud { voice.stop() } }
    }

    private var aiScores: [(structure: Int, specifics: Int)] = []
    private var aiSpots: Set<WeakSpot> = []
    private var source = Source.rules

    init(question: PracticeQuestion, focus: [WeakSpot], speakAloud: Bool, context: Context? = nil) {
        self.question = question
        self.focus = focus
        self.speakAloud = speakAloud
        self.context = context
    }

    /// The coach's opening: the question, with a nudge toward a weak spot from earlier sessions.
    var opening: String {
        let nudge = focus.first.map { " Last time we worked on \($0.name.lowercased()), so keep that in mind." } ?? ""
        let forWhom = context.map { $0.company.isEmpty ? "" : " for \($0.company)" } ?? ""
        return "Here’s your question\(forWhom).\(nudge) \(question.text)"
    }

    func start() async {
        notice = nil
        turns = [Turn(asked: question.text)]
        // Look up the company while the question is read out, so the follow-ups can use it.
        if researchTask == nil, CloudAI.isOn, let lookup = context?.research {
            researchTask = Task { [weak self] in
                let found = await lookup()
                self?.research = found
            }
        }
        await say(opening)
        startAnswering()
    }

    /// What the cloud coach gets: this question, the job, the research and the answers so far.
    private func cloudRequest(followUpsLeft: Int) -> CloudAI.CoachRequest {
        CloudAI.CoachRequest(
            question: question.text, category: question.category, tip: question.tip,
            company: context?.company ?? "", role: context?.role ?? "", job: String((context?.job ?? "").prefix(2500)),
            prep: research.map(\.context), focus: focus.map(\.name),
            stories: Array((context?.stories ?? []).prefix(8)), lines: Array((context?.lines ?? []).prefix(20)),
            turns: turns.map { .init(asked: $0.asked, answer: $0.answer) }, followUpsLeft: followUpsLeft)
    }

    /// The student finished answering.
    func doneAnswering() async {
        guard phase == .answering, var turn = turns.last else { return }
        let answer = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard answer.split(separator: " ").count >= 3 else {
            notice = "Write a little more: answer as you would in the real interview."
            return
        }
        if CrisisSafety.isCrisis(answer) {
            phase = .crisis
            return
        }
        turn.answer = answer
        turn.seconds = Self.spokenSeconds(answer)
        turns[turns.count - 1] = turn
        phase = .thinking
        notice = nil

        let check = AnswerCheck(answer: answer, seconds: turn.seconds, category: question.category, question: question.text)
        let followUpsLeft = CoachAI.maxFollowUps - (turns.count - 1)
        var reaction = Self.rulesReaction(check)
        var followUp = check.followUp(category: question.category, asked: turns.map(\.asked), question: question.text)
        if followUpsLeft <= 0 { followUp = nil }

        var coached = false
        if CloudAI.isOn {
            if let task = researchTask { await task.value } // usually done while the student answered
            let request = cloudRequest(followUpsLeft: max(0, followUpsLeft))
            if let cloud = await Self.withTimeLimit(25, { try await CloudAI.coachTurn(request) }) {
                if cloud.crisis == true { phase = .crisis; return }
                coached = true
                source = .claude
                // Cleaned on the phone too, like every AI answer (AIDisplay.swift, issue #227).
                let cloudReaction = AIDisplay.clean(cloud.reaction), cloudFollowUp = AIDisplay.clean(cloud.followUp)
                if !cloudReaction.isEmpty { reaction = cloudReaction }
                followUp = followUpsLeft > 0 && !cloudFollowUp.isEmpty ? cloudFollowUp : nil
                aiScores.append((cloud.structure, cloud.specifics))
                aiSpots.formUnion(cloud.weakSpots.compactMap(WeakSpot.init(rawValue:)))
            }
        }
        if !coached, CoachAI.isAvailable,
           let ai = await Self.withTimeLimit(20, { [question, focus] in
               try await CoachAI.react(question: question, turns: self.turns.map { ($0.asked, $0.answer) },
                                       focus: focus, followUpsLeft: followUpsLeft)
           }) {
            if source == .rules { source = .apple }
            if !ai.reaction.isEmpty { reaction = ai.reaction }
            followUp = ai.followUp
            aiScores.append((ai.structure, ai.specifics))
            // Apple's model over-reports these three (evals: coach/strong_star), so the rules must agree.
            aiSpots.formUnion(ai.weakSpots.filter { spot in
                switch spot {
                case .noResult: !check.hasResult
                case .noNumbers: !check.hasNumbers
                case .teamNotYou: check.weCount >= check.iCount
                default: true
                }
            })
        }
        turns[turns.count - 1].reaction = reaction

        if let followUp {
            turns.append(Turn(asked: followUp))
            await say("\(reaction) \(followUp)")
            startAnswering()
        } else {
            finish()
            await review()
            if let summary {
                let tip = summary.review.map { $0.topFix.isEmpty ? "" : " The one thing to change: \($0.topFix)" }
                    ?? summary.focus.first.map { " Next time, focus on this: \($0.tip)" } ?? " That was a strong answer."
                await say("\(reaction) Structure \(summary.scores.structure), specifics \(summary.scores.specifics), delivery \(summary.scores.delivery), out of 5.\(tip)")
            }
            phase = .finished
        }
    }

    /// Skips the coach's voice and goes straight to answering (or the results).
    func skipSpeaking() {
        voice.stop()
    }

    func cancel() {
        researchTask?.cancel()
        voice.stop()
        CoachVoice.deactivateAudio()
    }

    /// About how long a typed answer would take to say, at 140 words a minute, so the length
    /// advice ("try to land it in about 2 minutes") still fits a real interview.
    static func spokenSeconds(_ answer: String) -> TimeInterval {
        Double(answer.split { $0.isWhitespace }.count) / 140 * 60
    }

    /// The answer, or nil if it fails or takes longer than `seconds` (then the rules coach answers).
    static func withTimeLimit<T: Sendable>(_ seconds: Double, _ work: @escaping @Sendable () async throws -> T) async -> T? {
        await withTaskGroup(of: T?.self) { group in
            group.addTask { try? await work() }
            group.addTask { try? await Task.sleep(for: .seconds(seconds)); return nil }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first
        }
    }

    // MARK: - Private

    private func say(_ text: String) async {
        guard speakAloud else { return }
        phase = .speaking
        await voice.speak(text)
    }

    /// The student's turn: an empty box to type the answer in.
    private func startAnswering() {
        draft = ""
        phase = .answering
    }

    /// Scores for the whole question: structure and specifics from Apple Intelligence when it ran,
    /// otherwise from the rules; delivery always from the rules, over all the answers.
    private func finish() {
        let answered = turns.filter { !$0.answer.isEmpty }
        let checks = answered.map { AnswerCheck(answer: $0.answer, seconds: $0.seconds, category: question.category, question: question.text) }
        let all = AnswerCheck(answer: answered.map(\.answer).joined(separator: " "),
                              seconds: answered.map(\.seconds).reduce(0, +),
                              category: question.category, question: question.text)
        func mean(_ xs: [Int]) -> Int { xs.isEmpty ? 3 : Int((Double(xs.reduce(0, +)) / Double(xs.count)).rounded()) }
        let structure = aiScores.isEmpty ? mean(checks.map(\.scores.structure)) : mean(aiScores.map(\.structure))
        // The first answer counts most for specifics: follow-ups are there to fill gaps.
        let specifics = aiScores.isEmpty ? (checks.first?.scores.specifics ?? 3) : mean(aiScores.map(\.specifics))
        let delivery = mean(checks.map(\.scores.delivery))
        let scores = CoachScores(structure: CoachScores.clamp(structure), specifics: CoachScores.clamp(specifics),
                                 delivery: CoachScores.clamp(delivery))
        // Weak spots from the first answer (follow-ups often fix them) plus delivery across all answers.
        var spots = Set(checks.first?.weakSpots ?? [])
        spots.formUnion(all.weakSpots.filter { [.tooFast, .fillers].contains($0) })
        spots.formUnion(aiSpots)
        let order = WeakSpot.allCases
        summary = Summary(scores: scores, focus: spots.sorted { order.firstIndex(of: $0)! < order.firstIndex(of: $1)! },
                          source: source)
    }

    /// Claude's review of the whole question: strengths, the one fix, a stronger answer. Skipped without
    /// the cloud AI; if it fails, the scores and focus from `finish()` stand on their own.
    private func review() async {
        guard CloudAI.isOn, source == .claude else { return }
        let request = cloudRequest(followUpsLeft: 0)
        guard let r = await Self.withTimeLimit(30, { try await CloudAI.coachReview(request) }), r.crisis != true else { return }
        // Cleaned on the phone too, like every AI answer (AIDisplay.swift, issue #227). `stronger` has a Copy button.
        let review = Review(strengths: r.strengths.map(AIDisplay.clean).filter { !$0.isEmpty },
                            topFix: AIDisplay.clean(r.topFix), stronger: AIDisplay.clean(r.stronger))
        guard !review.topFix.isEmpty || !review.stronger.isEmpty else { return }
        summary?.review = review
    }

    /// The rules' reaction: one thing that worked, one thing to improve.
    static func rulesReaction(_ c: AnswerCheck) -> String {
        let worked = c.hasResult ? "You ended with a result. Good."
            : c.hasNumbers ? "Good use of a number."
            : c.iCount > c.weCount ? "You were clear about your own part."
            : "Thanks, that’s a start."
        let improve = c.weakSpots.first.map { " \($0.tip)" } ?? " Keep it this tight in the real interview."
        return worked + improve
    }
}

/// The coach's voice: the iPhone's built-in speech, which runs on the phone.
@MainActor
final class CoachVoice: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var finished: CheckedContinuation<Void, Never>?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String) async {
        stop()
        await Self.activateAudio()
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: AVSpeechSynthesisVoice.currentLanguageCode())
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 1.02
        // If the voice never reports that it finished, don't wait forever: about 0.6 s a word, plus slack.
        let limit = Double(text.split(separator: " ").count) * 0.6 + 4
        let watchdog = Task { [weak self] in
            try? await Task.sleep(for: .seconds(limit))
            guard !Task.isCancelled else { return }
            self?.stop()
        }
        await withCheckedContinuation { done in
            finished = done
            synthesizer.speak(utterance)
        }
        watchdog.cancel()
    }

    func stop() {
        if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
        resume()
    }

    /// Turning the audio on or off can take a moment, so it runs off the main thread (otherwise
    /// the screen can freeze briefly). One queue, so "off" and "on" happen in the order asked.
    private static let audioQueue = DispatchQueue(label: "CareerPilot.coach-voice")

    /// Playback only: the app never uses the microphone.
    static func activateAudio() async {
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            audioQueue.async {
                let session = AVAudioSession.sharedInstance()
                try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
                try? session.setActive(true)
                done.resume()
            }
        }
    }

    static func deactivateAudio() {
        audioQueue.async {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }

    private func resume() {
        finished?.resume()
        finished = nil
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in self.resume() }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in self.resume() }
    }
}
