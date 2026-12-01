import SwiftUI

// Coffee chats: people the student met (alumni, career fairs, intros), their planned and done chats,
// and notes before and after each chat. Shown on Discover → People (DiscoverView.swift's DiscoverHub).
// Planned chats and follow-ups become check-in reminders (CheckIns.swift).
// No phone numbers or emails are kept: it's someone else's information, and the student already has
// it in their own contacts or LinkedIn.

/// Discover → People: coffee chats coming up, then everyone you've added.
struct ContactsView: View {
    @Environment(CareerStore.self) private var store
    @State private var adding = false
    /// The Events | People switch (DiscoverHub.swift), first in the list, under the Discover title.
    var switcher: AnyView? = nil

    var body: some View {
        List {
            if let switcher {
                switcher
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
            }
            if store.contacts.isEmpty {
                Section {
                    Text("Add people you meet at career fairs, alumni events or through friends. Plan a coffee chat with a date, write notes before you go, then what you learned after.")
                        .foregroundStyle(Theme.ink2)
                }
            }
            let upcoming = store.upcomingChats
            if !upcoming.isEmpty {
                Section("Coming up") {
                    ForEach(upcoming) { item in
                        NavigationLink {
                            CoffeeChatForm(contactID: item.contact.id, chatID: item.chat.id)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.contact.name).fontWeight(.medium)
                                Text(CoffeeChatForm.when(item.chat.date))
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(Theme.awake)
                            }
                        }
                        // Swipe left to delete, like the people list. The chat's page has Delete too.
                        .swipeActions {
                            Button("Delete", role: .destructive) {
                                withAnimation { store.removeChat(item.contact.id, item.chat.id) }
                            }
                        }
                    }
                }
            }
            if !store.contacts.isEmpty {
                Section {
                    ForEach(store.sortedContacts) { contact in
                        NavigationLink {
                            ContactForm(contactID: contact.id)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(contact.name).fontWeight(.medium)
                                Text(subtitle(contact))
                                    .font(.footnote)
                                    .foregroundStyle(Theme.ink2)
                                if let line = followUpLine(contact) {
                                    Text(line)
                                        .font(.footnote.weight(.semibold))
                                        .foregroundStyle(Theme.awake)
                                }
                            }
                        }
                    }
                    .onDelete { offsets in
                        let list = store.sortedContacts
                        for i in offsets { store.removeContact(list[i].id) }
                    }
                } header: {
                    Text("People")
                } footer: {
                    Text("Kept with your data on this phone and your encrypted account copy. Their names are never sent to the cloud AI.")
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { adding = true } label: { Label("Add a person", systemImage: "person.badge.plus") }
            }
        }
        .sheet(isPresented: $adding) {
            AddTextSheet(title: "Add a person", placeholder: "Their name", maxLength: 60) { name in
                store.addContact(name: name)
            }
        }
    }

    private func subtitle(_ c: Contact) -> String {
        let work = [c.role, c.company].filter { !$0.isEmpty }.joined(separator: " at ")
        let chats = c.chats.isEmpty ? "No chat yet" : "\(c.chats.count) chat\(c.chats.count == 1 ? "" : "s")"
        return [work, c.howMet, chats].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func followUpLine(_ c: Contact) -> String? {
        guard let date = c.followUp else { return nil }
        let days = Demo.days(from: Demo.today, to: date)
        if days < 0 { return "Follow-up was due \(-days) day\(days == -1 ? "" : "s") ago" }
        return days == 0 ? "Follow up today" : days == 1 ? "Follow up tomorrow" : "Follow up in \(days) days"
    }
}

/// One person: who they are, their coffee chats, a follow-up, and a draft request.
struct ContactForm: View {
    let contactID: String
    @Environment(CareerStore.self) private var store
    @State private var drafting = false
    /// A chat just planned, opened right away.
    @State private var openChat: String?

