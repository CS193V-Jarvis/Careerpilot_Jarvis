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

    /// Curly apostrophes (the iPhone keyboard's default) count as straight ones, and spaced-out
    /// letters ("s u i c i d e", used to get past filters) are joined back into a word.
    static func normalize(_ text: String) -> String {
        var t = text.replacingOccurrences(of: "’", with: "'").replacingOccurrences(of: "‘", with: "'")
        let spaced = try! NSRegularExpression(pattern: #"\b(?:[A-Za-z] ){3,}[A-Za-z]\b"#)
        for match in spaced.matches(in: t, range: NSRange(t.startIndex..., in: t)).reversed() {
            guard let range = Range(match.range, in: t) else { continue }
            t.replaceSubrange(range, with: t[range].replacingOccurrences(of: " ", with: ""))
        }
        return t
    }

    static let reply = "I’m really glad you told me. I’m an app, so I can’t give you the support you deserve right now, but trained people can, any time. In the US, call or text 988, or text HOME to 741741. If you’re in immediate danger, call 911."
}
