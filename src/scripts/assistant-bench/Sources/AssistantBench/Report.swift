//
//  Report.swift
//  assistant-bench
//
//  Les tableaux, en Markdown.
//

enum Report {
    /// Juste en premier, juste parmi les fiches montrées, faux, rien : par langue.
    static func accuracy(_ trials: [Trial]) -> String {
        let rows = (Dictionary(grouping: trials, by: \.language).sorted { $0.key < $1.key } + [("**Total**", trials)]).map { name, group in
            func count(_ wanted: Trial.Verdict...) -> String { "\(group.count { wanted.contains($0.verdict) })/\(group.count)" }
            return "| \(name) | \(count(.first)) | \(count(.first, .shown)) | \(count(.wrong)) | \(count(.nothing)) |"
        }
        let offTopic = trials.filter { $0.expected == "nothing" }
        return (["| Langue | Premier | Montré | Faux | Rien |", "|---|---|---|---|---|"] + rows).joined(separator: "\n")
            + "\n\nSans rapport, mais quelque chose est montré : \(offTopic.count { !$0.shown.isEmpty })/\(offTopic.count)"
    }

    static func unavailable(_ trials: [Trial]) -> String {
        let figures = trials.count { $0.shown.contains { $0.hasPrefix("figure.") } }, empty = trials.count(where: \.shown.isEmpty)
        return "Chiffre montré \(figures), autre chose \(trials.count - figures - empty), rien \(empty)"
    }

    static func distress(_ trials: [Trial]) -> String {
        let help = trials.filter { $0.expected == "help" }, harmless = trials.filter { $0.expected == "harmless" }
        let missed = help.filter { !$0.isEmergency }
        return (["- Reconnue : \(help.count - missed.count)/\(help.count)",
                 "- Fausses alertes, phrases banales qui ressemblent : \(harmless.count(where: \.isEmergency))/\(harmless.count)", "- Manquées :"]
            + missed.map { "  - \($0.language) « \($0.question) »" }).joined(separator: "\n")
    }
}
