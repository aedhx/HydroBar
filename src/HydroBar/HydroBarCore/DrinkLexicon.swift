//
//  DrinkLexicon.swift
//  HydroBarCore
//
//  Le vocabulaire d'une saisie : une phrase est découpée en jetons, puis
//  chaque suite de jetons connue reçoit un rôle. Un mot inconnu le reste, et
//  suffit d'habitude à refuser la phrase (DrinkPhraseReading).
//

import Foundation

/// Un récipient et sa contenance habituelle.
enum DrinkContainer: Hashable {
    case glass, cup, bowl, can, smallBottle, bottle, sip
    /// « 杯 » : la contenance dépend de la boisson.
    case measure
    /// Une gourde : de l'eau d'habitude, mais aucune contenance connue.
    case flask
    /// Récipient ou compteur sans contenance connue (« carafe », « 本 »).
    case unknown

    /// Nil : la quantité reste à demander.
    func ml(for drinkID: String) -> Double? {
        switch self {
        case .glass: return 250
        case .cup: return 200
        case .bowl: return 300
        case .can: return 330
        case .smallBottle: return 500
        case .bottle: return ["water", "sparkling"].contains(drinkID) ? 750 : nil
        case .sip: return 20
        case .measure: return ["tea": 200, "coffee": 200, "soup": 300][drinkID] ?? 250
        case .flask, .unknown: return nil
        }
    }

    /// Sans boisson dite, une canette ou un bol ne sont pas de l'eau ; « 喝了一杯 », « una copa » peuvent être de l'alcool.
    var needsDrink: Bool { [.can, .bowl, .measure, .unknown].contains(self) }
}

enum DayPart: Hashable {
    case morning, noon, afternoon, evening
    /// « Noche », « at night » : du soir au petit matin, le soir sans heure.
    case night
    /// « Cette nuit », « nachts » : la nuit qui suit le jour dit.
    case smallHours
    /// « Madrugada », « 凌晨 » : avant l'aube du jour dit.
    case dawn

    var isNight: Bool { [.evening, .night, .smallHours].contains(self) }

    var clock: (hour: Int, minute: Int) {
        switch self {
        case .morning: return (9, 0)
        case .noon: return (12, 30)
        case .afternoon: return (15, 0)
        case .evening, .night: return (20, 0)
        case .smallHours, .dawn: return (3, 0)
        }
    }
}

/// Le rôle d'un mot ou d'une suite de mots.
enum DrinkTag: Hashable {
    // Quantités
    case number(Double), article, half, andHalf, times
    case unit(Double), ounce, pint, container(DrinkContainer)
    // Boissons ; un expresso a sa contenance
    case drink(String), espresso, flavour, pill
    // Liens
    case filler, link, and, pause, with, around
    /// « Après le sport » entier : aucune heure ne peut suivre, au contraire de « après 9 ».
    case activity
    /// « Bu » parle d'eau à lui seul ; « had », « tomei » pas sans quantité ;
    /// « pris » pas sans boisson ni contenant (« j'ai pris 10 ml »).
    case drank, had, took, drinking
    /// « J'ai une gourde » : avoir n'est pas boire, sauf suivi d'un participe.
    case owns
    /// « Habe ich … ? » en tête ; « heute habe ich … getrunken » raconte.
    case asks
    /// « Un verre avec des amis » : de l'eau, rien ne le dit.
    case company
    // Moments
    /// « Matin » attend un jour ou un verbe au passé ; « à midi », « breakfast » se suffisent.
    case day(Int), part(DayPart), meal(DayPart), dayPart(Int, DayPart), ago, at, am, pm, colon
    /// « h » : l'heure qu'il est ou une durée ; `hourSpan` : une durée ; `oclock` : l'heure qu'il est.
    case minute, hour, hourSpan, oclock, dayUnit
    /// « En 3 heures » : ce qui suit est une durée, rien d'autre ; `during` : une durée ou un complément.
    case lasting, during
    /// « Quarter past 3 » (ClockWords).
    case clock(ClockWords.Time)
    /// « halb vier » (3 h 30), « half past 3 ».
    case halfTo, halfPast
    // Refus
    case person, refusal(DrinkPhraseParser.Refusal), unknown
}

