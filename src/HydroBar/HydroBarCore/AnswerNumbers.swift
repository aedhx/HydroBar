//
//  AnswerNumbers.swift
//  HydroBarCore
//
//  Le premier nombre d'une réponse, en chiffres ou en lettres. Le modèle n'en
//  écrit aucun : un nombre juste peut être mal employé, et les chiffres
//  viennent du code et des fiches. Un doute compte pour un nombre.
//

import Foundation

enum AnswerNumbers {
    /// Le nombre trouvé, tel que lu ; nil si la réponse n'en contient pas.
    static func first(in raw: String, language: String) -> String? {
        let language = AssistantText.baseLanguage(language)
        if let digit = digit(in: raw) { return digit }
        let lexicon = AnswerLexicon.of(language)
        // En néerlandais, l'accent fait un nombre de l'article : « één glas ».
        let accented = raw.precomposedStringWithCanonicalMapping.lowercased()
        let text = language == "nl" ? accented.replacingOccurrences(of: "één", with: "eenn").replacingOccurrences(of: "eén", with: "eenn") : raw
        for sentence in AnswerPart.sentences(text, language: language) {
            let number = sentence.words.isEmpty ? ideograph(in: sentence.text, lexicon) : word(in: sentence.words, lexicon)
            if let number { return number }
        }
        return nil
    }

    // MARK: Chiffres

    /// Toutes les écritures : pleine chasse, arabes, « ½ », « ② », « Ⅳ », « % », « XXI ». « H2O » n'est pas un nombre.
    private static func digit(in raw: String) -> String? {
        let text = raw.replacingOccurrences(of: "₂", with: "2").replacing(#/(?i)\bh2o\b/#, with: "")
        let digit = text.unicodeScalars.first { scalar in
            (scalar.properties.numericType != nil && !scalar.properties.isIdeographic) || "%‰％💯🔟".unicodeScalars.contains(scalar)
                || (0x1F550...0x1F567).contains(scalar.value)
        }
        if let digit { return String(digit) }
        let roman = #/\b(?=[MDCLXVI]{2})M*(?:CM|CD|D?C{0,3})(?:XC|XL|L?X{0,3})(?:IX|IV|V?I{0,3})(?:e|er|ème|th)?\b/#
        return text.firstMatch(of: roman).map { String($0.output) }
    }

    // MARK: Mots

    private static func word(in words: [String], _ lexicon: AnswerLexicon) -> String? {
        let words = lexicon.idioms.blanked(in: words)
        let isFrequency = lexicon.frequency.isFound(in: words)
        for (index, word) in words.enumerated() where !word.isEmpty {
            let rest = words[index...]
            if lexicon.isNumber(word) || lexicon.quantities.starts(rest) || lexicon.units.starts(rest) { return word }
            if let head = lexicon.compoundHead(word), head != "ein" || isFrequency || !word.hasSuffix("mal") { return word }
            guard lexicon.articles.starts(rest) else { continue }
            // « Un » compte devant une durée, et devant un verre s'il revient : « un verre par jour ».
            let next = rest.dropFirst().prefix(2)
            let counts = lexicon.durations.isFound(in: Array(next))
                || ((isFrequency || word == "one") && lexicon.countables.isFound(in: Array(next)))
            if counts { return ([word] + next).joined(separator: " ") }
        }
        return nil
    }

    // MARK: Japonais et chinois

    private static func ideograph(in text: String, _ lexicon: AnswerLexicon) -> String? {
        let text = lexicon.idioms.blanked(in: text)
        if let quantity = (lexicon.quantities.spaceless + lexicon.units.spaceless).first(where: text.contains) { return quantity }
        let isFrequency = lexicon.frequency.spaceless.contains(where: text.contains)
        var rest = Substring(text)
        while let start = rest.firstIndex(where: NumberWords.isChineseNumeral) {
            let run = rest[start...].prefix { NumberWords.isChineseNumeral($0) }
            rest = rest[run.endIndex...]
            // « 一 » seul est dans bien des mots : il ne compte que devant une mesure.
            guard run == "一" else { return String(run) }
            let next = rest.drop { "个個".contains($0) }
            if lexicon.durations.spaceless.contains(where: next.hasPrefix) { return "一" }
            if isFrequency, lexicon.countables.spaceless.contains(where: next.hasPrefix) { return "一" }
        }
        return nil
    }
}

/// Une phrase, ou une partie de phrase.
struct AnswerPart {
    /// Vides en japonais et en chinois.
    let words: [String]
    /// Sans espaces, pour ces deux langues.
    let text: String

    init(_ raw: String, language: String) { self.init(folded: Substring(AssistantText.fold(raw, language: language)), language: language) }

    private init(folded: Substring, language: String) {
        words = AssistantText.isSpaceless(language) ? [] : folded.split { !($0.isLetter || $0.isNumber) }.map(String.init)
        text = folded.filter { !$0.isWhitespace }
    }

    init(words: [String], text: String) { (self.words, self.text) = (words, text) }

    static func + (one: AnswerPart, other: AnswerPart) -> AnswerPart {
        AnswerPart(words: one.words + other.words, text: one.text + other.text)
    }

    /// Ce qui s'affirme d'un trait, virgules comprises.
    static func statements(_ raw: String, language: String) -> [AnswerPart] { split(raw, #/[!?;:。\n…]+|\.+(?=\s|$|[^\x00-\x7F])/#, language) }

    static func sentences(_ raw: String, language: String) -> [AnswerPart] { split(raw, #/[!?;。\n…]+|\.+(?=\s|$|[^\x00-\x7F])/#, language) }

    /// Une virgule ou un deux-points change souvent de sujet.
    static func clauses(_ raw: String, language: String) -> [AnswerPart] { split(raw, #/[!?;:,、，()\n…。—–]+| - |\.+(?=\s|$|[^\x00-\x7F])/#, language) }

    private static func split(_ raw: String, _ separator: Regex<Substring>, _ language: String) -> [AnswerPart] {
        AssistantText.fold(raw, language: language).split(separator: separator).map { AnswerPart(folded: $0, language: language) }
    }
}
