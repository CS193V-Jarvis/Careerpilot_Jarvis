import CryptoKit
import Foundation

// Has this password appeared in a data breach? Asks the Pwned Passwords API (haveibeenpwned.com)
// with k-anonymity: only the first 5 characters of the password's SHA-1 hash are sent, the answer
// is every breached hash starting with those 5, and the phone looks for a match itself. The
// password (and its full hash) never leave the phone. "Add-Padding" hides how many matches came back.

enum PwnedPasswords {
    /// How many breaches it was seen in (0 = none found). Nil if the list couldn't be reached, in
    /// which case sign-up goes ahead on the strength check alone.
    static func timesSeen(_ password: String) async -> Int? {
        let hash = Insecure.SHA1.hash(data: Data(password.utf8)).map { String(format: "%02X", $0) }.joined()
        let prefix = String(hash.prefix(5)), suffix = String(hash.dropFirst(5))
        guard let url = URL(string: "https://api.pwnedpasswords.com/range/\(prefix)") else { return nil }
        var request = URLRequest(url: url)
        request.setValue("true", forHTTPHeaderField: "Add-Padding")
        request.timeoutInterval = 6
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let body = String(data: data, encoding: .utf8) else { return nil }
        return PwnedRange.timesSeen(suffix: suffix, in: body)
    }

    /// The message to show, or nil if it's fine (or the list couldn't be checked).
    static func problem(_ password: String) async -> String? {
        guard let seen = await timesSeen(password), seen > 0 else { return nil }
        let times = NumberFormatter.localizedString(from: NSNumber(value: seen), number: .decimal)
        return "That password has appeared in data breaches \(times) \(seen == 1 ? "time" : "times"), so attackers already have it. Choose a different one."
    }
}
