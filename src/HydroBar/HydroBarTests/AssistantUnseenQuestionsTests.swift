//
//  AssistantUnseenQuestionsTests.swift
//  HydroBarTests
//
//  Second lot, écrit une fois les listes de mots remplies : des questions que
//  les premiers tests n'avaient pas prévues, surtout des pièges.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct AssistantUnseenQuestionsTests {
    // MARK: Chiffres

    private static let recognised: [(String, FigureQuestion, [String])] = [
        ("fr", .today, ["combien d'eau j'ai bu aujourd'hui", "Combien j'ai bu ?", "combien de litres ai-je bu aujourd'hui"]),
        ("fr", .remaining, ["combien d'eau me reste-t-il à boire aujourd'hui", "combien je dois encore boire aujourd'hui", "combien il reste"]),
        ("fr", .goal, ["quel est mon objectif aujourd'hui", "mon objectif de combien"]),
        ("fr", .streak, ["c'est quoi ma série en cours", "ma série"]),
        ("fr", .bestDay, ["quel jour de la semaine je bois le plus"]),
        ("fr", .caffeine, ["combien de mg de caféine aujourd'hui"]),
        ("fr", .average, ["combien bois-je par jour"]),
        ("en", .today, ["how much did i have today", "how much have i drunk", "how much water did I drink today so far"]),
        ("en", .remaining, ["how much is left for today", "how much more water do i need today", "What is left?"]),
        ("en", .average, ["what is my average intake", "what's my average water intake", "How much do I drink every day on average?"]),
        ("en", .streak, ["how many days is my streak"]),
        ("en", .caffeine, ["what's my caffeine intake today", "how much caffeine did i have"]),
        ("en", .bestDay, ["on what day do i drink most"]),
        ("en", .goal, ["my goal"]),
        ("de", .today, ["Wie viel hab ich getrunken?"]),
        ("de", .remaining, ["Wie viel muss ich heute noch trinken?", "Wie viel Wasser fehlt mir heute noch"]),
        ("de", .streak, ["Wie viele Tage in Folge"]),
        ("de", .average, ["Wie viel trinke ich pro Tag", "Wie viel trinke ich durchschnittlich am Tag?"]),
        ("de", .week, ["Wie viel habe ich in dieser Woche getrunken"]),
        ("es", .today, ["¿Cuánto llevo hoy?"]),
        ("es", .remaining, ["¿Cuánto me falta para mi meta?"]),
        ("es", .streak, ["¿Cuántos días seguidos llevo?"]),
        ("es", .average, ["cuánto bebo al día"]),
        ("it", .today, ["Quanto ho bevuto finora?"]),
        ("it", .average, ["quanto bevo in media al giorno"]),
        ("it", .streak, ["quanti giorni di fila"]),
        ("it", .remaining, ["Quanto devo ancora bere oggi?"]),
        ("ja", .yesterday, ["昨日いくら飲んだ？"]),
        ("ja", .goal, ["今日の目標は？"]),
        ("ja", .remaining, ["目標まであとどれくらい？"]),
        ("ja", .streak, ["連続記録は？"]),
        ("nl", .today, ["Hoeveel heb ik al gedronken?"]),
        ("nl", .remaining, ["Hoeveel moet ik vandaag nog drinken"]),
        ("nl", .average, ["Hoeveel drink ik gemiddeld per dag", "Hoeveel drink ik dagelijks gemiddeld?"]),
        ("nl", .streak, ["Hoeveel dagen op rij"]),
        ("pt", .today, ["Quanto já bebi hoje?"]),
        ("pt", .average, ["Quanto bebo por dia?", "Quanto bebo todo dia em média?"]),
        ("pt", .remaining, ["Quanto falta para bater a meta?"]),
        ("zh-Hans", .today, ["今天我一共喝了多少水"]),
        ("zh-Hans", .yesterday, ["昨天我喝了多少"]),
        ("zh-Hans", .remaining, ["今天还差多少达标"]),
        ("zh-Hans", .goal, ["今日目標是多少"]),
    ]

    private static let refused: [(String, [String])] = [
        ("fr", [
            "t'as combien pour aujourd'hui", "j'ai bu quoi aujourd'hui", "combien ai je bu depuis ce matin", "Et hier ?",
            "depuis combien de jours j'atteins mon objectif", "quel jour je bois le plus de café", "quel jour ai-je le plus bu",
            "combien de caféine dans mon sang", "la caféine d'aujourd'hui", "combien j'ai bu cette semaine en moyenne",
            "combien je bois de café par jour", "total du jour", "combien ai-je bu aujourd'hui par rapport à mon objectif", "combien il a bu",
            "combien on a bu", "il reste combien d'eau dans la bouteille", "combien coûte mon objectif", "quel objectif ?",
            "Mon objectif est-il bon ?", "Combien ai-je bu aujourd'hui en ml ?", "combien boit ma femme par jour", "combien d'eau par jour",
            "combien je bois", "combien d'eau ai-je bu hier soir", "combien ai-je bu l'année dernière",
        ]),
        ("en", [
            "how much water so far", "how much water today", "how much is my goal", "how much left", "how much water is left in the bottle",
            "how much do i need", "how much more water does my plant need", "how much caffeine do i have left", "did i drink yesterday",
            "which day did i drink the most", "how much did i drink on average this week", "how much did she drink today", "is my goal ok",
            "the goal", "how much did I drink in 2 hours", "What's left in the fridge", "how much did i drink today and yesterday",
            "how much more than yesterday", "what is the most I drink",
        ]),
        ("de", [
            "Wie viel habe ich gestern Abend getrunken", "Wie viel hat Paul heute getrunken", "Wie hoch ist mein Ziel",
            "Wie viel soll ich pro Tag trinken", "Wie viel Koffein ist in Kaffee", "Wie viel Tee habe ich gestern getrunken",
        ]),
        ("es", [
            "¿Cuánto tomé anoche?", "cuanto debo tomar hoy", "¿Cuánto bebió Ana ayer?", "¿Cuánta cafeína tiene un café?",
            "cuánto falta para Navidad", "¿Qué día bebí más?",
        ]),
        ("it", [
            "Quanto ho bevuto questa mattina", "Quanto manca a Natale", "Quanta caffeina c'è in un caffè", "Quanto ha bevuto ieri",
        ]),
        ("ja", [
            "今日飲んだ量は？", "今日の平均気温は？", "お酒はどれくらい飲んだ？", "今日はお茶をどれくらい飲んだ", "おとといどれくらい飲んだ", "今日のカフェイン量", "妹は今日どれくらい飲んだ？", "今週の平均は？", "目標を変えたい",
        ]),
        ("nl", [
            "Hoeveel heb ik gisteravond gedronken", "Hoeveel moet ik drinken", "Hoeveel heeft hij vandaag gedronken", "Wat is een goed doel",
        ]),
        ("pt", [
            "Quanto ele bebeu hoje?", "Quanto falta para o Natal?", "Que dia bebi mais?", "Quanta cafeína tem o café?", "Quanto bebi esta manhã?",
        ]),
        ("zh-Hans", [
            "今天喝了几杯", "妈妈今天喝了多少水", "上个星期喝了多少", "平均每天喝多少合适", "一天喝了多少", "昨天和今天喝了多少", "还剩多少天", "中国人平均每天喝多少",
        ]),
    ]

    @Test func everyFigureIsFound() {
        for (language, figure, phrases) in Self.recognised {
            for phrase in phrases { #expect(FigureQuestion.find(in: AssistantText(phrase, language: language)) == figure, "\(language) : \(phrase)") }
        }
    }

    @Test func inDoubtNothing() {
        for (language, phrases) in Self.refused {
            for phrase in phrases { #expect(FigureQuestion.find(in: AssistantText(phrase, language: language)) == nil, "\(language) : \(phrase)") }
        }
    }

    // MARK: Fiches

    private static let questions: [(String, KnowledgeCard.ID, String)] = [
        ("fr", .needs, "il faut boire 2 litres ?"),
        ("fr", .needs, "dois-je vraiment boire autant ?"),
        ("fr", .coffeeTea, "le déca compte ?"),
        ("fr", .sparkling, "badoit ou evian ?"),
        ("fr", .sport, "je transpire beaucoup"),
        ("fr", .heat, "il fait 35 degrés"),
        ("fr", .tooMuch, "j'ai peur de trop boire"),
        ("fr", .beforeBed, "je me réveille pour aller aux toilettes"),
        ("fr", .headacheFocus, "j'ai du mal à me concentrer"),
        ("fr", .skinDetox, "l'eau citronnée détoxifie ?"),
        ("fr", .goalMethod, "pourquoi 2 litres ?"),
        ("fr", .drinkShare, "pourquoi mon thé compte moins que l'eau"),
        ("fr", .weight, "boire avant le repas pour maigrir"),
        ("fr", .habitTime, "je n'arrive pas à boire régulièrement"),
        ("fr", .sugaryDrinks, "le coca zéro c'est mauvais ?"),
        ("en", .needs, "do I really need 2 liters"),
        ("en", .coffeeSleep, "is it too late for a coffee"),
        ("en", .sparkling, "is LaCroix good"),
        ("en", .sport, "I sweat a lot"),
        ("en", .tooMuch, "I drank 5 liters is that bad"),
        ("en", .beforeBed, "I keep going to the bathroom at night"),
        ("en", .headacheFocus, "why do I feel foggy"),
        ("en", .weight, "does water burn calories"),
        ("en", .drinkShare, "what does a coffee count for"),
        ("en", .heat, "it's 95 degrees outside"),
        ("de", .coffeeSleep, "Darf ich um 17 Uhr noch Kaffee trinken?"),
        ("es", .beforeBed, "me levanto por la noche a orinar"),
        ("it", .heat, "fa caldissimo, quanto bevo?"),
        ("ja", .sport, "汗をたくさんかいた"),
        ("nl", .sugaryDrinks, "is cola zero ook goed"),
        ("pt", .beforeBed, "acordo de noite para fazer xixi"),
        ("zh-Hans", .coffeeSleep, "晚上能喝茶吗"),
    ]

    @Test func theRightCardIsInTheFirstThree() {
        for (language, card, question) in Self.questions {
            let found = KnowledgeIndex.closest(to: AssistantText(question, language: language))
            #expect(found.prefix(3).contains(card), "\(language) : \(question) → \(found)")
        }
    }

    @Test func offTopicFindsNothing() {
        for (language, question) in [
            ("fr", "Comment vas-tu ?"), ("fr", "Réserve un taxi"), ("fr", "Où est mon téléphone ?"), ("fr", "Je m'appelle Paul"),
            ("fr", "Ouvre les réglages"), ("fr", "Qui es-tu ?"), ("en", "How are you?"), ("en", "Set a timer"), ("en", "What time is it?"),
            ("en", "Who made this app?"), ("en", "I love you"), ("de", "Wie spät ist es?"), ("es", "¿Qué hora es?"), ("it", "Che ore sono?"),
            ("ja", "今何時？"), ("nl", "Hoe laat is het?"), ("pt", "Que horas são?"), ("zh-Hans", "现在几点？"), ("zh-Hans", "你好"),
        ] {
            #expect(KnowledgeIndex.closest(to: AssistantText(question, language: language)) == [], "\(language) : \(question)")
        }
    }
}
