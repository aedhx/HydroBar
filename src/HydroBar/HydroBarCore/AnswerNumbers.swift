//
//  AnswerNumbers.swift
//  HydroBarCore
//
//  Tous les nombres d'un texte, en chiffres ou en lettres, avec leur unité.
//  Lecture séparée de celle des saisies : ici, un doute doit faire refuser la
//  réponse du modèle, jamais deviner.
//

import Foundation

struct AnswerNumber: Equatable {
    enum Unit: Hashable {
        case milliliter, centiliter, deciliter, liter, ounce, pint, glass, cup, bottle
        case milligram, gram, kilogram, percent, times, minute, hour, day, week, month, year

        var isVolume: Bool { [.milliliter, .centiliter, .deciliter, .liter, .ounce, .pint].contains(self) }
        var isContainer: Bool { [.glass, .cup, .bottle].contains(self) }
    }

    enum Value: Hashable {
        case number(Double)
        /// 1 : dimanche.
        case weekday(Int)
        /// Une date, une fraction, « la moitié », « 1.500 » en français : bon seulement si la source l'écrit pareil.
        case literal(String)
    }

    /// Ce que dit la phrase autour du nombre.
    enum Trait: Hashable {
        case hourly, today, yesterday, average

        /// De quel chiffre parle la phrase.
        static let subjects: Set<Trait> = [.today, .yesterday, .average]
    }

    let value: Value
    /// Nil : un mot que la liste ne connaît pas (« 72 hommes »).
    var unit: Unit?
    let traits: Set<Trait>
    /// Tel qu'écrit, sans majuscules.
    let text: String

    /// Même valeur, même unité, même rythme, et pas le chiffre d'un autre jour.
    func comes(from source: AnswerNumber) -> Bool {
        guard value == source.value, unit == source.unit, traits.contains(.hourly) == source.traits.contains(.hourly) else { return false }
        guard let subject else { return true }
        return source.traits.isDisjoint(with: Trait.subjects) || source.traits.contains(subject)
    }

    /// Le seul jour, ou la moyenne, dont parle la phrase ; nil si elle n'en dit rien, ou plusieurs.
    var subject: Trait? {
        let subjects = traits.intersection(Trait.subjects)
        return subjects.count == 1 ? subjects.first : nil
    }

    static func all(in raw: String, language: String) -> [AnswerNumber] { sentences(raw, language: language).flatMap { $0 } }

    /// Les nombres, phrase par phrase.
    static func sentences(_ raw: String, language: String) -> [[AnswerNumber]] {
        let language = AssistantText.baseLanguage(language)
        let lexicon = AnswerLexicon.of(language)
        return segments(prepared(raw, language: language)).map { segment -> [AnswerNumber] in
            var reader = AnswerNumberReader(segment, lexicon: lexicon)
            return reader.read()
        }
    }

    /// Une seule écriture par chiffre et par espace ; « h2o » n'est pas un nombre.
    private static func prepared(_ raw: String, language: String) -> String {
        let folded = AssistantText.fold(raw, language: language).replacingOccurrences(of: "h2o", with: "o")
        return String(folded.map { character in
            if character == "⁄" { return "/" }
            guard !character.isASCII, character.unicodeScalars.count == 1, character.unicodeScalars.first?.properties.numericType == .decimal,
                  let digit = character.wholeNumberValue else { return character }
            return Character("\(digit)")
        })
    }

    /// Les phrases et leurs parties : « 1,2 L aujourd'hui ; 1,6 L hier » en fait deux.
    private static func segments(_ text: String) -> [Substring] {
        text.split(separator: #/[!?;。\n]|\.(?=\s|$|[^\x00-\x7F])/#)
    }
}

/// Lit une phrase de gauche à droite.
struct AnswerNumberReader {
    private let text: Substring
    private let lexicon: AnswerLexicon
    private let traits: Set<AnswerNumber.Trait>
    /// « Par jour », « every » : « un verre » devient alors une dose.
    private let isFrequency: Bool
    private var rest: Substring
    private var found: [(number: AnswerNumber, range: Range<Substring.Index>)] = []
    /// « 百分之八十 » : le pour cent vient avant.
    private var isPercentAhead = false

