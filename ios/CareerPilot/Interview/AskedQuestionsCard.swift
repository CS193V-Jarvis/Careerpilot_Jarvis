import SwiftUI

// Interview tab → "Questions you were asked": real questions from your debriefs (DebriefSheet.swift),
// newest first, to practice. Tick one once you've practiced it; a long press removes it.

struct AskedQuestionsCard: View {
    @Environment(CareerStore.self) private var store
    @State private var showingAll = false
    private let preview = 5

    var body: some View {
        let all = store.askedQuestions
        let shown = showingAll ? all : Array(all.prefix(preview))
        VStack(alignment: .leading, spacing: 12) {
            Text("From your debriefs. Practice them out loud: the same questions often come up again.")
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(shown) { q in
                Button {
                    store.setAskedPracticed(q.id, !q.practiced)
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: q.practiced ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(q.practiced ? Theme.kept : Theme.ink2)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(q.text).foregroundStyle(Theme.ink).multilineTextAlignment(.leading)
                            Text("\(q.company) · \(q.date.formatted(.dateTime.month(.abbreviated).day()))")
                                .font(.caption)
                                .foregroundStyle(Theme.ink2)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(q.practiced ? "Practiced" : "Not practiced yet")
                .accessibilityHint("Marks it practiced")
                .contextMenu {
                    Button("Remove", systemImage: "trash", role: .destructive) { store.removeAskedQuestion(q.id) }
                }
            }
            if all.count > preview {
                Button(showingAll ? "Show fewer" : "Show all \(all.count)") { withAnimation { showingAll.toggle() } }
                    .frame(minHeight: 44)
            }
        }
        .card()
    }
}
