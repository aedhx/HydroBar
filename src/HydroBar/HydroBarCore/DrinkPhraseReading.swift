//
//  DrinkPhraseReading.swift
//  HydroBarCore
//
//  La lecture d'une phrase de saisie : les rôles des mots, puis les quantités.
//  Tout ce qui reste sans rôle, ou se contredit, refuse la phrase.
//

import Foundation

/// Une suite de jetons et son rôle.
struct DrinkPhraseItem: Equatable {
    var tag: DrinkTag
    /// Pour un nombre en chiffres, son écriture : « 16.30 » peut être une heure.
    var digits: String?

    private struct Candidate {
        let range: Range<Int>
        let tag: DrinkTag
        let rank: Int
    }

    /// La plus longue expression l'emporte (« thé glacé maison » avant
    /// « thé »), puis le nom d'une boisson perso, sauf sur un nombre, une
    /// unité ou un contenant.
    static func items(_ raw: String, lexicon: DrinkLexicon, customDrinks: [DrinkKind], locale: Locale) -> [DrinkPhraseItem] {
        let tokens = DrinkLexicon.tokens(raw, language: lexicon.language)
        let custom = customNames(customDrinks, language: lexicon.language)
        let longest = max(lexicon.longest, custom.keys.map { $0.split(separator: " ").count }.max() ?? 0)
        var candidates: [Candidate] = []
        for start in tokens.indices {
            for end in (start + 1)...max(start + 1, min(start + longest, tokens.count)) {
                let key = DrinkLexicon.key(tokens[start..<end])
                if let tag = lexicon.tags[key] {
                    candidates.append(Candidate(range: start..<end, tag: tag, rank: tag.isStructural ? 0 : 2))
                }
                if let id = custom[key], !(end == start + 1 && tokens[start].kind == .digits) {
                    candidates.append(Candidate(range: start..<end, tag: .drink(id), rank: 1))
                }
            }
        }
        candidates.sort { ($1.range.count, $0.rank, $0.range.lowerBound) < ($0.range.count, $1.rank, $1.range.lowerBound) }
        var taken: [Int: Candidate] = [:]
        var used = Set<Int>()
        for candidate in candidates where used.isDisjoint(with: candidate.range) {
            taken[candidate.range.lowerBound] = candidate
            used.formUnion(candidate.range)
        }
        return tokens.indices.compactMap { index in
            if let candidate = taken[index] { return DrinkPhraseItem(tag: candidate.tag) }
            return used.contains(index) ? nil : single(tokens[index], locale: locale)
        }
    }

    private static func customNames(_ drinks: [DrinkKind], language: String) -> [String: String] {
        var names: [String: String] = [:]
        for drink in drinks where !drink.archived {
            let tokens = DrinkLexicon.tokens(drink.name, language: language)
            guard !tokens.isEmpty else { continue }
            let key = DrinkLexicon.key(tokens[...])
            names[key] = names[key] ?? drink.id
            let plural = key + "s"
            if !AssistantText.isSpaceless(language) { names[plural] = names[plural] ?? drink.id }
        }
        return names
    }

    private static func single(_ token: DrinkToken, locale: Locale) -> DrinkPhraseItem {
        switch token.kind {
        case .pause: return DrinkPhraseItem(tag: .pause)
        case .colon: return DrinkPhraseItem(tag: .colon)
        case .symbol: return DrinkPhraseItem(tag: .unknown)
        case .word: return DrinkPhraseItem(tag: NumberWords.chineseValue(token.text).map(DrinkTag.number) ?? .unknown)
        case .digits:
            guard let value = value(token.text, locale: locale) else { return DrinkPhraseItem(tag: .unknown) }
            return DrinkPhraseItem(tag: .number(value), digits: token.text)
        }
    }

    private static func value(_ digits: String, locale: Locale) -> Double? {
        let parts = digits.split(separator: "/", omittingEmptySubsequences: false)
        if parts.count == 2, let top = Int(parts[0]), let bottom = Int(parts[1]) {
            return top > 0 && top < bottom && bottom <= 10 ? Double(top) / Double(bottom) : nil
        }
        // « 0.250 » : un zéro ne groupe jamais des milliers.
        if digits.hasPrefix("0."), let value = Double(digits) { return value }
        if digits.hasPrefix("0,"), let value = Double(digits.replacingOccurrences(of: ",", with: ".")) { return value }
        guard let value = NumberInput.parse(digits, locale: locale), value < 1_000_000 else { return nil }
        return value
    }

