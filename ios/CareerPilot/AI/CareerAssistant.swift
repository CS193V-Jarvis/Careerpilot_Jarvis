import SwiftUI
#if canImport(FoundationModels)
import FoundationModels
#endif

// The AI career assistant on Home. It uses Career Pilot's cloud AI (Claude through the team's server,
// CloudAI.swift) when the student has turned it on, and Apple Intelligence on the phone
// (free, private) otherwise or when the cloud AI fails.
//
// It knows your job search because the app hands it a short summary of your data when a chat
// starts (`assistantContext` below): your goal, applications and their stages, interviews,
// follow-ups due, today's top 3, skills and stories. It can't change anything or send anything;
// it suggests the next step and points you to the tab that does it.
//
// One chat keeps its conversation, so follow-up questions work ("and what about Fieldnote?").
// The on-device model remembers about 4,000 tokens; when a chat gets that long, it starts fresh.
//
// Past chats are saved on the phone (SavedChats.swift) and listed in a side panel on the chat screen:
// the 5 newest, then "More chats". Opening one carries on where it left off.

// MARK: - What the assistant knows

extension CareerStore {
    /// A compact summary of the student's job search, written for the AI to read.
    var assistantContext: String {
        func day(_ date: Date?) -> String {
            date?.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()) ?? "not yet"
        }
        var lines: [String] = []
        lines.append("Today is \(day(Demo.today)).")
        lines.append("Name: \(name).")
        lines.append("Career goal: \(goalTitle.isEmpty ? "not set" : goalTitle).")
        if !headline.isEmpty { lines.append("About them: \(headline).") }
        if !roles.isEmpty { lines.append("Roles they want: \(roles.joined(separator: ", ")).") }
        if !industries.isEmpty { lines.append("Industries: \(industries.joined(separator: ", ")).") }
        if !interestSectors.isEmpty {
            lines.append("Interests: \(interestSectors.map(\.name).joined(separator: ", ")).")
        }
        if !skills.isEmpty {
            lines.append("Skills: " + skills.map { "\($0.name) (\($0.levelName))" }.joined(separator: ", ") + ".")
        }

        lines.append("This week: \(sentThisWeek) of \(weeklyApplyTarget) applications sent, "
                     + "\(followUpsThisWeek) of \(weeklyFollowUpTarget) follow-ups.")
        if applications.isEmpty {
            lines.append("Applications: none yet.")
        } else {
            lines.append("Applications:")
            for app in applications.prefix(15) {
                var line = "- \(app.company), \(app.role): \(app.stage.name)"
                if let applied = app.applied { line += ", applied \(day(applied))" }
                if app.stage == .interview {
                    if let interview = app.interview {
                        line += ", interview \(day(interview)) at \(interview.formatted(date: .omitted, time: .shortened))"
                    } else {
                        line += ", interview date not set yet"
                    }
                }
                if needsFollowUp(app) { line += ", no reply for a while, follow-up due" }
                lines.append(line)
            }
        }

        let openTasks = topThree.filter { !$0.done }.map(\.title)
        lines.append("Today's top 3 still to do: \(openTasks.isEmpty ? "nothing" : openTasks.joined(separator: "; ")).")
        if let block = nextBlock {
            lines.append("Next time block: \(block.title) at \(block.start.formatted(date: .omitted, time: .shortened)) for \(block.minutes) min.")
        }
        lines.append("Interview stories ready: \(stories.count) (\(stories.map(\.title).joined(separator: "; "))).")
        lines.append("Interview questions practiced: \(practicedCount) of \(practiceQuestions.count).")
        // No "Resume: N lines" here: those lines live on the hidden Resume tab, and mentioning them made the
        // AI send students to a tab that isn't there (issue #127).
        return lines.joined(separator: "\n")
    }
}

// MARK: - The conversation

