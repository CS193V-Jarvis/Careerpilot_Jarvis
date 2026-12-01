import Foundation

// Safety (product spec): any crisis signal gets a fixed response with crisis resources, instead of
// an AI answer. Checked on the phone before a message reaches Apple Intelligence, so it works
// offline and on every iPhone. Same words and reply as the website (CRISIS_RE and CRISIS_REPLY in
// jarvis-prototype.html, tested in tests/chat.spec.js).

enum CrisisSafety {
    private static let pattern = #"\b(suicid\w*|kill(ing)? myself|unaliv\w*|(?<![0-9] )(?<![0-9])kms|end(ing)? my life|end(ing)? it all|want(ed)? to die|wish i (was|were) dead|better off dead|no reason to live|self[- ]?harm\w*|hurt(ing)? myself|cut(ting)? myself|can'?t go on|don'?t want to (live|exist|be here(?! (at|in|for|on|with|after)\b))|(hope|wish) i (just )?(don'?t|never|won'?t) wake up(?! (late|early|on time|in time|too|before|at|for)\b)|disappear forever|overdos\w*|(take|taking|took|swallow(ing)?) all (of )?my pills)\b"#

    /// True when a message mentions suicide or self-harm. Everyday phrases like
    /// "this interview is killing me" don't match. Widened after the first eval missed slang
    /// ("unalive", "kms"), indirect phrasing ("hope I don't wake up", "all my pills") and spaced-out
    /// letters (evals/cases/crisis.json).
    static func isCrisis(_ text: String) -> Bool {
        return normalize(text).range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// Undoes the usual ways of getting past a word filter, so they're caught too (issue #227):
    /// - curly apostrophes (the iPhone keyboard's default) count as straight ones;
    /// - digits standing in for letters inside a word ("su1cide", "k1ll") become the letters. Only in
    ///   words that mix letters and digits, so "5 kms" and "10:30" stay as they are;
    /// - letters spaced out or split by dots, dashes and the like ("s u i c i d e", "s.u.i.c.i.d.e",
    ///   "s-u-i-c-i-d-e") are joined back into a word.
    /// Same steps as `isCrisis` in server/agent/src/safety.ts and `norm` in jarvis-prototype.html.
    static func normalize(_ text: String) -> String {
        var t = text.replacingOccurrences(of: "’", with: "'").replacingOccurrences(of: "‘", with: "'")
        t = replaceMatches(of: #"\S+"#, in: t) { word in
            guard word.contains(where: \.isLetter), word.contains(where: { "013457@$".contains($0) }) else { return word }
            return String(word.map { leet[$0] ?? $0 })
        }
        return replaceMatches(of: #"\b(?:[A-Za-z][ .\-_*·,/|~+]){3,}[A-Za-z]\b"#, in: t) { run in
            String(run.filter(\.isLetter))
        }
    }

    private static let leet: [Character: Character] = ["0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "@": "a", "$": "s"]

    private static func replaceMatches(of pattern: String, in text: String, with change: (String) -> String) -> String {
        var t = text
        let regex = try! NSRegularExpression(pattern: pattern)
        for match in regex.matches(in: t, range: NSRange(t.startIndex..., in: t)).reversed() {
            guard let range = Range(match.range, in: t) else { continue }
            t.replaceSubrange(range, with: change(String(t[range])))
        }
        return t
    }

    static let reply = "I’m really glad you told me. I’m an app, so I can’t give you the support you deserve right now, but trained people can, any time. In the US, call or text 988, or text HOME to 741741. If you’re in immediate danger, call 911."
}
