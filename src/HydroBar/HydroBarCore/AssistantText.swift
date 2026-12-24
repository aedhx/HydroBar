//
//  AssistantText.swift
//  HydroBarCore
//
//  Une phrase tapée ou dictée, prête à être comparée à des listes de mots :
//  sans majuscules, sans accents, une seule écriture par caractère. Rien n'en
//  est gardé ni journalisé.
//

import Foundation

struct AssistantText: Equatable {
    /// Langue de l'app, sans la région : "fr", "ja", "zh-Hans"…
    let language: String
    /// Les mots de la phrase ; vides en japonais et en chinois, qui n'ont pas d'espaces.
    let words: [String]
    let folded: String
    /// Chaque mot et ses écritures possibles ; en japonais et en chinois, les seuls mots latins.
    private var spelledWords: [[String]]
    private let accentedWords: [[String]]
    /// La phrase sans espaces, en japonais et en chinois.
    private let characters: [Character]
    /// Où commence un mot (ou un caractère) par sa première lettre : des milliers d'expressions se cherchent vite.
    private let starts: [Character: [Int]]
    private var wordStarts: [Character: [Int]]

    init(_ raw: String, language: String) {
        self.language = Self.baseLanguage(language)
        folded = Self.fold(raw, language: self.language)
        let language = self.language
        let isSpaceless = Self.isSpaceless(language)
        words = isSpaceless ? [] : Self.split(folded)
        spelledWords = (isSpaceless ? Self.split(folded, asciiOnly: true) : words).map { Self.spellings(of: $0, language: language) }
        accentedWords = isSpaceless ? [] : Self.split(Self.accented(raw)).map { [$0] }
        characters = isSpaceless ? Array(Self.compact(folded)) : []
        var starts: [Character: [Int]] = [:]
        for (index, character) in characters.enumerated() { starts[character, default: []].append(index) }
        wordStarts = Self.firstLetters(spelledWords)
        self.starts = starts
    }

    /// Une expression cherchée, découpée une seule fois. Une étoile accepte
    /// toutes les fins d'un mot (« vomi* ») ou, devant, tous les débuts
    /// (« *tabletten », les mots composés allemands) ; un « = » initial tient compte des
    /// accents (« =bebé » n'est pas « bebe »). Une étoile seule vaut un mot, mais
    /// jamais le premier : « * va me tuer » ne trouverait rien.
    struct Expression {
        let source: String
        fileprivate let parts: [Part]
        fileprivate let isAccented, isSubstring: Bool
        /// En japonais et en chinois, les caractères cherchés.
        fileprivate let characters: [Character]

        init(_ source: String, language: String) {
            self.source = source
            isAccented = source.hasPrefix("=")
            let text = isAccented ? AssistantText.accented(String(source.dropFirst())) : AssistantText.fold(source, language: language)
            isSubstring = AssistantText.isSpaceless(language) && text.contains { !$0.isASCII }
            characters = isSubstring ? Array(AssistantText.compact(text)) : []
            parts = isSubstring ? [] : AssistantText.split(text, keeping: "*").map(Part.init)
        }

        fileprivate struct Part {
            let text: String
            let first: Character?
            let isOpenBefore, isOpenAfter: Bool

            init(_ raw: String) {
                (text, isOpenBefore, isOpenAfter) = (raw.filter { $0 != "*" }, raw.hasPrefix("*"), raw.hasSuffix("*"))
                first = text.first
            }

            func matches(_ word: String) -> Bool {
                switch (isOpenBefore, isOpenAfter) {
                case (false, false): return word == text
                case (false, true): return word.hasPrefix(text)
                case (true, false): return word.hasSuffix(text)
                // Une étoile seule : n'importe quel mot (« ce * va me tuer »).
                case (true, true): return text.isEmpty || word.contains(text)
                }
            }
        }
    }

    /// Un mot ou une suite de mots entiers : « bon cœur » n'est pas « cœur
    /// malade », « dose » n'est pas dans « dosette ». En japonais et en
    /// chinois, une sous-chaîne ; un mot latin y reste un mot entier.
    func contains(_ expression: String) -> Bool {
        !places(of: Expression(expression, language: language)).isEmpty
    }

    /// Une des expressions de « a|b|c ».
    func containsAny(of list: String) -> Bool { list.split(separator: "|").contains { contains(String($0)) } }

    /// Où se trouve l'expression : en mots, ou en caractères en japonais et en chinois.
    func places(of expression: Expression) -> [Range<Int>] {
        if expression.isSubstring {
            let wanted = expression.characters
            guard let first = wanted.first, let starts = starts[first] else { return [] }
            return starts.filter { $0 + wanted.count <= characters.count && characters[$0..<($0 + wanted.count)].elementsEqual(wanted) }
                .map { $0..<($0 + wanted.count) }
        }
        let parts = expression.parts
        let known = expression.isAccented ? accentedWords : spelledWords
        guard let opening = parts.first, let letter = opening.first, known.count >= parts.count else { return [] }
        let starts = opening.isOpenBefore || expression.isAccented ? Array(known.indices) : wordStarts[letter] ?? []
        return starts.filter { start in
            start + parts.count <= known.count && parts.indices.allSatisfy { known[start + $0].contains(where: parts[$0].matches) }
        }.map { $0..<($0 + parts.count) }
    }

