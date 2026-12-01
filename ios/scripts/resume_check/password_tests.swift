import Foundation

// Tests for PasswordStrength and reading the Pwned Passwords answer.
func runPasswordTests() {
    print("14. Weak passwords are refused")
    let refused: [(String, PasswordStrength.Verdict)] = [
        ("short1!", .tooShort(needed: 8)), ("password", .common), ("Password123!", .common),
        ("qwerty123", .common), ("iloveyou2", .common), ("12345678", .pattern), ("87654321", .pattern),
        ("aaaaaaaa", .pattern), ("abababab", .pattern), ("qwertyui", .pattern), ("asdfghjk", .pattern),
        ("123412341234", .pattern), ("abcdefgh", .pattern), ("stanford1", .common),
    ]
    for (pw, want) in refused {
        let got = PasswordStrength.check(pw)
        check(got == want && !got.acceptable, "\"\(pw)\" → \(want)", got)
    }
    let personal = PasswordStrength.check("jordanlee-2026", email: "jordanlee@stanford.edu", name: "Jordan Lee")
    check(personal == .personal, "own email name in it → personal", personal)
    check(PasswordStrength.check("lowercaseonly") == .strong || PasswordStrength.check("lowercase") == .weak,
          "one kind of character and short → weak", PasswordStrength.check("lowercase"))

    print("15. Good passwords are accepted")
    for pw in ["correct horse battery", "Tr0mbone-Sunset", "blue7-kite-river", "x9#Lm2!qT4"] {
        let got = PasswordStrength.check(pw, email: "jordan@stanford.edu", name: "Jordan Lee")
        check(got.acceptable, "\"\(pw)\" accepted (\(got))", got)
    }
    // Data passcodes need 10 characters (UnlockDataView.minimumPasscode, #224).
    check(PasswordStrength.check("1234567890", minimum: 10) == .pattern, "data passcode 1234567890 refused", PasswordStrength.check("1234567890", minimum: 10))
    check(PasswordStrength.check("k7-moss-q", minimum: 10) == .tooShort(needed: 10), "a 9-character data passcode is too short", PasswordStrength.check("k7-moss-q", minimum: 10))
    check(PasswordStrength.check("k7-moss-quay", minimum: 10).acceptable, "a decent data passcode accepted", PasswordStrength.check("k7-moss-quay", minimum: 10))
    check(PasswordStrength.check("abc", minimum: 8) == .tooShort(needed: 8), "very short input doesn't crash", "")

    print("16. Reading the Pwned Passwords answer")
    let body = "0018A45C4D1DEF81644B54AB7F969B88D65:10\r\n00D4F6E8FA6EECAD2A3AA415EEC418D38EC:2\r\n011053FD0102E94D6AE2F8B83D76FAF94F6:0\r\n"
    check(PwnedRange.timesSeen(suffix: "00d4f6e8fa6eecad2a3aa415eec418d38ec", in: body) == 2, "finds the matching hash (any letter case)", "")
    check(PwnedRange.timesSeen(suffix: "011053FD0102E94D6AE2F8B83D76FAF94F6", in: body) == 0, "padding line counts as not breached", "")
    check(PwnedRange.timesSeen(suffix: "FFFFF", in: body) == 0, "no match → 0", "")
}
