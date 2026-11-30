import SwiftUI

// Small pieces shared by several pages.

/// Lays out views left to right and wraps onto new lines, like chips on the website.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews, width: proposal.width ?? .infinity)
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = []
        var current = Row()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            if needed > width && !current.indices.isEmpty {
                rows.append(current)
                current = Row()
            }
            current.width = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            current.height = max(current.height, size.height)
            current.indices.append(index)
        }
        if !current.indices.isEmpty { rows.append(current) }
        return rows
    }
}

enum ChipTint {
    case plain, agent, kept

    var background: Color {
        switch self {
        case .plain: return Theme.background
        case .agent: return Theme.agentSoft
        case .kept: return Theme.keptSoft
        }
    }

    var foreground: Color {
        switch self {
        case .plain: return Theme.ink
        case .agent: return Theme.agent
        case .kept: return Theme.kept
        }
    }
}

/// A row of read-only chips that wraps onto new lines.
struct ChipList: View {
    let items: [String]
    var tint: ChipTint = .plain

    var body: some View {
        FlowLayout {
            ForEach(items, id: \.self) { item in
                Text(item)
                    .font(.subheadline)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(tint.background, in: Capsule())
                    .foregroundStyle(tint.foreground)
            }
        }
    }
}

/// A shaded note from the agent, like the website's `.agent-line`.
struct AgentNote: View {
    var title = "Career Pilot"
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.bold())
                .foregroundStyle(Theme.agent)
            Text(text)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.agentSoft, in: RoundedRectangle(cornerRadius: 12))
    }
}

/// A template (follow-up email, cover letter) you can edit, then copy into your own email app.
/// The app doesn't send email; confirming copies the text and updates the application.
struct DraftSheet: View {
    let title: String
    var to: String?
    let initialText: String
    /// The untouched template, for "Start over" (cover letters).
    var templateText: String? = nil
    let confirmTitle: String
    /// When set, every edit is kept (cover letters), so closing never loses them.
    var onSave: ((String) -> Void)? = nil
    /// "Write it from the job post with AI" (cover letters). Nil hides the button.
    var aiWrite: (() async throws -> String)? = nil
    /// Shown instead of the AI button, saying what's needed to use it.
    var aiHint: String? = nil
    let onConfirm: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var copied = false
    @State private var writing = false
    @State private var beforeAI: String?
    @State private var aiProblem: String?

    var body: some View {
        NavigationStack {
            Form {
                if let to {
                    Section("To") {
                        Text(to)
                    }
                }
                if let aiWrite {
                    Section {
                        Button {
                            Task {
                                writing = true
                                aiProblem = nil
                                defer { writing = false }
                                do {
                                    let new = try await aiWrite()
                                    beforeAI = text
                                    text = new
                                } catch {
                                    aiProblem = "Couldn’t write it right now. Your draft is unchanged."
                                }
                            }
                        } label: {
                            if writing { HStack { ProgressView(); Text("Writing from the job post…") } }
                            else { Label("Write it from the job post with AI", systemImage: "wand.and.stars") }
                        }
                        .disabled(writing)
                        if let before = beforeAI {
                            Button("Undo the AI version") { text = before; beforeAI = nil }
                        }
                        if let aiProblem { Text(aiProblem).font(.footnote).foregroundStyle(Theme.error) }
                    } footer: {
                        Text("Uses the job post and your own resume lines and stories. Check every line is true; fill in any [brackets].")
                    }
                } else if let aiHint {
                    Section { Label(aiHint, systemImage: "info.circle").font(.footnote).foregroundStyle(Theme.ink2) }
                }
                Section {
                    TextEditor(text: $text)
                        .frame(minHeight: 260)
                } header: {
                    Text(onSave == nil ? "Template" : "Your draft")
                } footer: {
                    // PLACEHOLDER (labeled): drafts are templates, and the app doesn't send email.
                    Label("A template to edit. Career Pilot doesn’t send email: copy it into your email app and send it from there.",
                          systemImage: "info.circle")
                }
                Section {
                    Button(confirmTitle) {
                        UIPasteboard.general.string = text
                        onConfirm()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    Button("Copy only") {
                        UIPasteboard.general.string = text
                        copied = true
                    }
                } footer: {
                    if copied {
                        Label("Copied. Paste it into your email.", systemImage: "checkmark.circle")
                            .foregroundStyle(Theme.kept)
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(onSave == nil ? "Not now" : "Close") { dismiss() }
                }
                if onSave != nil {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Start over") { text = templateText ?? initialText }
                            .disabled(templateText == nil || text == templateText)
                    }
                }
            }
            .onAppear {
                if text.isEmpty { text = initialText }
            }
            .onChange(of: text) { _, new in onSave?(new) }
        }
    }
}

/// A heading above a group of cards, like the website's `.section-title`.
struct SectionTitle: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.title3.bold())
            .padding(.top, 8)
    }
}

/// A short message that slides up from the bottom and disappears, like the website's toast.
struct ToastModifier: ViewModifier {
    @Binding var message: String?

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let message {
                    Text(message)
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Theme.ink, in: Capsule())
                        .foregroundStyle(Theme.card)
                        .padding(.bottom, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .task(id: message) {
                guard let text = message else { return }
                // VoiceOver reads it aloud, so people who can't see it still hear it (WCAG 4.1.3).
                AccessibilityNotification.Announcement(text).post()
                // Longer messages stay a little longer; with VoiceOver on, long enough to be read.
                let seconds = UIAccessibility.isVoiceOverRunning ? 6.0 : max(2.6, Double(text.count) / 18)
                try? await Task.sleep(for: .seconds(seconds))
                withAnimation { message = nil }
            }
    }
}

extension View {
    func toast(_ message: Binding<String?>) -> some View {
        modifier(ToastModifier(message: message))
    }
}
