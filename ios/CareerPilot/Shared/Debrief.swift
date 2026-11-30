import Foundation

// Debriefs: right after an interview round or a recruiter call, the student says (or types) how it
// went, in their own words. The app never records the interviewer or recruiter: everyone has to agree
// to a recording, and many companies don't allow it.
//
// From the debrief:
//   - an interview round: the questions they were asked (saved for practice on the Interview tab),
//     what went well, what to work on, and a thank-you note to send within a day
//   - a recruiter call: pay, a decide-by date, a start date and next steps, to check and add to the job
// Apple Intelligence (on the phone) helps when it's there; these rules are the fallback and the safety
// check: any number the AI gives (pay, days) must appear in what the student said.

/// A question an interviewer asked, kept for practice.
struct AskedQuestion: Identifiable, Codable, Equatable {
    var id = UUID().uuidString
    var text: String
    var company: String
    var applicationID: String
    var date: Date
    var practiced = false
}

struct InterviewDebriefNotes: Equatable {
    var questions: [String]
    var wentWell: [String]
    var workOn: [String]
}

struct CallDebriefNotes: Equatable {
    /// Exactly as said, like "$45 an hour". Nil unless its number is in the student's words.
    var pay: String?
    /// Days from today to decide, if said ("by Friday" isn't counted; "a week" or "10 days" is).
    var decideInDays: Int?
    var start: String?
    var nextSteps: [String]
}

enum DebriefRules {
    static let maxQuestions = 8
    static let maxAsked = 100
    static let maxText = 6000

    /// Sentences that are questions: ending in "?", or after "they asked (me)" / "asked me".
    static func questions(in text: String) -> [String] {
        var found: [String] = []
        let sentences = text.replacingOccurrences(of: "\n", with: ". ")
            .split(omittingEmptySubsequences: true) { ".!".contains($0) }
        for raw in sentences {
            var parts = raw.split(separator: "?", omittingEmptySubsequences: false).map(String.init)
            let endsWithQuestion = raw.contains("?")
            if endsWithQuestion { parts.removeLast() } else { parts = [String(raw)] }
            for piece in parts {
                var s = piece.trimmingCharacters(in: .whitespacesAndNewlines)
                let lower = s.lowercased()
                var isQuestion = endsWithQuestion
                for lead in ["they asked me ", "she asked me ", "he asked me ", "they asked ", "she asked ", "he asked ",
                             "asked me ", "the question was ", "first question was ", "next question was "] {
                    if let r = lower.range(of: lead) {
                        s = String(s[r.upperBound...]).trimmingCharacters(in: .whitespaces)
                        isQuestion = true
                        break
                    }
                }
                for filler in ["to ", "about ", "if ", "whether "] where s.lowercased().hasPrefix(filler) && !endsWithQuestion {
                    s = String(s.dropFirst(filler.count))
                }
                guard isQuestion, s.split(separator: " ").count >= 3 else { continue }
                let cleaned = s.prefix(1).uppercased() + s.dropFirst()
                let line = String(cleaned.prefix(200)) + (cleaned.hasSuffix("?") ? "" : "?")
                if !found.contains(where: { sameQuestion($0, line) }) { found.append(line) }
            }
        }
        return Array(found.prefix(maxQuestions))
    }

    /// Same words, ignoring case and punctuation.
    static func sameQuestion(_ a: String, _ b: String) -> Bool { key(a) == key(b) }

    static func key(_ s: String) -> String {
        s.lowercased().filter { $0.isLetter || $0.isNumber || $0 == " " }
            .split(separator: " ").joined(separator: " ")
    }

    /// The numbers in a piece of text, like ["45", "8000"] for "$45/hr or $8,000".
    static func numbers(in text: String) -> [String] {
        var out: [String] = [], current = ""
        for ch in text + " " {
            if ch.isNumber { current.append(ch) }
            else if ch == "," || ch == ".", !current.isEmpty { continue }
            else if !current.isEmpty { out.append(current); current = "" }
        }
        return out
    }

    /// True when every number in `line` is also in `source` (so the AI can't make one up).
    static func numbersAreFrom(_ line: String, in source: String) -> Bool {
        let have = Set(numbers(in: source))
        return numbers(in: line).allSatisfy { have.contains($0) }
    }

