import AVFoundation
import Foundation
import Observation
import Speech

// Turns speech into text while you talk, on this iPhone only: Apple's speech recognition with
// requiresOnDeviceRecognition, so the audio never goes to Apple or anyone else. The audio itself is
// never saved: each moment of sound is handed to the recognizer and dropped. Only the text is kept,
// and only if you choose to save something from it.
//
// Used by the interview coach (CoachSessionView.swift), the mock interview (InterviewAgentView.swift)
// and the "How did it go?" / "Recruiter call notes" sheets (DebriefSheet.swift). Coffee chats don't
// record.
//
// Limits: recording stops when the app leaves the screen (no background audio) and after an hour.
// Recognition on the phone is less accurate in noisy places.

@MainActor
@Observable
final class LiveTranscriber {
    enum State: Equatable { case idle, starting, recording, stopped }

    private(set) var state = State.idle
    /// Text from earlier stretches of the recording (the recognizer is restarted when it stops on its own).
    private var finished = ""
    /// The current stretch, still being recognized.
    private var partial = ""
    private(set) var problem: String?
    private(set) var startedAt: Date?
    private(set) var stoppedAt: Date?

    var text: String { [finished, partial].filter { !$0.isEmpty }.joined(separator: " ") }

    /// How long it's been recording, or how long it recorded.
    func elapsed(at now: Date = .now) -> TimeInterval {
        guard let startedAt else { return 0 }
        return (stoppedAt ?? now).timeIntervalSince(startedAt)
    }

    static let maxDuration: TimeInterval = 60 * 60

    /// A fresh engine for each recording: reusing one after the audio session changed (the coach's
    /// voice speaks between answers) could leave it delivering no sound.
    private var engine = AVAudioEngine()
    private let box = RequestBox()
    /// Which recognition stretch is current. Callbacks from an older one (a cancelled or finished
    /// task can still report a little later) are ignored, so the last answer never leaks into this one.
    private var generation = 0
    /// Quick restarts after errors, so a recognizer that keeps failing can't spin in a loop.
    private var quickRestarts = 0
    private var stretchStarted = Date.distantPast
    private var task: SFSpeechRecognitionTask?
    private var recognizer: SFSpeechRecognizer?
    private var limitTask: Task<Void, Never>?

    /// Whether this iPhone can recognize speech on the phone in its language.
    static var supported: Bool {
        (SFSpeechRecognizer(locale: .current) ?? SFSpeechRecognizer(locale: Locale(identifier: "en-US")))?
            .supportsOnDeviceRecognition ?? false
    }

