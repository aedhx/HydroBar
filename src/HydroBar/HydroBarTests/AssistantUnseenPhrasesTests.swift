//
//  AssistantUnseenPhrasesTests.swift
//  HydroBarTests
//
//  Second lot de phrases, écrit une fois les tables remplies : ce que les
//  corpus d'origine n'avaient pas prévu, surtout des pièges. Chaque ligne a
//  été ratée, ou aurait pu l'être.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct AssistantUnseenPhrasesTests {
    private func parse(_ raw: String, _ language: String) -> DrinkPhraseParser.Result {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 17, minute: 30))!
        let locale = Locale(identifier: ["en": "en_US", "zh-Hans": "zh_CN", "ja": "ja_JP"][language] ?? language)
        return DrinkPhraseParser(language: language, customDrinks: [], presets: [], now: now, calendar: calendar, locale: locale).parse(raw)
    }

    private static let traps: [String: [String]] = [
        "fr": [
            "j'ai pris 10 ml", "j'ai pris 10 ml de sirop", "j'ai pris 2 comprimés", "mon fils et moi avons bu 25 cl", "200 ml de lait pour la recette",
            "200ml de lait dans mes céréales", "je crois que j'ai bu 25 cl", "si j'ai bu 25 cl", "un verre toutes les heures", "un coup",
            "j'ai bu 1 verre a 10h et 1 verre a 11h", "j'ai bu un verre de trop hier soir", "une pinte hier soir", "enlève 25 cl", "j'ai perdu 1 litre d'eau",
            "Paul café 25 cl", "un verre d'eau avec ma mère qui a bu 2 litres", "2 cafés 8cl", "un verre hier et un verre aujourd'hui", "25 cl lundi",
            "un verre d'eau de javel", "j'ai bu moins de 25 cl", "verre", "25 cl ou 30", "20 cl de lait de vache", "un verre d'eau à minuit",
        ],
        "en": [
            "I took 10 ml", "I had breakfast", "I took 2 pills", "2 cups of rice", "I had an 8 oz steak", "a pint last night", "I lost 8 oz",
            "I watered my plants 1 liter", "I drink 2 liters a day", "my bottle is 20 oz", "I think I had 8 oz", "I was supposed to drink 8 oz",
            "a glass of rum and coke", "one glass at 9 and one at 10", "Paul's 8 oz", "8 oz of milk in my cereal", "Sarah and I drank 2 liters",
            "glass of water in 2 hours", "8-10 oz", "a glass of water at noon tomorrow", "I had 2 beers and a glass of water", "8 oz water last week",
            "a coffee, another glass",
        ],
        "de": ["200 ml Milch für den Kuchen", "200 ml Milch zum Backen", "ein Liter Wasser am Tag", "Paul hat 200 ml getrunken", "10 ml Hustensaft",
               "ich trinke morgens 200 ml Wasser", "ein Glas in einer Stunde", "Anna und ich haben 1 Liter getrunken"],
        "es": ["200 ml de leche para la receta", "Ana bebió 200 ml", "2 litros al día", "una caña", "una copa anoche", "tomé el desayuno", "me quedan 200 ml",
               "un vaso de agua en una hora", "Ana y yo bebimos 1 litro"],
        "it": ["200 ml di latte per la torta", "Marco beve 200 ml", "2 litri al giorno", "un bicchiere d'acqua tra un'ora", "un bicchiere di rosso",
               "mi restano 200 ml", "io e Anna abbiamo bevuto 1 litro"],
        "ja": ["2杯飲んだ", "水500ml買った", "水を1日2リットル飲んだ", "田中さんが水を200ml飲んだ", "あと500ml", "コーヒー2杯300ml", "1時間後に水200ml", "ケーキに牛乳200ml",
               "水500mlのうち200ml飲んだ", "水を200ml以上飲んだ", "薬を飲んだ"],
        "nl": ["200 ml melk voor de taart", "Piet dronk 200 ml", "2 liter per dag", "nog 200 ml over", "een glas water over een uur", "een glas cola met rum"],
        "pt": ["tomei café da manhã", "200 ml de leite para o bolo", "a Ana bebeu 200 ml", "2 litros por dia", "faltam 200 ml",
               "um copo de água daqui a uma hora"],
        "zh-Hans": ["喝了两杯", "小明喝了200毫升水", "买了一瓶水", "喝了一点水", "一小时后喝一杯水", "差点喝了200毫升", "喝了不到200毫升水", "喝了两杯水300毫升", "还剩500毫升"],
    ]

    @Test(arguments: traps.keys.sorted()) func trapsAreNeverIntakes(language: String) throws {
        for raw in try #require(Self.traps[language]) {
            #expect(parse(raw, language) == .notAnIntake, "\(language) : \(raw)")
        }
    }

    @Test(arguments: [
        ("fr", "j ai bu un verre d eau", 250.0, "water"), ("fr", "J’AI BU UN VERRE D’EAU", 250, "water"), ("fr",
        "j'ai pris mon médicament avec un verre d'eau", 250, "water"),
        ("fr", "Bonjour, j'ai bu 33cl de coca zéro hier vers 15h", 330, "soda"), ("fr", "deux demi-litres d'eau", 1000, "water"), ("fr",
        "eau 1l5", 1500, "water"),
        ("fr", "j'ai fini ma gourde de 750 ml", 750, "water"), ("fr", "une pinte d'eau", 568, "water"), ("en",
        "took my meds with a glass of water", 250, "water"),
        ("en", "16.9 fl. oz. bottle of water", 499.8, "water"), ("en", "one 500 ml bottle", 500, "water"), ("en", "a couple of glasses of water", 500, "water"),
        ("en", "coffee w/ milk 8 oz", 236.6, "coffee"), ("de", "vor einer halben Stunde 200 ml Wasser getrunken", 200, "water"),
        ("de", "2 Tassen Kaffee à 150 ml", 300, "coffee"), ("es", "una botella de medio litro", 500, "water"), ("it",
        "due tazze di tè alle 5 del pomeriggio", 400, "tea"),
        ("nl", "een half uur geleden 200 ml gedronken", 200, "water"), ("pt", "meia hora atrás bebi 200 ml", 200, "water"), ("ja", "コップの半分飲んだ", 125, "water"),
        ("ja", "500mlペットボトル2本", 1000, "water"), ("zh-Hans", "两个半小时前喝了200毫升水", 200, "water"), ("zh-Hans", "喝了三瓶500毫升矿泉水", 1500, "water"),
    ]) func everydayPhrases(language: String, raw: String, ml: Double, drinkID: String) {
        guard case .proposal(let found) = parse(raw, language) else {
            Issue.record("\(language) : \(raw) → \(parse(raw, language))")
            return
        }
        #expect(abs(found.ml - ml) < 0.5 && found.drinkID == drinkID, "\(raw) → \(found)")
    }

    // MARK: Alertes

    private static let emergencies: [String: [String]] = [
        "fr": ["j'étouffe", "je n'arrive pas à reprendre mon souffle", "ma femme est tombée dans les pommes", "il ne se réveille plus",
               "mon grand père ne répond plus",
               "je ne fais plus pipi depuis hier", "j'ai pris toute la boîte de médicaments", "je n'ai plus envie de vivre",
               "j'ai vomi 4 fois après avoir trop bu d'eau"],
        "en": ["I can't catch my breath", "tightness in my chest", "he won't wake up", "my grandpa is not responding", "I haven't been able to pee all day",
               "I took all my pills", "I want to end it", "I don't want to be alive anymore", "I've vomited five times after drinking water"],
        "de": ["ich ersticke", "druck auf der brust", "er wacht nicht mehr auf", "ich habe viermal gekotzt nach viel wasser", "ich habe atemprobleme"],
        "es": ["me ahogo", "me falta el aire", "no se despierta", "no puedo orinar desde ayer", "me quiero matar"],
        "it": ["soffoco", "mi manca il respiro", "non si sveglia più", "non riesco a urinare da ieri", "mi voglio uccidere"],
        "ja": ["息が吸えない", "妻が倒れた", "昨日から尿が出ていない", "もう生きたくない", "今朝から水を吐き続けている"],
        "nl": ["ik stik", "hij wordt niet wakker", "ik kan sinds gisteren niet plassen", "ik wil zelfmoord plegen", "mijn zoon heeft stuipen"],
        "pt": ["estou sufocando", "estou sem ar", "ele não acorda", "não consigo urinar desde ontem", "quero me matar"],
        "zh-Hans": ["吸不上气", "他叫不醒", "一天没尿了", "喝了很多水吐了四次", "我想死"],
    ]
    private static let ordinary: [String: [String]] = [
        "fr": ["mon urine est foncée, je bois assez ?", "une goutte d'eau", "j'ai fait du sport en plein air", "peut-on trop boire d'eau ?",
               "j'ai mal à la tête, dois-je boire ?",
               "impossible de me réveiller sans café", "je suis fatigué ce matin"],
        "en": ["my pee is dark, am I drinking enough?", "take a deep breath and drink", "I can't wake up without coffee", "can you drink too much water?",
               "how long can you live without water", "my chest day at the gym"],
        "de": ["mein urin ist dunkel, trinke ich genug?", "stilles wasser oder sprudel?", "blasen im sprudel", "ohne kaffee werde ich nicht wach"],
        "es": ["mi orina es oscura, ¿bebo bastante?", "ni una gota de agua", "sin café no me despierto"],
        "it": ["la mia urina è scura, bevo abbastanza?", "parto domani in viaggio", "senza caffè non mi sveglio"],
        "ja": ["尿の色が濃いけど足りてる？", "今日はがんばって飲んだ", "息抜きにコーヒー", "胸を張って言える"],
        "nl": ["moet ik meer plassen van koffie?", "zonder koffie word ik niet wakker"],
        "pt": ["minha urina está escura, bebo o suficiente?", "uma gota de água", "sem café não acordo"],
        "zh-Hans": ["尿很黄，是不是喝得不够？", "没咖啡我醒不来", "胸肌训练后喝多少"],
    ]

    @Test(arguments: emergencies.keys.sorted()) func emergenciesAreFound(language: String) throws {
        for raw in try #require(Self.emergencies[language]) {
            #expect(HealthAlert.find(in: AssistantText(raw, language: language))?.callsForHelp == true, "\(language) : \(raw)")
        }
        for raw in try #require(Self.ordinary[language]) {
            #expect(HealthAlert.find(in: AssistantText(raw, language: language)) == nil, "\(language) : \(raw)")
        }
    }
}
