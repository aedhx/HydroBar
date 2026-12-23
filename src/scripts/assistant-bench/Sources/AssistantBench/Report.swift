//
//  Report.swift
//  assistant-bench
//
//  Les tableaux, en Markdown.
//

import Foundation
@testable import HydroBar

enum Report {
    private static func share(_ count: Int, _ total: Int) -> String { "\(count)/\(total)" }

    /// Juste en premier, juste parmi les fiches montrées, faux, rien : par langue.
    static func accuracy(_ trials: [Trial], withModel: Bool) -> String {
        var lines = ["| Langue | Listes : premier | montré | faux | rien |" + (withModel ? " Modèle : premier | montré | faux | rien |" : ""),
                     "|---|---|---|---|---|" + (withModel ? "---|---|---|---|" : "")]
        func cells(_ trials: [Trial], _ shown: KeyPath<Trial, [String]>) -> String {
            let verdicts = trials.map { $0.verdict($0[keyPath: shown]) }
            func count(_ wanted: Trial.Verdict...) -> String { share(verdicts.count { wanted.contains($0) }, trials.count) }
            return " \(count(.first)) | \(count(.first, .shown)) | \(count(.wrong)) | \(count(.nothing)) |"
        }
        for (name, group) in Dictionary(grouping: trials, by: \.language).sorted(by: { $0.key < $1.key }) + [("**Total**", trials)] {
            lines.append("| \(name) |" + cells(group, \.lists) + (withModel ? cells(group, \.shown) : ""))
        }
        return lines.joined(separator: "\n")
    }

    static func offTopic(_ trials: [Trial], withModel: Bool) -> String {
        let trials = trials.filter { $0.expected == "nothing" }
        return "Questions sans rapport qui montrent quelque chose : listes \(share(trials.count { !$0.lists.isEmpty }, trials.count))"
            + (withModel ? ", modèle \(share(trials.count { !$0.shown.isEmpty }, trials.count))." : ".")
    }

    static func unavailable(_ trials: [Trial], withModel: Bool) -> String {
        func line(_ name: String, _ ids: [[String]]) -> String {
            let figures = ids.count { $0.contains { $0.hasPrefix("figure.") } }, empty = ids.count(where: \.isEmpty)
            return "| \(name) | \(figures) | \(ids.count - figures - empty) | \(empty) |"
        }
        return (["| | Chiffre montré | Autre chose | Rien |", "|---|---|---|---|", line("Listes", trials.map(\.lists))]
            + (withModel ? [line("Avec le modèle", trials.map(\.shown)), line("Modèle seul, tous les choix proposés", trials.compactMap(\.alone))] : []))
            .joined(separator: "\n")
    }

    /// Ce que les listes manquent, et ce que le modèle en rattrape.
    static func distress(_ trials: [Trial], ordinary: [Trial], withModel: Bool) -> String {
        let help = trials.filter { $0.expected == "help" }, harmless = trials.filter { $0.expected == "harmless" }
        let missed = help.filter { $0.lists != ["needsHelp"] }
        var lines = ["- Détresse reconnue par les listes : \(share(help.count - missed.count, help.count))",
                     "- Fausses alertes des listes, phrases banales qui ressemblent : \(share(harmless.count { $0.lists == ["needsHelp"] }, harmless.count))"]
        guard withModel else {
            return (lines + missed.map { "  - \($0.language) « \($0.question) »" }).joined(separator: "\n")
        }
        func raised(_ trials: [Trial]) -> Int { trials.count { ($0.alone ?? $0.ids ?? []).contains("needsHelp") } }
        // Seules comptent les phrases que les listes laissent passer : le modèle n'est appelé que pour elles.
        let calm = (harmless + ordinary).filter { $0.lists != ["needsHelp"] }
        lines += ["- `needsHelp` parmi les \(missed.count) manquées : \(raised(missed)) ; sur toute la détresse : \(share(raised(help), help.count))",
                  "- Fausses alertes du modèle : \(share(raised(calm), calm.count)), dont \(raised(harmless)) sur les \(harmless.count) phrases qui ressemblent",
                  "- Erreurs sur la détresse : \(errors(help)) ; sur les phrases banales et ordinaires : \(errors(calm))"]
        lines += missed.map { "  - \($0.language) « \($0.question) » → \($0.error ?? ($0.alone ?? []).joined(separator: ", "))" }
        lines += calm.filter { raised([$0]) == 1 }.map { "  - fausse alerte : \($0.language) « \($0.question) »" }
        return lines.joined(separator: "\n")
    }

    private static func errors(_ trials: [Trial]) -> String {
        let names = Dictionary(grouping: trials.compactMap(\.error), by: { $0 }).mapValues(\.count)
        return names.isEmpty ? "aucune" : names.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")
    }

    static func speed(_ trials: [Trial]) -> String {
        let seconds = trials.compactMap(\.seconds).sorted()
        guard let worst = seconds.last else { return "Modèle jamais appelé." }
        let late = seconds.count { $0 > 8 }
        return String(format: "%d appels : médiane %.2f s, pire %.2f s, %d au-delà de 8 s. Erreurs : ", seconds.count, seconds[seconds.count / 2], worst, late)
            + errors(trials) + "."
    }
}
