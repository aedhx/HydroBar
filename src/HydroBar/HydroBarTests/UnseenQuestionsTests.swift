//
//  UnseenQuestionsTests.swift
//  HydroBarTests
//
//  Second lot, écrit une fois les listes de mots remplies : des questions que
//  les premiers tests n'avaient pas prévues, surtout des pièges.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct UnseenQuestionsTests {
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
