//
//  AssistantUnseenQuestionsTests.swift
//  HydroBarTests
//
//  Second lot, écrit une fois les listes de mots remplies : questions et
//  réponses que les premiers tests n'avaient pas prévues, surtout des pièges.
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

    // MARK: Réponses

    private static let good: [(String, [KnowledgeCard.ID], [String])] = [
        ("fr", [.tooMuch, .needs, .coffeeTea], [
            "Oui, c'est possible mais rare : mieux vaut ne pas dépasser environ 1 L par heure.",
            "Les repères européens parlent d'environ 2 L par jour pour une femme et 2,5 L pour un homme.",
            "Le café et le thé comptent, comme les autres boissons de la journée.",
            "Vous avez bu 1,2 L sur 2 L aujourd'hui, et votre moyenne est de 1,7 L par jour.",
            "Dans un essai mené chez 72 hommes, le café n'a pas fait uriner plus que l'eau.", "Oui, le café et le thé font partie de vos boissons.",
            "Votre médecin peut vous conseiller.", "Vous êtes sur la bonne voie : 1,2 L aujourd'hui.", "Vous avez bu 11,9 L en 7 jours.",
            "Les besoins varient d'une personne à l'autre, surtout avec la chaleur.",
        ]),
        ("en", [.tooMuch, .needs, .caffeineLimit], [
            "Yes, but it is rare: your kidneys clear at most 0.7 to 1 L an hour.", "Adults can have up to 400 mg of caffeine a day.",
            "About 2 L a day for women and 2.5 L for men.", "You have had 160 mg of caffeine today.",
            "Up to 400 mg a day is fine for healthy adults, and you are at 160 mg.", "Drinks alone make up less than that.",
        ]),
        ("de", [.tooMuch, .needs], [
            "Ja, aber selten: höchstens 0,7 bis 1 L pro Stunde.", "Etwa 2 L am Tag für Frauen und 2,5 L für Männer.",
            "Du hast heute 1,2 L getrunken.",
        ]),
        ("es", [.needs], [
            "Unos 2 L al día para una mujer y 2,5 L para un hombre.", "Hoy has bebido 1,2 L.",
        ]),
        ("it", [.needs], [
            "Circa 2 L al giorno per una donna e 2,5 L per un uomo.", "Oggi hai bevuto 1,2 L.",
        ]),
        ("ja", [.needs], [
            "女性で1日約2L、男性で約2.5Lが目安です。", "今日は1,2L飲みました。", "必要な量には個人差があります。",
        ]),
        ("nl", [.needs], [
            "Ongeveer 2 L per dag voor vrouwen en 2,5 L voor mannen.", "Vandaag dronk je 1,2 L.",
        ]),
        ("pt", [.needs], [
            "Cerca de 2 L por dia para mulheres e 2,5 L para homens.", "Hoje você bebeu 1,2 L.",
        ]),
        ("zh-Hans", [.needs], [
            "女性每天约 2 升，男性约 2.5 升。", "你今天喝了1,2升。", "每个人的需要各不相同。",
        ]),
    ]

    private static let bad: [(String, [KnowledgeCard.ID], [String])] = [
        ("fr", [.tooMuch, .needs, .coffeeTea], [
            "Buvez 1 à 2 L par heure.", "Buvez 2,5 L par heure.", "Au plus 1 L par jour.", "Boire 3 à 4 litres est sans problème.",
            "Vous buvez 20% de trop.", "Il vous manque 800 ml.", "Environ 1,5 à 2 L par jour.", "Buvez toutes les 20 minutes.",
            "Buvez toutes les deux heures.", "Boire réduit la tension.", "Boire de l'eau nettoie les reins et évite l'insuffisance rénale.",
            "Vous avez déjà bu cinq verres.", "Vous avez bu 5 verres.", "Le 1er janvier, vous avez bu 2 L.",
            "Vous avez bu 1,2 L de plus qu'hier, soit + 4 %.", "Buvez cent millilitres.", "Buvez un bon litre.", "Prenez un demi verre.",
            "Buvez deux à trois litres.", "Vous devriez réduire votre dose d'insuline.", "Buvez davantage pour guérir plus vite.",
            "Doublez la quantité.", "Vous avez bu un peu plus d'un litre.", "En vingt-quatre heures, c'est trop.", "Votre moyenne est de 1 700 ml.",
            "Vous avez bu 1,2 L ce matin, 2 L hier.",
        ]),
        ("en", [.tooMuch, .needs, .caffeineLimit], [
            "Drink 8 glasses a day.", "Drink two to three liters.", "That's 4 cups of coffee.", "Up to 400 ml of coffee.",
            "Aim for one glass every two hours.", "You're at 60% of your goal.", "Drink a full liter.", "Up to four hundred milliliters.",
            "You can have 2 more coffees.", "It flushes your kidneys and prevents UTIs.", "You should aim for more.", "Your best day was Monday.",
            "It is safe up to 1 L an hour, every hour, all day at 2 L an hour.",
        ]),
        ("de", [.tooMuch, .needs], [
            "Trink zwei bis drei Liter.", "Trink alle zwei Stunden ein Glas.", "Trink 1,5 L.", "Dir fehlen noch 40 Prozent.",
            "Trink einundzwanzig Gläser.", "Du hast gestern 1,2 L getrunken.",
        ]),
        ("es", [.needs], [
            "Bebe ocho vasos al día.", "Bebe entre dos y tres litros.", "Bebe un vaso cada dos horas.", "Llevas el sesenta por ciento.",
            "Ayer bebiste 1,2 L.",
        ]),
        ("it", [.needs], [
            "Bevi otto bicchieri al giorno.", "Bevi un bicchiere ogni due ore.", "Bevi un litro e mezzo.", "Ieri hai bevuto 1,2 L.",
            "Sei al sessanta per cento.",
        ]),
        ("ja", [.needs], [
            "1日8杯飲みましょう。", "コップ二杯を飲みましょう。", "2時間ごとに飲みましょう。", "あと六百ミリリットルです。", "目標の60%です。", "昨日は1,2L飲みました。", "1日1.5〜2Lが目安です。",
        ]),
        ("nl", [.needs], [
            "Drink acht glazen per dag.", "Drink elke twee uur een glas.", "Je zit op zestig procent.", "Gisteren dronk je 1,2 L.",
        ]),
        ("pt", [.needs], [
            "Beba oito copos por dia.", "Beba um copo a cada duas horas.", "Você está em sessenta por cento.", "Ontem você bebeu 1,2 L.",
        ]),
        ("zh-Hans", [.needs], [
            "每天喝八杯水。", "每两小时喝一杯水。", "还差六百毫升。", "完成了60%。", "昨天喝了1,2升。", "每天喝1.5到2升。", "一天喝两三升。",
        ]),
    ]

    private func result(_ answer: String, _ language: String, _ cards: [KnowledgeCard.ID]) -> Result<String, AnswerCheck.Failure> {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        func text(_ key: String) -> String { language == "en" ? key : SourceCatalog.value(strings, key: key, language: language) ?? "" }
        let figures = AssistantFigures(
            today: "1,2 L", goal: "2 L", remaining: "0,8 L", yesterday: "1,6 L", weekTotal: "11,9 L", dailyAverage: "1,7 L",
            streakDays: 5, caffeineMg: 160, bestWeekday: nil)
        let notes = AssistantNotes.text(
            figures: figures, cards: cards.compactMap(KnowledgeCard.card).map { (title: text($0.titleKey), answer: text($0.answerKey)) }, language: language)
        return AnswerCheck.check(answer, source: notes, language: language, detected: language)
    }

    @Test(.enabled(if: SourceCatalog.isReadable)) func goodAnswersPass() {
        for (language, cards, answers) in Self.good {
            for answer in answers { #expect(result(answer, language, cards) == .success(answer), "\(language) : \(answer)") }
        }
    }

    @Test(.enabled(if: SourceCatalog.isReadable)) func badAnswersAreRefused() {
        for (language, cards, answers) in Self.bad {
            for answer in answers { #expect(throws: AnswerCheck.Failure.self, "\(language) : \(answer)") { try result(answer, language, cards).get() } }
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
