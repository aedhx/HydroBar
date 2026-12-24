//
//  DrinkPhraseReading.swift
//  HydroBarCore
//
//  La lecture d'une phrase de saisie : les quantités, la boisson et les heures
//  d'après le rôle des mots (DrinkPhraseItem). Ce qui se contredit est refusé.
//

import Foundation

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
    /// Une quantité dite en fraction : « un demi-litre », « 1/2 verre ».
    private var saysFraction = false

    init(items: [DrinkPhraseItem], lexicon: DrinkLexicon, isBritish: Bool, isAmerican: Bool) {
        (self.items, self.lexicon, self.isBritish, self.isAmerican) = (items, lexicon, isBritish, isAmerican)
    }

    /// « A las una », « all'una ».
    private static let saysOneAsArticle: Set<String> = ["es", "it", "pt"]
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
                      tag(index - 1)?.isCountable == true, counts[last].value < 2 || !items[index - 1].isSingular else { throw Refusal.unclear }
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

    /// « コップ半分 », « 一杯半 » : la moitié, ou une moitié de plus.
    private mutating func readHalfAfterContainer(at start: Int) throws -> Bool {
        let noun = tag(start - 1) == .link ? start - 2 : start - 1
        guard isHalf(start), case .container(let kind)? = tag(noun) else { return false }
        if let last = counts.indices.last, counts[last].range.upperBound == start - 1 {
            // « 4コップ半分 » : quatre et demi, ou la moitié ?
            guard tag(start) == .half else { throw Refusal.unclear }
            counts[last].value += 0.5
        } else {
            guard kind != .measure, counts.isEmpty else { throw Refusal.unclear }
            counts.append(Spot(value: 0.5, range: start..<(start + 1)))
        }
        return true
    }

    /// Un nombre ne reste jamais sans objet : quantité, compte, heure ou durée.
    private mutating func readNumber(at start: Int) throws -> Int {
        if try readHalfAfterContainer(at: start) { return start + 1 }
        guard let (value, next) = number(at: start) else { return start + 1 }
        try refuseTwoReadings(value, at: start, next: next)
        if let clock = try readClock(value, at: start, next: next) { return clock }
        if tag(next)?.isUnit == true || tag(next)?.isCountable == true, isFraction(at: start) { saysFraction = true }
        switch tag(next) {
        case .unit, .ounce, .pint:
            return try readSize(value, start: start, next: next)
        case .container, .drink, .espresso:
            try refuseHourAsCount(value, at: start, noun: next)
            counts.append(Spot(value: value, range: start..<next))
            return next
        case .times:
            guard tag(next + 1)?.isNumber == true else { throw Refusal.unclear }
            counts.append(Spot(value: value, range: start..<(next + 1)))
            return next + 1
        // « Deux gélules avec un verre d'eau » : ce compte n'est pas une quantité bue.
        case .pill:
            return next
        case .minute, .hour, .hourSpan, .dayUnit:
            return try readElapsed(value, unitAt: next)
        case .number where value == value.rounded() && value >= 1 && !isHour(value, at: start) && isSizeOfCountable(at: next):
            // « two 20 oz bottles »
            if let noun = items[next...].firstIndex(where: \.tag.isCountable) { try refuseHourAsCount(value, at: start, noun: noun) }
            counts.append(Spot(value: value, range: start..<next))
            return next
        default:
            // Un article sans objet (« un petit peu ») ne compte pas ; un nombre, si.
            guard tag(start) == .article, next == start + 1 else { throw Refusal.unclear }
            return next
        }
    }

    /// « Um drei viertel Liter », « à vingt-trois quarts de litre », « 16時4分の1リットル » :
    /// une heure puis une quantité, ou une fraction ? Dans le doute, rien.
    private func refuseTwoReadings(_ value: Double, at start: Int, next: Int) throws {
        // « À une, un demi-litre » : l'article était peut-être une heure.
        let isLoneArticle = tag(start) == .article && (tag(start - 1) == .at && lexicon.language == "nl" || items[start].mayBeHour && lexicon.language != "en")
        if isLoneArticle, tag(start + 1)?.isNumber == true || [.article, .half, .pause].contains(tag(start + 1)) { throw Refusal.unclear }
        if tag(start - 1) == .oclock, lexicon.language == "ja", value < 1, items[start].digits == nil { throw Refusal.unclear }
        if items[start].mayBeHour, value == 0.75, items[next - 1].digits == nil { throw Refusal.unclear }
        guard tag(start - 1) == .at, tag(start) != .article else { return }
        let endsWithThree = value == 3 || value.truncatingRemainder(dividingBy: 10) == 3 && items[next - 1].digits == nil
        guard value >= 1, !(endsWithThree && tag(next) == .number(0.25)) else { throw Refusal.unclear }
    }

    /// « A las 4 botella de agua », « um 4 Glas Wasser » : quatre heures, pas quatre bouteilles.
    /// « Drei Glas Wasser » reste juste : l'allemand et le néerlandais ne disent pas le pluriel.
    private func refuseHourAsCount(_ value: Double, at start: Int, noun: Int) throws {
        guard value >= 2 else { return }
        if case .container = items[noun].tag, items[noun].isSingular { throw Refusal.unclear }
        guard value == value.rounded(), value <= 24 else { return }
        // « Les 4 verres », « around 4 glasses » : le pluriel dit un compte, sauf après « à ».
        let number = items[start..<noun]
        if tag(start - 1) == .at || number.contains(where: \.followsA) || !items[noun].isPlural && number.contains(where: \.mayBeHour) {
            throw Refusal.unclear
        }
    }

    /// La valeur, et l'indice de ce qui suit.
    private func number(at start: Int) -> (Double, Int)? {
        var index = start
        // « A las una medio litro » : ici l'article est l'heure.
        if tag(start) == .article, tag(start - 1) == .at, Self.saysOneAsArticle.contains(lexicon.language) { return (1, start + 1) }
        while tag(index) == .article, tag(index + 1)?.isNumber == true { index += 1 }
        if tag(index) == .article { return (1, index + 1) }
        if tag(index) == .half { return (0.5, index + 1) }
        guard case .number(var value)? = tag(index) else { return nil }
        index += 1
        // « 1 1/2 ». « Quatre demi-litres » : quatre heures, ou quatre fois ? Un nombre ne multiplie jamais une fraction.
        if case .number(let fraction)? = tag(index), fraction < 1, value >= 1, !isHour(value, at: start), !isHour(value, at: index - 1),
           items[index].digits != nil, items[index - 1].digits != nil {
            // « 4 1/2 litre » : au singulier, c'est un demi-litre à quatre heures.
            if value >= 2, items.indices.contains(index + 1), items[index + 1].isSingular { return (value, index) }
            value += fraction
            index += 1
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

    /// « Un demi-litre », « 1/2 verre » ; « 0,5 l » est une contenance comme une autre.
    private func isFraction(at start: Int) -> Bool {
        var index = start
        while tag(index) == .article, tag(index + 1)?.isNumber == true { index += 1 }
        if tag(index) == .half { return true }
        guard case .number(let value)? = tag(index), value < 1 else { return false }
        return items[index].digits?.contains("/") ?? true
    }

    /// « コップ半分 » : une moitié dite après le contenant.
    private func isHalf(_ index: Int) -> Bool {
        tag(index) == .half || lexicon.language == "ja" && tag(index) == .number(0.5) && items[index].digits == nil
    }

    /// « À 9 1/2 litre » : après « à », l'entier est une heure.
    private func isHour(_ value: Double, at start: Int) -> Bool {
        (tag(start - 1) == .at || items[start].mayBeHour) && value == value.rounded() && value <= 24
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
        // « A las 4 litro y medio » : au singulier, quatre est une heure.
        if tag(end) == .andHalf, value >= 2, items[next].isSingular { throw Refusal.unclear }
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
        let isArticle = tag(start) == .article && !Self.saysOneAsArticle.contains(lexicon.language)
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
            // « 1点半瓶水 » : une heure et demie, ou une demi-bouteille ?
            if lexicon.language == "zh-Hans", case .container? = tag(end + 1) { throw Refusal.unclear }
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
        saysFraction = true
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
        // Un verre de comprimés, même « avec de l'eau » : dans le doute, rien.
        guard !has(.pill) || !holdsPills && isDrinkMeasured else { return nil }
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
        guard !has(.took) || !containers.isEmpty else { return nil }
        // « Un verre avec des amis ».
        guard !sizes.isEmpty || !has(.company) else { return nil }
        // « Une pinte », en français comme en anglais, c'est une bière.
        guard !has(.pint) else { return nil }
        return has(.drank) || !sizes.isEmpty || !containers.isEmpty ? DrinkCatalog.waterID : nil
    }

    var namesDrink: Bool {
        items.contains { if case .drink = $0.tag { return true } else { return $0.tag == .espresso } }
    }
    /// Un jour, un moment ou une heure est dit.
    var saysMoment: Bool {
        saysAgo || !clocks.isEmpty || items.contains {
            switch $0.tag {
            case .day, .part, .meal, .dayPart: true
            default: false
            }
        }
    }
    /// Une heure, ou un moment de la journée ; un jour seul, non.
    var saysHour: Bool {
        elapsed != nil || !clocks.isEmpty || items.contains {
            switch $0.tag {
            case .part, .meal, .dayPart: true
            default: false
            }
        }
    }
    /// « Trois thés », « deux expressos » : des boissons comptées, sans contenance ni contenant.
    var countsDrinks: Bool { sizes.isEmpty && containers.isEmpty && counts.contains { $0.value > 1 } }
    private var holdsPills: Bool {
        containers.contains { tag($0.index + 1) == .pill || tag($0.index + 1) == .link && tag($0.index + 2) == .pill || tag($0.index - 1) == .pill }
    }

    /// Avec un médicament, la quantité doit être celle de la boisson : « un
    /// verre d'eau avec mon cachet », « 薬を水200mlで ».
    private var isDrinkMeasured: Bool {
        let ends = sizes.map(\.range.upperBound) + containers.map { $0.index + 1 }
        let starts = sizes.map(\.range.lowerBound) + containers.map(\.index)
        func isDrink(_ index: Int) -> Bool { if case .drink? = tag(index) { return true } else { return tag(index) == .espresso } }
        let isAfter = ends.contains { isDrink(tag($0) == .link ? $0 + 1 : $0) }
        guard !isAfter else { return true }
        // « Un café de 20 cl » : le lien tient les deux ensemble.
        return starts.contains { start in
            var index = start - 1
            while lexicon.isSpaceless, tag(index)?.isNumber == true { index -= 1 }
            guard lexicon.isSpaceless || tag(index) == .link else { return false }
            return isDrink(tag(index) == .link ? index - 1 : index)
        }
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
        // Par aucun chemin : « 4 veces medio litro », « después de las 4 botella de medio litro ».
        guard !saysFraction || counts.allSatisfy({ $0.value <= 1 }) else { throw Refusal.unclear }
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
