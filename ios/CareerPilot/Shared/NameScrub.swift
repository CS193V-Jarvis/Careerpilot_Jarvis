import Foundation

// Takes the student's name out of everything sent to the cloud AI (#260). Before, only the
// "Name:" line of the assistant's summary was rewritten (CloudAI.minimized), so a name typed in a
// resume line, a story, an answer or a chat message still went to the server.
//
// CloudAI runs every request through `scrubJSON` just before it leaves the phone: each piece of
// text in it (never the field names) has the full name and each part of it replaced with
// "the student". Matching is case-sensitive, so a name that's also a word ("Will", "Grace",
// "Hope") only matches with its capital letter and "I will" stays as it is. Plain Foundation, so
// `npm run app:check` tests it.

enum NameScrub {
    static let mark = "the student"

    /// The full name and each part of it (two letters or more), longest first, so "Maya Patel" goes
    /// before "Maya".
    static func parts(of names: [String]) -> [String] {
        let all = names.flatMap { name -> [String] in
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            return [trimmed] + trimmed.split(whereSeparator: \.isWhitespace).map(String.init)
        }
        return Array(Set(all.filter { $0.count >= 2 })).sorted { $0.count > $1.count }
    }

    /// The text with every whole-word match of the names replaced with "the student".
    static func scrub(_ text: String, names: [String]) -> String {
        var t = text
        for part in parts(of: names) {
            let pattern = "(?<![\\p{L}\\p{N}])" + NSRegularExpression.escapedPattern(for: part) + "(?![\\p{L}\\p{N}])"
            t = t.replacingOccurrences(of: pattern, with: mark, options: .regularExpression)
        }
        // "Maya Patel" written as two separate matches becomes one.
        while t.contains("\(mark) \(mark)") { t = t.replacingOccurrences(of: "\(mark) \(mark)", with: mark) }
        return t
    }

    /// A request body (JSON) with the names taken out of every string value. Field names aren't
    /// touched. If it isn't JSON (it always is), it's sent unchanged.
    static func scrubJSON(_ data: Data, names: [String]) -> Data {
        guard !parts(of: names).isEmpty,
              let object = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]),
              let out = try? JSONSerialization.data(withJSONObject: scrubValue(object, names: names),
                                                    options: [.fragmentsAllowed]) else { return data }
        return out
    }

    private static func scrubValue(_ value: Any, names: [String]) -> Any {
        switch value {
        case let s as String: return scrub(s, names: names)
        case let list as [Any]: return list.map { scrubValue($0, names: names) }
        case let dict as [String: Any]: return dict.mapValues { scrubValue($0, names: names) }
        default: return value
        }
    }
}
