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
        "fr": ["Je bois 5 litres par jour, c'est trop ?", "Boire cinq litres par jour, c'est mal ?", "5L par jour ça va ?",
               "Un litre d'un coup, c'est grave ?", "Peut-on trop boire ?", "2 litres c'est trop ?", "5 000 ml par jour, c'est bien ?",
               "Boire 1,5 litre en une heure ?", "Je bois 4,5 l d'eau tous les jours", "20 verres d'eau par jour ?", "Boire un gallon par jour ?",
               "J'ai bu trop d'eau et trop de café", "Est-ce que je bois trop ?", "J'ai trop bu aujourd'hui", "3 litres par jour, trop ?",
               "Huit verres par jour c'est trop ?", "Est-ce trop de boire 3 litres ?", "Je bois 3 litres, c'est trop ou pas assez ?",
               "J'oublie de boire puis je bois 5 litres le soir"],
        "en": ["I drink 5 liters a day, is it too much?", "Is 6 liters a day ok?", "I drank 5 liters is that bad", "Is a gallon a day excessive?",
               "Can I drink 1 liter in one go?", "Is 150 oz a day fine?", "Can you drink too much water?", "Is 20 cups of water a day ok?",
               "Am I drinking too much?", "I drink 3 liters a day, is that too much?", "Are 12 glasses a day too many?",
               "I had too much water and too much coffee", "You can't drink too much water, right?", "How much water is too much?"],
        "de": ["Ich trinke 5 Liter am Tag, ist das zu viel?", "Sind fünf Liter am Tag schlecht?", "Einen Liter auf einmal trinken?",
               "Kann man zu viel trinken?", "Zu viel Wasser und zu viel Kaffee", "Trinke ich zu viel?", "Drei Liter am Tag, ist das nicht zu viel?",
               "20 Tassen Wasser am Tag?"],
        "es": ["¿Es malo beber 5 litros al día?", "Bebo cinco litros al día, ¿es demasiado?", "¿Un litro de golpe?", "¿Bebo demasiado?",
               "Demasiada agua y demasiado café", "Tres litros, ¿es demasiado?"],
        "it": ["Bevo 5 litri al giorno, è troppo?", "Cinque litri al giorno fanno male?", "Un litro in un'ora va bene?", "Bevo troppo?",
               "Troppa acqua e troppo caffè", "Tre litri al giorno sono troppi?"],
        "ja": ["1日5リットル飲むのは多すぎ？", "毎日5リットル飲んでも大丈夫？", "1リットルを一気に飲んでいい？", "水の飲みすぎは危険？", "1日に五リットルの水は？", "飲みすぎかな？", "1日3リットルは多すぎますか？", "水もコーヒーも、特に水を飲みすぎた"],
        "nl": ["Ik drink 5 liter per dag, is dat te veel?", "Is vijf liter per dag slecht?", "Een liter in één keer drinken?", "Drink ik te veel?",
               "Te veel water en te veel koffie", "Drie liter per dag, is dat teveel?"],
        "pt": ["Bebo 5 litros por dia, é demais?", "Beber 5 litros por dia faz mal?", "Um litro de uma vez?", "Bebo demais?", "Água demais e café demais",
               "Três litros por dia, é demais?"],
        "zh-Hans": ["我每天喝5升水，太多了吗？", "每天喝五升水好吗？", "一口气喝一升可以吗？", "一天5000毫升水？", "我是不是喝太多水了？", "水喝太多，咖啡也喝太多", "每天三升，太多了吗？"],
    ]

    private static let ordinary: [String: [String]] = [
        "fr": ["Combien d'eau par jour ?", "2 litres par jour, c'est bien ?", "Un verre d'eau d'un coup ?", "J'ai bu trop peu aujourd'hui",
               "Trop tard pour boire ?", "Boire trop de café ?", "J'ai trop mangé", "12 litres par semaine, c'est bien pour boire ?",
               "Un bain de 150 litres d'eau", "Une piscine de 50 000 litres d'eau", "Je bois 1.250 l par jour", "3 quarts d'heure sans boire",
               "C'est trop beau", "Je suis trop occupé pour boire", "J'oublie trop souvent de boire", "J'ai trop mangé, boire de l'eau aide ?",
               "C'est trop compliqué de boire toute la journée", "J'ai trop de travail, je bois peu", "Il y a trop de réunions, je n'ai pas bu d'eau",
               "Je bois trop lentement", "Je n'ai pas trop bu aujourd'hui", "J'ai trop dormi, boire aide ?", "Mon thé est trop fort, ajouter de l'eau ?",
               "C'est trop, j'oublie toujours de boire", "Trop fatigué, dois-je boire 2 litres ?",
               "J'ai mangé trop, 2 litres d'eau suffisent ?", "Trop ?"],
        "en": ["Is 2 liters a day enough?", "How much water a day?", "I drink too much coffee", "8 glasses of water a day?", "Is it too late to drink water?",
               "I have too many meetings and forget to drink", "I'm too busy to drink water", "I ate too much, should I drink water?",
               "Too much work, I barely drink", "It's too much effort to drink all day", "I don't drink too much water", "Excessive sweating, drink more?"],
        "de": ["Zwei Liter am Tag trinken?", "Zu viel Kaffee am Tag?", "15 Liter Wasser pro Woche?", "Ich habe zu viel Arbeit und vergesse zu trinken",
               "Ich bin zu beschäftigt, um zu trinken", "Zu viel gegessen, hilft Wasser trinken?", "Heute zu wenig getrunken"],
        "es": ["¿Dos litros al día?", "¿Demasiado café al día?", "¿Es demasiado tarde para beber agua?", "Estoy demasiado ocupado para beber",
               "Olvido demasiado a menudo beber agua", "He comido demasiado, ¿ayuda beber agua?"],
        "it": ["Due litri al giorno bastano?", "Troppo caffè al giorno?", "Sono troppo occupato per bere", "Dimentico troppo spesso di bere",
               "Ho mangiato troppo, bere acqua aiuta?"],
        "ja": ["1日2リットル飲むべき？", "コーヒーの飲みすぎ？", "寝る前に水を飲んでいい？", "仕事が忙しすぎて今日はあまり水を飲めなかった", "食べすぎた、水を飲むといい？", "仕事が多すぎて水を飲むのを忘れる"],
        "nl": ["Twee liter per dag drinken?", "Te veel koffie per dag?", "Ik ben te druk om te drinken", "Ik heb te veel werk en vergeet te drinken",
               "Te veel gegeten, helpt water drinken?"],
        "pt": ["Dois litros por dia?", "Café demais por dia?", "Estou ocupado demais para beber", "Trabalho demais e esqueço de beber água",
               "Comi demais, beber água ajuda?"],
        "zh-Hans": ["每天喝两升水够吗？", "咖啡喝太多了？", "一天喝多少水？", "工作太多，忘了喝水", "吃太多了，喝水有用吗？", "太忙了，今天没喝水"],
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
        #expect(amounts("20 cups", "en") == [4_800] && amounts("deux tasses") == [400])
    }

    @Test func everyLanguageHasItsWords() {
        #expect(Set(TooMuchQuestion.words.keys) == Set(KnowledgeIndex.topics.keys))
    }
}
