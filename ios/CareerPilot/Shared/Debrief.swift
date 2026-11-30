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

    init(text: String, company: String, applicationID: String, date: Date, practiced: Bool = false) {
        self.text = text; self.company = company; self.applicationID = applicationID; self.date = date; self.practiced = practiced
    }

    /// A missing "practiced" or id (older copies) uses the default, so loading never fails.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? UUID().uuidString
        text = try c.decode(String.self, forKey: .text)
        company = (try? c.decodeIfPresent(String.self, forKey: .company)) ?? ""
        applicationID = (try? c.decodeIfPresent(String.self, forKey: .applicationID)) ?? ""
        date = (try? c.decodeIfPresent(Date.self, forKey: .date)) ?? .distantPast
        practiced = (try? c.decodeIfPresent(Bool.self, forKey: .practiced)) ?? false
    }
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

    /// Speech-to-text and pasted text can carry invisible characters (zero-width spaces, direction marks)
    /// that split words and numbers. They're removed before any rule reads the text.
    static func visible(_ text: String) -> String {
        String(String.UnicodeScalarView(text.unicodeScalars.filter { $0.properties.generalCategory != .format && $0.value != 0 }))
    }

    /// Splits text into sentences at ".", "!" or "?" followed by a space or the end, and at line breaks.
    /// A dot inside a word ("Node.js", "3.5", "e.g.", "U.S.") doesn't end a sentence. Each sentence keeps
    /// whether it ended with "?".
    static func sentences(_ text: String) -> [(text: String, asked: Bool)] {
        var out: [(String, Bool)] = []
        var current = ""
        let chars = Array(visible(text))
        func flush(_ asked: Bool) {
            let t = current.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { out.append((t, asked)) }
            current = ""
        }
        for (i, c) in chars.enumerated() {
            if c.isNewline { flush(false); continue }
            let next: Character? = i + 1 < chars.count ? chars[i + 1] : nil
            let atBreak = next == nil || next!.isWhitespace
            if c == "?" { flush(true); continue }
            if (c == "." || c == "!") && atBreak {
                // "e.g." / "U.S.": the word before has another dot in it, or it's one letter.
                let word = current.split(separator: " ").last.map(String.init) ?? ""
                if c == ".", word.contains(".") || (word.count == 1 && word.first?.isLetter == true) {
                    current.append(c); continue
                }
                flush(false); continue
            }
            current.append(c)
        }
        flush(false)
        return out
    }

    /// Sentences that are questions: ending in "?", or after "they asked (me)" / "asked me".
    static func questions(in text: String) -> [String] {
        var found: [String] = []
        let leads = ["they asked me ", "she asked me ", "he asked me ", "they asked ", "she asked ", "he asked ",
                     "asked me ", "the question was ", "first question was ", "next question was "]
        for (raw, asked) in sentences(text) {
            var s = raw
            var isQuestion = asked
            // Search the sentence itself, ignoring case, so its own indexes are used (lowercasing can
            // change a string's length: "İ" becomes two characters).
            if let r = leads.lazy.compactMap({ s.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) }).first {
                s = String(s[r.upperBound...]).trimmingCharacters(in: .whitespaces)
                isQuestion = true
            }
            if !asked {
                for filler in ["to ", "about ", "if ", "whether "] where s.range(of: filler, options: [.caseInsensitive, .anchored]) != nil {
                    s = String(s.dropFirst(filler.count))
                    break
                }
            }
            guard isQuestion, s.split(separator: " ").count >= 3 else { continue }
            let cleaned = s.prefix(1).uppercased() + s.dropFirst()
            let line = String(cleaned.prefix(199)) + "?"
            // Compare what's stored, so two long questions that only differ after 200 characters are one.
            if !found.contains(where: { sameQuestion($0, line) }) { found.append(line) }
            if found.count == maxQuestions { break }
        }
        return found
    }

    /// Same words, ignoring case and punctuation.
    static func sameQuestion(_ a: String, _ b: String) -> Bool { key(a) == key(b) }

    static func key(_ s: String) -> String {
        visible(s).lowercased().filter { $0.isLetter || $0.isNumber || $0 == " " }
            .split(separator: " ").joined(separator: " ")
    }

    /// The numbers in a piece of text, like ["45", "8000", "22.5"] for "$45/hr, $8,000 or $22.50".
    /// A comma between digits is a thousands separator ("8,000" = "8000"); a dot between digits is a
    /// decimal point, so "3.5" and "35" are different numbers. Trailing zeros after a point don't count
    /// ("22.50" = "22.5", "45.00" = "45"). Only 0–9 count as digits. Invisible characters are removed
    /// first, so "4\u{200B}5" is 45.
    static func numbers(in text: String) -> [String] {
        var out: [String] = []
        let chars = Array(visible(text))
        var i = 0
        func isDigit(_ c: Character) -> Bool { c.isASCII && c.isWholeNumber }
        while i < chars.count {
            guard isDigit(chars[i]) else { i += 1; continue }
            var whole = "", fraction = ""
            while i < chars.count {
                if isDigit(chars[i]) { whole.append(chars[i]); i += 1 }
                // A thousands comma has exactly 3 digits after it ("8,000"); "45,50" is two numbers.
                else if chars[i] == ",", i + 3 < chars.count, isDigit(chars[i + 1]), isDigit(chars[i + 2]), isDigit(chars[i + 3]),
                        !(i + 4 < chars.count && isDigit(chars[i + 4])) { i += 1 }
                else { break }
            }
            if i + 1 < chars.count, chars[i] == ".", isDigit(chars[i + 1]) {
                i += 1
                while i < chars.count, isDigit(chars[i]) { fraction.append(chars[i]); i += 1 }
            }
            let w = String(whole.drop { $0 == "0" })
            let f = String(fraction.reversed().drop { $0 == "0" }.reversed())
            out.append((w.isEmpty ? "0" : w) + (f.isEmpty ? "" : "." + f))
        }
        return out
    }

    /// True when every number in `line` is also in `source` (so the AI can't make one up).
    static func numbersAreFrom(_ line: String, in source: String) -> Bool {
        let have = Set(numbers(in: source))
        return numbers(in: line).allSatisfy { have.contains($0) }
    }

    private static let payUnits: [String: String] = ["hour": "an hour", "hr": "an hour", "hourly": "an hour", "month": "a month",
                                                      "mo": "a month", "monthly": "a month", "year": "a year", "yr": "a year",
                                                      "annually": "a year", "week": "a week", "weekly": "a week"]
    private static let notPay = ["bonus", "signing", "sign-on", "relocation", "stipend", "friend", "friends", "roommate",
                                 "last", "previous", "other", "fee", "rent", "cost", "costs"]

    /// Pay as said: "$45 an hour", "$8,000/month", "$22.50 an hour", "50 dollars an hour", "$120k".
    /// When several amounts are said, it prefers one with a unit (an hour, a month…), not a bonus or someone
    /// else's pay, and the last one said (people correct themselves). Nil if none.
    static func pay(in text: String) -> String? {
        let words = visible(text).split(whereSeparator: \.isWhitespace).map(String.init)
        func digit(_ c: Character?) -> Bool { c.map { $0.isASCII && $0.isWholeNumber } ?? false }
        func bare(_ w: String) -> String { w.lowercased().trimmingCharacters(in: .punctuationCharacters) }
        var best: (score: Int, index: Int, text: String)?
        for (i, w) in words.enumerated() {
            let isDollar = w.hasPrefix("$") && digit(w.dropFirst().first)
            let isNumberThenDollars = digit(w.first) && i + 1 < words.count && bare(words[i + 1]).hasPrefix("dollar")
            guard isDollar || isNumberThenDollars else { continue }
            // The amount itself: digits, commas, one decimal point, and a "k".
            var amount = ""
            var sawUnitInWord: String?
            let body = isDollar ? String(w.dropFirst()) : w
            for (j, c) in body.enumerated() {
                if digit(c) || c == "," { amount.append(c); continue }
                if c == ".", let n = body.dropFirst(j + 1).first, digit(n) { amount.append(c); continue }
                if (c == "k" || c == "K"), amount.last.map(digit) == true { amount.append("k"); continue }
                // "$45/hr", "$8,000/month"
                if c == "/" { sawUnitInWord = payUnits[bare(String(body.dropFirst(j + 1)))] }
                break
            }
            while amount.last == "," { amount.removeLast() }
            guard !amount.isEmpty else { continue }
            var unit = sawUnitInWord
            let after = isNumberThenDollars ? i + 2 : i + 1
            for k in after..<min(words.count, after + 3) where unit == nil {
                let b = bare(words[k])
                if let u = payUnits[b.hasSuffix("s") ? String(b.dropLast()) : b] { unit = u }
                if [".", "!", "?", ";"].contains(where: { words[k].hasSuffix($0) }) || ["but", "and", "or", "plus"].contains(b) { break }
            }
            // The words just before, back to the start of this phrase ("a $5,000 signing bonus and $40 an
            // hour": "bonus" belongs to the $5,000, not the $40).
            var before: [String] = []
            var k = i - 1
            while k >= 0, before.count < 4 {
                let b = bare(words[k])
                if ["and", "but", "or", "plus", "while"].contains(b) || [".", "!", "?", ";", ","].contains(where: { words[k].hasSuffix($0) }) { break }
                before.insert(b, at: 0)
                k -= 1
            }
            let after3 = words[min(words.count, i + 1)..<min(words.count, i + 3)].map(bare)
            var score = (unit != nil ? 2 : 0) + (amount.hasSuffix("k") ? 1 : 0)
            if before.contains(where: notPay.contains) || after3.contains(where: notPay.contains) { score -= 3 }
            if before.contains(where: ["offer", "offered", "pays", "pay", "salary", "rate", "is"].contains) { score += 1 }
            let shown = (isDollar ? "$" : "") + amount + (isNumberThenDollars ? " dollars" : "") + (unit.map { " \($0)" } ?? "")
            if best == nil || score >= best!.score { best = (score, i, String(shown.prefix(60))) }
        }
        guard let best, best.score >= 0 else { return nil }
        return best.text
    }

    /// Days to decide: "decide in two weeks", "get back within 10 days". The number has to come soon after
    /// a decision word, so "in office 4 days a week" isn't counted. Nil if none.
    static func decideInDays(in text: String) -> Int? {
        let tokens = visible(text).lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
        let words = ["one": 1, "a": 1, "an": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7,
                     "eight": 8, "ten": 10, "fourteen": 14]
        let triggers: Set<String> = ["decide", "decision", "deadline", "respond", "answer", "reply", "back", "know", "accept"]
        for (i, t) in tokens.enumerated() where i + 1 < tokens.count {
            guard let n = Int(t) ?? words[t] else { continue }
            let window = tokens[max(0, i - 6)..<i]
            guard window.contains(where: triggers.contains) else { continue }
            let unit = tokens[i + 1]
            if ["day", "days"].contains(unit), (1...60).contains(n) { return n }
            if ["week", "weeks"].contains(unit), (1...8).contains(n) { return n * 7 }
        }
        return nil
    }

    /// Fits `block` after `existing` within `limit` characters. Your own words are shortened (and say so)
    /// rather than refusing to save; notes already there are never cut.
    static func fit(_ existing: String, _ block: String, limit: Int = 2000) -> String? {
        let sep = existing.isEmpty ? "" : "\n\n"
        let room = limit - existing.count - sep.count
        guard room >= 40 else { return nil }
        let marker = " …(shortened to fit)"
        let body = block.count <= room ? block : String(block.prefix(room - marker.count)) + marker
        return existing + sep + body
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
        let name = interviewer.trimmingCharacters(in: .whitespacesAndNewlines)
        let hi = name.isEmpty ? "Hi [name]," : "Hi \(name),"
        // Keep the point's own capitals ("AWS Lambda"), only lowering a plain first word ("The roadmap").
        let talked = point.map { p -> String in
            var t = p.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: ".")))
            if let first = t.first, first.isUppercase, t.dropFirst().first?.isLowercase == true {
                t = first.lowercased() + t.dropFirst()
            }
            return t.isEmpty ? "I especially enjoyed talking about [something from the conversation]."
                             : "I especially enjoyed talking about \(t)."
        } ?? "I especially enjoyed talking about [something from the conversation]."
        let r = round.trimmingCharacters(in: .whitespacesAndNewlines)
        let what = r.isEmpty ? "conversation" : (r.first?.isUppercase == true && r.dropFirst().first?.isLowercase == true
                                                 ? r.prefix(1).lowercased() + r.dropFirst() : r)
        let roleText = role.trimmingCharacters(in: .whitespacesAndNewlines)
        let companyText = company.trimmingCharacters(in: .whitespacesAndNewlines)
        let about = roleText.isEmpty ? (companyText.isEmpty ? "the role" : "the role at \(companyText)")
                                     : (companyText.isEmpty ? "the \(roleText) role" : "the \(roleText) role at \(companyText)")
        return """
            \(hi)

            Thank you for taking the time to talk with me today about \(about). \(talked)

            The \(what) made me even more excited about the team. Please let me know if I can share anything else.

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
