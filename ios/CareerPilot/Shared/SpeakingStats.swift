import Foundation

// Pace, length and filler words for a practice answer said out loud (Interview/PracticeRecorder.swift).
// Plain counting, no AI, so it works on every iPhone. Checked by npm run store:check.

/// Pace and filler words for a practice answer. Works on every iPhone, no AI needed.
struct SpeakingStats: Equatable {
    let words: Int
    let seconds: Int
    let fillers: [String: Int]

    var wordsPerMinute: Int { seconds > 0 ? Int(Double(words) / Double(seconds) * 60) : 0 }
    var fillerCount: Int { fillers.values.reduce(0, +) }

    /// Filler words people say in interviews. "Like" is left out: it's often a real word.
    static let fillerWords = ["um", "uh", "erm", "you know", "kind of", "sort of", "basically", "i mean"]

    init(text: String, seconds: TimeInterval) {
        let lower = text.lowercased()
        let tokens = lower.split { !$0.isLetter && $0 != "'" }.map(String.init)
        words = tokens.count
        self.seconds = Int(seconds.rounded())
        var found: [String: Int] = [:]
        for filler in Self.fillerWords {
            let parts = filler.split(separator: " ").map(String.init)
            guard tokens.count >= parts.count else { continue }
            var count = 0
            for i in 0...(tokens.count - parts.count) where Array(tokens[i..<i + parts.count]) == parts {
                count += 1
            }
            if count > 0 { found[filler] = count }
        }
        fillers = found
    }

    /// A plain-English note about pace. Interview answers are usually easiest to follow around 120–160 words a minute.
    var paceNote: String {
        guard seconds >= 10, words >= 15 else { return "Too short to judge your pace." }
        switch wordsPerMinute {
        case ..<110: return "A calm pace (\(wordsPerMinute) words a minute). Make sure the pauses don’t get long."
        case 110...170: return "A good pace (\(wordsPerMinute) words a minute)."
        default: return "A bit fast (\(wordsPerMinute) words a minute). Try a short pause after each point."
        }
    }

    var lengthNote: String {
        let m = seconds / 60, s = seconds % 60
        let time = m > 0 ? "\(m) min \(s) s" : "\(s) s"
        return seconds > 150 ? "\(time): try to land it in about 2 minutes." : "\(time) long."
    }
}