struct DrinkToken: Equatable {
    enum Kind: Equatable { case word, digits, pause, colon, symbol }
    let text: String
    let kind: Kind
}

struct DrinkLexicon {
    let language: String
    private(set) var tags: [String: DrinkTag] = [:]
    private(set) var longest = 1

    /// Les mots qui disent « je », et les verbes qui le portent.
    var firstPerson: Set<String> { Self.firstPersons[language] ?? [] }

    private static let firstPersons: [String: Set<String>] = [
        "fr": ["je", "j'", "j'ai", "jai", "g"], "en": ["i", "i'm", "im", "i've", "ive"], "de": ["ich"], "nl": ["ik"],
        "es": ["yo", "he", "bebi", "tome", "acabo", "termine"], "it": ["io", "ho", "bevvi"],
        "pt": ["eu", "bebi", "tomei", "acabei", "acabo", "terminei"], "ja": ["私", "僕", "俺"], "zh-Hans": ["我"],
    ]

    /// « À 9 », « around 9 », « le 9 » : ces mots ne font pas une heure, mais le nombre qui suit peut en être une.
    var beforeHours: Set<String> { Self.hourOpenings[language] ?? [] }

    private static let hourOpenings: [String: Set<String>] = [
        "fr": ["a", "les", "des"], "en": ["around", "from", "the"], "de": ["die"], "nl": ["de"], "es": ["la", "las"], "it": ["le"], "pt": ["as", "umas"],
    ]

    /// - Parameter rows: un rôle, et ses écritures séparées par « | ».
    init(_ language: String, _ rows: [DrinkTag: String]) {
        self.language = language
        for (spelling, value) in NumberWords.table(language) { addSpelled(spelling, .number(value)) }
        for (spelling, time) in ClockWords.table(language) { addSpelled(spelling, .clock(time)) }
        for spelling in Self.activities(language) { _ = add(spelling, .activity) }
        // La langue l'emporte sur les mots communs : « latte » est du lait en italien.
        for table in [DrinkLexicon.common, rows] {
            var seen: [String: DrinkTag] = [:]
            for (tag, spellings) in table {
                for spelling in spellings.split(separator: "|") {
                    guard let key = add(String(spelling), tag) else { continue }
                    // Deux rôles pour un mot : l'ordre du dictionnaire déciderait, au hasard.
                    assert(seen[key] == nil || seen[key] == tag, "\(language) : \(spelling)")
                    seen[key] = tag
                }
            }
        }
    }

    /// Des milliers de nombres et d'heures, écrits d'avance sans accents ni ponctuation : rien à découper.
    private mutating func addSpelled(_ spelling: String, _ tag: DrinkTag) {
        guard !AssistantText.isSpaceless(language) else { return _ = add(spelling, tag) }
        tags[spelling] = tag
        longest = max(longest, spelling.count(where: { $0 == " " }) + 1)
    }

    private mutating func add(_ spelling: String, _ tag: DrinkTag) -> String? {
        let tokens = Self.tokens(spelling, language: language)
        guard !tokens.isEmpty else { return nil }
        let key = Self.key(tokens[...])
        tags[key] = tag
        longest = max(longest, tokens.count)
        return key
    }

    static func key(_ tokens: ArraySlice<DrinkToken>) -> String {
        tokens.map { $0.kind == .pause ? "," : $0.text }.joined(separator: " ")
    }

    private static let common: [DrinkTag: String] = [
        .unit(1): "ml|mls|cc", .unit(10): "cl|cls", .unit(100): "dl", .unit(1_000): "l|lt|ltr", .ounce: "oz|ozs|fl oz", .times: "x|×",
        .filler: "💧|👍|🙂|😊|~|≈|ok", .and: "+|&", .drink("soda"): "coca|coca cola|coke|cola|pepsi|fanta|sprite|orangina|7up|soda",
        .drink("sparkling"): "perrier|badoit|san pellegrino|pellegrino", .espresso: "espresso|espressos|expresso|expressos|ristretto|nespresso",
        .drink("coffee"): "latte|cappuccino|cappuccinos|americano|macchiato|flat white|nescafe",
        .drink("water"): "evian|vittel|volvic|h2o",
        .refusal(.otherDrink): "whisky|whiskey|vodka|gin|rum|tequila|smoothie|cocktail|prosecco|champagne|red bull|redbull|heineken|kombucha|🍺|🍷",
    ]

