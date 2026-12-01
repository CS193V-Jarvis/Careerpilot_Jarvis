import Foundation

// Gets a job post's text from its web page, for the Job Reader and cover letters. Runs on the phone.
// The page is someone else's website, so its text is treated only as data: it's matched against
// keyword lists here, and if it's sent to the cloud AI, the server fences it as untrusted.

enum PostingText {
    struct Failure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    /// The most bytes downloaded from one page.
    static let maxBytes = 2_000_000

    static func fetch(_ url: URL) async throws -> String {
        guard url.scheme == "https" else { throw Failure(message: "Only secure (https) job pages can be read.") }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        let (data, response) = try await URLSession.shared.data(for: request)
        let http = response as? HTTPURLResponse
        guard let http, (200..<300).contains(http.statusCode) else {
            throw Failure(message: "The job page didn’t open (\(http?.statusCode ?? 0)). Paste the post instead.")
        }
        let type = http.value(forHTTPHeaderField: "Content-Type")?.lowercased() ?? ""
        guard type.contains("html") || type.contains("text") else {
            throw Failure(message: "That link isn’t a web page. Paste the post instead.")
        }
        guard data.count <= maxBytes else { throw Failure(message: "That page is too big to read. Paste the post instead.") }
        let html = String(decoding: data, as: UTF8.self)
        let text = plainText(fromHTML: html)
        guard text.count >= 200 else {
            throw Failure(message: "Couldn’t find the job description on that page (some job sites load it later). Paste it instead.")
        }
        return String(text.prefix(Tailoring.maxJobText))
    }

    /// The readable text of an HTML page: no scripts, styles or tags, common entities decoded,
    /// one paragraph per block.
    static func plainText(fromHTML html: String) -> String {
        var s = html
        for tag in ["script", "style", "noscript", "svg", "head", "nav", "footer"] {
            s = s.replacingOccurrences(of: "<\(tag)\\b[^>]*>[\\s\\S]*?</\(tag)>", with: " ",
                                       options: [.regularExpression, .caseInsensitive])
        }
        s = s.replacingOccurrences(of: "<!--[\\s\\S]*?-->", with: " ", options: .regularExpression)
        s = s.replacingOccurrences(of: "<(br|/p|/div|/li|/h[1-6]|/tr)\\b[^>]*>", with: "\n",
                                   options: [.regularExpression, .caseInsensitive])
        s = s.replacingOccurrences(of: "<li\\b[^>]*>", with: "\n• ", options: [.regularExpression, .caseInsensitive])
        s = s.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        let entities = ["&nbsp;": " ", "&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"", "&#39;": "'",
                        "&apos;": "'", "&rsquo;": "’", "&lsquo;": "‘", "&ldquo;": "“", "&rdquo;": "”", "&mdash;": "—", "&ndash;": "–"]
        for (entity, char) in entities { s = s.replacingOccurrences(of: entity, with: char) }
        return s.components(separatedBy: "\n")
            .map { $0.replacingOccurrences(of: "[ \\t\\r]+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }
}
