import Foundation

// The AI career assistant: where the Dashboard's "Ask" answers come from.
//
// There is no AI backend yet, so every question gets the "not connected yet" message.
// Nothing is made up or scripted. When the backend exists, set `AssistantConfig.endpoint`
// and answers come from it instead; nothing else in the app needs to change.
//
// The one exception is the safety reply: a message about suicide or self-harm always gets a fixed
// response with crisis resources (product spec, Safety), checked on the phone before anything is sent.

enum AssistantConfig {
    /// The backend's chat address. `nil` means not connected yet.
    ///
    /// What the app sends and expects, for whoever builds the backend:
    ///   POST <endpoint>   body: {"question": "How's my job search going?"}
    ///   200 OK            body: {"reply": "You've sent 2 of 5 applications this week…"}
    /// The model's API key must stay on the server, never in the app.
    static let endpoint: URL? = nil
}

/// What the assistant sheet shows after a question.
enum AssistantReply: Equatable {
    /// An answer from the AI backend.
    case answer(String)
    /// No backend is set up yet.
    case notConnected
    /// The backend is set up but didn't answer (offline, server error, or a reply it couldn't read).
    case failed
    /// A crisis message: show crisis resources instead of an AI answer.
    case safety
}

struct CareerAssistant {
    var endpoint: URL? = AssistantConfig.endpoint
    var session: URLSession = .shared

    func reply(to question: String) async -> AssistantReply {
        if CareerAssistant.isCrisis(question) { return .safety }
        guard let endpoint else { return .notConnected }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30
        do {
            request.httpBody = try JSONEncoder().encode(Question(question: question))
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                return .failed
            }
            let text = try JSONDecoder().decode(Answer.self, from: data).reply
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return text.isEmpty ? .failed : .answer(text)
        } catch {
            return .failed
        }
    }

    private struct Question: Encodable { let question: String }
    private struct Answer: Decodable { let reply: String }

    // MARK: Safety

    /// The same words the website checks for (CRISIS_RE in jarvis-prototype.html).
    private static let crisisPattern = #"\b(suicid\w*|kill(ing)? myself|end(ing)? my life|end(ing)? it all|want(ed)? to die|wish i (was|were) dead|better off dead|no reason to live|self[- ]?harm\w*|hurt(ing)? myself|cut(ting)? myself|can'?t go on|don'?t want to (live|be here|exist))\b"#

    static func isCrisis(_ text: String) -> Bool {
        // Curly apostrophes (the iPhone keyboard's default) count as straight ones.
        let normalized = text.replacingOccurrences(of: "’", with: "'")
        return normalized.range(of: crisisPattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// The website's CRISIS_REPLY.
    static let crisisReply = "I’m really glad you told me. I’m an app, so I can’t give you the support you deserve right now, but trained people can, any time. In the US, call or text 988, or text HOME to 741741. If you’re in immediate danger, call 911."
}
