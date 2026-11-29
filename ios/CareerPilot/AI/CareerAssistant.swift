import SwiftUI
#if canImport(FoundationModels)
import FoundationModels
#endif

// The AI career assistant on Home. It uses Career Pilot's cloud AI (the team's Hermes Agent,
// HermesAgent.swift) when the student has turned it on, and Apple Intelligence on the phone
// (free, private) otherwise or when the cloud AI fails.
//
// It knows your job search because the app hands it a short summary of your data when a chat
// starts (`assistantContext` below): your goal, applications and their stages, interviews,
// follow-ups due, today's top 3, skills and stories. It can't change anything or send anything;
// it suggests the next step and points you to the tab that does it.
//
// One chat keeps its conversation, so follow-up questions work ("and what about Fieldnote?").
// The on-device model remembers about 4,000 tokens; when a chat gets that long, it starts fresh.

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
                if let interview = app.interview, app.stage == .interview {
                    line += ", interview \(day(interview)) at \(interview.formatted(date: .omitted, time: .shortened))"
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
        lines.append("Interview questions practiced: \(practice.count) of \(CareerStore.questions.count).")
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
    }

    private(set) var messages: [Message] = []
    private(set) var isThinking = false
    let availability = CareerAI.availability

    /// Rebuilt from the store whenever a chat starts, so answers use the latest data.
    private var context: String
    /// The Apple Intelligence session (kept as AnyObject so this class works before iOS 26).
    @ObservationIgnored private var session: AnyObject?

    init(context: String) {
        self.context = context
    }

    private var instructions: String { AIPrompts.assistantInstructions(context: context) }

    func send(_ text: String) async {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isThinking else { return }
        messages.append(Message(role: .user, text: question))
        // A crisis message gets the fixed safety reply and never reaches the model (see CrisisSafety.swift).
        if CrisisSafety.isCrisis(question) {
            messages.append(Message(role: .assistant, text: CrisisSafety.reply))
            return
        }
        isThinking = true
        defer { isThinking = false }
        do {
            let answer = try await respond(to: question)
            messages.append(Message(role: .assistant, text: answer))
        } catch ChatError.tooLong {
            // Start a fresh conversation and try once more.
            session = nil
            messages.append(Message(role: .note, text: "This chat got long, so I started a fresh one."))
            do {
                messages.append(Message(role: .assistant, text: try await respond(to: question)))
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
    }

    private enum ChatError: Error { case tooLong, blocked, unavailable }

    private func respond(to question: String) async throws -> String {
        // Career Pilot's cloud AI (Hermes), when it's on. It gets the chat so far, so follow-ups work.
        if HermesAgent.isOn {
            let history = messages.compactMap { message -> HermesAgent.ChatMessage? in
                switch message.role {
                case .user: HermesAgent.ChatMessage(role: "user", content: message.text)
                case .assistant: HermesAgent.ChatMessage(role: "assistant", content: message.text)
                case .note: nil
                }
            }
            do {
                return try await HermesAgent.assistant(context: context, messages: history)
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

    @Environment(\.dismiss) private var dismiss
    /// The send button grows with the Text Size setting, like the text next to it.
    @ScaledMetric(relativeTo: .title) private var sendSize: CGFloat = 34
    @State private var chat: AssistantChat
    @State private var draft = ""
    @FocusState private var typing: Bool

    private let ideas = ["How’s my job search going?", "What should I do today?",
                         "Help me prep for my next interview", "Who should I follow up with?"]

    init(firstQuestion: String, store: CareerStore) {
        self.firstQuestion = firstQuestion
        self.store = store
        _chat = State(initialValue: AssistantChat(context: store.assistantContext))
    }

    var body: some View {
        NavigationStack {
            Group {
                if case .unavailable(let reason) = chat.availability {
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
                    Button("Done") { dismiss() }
                }
                if !chat.messages.isEmpty {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("New chat") { chat.startOver(context: store.assistantContext) }
                            .disabled(chat.isThinking)
                    }
                }
            }
        }
        .task {
            if chat.messages.isEmpty, case .available = chat.availability, !firstQuestion.isEmpty {
                await chat.send(firstQuestion)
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
            AILabel(text: HermesAgent.isOn ? "Career Pilot cloud AI · Hermes" : "Apple Intelligence · on your iPhone")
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
            .accessibilityLabel("Career Pilot: \(message.text)")
        case .note:
            Text(message.text)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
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
