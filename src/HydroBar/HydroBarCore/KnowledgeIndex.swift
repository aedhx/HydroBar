//
//  KnowledgeIndex.swift
//  HydroBarCore
//
//  Les fiches proches d'une question, par listes de mots : elles répondent
//  seules sans modèle, et sont les notes du modèle sinon. Rien ne correspond :
//  aucune fiche, plutôt qu'une fiche au hasard.
//

import Foundation

enum KnowledgeIndex {
    /// Les règles d'une fiche : « a|b + c|d », un mot de chaque groupe, dans n'importe quel ordre.
    struct Topic {
        /// Le sujet même de la fiche : 3 points par règle.
        let strong: [String]
        /// Un mot du même domaine : 1 point.
        let weak: [String]

        init(_ strong: String..., weak: [String] = []) {
            (self.strong, self.weak) = (strong, weak)
        }
    }

    /// Les plus proches d'abord, dans la langue de l'app et en anglais ; à
    /// égalité, dans l'ordre des fiches.
    /// - Parameter cards: celles que l'on peut montrer.
    static func closest(to text: AssistantText, among cards: [KnowledgeCard] = KnowledgeCard.all, limit: Int = 6) -> [KnowledgeCard.ID] {
        let tables = [topics[text.language], text.language == "en" ? nil : topics["en"]].compactMap { $0 }
        func score(_ card: KnowledgeCard.ID) -> Int {
            // La meilleure des deux langues : un mot commun ne compte pas double.
            tables.compactMap { $0[card] }.map { topic in
                3 * topic.strong.count { matches($0, in: text) } + topic.weak.count { matches($0, in: text) }
            }.max() ?? 0
        }
        return cards.enumerated().map { (id: $0.element.id, rank: $0.offset, score: score($0.element.id)) }
            .filter { $0.score > 0 }
            .sorted { ($1.score, $0.rank) < ($0.score, $1.rank) }
            .prefix(max(limit, 0)).map(\.id)
    }

    private static func matches(_ rule: String, in text: AssistantText) -> Bool {
        rule.components(separatedBy: " + ").allSatisfy { group in
            group.split(separator: "|").contains { text.contains(String($0)) }
        }
    }
}