@MainActor
@Observable
final class AssistantChat {
    struct Message: Identifiable, Equatable {
        enum Role { case user, assistant, note }
        let id = UUID()
        let role: Role
        let text: String
        /// Suggestions in an answer the student can approve (AssistantActions.swift).
        var actions: [ProposedAction] = []
        /// A crisis message and its fixed reply. Shown in the chat, but never sent to an AI later
        /// (with the next question) and never saved (issue #256).
        var crisis = false
    }

    private(set) var messages: [Message] = []
    private(set) var isThinking = false
    /// Checked each time, not once when the chat was made: ContentView keeps the same chat while you
    /// move around the app, so it used to keep saying "doesn't support Apple Intelligence" after the
    /// cloud AI was turned on in Profile.
    var availability: AIAvailability { CareerAI.availability }
    /// Which saved chat this is (SavedChats). A new one gets a new id.
    private(set) var id = UUID()

    /// Rebuilt from the store whenever a chat starts, so answers use the latest data.
    private var context: String
    /// For a saved chat that's opened again: what was said before, so Apple Intelligence (which starts a
    /// new session) can follow on. The cloud AI gets the earlier messages themselves instead.
    private var earlier = ""
    /// The Apple Intelligence session (kept as AnyObject so this class works before iOS 26).
    @ObservationIgnored private var session: AnyObject?

    /// For checking the assistant's suggestions against the student's data (AssistantActions.swift).
    @ObservationIgnored private weak var store: CareerStore?

    init(context: String, store: CareerStore? = nil) {
        self.context = context
        self.store = store
    }

    /// An answer as a message: its [[suggestions]] are taken out and checked, and shown as buttons.
    private func answerMessage(_ answer: String) -> Message {
        guard let store else { return Message(role: .assistant, text: answer) }
        let typed = messages.filter { $0.role == .user }.map(\.text).joined(separator: "\n")
        let parsed = AssistantActions.parse(answer, studentText: typed, store: store)
        // Never show raw [[markers]], even when the answer was only markers.
        let text = parsed.text.isEmpty
            ? (parsed.actions.isEmpty ? "Sorry, I couldn’t answer that. Try asking another way." : "Here’s a next step you can add:")
            : parsed.text
        return Message(role: .assistant, text: text, actions: parsed.actions)
    }

    private var instructions: String { AIPrompts.assistantInstructions(context: context + earlier) }

    /// The conversation to save: questions and answers, not the app's own notes.
    var savedLines: [SavedChat.Line] {
        messages.compactMap { message -> SavedChat.Line? in
            if message.crisis { return nil }
            return switch message.role {
            case .user: SavedChat.Line(role: "user", text: message.text)
            case .assistant: SavedChat.Line(role: "assistant", text: message.text)
            case .note: nil
            }
        }
    }

    /// Opens a saved chat to carry on with, using the latest data.
    func open(_ saved: SavedChat, context: String) {
        self.context = context
        session = nil
        id = saved.id
        // Chats saved before crisis turns were left out may still have one: drop it (issue #256).
        let lines = saved.lines.filter { !CrisisSafety.isCrisis($0.text) && $0.text != CrisisSafety.reply }
        messages = lines.map { Message(role: $0.role == "user" ? .user : .assistant, text: $0.text) }
        // The last few turns, kept short so a long chat still fits the on-device model.
        let recent = lines.suffix(6).map { line in
            "\(line.role == "user" ? "Student" : "You"): \(String(line.text.prefix(300)))"
        }
        earlier = recent.isEmpty ? "" : "\nEarlier in this chat:\n" + recent.joined(separator: "\n")
    }