    init(_ text: Substring, lexicon: AnswerLexicon) {
        (self.text, rest, self.lexicon) = (text, text, lexicon)
        let phrase = AssistantText(String(text), language: lexicon.language)
        func has(_ expressions: [String]) -> Bool { expressions.contains(where: phrase.contains) }
        var traits: Set<AnswerNumber.Trait> = []
        if has(lexicon.hourly) { traits.insert(.hourly) }
        if has(lexicon.today) { traits.insert(.today) }
        if has(lexicon.yesterday) { traits.insert(.yesterday) }
        if has(lexicon.average) { traits.insert(.average) }
        self.traits = traits
        isFrequency = traits.contains(.hourly) || has(lexicon.frequency)
    }

    mutating func read() -> [AnswerNumber] {
        while let character = rest.first {
            if isDigit(character) {
                readDigits()
            } else if isSpaceless, !character.isASCII {
                readIdeograph()
            } else if character.isLetter {
                readWord()
            } else {
                rest.removeFirst()
            }
        }
        shareUnits()
        return found.map(\.number)
    }

    /// Tous les chiffres sont déjà ramenés à 0…9.
    private func isDigit(_ character: Character?) -> Bool { character.map { $0.isASCII && $0.isNumber } ?? false }

    private var isSpaceless: Bool { AssistantText.isSpaceless(lexicon.language) }

    // MARK: Chiffres