    // MARK: Refus

    /// Les refus écrits d'abord ; puis les mots inconnus, admis seulement en
    /// complément (« pendant ma séance de sport », « avec ma mère »).
    static func meaningful(_ items: [DrinkPhraseItem]) throws -> [DrinkPhraseItem] {
        let refusals = items.compactMap { item in if case .refusal(let reason) = item.tag { return reason } else { return nil } }
        for reason: DrinkPhraseParser.Refusal in [.question, .negation, .thirdPerson, .future, .otherDrink] where refusals.contains(reason) {
            throw reason
        }
        guard refusals.isEmpty else { throw DrinkPhraseParser.Refusal.unclear }
        var (kept, spare, withSomeone): ([DrinkPhraseItem], Int, Bool) = ([], 0, false)
        for item in items {
            switch item.tag {
            case .with, .around: (spare, withSomeone) = (3, item.tag == .with)
            case .at, .lasting:
                // « at work », « pendant ma séance »
                (spare, withSomeone) = (item.tag == .at ? 2 : 3, false)
                kept.append(item)
            case .filler: break
            case .asks:
                guard !kept.isEmpty else { throw DrinkPhraseParser.Refusal.question }
                kept.append(DrinkPhraseItem(tag: .owns))
            case .flavour, .pill, .link, .article: kept.append(item)
            case .person:
                guard withSomeone, spare > 0 else { throw DrinkPhraseParser.Refusal.thirdPerson }
                spare -= 1
                kept.append(DrinkPhraseItem(tag: .company))
            case .unknown:
                guard spare > 0 else { throw DrinkPhraseParser.Refusal.unclear }
                spare -= 1
            default:
                spare = 0
                kept.append(item)
            }
        }
        return kept
    }
}

private extension DrinkTag {
    /// Nombres, unités et contenants : un nom de boisson perso ne les prend pas.
    var isStructural: Bool {
        switch self {
        case .number, .article, .unit, .ounce, .pint, .container, .half, .andHalf, .times, .hour, .oclock, .at, .drank, .had, .took, .clock: return true
        default: return false
        }
    }
}

struct DrinkPhraseReading {
    struct Amount: Equatable {
        let ml: Double
        let isEstimated: Bool
    }
    struct Clock: Equatable {
        enum Half { case morning, afternoon }
        var hour: Int
        var minute = 0
        /// Nil : ni « am » ni « pm ».
        var half: Half?
        /// « 04:30 » : le zéro écarte l'après-midi.
        var isExact = false
    }
    /// Une valeur et la place qu'elle occupe dans la phrase.
    private struct Spot {
        var value: Double
        let range: Range<Int>
    }

    let items: [DrinkPhraseItem]
    let lexicon: DrinkLexicon
    let isBritish: Bool
    let isAmerican: Bool

    private var sizes: [Spot] = []
    private var counts: [Spot] = []
    private var containers: [(kind: DrinkContainer, index: Int)] = []
    private(set) var clocks: [Clock] = []
    /// Durée d'un « il y a … », en secondes, et en jours.
    private(set) var elapsed: Double?
    private(set) var elapsedDays: Double?

    init(items: [DrinkPhraseItem], lexicon: DrinkLexicon, isBritish: Bool, isAmerican: Bool) {
        (self.items, self.lexicon, self.isBritish, self.isAmerican) = (items, lexicon, isBritish, isAmerican)
    }

    private typealias Refusal = DrinkPhraseParser.Refusal
    private func tag(_ index: Int) -> DrinkTag? { items.indices.contains(index) ? items[index].tag : nil }
    func has(_ tag: DrinkTag) -> Bool { items.contains { $0.tag == tag } }
    var saysAgo: Bool { has(.ago) }

    // MARK: Lecture

