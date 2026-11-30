import AVFoundation
import Foundation
import Observation

// One coaching session on one interview question, like a mock interview with a coach:
// 1. The coach says the question out loud (the iPhone's own voice), then listens.
// 2. You answer out loud; tap "Done" when you finish. Speech becomes text on the phone, never audio.
// 3. The coach reacts in a sentence or two and asks a follow-up, like a real interviewer
//    (at most 2 follow-ups, so 3 answers in all).
// 4. At the end: scores for structure, specifics and delivery, what to focus on next time, and a
//    suggested rating. Weak spots are remembered (CoachMemory) to focus the next session.
// Apple Intelligence runs the coach when this iPhone has it; otherwise the rules do (CoachRules.swift).
// Nothing leaves the phone.

@MainActor
@Observable
final class CoachSession {
    enum Phase: Equatable { case ready, speaking, listening, thinking, finished, crisis }

    struct Turn: Identifiable, Equatable {
        let id = UUID()
        let asked: String
        var answer = ""
        var seconds: TimeInterval = 0
        /// What the coach said about this answer.
        var reaction: String?
    }

    struct Summary: Equatable {
        let scores: CoachScores
        let focus: [WeakSpot]
        let usedAI: Bool
    }

    let question: PracticeQuestion
    let focus: [WeakSpot]
    private(set) var phase = Phase.ready
    private(set) var turns: [Turn] = []
    private(set) var summary: Summary?
    private(set) var notice: String?
    let recorder = LiveTranscriber()
    let voice = CoachVoice()
    var speakAloud: Bool {
        didSet { if !speakAloud { voice.stop() } }
    }

    private var aiScores: [(structure: Int, specifics: Int)] = []
    private var aiSpots: Set<WeakSpot> = []
    private var usedAI = false

    init(question: PracticeQuestion, focus: [WeakSpot], speakAloud: Bool) {
        self.question = question
        self.focus = focus
        self.speakAloud = speakAloud
    }

    /// The coach's opening: the question, with a nudge toward a weak spot from earlier sessions.
    var opening: String {
        let nudge = focus.first.map { " Last time we worked on \($0.name.lowercased()), so keep that in mind." } ?? ""
        return "Here’s your question.\(nudge) \(question.text)"
    }

    func start() async {
        notice = nil
        turns = [Turn(asked: question.text)]
        await say(opening)
        await listen()
    }

    /// The student finished answering.
    func doneAnswering() async {
        guard phase == .listening, var turn = turns.last else { return }
        recorder.stop()
        let answer = recorder.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard answer.split(separator: " ").count >= 3 else {
            notice = "I didn’t catch that. Try again when you’re ready."
            await listen()
            return
        }
        if CrisisSafety.isCrisis(answer) {
            phase = .crisis
            return
        }
        turn.answer = answer
        turn.seconds = recorder.elapsed()
        turns[turns.count - 1] = turn
        phase = .thinking
        notice = nil

        let check = AnswerCheck(answer: answer, seconds: turn.seconds, category: question.category)
        let followUpsLeft = CoachAI.maxFollowUps - (turns.count - 1)
        var reaction = Self.rulesReaction(check)
        var followUp = check.followUp(category: question.category, asked: turns.map(\.asked))
        if followUpsLeft <= 0 { followUp = nil }

        if CoachAI.isAvailable,
           let ai = await Self.withTimeLimit(20, { [question, focus] in
               try await CoachAI.react(question: question, turns: self.turns.map { ($0.asked, $0.answer) },
                                       focus: focus, followUpsLeft: followUpsLeft)
           }) {
            usedAI = true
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
            await listen()
        } else {
            finish()
            if let summary {
                let tip = summary.focus.first.map { " Next time, focus on this: \($0.tip)" } ?? " That was a strong answer."
                await say("\(reaction) Structure \(summary.scores.structure), specifics \(summary.scores.specifics), delivery \(summary.scores.delivery), out of 5.\(tip)")
            }
            phase = .finished
        }
    }

    /// Skips the coach's voice and goes straight to listening (or the results).
    func skipSpeaking() {
        voice.stop()
    }

    func cancel() {
        voice.stop()
        recorder.reset()
        LiveTranscriber.deactivateAudio()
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

    private func listen() async {
        recorder.reset()
        phase = .listening
        await recorder.start()
        if let problem = recorder.problem {
            notice = problem
            phase = .ready
        }
    }

    /// Scores for the whole question: structure and specifics from Apple Intelligence when it ran,
    /// otherwise from the rules; delivery always from the rules, over all the answers.
    private func finish() {
        let answered = turns.filter { !$0.answer.isEmpty }
        let checks = answered.map { AnswerCheck(answer: $0.answer, seconds: $0.seconds, category: question.category) }
        let all = AnswerCheck(answer: answered.map(\.answer).joined(separator: " "),
                              seconds: answered.map(\.seconds).reduce(0, +),
                              category: question.category)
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
                          usedAI: usedAI)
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
        try? LiveTranscriber.activateAudio()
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
