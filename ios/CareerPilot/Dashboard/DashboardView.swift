import SwiftUI

// The Dashboard, rebuilt from the website's renderToday():
// greeting, AI career assistant, three stat cards, then today's next block,
// "Needs your attention" and today's top 3.

/// Which pop-up sheet is open, if any.
enum DashboardSheet: Identifiable {
    case ask(String)
    case focus(blockID: String)
    case followUp(applicationID: String)
    case brief(applicationID: String)
    case stuck(taskID: String)

    var id: String {
        switch self {
        case .ask(let question): return "ask-\(question)"
        case .focus(let id): return "focus-\(id)"
        case .followUp(let id): return "follow-\(id)"
        case .brief(let id): return "brief-\(id)"
        case .stuck(let id): return "stuck-\(id)"
        }
    }
}

struct DashboardView: View {
    @State private var store = CareerStore()
    @State private var sheet: DashboardSheet?
    @State private var question = ""
    @State private var toast: String?

    private let askIdeas = ["How’s my job search going?", "What are my top 3 today?", "I’m stuck on my cover letter"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                greeting
                assistantCard
                statCards
                Text("Today")
                    .font(.title3.bold())
                    .padding(.top, 8)
                nextUpCard
                if !store.attentionItems.isEmpty {
                    attentionCard
                }
                topThreeCard
            }
            .padding(16)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.ink)
        .navigationTitle("Dashboard")
        .sheet(item: $sheet) { sheet in
            sheetContent(sheet)
        }
        .overlay(alignment: .bottom) { toastView }
        .task(id: toast) {
            guard toast != nil else { return }
            try? await Task.sleep(for: .seconds(2.6))
            withAnimation { toast = nil }
        }
    }

    // MARK: Greeting

    private var greeting: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Good morning, \(store.name)")
                .font(.title.bold())
            Text("Here’s where you stand in your career journey today.")
                .foregroundStyle(Theme.ink2)
        }
    }

    // MARK: AI career assistant

    private var assistantCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("AI career assistant", systemImage: "sparkles")
                .font(.headline)
                .foregroundStyle(Theme.agent)

            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Theme.ink2)
                TextField("What can I help you with?", text: $question)
                    .submitLabel(.send)
                    .onSubmit(ask)
                Button(action: ask) {
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.title2)
                }
                .accessibilityLabel("Ask")
            }
            .padding(10)
            .background(Theme.background, in: RoundedRectangle(cornerRadius: 12))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(askIdeas, id: \.self) { idea in
                        Button(idea) { sheet = .ask(idea) }
                            .buttonStyle(ChipStyle())
                    }
                }
            }
        }
        .card()
    }

    private func ask() {
        let text = question.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        sheet = .ask(text)
        question = ""
    }

    // MARK: Stat cards

    private var statCards: some View {
        let interviews = store.upcomingInterviews
        let goals = store.careerGoals.filter(\.inProgress)
        var nextInterview = "None scheduled yet"
        if let first = interviews.first, let date = first.interview {
            nextInterview = "Next: \(first.company), \(date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))"
        }
        return VStack(spacing: 10) {
            StatCard(label: "Active applications", number: store.activeApplications.count,
                     detail: "\(store.sentThisWeek) sent this week")
            StatCard(label: "Upcoming interviews", number: interviews.count, detail: nextInterview)
            StatCard(label: "Career goals in progress", number: goals.count,
                     detail: goals.first?.title ?? "All goals reached")
        }
    }

    // MARK: Next up

    @ViewBuilder
    private var nextUpCard: some View {
        if let block = store.nextBlock {
            VStack(alignment: .leading, spacing: 8) {
                Text("Next up")
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Theme.agentSoft, in: Capsule())
                    .foregroundStyle(Theme.agent)
                Text(block.start.formatted(date: .omitted, time: .shortened))
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text(block.title)
                    .font(.headline)
                Text("\(block.minutes) min")
                    .foregroundStyle(Theme.ink2)
                FirstStepBox(text: block.firstStep)
                HStack {
                    Button("Start") { sheet = .focus(blockID: block.id) }
                        .buttonStyle(.borderedProminent)
                    Button("Done") {
                        store.markDone(block.id)
                        show("Kept. Nice work.")
                    }
                    .buttonStyle(.bordered)
                    Button("Can’t today") {
                        store.moveToTomorrow(block.id)
                        show("Moved to tomorrow at 6pm.")
                    }
                    .foregroundStyle(Theme.ink2)
                }
                .padding(.top, 4)
            }
            .card()
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Text("Nothing else on the calendar today.")
                    .font(.headline)
                Text("Rest counts too.")
                    .foregroundStyle(Theme.ink2)
            }
            .card()
        }
    }

    // MARK: Needs your attention

    private var attentionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Needs your attention")
                .font(.headline)
            ForEach(store.attentionItems) { item in
                HStack(alignment: .top, spacing: 10) {
                    Circle()
                        .fill(Theme.agent)
                        .frame(width: 8, height: 8)
                        .padding(.top, 6)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(item.text)
                        attentionButton(for: item)
                    }
                }
            }
        }
        .card()
    }

    private func attentionButton(for item: AttentionItem) -> some View {
        let title: String
        switch item.action {
        case .followUp: title = "Draft follow-up"
        case .brief: title = "Open brief"
        case .coverLetter: title = "Draft cover letter"
        }
        return Button(title) {
            switch item.action {
            case .followUp: sheet = .followUp(applicationID: item.applicationID)
            case .brief: sheet = .brief(applicationID: item.applicationID)
            case .coverLetter: show("Cover letters arrive with the Resume tab.")
            }
        }
        .buttonStyle(ChipStyle())
    }

    // MARK: Today's top 3

    private var topThreeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today’s top 3")
                .font(.headline)
            if store.topThree.isEmpty {
                Text("No top 3 yet.")
                    .foregroundStyle(Theme.ink2)
            }
            ForEach(store.topThree) { task in
                HStack(spacing: 10) {
                    Button {
                        withAnimation { store.toggle(task.id) }
                    } label: {
                        Image(systemName: task.done ? "checkmark.circle.fill" : "circle")
                            .font(.title2)
                            .foregroundStyle(task.done ? Theme.kept : Theme.ink2)
                    }
                    .accessibilityLabel(task.done ? "Reopen: \(task.title)" : "Finish: \(task.title)")
                    Text(task.title)
                        .strikethrough(task.done)
                        .foregroundStyle(task.done ? Theme.ink2 : Theme.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if !task.done {
                        Button("I’m stuck") { sheet = .stuck(taskID: task.id) }
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink2)
                    }
                }
            }
        }
        .card()
    }

    // MARK: Sheets and toast

    @ViewBuilder
    private func sheetContent(_ sheet: DashboardSheet) -> some View {
        switch sheet {
        case .ask(let question):
            AskSheet(question: question)
        case .focus(let blockID):
            if let block = store.blocks.first(where: { $0.id == blockID }) {
                FocusSheet(block: block) {
                    store.markDone(blockID)
                    show("Kept. Nice work.")
                }
            }
        case .followUp(let applicationID):
            if let app = store.application(applicationID) {
                FollowUpSheet(application: app, name: store.name) {
                    store.markFollowUpSent(applicationID)
                    show("Follow-up to \(app.company) marked as sent.")
                }
            }
        case .brief(let applicationID):
            if let app = store.application(applicationID) {
                BriefSheet(application: app)
            }
        case .stuck(let taskID):
            if let task = store.topThree.first(where: { $0.id == taskID }) {
                StuckSheet(task: task)
            }
        }
    }

    @ViewBuilder
    private var toastView: some View {
        if let toast {
            Text(toast)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Theme.ink, in: Capsule())
                .foregroundStyle(Theme.card)
                .padding(.bottom, 12)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    private func show(_ message: String) {
        withAnimation { toast = message }
    }
}

// MARK: - Small pieces

struct StatCard: View {
    let label: String
    let number: Int
    let detail: String

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            Spacer()
            Text("\(number)")
                .font(.system(size: 34, weight: .bold, design: .rounded))
        }
        .card()
    }
}

struct FirstStepBox: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("First step, 2 minutes")
                .font(.caption.bold())
                .foregroundStyle(Theme.agent)
            Text(text)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.agentSoft, in: RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    NavigationStack {
        DashboardView()
    }
}