    mutating func scan() throws {
        var index = 0
        while index < items.count {
            switch items[index].tag {
            case .number, .article, .half:
                index = try readNumber(at: index)
            case .container(let kind):
                containers.append((kind, index))
                index += 1
            case .andHalf:
                // « Un verre et demi » : la moitié de ce qui vient d'être compté.
                guard let last = counts.indices.last, counts[last].range.upperBound == index - 1,
                      tag(index - 1)?.isCountable == true else { throw Refusal.unclear }
                counts[last].value += 0.5
                index += 1
            case .halfTo, .halfPast:
                index = try readHalfHour(at: index)
            case .clock(let time):
                index = try readSpokenClock(time, at: index)
            case .times:
                // « 25 cl x 2 »
                guard let size = sizes.last, size.range.upperBound == index, case .number(let value)? = tag(index + 1),
                      tag(index + 2)?.isCountable != true, tag(index + 2)?.isUnit != true else { throw Refusal.unclear }
                counts.append(Spot(value: value, range: index..<(index + 2)))
                index += 2
            case .unit where tag(index + 1) == .andHalf:
                // « Litro y medio »
                index = try readSize(1, start: index, next: index)
            case .unit(1_000) where startsAmount(at: index), .pint where startsAmount(at: index):
                // « Pint of water »
                index = try readSize(1, start: index, next: index)
            // Une unité, une heure ou une minute sans nombre.
            case .unit, .ounce, .pint, .minute, .hour, .hourSpan, .oclock, .dayUnit, .am, .pm, .colon:
                throw Refusal.unclear
            default:
                index += 1
            }
        }
    }

    /// « Litre d'eau » en tête de phrase ou après le verbe : un litre.
    private func startsAmount(at index: Int) -> Bool {
        guard index == 0 || [.drank, .had, .took].contains(items[index - 1].tag), tag(index + 1) == .link,
              case .drink? = tag(index + 2) else { return false }
        return true
    }

    /// Un nombre ne reste jamais sans objet : quantité, compte, heure ou durée.
    private mutating func readNumber(at start: Int) throws -> Int {
        // « コップ半分 », « 一杯半 » : la moitié, ou une moitié de plus.
        let noun = tag(start - 1) == .link ? start - 2 : start - 1
        if tag(start) == .half, case .container(let kind)? = tag(noun) {
            if let last = counts.indices.last, counts[last].range.upperBound == start - 1 {
                counts[last].value += 0.5
            } else {
                guard kind != .measure, counts.isEmpty else { throw Refusal.unclear }
                counts.append(Spot(value: 0.5, range: start..<(start + 1)))
            }
            return start + 1
        }
        guard let (value, next) = number(at: start) else { return start + 1 }
        if let clock = try readClock(value, at: start, next: next) { return clock }
        switch tag(next) {
        case .unit, .ounce, .pint:
            return try readSize(value, start: start, next: next)
        case .container, .drink, .espresso:
            counts.append(Spot(value: value, range: start..<next))
            return next
        case .times:
            guard tag(next + 1)?.isNumber == true else { throw Refusal.unclear }
            counts.append(Spot(value: value, range: start..<(next + 1)))
            return next + 1
        case .minute, .hour, .hourSpan, .dayUnit:
            return try readElapsed(value, unitAt: next)
        case .number where value == value.rounded() && value >= 1 && isSizeOfCountable(at: next):
            // « two 20 oz bottles »
            counts.append(Spot(value: value, range: start..<next))
            return next
        default:
            // Un article sans objet (« un petit peu ») ne compte pas ; un nombre, si.
            guard tag(start) == .article, next == start + 1 else { throw Refusal.unclear }
            return next
        }
    }

    /// La valeur, et l'indice de ce qui suit.
    private func number(at start: Int) -> (Double, Int)? {
        var index = start
        while tag(index) == .article, tag(index + 1)?.isNumber == true { index += 1 }
        if tag(index) == .article { return (1, index + 1) }
        if tag(index) == .half { return (0.5, index + 1) }
        guard case .number(var value)? = tag(index) else { return nil }
        index += 1
        if case .number(let fraction)? = tag(index), fraction < 1 {
            if items[index].digits != nil, items[index - 1].digits != nil, value >= 1 {
                // « 1 1/2 »
                value += fraction
                index += 1
            } else if items[index].digits == nil, value == value.rounded() {
                // « 1 demi », « deux demi-litres »
                value *= fraction
                index += 1
            }
        }
        // « 两个半小时 »
        if value >= 1, tag(index) == .half, tag(index + 1) == .hourSpan {
            value += 0.5
            index += 1
        }
        // « half of a glass », « trois quarts d'une bouteille »
        if value < 1 {
            let skipped = tag(index) == .link ? index + 1 : index
            // Sans lien, « y cuarto un vaso » ne fait pas un quart de verre.
            let isLinked = skipped > index || value == 0.5
            let noun = tag(skipped) == .article && isLinked ? skipped + 1 : skipped
            if tag(noun)?.isCountable == true || tag(noun)?.isUnit == true || tag(noun) == .hourSpan || tag(noun) == .hour { index = noun }
        }
        return (value, index)
    }