    private static func firstLetters(_ words: [[String]]) -> [Character: [Int]] {
        var starts: [Character: [Int]] = [:]
        for (index, spellings) in words.enumerated() {
            for letter in Set(spellings.compactMap(\.first)) { starts[letter, default: []].append(index) }
        }
        return starts
    }

    /// « jarrive », « dacqua » : l'apostrophe oubliée en français et en italien.
    private static func spellings(of word: String, language: String) -> [String] {
        guard language == "fr" || language == "it", let first = word.first, "cdjlmnst".contains(first),
              let second = word.dropFirst().first, "aeiouy".contains(second) else { return [word] }
        return [word, String(word.dropFirst())]
    }

    /// Les fautes courantes, lues aussi comme le mot juste ; ce qui est écrit
    /// reste. En japonais et en chinois, la suite de caractères est remplacée.
    func respelled(_ typos: [String: String]) -> AssistantText {
        if Self.isSpaceless(language) {
            let right = typos.reduce(folded) { $1.key.allSatisfy(\.isASCII) ? $0 : $0.replacingOccurrences(of: $1.key, with: $1.value) }
            if right != folded { return AssistantText(right, language: language).respelled(typos.filter { $0.key.allSatisfy(\.isASCII) }) }
        }
        let known = spelledWords.map { word in word + word.compactMap { typos[$0] } }
        guard known != spelledWords else { return self }
        var text = self
        (text.spelledWords, text.wordStarts) = (known, Self.firstLetters(known))
        return text
    }

    // MARK: Mot en cours

    /// Le dernier mot, tant qu'aucune espace ne le suit ; en japonais et en
    /// chinois, toute la phrase. Une seule lettre latine ne dit encore rien.
    var unfinishedWord: String? {
        if !words.isEmpty {
            guard let last = words.last, last.count > 1, folded.hasSuffix(last) else { return nil }
            return last
        }
        let text = Self.compact(folded)
        return text.isEmpty || text.count == 1 && text.allSatisfy(\.isASCII) ? nil : text
    }

    /// Un mot du texte commence ainsi ; en japonais et en chinois, le texte le contient.
    func startsAWord(with start: String) -> Bool {
        Self.isSpaceless(language) ? folded.contains(start) : words.contains { $0.hasPrefix(start) }
    }

    // MARK: Écriture

    static func isSpaceless(_ language: String) -> Bool { language == "ja" || language == "zh-Hans" }

    /// « fr-CA » est du français ; tout chinois est ramené aux caractères simplifiés.
    static func baseLanguage(_ language: String) -> String {
        let base = language.split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map { $0.lowercased() } ?? ""
        return base == "zh" ? "zh-Hans" : base
    }

    static func fold(_ raw: String, language: String) -> String {
        // Pleine et demi-chasse, « ㎖ », espaces insécables : une seule écriture.
        // Une espace de largeur nulle, collée avec le texte, ne sépare rien.
        var text = raw.replacingOccurrences(of: "[\u{200b}\u{2060}\u{feff}]", with: "", options: .regularExpression).precomposedStringWithCompatibilityMapping
        if language == "zh-Hans" {
            text = text.applyingTransform(StringTransform("Hant-Hans"), reverse: false) ?? text
        }
        // « が » et « か » sont deux sons : rien à retirer dans ces langues.
        text = text.folding(options: isSpaceless(language) ? .caseInsensitive : [.caseInsensitive, .diacriticInsensitive], locale: nil)
        for (from, to) in [("œ", "oe"), ("æ", "ae"), ("ß", "ss"), ("’", "'"), ("‘", "'"), ("ʼ", "'"), ("`", "'"), ("´", "'")] {
            text = text.replacingOccurrences(of: from, with: to)
        }
        guard language == "de" else { return text }
        // « ue » pour « ü » : les deux écritures se rejoignent, dans la phrase comme dans les listes.
        return [("ae", "a"), ("oe", "o"), ("ue", "u")].reduce(text) { $0.replacingOccurrences(of: $1.0, with: $1.1) }
    }

    /// Les accents gardés, le reste plié.
    private static func accented(_ raw: String) -> String {
        raw.precomposedStringWithCompatibilityMapping.lowercased().replacingOccurrences(of: "’", with: "'")
    }

    private static func split(_ text: String, asciiOnly: Bool = false, keeping kept: Character? = nil) -> [String] {
        text.split { $0 != kept && (!($0.isLetter || $0.isNumber) || (asciiOnly && !$0.isASCII)) }.map(String.init)
    }

    private static func compact(_ text: String) -> String { text.filter { !$0.isWhitespace } }
}
