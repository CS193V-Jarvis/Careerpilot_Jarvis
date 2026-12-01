import SwiftUI

// "Where your AI runs" on Profile: the student picks Apple Intelligence (on the phone, nothing
// leaves it) or Career Pilot's cloud AI (Claude through the team's server, CloudAI.swift).
//
// Consent: the cloud AI is off until the student turns it on here. Turning it on first shows
// exactly what is sent, what isn't, and where it goes, and asks them to confirm. They can turn
// it off any time; the app then goes back to Apple Intelligence. The choice is saved on this
// phone only (UserDefaults, CloudAI.consentKey).
//
// Keep the "Sent" and "Not sent" lists matching what server/agent actually receives
// (CloudAI.swift, JobAgents.swift, CareerStore.assistantContext) and what AI-CONSENT.md says.
// Each line names the feature first, so it's clear what goes where (#195). "What's sent" shows the
// same lists any time after the cloud AI is on.

struct AIPrivacyCard: View {
    @AppStorage(CloudAI.consentKey) private var cloudOn = false
    @State private var confirming = false
    @State private var showingWhatsSent = false

    /// Markdown: the feature in bold, then what it sends.
    static let sent = [
        "**Assistant, Today’s focus and suggested tasks:** your goal and headline, target roles, industries, interests and skills, your applications and interview times, this week’s application and follow-up counts and goals, today’s tasks, your next time block, your interview story titles, how many practice questions you’ve done, and the whole chat so far (also a saved chat you reopen)",
        "**Events:** your interests and the event you open",
        "**Job posts you add,** to read them, make interview questions or find interview prep: the post, company, role and round, and nothing about you",
        "**Mock interview:** your answers, the role and its job post. Your stories and resume lines only when you tap Help me answer",
        "**Interview coach:** your answers, the question, the role and its job post, your stories and resume lines, and what you’re working on",
        "**Tailoring, cover letters and line rewrites,** when you ask: your summary, resume lines, skills and education, the job post, and what you learned in coffee chats at that company, with your contacts’ names, your name, emails and phone numbers taken out",
    ]
    static let notSent = [
        "Your name, anywhere it appears (it’s replaced with “the student” on your phone first), email or password",
        "Your city, or where you are",
        "The names of people you meet for coffee chats, and any recordings",
        "Your coaching scores, and what Career Pilot remembers from Discover",
        "Your saved cover letters, and your resume and stories unless a feature above uses them",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            option(selected: !cloudOn, title: "On this iPhone", subtitle: "Apple Intelligence", icon: "iphone") {
                cloudOn = false
            }
            option(selected: cloudOn, title: "Career Pilot cloud AI", subtitle: "Claude by Anthropic, through our server", icon: "cloud") {
                if !cloudOn { confirming = true }
            }
            Divider()
            if cloudOn {
                Text("Claude writes the answers. Each feature sends only what it needs, never your name.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                Button("What’s sent") { showingWhatsSent = true }
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
            } else {
                Text(onPhoneStatus)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .card()
        .sheet(isPresented: $confirming) { detailsSheet(turningOn: true) }
        .sheet(isPresented: $showingWhatsSent) { detailsSheet(turningOn: false) }
    }

    private var onPhoneStatus: String {
        switch CareerAI.appleAvailability {
        case .available:
            "Nothing leaves your phone. Answers are written by Apple Intelligence on this iPhone, and work offline."
        case .unavailable(let reason):
            "Nothing leaves your phone. \(reason) Until then, the AI parts of the app stay hidden."
        }
    }

    private func option(selected: Bool, title: String, subtitle: String, icon: String,
                        action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .frame(width: 28)
                    .foregroundStyle(Theme.agent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.body.weight(.semibold))
                    Text(subtitle).font(.footnote).foregroundStyle(Theme.ink2)
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? Theme.agent : Theme.ink2)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// What's sent, what isn't, and where it goes. Turning on: with Turn on / Keep it on my iPhone.
    /// Afterwards ("What's sent"): the same lists, with Done.
    private func detailsSheet(turningOn: Bool) -> some View {
        NavigationStack {
            List {
                if turningOn {
                    Section {
                        Text("Here’s exactly what leaves your phone when you use each AI feature.")
                    }
                }
                Section("Sent to the AI, only when you use that feature") {
                    ForEach(Self.sent, id: \.self) { item in
                        Label { Text(LocalizedStringKey(item)) } icon: { Image(systemName: "arrow.up.circle") }
                    }
                }
                Section("Never sent to the AI") {
                    ForEach(Self.notSent, id: \.self) { Label($0, systemImage: "lock") }
                }
                Section("Where it goes") {
                    Label("Our server (Neon, in the US) checks you’re signed in, using the same sign-in as the rest of the app.", systemImage: "server.rack")
                    Label("Claude, an AI model made by Anthropic, writes the answer. Under Anthropic’s API terms, it isn’t used to train their models, and it’s deleted within 30 days.", systemImage: "cloud")
                    Label("We don’t store your questions or the answers. We count how many requests you make each hour.", systemImage: "number")
                }
                Section {
                    Text("You can switch back to “On this iPhone” here any time.")
                        .foregroundStyle(Theme.ink2)
                }
            }
            .navigationTitle(turningOn ? "Use the cloud AI?" : "What’s sent")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if turningOn {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Keep it on my iPhone") { confirming = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Turn on") {
                            cloudOn = true
                            confirming = false
                        }
                        .bold()
                    }
                } else {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { showingWhatsSent = false }
                    }
                }
            }
        }
        .presentationDetents([.large])
    }
}