    private func isSizeOfCountable(at index: Int) -> Bool {
        guard let (_, unit) = number(at: index), tag(unit)?.isUnit == true else { return false }
        return tag(unit + 1)?.isCountable == true
    }

    private mutating func readSize(_ value: Double, start: Int, next: Int) throws -> Int {
        guard let unit = tag(next).flatMap(millilitres) else { throw Refusal.unclear }
        // « 1.250 l » : personne ne boit mille litres, le point est décimal.
        let isDecimal = unit == 1_000 && value >= 1_000 && next > start && items[next - 1].digits.map { $0.contains(".") || $0.contains(",") } == true
        var (ml, end) = (isDecimal ? value : value * unit, next + 1)
        if tag(end) == .andHalf || tag(end) == .half {
            ml += unit / 2
            end += 1
        } else if unit == 1_000, value == value.rounded(), let digits = items.indices.contains(end) ? items[end].digits : nil,
                  digits.count <= 2, let rest = Double(digits), tag(end + 1).map({ !$0.takesNumber }) ?? true {
            // « 1l5 », « 1 litre 25 »
            ml += unit * rest / (digits.count == 1 ? 10 : 100)
            end += 1
        }
        sizes.append(Spot(value: ml, range: start..<end))
        return end
    }

    private func millilitres(_ tag: DrinkTag) -> Double? {
        switch tag {
        case .unit(let ml): return ml
        case .ounce: return (isBritish ? AppUnit.ozUK : .oz).millilitersPerUnit
        case .pint: return isAmerican ? 473 : 568
        default: return nil
        }
    }

    // MARK: Heures

    /// « il y a 20 minutes », « 1h30 ago ». Une durée seule (« pendant
    /// 20 minutes ») n'est pas un moment.
    private mutating func readElapsed(_ value: Double, unitAt index: Int) throws -> Int {
        guard saysAgo, value < 10_000, let unit = tag(index) else { throw Refusal.unclear }
        var end = index + 1
        if unit == .dayUnit {
            guard elapsedDays == nil, value == value.rounded() else { throw Refusal.unclear }
            elapsedDays = value
            return end
        }
        let seconds: Double = unit == .minute ? 60 : 3_600
        var total = value * seconds
        if tag(end) == .andHalf || tag(end) == .half {
            total += seconds / 2
            end += 1
        } else if unit != .minute, let minutes = minutes(at: end) {
            total += Double(minutes.value) * 60
            end = minutes.next
        }
        elapsed = (elapsed ?? 0) + total
        return end
    }

    /// « à 16h30 », « 4 pm », « 9:15 », « um 16.30 Uhr », « 16時半 ». Nil : pas une heure.
    private mutating func readClock(_ value: Double, at start: Int, next: Int) throws -> Int? {
        let follower = tag(next)
        let isMarked = follower == .oclock || follower == .am || follower == .pm || follower == .colon || (follower == .hour && !saysAgo)
        let isAfterAt = tag(start - 1) == .at && !(follower?.takesNumber ?? false)
        // « A las una », « all'una » : ici l'article est l'heure.
        let isArticle = tag(start) == .article && !["es", "it", "pt"].contains(lexicon.language)
        guard isMarked || isAfterAt, !isArticle else { return nil }
        guard !saysAgo, tag(start - 1) != .lasting else { throw Refusal.unclear }
        var clock = Clock(hour: 0, isExact: items[next - 1].digits?.hasPrefix("0") == true)
        // « 16.30 Uhr »
        let parts = (items[next - 1].digits ?? "").split(whereSeparator: { ".,".contains($0) })
        if parts.count == 2, parts[1].count == 2, let hour = Int(parts[0]), let minute = Int(parts[1]), minute < 60 {
            clock = Clock(hour: hour, minute: minute, isExact: clock.isExact)
        } else {
            guard value == value.rounded(), value <= 24 else { throw Refusal.unclear }
            clock.hour = Int(value)
        }
        var end = next
        if follower == .colon || follower == .hour || follower == .oclock {
            end += 1
            if let minutes = minutes(at: end) {
                (clock.minute, end) = (minutes.value, minutes.next)
            } else if follower == .colon { throw Refusal.unclear }
            if tag(end) == .hour || tag(end) == .oclock { end += 1 }
        }
        if tag(end) == .andHalf || tag(end) == .half {
            clock.minute = 30
            end += 1
        }
        if tag(end) == .hour, follower != .hour { end += 1 }
        if tag(end) == .am || tag(end) == .pm {
            clock.half = tag(end) == .pm ? .afternoon : .morning
            end += 1
        }
        clocks.append(clock)
        return end
    }

