import Foundation

// Coffee chats and networking (Discover → People, Jobs/ContactsView.swift). Contacts stay with the
// student's data on the phone and in their encrypted account copy. Their names never go to the cloud AI;
// what you learned (the "after" notes) can, with names removed, for cover letters (ChatInsights.swift).

extension CareerStore {
    /// People to follow up with, soonest first; then everyone else by name.
    var sortedContacts: [Contact] {
        contacts.sorted { a, b in
            switch (a.followUp, b.followUp) {
            case let (x?, y?): return x < y
            case (_?, nil): return true
            case (nil, _?): return false
            default: return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
            }
        }
    }

    func contact(_ id: String) -> Contact? { contacts.first { $0.id == id } }

    @discardableResult
    func addContact(name: String, company: String = "", role: String = "") -> String {
        let contact = Contact(name: String(name.prefix(60)), company: String(company.prefix(60)), role: String(role.prefix(60)))
        contacts.append(contact)
        return contact.id
    }

    func updateContact(_ id: String, _ change: (inout Contact) -> Void) {
        guard let i = contacts.firstIndex(where: { $0.id == id }) else { return }
        change(&contacts[i])
        contacts[i].name = String(contacts[i].name.prefix(60))
        contacts[i].notes = String(contacts[i].notes.prefix(2000))
    }

    func removeContact(_ id: String) {
        contacts.removeAll { $0.id == id }
    }

    // MARK: Coffee chats (planned and done)

    static let maxChatNotes = 2000

    /// A person's coffee chats: planned ones soonest first, then done ones, newest first.
    func meetings(of contactID: String) -> [CoffeeChat] {
        let all = contact(contactID)?.meetings ?? []
        let planned = all.filter { $0.finished == nil }.sorted { $0.date < $1.date }
        let done = all.filter { $0.finished != nil }.sorted { $0.date > $1.date }
        return planned + done
    }

    func meeting(_ contactID: String, _ chatID: String) -> CoffeeChat? {
        contact(contactID)?.meetings?.first { $0.id == chatID }
    }

    /// Plans a coffee chat. Returns its id. Planning one clears the follow-up it was for.
    @discardableResult
    func planChat(_ contactID: String, on date: Date) -> String? {
        guard contact(contactID) != nil else { return nil }
        let chat = CoffeeChat(date: date)
        updateContact(contactID) { c in
            c.meetings = (c.meetings ?? []) + [chat]
            c.followUp = nil
        }
        return chat.id
    }

    func updateChat(_ contactID: String, _ chatID: String, _ change: (inout CoffeeChat) -> Void) {
        updateContact(contactID) { c in
            guard let i = c.meetings?.firstIndex(where: { $0.id == chatID }) else { return }
            change(&c.meetings![i])
            c.meetings![i].before = String(c.meetings![i].before.prefix(Self.maxChatNotes))
            c.meetings![i].after = String(c.meetings![i].after.prefix(Self.maxChatNotes))
        }
    }

    /// "Done: we had the chat": records when, and counts it as a chat that day.
    func finishChat(_ contactID: String, _ chatID: String, at now: Date = .now) {
        updateContact(contactID) { c in
            guard let i = c.meetings?.firstIndex(where: { $0.id == chatID }) else { return }
            c.meetings![i].finished = now
            let day = c.meetings![i].date
            if !c.chats.contains(where: { Demo.calendar.isDate($0, inSameDayAs: day) }) { c.chats.append(day) }
        }
    }

    /// Undo for Done: planned again, and no longer counted as a chat that day.
    func unfinishChat(_ contactID: String, _ chatID: String) {
        updateContact(contactID) { c in
            guard let i = c.meetings?.firstIndex(where: { $0.id == chatID }) else { return }
            let day = c.meetings![i].date
            c.meetings![i].finished = nil
            let otherDoneThatDay = c.meetings!.contains { $0.id != chatID && $0.finished != nil && Demo.calendar.isDate($0.date, inSameDayAs: day) }
            if !otherDoneThatDay { c.chats.removeAll { Demo.calendar.isDate($0, inSameDayAs: day) } }
        }
    }

    func removeChat(_ contactID: String, _ chatID: String) {
        updateContact(contactID) { c in c.meetings?.removeAll { $0.id == chatID } }
    }

    /// Planned chats from today on, soonest first, for Discover → People.
    var upcomingChats: [UpcomingChat] {
        let today = Demo.calendar.startOfDay(for: Demo.today)
        return contacts.flatMap { c in
            (c.meetings ?? []).filter { $0.finished == nil && $0.date >= today }.map { UpcomingChat(contact: c, chat: $0) }
        }
        .sorted { $0.chat.date < $1.chat.date }
    }

    /// "We had a chat today": records it, and clears the follow-up it was for.
    func logChat(_ id: String) {
        updateContact(id) { c in
            if !c.chats.contains(where: { Demo.calendar.isDate($0, inSameDayAs: Demo.today) }) { c.chats.append(Demo.today) }
            c.followUp = nil
        }
    }

    /// A short note asking for a coffee chat, to edit and send from their own email or LinkedIn.
    func coffeeChatDraft(for contact: Contact) -> String {
        let first = contact.name.split(separator: " ").first.map(String.init) ?? contact.name
        let work = contact.company.isEmpty ? "your work" : "your work at \(contact.company)"
        let about = goalTitle.isEmpty ? "my job search" : goalTitle.lowercased()
        return """
        Hi \(first),

        I’m \(name), \(headline.isEmpty ? "a student" : headline.lowercased()). I’m working on \(about) and would love to hear about \(work).

        Would you have 20 minutes for a coffee chat or a call in the next couple of weeks? Happy to fit your schedule.

        Thank you,
        \(name)
        """
    }
}

extension Contact {
    /// What you learned from this person: notes from before planned chats, then each chat's "after"
    /// notes, newest first. Cover letters and interview prep read it (ChatInsights.swift).
    var learnedText: String {
        let after = (meetings ?? []).filter { !$0.after.isEmpty }.sorted { $0.date > $1.date }.map(\.after)
        return ([notes] + after).filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.joined(separator: "\n")
    }
}

/// A planned coffee chat with the person it's with (Discover → People, "Coming up").
struct UpcomingChat: Identifiable {
    let contact: Contact
    let chat: CoffeeChat
    var id: String { chat.id }
}
