//
//  DrinkPhraseReviewTests.swift
//  HydroBarTests
//
//  Les saisies de la relecture : aucune prise fausse, dans aucune des 9
//  langues. Avoir n'est pas boire, la nuit est la nuit, un quart d'heure ne
//  change pas la quantité.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct DrinkPhraseReviewTests {
    private static let languages = DrinkPhraseReviewCorpus.intakes.keys.sorted()
    private static let locales = [
        "fr": "fr_FR", "en": "en_US", "de": "de_DE", "es": "es_ES", "it": "it_IT",
        "ja": "ja_JP", "nl": "nl_NL", "pt": "pt_BR", "zh-Hans": "zh_CN",
    ]
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        return calendar
    }()

    private static func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    /// « 250 coffee 1 09:00 » : la quantité, la boisson, les jours en arrière, l'heure.
    private func read(_ raw: String, _ language: String = "fr", now: Date = Self.date(23, 17, 30)) -> String {
        let parser = DrinkPhraseParser(language: language, customDrinks: [], presets: [.water(200), .water(500), .water(750)], now: now,
                                       calendar: Self.calendar, locale: Locale(identifier: Self.locales[language] ?? "en_US"))
        func moment(_ date: Date) -> String {
            let parts = Self.calendar.dateComponents([.day, .hour, .minute], from: date)
            return "\(23 - (parts.day ?? 0)) " + String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
        }
        switch parser.parse(raw) {
        case .proposal(let found): return "\(Int(found.ml.rounded())) \(found.drinkID) \(moment(found.date))"
        case .missingAmount(let drinkID, let date): return "? \(drinkID) \(moment(date))"
        case .outOfRange: return "hors bornes"
        case .notAnIntake: return "—"
        }
    }

    // MARK: Corpus

    @Test(arguments: languages) func intakesAreExact(language: String) throws {
        let rows = try #require(DrinkPhraseReviewCorpus.intakes[language]).split(separator: "|").map(String.init)
        #expect(rows.count >= 30)
        for row in rows {
            let parts = row.components(separatedBy: " = ")
            try #require(parts.count == 2, "\(row)")
            #expect(read(parts[0], language) == parts[1], "\(language) : \(parts[0])")
        }
    }

    @Test(arguments: languages) func refusalsAreNeverIntakes(language: String) throws {
        let rows = try #require(DrinkPhraseReviewCorpus.refusals[language]).split(separator: "|").map(String.init)
        #expect(rows.count >= 30)
        for raw in rows { #expect(read(raw, language) == "—", "\(language) : \(raw)") }
    }

    @Test(arguments: languages) func secondReview(language: String) throws {
        let intakes = try #require(DrinkPhraseSecondCorpus.intakes[language]).split(separator: "|").map(String.init)
        for row in intakes {
            let parts = row.components(separatedBy: " = ")
            try #require(parts.count == 2, "\(row)")
            #expect(read(parts[0], language) == parts[1], "\(language) : \(parts[0])")
        }
        for raw in try #require(DrinkPhraseSecondCorpus.refusals[language]).split(separator: "|").map(String.init) {
            #expect(read(raw, language) == "—", "\(language) : \(raw)")
        }
        // Une phrase d'alerte n'est jamais une saisie.
        let alerts = try #require(HealthAlertSecondCorpus.all[language])
        for raw in alerts.emergency { #expect(read(raw, language) == "—", "\(language) : \(raw)") }
    }

    /// Ce qui reste, reste dehors : un mot inconnu avant la quantité suffit à refuser.
    @Test func whatIsLeftIsNotDrunk() {
        for raw in ["il reste 1 litre d'eau dans le frigo", "il y a 1 litre d'eau dans le frigo", "après le sport reste 50 cl",
                    "il me reste encore 50 cl", "il me faut encore 50 cl"] {
            #expect(read(raw) == "—", "\(raw)")
        }
        #expect(read("encore 50 cl") == "500 water 0 17:30")
        #expect(read("50 cl de plus") == "500 water 0 17:30")
    }

    // MARK: Médicaments

    /// Un médicament dans la phrase : une prise seulement si la boisson est nommée.
    @Test func aMedicineNeedsANamedDrink() {
        #expect(read("un verre d'eau avec mon médicament") == "200 water 0 17:30")
        #expect(read("un café de 20 cl avec mon cachet") == "200 coffee 0 17:30")
        for raw in ["un verre avec mon médicament", "25 cl avec mon médicament", "une bouteille de cachets", "j'ai bu une bouteille de médicaments",
                    "j'ai bu une bouteille de vitamines", "un verre de comprimés", "une bouteille de vitamines avec de l'eau"] {
            #expect(read(raw) == "—", "\(raw)")
        }
        #expect(read("a whole bottle of pills", "en") == "—")
        #expect(read("I drank a bottle of pills with a glass of water", "en") == "—")
    }

    /// « Une bouteille de X » n'est jamais de l'eau.
    @Test func anUnknownContentIsNotWater() {
        for (language, raw) in [("fr", "j'ai bu une bouteille de trucmuche"), ("en", "I drank a bottle of whatsit"), ("de", "eine Flasche Dingsbums getrunken"),
                                ("es", "bebí una botella de cosa"), ("it", "ho bevuto una bottiglia di robaccia"), ("nl", "een fles spul gedronken"),
                                ("pt", "bebi uma garrafa de troço"), ("ja", "謎のボトルを1本飲んだ"), ("zh-Hans", "喝了一瓶神秘液体")] {
            #expect(read(raw, language) == "—", "\(raw)")
        }
    }

    // MARK: Avoir n'est pas boire

    @Test func owningIsNotDrinking() {
        for (language, raw) in [("fr", "j'ai une gourde de 75 cl"), ("fr", "j'ai un verre d'eau devant moi"), ("en", "i have 20 oz"),
                                ("de", "ich habe noch 500 ml"), ("it", "ho una borraccia da 750 ml"), ("nl", "ik heb een fles van 750 ml")] {
            #expect(read(raw, language) == "—", "\(raw)")
        }
        #expect(read("j'ai fini ma gourde de 75 cl") == "750 water 0 17:30")
        #expect(read("heute habe ich 500 ml getrunken", "de") == "500 water 0 17:30")
        #expect(read("habe ich heute 500 ml getrunken", "de") == "—")
        #expect(read("ik heb een glas water op", "nl") == "200 water 0 17:30")
        // Un verre entre amis, « je bois 2 litres » : rien ne dit que c'est une prise d'eau.
        #expect(read("j'ai bu un verre avec des amis") == "—")
        #expect(read("j'ai bu un verre d'eau avec des amis") == "200 water 0 17:30")
        #expect(read("je bois 2 litres d'eau") == "—")
        #expect(read("je bois 25 cl d'eau") == "250 water 0 17:30")
    }

    // MARK: Heures

    /// De 1 à 12 sans précision : aujourd'hui, la plus récente des deux heures
    /// passées ; un autre jour, l'heure dite.
    @Test(arguments: [
        ("25 cl à 4 heures", "0 16:00"), ("25 cl à 5h", "0 17:00"), ("25 cl à 6h", "0 06:00"), ("25 cl à 11h", "0 11:00"), ("25 cl à 12h", "0 12:00"),
        ("25 cl à 04:30", "0 04:30"), ("25 cl à 4h du matin", "0 04:00"), ("25 cl hier à 8h", "1 08:00"), ("25 cl hier à 8h du soir", "1 20:00"),
        ("25 cl à 5h35", "0 17:30"),
    ]) func theMostRecentHour(raw: String, moment: String) {
        #expect(read(raw) == "250 water \(moment)")
    }

    /// Après minuit, le soir est celui d'hier.
    @Test func afterMidnight() {
        let night = Self.date(23, 0, 20)
        #expect(read("25 cl à 23h", now: night) == "250 water 1 23:00")
        #expect(read("25 cl à 11h", now: night) == "250 water 1 23:00")
        #expect(read("25 cl ce soir à 22h", now: night) == "250 water 1 22:00")
        #expect(read("25 cl à 23h ce matin", now: night) == "—")
        #expect(read("25 cl ce soir à 1h") == "—")
        #expect(read("25 cl hier soir à 5h du matin") == "250 water 0 05:00")
        #expect(read("25 cl ce soir à 1h", now: Self.date(23, 1, 30)) == "250 water 0 01:00")
        #expect(read("25 cl à 23h", now: Self.date(23, 6)) == "—")
    }

    @Test(arguments: [
        ("fr", "25 cl hier soir à 1h", "0 01:00"), ("en", "250 ml at 2 at night", "0 02:00"), ("en", "last night at 11 i drank 250 ml", "1 23:00"),
        ("en", "last night at 12 i drank 250 ml", "0 00:00"), ("de", "250 ml gestern abend um 1", "0 01:00"), ("de", "250 ml nachts um 2", "0 02:00"),
        ("de", "gestern nacht 250 ml getrunken", "0 03:00"), ("es", "250 ml a las 2 de la noche", "0 02:00"),
        ("es", "250 ml a las 10 de la noche ayer", "1 22:00"),
        ("it", "250 ml ieri notte alle 2", "0 02:00"), ("nl", "250 ml gisteravond om 1 uur", "0 01:00"), ("pt", "250 ml às 2 da madrugada", "0 02:00"),
        ("ja", "夜中の2時に水250ml", "0 02:00"), ("zh-Hans", "半夜两点喝了250毫升水", "0 02:00"), ("en", "250 ml last night at 2 am", "0 02:00"),
        ("fr", "25 cl hier soir à 2h du matin", "0 02:00"),
    ]) func nightIsNight(language: String, raw: String, moment: String) {
        #expect(read(raw, language) == "250 water \(moment)", "\(raw)")
    }

    /// Un quart d'heure change l'heure, jamais la quantité.
    @Test(arguments: [
        ("fr", "un verre d'eau à trois heures et quart", "0 15:15"), ("fr", "un verre d'eau à quatre heures moins dix", "0 15:50"),
        ("en", "a glass of water at quarter past 3", "0 15:15"), ("en", "a glass of water at ten to four", "0 15:50"),
        ("de", "um viertel nach drei ein glas wasser", "0 15:15"), ("de", "um viertel vier ein glas wasser", "0 15:15"),
        ("de", "um halb drei ein glas wasser", "0 14:30"), ("de", "um fünf nach halb vier ein glas wasser", "0 15:35"),
        ("es", "a las tres y cuarto un vaso de agua", "0 15:15"), ("es", "a la una y cuarto un vaso de agua", "0 13:15"),
        ("it", "alle tre e un quarto un bicchiere d'acqua", "0 15:15"), ("it", "all'una e mezza un bicchiere d'acqua", "0 13:30"),
        ("nl", "om half drie een glas water", "0 14:30"), ("nl", "om kwart over drie een glas water", "0 15:15"),
        ("pt", "às três e um quarto um copo de água", "0 15:15"), ("pt", "às quinze para as quatro um copo de água", "0 15:45"),
        ("ja", "4時10分前にコップ1杯の水", "0 15:50"), ("de", "um halb eins ein glas wasser", "0 12:30"),
    ]) func quarterHours(language: String, raw: String, moment: String) {
        #expect(read(raw, language) == "200 water \(moment)", "\(raw)")
    }

    /// Une durée n'est pas une heure ; un quart de verre reste un quart de verre.
    @Test func durationsAndQuartersOfAGlass() {
        #expect(read("1 litre d'eau en 3 heures") == "—")
        // Sans « at », « a las », ce ne sont pas des heures sûres.
        #expect(read("250 ml ten to four", "en") == "—")
        #expect(read("tres y cuarto un vaso de agua", "es") == "—")
        #expect(read("cuarto un vaso de agua", "es") == "—")
        #expect(read("un quart de verre d'eau") == "50 water 0 17:30")
        #expect(read("a quarter of a glass of water", "en") == "50 water 0 17:30")
        #expect(read("half a glass of water", "en") == "100 water 0 17:30")
    }

    /// Une espace invisible collée avec le texte, un point décimal après les milliers.
    @Test func pastedText() {
        #expect(read("\u{200b}25 cl d'eau\u{feff}") == "250 water 0 17:30")
        #expect(read("1.250 l d'eau") == "1250 water 0 17:30")
        #expect(read("1.250 ml Wasser", "de") == "1250 water 0 17:30")
    }
}
