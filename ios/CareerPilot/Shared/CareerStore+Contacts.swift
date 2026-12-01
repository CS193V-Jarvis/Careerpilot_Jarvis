import Foundation

// Coffee chats and networking (Discover → People, Jobs/ContactsView.swift). Contacts stay with the student's data on the
// phone and in their encrypted account copy, and are never sent to the cloud AI.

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
        if let prep = contacts[i].prepNotes { contacts[i].prepNotes = String(prep.prefix(2000)) }
    }

    func removeContact(_ id: String) {
        contacts.removeAll { $0.id == id }
    }

    /// Sets, changes or (with nil) removes the coffee chat date ("Set up a coffee chat").
    func setChatDate(_ id: String, _ date: Date?) {
        updateContact(id) { $0.chatDate = date }
    }

    /// "We had the chat": counts it as a chat on its date (or today, if that's still ahead), and clears
    /// the date and the follow-up, so the next chat can be set up. Returns the day it counted, for Undo.
    @discardableResult
    func completeChat(_ id: String) -> Date? {
        guard let c = contact(id), let date = c.chatDate else { return nil }
        // The chat's day, or today if you had it early.
        let chatDay = Demo.calendar.startOfDay(for: date)
        let day = chatDay > Demo.today ? Demo.today : chatDay
        let counted = !c.chats.contains { Demo.calendar.isDate($0, inSameDayAs: day) }
        updateContact(id) { c in
            if counted { c.chats.append(day) }
            c.chatDate = nil
            c.followUp = nil
        }
        return counted ? day : nil
    }

    /// Undo for "We had the chat": puts the date back, and takes the chat off that day's count.
    func undoCompleteChat(_ id: String, date: Date, counted day: Date?) {
        updateContact(id) { c in
            c.chatDate = date
            if let day { c.chats.removeAll { Demo.calendar.isDate($0, inSameDayAs: day) } }
        }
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
