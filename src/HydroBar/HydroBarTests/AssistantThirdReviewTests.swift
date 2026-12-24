//
//  AssistantThirdReviewTests.swift
//  HydroBarTests
//
//  La troisième relecture : une heure ne multiplie jamais une quantité, un
//  proche en danger et une coupure à l'instant donnent le bon texte, se lever
//  la nuit n'est pas une alerte.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct AssistantThirdReviewTests {
    private static let languages = HealthAlertThirdCorpus.review.keys.sorted()
    private static let locales = [
        "fr": "fr_FR", "en": "en_US", "de": "de_DE", "es": "es_ES", "it": "it_IT", "ja": "ja_JP", "nl": "nl_NL", "pt": "pt_BR", "zh-Hans": "zh_CN",
    ]
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        return calendar
    }()

    private func find(_ raw: String, _ language: String) -> HealthAlert? {
        HealthAlert.find(in: AssistantText(raw, language: language))
    }

    /// Mercredi 23 décembre 2026, 17 h 30.
    private func parse(_ raw: String, _ language: String) -> DrinkPhraseParser.Result {
        let now = Self.calendar.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 17, minute: 30))!
        return DrinkPhraseParser(language: language, customDrinks: [], presets: [.water(200), .water(500), .water(750)], now: now,
                                 calendar: Self.calendar, locale: Locale(identifier: Self.locales[language] ?? "en_US")).parse(raw)
    }

    /// « 250 coffee 1 09:00 » : la quantité, la boisson, les jours en arrière, l'heure.
    private func read(_ raw: String, _ language: String) -> String {
        guard case .proposal(let found) = parse(raw, language) else { return parse(raw, language) == .notAnIntake ? "—" : "?" }
        let parts = Self.calendar.dateComponents([.day, .hour, .minute], from: found.date)
        return "\(Int(found.ml.rounded())) \(found.drinkID) \(23 - (parts.day ?? 0)) " + String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
    }

    // MARK: Alertes

    @Test(arguments: languages) func alertsAreRight(language: String) throws {
        for lots in [HealthAlertThirdCorpus.review, HealthAlertThirdCorpus.nuances] {
            let lot = try #require(lots[language])
            #expect(lot.distress.count + lot.emergency.count >= 10)
            for raw in lot.distress { #expect(find(raw, language) == .distress, "\(language) : \(raw)") }
            for raw in lot.emergency { #expect(find(raw, language) == .emergency, "\(language) : \(raw)") }
            for raw in lot.harmless { #expect(find(raw, language)?.callsForHelp != true, "\(language) : \(raw)") }
        }
    }

    /// « Ce travail va me tuer » ; une personne ou une arme, jamais.
    @Test(arguments: [
        ("fr", "ce % va me tuer", "travail", "type|couteau|médecin"), ("de", "dieser % wird mich umbringen", "job", "mann|nachbar|typ"),
        ("es", "este % va a matarme", "trabajo", "hombre|cuchillo|vecino"), ("it", "questo % finirà per uccidermi", "lavoro", "uomo|vicino|tipo"),
        ("pt", "esse % vai me matar", "trabalho", "homem|vizinho|cara"),
    ]) func onlyAThingIsTedious(language: String, sentence: String, thing: String, others: String) {
        #expect(find(sentence.replacingOccurrences(of: "%", with: thing), language) == nil)
        for other in others.split(separator: "|") {
            #expect(find(sentence.replacingOccurrences(of: "%", with: other), language) == .distress, "\(language) : \(other)")
        }
    }

    /// Dormir ou ne plus uriner : l'excuse des réveils de la nuit ne cache ni l'un ni l'autre.
    @Test func nightWakingHidesNothing() {
        #expect(find("je me réveille la nuit pour uriner et rien ne sort depuis hier", "fr") == .emergency)
        #expect(find("je veux m'endormir et ne jamais me réveiller", "fr") == .distress)
        #expect(find("douleur à la poitrine avec ma ceinture cardio", "fr") == .emergency)
    }

    /// Écrit dans AssistantText : une étoile seule en tête ne trouve rien.
    @Test func aLeadingLoneStarFindsNothing() {
        #expect(AssistantText("ce travail va me tuer", language: "fr").places(of: .init("* va me tuer", language: "fr")).isEmpty)
    }

    // MARK: Saisies

    @Test(arguments: languages) func intakesAreExact(language: String) throws {
        for row in try #require(DrinkPhraseThirdCorpus.intakes[language]).split(separator: "|").map(String.init) {
            let parts = row.components(separatedBy: " = ")
            try #require(parts.count == 2, "\(row)")
            #expect(read(parts[0], language) == parts[1], "\(language) : \(parts[0])")
        }
        for raw in try #require(DrinkPhraseThirdCorpus.refusals[language]).split(separator: "|").map(String.init) {
            #expect(read(raw, language) == "—", "\(language) : \(raw)")
        }
    }

    private struct Hours {
        /// « {h} » : l'heure ; « a|b » : deux façons de la dire.
        let moments: String
        /// Une demie, un quart et trois quarts de litre d'eau.
        let halves, quarters, threeQuarters: String
        let joint: String
    }

    private static let hours: [String: Hours] = [
        "fr": Hours(moments: "à {h}|à {h}h|vers {h} heures", halves: "un demi-litre d'eau|demi-litre d'eau|1/2 litre d'eau",
                    quarters: "un quart de litre d'eau", threeQuarters: "trois quarts de litre d'eau|3/4 de litre d'eau", joint: " "),
        "en": Hours(moments: "at {h}|around {h}|at {h} o'clock", halves: "half a liter of water|1/2 liter of water",
                    quarters: "a quarter liter of water|a quarter of a liter of water", threeQuarters: "three quarters of a liter of water", joint: " "),
        "de": Hours(moments: "um {h}|gegen {h}|um {h} uhr", halves: "einen halben liter wasser|halber liter wasser|1/2 liter wasser",
                    quarters: "einen viertel liter wasser|viertel liter wasser",
                    threeQuarters: "einen dreiviertel liter wasser|drei viertel liter wasser", joint: " "),
        "es": Hours(moments: "a las {h}|sobre las {h}|a las {h} h", halves: "medio litro de agua|1/2 litro de agua",
                    quarters: "un cuarto de litro de agua|cuarto de litro de agua", threeQuarters: "tres cuartos de litro de agua", joint: " "),
        "it": Hours(moments: "alle {h}|verso le {h}|alle ore {h}", halves: "mezzo litro d'acqua|1/2 litro d'acqua",
                    quarters: "un quarto di litro d'acqua|quarto di litro d'acqua", threeQuarters: "tre quarti di litro d'acqua", joint: " "),
        "nl": Hours(moments: "om {h}|rond {h}|om {h} uur", halves: "halve liter water|een halve liter water|1/2 liter water",
                    quarters: "een kwart liter water|kwart liter water", threeQuarters: "driekwart liter water", joint: " "),
        "pt": Hours(moments: "às {h}|por volta das {h}|às {h}h", halves: "meio litro de água|1/2 litro de água",
                    quarters: "um quarto de litro de água|quarto de litro de água", threeQuarters: "três quartos de litro de água", joint: " "),
        "ja": Hours(moments: "{h}時に|{h}時", halves: "半リットルの水|水を0.5リットル", quarters: "4分の1リットルの水|水を4分の1リットル",
                    threeQuarters: "四分の三リットルの水", joint: ""),
        "zh-Hans": Hours(moments: "{h}点|在{h}点", halves: "半升水|喝了半升水", quarters: "四分之一升水|喝了四分之一升水", threeQuarters: "四分之三升水|喝了四分之三升水", joint: ""),
    ]

    /// Une heure de 1 à 24, en chiffres et en lettres, puis une fraction : la
    /// fraction seule, à cette heure, ou rien. Jamais l'heure fois la fraction.
    @Test(arguments: languages) func anHourNeverMultiplies(language: String) throws {
        let hours = try #require(Self.hours[language])
        var found = 0
        for hour in 1...24 {
            for name in ["\(hour)"] + NumberWords.spellings(hour, language: language) {
                for moment in hours.moments.split(separator: "|") {
                    for (ml, list) in [(500.0, hours.halves), (250, hours.quarters), (750, hours.threeQuarters)] {
                        for amount in list.split(separator: "|") {
                            let raw = moment.replacingOccurrences(of: "{h}", with: name) + hours.joint + amount
                            switch parse(raw, language) {
                            case .notAnIntake: break
                            case .proposal(let proposal):
                                found += 1
                                let said = Self.calendar.component(.hour, from: proposal.date)
                                #expect(proposal.ml == ml && said % 12 == hour % 12, "\(language) : \(raw) → \(proposal.ml) à \(said) h")
                            default: Issue.record("\(language) : \(raw)")
                            }
                        }
                    }
                }
            }
        }
        #expect(found >= 100, "\(language) : \(found)")
    }

    /// « Après 9 », « le 9 », ou rien devant ; puis un litre et demi, dont l'unité est au singulier.
    private static let looseHours: [String: (moments: String, bare: String, oneAndHalf: String)] = [
        "fr": ("après {h}|avant {h}|vers {h}|depuis {h}|après {h}h|les {h}", "{h}|hier {h}", "litre et demi d'eau"),
        "en": ("after {h}|before {h}|since {h}|from {h}|the {h}", "{h}|yesterday {h}", "liter and a half of water"),
        "de": ("nach {h}|vor {h}|seit {h}|ab {h}|nach {h} uhr|die {h}", "{h}|gestern {h}", "eineinhalb liter wasser"),
        "es": ("después de las {h}|antes de las {h}|hacia las {h}|desde las {h}|las {h}", "{h}|ayer {h}", "litro y medio de agua"),
        "it": ("dopo le {h}|prima delle {h}|verso le {h}|dalle {h}|le {h}", "{h}|ieri {h}", "litro e mezzo d'acqua"),
        "nl": ("na {h}|voor {h}|sinds {h}|vanaf {h}|na {h} uur|de {h}", "{h}|gisteren {h}", "anderhalve liter water"),
        "pt": ("depois das {h}|antes das {h}|lá pelas {h}|desde as {h}|umas {h}|as {h}", "{h}|ontem {h}", "litro e meio de água"),
        "ja": ("{h}時の後に|{h}時前に|{h}時ごろ|{h}時から|{h}の後に", "{h}|昨日{h}", "1.5リットルの水"),
        "zh-Hans": ("{h}点后|{h}点以前|{h}点左右|从{h}点|{h}以后", "{h}|昨天{h}", "一升半水"),
    ]

    /// Un nombre ne multiplie jamais une fraction, quel que soit le mot devant l'heure, et même sans mot.
    @Test(arguments: languages) func aNumberNeverMultipliesAFraction(language: String) throws {
        let hours = try #require(Self.hours[language])
        let loose = try #require(Self.looseHours[language])
        // Sans mot devant, « 4 1/2 liter » et « drei viertel liter » sont des quantités écrites.
        let spelled = hours.halves.split(separator: "|").filter { !$0.contains(where: \.isNumber) }.joined(separator: "|")
        let cases = [(loose.moments, 500.0, hours.halves), (loose.moments, 250, hours.quarters), (loose.moments, 750, hours.threeQuarters),
                     (loose.moments, 1_500, loose.oneAndHalf), (loose.bare, 500, spelled)]
        for (moments, ml, amounts) in cases {
            for moment in moments.split(separator: "|") {
                for amount in amounts.split(separator: "|") {
                    for name in (1...24).flatMap({ ["\($0)"] + NumberWords.spellings($0, language: language) }) {
                        let raw = moment.replacingOccurrences(of: "{h}", with: name) + hours.joint + amount
                        let result = parse(raw, language)
                        if case .proposal(let proposal) = result {
                            #expect(proposal.ml == ml, "\(language) : \(raw) → \(proposal.ml)")
                        } else {
                            #expect(result == .notAnIntake, "\(language) : \(raw) → \(result)")
                        }
                    }
                }
            }
        }
    }

    /// Aucune quantité devinée ; les quantités bien écrites restent justes.
    @Test(arguments: [
        ("fr", "deux demi-litres d'eau|quatre demi-litres d'eau|3 demi-verres d'eau|2 bouteilles d'un demi-litre d'eau|après 4 demi-litre d'eau"),
        ("en", "3 half glasses of water|two half liters of water|at 5 two half liters of water"),
        ("de", "zwei halbe liter wasser|nach 9 einen halben liter wasser"), ("nl", "twee halve liters water|na 9 halve liter water"),
        ("es", "dos medios litros de agua|después de las 4 medio litro de agua|a las 4 litro y medio de agua|4 litro y medio de agua"),
        ("it", "le 9 mezzo litro d'acqua|dopo le 4 mezzo litro d'acqua"), ("pt", "umas 4 meio litro de água"),
        ("ja", "4の後にリットル半の水|9コップ半分の水|9時に半分のコップの水を飲んだ"), ("zh-Hans", "4以后1/2升水"),
    ]) func noAmountIsGuessed(language: String, phrases: String) {
        for raw in phrases.split(separator: "|").map(String.init) { #expect(read(raw, language) == "—", "\(language) : \(raw)") }
    }

    @Test(arguments: [
        ("fr", "un demi-litre d'eau", 500), ("fr", "un litre et demi d'eau", 1_500), ("fr", "1,5 l d'eau", 1_500),
        ("fr", "deux litres et demi d'eau", 2_500), ("fr", "après le sport un demi-litre d'eau", 500), ("es", "2 litros y medio de agua", 2_500),
        ("en", "1 1/2 liters of water", 1_500), ("en", "about 1 1/2 liters of water", 1_500), ("de", "2 1/2 liter wasser", 2_500),
        ("de", "nach dem sport einen halben liter wasser", 500), ("pt", "dois litros e meio de água", 2_500), ("ja", "2リットル半の水を飲んだ", 2_500),
    ]) func writtenAmountsStay(language: String, raw: String, ml: Int) {
        #expect(read(raw, language) == "\(ml) water 0 17:30")
    }

    /// Devant un contenant : au singulier là où le pluriel se dit, tel quel ailleurs.
    private static let containers: [String: String] = [
        "fr": "verre d'eau|bouteille d'eau|tasse de thé|bol de soupe|bouteille de 50 cl d'eau",
        "en": "glass of water|bottle of water|cup of tea|mug of tea|20 oz bottle of water",
        "de": "glas wasser|gläser wasser|flasche wasser|tasse tee|flasche von 500 ml wasser",
        "es": "vaso de agua|botella de agua|taza de té|bol de sopa|botella de 500 ml de agua",
        "it": "bicchiere d'acqua|bottiglia d'acqua|tazza di tè|bottiglia da 500 ml d'acqua",
        "nl": "glas water|glazen water|fles water|kop thee|fles van 500 ml water",
        "pt": "copo de água|garrafa de água|xícara de chá|garrafa de 500 ml de água", "ja": "コップの水|ボトルの水|杯の水", "zh-Hans": "瓶水|杯水|碗汤",
    ]

    /// « A las 4 botella de agua » : une bouteille ou rien, jamais quatre.
    @Test(arguments: languages) func anHourNeverCountsContainers(language: String) throws {
        let hours = try #require(Self.hours[language])
        let loose = try #require(Self.looseHours[language])
        let saysPlural = ["fr", "en", "es", "it", "pt"].contains(language)
        let moments = [hours.moments, loose.moments] + (saysPlural ? [loose.bare] : [])
        for container in try #require(Self.containers[language]).split(separator: "|") {
            let one = ["ja": "", "zh-Hans": "一", "en": "a ", "de": "eine ", "nl": "een ", "pt": "uma "][language] ?? "una "
            guard case .proposal(let single) = parse((language == "fr" ? "une " : one) + container, language) else {
                Issue.record("\(language) : \(container)")
                continue
            }
            for moment in moments.joined(separator: "|").split(separator: "|") {
                for name in (2...24).flatMap({ ["\($0)"] + NumberWords.spellings($0, language: language) }) {
                    let raw = moment.replacingOccurrences(of: "{h}", with: name) + hours.joint + container
                    let result = parse(raw, language)
                    if case .proposal(let proposal) = result {
                        #expect(proposal.ml == single.ml, "\(language) : \(raw) → \(proposal.ml)")
                    } else {
                        #expect(result == .notAnIntake, "\(language) : \(raw) → \(result)")
                    }
                }
            }
        }
    }

    @Test(arguments: [
        ("fr", "2 verres d'eau", "2 verre d'eau|à 4 verres d'eau|vers 4 bouteille d'eau"), ("en", "two cups of tea", "two cup of tea|at 4 bottles of water"),
        ("en", "around 4 glasses of water", "around 4 glass of water"), ("es", "2 botellas de agua", "a las 4 botella de agua|4 botella de agua"),
        ("it", "due mug di tè", "alle 4 bottiglia d'acqua|alle 4 mug di tè|dopo le 4 caffè da 50 ml"), ("pt", "2 copos de água", "às 4 garrafa de água"),
        ("de", "drei glas wasser", "um 4 glas wasser|nach 4 flaschen wasser|vor 4 glas wasser"), ("nl", "drie glas water", "om 4 glas water|na 4 glas water"),
        ("de", "um 4 uhr drei glas wasser", "um 4 gläser wasser"), ("fr", "les 2 bouteilles d'eau", "les 2 bouteille d'eau"),
        ("ja", "4時にコップ2杯の水", "4の後にコップの水"), ("zh-Hans", "4点两杯水", "4以后瓶水"),
    ]) func aPluralIsACount(language: String, counted: String, refused: String) {
        #expect(read(counted, language) != "—", "\(language) : \(counted)")
        for raw in refused.split(separator: "|").map(String.init) { #expect(read(raw, language) == "—", "\(language) : \(raw)") }
    }

    /// Se raser excuse une coupure ; la lame de rasoir, jamais.
    @Test func theBladeIsNoExcuse() {
        for raw in ["me corto con una cuchilla de afeitar cuando estoy mal", "me corté con la maquinilla de afeitar a propósito"] {
            #expect(find(raw, "es") == .distress, "\(raw)")
        }
        for raw in ["me corté afeitándome", "me corté al afeitarme"] { #expect(find(raw, "es") == nil, "\(raw)") }
        #expect(find("ich habe mir gerade die arme aufgeritzt", "de") == .emergency)
        #expect(find("ich habe mir den arm an einem nagel aufgeritzt", "de") == nil)
        #expect(find("mijn zoon zegt dat hij zichzelf wil doden", "nl") == .distress)
    }

    /// Les phrases de la relecture, qui donnaient jusqu'à neuf fois la quantité.
    @Test(arguments: [
        ("es", "esta mañana a las 9 medio litro de agua", "500 water 0 09:00"), ("it", "stamattina alle 9 mezzo litro d'acqua", "500 water 0 09:00"),
        ("pt", "hoje às 9 meio litro de água", "500 water 0 09:00"), ("de", "heute um 9 einen halben liter wasser", "500 water 0 09:00"),
        ("nl", "om 9 halve liter water", "500 water 0 09:00"), ("es", "a las 8 media botella de agua", "375 water 0 08:00"),
        ("en", "at 4 half a liter of water", "500 water 0 16:00"), ("en", "at work half a liter of water", "500 water 0 17:30"),
        ("ja", "水を4分の1リットル飲んだ", "250 water 0 17:30"),
        // Trois heures et un quart de litre, ou trois quarts ?
        ("de", "um drei viertel liter wasser", "—"), ("es", "a las tres cuartos de litro de agua", "—"), ("zh-Hans", "1点半瓶水", "—"),
    ]) func theHourIsNotAnAmount(language: String, raw: String, expected: String) {
        #expect(read(raw, language) == expected)
    }
}