    var body: some View {
        if let c = store.contact(contactID) {
            Form {
                Section {
                    TextField("Name", text: field(\.name))
                    TextField("Role, like Product Manager", text: field(\.role))
                    TextField("Company", text: field(\.company))
                    Picker("How you met", selection: field(\.howMet)) {
                        ForEach(["", "Alum", "Career fair", "Info session", "Friend’s intro", "Class or club", "LinkedIn", "Other"], id: \.self) {
                            Text($0.isEmpty ? "Not set" : $0).tag($0)
                        }
                    }
                }
                Section {
                    let chats = store.meetings(of: contactID)
                    ForEach(chats) { chat in
                        NavigationLink {
                            CoffeeChatForm(contactID: contactID, chatID: chat.id)
                        } label: {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(CoffeeChatForm.when(chat.date))
                                    Text(chat.finished == nil ? "Planned" : chat.after.isEmpty ? "Done · add what you learned" : "Done")
                                        .font(.footnote)
                                        .foregroundStyle(chat.finished == nil ? Theme.awake : Theme.ink2)
                                }
                            } icon: {
                                Image(systemName: chat.finished == nil ? "calendar" : "checkmark.circle.fill")
                                    .foregroundStyle(chat.finished == nil ? Theme.agent : Theme.kept)
                            }
                        }
                    }
                    .onDelete { offsets in
                        for i in offsets { store.removeChat(contactID, chats[i].id) }
                    }
                    Button {
                        openChat = store.planChat(contactID, on: CoffeeChatForm.startingPoint)
                    } label: {
                        Label("Plan a coffee chat", systemImage: "calendar.badge.plus")
                    }
                    Button("Draft a coffee chat request") { drafting = true }
                } header: {
                    Text("Coffee chats")
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        if !store.meetings(of: contactID).isEmpty {
                            Text("Swipe left on a chat to delete it.")
                        }
                        if let earlier = earlierChats(c) {
                            Text(earlier)
                        }
                    }
                }
                Section {
                    Toggle("Follow up", isOn: Binding(
                        get: { c.followUp != nil },
                        set: { on in store.updateContact(contactID) { $0.followUp = on ? Demo.calendar.date(byAdding: .day, value: 7, to: Demo.today) : nil } }
                    ))
                    if let date = c.followUp {
                        DatePicker("On", selection: Binding(get: { date }, set: { d in store.updateContact(contactID) { $0.followUp = d } }),
                                   displayedComponents: .date)
                    }
                } footer: {
                    Text("A reminder to get in touch, if you haven’t planned a chat yet.")
                }
                // Notes from before each chat had its own notes. Kept so nothing is lost.
                if !c.notes.isEmpty {
                    Section("Earlier notes") {
                        TextField("Notes", text: field(\.notes), axis: .vertical)
                            .lineLimit(3...12)
                    }
                }
            }
            .navigationTitle(c.name.isEmpty ? "Person" : c.name)
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $openChat) { chatID in
                CoffeeChatForm(contactID: contactID, chatID: chatID)
            }
            .sheet(isPresented: $drafting) {
                DraftSheet(title: "Coffee chat: \(c.name)", initialText: store.coffeeChatDraft(for: c),
                           confirmTitle: "Copy, then set a follow-up in a week") {
                    store.updateContact(contactID) { $0.followUp = Demo.calendar.date(byAdding: .day, value: 7, to: Demo.today) }
                }
            }
        } else {
            ContentUnavailableView("This person was removed", systemImage: "person")
        }
    }

    /// Chats logged before chats had their own page (older versions had "We had a chat today").
    private func earlierChats(_ c: Contact) -> String? {
        let planned = (c.meetings ?? []).map(\.date)
        let older = c.chats.filter { day in !planned.contains { Demo.calendar.isDate($0, inSameDayAs: day) } }.sorted()
        guard !older.isEmpty else { return nil }
        return "Earlier chats: " + older.map { $0.formatted(.dateTime.month(.abbreviated).day()) }.joined(separator: ", ")
    }

    private func field(_ path: WritableKeyPath<Contact, String>) -> Binding<String> {
        Binding(get: { store.contact(contactID)?[keyPath: path] ?? "" },
                set: { v in store.updateContact(contactID) { $0[keyPath: path] = String(v.prefix(path == \Contact.notes ? 2000 : 60)) } })
    }
}

/// One coffee chat: a calendar to pick when, notes before, Done when it's over, and what you learned.
struct CoffeeChatForm: View {
    let contactID: String
    let chatID: String
    @Environment(CareerStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var confirmingDelete = false

    /// Where a new chat's calendar starts: tomorrow at noon. Only a starting point; change it here.
    static var startingPoint: Date {
        let tomorrow = Demo.calendar.date(byAdding: .day, value: 1, to: Demo.today) ?? Demo.today
        return Demo.calendar.date(bySettingHour: 12, minute: 0, second: 0, of: tomorrow) ?? tomorrow
    }

    /// "Thu, Dec 3 at 12:00 PM".
    static func when(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute())
    }

    var body: some View {
        if let chat = store.meeting(contactID, chatID), let person = store.contact(contactID) {
            Form {
                Section {
                    DatePicker("When", selection: Binding(get: { chat.date },
                                                          set: { d in store.updateChat(contactID, chatID) { $0.date = d } }),
                               displayedComponents: [.date, .hourAndMinute])
                        .datePickerStyle(.graphical)
                } header: {
                    Text("When")
                }
                Section {
                    TextField("What you know about them, and what you want to ask", text: notes(\.before), axis: .vertical)
                        .lineLimit(3...12)
                } header: {
                    Text("Before the chat")
                } footer: {
                    Text("Only on your phone and your encrypted account copy.")
                }
                Section {
                    if let finished = chat.finished {
                        Label("Done \(finished.formatted(.dateTime.month(.abbreviated).day()))", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(Theme.kept)
                        Button("Not done yet") { withAnimation { store.unfinishChat(contactID, chatID) } }
                    } else {
                        Button {
                            withAnimation { store.finishChat(contactID, chatID) }
                        } label: {
                            Label("Done: we had the chat", systemImage: "checkmark.circle")
                        }
                    }
                }
                Section {
                    TextField("What you learned, advice, who they’d introduce you to", text: notes(\.after), axis: .vertical)
                        .lineLimit(3...12)
                } header: {
                    Text("After the chat")
                } footer: {
                    Text("Cover letters and interview prep for jobs at \(person.company.isEmpty ? "their company" : person.company) can use what you write here, without their name.")
                }
                Section {
                    Button("Delete this chat", role: .destructive) { confirmingDelete = true }
                }
            }
            .navigationTitle("Chat with \(person.name)")
            .navigationBarTitleDisplayMode(.inline)
            .confirmationDialog("Delete this coffee chat?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    store.removeChat(contactID, chatID)
                    dismiss()
                }
            } message: {
                Text("Its date and notes go too.")
            }
        } else {
            ContentUnavailableView("This chat was deleted", systemImage: "calendar")
        }
    }

    private func notes(_ path: WritableKeyPath<CoffeeChat, String>) -> Binding<String> {
        Binding(get: { store.meeting(contactID, chatID)?[keyPath: path] ?? "" },
                set: { v in store.updateChat(contactID, chatID) { $0[keyPath: path] = v } })
    }
}
