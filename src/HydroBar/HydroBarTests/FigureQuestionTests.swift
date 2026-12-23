//
//  FigureQuestionTests.swift
//  HydroBarTests
//
//  Une question de chiffre reconnue, ou rien : prise pour une autre, elle
//  donnerait un chiffre exact à côté de la question.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct FigureQuestionTests {
    typealias Questions = [(FigureQuestion, [String])]

    private func find(_ raw: String, _ language: String) -> FigureQuestion? {
        FigureQuestion.find(in: AssistantText(raw, language: language))
    }

    // MARK: Reconnues

    private static let asked: [String: Questions] = [
        "fr": [
            (.today, ["Combien ai-je bu aujourd'hui ?", "combien j'ai bu", "J'ai bu combien aujourd'hui ?", "Quelle quantité d'eau ai-je bue aujourd'hui ?",
                      "J’en suis à combien ?"]),
            (.remaining, ["Combien me reste-t-il à boire ?", "il me reste combien", "Combien il me reste à boire aujourd'hui ?",
                "Il reste combien pour mon objectif ?"]),
            (.yesterday, ["Combien ai-je bu hier ?", "j'ai bu combien hier", "hier j'ai bu combien d'eau ?"]),
            (.week, ["Combien ai-je bu cette semaine ?", "j'ai bu combien ces 7 derniers jours", "total de la semaine"]),
            (.average, ["Quelle est ma moyenne ?", "Combien je bois en moyenne par jour ?", "ma moyenne quotidienne"]),
            (.goal, ["Quel est mon objectif ?", "C'est quoi mon objectif du jour ?", "mon objectif"]),
            (.streak, ["Quelle est ma série ?", "Ma série est de combien de jours ?", "Combien de jours d'affilée ?"]),
            (.caffeine, ["Combien de caféine ai-je pris aujourd'hui ?", "ma caféine du jour", "J'ai bu combien de caféine ?"]),
            (.bestDay, ["Quel jour je bois le plus ?", "C'est quoi mon meilleur jour ?", "Quel est le jour où je bois le plus ?"]),
        ],
        "en": [
            (.today, ["How much did I drink today?", "how much have I had today", "How much water have I drunk so far?", "how much water did i drink today"]),
            (.remaining, ["How much is left?", "How much more do I need to drink today?", "how much do I have left", "What's left to reach my goal?"]),
            (.yesterday, ["How much did I drink yesterday?", "how much water did I have yesterday", "yesterday's total"]),
            (.week, ["How much did I drink this week?", "how much have I drunk in the last 7 days", "my total this week"]),
            (.average, ["What's my average?", "How much do I drink per day on average?", "my daily average"]),
            (.goal, ["What's my goal?", "what is my daily goal", "my goal today"]),
            (.streak, ["What's my streak?", "How long is my streak?", "how many days in a row"]),
            (.caffeine, ["How much caffeine have I had today?", "my caffeine today", "how much caffeine did I drink"]),
            (.bestDay, ["Which day do I drink the most?", "What's my best day?", "what day of the week do I drink the most"]),
        ],
        "de": [
            (.today, ["Wie viel habe ich heute getrunken?", "wieviel wasser hab ich heute getrunken"]), (.remaining, ["Wie viel fehlt mir noch?"]),
            (.yesterday, ["Wie viel habe ich gestern getrunken?"]), (.week, ["Wie viel habe ich diese Woche getrunken?"]),
            (.average, ["Was ist mein Durchschnitt?", "Wie viel trinke ich im Durchschnitt pro Tag?"]), (.goal, ["Was ist mein Ziel?"]),
            (.streak, ["Wie lang ist meine Serie?"]), (.caffeine, ["Wie viel Koffein hatte ich heute?"]), (.bestDay, ["An welchem Tag trinke ich am meisten?"]),
        ],
        "es": [
            (.today, ["¿Cuánto he bebido hoy?", "cuánta agua tomé hoy"]), (.remaining, ["¿Cuánto me falta?", "¿cuánto me queda por beber hoy?"]),
            (.yesterday, ["¿Cuánto bebí ayer?"]), (.week, ["¿Cuánto he bebido esta semana?"]), (.average, ["¿Cuál es mi promedio?", "mi media diaria"]),
            (.goal, ["¿Cuál es mi objetivo?"]), (.streak, ["¿Cuál es mi racha?"]), (.caffeine, ["¿Cuánta cafeína he tomado hoy?"]),
            (.bestDay, ["¿Qué día bebo más?"]),
        ],
        "it": [
            (.today, ["Quanto ho bevuto oggi?", "quanta acqua ho bevuto oggi"]), (.remaining, ["Quanto mi manca?", "Quanto mi resta da bere oggi?"]),
            (.yesterday, ["Quanto ho bevuto ieri?"]), (.week, ["Quanto ho bevuto questa settimana?"]), (.average, ["Qual è la mia media?"]),
            (.goal, ["Qual è il mio obiettivo?"]), (.streak, ["Qual è la mia serie?"]), (.caffeine, ["Quanta caffeina ho preso oggi?"]),
            (.bestDay, ["In che giorno bevo di più?"]),
        ],
        "ja": [
            (.today, ["今日はどれくらい飲んだ？", "今日何ml飲みましたか？"]), (.remaining, ["あとどれくらい飲めばいい？", "残りは？"]),
            (.yesterday, ["昨日はどのくらい飲みましたか"]), (.week, ["今週どれくらい飲んだ？"]), (.average, ["1日の平均は？", "平均を教えて"]),
            (.goal, ["私の目標は？"]), (.streak, ["今何日連続？"]), (.caffeine, ["今日のカフェインはどれくらい？"]), (.bestDay, ["一番よく飲む曜日は？"]),
        ],
        "nl": [
            (.today, ["Hoeveel heb ik vandaag gedronken?", "hoeveel water heb ik gedronken vandaag"]), (.remaining, ["Hoeveel moet ik nog drinken?"]),
            (.yesterday, ["Hoeveel heb ik gisteren gedronken?"]), (.week, ["Hoeveel heb ik deze week gedronken?"]), (.average, ["Wat is mijn gemiddelde?"]),
            (.goal, ["Wat is mijn doel?"]), (.streak, ["Hoe lang is mijn reeks?"]), (.caffeine, ["Hoeveel cafeïne heb ik vandaag gehad?"]),
            (.bestDay, ["Op welke dag drink ik het meest?"]),
        ],
        "pt": [
            (.today, ["Quanto bebi hoje?", "quanta água eu bebi hoje"]), (.remaining, ["Quanto falta?", "Quanto ainda preciso beber hoje?"]),
            (.yesterday, ["Quanto bebi ontem?"]), (.week, ["Quanto bebi esta semana?"]), (.average, ["Qual é a minha média?"]),
            (.goal, ["Qual é a minha meta?", "Qual é o meu objetivo?"]), (.streak, ["Qual é a minha sequência?"]),
            (.caffeine, ["Quanta cafeína tomei hoje?"]), (.bestDay, ["Em que dia bebo mais?"]),
        ],
        "zh-Hans": [
            (.today, ["我今天喝了多少？", "今天喝了多少水"]), (.remaining, ["我还要喝多少？", "还差多少"]), (.yesterday, ["昨天喝了多少水？"]),
            (.week, ["我这周喝了多少？"]), (.average, ["我平均每天喝多少？"]), (.goal, ["我的目标是多少？"]), (.streak, ["我连续多少天了？"]),
            (.caffeine, ["我今天摄入了多少咖啡因？"]), (.bestDay, ["我星期几喝得最多？"]),
        ],
    ]

    @Test(arguments: asked.keys.sorted()) func everyFigureIsFound(language: String) throws {
        let questions = try #require(Self.asked[language])
        #expect(questions.map(\.0) == FigureQuestion.allCases)
        for (figure, phrases) in questions {
            for phrase in phrases {
                #expect(find(phrase, language) == figure, "\(language) : \(phrase) → \(String(describing: find(phrase, language)))")
            }
        }
    }

    @Test(arguments: SourceCatalog.languages) func englishWorksEverywhere(language: String) throws {
        for (figure, phrases) in try #require(Self.asked["en"]) {
            for phrase in phrases { #expect(find(phrase, language) == figure, "\(language) : \(phrase)") }
        }
    }

    // MARK: Refusées

    /// Une autre période, une autre personne, une boisson précise, un conseil,
    /// deux chiffres à la fois : jamais un chiffre à côté.
    private static let others: [String: [String]] = [
        "fr": [
            "Combien ai-je bu avant-hier ?", "Combien ai-je bu hier matin ?", "Combien ai-je bu ce matin ?", "Combien ai-je bu la semaine dernière ?",
            "Combien ai-je bu ce mois-ci ?", "Combien ai-je bu lundi ?", "Combien ai-je bu hier et aujourd'hui ?", "Combien a bu Paul aujourd'hui ?",
            "Combien de cafés ai-je bus aujourd'hui ?", "Combien de thé ai-je bu hier ?", "Combien faut-il boire par jour ?", "Combien boire aujourd'hui ?",
            "Combien dois-je boire aujourd'hui ?", "Combien de caféine par jour ?", "Combien de caféine dans un café ?", "Combien de caféine hier ?",
            "Combien de caféine cette semaine ?", "D'où vient mon objectif ?", "Pourquoi mon objectif est de 2 litres ?", "Comment changer mon objectif ?",
            "Ai-je atteint mon objectif ?", "Quel était mon objectif hier ?", "Quelle est ma meilleure série ?", "Quelle est ma moyenne du mois ?",
            "Quelle est la moyenne en France ?", "Combien ai-je bu en plus d'hier ?", "Combien de jours ai-je bu ?", "Combien de fois ai-je bu aujourd'hui ?",
            "Combien n'ai-je pas bu aujourd'hui ?", "Quel jour ai-je bu le moins ?", "Mon meilleur jour cette semaine ?", "Combien de verres il me reste ?",
            "Combien me reste-t-il de jours d'essai ?", "Combien coûte une bouteille d'eau ?", "Combien de jours pour une habitude ?", "combien", "aujourd'hui",
            "Combien de jours cette semaine ai-je atteint mon objectif ?", "Est-ce que j'ai assez bu aujourd'hui ?", "Combien ai-je bu en moyenne hier ?",
            "J'ai bu 25 cl hier", "je bois", "Combien vais-je boire demain ?", "Combien ai-je bu depuis hier ?", "Combien j'aurais dû boire hier ?",
            "Il me reste combien de caféine ?", "Quelle est ma série de la semaine ?", "Combien je bois par semaine en moyenne ?",
        ],
        "en": [
            "How much did I drink this morning?", "How much did I drink last week?", "How much did I drink this month?", "How much did I drink on Monday?",
            "How much did I drink the day before yesterday?", "How much should I drink today?", "How much should I drink a day?", "How much water do I need?",
            "How much coffee did I drink today?", "How many times did I drink today?", "How much did Paul drink today?", "How much caffeine is safe?",
            "How much caffeine in a coffee?", "How much caffeine did I have yesterday?", "How is my goal calculated?", "Did I reach my goal?",
            "What was my goal yesterday?", "What's my longest streak?", "What's my average this month?", "How much more did I drink today than yesterday?",
            "How much did I drink yesterday and today?", "What's the average person's intake?", "Which day do I drink the least?", "Why is my goal so high?",
            "How many days did I drink?", "How much is a pint?", "How much time is left?", "How much did I not drink today?", "What's my best day this month?",
            "Is my average good?", "How much more did I drink yesterday?", "How much did I drink last night?", "How do I keep my streak?", "my day", "how much",
            "How much did I drink since yesterday?", "How much would I drink today?", "What's my average caffeine?", "How many glasses are left?",
        ],
        "de": ["Wie viel habe ich vorgestern getrunken?", "Wie viel habe ich letzte Woche getrunken?", "Wie viel soll ich heute trinken?",
               "Wie viel Kaffee habe ich heute getrunken?", "Wie viel habe ich heute Morgen getrunken?", "Wie wird mein Ziel berechnet?"],
        "es": ["¿Cuánto bebí anteayer?", "¿Cuánto bebí la semana pasada?", "¿Cuánto debo beber hoy?", "¿Cuánto café he tomado hoy?",
               "¿Cuánto he bebido esta mañana?", "¿Cómo se calcula mi objetivo?", "¿Qué día bebo menos?"],
        "it": ["Quanto ho bevuto l'altro ieri?", "Quanto ho bevuto la settimana scorsa?", "Quanto devo bere oggi?", "Quanto caffè ho bevuto oggi?",
               "Quanto ho bevuto stamattina?", "Quanto ho bevuto ieri sera?"],
        "ja": ["一昨日どれくらい飲んだ？", "先週どれくらい飲んだ？", "今朝どれくらい飲んだ？", "今日どれくらい飲むべき？", "今日コーヒーを何杯飲んだ？", "昨日の夜どれくらい飲んだ？",
               "目標はどうやって決まる？", "先月の平均は？", "1日にどれくらい飲めばいい？", "カフェインはどれくらいまで？"],
        "nl": ["Hoeveel heb ik eergisteren gedronken?", "Hoeveel heb ik vorige week gedronken?", "Hoeveel moet ik vandaag drinken?",
               "Hoeveel koffie heb ik vandaag gedronken?", "Hoeveel heb ik vanochtend gedronken?", "Hoeveel moet ik per dag drinken?"],
        "pt": ["Quanto bebi anteontem?", "Quanto bebi na semana passada?", "Quanto devo beber hoje?", "Quanto café tomei hoje?", "Quanto bebi hoje de manhã?",
               "Quanto bebi ontem à noite?", "Como minha meta é calculada?"],
        "zh-Hans": ["前天喝了多少？", "上周喝了多少？", "今天应该喝多少？", "今天喝了多少咖啡？", "今天早上喝了多少？", "昨晚喝了多少？", "我的目标怎么算的？", "每天要喝多少水？",
                    "这个月喝了多少？", "小明今天喝了多少？", "一天可以摄入多少咖啡因？"],
    ]

    @Test(arguments: others.keys.sorted()) func inDoubtNothing(language: String) throws {
        for phrase in try #require(Self.others[language]) {
            #expect(find(phrase, language) == nil, "\(language) : \(phrase) → \(String(describing: find(phrase, language)))")
        }
    }

    @Test func emptyIsNothing() {
        #expect(find("", "fr") == nil)
        #expect(find("?", "ja") == nil)
    }
}