    /// « Quarter past 3 pm », « um viertel nach drei Uhr ».
    private mutating func readSpokenClock(_ time: ClockWords.Time, at index: Int) throws -> Int {
        guard !saysAgo, tag(index - 1) != .lasting, !time.needsAt || tag(index - 1) == .at else { throw Refusal.unclear }
        var (clock, end) = (Clock(hour: time.hour, minute: time.minute), index + 1)
        if tag(end) == .oclock || tag(end) == .hour { end += 1 }
        if tag(end) == .am || tag(end) == .pm {
            clock.half = tag(end) == .pm ? .afternoon : .morning
            end += 1
        }
        clocks.append(clock)
        return end
    }

    /// Des minutes en chiffres après une heure, si elles ne comptent rien d'autre.
    private func minutes(at index: Int) -> (value: Int, next: Int)? {
        guard case .number(let value)? = tag(index), items[index].digits != nil || lexicon.isSpaceless, value == value.rounded(), value < 60 else { return nil }
        if tag(index + 1) == .minute { return (Int(value), index + 2) }
        if tag(index + 1)?.takesNumber == true { return nil }
        return (Int(value), index + 1)
    }

    /// « halb vier », « half past 3 ».
    private mutating func readHalfHour(at index: Int) throws -> Int {
        if case .number(let value)? = tag(index + 1), (1...12).contains(value), value == value.rounded(), tag(index + 2)?.takesNumber != true {
            clocks.append(Clock(hour: tag(index) == .halfPast ? Int(value) : value == 1 ? 12 : Int(value) - 1, minute: 30))
            if tag(index + 2) == .am || tag(index + 2) == .pm {
                clocks[clocks.count - 1].half = tag(index + 2) == .pm ? .afternoon : .morning
                return index + 3
            }
            return index + 2
        }
        // « een half glas »
        guard tag(index) == .halfTo, let noun = tag(index + 1) else { throw Refusal.unclear }
        if noun == .hour || noun == .hourSpan { return try readElapsed(0.5, unitAt: index + 1) }
        guard noun.isUnit || noun.isCountable else { throw Refusal.unclear }
        if noun.isUnit { return try readSize(0.5, start: index, next: index + 1) }
        counts.append(Spot(value: 0.5, range: index..<(index + 1)))
        return index + 1
    }

    // MARK: Boisson

    /// Nil : aucune boisson, et rien ne dit que c'est de l'eau.
    func drinkID() throws -> String? {
        // Avoir une gourde de 75 cl n'est pas l'avoir bue ; « je bois 2 litres » est une habitude.
        guard !has(.owns) || saysPast else { return nil }
        guard !has(.drinking) || sizes.allSatisfy({ $0.value < 1_000 }) else { return nil }
        var found: Set<String> = []
        for item in items {
            if case .drink(let id) = item.tag { found.insert(id) }
            if item.tag == .espresso { found.insert("coffee") }
        }
        guard found.count <= 1 else { throw Refusal.severalDrinks }
        if let id = found.first { return id }
        // « 25 cl d'orange », « 5 ml de sirop pour la toux » : ce n'est pas de l'eau.
        guard !has(.flavour) else { return nil }
        // « ペットボトル1本 » : le compteur ne cache pas le récipient.
        guard containers.isEmpty || containers.contains(where: { !$0.kind.needsDrink }) else { return nil }
        // « Verre » seul n'est pas une phrase.
        guard saysPast || !sizes.isEmpty || !counts.isEmpty else { return nil }
        guard !has(.pill) && !has(.took) || !containers.isEmpty else { return nil }
        // « Un verre avec des amis », « a cup of pills ».
        guard !sizes.isEmpty || !has(.company), !holdsPills else { return nil }
        // « Une pinte », en français comme en anglais, c'est une bière.
        guard !has(.pint) else { return nil }
        return has(.drank) || !sizes.isEmpty || !containers.isEmpty ? DrinkCatalog.waterID : nil
    }

