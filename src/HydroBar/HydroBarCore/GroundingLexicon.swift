//
//  GroundingLexicon.swift
//  HydroBarCore
//
//  Ce que dit une phrase, au-delà de ses mots : négation, comparaison,
//  prudence. Les listes sont dans GroundingLexicon+Words.swift.
//

import Foundation

struct GroundingLexicon {
    /// Les listes d'une langue. Espaces dans `functions`, « | » ailleurs.
    struct Words {
        /// Les mots qui ne portent pas de sens à eux seuls, et ceux du sujet : eau, boire.
        var functions = ""
        var negation = ""
        /// Ce qui change le sens d'une phrase, un groupe par sens.
        var marks: [String] = []
        /// Tournures où ces mots ne disent rien : « tout comme », « mieux vaut ».
        var neutral = ""
        /// Devant ce à quoi l'on compare : « que », « than ».
        var than = ""
        /// La prudence : « peut », « certains », « un essai ».
        var careful = ""
        /// « Surtout », « c'est rare » : vaut prudence dans la réponse, sans être exigé quand la fiche le dit.
        var nuance = ""
        /// Ce que l'eau ou le café « ferait » : jamais toléré s'il n'est pas dans les fiches.
        var effects = ""
        var yes = ""
        var no = ""
        /// Ce qui parle de la personne…
        var person = ""
        /// … sauf ici : « si vous transpirez », « votre médecin ».
        var impersonal = ""
    }

    struct Sense {
        let isNegative, isCareful, isNuanced: Bool
        let marks: Set<Int>
        /// Les premiers mots après la négation, et après « que ».
        let denied, compared: Set<String>
    }

    let person, impersonal, effects: ExpressionList
    private let language: String
    private let functions: Set<String>
    private let marks: [ExpressionList]
    private let negation, neutral, than, careful, nuance, yes, no: ExpressionList

    static func of(_ language: String) -> GroundingLexicon { all[language] ?? english }

    private static let english = GroundingLexicon("en", englishWords)
    private static let all = Dictionary(uniqueKeysWithValues: words.map { ($0.key, GroundingLexicon($0.key, $0.value)) })

    private init(_ language: String, _ words: Words) {
        func list(_ text: String) -> ExpressionList { ExpressionList(text, language: language) }
        self.language = language
        functions = Set(AssistantText.fold(words.functions, language: language).split(whereSeparator: \.isWhitespace).map(String.init))
        (marks, negation, neutral) = (words.marks.map(list), list(words.negation), list(words.neutral))
        (than, careful, nuance) = (list(words.than), list(words.careful), list(words.nuance))
        (yes, no) = (list(words.yes), list(words.no))
        (person, impersonal, effects) = (list(words.person), list(words.impersonal), list(words.effects))
    }

    /// Les mots porteurs de sens ; en japonais et en chinois, les suites de deux caractères.
    func terms(_ part: AnswerPart) -> Set<String> {
        guard AssistantText.isSpaceless(language) else { return Set(part.words.filter(isTerm)) }
        var text = part.text
        for function in functions.sorted(by: { $0.count > $1.count }) { text = text.replacingOccurrences(of: function, with: " ") }
        let pairs = zip(text, text.dropFirst()).filter { pair in
            pair.0.isLetter && pair.1.isLetter && !(Self.isHiragana(pair.0) && Self.isHiragana(pair.1))
        }
        return Set(pairs.map { String([$0, $1]) })
    }

    private func isTerm(_ word: String) -> Bool {
        word.count > 2 && !functions.contains(word) && !([negation] + marks).contains { $0.isFound(in: [word]) }
    }

    private static func isHiragana(_ character: Character) -> Bool { character.unicodeScalars.first.map { (0x3041...0x309F).contains($0.value) } ?? false }

    func sense(_ part: AnswerPart) -> Sense {
        let words = neutral.blanked(in: part.words)
        let clean = AnswerPart(words: words, text: neutral.blanked(in: part.text))
        let found = Set(marks.indices.filter { marks[$0].isFound(in: clean) })
        return Sense(isNegative: negation.isFound(in: clean), isCareful: careful.isFound(in: part), isNuanced: nuance.isFound(in: part), marks: found,
                     denied: terms(after: negation, in: words, count: 3),
                     compared: found.isEmpty ? [] : compared(in: clean))
    }

    private func terms(after list: ExpressionList, in words: [String], count: Int) -> Set<String> {
        Set(words.indices.filter { list.starts(words[$0...]) }.flatMap { words[($0 + 1)...].filter(isTerm).prefix(count) })
    }

    /// Ce qui suit « que », l'eau comprise ; en japonais, ce qui précède « より ».
    private func compared(in part: AnswerPart) -> Set<String> {
        guard AssistantText.isSpaceless(language) else {
            return Set(part.words.indices.filter { than.starts(part.words[$0...]) }.compactMap { index in
                part.words[(index + 1)...].first { $0.count > 2 && !["les", "des", "the", "una", "das", "den", "het", "een"].contains($0) }
            })
        }
        return Set(than.spaceless.compactMap { word in
            guard let range = part.text.range(of: word) else { return nil }
            let pivot = language == "ja" ? part.text[..<range.lowerBound].last : part.text[range.upperBound...].first { $0 != "喝" }
            return pivot.map { String($0) }
        })
    }

    enum Lead { case yes, no }

    /// « Oui » ou « non » dans la première phrase ; nil : ni l'un ni l'autre.
    func lead(_ raw: String) -> Lead? {
        guard let first = raw.split(separator: #/[.!?。！？\n]/#).first else { return nil }
        let clauses = AnswerPart.clauses(String(first), language: language)
        if clauses.contains(where: { isWhole($0, no) }) { return .no }
        return clauses.contains { yes.starts($0.words[...]) || isWhole($0, yes) } ? .yes : nil
    }

    private func isWhole(_ part: AnswerPart, _ list: ExpressionList) -> Bool {
        list.expressions.contains(part.words) || list.spaceless.contains(part.text)
    }
}
