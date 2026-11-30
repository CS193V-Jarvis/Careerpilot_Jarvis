import Foundation

// The Writer: drafts a cover letter and rewrites resume lines for one job, from the student's master
// resume (Resume page) and the Job Reader's read of the post (JobReader.swift). AI writes the first
// draft (JobAgents.swift); these rules check it, because a cover letter that claims something the
// student never did is worse than none:
//   - a sentence with a number the student never wrote (and the post doesn't have) is removed
//   - skills from the post that the student's resume doesn't show are listed under "Check before sending"
//   - links and emails are removed; placeholders stay in [brackets]
//   - a rewritten resume line keeps the original's numbers and can't add skills the student doesn't have
// The student's name is never sent: the AI writes "[Your name]" and the phone fills it in.

struct CoverLetterDraft: Codable, Equatable {
    var text: String
    var made: Date
    /// "Template", "Claude" or "Apple Intelligence".
    var source: String
    /// Things to check before sending.
    var checks: [String]

    init(text: String, made: Date, source: String, checks: [String]) {
        self.text = text; self.made = made; self.source = source; self.checks = checks
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        text = (try? c.decodeIfPresent(String.self, forKey: .text)) ?? ""
        made = (try? c.decodeIfPresent(Date.self, forKey: .made)) ?? .distantPast
        source = (try? c.decodeIfPresent(String.self, forKey: .source)) ?? "Template"
        checks = (try? c.decodeIfPresent([String].self, forKey: .checks)) ?? []
    }
}

/// A suggested rewrite of one master resume line for this job.
struct LineRewrite: Equatable, Identifiable {
    var id: String { lineID }
    let lineID: String
    let original: String
    let text: String
    /// The post's words it now uses.
    let uses: [String]
}

enum Writer {
    static let maxLetterWords = 380
    static let maxLetter = 3000

    /// Sentences, keeping their end marks. A dot inside a number ("3.5") or a word ("Node.js") doesn't split.
    static func sentences(_ text: String) -> [String] {
        var out: [String] = [], current = ""
        let chars = Array(text)
        for (i, c) in chars.enumerated() {
            current.append(c)
            let next: Character? = i + 1 < chars.count ? chars[i + 1] : nil
            if ".!?".contains(c), next == nil || next!.isWhitespace {
                out.append(current); current = ""
            } else if c.isNewline {
                out.append(current); current = ""
            }
        }
        if !current.isEmpty { out.append(current) }
        return out
    }

    /// Checks a cover letter. Returns the letter to show and the list of things to check.
    static func check(letter raw: String, studentText: String, post: String, read: JobRead?, name: String,
                      contactName: String? = nil) -> (text: String, checks: [String]) {
        var checks: [String] = []
        var kept: [String] = []
        let allowedNumbers = studentText + "\n" + post
        for sentence in sentences(DebriefRules.visible(raw)) {
            // Links and emails go; the rest of the sentence stays.
            var words = sentence.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
            if words.contains(where: { AssistantActions.isLinkLike(Substring($0)) }) {
                words = words.filter { !AssistantActions.isLinkLike(Substring($0)) }
                checks.append("A link or email was removed. Add your own if you want one.")
            }
            let s = words.joined(separator: " ")
            if !DebriefRules.numbersAreFrom(s, in: allowedNumbers) {
                checks.append("Removed a sentence with a number you didn’t write: “\(s.trimmingCharacters(in: .whitespacesAndNewlines).prefix(90))”")
                continue
            }
            kept.append(s)
        }
        var text = kept.joined().trimmingCharacters(in: .whitespacesAndNewlines)
        // The name is filled in on the phone; the AI only ever saw "[Your name]".
        let first = name.trimmingCharacters(in: .whitespaces)
        if !first.isEmpty { text = text.replacingOccurrences(of: "[Your name]", with: first) }
        // A coffee chat's person: their first name goes back in on the phone (one person only; else it's
        // left for the student to fill in).
        if let contactName, !contactName.isEmpty { text = text.replacingOccurrences(of: "[their name]", with: contactName) }
        if text.split(whereSeparator: \.isWhitespace).count > maxLetterWords {
            checks.append("It’s long: most cover letters are under 300 words.")
        }
        // Skills from the post the letter mentions but the resume doesn't show.
        if let read {
            let mine = studentText
            var flagged = Set<String>()
            for k in read.keywords where Tailoring.has(k, in: text) && !Tailoring.has(k, in: mine) && flagged.insert(k.lowercased()).inserted {
                checks.append("You mention \(k), but your resume doesn’t. Keep it only if it’s true.")
            }
        }
        if text.contains("[") { checks.append("Fill in the [brackets].") }
        var seen = Set<String>()
        return (String(text.prefix(maxLetter)), checks.filter { seen.insert($0).inserted })
    }