    /// Pay as said: "$45 an hour", "$8,000 a month", "45 dollars an hour". Nil if none.
    static func pay(in text: String) -> String? {
        let words = text.replacingOccurrences(of: "\n", with: " ").split(separator: " ").map(String.init)
        for (i, w) in words.enumerated() {
            let isDollar = w.hasPrefix("$") && w.dropFirst().first?.isNumber == true
            let isNumberThenDollars = w.first?.isNumber == true && i + 1 < words.count && words[i + 1].lowercased().hasPrefix("dollar")
            guard isDollar || isNumberThenDollars else { continue }
            let end = min(words.count, i + (isNumberThenDollars ? 4 : 3))
            var phrase = words[i..<end].joined(separator: " ")
            let lower = phrase.lowercased()
            // Keep "an hour", "a month", "/hr", "per year"; stop at the next sentence.
            if let cut = phrase.firstIndex(where: { ".;!?".contains($0) }) { phrase = String(phrase[..<cut]) }
            if !["hour", "hr", "month", "year", "week", "k", "/"].contains(where: { lower.contains($0) }) {
                phrase = isNumberThenDollars ? words[i...i + 1].joined(separator: " ") : w
            }
            return String(phrase.trimmingCharacters(in: .punctuationCharacters.subtracting(CharacterSet(charactersIn: "$"))).prefix(60))
        }
        return nil
    }

    /// Days to decide: "in a week", "two weeks", "10 days", "by the end of the week" isn't a number.
    static func decideInDays(in text: String) -> Int? {
        let lower = text.lowercased()
        guard ["decide", "decision", "deadline", "get back", "let them know", "respond", "answer"].contains(where: { lower.contains($0) })
        else { return nil }
        let words = ["one": 1, "a": 1, "two": 2, "three": 3, "four": 4, "five": 5, "seven": 7, "ten": 10, "fourteen": 14]
        let tokens = lower.split { !$0.isLetter && !$0.isNumber }.map(String.init)
        for (i, t) in tokens.enumerated() where i + 1 < tokens.count {
            let n = Int(t) ?? words[t]
            guard let n else { continue }
            let unit = tokens[i + 1]
            if unit.hasPrefix("day") { return (1...60).contains(n) ? n : nil }
            if unit.hasPrefix("week") { return (1...8).contains(n) ? n * 7 : nil }
        }
        return nil
    }

    /// When no AI: the plain rules.
    static func interviewFallback(_ text: String) -> InterviewDebriefNotes {
        InterviewDebriefNotes(questions: questions(in: text), wentWell: [], workOn: [])
    }

    static func callFallback(_ text: String) -> CallDebriefNotes {
        CallDebriefNotes(pay: pay(in: text), decideInDays: decideInDays(in: text), start: nil, nextSteps: [])
    }

    /// A thank-you note to send after an interview. Only facts the student gave; brackets for the rest.
    static func thankYou(company: String, role: String, round: String, interviewer: String, point: String?) -> String {
        let hi = interviewer.trimmingCharacters(in: .whitespaces).isEmpty ? "Hi [name]," : "Hi \(interviewer),"
        let talked = point.map { "I especially enjoyed talking about \($0.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ".")))." }
            ?? "I especially enjoyed talking about [something from the conversation]."
        return """
            \(hi)

            Thank you for taking the time to talk with me today about the \(role) role at \(company). \(talked)

            The \(round.lowercased()) made me even more excited about the team. Please let me know if I can share anything else.

            Best,
            [your name]
            """
    }
}

extension CareerStore {
    /// Saves new questions from a debrief for practice (no repeats, newest first, at most 100).
    func addAskedQuestions(_ texts: [String], applicationID: String) {
        guard let app = application(applicationID) else { return }
        // The first time a question was said wins (it's usually the cleaner one); keep the order said.
        var unique: [String] = []
        for text in texts {
            let line = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if !line.isEmpty, !unique.contains(where: { DebriefRules.sameQuestion($0, line) }) { unique.append(line) }
        }
        for line in unique.reversed() {
            guard !askedQuestions.contains(where: { DebriefRules.sameQuestion($0.text, line) }) else { continue }
            askedQuestions.insert(AskedQuestion(text: String(line.prefix(200)), company: app.company,
                                                applicationID: app.id, date: Demo.today), at: 0)
        }
        if askedQuestions.count > DebriefRules.maxAsked { askedQuestions = Array(askedQuestions.prefix(DebriefRules.maxAsked)) }
    }

    func setAskedPracticed(_ id: String, _ practiced: Bool) {
        guard let i = askedQuestions.firstIndex(where: { $0.id == id }) else { return }
        askedQuestions[i].practiced = practiced
    }

    func removeAskedQuestion(_ id: String) {
        askedQuestions.removeAll { $0.id == id }
    }
}