    func start() async {
        guard state == .idle || state == .stopped else { return }
        problem = nil
        state = .starting
        guard let recognizer = SFSpeechRecognizer(locale: .current) ?? SFSpeechRecognizer(locale: Locale(identifier: "en-US")),
              recognizer.supportsOnDeviceRecognition else {
            fail("This iPhone can’t turn speech into text on the phone, so recording isn’t available. You can still type your notes.")
            return
        }
        guard await Self.speechAllowed() else {
            fail("To record, turn on Speech Recognition for Career Pilot in Settings → Privacy & Security.")
            return
        }
        guard await AVAudioApplication.requestRecordPermission() else {
            fail("To record, turn on the Microphone for Career Pilot in Settings → Privacy & Security.")
            return
        }
        self.recognizer = recognizer
        do {
            // One mode for listening and the coach's voice (CoachVoice), so nothing switches between turns.
            try Self.activateAudio()
            engine = AVAudioEngine()
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else {
                fail("The microphone isn’t available right now. Try again in a moment.")
                return
            }
            input.removeTap(onBus: 0)
            let box = self.box
            // Runs on the audio thread: hand the sound to the recognizer, keep nothing.
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                box.append(buffer)
            }
            if state == .idle { finished = ""; partial = "" } else { commitPartial() }
            startedAt = .now
            stoppedAt = nil
            quickRestarts = 0
            startRecognition()
            engine.prepare()
            try engine.start()
            state = .recording
            limitTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(Self.maxDuration))
                guard !Task.isCancelled else { return }
                self?.stop()
            }
        } catch {
            tearDown()
            fail("Recording couldn’t start. Try again.")
        }
    }

    func stop() {
        guard state == .recording || state == .starting else { return }
        tearDown()
        commitPartial()
        stoppedAt = .now
        state = .stopped
    }

    /// Clears the text (after it's saved or thrown away).
    func reset() {
        if state == .recording || state == .starting { tearDown() }
        finished = ""
        partial = ""
        startedAt = nil
        stoppedAt = nil
        problem = nil
        state = .idle
    }

    // MARK: - Private

    private func fail(_ message: String) {
        problem = message
        state = finished.isEmpty ? .idle : .stopped
    }

    /// A new transcription of the current stretch. Usually it's the same words so far, maybe with a
    /// correction, plus a few more. But after a pause, recent iOS starts a new sentence without
    /// saying the last one was final: the update holds only the words after the pause. Replacing
    /// the text then lost everything before it (only the last few words were kept), so when an
    /// update is suddenly much shorter, the earlier words are saved first.
    private func receive(_ text: String) {
        if Self.startsNewSentence(old: partial, new: text) { commitPartial() }
        partial = text
    }

    /// True when `new` is the start of a new sentence rather than a correction of `old`: it has at
    /// most half as many words. A correction can merge or fix a word or two but never drops half.
    static func startsNewSentence(old: String, new: String) -> Bool {
        let before = old.split(whereSeparator: \.isWhitespace).count
        let now = new.split(whereSeparator: \.isWhitespace).count
        return before >= 2 && now * 2 <= before
    }

    private func commitPartial() {
        guard !partial.isEmpty else { return }
        finished = finished.isEmpty ? partial : finished + " " + partial
        partial = ""
    }

    /// Starts (or restarts) a recognition stretch. On-device recognition can end a stretch on its own
    /// after a long pause, so a new one starts while still recording.
    private func startRecognition() {
        guard let recognizer else { return }
        generation += 1
        let mine = generation
        stretchStarted = .now
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
        request.addsPunctuation = true
        box.set(request)
        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            let text = result?.bestTranscription.formattedString
            let isFinal = result?.isFinal ?? false
            Task { @MainActor [weak self] in
                guard let self, self.state == .recording, mine == self.generation else { return }
                if let text { self.receive(text) }
                guard isFinal || error != nil else { return }
                self.commitPartial()
                // An error right after starting, again and again, means recognition isn't working:
                // stop with what was heard instead of looping.
                if error != nil, Date.now.timeIntervalSince(self.stretchStarted) < 1.5 {
                    self.quickRestarts += 1
                    if self.quickRestarts > 4 {
                        self.problem = "Speech recognition stopped. What was heard so far is kept."
                        self.stop()
                        return
                    }
                    try? await Task.sleep(for: .milliseconds(400))
                    guard self.state == .recording, mine == self.generation else { return }
                }
                self.startRecognition()
            }
        }
    }

    private func tearDown() {
        limitTask?.cancel()
        limitTask = nil
        generation += 1 // late callbacks from this recording are ignored from now on
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        box.endAudio()
        task?.cancel()
        task = nil
        // The audio session stays active: the coach's voice speaks next. CoachSession.cancel
        // and the recording screens' reset() turn it off at the end.
    }

    /// Play and record in one mode (speaker, not the earpiece), for this and the coach's voice.
    static func activateAudio() throws {
        let session = AVAudioSession.sharedInstance()
        if session.category != .playAndRecord {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothHFP, .duckOthers])
        }
        try session.setActive(true)
    }

    static func deactivateAudio() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private static func speechAllowed() async -> Bool {
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized: return true
        case .notDetermined:
            return await withCheckedContinuation { done in
                SFSpeechRecognizer.requestAuthorization { done.resume(returning: $0 == .authorized) }
            }
        default: return false
        }
    }
}

/// The current recognition request, shared with the audio thread.
private final class RequestBox: @unchecked Sendable {
    private let lock = NSLock()
    private var request: SFSpeechAudioBufferRecognitionRequest?

    func set(_ new: SFSpeechAudioBufferRecognitionRequest) {
        lock.lock(); let old = request; request = new; lock.unlock()
        old?.endAudio()
    }

    func append(_ buffer: AVAudioPCMBuffer) {
        lock.lock(); let current = request; lock.unlock()
        current?.append(buffer)
    }

    func endAudio() {
        lock.lock(); let old = request; request = nil; lock.unlock()
        old?.endAudio()
    }
}
