import Foundation

// Ranks Discover's events for one student: how well an event matches their interests (EventMatcher),
// plus words from their profile (roles, industries, skills), plus what they've opened and saved
// (CareerMemory). All on the phone; nothing here is sent anywhere.

struct PersonalRanking {
    /// Lowercased phrases from the profile, like "product manager intern", "edtech", "sql".
    let profilePhrases: [String]
    let memory: CareerMemory

    @MainActor init(store: CareerStore) {
        // Role words without the generic ones, so "Product Manager Intern" also finds "product manager".
        let generic: Set<String> = ["intern", "internship", "associate", "junior", "senior", "assistant", "the", "and", "of"]
        var phrases: [String] = []
        for role in store.roles {
            let words = role.lowercased().split(separator: " ").map(String.init).filter { !generic.contains($0) }
            if words.count >= 2 { phrases.append(words.joined(separator: " ")) }
        }
        phrases += store.industries.map { $0.lowercased() }
        phrases += store.skills.map { $0.name.lowercased() }
        self.init(profilePhrases: phrases, memory: store.memory)
    }

    init(profilePhrases: [String], memory: CareerMemory) {
        // Very short phrases ("ai", "ux") are matched as whole words only, below.
        self.profilePhrases = Array(Set(profilePhrases.map { $0.trimmingCharacters(in: .whitespaces) }.filter { $0.count >= 2 }))
        self.memory = memory
    }

    /// Extra points from the profile: 2 for each phrase in the title or tags, 1 in the description. At most 6.
    func profileBoost(_ event: CampusEvent) -> Int {
        let title = (event.title + " " + event.tags.joined(separator: " ")).lowercased()
        let details = event.details.lowercased()
        let titleWords = Self.words(title), detailWords = Self.words(details)
        var points = 0
        for phrase in profilePhrases {
            if Self.has(phrase, in: title, words: titleWords) { points += 2 }
            else if Self.has(phrase, in: details, words: detailWords) { points += 1 }
        }
        return min(points, 6)
    }

    /// Extra points from memory: the event's tags and kind, by how often they were opened or saved. At most 8.
    func memoryBoost(_ match: MatchedEvent) -> Int {
        let tags = match.matches.reduce(0) { $0 + min(memory.tagCounts[$1.name] ?? 0, 4) }
        let kind = match.event.kind.map { min(memory.kindCounts[$0] ?? 0, 3) } ?? 0
        return min(tags + kind, 8)
    }

    func score(_ match: MatchedEvent) -> Int {
        match.score + profileBoost(match.event) + memoryBoost(match)
    }

    /// Hidden events removed, best first; ties go to the sooner event.
    func ranked(_ matches: [MatchedEvent]) -> [MatchedEvent] {
        let hidden = Set(memory.hiddenIDs)
        let scored: [(match: MatchedEvent, points: Int)] = matches
            .filter { !hidden.contains($0.id) }
            .map { (match: $0, points: score($0)) }
        let sorted = scored.sorted { a, b in
            a.points == b.points ? a.match.event.start < b.match.event.start : a.points > b.points
        }
        return sorted.map(\.match)
    }

    /// A short "why" for the For you list, or nil.
    func reason(_ match: MatchedEvent) -> String? {
        if let tag = match.matches.first(where: { (memory.tagCounts[$0.name] ?? 0) >= 2 }) {
            return "You often open \(tag.name) events"
        }
        let title = (match.event.title + " " + match.event.tags.joined(separator: " ")).lowercased()
        let words = Self.words(title)
        if let phrase = profilePhrases.sorted().first(where: { Self.has($0, in: title, words: words) }) {
            return "Mentions \(phrase), from your profile"
        }
        return nil
    }

    private static func has(_ phrase: String, in text: String, words: Set<String>) -> Bool {
        phrase.contains(" ") ? text.contains(phrase) : words.contains(phrase)
    }

    private static func words(_ text: String) -> Set<String> {
        Set(text.split { !$0.isLetter && !$0.isNumber && $0 != "+" && $0 != "#" }.map(String.init))
    }
}
