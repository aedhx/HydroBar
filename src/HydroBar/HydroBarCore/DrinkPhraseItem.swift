//
//  DrinkPhraseItem.swift
//  HydroBarCore
//
//  Les rôles des mots d'une phrase de saisie. Tout ce qui reste sans rôle
//  refuse la phrase, sauf dans un complément (« après ma séance de yoga »).
//

import Foundation

/// Une suite de jetons et son rôle.
struct DrinkPhraseItem: Equatable {
    var tag: DrinkTag
    /// Pour un nombre en chiffres, son écriture : « 16.30 » peut être une heure.
    var digits: String?
    /// « J'ai », « I », « bebí » : la personne parle d'elle.
    var isMine = false
    /// Après « à », « around » ou « après » : le nombre peut être une heure.
    var mayBeHour = false
    /// « Litre », « botella » : au singulier, le nombre d'avant ne le compte pas.
    var isSingular = false
    /// « Verres », « bottles » : au pluriel, le nombre d'avant est bien un compte.
    var isPlural = false
    /// Le mot juste avant est « à », qui n'a pas de rôle à lui en français.
    var followsA = false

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
            var item: DrinkPhraseItem
            if let candidate = taken[index] {
                item = DrinkPhraseItem(tag: candidate.tag, isMine: tokens[candidate.range].contains { lexicon.firstPerson.contains($0.text) })
                item.isSingular = lexicon.isSingular(tokens[candidate.range.upperBound - 1].text)
                item.isPlural = lexicon.isPlural(tokens[candidate.range.upperBound - 1].text)
            } else {
                guard !used.contains(index) else { return nil }
                item = single(tokens[index], locale: locale)
            }
            item.mayBeHour = index > 0 && lexicon.beforeHours.contains(tokens[index - 1].text)
            item.followsA = item.mayBeHour && tokens[index - 1].text == "a"
            return item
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
    static func meaningful(_ items: [DrinkPhraseItem], language: String) throws -> [DrinkPhraseItem] {
        try checkRefusals(items, language: language)
        var (kept, spare, withSomeone): ([DrinkPhraseItem], Int, Bool) = ([], 0, false)
        for (index, item) in try markingHours(items, language: language).enumerated() {
            switch item.tag {
            case .with, .around, .activity: (spare, withSomeone) = (3, item.tag == .with)
            case .during:
                // « Pendant ma séance » ou « pendant 2 heures ».
                (spare, withSomeone) = (3, false)
                kept.append(DrinkPhraseItem(tag: .lasting))
            case .at:
                // « at work »
                (spare, withSomeone) = (2, false)
                kept.append(item)
            case .filler: break
            case .asks:
                // « Habe ich … ? » ; « nach dem Sport habe ich … » raconte.
                guard items[..<index].contains(where: { $0.tag != .filler }) else { throw DrinkPhraseParser.Refusal.question }
                kept.append(DrinkPhraseItem(tag: .owns))
            case .flavour, .pill, .link, .article: kept.append(item)
            case .and where spare > 0: kept.append(item)
            case .person:
                guard withSomeone, spare > 0 else { throw DrinkPhraseParser.Refusal.thirdPerson }
                spare -= 1
                kept.append(DrinkPhraseItem(tag: .company))
            case .unknown:
                guard spare > 0 else { throw DrinkPhraseParser.Refusal.unclear }
                spare -= 1
                // « At work two half liters » : ce « at » n'annonce pas une heure.
                if kept.last?.tag == .at { kept.removeLast() }
            default:
                spare = 0
                kept.append(item)
            }
        }
        return kept
    }

    /// « Après 9 », « después de las 9 » : le nombre qui suit, jusqu'au premier mot plein, peut être une heure.
    private static func markingHours(_ items: [DrinkPhraseItem], language: String) throws -> [DrinkPhraseItem] {
        var (marked, opensHour, last): ([DrinkPhraseItem], Bool, DrinkTag?) = (items, false, nil)
        for (index, item) in items.enumerated() where item.tag != .filler {
            // « 4の後にリットル半 », « 4以后 » : le nombre ne compte pas ce qui suit.
            if item.tag == .around, last?.isPlainNumber == true, AssistantText.isSpaceless(language) { throw DrinkPhraseParser.Refusal.unclear }
            if opensHour { marked[index].mayBeHour = true }
            if item.tag != .article { opensHour = item.tag == .around }
            last = item.tag
        }
        return marked
    }

    private static func checkRefusals(_ items: [DrinkPhraseItem], language: String) throws {
        let refusals = items.compactMap { item in if case .refusal(let reason) = item.tag { return reason } else { return nil } }
        for reason: DrinkPhraseParser.Refusal in [.question, .negation, .thirdPerson, .future, .otherDrink] where refusals.contains(reason) {
            throw reason
        }
        guard refusals.isEmpty, isOpeningSafe(items, language: language) else { throw DrinkPhraseParser.Refusal.unclear }
    }

    /// Des mots inconnus avant la quantité peuvent cacher un verbe ou un nom :
    /// « après le sport reste 50 cl », « après le cours Paul a bu … ». Il faut
    /// ensuite « j'ai bu », ou un verbe de boire après une virgule. En allemand
    /// et en néerlandais, le verbe est à la fin : un seul mot inconnu est admis.
    private static func isOpeningSafe(_ items: [DrinkPhraseItem], language: String) -> Bool {
        let amount = items.firstIndex { $0.tag.isAmount } ?? items.endIndex
        guard let last = items[..<amount].lastIndex(where: { $0.tag == .unknown }) else { return true }
        let between = items[(last + 1)..<amount]
        let speaks = between.contains(where: \.isMine) || between.contains { $0.tag == .pause } && between.contains(where: \.isDrinking)
        if ["de", "nl"].contains(language) {
            let isShort = items[..<amount].filter { $0.tag == .unknown }.count == 1
            return items.contains(where: \.isDrinking) && (isShort || speaks)
        }
        return speaks && items.contains(where: \.isDrinking)
    }

    private var isDrinking: Bool { [.drank, .had, .took].contains(tag) }
}

private extension DrinkTag {
    /// Nombres, unités et contenants : un nom de boisson perso ne les prend pas.
    var isStructural: Bool {
        switch self {
        case .number, .article, .unit, .ounce, .pint, .container, .half, .andHalf, .times, .hour, .oclock, .at, .drank, .had, .took, .clock: return true
        default: return false
        }
    }

    var isPlainNumber: Bool { if case .number = self { return true } else { return false } }

    /// Le début de ce qui a été bu.
    var isAmount: Bool {
        switch self {
        case .number, .half, .unit, .ounce, .pint, .container, .drink, .espresso: return true
        default: return false
        }
    }
}
