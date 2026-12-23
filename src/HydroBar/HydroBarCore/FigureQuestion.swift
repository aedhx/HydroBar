//
//  FigureQuestion.swift
//  HydroBarCore
//
//  « Combien ai-je bu hier ? » : la question porte sur un chiffre que l'app
//  connaît, et le code y répond lui-même. Prise pour une autre, elle
//  recevrait un chiffre exact à côté de la question : chaque mot doit être
//  compris, sinon nil.
//

import Foundation

/// Pour les réponses fixes : chiffres déjà arrondis et mis en forme dans l'unité de la personne.
struct AssistantFigures: Equatable, Sendable {
    var today, goal, remaining, yesterday: String
    /// Les 7 derniers jours, aujourd'hui compris (`HydrationStats.total(lastDays: 7)`),
    /// et non la semaine du calendrier : la phrase affichée le dit.
    var weekTotal: String
    /// Celle du tableau de bord sur 7 jours, au même chiffre près :
    /// `DashboardTotals.averageDailyMl` avec `DashboardQuery(period: .week)`,
    /// et non `HydrationStats.weekSummary`, qui divise toujours par 7.
    var dailyAverage: String
    /// « Sur N jours » : `DashboardTotals.eligibleDays`, à dire avec la moyenne.
    /// Les jours passés sans prise comptent, dès la première prise du journal ;
    /// aujourd'hui, seulement s'il a une prise. À 0 : « rien noté sur cette
    /// période », jamais une moyenne de zéro.
    var averageDays: Int
    var streakDays: Int
    /// Aujourd'hui, estimée ; nil : aucune boisson caféinée notée.
    var caffeineMg: Int?
}

enum FigureQuestion: String, CaseIterable, Sendable {
    /// `week` : les 7 derniers jours. La phrase affichée nomme toujours la
    /// période, même quand la question ne la dit pas.
    case today, remaining, yesterday, week, average, goal, streak, caffeine

    struct Words {
        /// « a|b + c|d + ?e|f » : un choix de chaque groupe, dans n'importe quel
        /// ordre ; un groupe précédé de « ? » peut manquer.
        let rules: [(FigureQuestion, [String])]
        /// Ce qui ne change pas le sens. Tout autre mot fait renoncer.
        let fillers: String
    }

    /// Dans la langue de l'app, puis en anglais, sans mélanger les deux.
    static func find(in text: AssistantText) -> FigureQuestion? {
        for language in text.language == "en" ? ["en"] : [text.language, "en"] {
            guard let words = words[language] else { continue }
            let reader = Reader(text, isSpaceless: AssistantText.isSpaceless(language))
            let fillers = reader.choices(words.fillers)
            let found = Set(words.rules.filter { rule in rule.1.contains { reader.understands($0, fillers: fillers) } }.map(\.0))
            if found.count == 1 { return found.first }
            // Deux chiffres à la fois : lequel ?
            if found.count > 1 { return nil }
        }
        return nil
    }

    private struct Reader {
        /// Des mots, ou des caractères en japonais et en chinois.
        let tokens: [String]
        let language: String
        let isSpaceless: Bool

        init(_ text: AssistantText, isSpaceless: Bool) {
            (language, self.isSpaceless) = (text.language, isSpaceless)
            tokens = Self.split(text.folded, isSpaceless: isSpaceless)
        }

        private static func split(_ folded: String, isSpaceless: Bool) -> [String] {
            isSpaceless ? folded.filter { $0.isLetter || $0.isNumber }.map(String.init)
                : folded.split { !($0.isLetter || $0.isNumber) }.map(String.init)
        }

        /// Les écritures d'un groupe, la plus longue d'abord.
        func choices(_ group: String) -> [[String]] {
            group.split(separator: "|")
                .map { Self.split(AssistantText.fold(String($0), language: language), isSpaceless: isSpaceless) }
                .sorted { $0.count > $1.count }
        }

        /// Chaque groupe trouvé, et rien d'autre que des mots neutres.
        func understands(_ rule: String, fillers: [[String]]) -> Bool {
            var rest: [String?] = tokens
            for group in rule.components(separatedBy: " + ") {
                let isOptional = group.hasPrefix("?")
                let isFound = choices(isOptional ? String(group.dropFirst()) : group).contains { remove($0, from: &rest) }
                if !isFound, !isOptional { return false }
            }
            for filler in fillers { while remove(filler, from: &rest) {} }
            return rest.allSatisfy { $0 == nil }
        }

        private func remove(_ wanted: [String], from tokens: inout [String?]) -> Bool {
            guard !wanted.isEmpty, tokens.count >= wanted.count else { return false }
            for start in 0...(tokens.count - wanted.count) where zip(tokens[start...], wanted).allSatisfy({ $0 == $1 }) {
                tokens.replaceSubrange(start..<(start + wanted.count), with: Array(repeating: nil, count: wanted.count))
                return true
            }
            return false
        }
    }
}