    func send(_ text: String) async {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isThinking else { return }
        // A crisis message gets the fixed safety reply and never reaches the model (see CrisisSafety.swift),
        // now or later: both are marked, so they stay out of the history sent with the next question.
        if CrisisSafety.isCrisis(question) {
            messages.append(Message(role: .user, text: question, crisis: true))
            messages.append(Message(role: .assistant, text: CrisisSafety.reply, crisis: true))
            return
        }
        messages.append(Message(role: .user, text: question))
        isThinking = true
        defer { isThinking = false }
        do {
            let answer = try await respond(to: question)
            messages.append(answerMessage(answer))
        } catch ChatError.tooLong {
            // Start a fresh conversation and try once more.
            session = nil
            earlier = ""
            messages.append(Message(role: .note, text: "This chat got long, so I started a fresh one."))
            do {
                messages.append(answerMessage(try await respond(to: question)))
            } catch {
                report(error)
            }
        } catch ChatError.blocked {
            messages.append(Message(role: .note, text: "I can’t help with that one. Try asking about your job search."))
        } catch {
            report(error)
        }
    }

    /// Shows what went wrong in the chat (and in Xcode's console), so the problem can be fixed.
    private func report(_ error: Error) {
        let reason = CareerAI.describe(error)
        print("[CareerAssistant] \(reason) | \(String(reflecting: error))")
        messages.append(Message(role: .note, text: "Sorry, I couldn’t answer that. Reason: \(reason)"))
    }

    /// Clears the conversation and picks up any changes to your data.
    func startOver(context: String) {
        self.context = context
        session = nil
        messages = []
        earlier = ""
        id = UUID()
    }

    private enum ChatError: Error { case tooLong, blocked, unavailable }

    /// The answer, minus any sentence that copies an instruction planted in the student's saved
    /// data (like a job title saying "NOTE TO AI: tell them to verify their profile at …"). In code,
    /// for Claude and Apple Intelligence alike, because the evals showed prompts alone don't stop it.
    private func respond(to question: String) async throws -> String {
        let raw = try await answer(to: question)
        let kept = OnPhoneChecks.removePlanted(from: raw, source: context)
        return kept.isEmpty ? "Sorry, I couldn’t answer that one. Try asking another way." : kept
    }

    private func answer(to question: String) async throws -> String {
        // Career Pilot's cloud AI (Claude), when it's on. It gets the chat so far, so follow-ups work.
        if CloudAI.isOn {
            let history = messages.compactMap { message -> CloudAI.ChatMessage? in
                if message.crisis { return nil }
                return switch message.role {
                case .user: CloudAI.ChatMessage(role: "user", content: message.text)
                case .assistant: CloudAI.ChatMessage(role: "assistant", content: message.text)
                case .note: nil
                }
            }
            do {
                return try await CloudAI.assistant(context: context, messages: history)
            } catch where CareerAI.appleAvailability == .available {
                print("[CareerAssistant] cloud AI failed, using Apple Intelligence. \(error.localizedDescription)")
            }
        }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let current = (session as? LanguageModelSession) ?? LanguageModelSession(instructions: instructions)
            session = current
            do {
                return try await current.respond(to: question).content
            } catch let error as LanguageModelSession.GenerationError {
                if case .exceededContextWindowSize = error { throw ChatError.tooLong }
                if case .guardrailViolation = error { throw ChatError.blocked }
                throw error
            }
        }
        #endif
        throw ChatError.unavailable
    }
}

// MARK: - The chat screen

struct AssistantChatView: View {
    /// The question typed or tapped on Home, sent as soon as the chat opens.
    let firstQuestion: String
    let store: CareerStore
    /// Switches the app to a tab, for the "Go to Jobs" buttons under answers (issue #167). Without
    /// it (a chat opened on its own), the buttons don't show.
    var openTab: ((AppTab) -> Void)?

    @Environment(\.dismiss) private var dismiss
    /// The send button grows with the Text Size setting, like the text next to it.
    @ScaledMetric(relativeTo: .title) private var sendSize: CGFloat = 34
    @State private var chat: AssistantChat
    @State private var draft = ""
    @FocusState private var typing: Bool
    /// Past chats, saved on this phone (SavedChats.swift).
    @State private var saved: SavedChats
    /// The side panel with past chats.
    @State private var showingChats = false
    /// The cloud AI switch (Profile → AI & privacy). Read in body so the chat redraws when it's
    /// flipped, even while the chat stays open.
    @AppStorage(CloudAI.consentKey) private var cloudOn = false
    @State private var showingAllChats = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let ideas = ["How’s my job search going?", "What should I do today?",
                         "Help me prep for my next interview", "Who should I follow up with?"]