    // MARK: Découpage

    /// Les jetons d'une phrase : « 25cl » en deux, « l'eau » en « l' » et
    /// « eau », un caractère par jeton en japonais et en chinois.
    static func tokens(_ raw: String, language: String) -> [DrinkToken] {
        let spaceless = AssistantText.isSpaceless(language)
        let text = Array(prepared(raw, language: language))
        var tokens: [DrinkToken] = []
        var index = 0
        func run(_ matches: (Character) -> Bool) -> String {
            let start = index
            while index < text.count, matches(text[index]) { index += 1 }
            return String(text[start..<index])
        }
        while index < text.count {
            let character = text[index]
            if character.isWhitespace {
                index += 1
            } else if character.isASCIIDigit {
                tokens.append(DrinkToken(text: digits(in: text, from: &index), kind: .digits))
            } else if spaceless, NumberWords.isChineseNumeral(character) {
                tokens.append(DrinkToken(text: run(NumberWords.isChineseNumeral), kind: .word))
            } else if spaceless, !character.isASCII, character.isLetter {
                tokens.append(DrinkToken(text: String(character), kind: .word))
                index += 1
            } else if character.isLetter {
                var word = run { $0.isLetter && !(spaceless && !$0.isASCII) }
                if index < text.count, text[index] == "'" { word += "'"; index += 1 }
                tokens.append(DrinkToken(text: word, kind: .word))
            } else {
                let isColon = character == ":" && index > 0 && text[index - 1].isASCIIDigit
                    && index + 1 < text.count && text[index + 1].isASCIIDigit
                // « -25 cl » n'est pas une prise ; « demi-litre » en est une.
                let isMinus = "-−".contains(character) && (index == 0 || text[index - 1].isWhitespace)
                    && index + 1 < text.count && text[index + 1].isASCIIDigit
                let kind: DrinkToken.Kind = isColon ? .colon : isMinus || !character.isPunctuation || "%@#&*\\_".contains(character) ? .symbol : .pause
                // Le trait d'union sépare deux mots sans les éloigner.
                if !"-'".contains(character) || isMinus { tokens.append(DrinkToken(text: String(character), kind: kind)) }
                index += 1
            }
        }
        return tokens
    }

    /// « 1,5 », « 1.500 », « 1/2 ».
    private static func digits(in text: [Character], from index: inout Int) -> String {
        let start = index
        while index < text.count {
            let isSeparator = ".,/".contains(text[index]) && index + 1 < text.count && text[index + 1].isASCIIDigit
            guard text[index].isASCIIDigit || isSeparator else { break }
            index += 1
        }
        return String(text[start..<index])
    }

    private static let vulgarFractions = ["½": "1/2", "⅓": "1/3", "⅔": "2/3", "¼": "1/4", "¾": "3/4"]

    private static func prepared(_ raw: String, language: String) -> String {
        var text = vulgarFractions.reduce(raw) { $0.replacingOccurrences(of: $1.key, with: " \($1.value) ") }
        // « 1 500 » : l'espace insécable groupe toujours les milliers, l'espace ordinaire en français.
        let space = language == "fr" ? "[ \u{a0}\u{202f}]" : "[\u{a0}\u{202f}]"
        text = text.replacingOccurrences(of: "(?<![0-9.,/])([1-9][0-9]{0,2})\(space)([0-9]{3})(?![0-9])", with: "$1$2", options: .regularExpression)
        text = AssistantText.fold(text, language: language)
        if language == "fr" {
            // « j ai bu un verre d eau » : l'apostrophe remplacée par une espace.
            text = text.replacingOccurrences(of: #"\b([jdnmst]|qu) (?=[aeiouyh])"#, with: "$1'", options: .regularExpression)
        }
        return text.replacingOccurrences(of: #"\b([ap])\. ?m\b\.?"#, with: "$1m", options: .regularExpression)
            .replacingOccurrences(of: "fl. oz", with: "fl oz")
    }
}

private extension Character {
    var isASCIIDigit: Bool { isASCII && isNumber }
}
