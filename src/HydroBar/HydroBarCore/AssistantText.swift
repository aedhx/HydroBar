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

    init(_ raw: String, language: String) {
        self.language = Self.baseLanguage(language)
        folded = Self.fold(raw, language: self.language)
        words = Self.isSpaceless(self.language) ? [] : Self.split(folded)
    }

    /// Un mot ou une suite de mots entiers : « bon cœur » n'est pas « cœur
    /// malade », « dose » n'est pas dans « dosette ». Une étoile finale accepte
    /// toutes les fins du dernier mot (« vomi* »). En japonais et en chinois,
    /// une sous-chaîne ; un mot latin y reste un mot entier.
    func contains(_ expression: String) -> Bool {
        let isPrefix = expression.hasSuffix("*")
        let expression = Self.fold(isPrefix ? String(expression.dropLast()) : expression, language: language)
        if Self.isSpaceless(language), expression.contains(where: { !$0.isASCII }) {
            return Self.compact(folded).contains(Self.compact(expression))
        }
        let wanted = Self.split(expression)
        let known = Self.isSpaceless(language) ? Self.split(folded, asciiOnly: true) : words
        guard let last = wanted.last, known.count >= wanted.count else { return false }
        return (0...(known.count - wanted.count)).contains { start in
            let end = start + wanted.count - 1
            return zip(known[start..<end], wanted).allSatisfy { spellings(of: $0).contains($1) }
                && spellings(of: known[end]).contains { isPrefix ? $0.hasPrefix(last) : $0 == last }
        }
    }

    /// « jarrive », « dacqua » : l'apostrophe oubliée en français et en italien.
    private func spellings(of word: String) -> [String] {
        guard language == "fr" || language == "it", let first = word.first, "cdjlmnst".contains(first),
              let second = word.dropFirst().first, "aeiouy".contains(second) else { return [word] }
        return [word, String(word.dropFirst())]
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
        var text = raw.precomposedStringWithCompatibilityMapping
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

    private static func split(_ text: String, asciiOnly: Bool = false) -> [String] {
        text.split { !($0.isLetter || $0.isNumber) || (asciiOnly && !$0.isASCII) }.map(String.init)
    }

    private static func compact(_ text: String) -> String { text.filter { !$0.isWhitespace } }
}
