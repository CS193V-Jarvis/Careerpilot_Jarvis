import Foundation

// Company research (the server's prep search, on its list of trusted sites), saved per job in
// CareerStore.companyResearch so the interview coach and the interview agent share one search.
// Only the company, role and round name are sent: nothing about the student.

extension CloudAI.PrepAnswer {
    init(_ r: CompanyResearch) {
        self.init(overview: r.overview,
                  tips: r.tips.map { .init(text: $0.text, source: $0.source) },
                  questions: r.questions.map { .init(text: $0.text, source: $0.source) },
                  sources: r.sources.map { .init(title: $0.title, url: $0.url, label: $0.label) })
    }

    func research(round: String, found: Date) -> CompanyResearch {
        CompanyResearch(round: round, found: found, overview: overview,
                        tips: tips.map { .init(text: $0.text, source: $0.source) },
                        questions: questions.map { .init(text: $0.text, source: $0.source) },
                        sources: sources.map { .init(title: $0.title, url: $0.url, label: $0.label) })
    }
}

extension CompanyResearch {
    /// What the server's coach and interviewer prompts take (it fences it as web text).
    var context: CloudAI.CompanyPrep {
        .init(overview: overview, tips: tips.map(\.text), questions: questions.map(\.text))
    }
}

extension CareerStore {
    /// This job's company research: the saved one if it's recent (and, when `round` is given, for that
    /// round), otherwise a new search that's saved. Nil without the cloud AI, a company, or results.
    func research(for applicationID: String, round: String? = nil) async -> CompanyResearch? {
        guard let app = application(applicationID), !app.company.isEmpty else { return nil }
        if let saved = companyResearch[applicationID], saved.isFresh(Date()), round == nil || saved.round == round {
            return saved
        }
        guard CloudAI.isOn else { return companyResearch[applicationID] }
        let searchRound = round ?? prepRound(for: app)?.name ?? "Interview"
        guard let found = try? await CloudAI.prep(company: app.company, role: app.role.isEmpty ? "intern" : app.role, round: searchRound),
              !(found.questions.isEmpty && found.tips.isEmpty && found.sources.isEmpty) else {
            return companyResearch[applicationID]
        }
        let research = found.research(round: searchRound, found: Date())
        companyResearch[applicationID] = research
        return research
    }
}
