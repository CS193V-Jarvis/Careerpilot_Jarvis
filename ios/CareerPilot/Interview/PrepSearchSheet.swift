import SwiftUI

// "Find prep online" for one interview round: Career Pilot's cloud AI searches a short list of
// trusted sites (server/agent/src/sources.ts) and sums up how to prepare, with a numbered source
// and a label ("Career guide", "Interview reports from candidates"…) for each tip.
// Only the company, role and round name are sent.

struct PrepSearchSheet: View {
    let company: String
    let role: String
    let round: String
    /// Adds the tips and questions (as plain text) to the round's notes.
    let onAddToNotes: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var state: LoadState = .idle
    @State private var added = false

    private enum LoadState {
        case idle, loading, failed(String), ready(CloudAI.PrepAnswer)
    }

    var body: some View {
        NavigationStack {
            List {
                content
            }
            .navigationTitle("Prep: \(round)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .task { if case .idle = state, CloudAI.isOn { await load() } }
        }
    }

    @ViewBuilder
    private var content: some View {
        if !CloudAI.isOn {
            Section {
                Text("Finding prep online uses Career Pilot’s cloud AI. Turn it on in Profile → Where your AI runs.")
                Text("Only the company, role and round name are sent, never your profile.")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
        } else {
            switch state {
            case .idle, .loading:
                Section {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text("Searching trusted career sites for \(company)…")
                            .foregroundStyle(Theme.ink2)
                    }
                }
            case .failed(let message):
                Section {
                    Text(message)
                    Button("Try again") { Task { await load() } }
                }
            case .ready(let answer):
                ready(answer)
            }
        }
    }

    @ViewBuilder
    private func ready(_ answer: CloudAI.PrepAnswer) -> some View {
        if !answer.overview.isEmpty {
            Section("What to expect") { Text(answer.overview) }
        }
        if !answer.tips.isEmpty {
            Section("How to prepare") {
                ForEach(answer.tips, id: \.self) { item(item: $0, answer: answer) }
            }
        }
        if !answer.questions.isEmpty {
            Section("Questions they might ask") {
                ForEach(answer.questions, id: \.self) { item(item: $0, answer: answer) }
            }
        }
        Section {
            if answer.sources.isEmpty {
                Text("No trusted page matched, so this is general advice.")
                    .foregroundStyle(Theme.ink2)
            }
            ForEach(Array(answer.sources.enumerated()), id: \.offset) { n, source in
                if source.url.scheme == "https" {
                    Link(destination: source.url) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(n + 1). \(source.title)")
                                .foregroundStyle(Theme.ink)
                            Text("\(source.label) · \(source.url.host() ?? "")")
                                .font(.caption)
                                .foregroundStyle(Theme.ink2)
                        }
                    }
                }
            }
        } header: {
            Text("Sources")
        } footer: {
            Text("Searched only on a short list of trusted career sites. Candidates’ interview reports are their own experience and may be out of date. Check anything important with the recruiter.")
        }
        Section {
            Button(added ? "Added to your notes" : "Add to this round’s notes") {
                onAddToNotes(notesText(answer))
                added = true
            }
            .disabled(added)
        }
    }

    private func item(item: CloudAI.PrepAnswer.Item, answer: CloudAI.PrepAnswer) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(item.text)
            Text(item.source >= 1 && item.source <= answer.sources.count
                 ? "Source \(item.source) · \(answer.sources[item.source - 1].label)"
                 : "General advice")
                .font(.caption)
                .foregroundStyle(Theme.ink2)
        }
    }

    private func notesText(_ a: CloudAI.PrepAnswer) -> String {
        var lines = ["Prep (\(Date.now.formatted(date: .abbreviated, time: .omitted))):"]
        lines += a.tips.map { "• " + $0.text }
        if !a.questions.isEmpty { lines.append("Questions:"); lines += a.questions.map { "• " + $0.text } }
        return lines.joined(separator: "\n")
    }

    private func load() async {
        state = .loading
        do {
            state = .ready(try await CloudAI.prep(company: company, role: role, round: round))
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}
