import Foundation

// Safety (product spec): any crisis signal gets a fixed response with crisis resources, instead of
// an AI answer. Checked on the phone before a message reaches Apple Intelligence, so it works
// offline and on every iPhone. Same words and reply as the website (CRISIS_RE and CRISIS_REPLY in
// jarvis-prototype.html, tested in tests/chat.spec.js).

enum CrisisSafety {
    private static let pattern = #"\b(suicid\w*|kill(ing)? myself|end(ing)? my life|end(ing)? it all|want(ed)? to die|wish i (was|were) dead|better off dead|no reason to live|self[- ]?harm\w*|hurt(ing)? myself|cut(ting)? myself|can'?t go on|don'?t want to (live|be here|exist))\b"#

    /// True when a message mentions suicide or self-harm. Everyday phrases like
    /// "this interview is killing me" don't match.
    static func isCrisis(_ text: String) -> Bool {
        // Curly apostrophes (the iPhone keyboard's default) count as straight ones.
        let normalized = text.replacingOccurrences(of: "’", with: "'")
        return normalized.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    static let reply = "I’m really glad you told me. I’m an app, so I can’t give you the support you deserve right now, but trained people can, any time. In the US, call or text 988, or text HOME to 741741. If you’re in immediate danger, call 911."
}
