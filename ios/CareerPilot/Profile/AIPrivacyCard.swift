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
// (CloudAI.swift, CareerStore.assistantContext) and what AI-CONSENT.md says.

struct AIPrivacyCard: View {
    @AppStorage(CloudAI.consentKey) private var cloudOn = false
    @State private var confirming = false

    static let sent = [
        "Your career goal, target roles, industries and interests",
        "Your skills, applications (company, role, stage, dates) and interview times",
        "Today’s tasks, your interview story titles and resume counts",
        "What you type to the assistant, and the event you open",
        "In a mock interview: your answers, and the role and its job post",
        "Only when you tap Help me answer, ask the AI to tailor a resume, or write a cover letter with AI: your story details, resume lines and summary (with the job post)",
    ]
    static let notSent = [
        "Your name (it’s removed on your phone first), email or password",
        "Your city, or where you are",
        "Your cover letters, and your resume and stories unless you ask for help with them",
        "Your coffee chat contacts, recordings, coaching scores and Discover history",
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
                Text("When you use an AI feature, the details it needs go to our server and to Claude, Anthropic’s AI model, to write the answer. Your name isn’t sent. We don’t keep your questions or answers; we only count requests per hour to stop abuse.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(onPhoneStatus)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .card()
        .sheet(isPresented: $confirming) { confirmSheet }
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

    private var confirmSheet: some View {
        NavigationStack {
            List {
                Section {
                    Text("To write an answer, Career Pilot’s cloud AI needs some of your job-search details. Here’s exactly what leaves your phone when you use an AI feature.")
                }
                Section("Sent to the AI, only when you use an AI feature") {
                    ForEach(Self.sent, id: \.self) { Label($0, systemImage: "arrow.up.circle") }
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
            .navigationTitle("Use the cloud AI?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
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
            }
        }
        .presentationDetents([.large])
    }
}
