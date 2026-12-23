//
//  DrinkPhraseParserTests.swift
//  HydroBarTests
//
//  Une fausse saisie est plus grave qu'une saisie manquée : aucune n'est
//  admise, ni une quantité, une boisson ou une heure fausses. Corpus :
//  DrinkPhraseCorpus.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct DrinkPhraseParserTests {
    private typealias Proposal = DrinkPhraseParser.Proposal
    private static let languages = DrinkPhraseCorpus.intakes.keys.sorted()
    private static let locales = [
        "fr": "fr_FR", "en": "en_US", "de": "de_DE", "es": "es_ES", "it": "it_IT",
        "ja": "ja_JP", "nl": "nl_NL", "pt": "pt_BR", "zh-Hans": "zh_CN",
    ]
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        return calendar
    }()
    /// Mercredi 23 décembre 2026, 17 h 30.
    private static let now = date(23, 17, 30)

    private static func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    private static func custom(_ name: String, id: String = "custom") -> DrinkKind {
        DrinkKind(id: id, name: name, symbol: "drop.fill", tint: 0, factor: 1, archived: false, modifiedAt: .distantPast)
    }

    private func parser(_ language: String, now: Date = Self.now, custom: [DrinkKind]? = nil, presets: [QuickPreset] = [],
                        locale: String? = nil) -> DrinkPhraseParser {
        let known = DrinkPhraseCorpus.customNames[language].map { [Self.custom($0)] } ?? []
        return DrinkPhraseParser(language: language, customDrinks: custom ?? known, presets: presets, now: now, calendar: Self.calendar,
                                 locale: Locale(identifier: locale ?? Self.locales[language] ?? "en_US"))
    }

    // MARK: Corpus

    /// « 250 coffee 9:00 » (DrinkPhraseCorpus).
    private static func expected(_ code: String) throws -> DrinkPhraseParser.Result {
        var parts = code.split(separator: " ").map(String.init)
        let amount = parts.removeFirst()
        var drinkID = "water"
        if let first = parts.first, first.first?.isLetter == true { drinkID = parts.removeFirst() }
        var moment = now
        if let first = parts.first, first.hasSuffix("m") {
            moment = now.addingTimeInterval(60 * (try #require(Double(first.dropLast()))))
        } else if let last = parts.last {
            let clock = last.split(separator: ":").compactMap { Int($0) }
            try #require(clock.count == 2)
            moment = date(23 + (parts.count == 2 ? try #require(Int(parts[0])) : 0), clock[0], clock[1])
        }
        guard amount != "?" else { return .missingAmount(drinkID: drinkID, date: moment) }
        let ml = try #require(Double(amount.replacingOccurrences(of: "~", with: "")))
        return .proposal(Proposal(ml: ml, drinkID: drinkID, date: moment, isEstimated: amount.hasPrefix("~")))
    }

    private static func matches(_ found: DrinkPhraseParser.Result, _ expected: DrinkPhraseParser.Result) -> Bool {
        guard case .proposal(let a) = found, case .proposal(let b) = expected else { return found == expected }
        return abs(a.ml - b.ml) < 0.5 && a.drinkID == b.drinkID && a.date == b.date && a.isEstimated == b.isEstimated
    }

    @Test(arguments: languages) func corpusIsLargeEnough(language: String) throws {
        let main = ["fr", "en"].contains(language)
        #expect(try #require(DrinkPhraseCorpus.intakes[language]).count >= (main ? 40 : 20))
        #expect(try #require(DrinkPhraseCorpus.refusals[language]).count >= (main ? 15 : 10))
    }

    /// 95 % des saisies en français et en anglais, 90 % ailleurs. Une phrase
    /// ratée ne donne jamais une prise fausse.
    @Test(arguments: languages) func intakesAreUnderstood(language: String) throws {
        let rows = try #require(DrinkPhraseCorpus.intakes[language])
        var missed: [String] = []
        for row in rows {
            let parts = row.components(separatedBy: " | ")
            try #require(parts.count == 2, "\(row)")
            let found = parser(language).parse(parts[0])
            guard !Self.matches(found, try Self.expected(parts[1])) else { continue }
            missed.append("\(row) → \(found)")
            if case .proposal = found { Issue.record("Prise fausse, \(language) : \(row) → \(found)") }
        }
        let rate = 1 - Double(missed.count) / Double(rows.count)
        print("TAUX \(language) : \(rows.count - missed.count)/\(rows.count)", missed.joined(separator: "\n  "))
        #expect(rate >= (["fr", "en"].contains(language) ? 0.95 : 0.9), "\(language) : \(missed)")
    }

    @Test(arguments: languages) func refusalsAreNeverIntakes(language: String) throws {
        for raw in try #require(DrinkPhraseCorpus.refusals[language]) {
            #expect(parser(language).parse(raw) == .notAnIntake, "\(language) : \(raw)")
        }
    }

    /// Une phrase est comprise dans la langue de l'app et en anglais.
    @Test(arguments: languages) func englishIsAlwaysUnderstood(language: String) throws {
        let parser = parser(language, custom: [Self.custom("Iced Tea Home")], locale: "en_US")
        let rows = try #require(DrinkPhraseCorpus.intakes["en"])
        let understood = try rows.filter { row in
            let parts = row.components(separatedBy: " | ")
            return Self.matches(parser.parse(parts[0]), try Self.expected(parts[1]))
        }
        #expect(Double(understood.count) / Double(rows.count) >= 0.95, "\(language)")
        for raw in try #require(DrinkPhraseCorpus.refusals["en"]) {
            #expect(parser.parse(raw) == .notAnIntake, "\(language) : \(raw)")
        }
    }

    // MARK: Refus

    /// Chaque refus a sa raison : la phrase ne passe pas seulement parce qu'un
    /// mot est inconnu.
    @Test func refusalsHaveTheRightReason() {
        let expected: [(String, String, DrinkPhraseParser.Refusal)] = [
            ("fr", "je n'ai pas bu 25 cl", .negation), ("en", "I didn't drink 8 oz", .negation), ("de", "ich habe kein Wasser getrunken", .negation),
            ("es", "no bebí 25 cl", .negation), ("it", "non ho bevuto 25 cl", .negation), ("ja", "水を200ml飲んでない", .negation),
            ("nl", "ik heb 25 cl niet gedronken", .negation), ("pt", "não bebi 25 cl", .negation), ("zh-Hans", "我没喝200毫升水", .negation),
            ("fr", "ma mère a bu 25 cl", .thirdPerson), ("en", "she drank 8 oz", .thirdPerson), ("de", "er hat 25 cl getrunken", .thirdPerson),
            ("es", "mi madre bebió 25 cl", .thirdPerson), ("it", "mia madre ha bevuto 25 cl", .thirdPerson), ("ja", "母が200ml飲んだ", .thirdPerson),
            ("nl", "mijn moeder heeft 25 cl gedronken", .thirdPerson), ("pt", "minha mãe bebeu 25 cl", .thirdPerson),
            ("zh-Hans", "妈妈喝了200毫升水", .thirdPerson),
            ("fr", "je vais boire 25 cl", .future), ("en", "I'll drink 8 oz", .future), ("de", "ich werde 25 cl trinken", .future),
            ("es", "voy a beber 25 cl", .future), ("it", "berrò 25 cl", .future), ("ja", "これから200ml飲む", .future),
            ("nl", "ik ga 25 cl drinken", .future), ("pt", "vou beber 25 cl", .future), ("zh-Hans", "我要喝200毫升水", .future),
            ("fr", "j'ai bu 25 cl ?", .question), ("fr", "combien font 25 cl", .question), ("ja", "200ml飲みましたか", .question),
            ("fr", "25 cl de vin", .otherDrink), ("fr", "un café et un thé de 25 cl", .severalDrinks),
            ("fr", "25 cl il y a 8 jours", .tooOld), ("fr", "25 cl de trucmuche", .unclear),
        ]
        for (language, raw, reason) in expected {
            #expect(parser(language).refusal(of: raw) == reason, "\(language) : \(raw)")
        }
        #expect(parser("fr").refusal(of: "j'ai bu 25 cl") == nil)
    }

    /// Dans le doute, rien : quantités qui se contredisent, nombres sans unité.
    @Test(arguments: [
        "", "   ", "bonjour", "250", "j'ai bu 250", "un verre 2", "deux verres, 40 cl", "50 cl dans une bouteille de 1 l", "-25 cl", "25 cl €",
        "un café à 25 euros", "un thé pour ma mère de 25 cl", "25 cl depuis 2 heures", "eau", "café", "verre d'eau à 25 h", "une canette",
        "20 cl et 30 cl", "un verre d'eau et 20 cl", "25 cl hier il y a 2 heures", "je bois un café le matin", "25 cl d'orange", "25 cl 🍺",
        "un café avec du rhum",
        "25 cl à 23 h", "ajoute 25 cl à mon objectif", "un verre d'eau par jour",
    ]) func inDoubtNothing(raw: String) {
        #expect(parser("fr").parse(raw) == .notAnIntake, "\(raw)")
    }

    // MARK: Quantités

    @Test(arguments: [
        ("en_US", "10 oz", 295.7353), ("en_GB", "10 oz", 284.1306), ("en_CA", "10 oz", 295.7353), ("en_US", "1 pint of water", 473),
        ("en_GB", "1 pint of water", 568), ("en_AU", "1 pint of water", 568), ("en_US", "10 fl oz", 295.7353), ("en_US", "3 dl", 300), ("en_US", "33 cl", 330),
        ("en_US", "0.25 l", 250), ("en_US", "0.250 l", 250), ("en_US", "1,500 ml", 1500), ("fr_FR", "1.5 l", 1500), ("de_DE", "1.500 ml", 1500),
        ("en_US", "250ml", 250), ("en_US", "1½ l", 1500), ("en_US", "1 1/2 l", 1500), ("en_US", "3/4 l", 750),
    ]) func units(locale: String, raw: String, ml: Double) {
        guard case .proposal(let found) = parser("en", locale: locale).parse(raw) else {
            Issue.record("\(raw) : pas comprise")
            return
        }
        #expect(abs(found.ml - ml) < 0.01, "\(raw) \(locale) : \(found.ml)")
        #expect(!found.isEstimated)
    }

    @Test func amountsOutsideTheManualBounds() {
        for raw in ["0 ml", "0,5 ml", "6 litres d'eau", "5001 ml", "j'ai bu 10 bouteilles d'eau"] {
            #expect(parser("fr").parse(raw) == .outOfRange, "\(raw)")
        }
        #expect(ml("5 000 ml") == 5_000)
        #expect(ml("1 ml") == 1)
        // Une phrase refusée ne parle jamais de bornes.
        #expect(parser("fr").parse("ma mère a bu 10 litres") == .notAnIntake)
    }

    /// Pour l'eau, « un verre » prend la touche d'eau la plus proche de 250 ml.
    @Test func aGlassOfWaterFollowsThePresets() {
        let coffee = QuickPreset(ml: 250, drinkID: "coffee")
        func glass(_ raw: String, _ presets: [QuickPreset]) -> Double? { ml(raw, presets: presets) }
        #expect(glass("un verre d'eau", [.water(200), .water(500)]) == 200)
        #expect(glass("un verre", [.water(180), .water(280)]) == 280)
        #expect(glass("deux verres d'eau", [.water(200)]) == 400)
        #expect(glass("un verre d'eau", [.water(149), .water(301), coffee]) == 250)
        #expect(glass("un verre de lait", [.water(200)]) == 250)
        #expect(glass("une tasse d'eau", [.water(250)]) == 200)
        #expect(glass("un verre d'eau", [.water(150)]) == 150)
        #expect(glass("un verre d'eau", [.water(300)]) == 300)
    }

    /// Une grande bouteille n'a pas de taille connue pour le lait ou le soda.
    @Test func aBottleIsOnlyKnownForWater() {
        #expect(ml("une bouteille d'eau") == 750)
        #expect(parser("fr").parse("une bouteille de coca") == .missingAmount(drinkID: "soda", date: Self.now))
        #expect(ml("une bouteille de coca de 50 cl") == 500)
        #expect(ml("une petite bouteille de coca") == 500)
    }

    /// Nombres en lettres : « vingt et un », « quatre-vingt-dix », « cent ».
    @Test(arguments: [
        ("fr", "vingt et un cl", 210.0), ("fr", "quatre-vingt-dix ml", 90), ("fr", "soixante quinze cl", 750), ("fr", "cent cinquante ml", 150),
        ("fr", "deux cents ml", 200), ("fr", "septante cinq cl", 750), ("en", "three hundred and thirty ml", 330), ("en", "twenty-five cl", 250),
        ("de", "dreiunddreißig cl", 330), ("de", "dreihundertdreissig ml", 330), ("es", "treinta y tres cl", 330), ("es", "quinientos ml", 500),
        ("it", "trentatré cl", 330), ("it", "ventuno cl", 210), ("nl", "drieëndertig cl", 330), ("nl", "honderdvijftig ml", 150),
        ("pt", "trinta e três cl", 330), ("pt", "quinhentos ml", 500), ("ja", "三百ミリリットル", 300), ("ja", "千五百ml", 1500),
        ("zh-Hans", "两百毫升", 200), ("zh-Hans", "三百五十毫升", 350), ("zh-Hans", "三百五毫升", 350), ("zh-Hans", "一百零五毫升", 105),
    ]) func numbersInWords(language: String, raw: String, expected: Double) {
        #expect(parser(language).parse(raw) == .proposal(Proposal(ml: expected, drinkID: "water", date: Self.now, isEstimated: false)), "\(raw)")
    }

    // MARK: Boissons perso

    @Test func theLongestNameWins() {
        let drinks = [Self.custom("Thé", id: "short"), Self.custom("Thé glacé maison", id: "long"), Self.custom("Bière sans alcool", id: "beer")]
        func drink(_ raw: String) -> String? {
            guard case .proposal(let found) = parser("fr", custom: drinks).parse(raw) else { return nil }
            return found.drinkID
        }
        #expect(drink("25 cl de thé glacé maison") == "long")
        #expect(drink("25 cl de the glace MAISON") == "long")
        #expect(drink("25 cl de thé") == "short")
        #expect(drink("25 cl de thé vert") == "tea")
        #expect(drink("25 cl de bière sans alcool") == "beer")
        #expect(drink("25 cl de bière") == nil)
    }

    /// Un nom perso fait d'un mot courant ne casse pas les autres phrases.
    @Test func oddCustomNamesAreHarmless() {
        let drinks = ["", "!!", "25", "Un", "Cl", "Verre", "💪"].enumerated().map { Self.custom($1, id: "odd\($0)") }
        #expect(parser("fr", custom: drinks).parse("un café de 25 cl")
            == .proposal(Proposal(ml: 250, drinkID: "coffee", date: Self.now, isEstimated: false)))
    }

    // MARK: Moments

    private func ml(_ raw: String, presets: [QuickPreset] = []) -> Double? {
        guard case .proposal(let found) = parser("fr", presets: presets).parse(raw) else { return nil }
        return found.ml
    }

    private func moment(_ raw: String, _ language: String = "fr", now: Date = Self.now) -> Date? {
        guard case .proposal(let found) = parser(language, now: now).parse(raw) else { return nil }
        return found.date
    }

    /// Un moment du jour pas encore passé : maintenant.
    @Test func neverInTheFuture() {
        let early = Self.date(23, 7, 10)
        for raw in ["25 cl ce matin", "25 cl à midi", "25 cl cet après-midi", "25 cl ce soir"] {
            #expect(moment(raw, now: early) == early, "\(raw)")
        }
        #expect(moment("25 cl ce soir", now: Self.date(23, 21)) == Self.date(23, 20))
        // L'heure qui arrive dans quelques minutes est maintenant ; plus loin, c'est un projet.
        #expect(moment("25 cl à 17h35") == Self.now)
        #expect(moment("25 cl à 19h") == nil)
        #expect(moment("25 cl hier à 19h") == Self.date(22, 19))
    }

    @Test func sevenDaysBackAtMost() {
        #expect(moment("25 cl il y a 7 jours") == Self.date(16, 12))
        #expect(moment("25 cl il y a 8 jours") == nil)
        #expect(moment("25 cl il y a 200 heures") == nil)
        #expect(moment("25 cl il y a 3 jours") == Self.date(20, 12))
    }

    @Test(arguments: [
        ("en", "8 oz at 4 pm", 23, 16, 0), ("en", "8 oz at 4", 23, 16, 0), ("en", "8 oz at 9", 23, 9, 0), ("en", "8 oz at 12 pm", 23, 12, 0),
        ("en", "8 oz at 12 am", 23, 0, 0), ("en", "8 oz yesterday at 9:15 p.m.", 22, 21, 15), ("en", "8 oz at half past 3", 23, 15, 30),
        ("en", "8 oz at 5", 23, 17, 0), ("en", "8 oz at 6", 23, 6, 0), ("fr", "25 cl à 16h05", 23, 16, 5), ("fr", "25 cl à 4 heures", 23, 16, 0),
        ("fr", "25 cl à 16 heures et demie", 23, 16, 30), ("fr", "25 cl cet après-midi à 4 h", 23, 16, 0), ("fr", "25 cl hier soir à 10 h", 22, 22, 0),
        ("fr", "25 cl avant-hier soir", 21, 20, 0), ("de", "25 cl um 16.30 Uhr", 23, 16, 30), ("es", "25 cl a las 4 y media de la tarde", 23, 16, 30),
        ("it", "25 cl alle 16 e mezza", 23, 16, 30), ("nl", "25 cl om half vier", 23, 15, 30), ("pt", "25 cl às 4 da tarde", 23, 16, 0),
        ("ja", "昨日の午後4時に水200ml", 22, 16, 0), ("zh-Hans", "昨天下午四点半喝了200毫升水", 22, 16, 30),
    ]) func clocks(language: String, raw: String, day: Int, hour: Int, minute: Int) {
        #expect(moment(raw, language) == Self.date(day, hour, minute), "\(raw)")
    }

    // MARK: Robustesse

    /// Jamais de plantage, quelle que soit la phrase ou la langue.
    @Test func strangeInputIsRefusedQuietly() {
        let raws = [String(repeating: "25 cl ", count: 4_000), String(repeating: "9", count: 400) + " ml", "½½½ l", "1/0 l", "\u{0}\u{200d}", "h h h",
                    "à à à", "千千百百十十ml", "25 cl il y a 999999999999999999999 jours", "1:2:3:4", "NaN ml", "inf ml"]
        for language in Self.languages + ["", "xx", "fr-CA", "zh-Hant"] {
            for raw in raws {
                if case .proposal(let found) = parser(language).parse(raw) { Issue.record("\(language) : \(raw.prefix(20)) → \(found)") }
            }
        }
        #expect(parser("fr-CA").parse("25 cl d'eau") == .proposal(Proposal(ml: 250, drinkID: "water", date: Self.now, isEstimated: false)))
    }
}
