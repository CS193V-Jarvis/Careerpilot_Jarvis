import SwiftUI

// Coffee chats: people the student met (alumni, career fairs, intros), when to follow up, and notes.
// Shown on Discover → People (Discover/DiscoverHub.swift). Follow-ups also become check-in reminders (CheckIns.swift).
// No phone numbers or emails are kept: it's someone else's information, and the student already has
// it in their own contacts or LinkedIn.

struct ContactsView: View {
    @Environment(CareerStore.self) private var store
    @State private var adding = false
    @State private var newName = ""
    /// The Events | People switch (DiscoverHub.swift), first in the list, under the Discover title.
    var switcher: AnyView? = nil

    var body: some View {
        List {
            if let switcher {
                switcher
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    .listRowBackground(Color.clear)
            }
            // On the page, not only in the toolbar, so it's easy to find on Discover → People.
            Section {
                Button { adding = true } label: {
                    Label("Add a person", systemImage: "person.badge.plus")
                        .fontWeight(.semibold)
                }
            }
            if store.contacts.isEmpty {
                Section {
                    Text("Add people you meet at career fairs, alumni events or through friends. Set a follow-up, and Check-ins on Profile can remind you.")
                        .foregroundStyle(Theme.ink2)
                }
            }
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
                            // The last chat you marked as done ("We had the chat"), with a check.
                            if let last = contact.chats.max() {
                                Label("Chat completed \(last.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))",
                                      systemImage: "checkmark.circle.fill")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(Theme.kept)
                            }
                            if let date = contact.chatDate, date >= Demo.calendar.startOfDay(for: Demo.today) {
                                Text("Coffee chat \(CoffeeChatDateSheet.when(date))")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(Theme.awake)
                            }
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
            } footer: {
                if !store.contacts.isEmpty {
                    Text("Swipe left on someone to delete them. Kept with your data on this phone and your encrypted account copy. Never sent to the cloud AI.")
                }
            }
        }
        // No title of its own: it's a page of Discover, which keeps the "Discover" title.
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

/// One person: details, follow-up date, chats and notes.
struct ContactForm: View {
    let contactID: String
    @Environment(CareerStore.self) private var store
    @State private var drafting = false
    @State private var settingDate = false
    /// The chat just marked as done, for Undo (until you leave the page).
    @State private var completed: CompletedChat?
    @State private var confirmingDelete = false
    @Environment(\.dismiss) private var dismiss
    private struct CompletedChat { let date: Date; let counted: Date? }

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
                    Toggle("Follow up", isOn: Binding(
                        get: { c.followUp != nil },
                        set: { on in store.updateContact(contactID) { $0.followUp = on ? Demo.calendar.date(byAdding: .day, value: 7, to: Demo.today) : nil } }
                    ))
                    if let date = c.followUp {
                        DatePicker("On", selection: Binding(get: { date }, set: { d in store.updateContact(contactID) { $0.followUp = d } }),
                                   displayedComponents: .date)
                    }
                    Button("Draft a coffee chat request") { drafting = true }
                    // Like an interview's date on Jobs: a date and time, changed or removed any time.
                    if let date = c.chatDate {
                        Label("Coffee chat \(CoffeeChatDateSheet.when(date))", systemImage: "calendar")
                            .foregroundStyle(Theme.awake)
                    }
                    Button(c.chatDate == nil ? "Set up a coffee chat" : "Change the coffee chat date") { settingDate = true }
                    if let date = c.chatDate {
                        Button {
                            let counted = store.completeChat(contactID)
                            withAnimation { completed = CompletedChat(date: date, counted: counted) }
                        } label: {
                            Label("We had the chat", systemImage: "checkmark.circle")
                        }
                    }
                    if let completed {
                        HStack {
                            Label("Chat saved. Write what you learned below.", systemImage: "checkmark.circle.fill")
                                .foregroundStyle(Theme.kept)
                            Spacer()
                            Button("Undo") {
                                store.undoCompleteChat(contactID, date: completed.date, counted: completed.counted)
                                withAnimation { self.completed = nil }
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                    // Every chat completed with them, newest first, under Set up a coffee chat.
                    // Every one is listed, even two on the same day (those show their times).
                    let done = c.chats.sorted(by: >)
                    ForEach(Array(done.enumerated()), id: \.offset) { _, when in
                        Label("Chat completed \(ContactForm.completedText(when, among: done))", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(Theme.kept)
                    }
                } header: {
                    Text("Chats")
                } footer: {
                    if c.chats.isEmpty && c.chatDate == nil {
                        Text("No chats yet.")
                    }
                }
                Section {
                    TextField("Questions you want to ask, and what you know about them", text: prepNotes, axis: .vertical)
                        .lineLimit(3...12)
                } header: {
                    Text("Before the chat")
                }
                Section {
                    TextField("What you learned, advice, who they’d introduce you to", text: field(\.notes), axis: .vertical)
                        .lineLimit(3...12)
                } header: {
                    Text("After the chat")
                }
                Section {
                    Button("Delete this person", role: .destructive) { confirmingDelete = true }
                }
            }
            .navigationTitle(c.name.isEmpty ? "Person" : c.name)
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $settingDate) {
                CoffeeChatDateSheet(contactID: contactID)
            }
            .confirmationDialog("Delete \(c.name.isEmpty ? "this person" : c.name)?", isPresented: $confirmingDelete,
                                titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    dismiss()
                    store.removeContact(contactID)
                }
            } message: {
                Text("Their chats, notes and follow-up go too.")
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

    /// "Tue, Dec 1", or "Tue, Dec 1, 2:00 PM" when there was more than one chat that day.
    static func completedText(_ when: Date, among all: [Date]) -> String {
        let sameDay = all.filter { Demo.calendar.isDate($0, inSameDayAs: when) }.count
        return sameDay > 1
            ? when.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute())
            : when.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    private var prepNotes: Binding<String> {
        Binding(get: { store.contact(contactID)?.prepNotes ?? "" },
                set: { v in store.updateContact(contactID) { $0.prepNotes = v.isEmpty ? nil : String(v.prefix(2000)) } })
    }

    private func field(_ path: WritableKeyPath<Contact, String>) -> Binding<String> {
        Binding(get: { store.contact(contactID)?[keyPath: path] ?? "" },
                set: { v in store.updateContact(contactID) { $0[keyPath: path] = String(v.prefix(path == \Contact.notes ? 2000 : 60)) } })
    }
}