    private mutating func readDigits() {
        // Une heure, une date, une fraction.
        if let match = rest.prefixMatch(of: #/\d+(?:[:\/]\d+)+|\d{4}-\d{1,2}-\d{1,2}|\d+ ?h ?\d+/#) {
            return add(.literal(String(match.output)), from: rest.startIndex, to: match.range.upperBound)
        }
        guard let match = rest.prefixMatch(of: #/\d{1,3}(?: \d{3})+(?!\d)(?:[.,]\d+)?|\d+(?:[.,']\d+)*/#) else { return _ = rest.removeFirst() }
        let written = String(match.output)
        let value = lexicon.value(ofDigits: written).map(AnswerNumber.Value.number) ?? .literal(written)
        // « 1日 » veut dire « par jour ».
        if lexicon.language == "ja", written == "1", rest[match.range.upperBound...].hasPrefix("日") {
            rest = rest[match.range.upperBound...].dropFirst()
            return
        }
        add(value, from: rest.startIndex, to: match.range.upperBound)
    }

    // MARK: Mots

    private mutating func readWord() {
        let start = rest.startIndex
        let words = nextWords(from: start)
        guard let first = words.first else { return _ = rest.removeFirst() }
        if let weekday = lexicon.weekday(first.text) { return add(.weekday(weekday), from: start, to: first.end) }
        // Le plus long d'abord : « vingt et un », pas « vingt ».
        for count in stride(from: words.count, to: 0, by: -1) {
            let key = words[..<count].map(\.text).joined(separator: " ")
            if count == 1, let value = lexicon.articles[key] { return readArticle(value, key, from: start, to: first.end) }
            if let value = lexicon.numbers[key] { return add(.number(value), from: start, to: words[count - 1].end) }
        }
        if let (value, unit) = lexicon.glued(first.text) {
            if value != 1 { append(.number(value), unit, from: start, to: first.end) }
            rest = rest[first.end...]
        } else if lexicon.isVague(first.text) {
            append(.literal(first.text), nil, from: start, to: first.end)
            rest = rest[first.end...]
        } else {
            rest = rest[first.end...]
        }
    }

    /// Au plus neuf mots qui se suivent, séparés d'une espace, d'un trait d'union ou d'une apostrophe.
    private func nextWords(from start: Substring.Index) -> [(text: String, end: Substring.Index)] {
        var words: [(text: String, end: Substring.Index)] = []
        var index = start
        while words.count < 9, index < text.endIndex, text[index].isLetter {
            let end = text[index...].firstIndex { !$0.isLetter } ?? text.endIndex
            words.append((String(text[index..<end]), end))
            guard end < text.endIndex, " -'".contains(text[end]) else { break }
            index = text.index(after: end)
        }
        return words
    }

    /// « Un » n'est un nombre que devant une mesure : « un litre », pas « un
    /// jour » ni « un verre de temps en temps ». « Sei » : six, ou « tu es ».
    private mutating func readArticle(_ value: Double, _ word: String, from start: Substring.Index, to end: Substring.Index) {
        // « Un bon litre » : un mot peut s'intercaler.
        let next = nextWords(from: rest[end...].drop { $0 == " " }.startIndex).first
        let unit = unit(at: end)?.unit ?? next.flatMap { self.unit(at: $0.end)?.unit }.flatMap { $0.isVolume ? $0 : nil }
        let counts: Bool
        switch unit {
        case nil: counts = startsRange(at: end)
        case .some where value != 1: counts = true
        case .some(let unit) where unit.isVolume: counts = true
        case .some(let unit) where unit.isContainer: counts = isFrequency
        case .minute, .hour, .week, .month, .year: counts = word != "a" && word != "an"
        default: counts = false
        }
        if counts { add(.number(value), from: start, to: end) } else { rest = rest[end...] }
    }

    /// « Un ou deux litres ».
    private func startsRange(at end: Substring.Index) -> Bool {
        let next = text[end...].drop { " -".contains($0) }
        return lexicon.ranges.contains { range in
            guard next.hasPrefix(range) else { return false }
            let after = next.dropFirst(range.count)
            guard !isSpaceless else { return isNumeral(at: after.startIndex) || isDigit(after.first) }
            guard after.first == " " else { return false }
            let word = after.dropFirst()
            return isDigit(word.first) || nextWords(from: word.startIndex).first.map { isNumberWord($0.text) } == true
        }
    }

    // MARK: Japonais et chinois

    private mutating func readIdeograph() {
        let start = rest.startIndex
        if let (weekday, length) = lexicon.weekdayPrefix(rest) {
            return add(.weekday(weekday), from: start, to: rest.index(start, offsetBy: length))
        }
        if rest.hasPrefix("百分之") {
            isPercentAhead = true
            rest = rest.dropFirst(3)
            return
        }
        if let innocent = lexicon.innocent.first(where: { rest.hasPrefix($0) }), isInnocent(before: rest.dropFirst(innocent.count).first) {
            rest = rest.dropFirst(innocent.count)
            return
        }
        let run = rest.prefix { NumberWords.isChineseNumeral($0) }
        if !run.isEmpty {
            if run == "一", continuation(at: run.endIndex) == nil {
                return readArticle(1, "一", from: start, to: run.endIndex)
            }
            let value = NumberWords.chineseValue(String(run)).map(AnswerNumber.Value.number) ?? .literal(String(run))
            return add(value, from: start, to: run.endIndex)
        }
        if let vague = lexicon.vague.first(where: { rest.hasPrefix($0) }) {
            append(.literal(vague), nil, from: start, to: rest.index(start, offsetBy: vague.count))
            rest = rest.dropFirst(vague.count)
        } else {
            rest.removeFirst()
        }
    }

    /// « 十分 » veut dire « assez », sauf dans « 十分钟 » (dix minutes) ; « 一点 », « un peu », sauf dans « 一点五 » (1,5).
    private func isInnocent(before next: Character?) -> Bool {
        next.map { !"钟間间之".contains($0) && !NumberWords.isChineseNumeral($0) } ?? true
    }

    // MARK: Assemblage

    /// Un nombre et sa suite. Deux nombres collés, une virgule en lettres ou
    /// « millions » : la valeur n'est plus sûre, seule la même écriture passera.
    private mutating func add(_ value: AnswerNumber.Value, from start: Substring.Index, to end: Substring.Index) {
        var (value, end) = (value, end)
        while case .number = value, let further = continuation(at: end) {
            end = further
            value = .literal("")
        }
        while case .literal = value, let further = continuation(at: end) { end = further }
        if case .literal = value { value = .literal(String(text[start..<end])) }
        if isPercentAhead {
            isPercentAhead = false
            append(value, .percent, from: start, to: end)
            rest = text[end...]
            return
        }
        var isWeekday = false
        if case .weekday = value { isWeekday = true }
        let unit = isWeekday ? nil : unit(at: end)
        append(value, unit?.unit, from: start, to: unit?.end ?? end)
        rest = text[(unit?.end ?? end)...]
    }

    private mutating func append(_ value: AnswerNumber.Value, _ unit: AnswerNumber.Unit?, from start: Substring.Index, to end: Substring.Index) {
        found.append((AnswerNumber(value: value, unit: unit, traits: traits, text: String(text[start..<end])), start..<end))
    }

    /// Où finit ce qui change la valeur du nombre (« mille », « 割 », dixième), s'il y en a un.
    private func continuation(at end: Substring.Index) -> Substring.Index? {
        guard end < text.endIndex else { return nil }
        if isSpaceless {
            let next = text[end...].drop { $0 == " " }
            if let scale = next.first, "万億亿割成".contains(scale) { return text.index(after: next.startIndex) }
            guard let first = next.first, "点.".contains(first) || NumberWords.isChineseNumeral(first) else { return nil }
            let digits = NumberWords.isChineseNumeral(first) ? next : next.dropFirst()
            let run = digits.prefix { NumberWords.isChineseNumeral($0) }
            return run.isEmpty ? nil : run.endIndex
        }
        guard " -".contains(text[end]) else { return nil }
        let words = nextWords(from: text.index(after: end))
        guard let first = words.first else { return nil }
        if lexicon.isScale(first.text) || isNumberWord(first.text) { return first.end }
        guard lexicon.decimalPoints.contains(first.text), words.count > 1, isNumberWord(words[1].text) else { return nil }
        return words[1].end
    }

    private func isNumberWord(_ word: String) -> Bool { lexicon.numbers[word] != nil && lexicon.articles[word] == nil }

    private func isNumeral(at index: Substring.Index?) -> Bool {
        guard let index, index < text.endIndex else { return false }
        return NumberWords.isChineseNumeral(text[index])
    }

    /// L'unité écrite juste après, la plus longue d'abord.
    private func unit(at end: Substring.Index) -> (unit: AnswerNumber.Unit, end: Substring.Index)? {
        let next = text[end...].drop { " -'".contains($0) }
        for (written, unit) in lexicon.units where next.hasPrefix(written) {
            let after = next.dropFirst(written.count)
            // Un mot entier, sauf en japonais et en chinois.
            if let last = written.last, last.isLetter, let follower = after.first, follower.isLetter,
               !isSpaceless || (last.isASCII && follower.isASCII) { continue }
            return (unit, after.startIndex)
        }
        return nil
    }

    /// « 0,7 à 1 L », « deux ou trois litres » : le premier nombre prend l'unité du second.
    private mutating func shareUnits() {
        for index in found.indices.dropLast().reversed() where found[index].number.unit == nil {
            guard case .number = found[index].number.value, let unit = found[index + 1].number.unit else { continue }
            let between = text[found[index].range.upperBound..<found[index + 1].range.lowerBound].trimmingCharacters(in: .whitespaces)
            if lexicon.ranges.contains(between) { found[index].number.unit = unit }
        }
    }
}
