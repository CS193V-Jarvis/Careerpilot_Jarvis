import Foundation

// Brings a crawled job's full post into the app once the student uses it: saving a role from the Jobs
// tab, preparing for it on the Interview tab, or tailoring a resume for it. The post then feeds resume
// keywords (Tailoring.swift), role suggestions and interview question sets (QuestionSets.swift).
//
// The crawler (server/jobs) only keeps each role's title, company, place and link, so the phone fetches
// the post itself, from the careers site's public job feed when there is one (exact text, no page
// layout), otherwise from the page:
//   Greenhouse  https://boards-api.greenhouse.io/v1/boards/<board>/jobs/<id>      → "content" (HTML)
//   Lever       https://api.lever.co/v0/postings/<board>/<id>                     → description and lists
//   Workday     https://<tenant>.<wd>.myworkdayjobs.com/wday/cxs/<tenant>/<site>/job/… → jobDescription
//   anything else: the posting page (PostingText.fetch)
// Only https, only these hosts for the feeds, and board names are checked so a link can't point the
// request anywhere else. The post is someone else's text: it's only ever used as data.

enum JobPostImporter {
    enum Source: Equatable {
        case greenhouse(URL), lever(URL), workday(URL), page(URL)
        var url: URL {
            switch self { case .greenhouse(let u), .lever(let u), .workday(let u), .page(let u): u }
        }
    }

    /// Letters, digits, "-" and "_" only, so a name can't change the address it's put in.
    static func safe(_ s: Substring) -> Bool {
        !s.isEmpty && s.count <= 100 && s.allSatisfy { ($0.isASCII && ($0.isLetter || $0.isNumber)) || $0 == "-" || $0 == "_" }
    }

    /// Where to read a job's post from. `postingID` is the crawler's id ("gh-<board>-<id>", "lv-…", "wd-…").
    static func source(postingID: String?, url: URL) -> Source? {
        guard url.scheme == "https", let host = url.host?.lowercased() else { return nil }
        let path = url.pathComponents.filter { $0 != "/" }

        // Greenhouse: from the crawler's id (the link may be on the company's own site), or a Greenhouse link.
        if let id = postingID, id.hasPrefix("gh-") {
            let rest = id.dropFirst(3)
            if let dash = rest.lastIndex(of: "-") {
                let board = rest[..<dash], job = rest[rest.index(after: dash)...]
                if safe(board), !job.isEmpty, job.allSatisfy(\.isNumber),
                   let api = URL(string: "https://boards-api.greenhouse.io/v1/boards/\(board)/jobs/\(job)") { return .greenhouse(api) }
            }
        }
        if host == "boards.greenhouse.io" || host == "job-boards.greenhouse.io", path.count >= 3, path[1] == "jobs",
           safe(Substring(path[0])), path[2].allSatisfy(\.isNumber),
           let api = URL(string: "https://boards-api.greenhouse.io/v1/boards/\(path[0])/jobs/\(path[2])") { return .greenhouse(api) }

        // Lever: jobs.lever.co/<board>/<id>
        if host == "jobs.lever.co", path.count >= 2, safe(Substring(path[0])), safe(Substring(path[1])),
           let api = URL(string: "https://api.lever.co/v0/postings/\(path[0])/\(path[1])") { return .lever(api) }

        // Workday: <tenant>.<wd>.myworkdayjobs.com/<locale>/<site>/job/…
        if host.hasSuffix(".myworkdayjobs.com") {
            let labels = host.split(separator: ".")
            if labels.count == 4, safe(labels[0]), safe(labels[1]),
               let jobAt = path.firstIndex(of: "job"), jobAt >= 1 {
                let site = path[jobAt - 1]
                let rest = path[jobAt...]
                if safe(Substring(site)), rest.dropFirst().allSatisfy({ safe(Substring($0)) }), rest.count >= 2,
                   let api = URL(string: "https://\(host)/wday/cxs/\(labels[0])/\(site)/" + rest.joined(separator: "/")) {
                    return .workday(api)
                }
            }
        }
        return .page(url)
    }

    /// The readable post from a feed's JSON. Nil if it has no description.
    static func text(from data: Data, source: Source) -> String? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        var html = ""
        switch source {
        case .greenhouse:
            // Greenhouse escapes the HTML once ("&lt;p&gt;"), so it's decoded twice.
            guard let content = json["content"] as? String else { return nil }
            html = PostingText.plainText(fromHTML: content)
        case .lever:
            var parts: [String] = []
            if let d = json["descriptionPlain"] as? String { parts.append(d) }
            else if let d = json["description"] as? String { parts.append(PostingText.plainText(fromHTML: d)) }
            for list in (json["lists"] as? [[String: Any]]) ?? [] {
                if let title = list["text"] as? String { parts.append(title) }
                if let content = list["content"] as? String { parts.append(PostingText.plainText(fromHTML: content)) }
            }
            if let more = json["additionalPlain"] as? String { parts.append(more) }
            html = parts.joined(separator: "\n")
        case .workday:
            guard let info = json["jobPostingInfo"] as? [String: Any], let d = info["jobDescription"] as? String else { return nil }
            html = d
        case .page:
            return nil
        }
        let text = PostingText.plainText(fromHTML: html).trimmingCharacters(in: .whitespacesAndNewlines)
        return text.count >= 100 ? String(text.prefix(Tailoring.maxJobText)) : nil
    }

    static func fetch(postingID: String?, url: URL) async throws -> String {
        guard let source = source(postingID: postingID, url: url) else {
            throw PostingText.Failure(message: "Only secure (https) job pages can be read.")
        }
        if case .page(let page) = source { return try await PostingText.fetch(page) }
        var request = URLRequest(url: source.url)
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let (data, response) = try? await URLSession.shared.data(for: request),
           let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
           data.count <= PostingText.maxBytes, let text = text(from: data, source: source) {
            return text
        }
        // The feed didn't work: try the page itself.
        return try await PostingText.fetch(url)
    }

    /// Jobs already tried this launch, so a page that can't be read isn't fetched again and again.
    @MainActor private static var tried = Set<String>()

    /// Fetches and saves the post for a tracked job that has a link but no post yet. True if it saved one.
    /// Never replaces a post the student pasted.
    @MainActor
    @discardableResult
    static func importIfNeeded(_ applicationID: String, store: CareerStore) async -> Bool {
        guard let app = store.application(applicationID), (app.jobText ?? "").isEmpty,
              let url = app.postingURL, !tried.contains(applicationID) else { return false }
        tried.insert(applicationID)
        guard let text = try? await fetch(postingID: app.postingID, url: url),
              let still = store.application(applicationID), (still.jobText ?? "").isEmpty else { return false }
        store.setJobText(applicationID, text)
        return true
    }
}
