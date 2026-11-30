import AVFoundation
import Foundation
import Observation
import Speech

// Turns speech into text while you talk, on this iPhone only: Apple's speech recognition with
// requiresOnDeviceRecognition, so the audio never goes to Apple or anyone else. The audio itself is
// never saved: each moment of sound is handed to the recognizer and dropped. Only the text is kept,
// and only if you choose to save something from it.
//
// Used by "Record a chat" on a coffee chat (RecordChatSheet.swift) and "Record my answer" in
// interview practice (PracticeRecorder.swift).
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

    private let engine = AVAudioEngine()
    private let box = RequestBox()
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
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.removeTap(onBus: 0)
            let box = self.box
            // Runs on the audio thread: hand the sound to the recognizer, keep nothing.
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                box.append(buffer)
            }
            if state == .idle { finished = ""; partial = "" } else { commitPartial() }
            startedAt = .now
            stoppedAt = nil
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
        if state == .recording { tearDown() }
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

    private func commitPartial() {
        guard !partial.isEmpty else { return }
        finished = finished.isEmpty ? partial : finished + " " + partial
        partial = ""
    }

    /// Starts (or restarts) a recognition stretch. On-device recognition can end a stretch on its own
    /// after a long pause, so a new one starts while still recording.
    private func startRecognition() {
        guard let recognizer else { return }
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
        request.addsPunctuation = true
        box.set(request)
        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            let text = result?.bestTranscription.formattedString
            let isFinal = result?.isFinal ?? false
            Task { @MainActor [weak self] in
                guard let self, self.state == .recording else { return }
                if let text { self.partial = text }
                if isFinal || error != nil {
                    self.commitPartial()
                    self.startRecognition()
                }
            }
        }
    }

    private func tearDown() {
        limitTask?.cancel()
        limitTask = nil
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        box.endAudio()
        task?.cancel()
        task = nil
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
