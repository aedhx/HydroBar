//
//  KnowledgeIndex.swift
//  HydroBarCore
//
//  Les fiches proches d'une question, par listes de mots, quand le modèle
//  est absent, trop lent ou sans choix. Rien ne correspond : aucune fiche,
//  plutôt qu'une fiche au hasard.
//

import Foundation

enum KnowledgeIndex {
    /// Les règles d'une fiche : « a|b + c|d », un mot de chaque groupe, dans n'importe quel ordre.
    struct Topic {
        /// Le sujet même de la fiche : 3 points par règle.
        let strong: [String]
        /// Un mot du même domaine : 1 point.
        let weak: [String]
        /// Un de ces mots : la question parle d'autre chose.
        let unless: String
        /// Ces expressions ne comptent pas, mais le reste de la phrase, si :
        /// « l'eau chaude » n'est pas la chaleur, « l'eau chaude quand il fait chaud », si.
        let apart: String

        init(_ strong: String..., weak: [String] = [], unless: String = "", apart: String = "") {
            (self.strong, self.weak, self.unless, self.apart) = (strong, weak, unless, apart)
        }
    }

    /// Les plus proches d'abord, dans la langue de l'app et en anglais ; à
    /// égalité, dans l'ordre des fiches.
    static func closest(to text: AssistantText, limit: Int = Assistant.maxCards) -> [KnowledgeCard.ID] {
        let tables = [topics[text.language], text.language == "en" ? nil : topics["en"]].compactMap { $0 }
        func score(_ card: KnowledgeCard.ID) -> Int {
            // La meilleure des deux langues : un mot commun ne compte pas double.
            tables.compactMap { $0[card] }.filter { !matches($0.unless, in: text) }.map { topic in
                let apart = topic.apart.split(separator: "|").flatMap { text.places(of: .init(String($0), language: text.language)) }
                return 3 * topic.strong.count { matches($0, in: text, apart: apart) } + topic.weak.count { matches($0, in: text, apart: apart) }
            }.max() ?? 0
        }
        return KnowledgeCard.all.enumerated().map { (id: $0.element.id, rank: $0.offset, score: score($0.element.id)) }
            .filter { $0.score > 0 }
            .sorted { ($1.score, $0.rank) < ($0.score, $1.rank) }
            .prefix(max(limit, 0)).map(\.id)
    }

    /// Une règle vide ne correspond à rien.
    private static func matches(_ rule: String, in text: AssistantText, apart: [Range<Int>] = []) -> Bool {
        rule.components(separatedBy: " + ").allSatisfy { group in
            group.split(separator: "|").contains { word in
                text.places(of: .init(String(word), language: text.language)).contains { place in
                    !apart.contains { $0.lowerBound <= place.lowerBound && place.upperBound <= $0.upperBound }
                }
            }
        }
    }
}