    var namesDrink: Bool {
        items.contains { if case .drink = $0.tag { return true } else { return $0.tag == .espresso } }
    }
    private var holdsPills: Bool {
        containers.contains { tag($0.index + 1) == .pill || tag($0.index + 1) == .link && tag($0.index + 2) == .pill || tag($0.index - 1) == .pill }
    }

    /// La phrase raconte une prise, même sans quantité. « Café » seul est un sujet.
    var isStatement: Bool { saysPast || !counts.isEmpty || !containers.isEmpty }
    var saysPast: Bool { has(.drank) || has(.had) || has(.took) }

    // MARK: Quantité

    /// Nil : la quantité manque.
    func amount(of drinkID: String, glassOfWater: Double?) throws -> Amount? {
        let nouns = containers.filter { $0.kind != .measure && $0.kind != .unknown }
        guard sizes.count <= 1, nouns.count <= 1, containers.count - nouns.count <= 1,
              counts.filter({ $0.value != 1 }).count <= 1 else { throw Refusal.unclear }
        try refuseSeparateAmounts()
        let count = counts.reduce(1) { $0 * $1.value }
        if let size = sizes.first {
            if count != 1 { try checkLink(size) }
            return Amount(ml: size.value * count, isEstimated: false)
        }
        // Un expresso reste un expresso dans une tasse, « 意式浓缩一杯 ».
        let isCup = containers.allSatisfy { [.cup, .measure, .unknown].contains($0.kind) }
        if has(.espresso), isCup { return Amount(ml: 40 * count, isEstimated: true) }
        guard let container = nouns.first ?? containers.first else { return nil }
        let isGlass = container.kind == .glass || container.kind == .measure
        let preset = isGlass && drinkID == DrinkCatalog.waterID ? glassOfWater : nil
        return (preset ?? container.kind.ml(for: drinkID)).map { Amount(ml: $0 * count, isEstimated: true) }
    }

    /// « Un verre d'eau et 20 cl » : deux prises, pas une.
    private func refuseSeparateAmounts() throws {
        let places = (sizes.map(\.range.lowerBound) + containers.map(\.index) + counts.map(\.range.lowerBound)).sorted()
        guard let first = places.first, let last = places.last else { return }
        if items[first...last].contains(where: { $0.tag == .and }) { throw Refusal.unclear }
        // « A coffee, another glass »
        guard counts.count > 1, let start = counts.map(\.range.lowerBound).min(), let end = counts.map(\.range.lowerBound).max() else { return }
        if items[start...end].contains(where: { $0.tag == .pause }) { throw Refusal.unclear }
    }

    /// « Deux verres de 20 cl » font 40 cl ; « deux verres, 40 cl » aussi.
    /// Sans lien clair, le total n'est pas sûr.
    private func checkLink(_ size: Spot) throws {
        guard let count = counts.first(where: { $0.value != 1 }) else { return }
        let between = count.range.lowerBound < size.range.lowerBound
            ? items[count.range.upperBound..<size.range.lowerBound] : items[size.range.upperBound..<count.range.lowerBound]
        let isTimes = items[count.range].contains { $0.tag == .times }
        guard !between.contains(where: { [.pause, .drank, .had, .took].contains($0.tag) }) else { throw Refusal.unclear }
        if isTimes || count.value < 1 && between.isEmpty { return }
        let isCountFirst = count.range.lowerBound < size.range.lowerBound
        if lexicon.isSpaceless {
            // « 两杯150毫升的咖啡 », « 500mlのペットボトル2本 » ; « コーヒー2杯300ml » peut être un total.
            let next = tag(size.range.upperBound)
            guard !isCountFirst || next == .link || next?.isCountable == true else { throw Refusal.unclear }
            return
        }
        guard isCountFirst, between.isEmpty || between.last?.tag == .link else { throw Refusal.unclear }
    }
}

private extension DrinkTag {
    var isNumber: Bool { if case .number = self { return true } else { return false } }
    var isUnit: Bool {
        switch self {
        case .unit, .ounce, .pint: return true
        default: return false
        }
    }
    /// Ce qui se compte : « deux verres », « trois cafés ».
    var isCountable: Bool {
        switch self {
        case .container, .drink, .espresso: return true
        default: return false
        }
    }
    var takesNumber: Bool { isUnit || isCountable || self == .times || self == .minute || self == .dayUnit || self == .hourSpan }
}

private extension DrinkLexicon {
    var isSpaceless: Bool { AssistantText.isSpaceless(language) }
}