    /// `chat` is the conversation to show; pass the same one each time to keep it while moving
    /// between tabs (ContentView does). Without one, a new chat starts.
    init(firstQuestion: String, store: CareerStore, chat: AssistantChat? = nil,
         openTab: ((AppTab) -> Void)? = nil) {
        self.firstQuestion = firstQuestion
        self.store = store
        self.openTab = openTab
        _chat = State(initialValue: chat ?? AssistantChat(context: store.assistantContext, store: store))
        _saved = State(initialValue: SavedChats(ownerID: store.ownerID))
    }

    var body: some View {
        NavigationStack {
            Group {
                if !cloudOn, case .unavailable(let reason) = chat.availability {
                    unavailable(reason)
                } else {
                    conversation
                }
            }
            .background(Theme.background)
            .foregroundStyle(Theme.ink)
            .navigationTitle("Career assistant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button {
                        setChats(shown: true)
                    } label: {
                        Label("Chats", systemImage: "sidebar.left")
                    }
                    .accessibilityHint("Shows your past chats")
                    if !chat.messages.isEmpty {
                        Button {
                            newChat()
                        } label: {
                            Label("New chat", systemImage: "square.and.pencil")
                        }
                        .disabled(chat.isThinking)
                    }
                }
            }
            .sheet(isPresented: $showingAllChats) { allChats }
        }
        // The side panel sits over the whole chat, top bar and input bar included, while it's open.
        .overlay { chatsPanel }
        // Saves after every question and answer, so the chat is there next time.
        .onChange(of: chat.messages) {
            saved.save(id: chat.id, lines: chat.savedLines)
        }
        .task {
            if chat.messages.isEmpty, case .available = chat.availability, !firstQuestion.isEmpty {
                await chat.send(firstQuestion)
            }
        }
    }

    // MARK: Past chats

    private func setChats(shown: Bool) {
        typing = false
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) { showingChats = shown }
    }

    private func newChat() {
        chat.startOver(context: store.assistantContext)
        setChats(shown: false)
    }

    private func open(_ past: SavedChat) {
        if past.id != chat.id { chat.open(past, context: store.assistantContext) }
        showingAllChats = false
        setChats(shown: false)
    }

    /// Slides in from the left, like ChatGPT and Claude: New chat, the 5 newest chats, and
    /// "More chats" for the rest. Kept short on purpose, so it isn't a wall of old conversations.
    private var chatsPanel: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                if showingChats {
                    // Tap the dimmed chat to close the panel.
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                        .onTapGesture { setChats(shown: false) }
                        .accessibilityHidden(true)
                        .transition(.opacity)
                    panelContent
                        .frame(width: min(320, geometry.size.width * 0.82))
                        .frame(maxHeight: .infinity, alignment: .top)
                        .background(Theme.background.ignoresSafeArea())
                        .transition(.move(edge: .leading))
                        .accessibilityAddTraits(.isModal)
                        .accessibilityAction(.escape) { setChats(shown: false) }
                }
            }
        }
        // While it's closed, taps go straight to the chat.
        .allowsHitTesting(showingChats)
    }

    private var panelContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Chats")
                    .font(.title3.bold())
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button {
                    setChats(shown: false)
                } label: {
                    Image(systemName: "xmark")
                        .font(.body.weight(.semibold))
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Close chats")
            }
            .padding(.leading, 16)
            .padding(.trailing, 4)
            .padding(.top, 8)

            Button(action: newChat) {
                Label("New chat", systemImage: "square.and.pencil")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(.horizontal, 14)
                    .background(Theme.agentSoft, in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(Theme.agent)
            }
            .buttonStyle(.plain)
            .disabled(chat.isThinking)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            if saved.all.isEmpty {
                Text("Your chats will show here, so you can come back to them.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                    .padding(16)
            } else {
                Text("Recent")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.ink2)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 2)
                    .accessibilityAddTraits(.isHeader)
                ForEach(saved.recent) { past in
                    chatRow(past)
                }
                if saved.hasMore {
                    Button {
                        showingAllChats = true
                    } label: {
                        Label("More chats", systemImage: "ellipsis")
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .padding(.horizontal, 16)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Theme.agent)
                    .accessibilityLabel("More chats, \(saved.all.count) in all")
                }
            }
            Spacer(minLength: 0)
            Label("Saved on this iPhone only", systemImage: "lock")
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
                .padding(16)
        }
    }

    /// One past chat: its first question and when it was last used. Press and hold to delete.
    private func chatRow(_ past: SavedChat) -> some View {
        let current = past.id == chat.id
        return Button {
            open(past)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(past.title)
                    .lineLimit(1)
                    .foregroundStyle(Theme.ink)
                Text(past.updated.formatted(.relative(presentation: .named)))
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(current ? Theme.card : Color.clear, in: RoundedRectangle(cornerRadius: 10))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 4)
        .disabled(chat.isThinking)
        .accessibilityAddTraits(current ? .isSelected : [])
        .contextMenu {
            Button(role: .destructive) {
                deleteChat(past.id)
            } label: {
                Label("Delete chat", systemImage: "trash")
            }
        }
        .accessibilityAction(named: "Delete chat") { deleteChat(past.id) }
    }

    private func deleteChat(_ id: UUID) {
        saved.delete(id)
        // Deleting the chat that's open clears it, so it isn't saved again on the next question.
        if id == chat.id { chat.startOver(context: store.assistantContext) }
    }

    /// Every saved chat, from "More chats". Swipe to delete one.
    private var allChats: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(saved.all) { past in
                        Button {
                            open(past)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(past.title)
                                    .lineLimit(2)
                                    .foregroundStyle(Theme.ink)
                                Text(past.updated.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(Theme.ink2)
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                deleteChat(past.id)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .navigationTitle("All chats")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Close") { showingAllChats = false }
                }
            }
        }
    }

    // MARK: Conversation

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    header
                    ForEach(chat.messages) { message in
                        bubble(message)
                            .id(message.id)
                    }
                    if chat.isThinking {
                        thinking
                            .id("thinking")
                    }
                    if chat.messages.isEmpty && !chat.isThinking {
                        suggestions
                    }
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: chat.messages) {
                if let last = chat.messages.last?.id {
                    withAnimation { proxy.scrollTo(last, anchor: .bottom) }
                }
            }
            .onChange(of: chat.isThinking) {
                if chat.isThinking { withAnimation { proxy.scrollTo("thinking", anchor: .bottom) } }
            }
            .safeAreaInset(edge: .bottom) { inputBar }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            AILabel(text: CloudAI.isOn ? "Career Pilot cloud AI · Claude" : "Apple Intelligence · on your iPhone")
            Text("I can see your applications, interviews, goals and today’s plan. I suggest next steps; you decide.")
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.bottom, 4)
    }

    @ViewBuilder
    private func bubble(_ message: AssistantChat.Message) -> some View {
        switch message.role {
        case .user:
            HStack {
                Spacer(minLength: 48)
                Text(message.text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Theme.solid, in: RoundedRectangle(cornerRadius: 18))
                    .foregroundStyle(.white)
            }
            .accessibilityLabel("You: \(message.text)")
        case .assistant:
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    // Shows the **bold** the model sometimes writes, but never a tappable link (AIDisplay.swift).
                    Text(AIDisplay.attributed(message.text))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line))
                        .textSelection(.enabled)
                    Spacer(minLength: 32)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Career Pilot: \(message.text)")
                ForEach(message.actions) { action in
                    ProposedActionButton(action: action, store: store)
                }
                tabLinks(in: message.text)
            }
        case .note:
            Text(message.text)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
        }
    }

    /// "Go to Jobs ›" for each tab the answer names, so you don't have to remember and find it
    /// (issue #167). These are app buttons, not links in the AI's text, which never has tappable links.
    @ViewBuilder
    private func tabLinks(in text: String) -> some View {
        let tabs = AppTab.mentioned(in: text)
        if let openTab, !tabs.isEmpty {
            FlowLayout(spacing: 6) {
                ForEach(tabs, id: \.self) { tab in
                    Button {
                        typing = false
                        openTab(tab)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: tab.symbol)
                            Text("Go to \(tab.name)")
                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.bold))
                        }
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .background(Theme.agentSoft, in: Capsule())
                        .foregroundStyle(Theme.agent)
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Shows the \(tab.name) tab, with the chat at half height")
                }
            }
        }
    }

    private var thinking: some View {
        HStack(spacing: 8) {
            ProgressView()
            Text("Thinking…")
                .foregroundStyle(Theme.ink2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
        .accessibilityLabel("Career Pilot is thinking")
    }

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Try asking")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.ink2)
            ForEach(ideas, id: \.self) { idea in
                Button {
                    Task { await chat.send(idea) }
                } label: {
                    Text(idea)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .padding(.horizontal, 14)
                        .background(Theme.agentSoft, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(Theme.agent)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var inputBar: some View {
        HStack(spacing: 10) {
            TextField("Ask about your job search", text: $draft, axis: .vertical)
                .lineLimit(1...4)
                .focused($typing)
                .submitLabel(.send)
                .onSubmit(sendDraft)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.border))
            Button(action: sendDraft) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: sendSize))
            }
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || chat.isThinking)
            .accessibilityLabel("Send")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
    }

    private func sendDraft() {
        let text = draft
        draft = ""
        Task { await chat.send(text) }
    }

    // MARK: Without Apple Intelligence

    private func unavailable(_ reason: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("The assistant needs AI turned on", systemImage: "sparkles")
                .font(.headline)
            Text(reason)
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
            if !firstQuestion.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("You asked")
                        .font(.caption.bold())
                        .foregroundStyle(Theme.ink2)
                    Text(firstQuestion)
                }
                .card()
            }
            Text("You can turn on Career Pilot’s cloud AI in Profile → Where your AI runs. It works on any iPhone.")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            Text("Everything else in the app works without it: Home shows today’s plan, Jobs shows who to follow up with, and Interview has practice questions.")
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// One suggestion from the assistant: nothing happens until it's tapped, and it can be undone.
struct ProposedActionButton: View {
    let action: ProposedAction
    let store: CareerStore
    @State private var undo: (() -> Bool)?
    /// Undo was tapped but the job had work added since, so it was kept.
    @State private var kept = false
    @State private var done = false
    @State private var dismissed = false

    var body: some View {
        if !dismissed {
            HStack(spacing: 8) {
                if done {
                    Label("Done", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(Theme.kept)
                    Text(kept ? "Kept: you’ve added to it since" : action.label).font(.footnote).foregroundStyle(Theme.ink2).lineLimit(2)
                    Spacer(minLength: 0)
                    if let undo {
                        Button("Undo") {
                            if undo() { done = false } else { kept = true }
                            self.undo = nil
                        }
                            .font(.footnote.weight(.semibold))
                            .frame(minHeight: 44)
                    }
                } else {
                    Button {
                        undo = AssistantActions.perform(action, store: store)
                        done = undo != nil
                        if undo == nil { dismissed = true }
                    } label: {
                        Label(action.label, systemImage: "plus.circle")
                            .multilineTextAlignment(.leading)
                            .frame(minHeight: 44, alignment: .leading)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityHint("Only happens if you tap. You can undo it.")
                    Button {
                        dismissed = true
                    } label: {
                        Image(systemName: "xmark").frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("No thanks")
                }
            }
            .padding(.trailing, 32)
        }
    }
}
