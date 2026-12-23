//
//  AnswerLexicon.swift
//  HydroBarCore
//
//  Le vocabulaire du contrôle : nombres, unités, jours, refus et interdits
//  d'une langue. Les listes sont dans AnswerLexicon+Words.swift.
//

import Foundation

struct AnswerLexicon {
    typealias Unit = AnswerNumber.Unit

    /// Les listes d'une langue, les écritures séparées par « | ». Une étoile
    /// finale accepte toutes les fins.
    struct Words {
        var numbers: [String: Double] = [:]
        var articles = ""
        var units: [Unit: String] = [:]
        /// Une quantité sans valeur exacte : « la moitié », « une dizaine ».
        var vague = ""
        var scales = ""
        var decimalPoint = ""
        var ranges = ""
        var hourly = ""
        var frequency = ""
        var today = ""
        var yesterday = ""
        var average = ""
        /// De dimanche à samedi, séparés par une espace.
        var weekdays = ""
        /// Japonais et chinois : un caractère de nombre qui n'en est pas un.
        var innocent = ""
        var refusals = ""
        var forbidden = ""
    }

    let language: String
    let numbers: [String: Double]
    let articles: [String: Double]
    /// Les plus longues d'abord.
    let units: [(written: String, unit: Unit)]
    let vague: [String]
    let decimalPoints: Set<String>
    let ranges: Set<String>
    let hourly, frequency, today, yesterday, average, innocent, refusals, forbidden: [String]
    private let scales: [String]
    private let weekdays: [(written: String, day: Int)]
    private let usesDecimalPoint: Bool

    static func of(_ language: String) -> AnswerLexicon { all[language] ?? english }

    private static let english = AnswerLexicon("en", englishWords)
    private static let all: [String: AnswerLexicon] = Dictionary(uniqueKeysWithValues: words.map { ($0.key, AnswerLexicon($0.key, $0.value)) })

    private init(_ language: String, _ words: Words) {
        func fold(_ text: String) -> String { AssistantText.fold(text, language: language) }
        func list(_ text: String) -> [String] { text.split(separator: "|").map { fold(String($0)) } }
        self.language = language
        usesDecimalPoint = ["en", "ja", "zh-Hans"].contains(language)
        numbers = NumberWords.table(language).merging(words.numbers.map { (fold($0.key), $0.value) }) { _, new in new }
        articles = Dictionary(list(words.articles).map { ($0, 1) }, uniquingKeysWith: { first, _ in first })
            // « Sei vicino » : tu es ; « sei bicchieri » : six.
            .merging(language == "it" ? ["sei": 6] : [:]) { first, _ in first }
        units = [Self.commonUnits, words.units].flatMap { $0 }.flatMap { unit, written in list(written).map { ($0, unit) } }
            .sorted { ($0.0.count, $0.0) > ($1.0.count, $1.0) }
        vague = list(words.vague)
        scales = list(words.scales)
        decimalPoints = Set(list(words.decimalPoint))
        ranges = Set(list(words.ranges) + ["-", "–", "~", "〜"])
        (hourly, frequency, today, yesterday) = (list(words.hourly), list(words.frequency), list(words.today), list(words.yesterday))
        average = list(words.average)
        (innocent, refusals, forbidden) = (list(words.innocent), list(words.refusals), list(words.forbidden) + ["http*", "www"])
        weekdays = words.weekdays.split(separator: " ").enumerated().flatMap { index, written in list(String(written)).map { ($0, index + 1) } }
    }

    /// « 1,5 », « 1.500 », « 1 500 ». Nil : on ne sait pas si c'est mille cinq cents ou un et demi.
    func value(ofDigits written: String) -> Double? {
        let digits = written.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "'", with: "")
        let separators = digits.filter { ".,".contains($0) }
        guard let last = separators.last else { return Double(digits) }
        let parts = digits.split(whereSeparator: { ".,".contains($0) })
        let isGrouped = parts.dropFirst().allSatisfy { $0.count == 3 } && (1...3).contains(parts[0].count) && parts[0] != "0"
        if separators.count > 1 {
            if Set(separators).count == 1 { return isGrouped ? Double(parts.joined()) : nil }
            // « 1.234,5 » : le dernier signe est la virgule.
            guard separators.dropLast().allSatisfy({ $0 != last }), parts.dropFirst().dropLast().allSatisfy({ $0.count == 3 }) else { return nil }
            return Double(parts.dropLast().joined() + "." + parts[parts.count - 1])
        }
        let isDecimal = !isGrouped || (last == ".") == usesDecimalPoint
        // En français, un point n'est ni l'un ni l'autre.
        if isGrouped, language == "fr", last == "." { return nil }
        return Double(isDecimal ? parts.joined(separator: ".") : parts.joined())
    }

    func weekday(_ word: String) -> Int? { weekdays.first { Self.matches(word, $0.written) }?.day }

    func weekdayPrefix(_ text: Substring) -> (day: Int, length: Int)? {
        weekdays.first { text.hasPrefix($0.written) }.map { ($0.day, $0.written.count) }
    }

    func isVague(_ word: String) -> Bool { isScale(word) || vague.contains { Self.matches(word, $0) } }
    func isScale(_ word: String) -> Bool { scales.contains { Self.matches(word, $0) } }

    /// « dreimal », « tweemaal », « zweistündlich » : un nombre et son unité en un mot.
    func glued(_ word: String) -> (value: Double, unit: Unit)? {
        guard language == "de" || language == "nl" else { return nil }
        for (ending, unit) in [("mal", Unit.times), ("maal", .times), ("fach", .times), ("voudig", .times), ("stundig", .hour), ("stundlich", .hour)] {
            guard word.hasSuffix(ending) else { continue }
            let head = String(word.dropLast(ending.count))
            if let value = numbers[head] ?? articles[head] { return (value, unit) }
        }
        return nil
    }

    private static func matches(_ word: String, _ expression: String) -> Bool {
        expression.hasSuffix("*") ? word.hasPrefix(expression.dropLast()) : word == expression
    }

    private static let commonUnits: [Unit: String] = [
        .milliliter: "ml", .centiliter: "cl", .deciliter: "dl", .liter: "l", .ounce: "oz|fl oz", .milligram: "mg", .gram: "g", .kilogram: "kg",
        .percent: "%", .hour: "h", .minute: "min", .times: "x|×",
    ]
}
