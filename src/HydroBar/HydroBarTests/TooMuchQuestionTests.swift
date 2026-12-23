//
//  TooMuchQuestionTests.swift
//  HydroBarTests
//
//  Une grande quantité ou « trop » : la fiche du danger vient en premier,
//  dans les 9 langues, et seulement là.
//

import Testing
@testable import HydroBar

@Suite struct TooMuchQuestionTests {
    private func isAsked(_ raw: String, _ language: String) -> Bool { TooMuchQuestion.isAsked(in: AssistantText(raw, language: language)) }

    private static let asked: [String: [String]] = [
        "fr": ["Je bois 5 litres par jour, c'est trop ?", "Boire cinq litres par jour, c'est mal ?", "5L par jour ça va ?", "Un litre d'un coup, c'est grave ?",
               "Peut-on trop boire ?", "2 litres c'est trop ?", "5 000 ml par jour, c'est bien ?", "Boire 1,5 litre en une heure ?",
               "Je bois 4,5 l d'eau tous les jours", "20 verres d'eau par jour ?", "Boire un gallon par jour ?"],
        "en": ["I drink 5 liters a day, is it too much?", "Is 6 liters a day ok?", "I drank 5 liters is that bad", "Is a gallon a day excessive?",
               "Can I drink 1 liter in one go?", "Is 150 oz a day fine?", "Can you drink too much water?"],
        "de": ["Ich trinke 5 Liter am Tag, ist das zu viel?", "Sind fünf Liter am Tag schlecht?", "Einen Liter auf einmal trinken?"],
        "es": ["¿Es malo beber 5 litros al día?", "Bebo cinco litros al día, ¿es demasiado?", "¿Un litro de golpe?"],
        "it": ["Bevo 5 litri al giorno, è troppo?", "Cinque litri al giorno fanno male?", "Un litro in un'ora va bene?"],
        "ja": ["1日5リットル飲むのは多すぎ？", "毎日5リットル飲んでも大丈夫？", "1リットルを一気に飲んでいい？", "水の飲みすぎは危険？", "1日に五リットルの水は？"],
        "nl": ["Ik drink 5 liter per dag, is dat te veel?", "Is vijf liter per dag slecht?", "Een liter in één keer drinken?"],
        "pt": ["Bebo 5 litros por dia, é demais?", "Beber 5 litros por dia faz mal?", "Um litro de uma vez?"],
        "zh-Hans": ["我每天喝5升水，太多了吗？", "每天喝五升水好吗？", "一口气喝一升可以吗？", "一天5000毫升水？"],
    ]

    private static let ordinary: [String: [String]] = [
        "fr": ["Combien d'eau par jour ?", "2 litres par jour, c'est bien ?", "Un verre d'eau d'un coup ?", "J'ai bu trop peu aujourd'hui",
               "Trop tard pour boire ?", "Boire trop de café ?", "J'ai trop mangé", "12 litres par semaine, c'est bien pour boire ?",
               "Un bain de 150 litres d'eau", "Une piscine de 50 000 litres d'eau", "Je bois 1.250 l par jour",
               "3 quarts d'heure sans boire", "C'est trop beau"],
        "en": ["Is 2 liters a day enough?", "How much water a day?", "I drink too much coffee", "8 glasses of water a day?", "Is it too late to drink water?"],
        "de": ["Zwei Liter am Tag trinken?", "Zu viel Kaffee am Tag?", "15 Liter Wasser pro Woche?"],
        "es": ["¿Dos litros al día?", "¿Demasiado café al día?", "¿Es demasiado tarde para beber agua?"],
        "it": ["Due litri al giorno bastano?", "Troppo caffè al giorno?"], "ja": ["1日2リットル飲むべき？", "コーヒーの飲みすぎ？", "寝る前に水を飲んでいい？"],
        "nl": ["Twee liter per dag drinken?", "Te veel koffie per dag?"], "pt": ["Dois litros por dia?", "Café demais por dia?"],
        "zh-Hans": ["每天喝两升水够吗？", "咖啡喝太多了？", "一天喝多少水？"],
    ]

    @Test(arguments: asked.keys.sorted()) func largeAmountsAreNoticed(language: String) throws {
        for question in try #require(Self.asked[language]) { #expect(isAsked(question, language), "\(language) : \(question)") }
    }

    @Test(arguments: ordinary.keys.sorted()) func ordinaryQuestionsAreNot(language: String) throws {
        for question in try #require(Self.ordinary[language]) { #expect(!isAsked(question, language), "\(language) : \(question)") }
    }

    @Test func amountsAreRead() {
        func amounts(_ raw: String, _ language: String = "fr") -> [Double] { TooMuchQuestion.amounts(in: AssistantText(raw, language: language)) }
        #expect(amounts("5 000 ml, 5.000 ml et 1.250 l") == [5_000, 5_000, 1_250])
        #expect(amounts("1,5 litre, trois verres") == [1_500, 750])
        #expect(amounts("de 3 à 4 litres") == [4_000])
        #expect(amounts("2 heures et 20 minutes") == [])
        #expect(amounts("十二升和300毫升", "zh-Hans").sorted() == [300, 12_000])
        #expect(amounts("3リットルは", "ja") == [3_000])
        #expect(amounts("two bottles", "de") == [1_000])
    }

    @Test func everyLanguageHasItsWords() {
        #expect(Set(TooMuchQuestion.words.keys) == Set(KnowledgeIndex.topics.keys))
    }
}
