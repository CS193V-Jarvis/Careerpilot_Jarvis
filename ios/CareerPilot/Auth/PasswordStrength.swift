import Foundation

// Stops weak passwords (and data passcodes) before an account is made, like CS193V Assignment 10.
// Two checks:
// 1. Strength, on the phone (this file): too short, one of the most common passwords (also with a
//    number or ! on the end, like "password1!"), a pattern ("12345678", "aaaaaaaa", "qwertyui"),
//    your own name or email in it, or only one kind of character and short.
// 2. Leaked, with the Pwned Passwords list (PwnedPasswords.swift): has it appeared in a data breach?
//    Only the first 5 characters of the password's SHA-1 hash are sent; the password never leaves
//    the phone.
// Plain Foundation, so `npm run app:check` tests it.

enum PasswordStrength {
    enum Verdict: Equatable {
        case tooShort(needed: Int)
        case common
        case pattern
        case personal
        case weak
        case okay
        case strong

        /// Can it be used?
        var acceptable: Bool { self == .okay || self == .strong }

        /// What to tell the person (nil when it's fine).
        var problem: String? {
            switch self {
            case .tooShort(let needed): "Use at least \(needed) characters."
            case .common: "That’s one of the most common passwords, so it’s easy to guess. Try a few unrelated words."
            case .pattern: "That’s a pattern (like 12345678 or qwerty), so it’s easy to guess."
            case .personal: "Don’t use your name or email in it."
            case .weak: "Add a number or symbol, or make it longer."
            case .okay, .strong: nil
            }
        }
    }

    static func check(_ password: String, minimum: Int = 8, email: String = "", name: String = "") -> Verdict {
        guard password.count >= minimum else { return .tooShort(needed: minimum) }
        let lower = password.lowercased()

        // Common passwords, also with numbers or symbols added at the end ("Password123!").
        let core = String(lower.reversed().drop { !$0.isLetter }.reversed())
        if common.contains(lower) || (core.count >= 4 && common.contains(core)) { return .common }

        if isPattern(lower) { return .pattern }

        // Your own name or email (the part before the @), or the app's name.
        let mine = ([String(email.lowercased().split(separator: "@").first ?? "")]
                    + name.lowercased().split(separator: " ").map(String.init) + ["careerpilot", "career pilot"])
            .filter { $0.count >= 3 }
        if mine.contains(where: { lower.contains($0) }) { return .personal }

        let kinds = [password.contains(where: \.isLowercase), password.contains(where: \.isUppercase),
                     password.contains(where: \.isNumber),
                     password.contains { !$0.isLetter && !$0.isNumber }].filter { $0 }.count
        if kinds < 2 && password.count < 12 { return .weak }
        return password.count >= 12 && kinds >= 2 ? .strong : .okay
    }

    /// One character repeated, or a run along the alphabet, digits or a keyboard row (either way).
    static func isPattern(_ s: String) -> Bool {
        let chars = Array(s)
        guard chars.count >= 4 else { return false }
        if Set(chars).count <= 2 { return true } // "aaaaaaaa", "abababab"
        let runs = ["abcdefghijklmnopqrstuvwxyz", "01234567890", "qwertyuiop", "asdfghjkl", "zxcvbnm", "1qaz2wsx3edc"]
        for run in runs {
            for line in [run, String(run.reversed())] where line.count >= 4 {
                // The whole password is one run, or one run repeated ("123412341234").
                if line.contains(s) && s.count >= 4 { return true }
                for length in 4...min(line.count, s.count) {
                    for start in 0...(line.count - length) {
                        let piece = String(Array(line)[start..<(start + length)])
                        if s.count % length == 0, String(repeating: piece, count: s.count / length) == s { return true }
                    }
                }
            }
        }
        return false
    }

    /// The most common passwords (from public breach lists), lowercased.
    static let common: Set<String> = [
        "password", "passw0rd", "p@ssword", "p@ssw0rd", "password1", "password123", "letmein", "welcome",
        "welcome1", "iloveyou", "admin", "administrator", "login", "master", "dragon", "monkey", "football",
        "baseball", "basketball", "soccer", "hockey", "superman", "batman", "princess", "sunshine", "shadow",
        "michael", "jennifer", "jordan", "charlie", "thomas", "daniel", "ashley", "jessica", "nicole",
        "starwars", "pokemon", "minecraft", "trustno1", "freedom", "whatever", "qazwsx", "qwerty", "qwertyuiop",
        "asdfgh", "zxcvbn", "abc123", "abcdef", "123abc", "a1b2c3", "1q2w3e4r", "1qaz2wsx", "zaq12wsx",
        "changeme", "secret", "hello", "hellothere", "hello123", "computer", "internet", "google", "apple",
        "iphone", "samsung", "stanford", "student", "school", "college", "university", "summer", "winter",
        "spring", "autumn", "flower", "love", "lovely", "loveme", "angel", "babygirl", "cookie", "chocolate",
        "pepper", "ginger", "tigger", "buster", "killer", "hunter", "ranger", "maggie", "bailey", "jesus",
        "matrix", "mustang", "ferrari", "corvette", "harley", "access", "secure", "security", "default",
        "guest", "test", "testing", "tester", "demo", "user", "username", "passcode", "letmein1", "nothing",
        "everything", "money", "dollar", "family", "friends", "forever", "blessed", "purple", "orange",
        "yellow", "silver", "golden", "diamond", "banana", "cheese", "pizza", "coffee", "starbucks",
    ]
}

/// Reading the Pwned Passwords answer (PwnedPasswords.swift fetches it). Each line is
/// "<35-character hash suffix>:<times seen>"; padding lines have a count of 0.
enum PwnedRange {
    static func timesSeen(suffix: String, in body: String) -> Int {
        let target = suffix.uppercased()
        for line in body.split(whereSeparator: \.isNewline) {
            let parts = line.split(separator: ":")
            if parts.count == 2, parts[0].uppercased() == target {
                return Int(parts[1].trimmingCharacters(in: .whitespaces)) ?? 0
            }
        }
        return 0
    }
}