    /// Checks a rewrite of one resume line: same numbers as the original (none added or dropped),
    /// no links, 4–40 words, and any skill it adds from the post must be one the student has.
    static func checkRewrite(original: String, rewrite raw: String, studentText: String, read: JobRead?) -> String? {
        let text = AssistantActions.clean(raw)
        let rawWords = DebriefRules.visible(raw).split(whereSeparator: \.isWhitespace)
        guard rawWords.allSatisfy({ !AssistantActions.isLinkLike($0) }),
              (4...40).contains(text.split(whereSeparator: \.isWhitespace).count), text.count <= 220,
              Set(DebriefRules.numbers(in: text)) == Set(DebriefRules.numbers(in: original)),
              DebriefRules.key(text) != DebriefRules.key(original) else { return nil }
        if let read {
            for k in read.keywords where Tailoring.has(k, in: text) && !Tailoring.has(k, in: original) && !Tailoring.has(k, in: studentText) {
                return nil
            }
        }
        return text
    }

    /// The template letter (no AI), using what the Job Reader found and the student's best matching line.
    static func template(company: String, role: String, read: JobRead?, bestLine: String?, strengths: [String], name: String,
                         chat: ChatInsight? = nil) -> String {
        let fit = strengths.prefix(2).joined(separator: " and ")
        let line = bestLine.map { l -> String in
            let t = l.trimmingCharacters(in: .whitespacesAndNewlines)
            return "One example: \(t.prefix(1).lowercased() + t.dropFirst())\(t.hasSuffix(".") ? "" : ".")"
        } ?? "[Two lines on something you did that fits this role, with a number if you have one.]"
        let lower = { (s: String) -> String in
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            return (t.prefix(1).lowercased() + t.dropFirst()).trimmingCharacters(in: CharacterSet(charactersIn: "."))
        }
        // A coffee chat is the most specific reason there is.
        let heard = chat.flatMap { c in c.points.first.map { "Talking with \(c.firstName)\(c.role.isEmpty ? "" : ", a \(c.role) on your team,") made me even more excited: \(lower($0))." } }
        let what = heard ?? read?.responsibilities.first.map { "I’m excited about the chance to \(lower($0))." }
            ?? "[One line on why this company: a product you use, or a recent launch.]"
        return """
            Dear \(company) team,

            I’m applying for the \(role) role.\(fit.isEmpty ? "" : " I bring \(fit), which your post asks for.") \(line)

            \(what)

            Thank you for considering me.

            Best,
            \(name.isEmpty ? "[Your name]" : name)
            """
    }
}

extension CareerStore {
    /// The master resume lines that fit this job best (by the post's keywords), for the Writer.
    func bestLines(for applicationID: String, limit: Int = 6) -> [ResumeBullet] {
        guard let read = jobRead(for: applicationID) else { return Array(bullets.prefix(limit)) }
        let ranked = Tailoring.rank(bullets, by: read.keywords + read.mustHave).filter { !$0.hits.isEmpty }.map(\.line)
        let rest = bullets.filter { b in !ranked.contains { $0.id == b.id } }
        return Array((ranked + rest).prefix(limit))
    }

    /// A cover letter for a job: a saved draft, or the template.
    func coverLetter(for applicationID: String) -> CoverLetterDraft? {
        guard let app = application(applicationID) else { return nil }
        if let saved = coverLetters[applicationID], !saved.text.isEmpty { return saved }
        if isDemoAccount { return CoverLetterDraft(text: coverLetterDraft(for: app), made: Demo.today, source: "Template", checks: []) }
        let read = jobRead(for: applicationID)
        let strengths = read.map { split($0.keywords).have } ?? []
        let chat = chatInsights(for: applicationID).first
        let text = Writer.template(company: app.company, role: app.role, read: read, bestLine: bestLines(for: applicationID).first?.text,
                                   strengths: strengths, name: name, chat: chat)
        let checked = Writer.check(letter: text, studentText: studentText + "\n" + (chat?.points.joined(separator: "\n") ?? ""),
                                   post: app.jobText ?? "", read: read, name: name)
        return CoverLetterDraft(text: checked.text, made: Demo.today, source: "Template", checks: checked.checks)
    }
}
