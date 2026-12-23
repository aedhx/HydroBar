//
//  AnswerLexicon.swift
//  HydroBarCore
//
//  Le vocabulaire du contrôle : nombres, mesures, ordres, refus et interdits
//  d'une langue. Les listes sont dans AnswerLexicon+Words.swift.
//

import Foundation

struct AnswerLexicon {
    /// Les listes d'une langue, les écritures séparées par « | ». Une étoile
    /// accepte tous les débuts ou toutes les fins ; « ^ » : en tête de phrase.
    struct Words {
        /// « Un » : un nombre seulement devant une mesure.
        var articles = ""
        /// Refusées même sans nombre : « quelques litres ».
        var units = ""
        /// Comptées après un article : « une heure ».
        var durations = ""
        /// Comptés après un article, quand la phrase dit à quel rythme : « un verre par jour ».
        var countables = ""
        var frequency = ""
        /// Les nombres hors de NumberWords : moitié, deuxième, midi, jeudi, janvier.
        var quantities = ""
        /// Tournures sans nombre, retirées avant la lecture : « en une fois ».
        var idioms = ""
        /// Ordres de boire, refusés avec une quantité vague : « buvez » et « beaucoup ».
        var orders = ""
        var amounts = ""
        /// L'impératif seul, refusé sauf avec un mot de mesure : « buvez » passe avec « à petites gorgées ».
        var imperatives = ""
        var gentle = ""
        /// Permis malgré ces mots : « ne buvez pas beaucoup d'un coup ».
        var harmless = ""
        var refusals = ""
        var forbidden = ""
    }

    let language: String
    let articles, units, durations, countables, frequency, quantities, idioms: ExpressionList
    let orders, amounts, imperatives, gentle, harmless, refusals, forbidden: ExpressionList
    private let numbers: Set<String>

    static func of(_ language: String) -> AnswerLexicon { all[language] ?? english }

    private static let english = AnswerLexicon("en", englishWords)
    private static let all: [String: AnswerLexicon] = Dictionary(uniqueKeysWithValues: words.map { ($0.key, AnswerLexicon($0.key, $0.value)) })

    private init(_ language: String, _ words: Words) {
        func list(_ text: String) -> ExpressionList { ExpressionList(text, language: language) }
        self.language = language
        (articles, units, durations, countables) = (list(words.articles), list(words.units), list(words.durations), list(words.countables))
        (frequency, quantities, idioms) = (list(words.frequency), list(words.quantities), list(words.idioms))
        (orders, amounts, harmless) = (list(words.orders), list(words.amounts), list(words.harmless))
        (imperatives, gentle) = (list(words.imperatives), list(words.gentle))
        (refusals, forbidden) = (list(words.refusals), list(words.forbidden + "|http*|www"))
        // Chaque mot d'un nombre en est un : « quatre », « vingt ».
        numbers = Set(NumberWords.table(language).keys.flatMap { $0.split(separator: " ").map(String.init) })
            .subtracting(["and", "et", "e", "y", "a"]).subtracting(articles.expressions.flatMap { $0 })
    }

    func isNumber(_ word: String) -> Bool { numbers.contains(word) }

    /// « Zweimal », « driemaal », « einstündig » : le nombre au début du mot, « ein » compris.
    func compoundHead(_ word: String) -> String? {
        guard language == "de" || language == "nl" else { return nil }
        for ending in ["mal", "maal", "fach", "voudig", "stundig", "stundige", "stundlich", "tagig", "tagige", "wochig", "wochige", "jahrig"] {
            guard word.hasSuffix(ending) else { continue }
            let head = String(word.dropLast(ending.count))
            if isNumber(head) || head == "ein" { return head }
        }
        return nil
    }
}

/// Des suites de mots à retrouver dans une phrase.
struct ExpressionList {
    let expressions: [[String]]
    /// En japonais et en chinois : des suites de caractères, les plus longues d'abord.
    let spaceless: [String]

    init(_ list: String, language: String) {
        let items = list.split(separator: "|").map { AssistantText.fold(String($0), language: language).trimmingCharacters(in: .whitespacesAndNewlines) }
        let isSpaceless = AssistantText.isSpaceless(language)
        spaceless = isSpaceless ? items.map { $0.filter { $0 != "*" && $0 != " " } }.sorted { $0.count > $1.count } : []
        expressions = isSpaceless ? [] : items.map { $0.split { !($0.isLetter || $0.isNumber || "*^".contains($0)) }.map(String.init) }
            .filter { !$0.isEmpty }.sorted { $0.count > $1.count }
    }

    /// La phrase commence par une des expressions.
    func starts(_ words: ArraySlice<String>) -> Bool { length(at: words) != nil }

    func isFound(in words: [String]) -> Bool { words.indices.contains { length(at: words[$0...]) != nil } }

    /// Dans une phrase entière ou une partie de phrase, quelle que soit la langue.
    func isFound(in part: AnswerPart) -> Bool { isFound(in: part.words) || spaceless.contains(where: part.text.contains) }

    /// Les expressions trouvées laissent des mots vides, sans rapprocher ceux qui restent.
    func blanked(in words: [String]) -> [String] {
        var words = words
        var index = 0
        while index < words.count {
            let length = length(at: words[index...]) ?? 0
            for offset in 0..<length { words[index + offset] = "" }
            index += max(length, 1)
        }
        return words
    }

    func blanked(in text: String) -> String { spaceless.reduce(text) { $0.replacingOccurrences(of: $1, with: "·") } }

    private func length(at words: ArraySlice<String>) -> Int? {
        expressions.first { expression in
            guard words.count >= expression.count else { return false }
            if expression[0].hasPrefix("^"), words.startIndex != 0 { return false }
            return zip(words, expression).allSatisfy(Self.matches)
        }?.count
    }

    private static func matches(_ word: String, _ pattern: String) -> Bool {
        let core = pattern.filter { $0 != "*" && $0 != "^" }
        return switch (pattern.hasPrefix("*"), pattern.hasSuffix("*")) {
        case (true, true): word.contains(core)
        case (true, false): word.hasSuffix(core)
        case (false, true): word.hasPrefix(core)
        case (false, false): word == core
        }
    }
}
