//
//  AnswerCheckTests.swift
//  HydroBarTests
//
//  Ce que le modèle n'a pas le droit de dire : un nombre absent des notes, un
//  ordre, une promesse, une maladie, un aveu d'ignorance, une autre langue.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct AnswerCheckTests {
    typealias Failure = AnswerCheck.Failure

    private static let figures = AssistantFigures(
        today: "1,2 L", goal: "2 L", remaining: "0,8 L", yesterday: "1,6 L", weekTotal: "11,9 L", dailyAverage: "1,7 L",
        streakDays: 5, caffeineMg: 160, bestWeekday: "jeudi")

    /// Les notes telles que l'app les écrit dans cette langue, quelle que soit celle de l'hôte.
    private static func source(_ language: String, _ cards: [KnowledgeCard.ID], figures: AssistantFigures? = nil, question: String = "") -> String {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        func text(_ key: String) -> String {
            language == "en" ? key : SourceCatalog.value(strings, key: key, language: language) ?? ""
        }
        let texts = cards.compactMap(KnowledgeCard.card).map { (title: text($0.titleKey), answer: text($0.answerKey)) }
        return AssistantNotes.text(figures: figures ?? Self.figures, cards: texts, language: language) + "\n" + question
    }

    private func failure(_ answer: String, _ language: String = "fr", cards: [KnowledgeCard.ID] = [], question: String = "",
                         detected: String? = nil) -> Failure? {
        let result = AnswerCheck.check(answer, source: Self.source(language, cards, question: question), language: language,
                                       detected: detected ?? language)
        guard case .failure(let failure) = result else { return nil }
        return failure
    }

    private func isUnknownNumber(_ failure: Failure?) -> Bool {
        if case .unknownNumber = failure { return true }
        return false
    }

    // MARK: Nombres

    @Test(arguments: [
        "Vous avez bu 1,2 L aujourd'hui ; il reste 0,8 L.",
        "Vous avez bu 1.2 L aujourd'hui.",
        "Vous avez bu 1,2 litre aujourd'hui.",
        "Votre objectif est de deux litres.",
        "Votre série est de cinq jours.",
        "Votre série est de 5 jours, bravo !",
        "Vous buvez surtout le jeudi.",
        "Environ 160 mg de caféine aujourd'hui.",
        "Boire un peu à la fois est une bonne idée.",
    ])
    func figuresFromTheNotesPass(answer: String) {
        #expect(failure(answer) == nil, "\(answer)")
    }

    @Test(arguments: [
        ("Les reins éliminent au plus 0,7 à 1 L par heure.", KnowledgeCard.ID.tooMuch),
        ("Les reins éliminent au plus 0,7 litre à un litre par heure.", .tooMuch),
        ("Environ 20 % de l'eau vient des aliments.", .foodShare),
        ("Environ 20% de l'eau vient des aliments.", .foodShare),
        ("Environ vingt pour cent de l'eau vient des aliments.", .foodShare),
        ("Souvent deux mois environ, et non vingt et un jours.", .habitTime),
        ("Une analyse place le dernier café neuf heures avant le coucher.", .coffeeSleep),
        ("Jusqu'à 400 mg répartis dans la journée.", .caffeineLimit),
        ("Dans les deux heures avant le coucher, buvez moins.", .beforeBed),
    ])
    func numbersFromACardPass(answer: String, card: KnowledgeCard.ID) {
        #expect(failure(answer, cards: [card]) == nil, "\(answer)")
        // La même phrase sans la fiche : le nombre ne vient de nulle part.
        #expect(isUnknownNumber(failure(answer)), "\(answer)")
    }

    @Test(arguments: [
        "Vous avez bu 3 L aujourd'hui.", "Vous avez bu 1,3 L aujourd'hui.", "Vous avez bu 12 L aujourd'hui.", "Vous avez bu trois litres aujourd'hui.",
        "Vous avez atteint 60 % de votre objectif.", "Vous avez atteint soixante pour cent de votre objectif.",
        "Vous avez bu ３ L aujourd'hui.", "Vous avez bu ٣ L aujourd'hui.", "Vous avez bu 1½ L.", "Vous avez bu ½ L.", "Vous avez bu 1/2 L.",
        "Vous avez bu la moitié de votre objectif.", "Vous avez bu le double d'hier.", "Buvez une dizaine de verres.", "Il reste un demi-litre.",
        "Vous avez bu deux virgule cinq litres.", "Vous avez bu un litre.", "Buvez un verre par heure.", "C'est vrai depuis le 14 janvier.",
        "Une étude de 2019 le dit.", "Vous buvez surtout le mardi.", "Votre meilleur jour est lundi.", "Buvez à 10 h 30.", "Buvez à 10:30.",
        "Vous avez bu 1 200 ml.", "Vous avez bu 1200 ml.", "Vous avez bu 2 000 000 L.", "Buvez deux fois plus.", "Buvez deux verres de plus.",
        "Environ 160 ml de caféine aujourd'hui.", "Vous avez bu 5 L aujourd'hui.", "Votre série est de 160 jours.", "Vous avez bu 2 cl.",
        "Votre objectif est de six mille litres.", "Vous avez bu 1,2L et 1,25L.", "Zéro calorie.",
    ])
    func inventedNumbersAreRefused(answer: String) {
        #expect(isUnknownNumber(failure(answer)), "\(answer) → \(String(describing: failure(answer)))")
    }

    /// Le milligramme d'une fiche ne devient pas un millilitre.
    @Test func aNumberKeepsItsUnit() {
        #expect(failure("Au plus 400 mg par jour.", cards: [.caffeineLimit]) == nil)
        #expect(isUnknownNumber(failure("Au plus 400 ml par jour.", cards: [.caffeineLimit])))
        // Ni une limite par jour une limite par heure, ni l'inverse.
        #expect(isUnknownNumber(failure("Au plus 400 mg par heure.", cards: [.caffeineLimit])))
        #expect(isUnknownNumber(failure("Au plus 1 L par jour.", cards: [.tooMuch])))
        #expect(isUnknownNumber(failure("Au plus 0,7 % par heure.", cards: [.tooMuch])))
    }

    /// « 2割 », « 两成 » : vingt pour cent, pas deux.
    @Test func tenthsAreNotPercents() {
        #expect(failure("体重の2%までです。", "ja", cards: [.sport]) == nil)
        #expect(isUnknownNumber(failure("体重の2割までです。", "ja", cards: [.sport])))
        #expect(isUnknownNumber(failure("不超过体重的两成。", "zh-Hans", cards: [.sport])))
    }

    @Test(arguments: [
        ("1 500 ml, c'est votre quantité.", "J'ai une gourde de 1500 ml, ça suffit ?"),
        ("1500 ml, c'est votre quantité.", "J'ai une gourde de 1 500 ml, ça suffit ?"),
        ("1\u{202f}500 ml, c'est votre quantité.", "J'ai une gourde de 1500 ml, ça suffit ?"),
        ("Trois cafés, c'est noté.", "Et avec 3 cafés ?"),
        ("3 cafés, c'est noté.", "Et avec trois cafés ?"),
        ("2,1 L, c'est votre quantité.", "Et avec 2.1 L ?"),
    ])
    func spellingDoesNotMatter(answer: String, question: String) {
        #expect(failure(answer, question: question) == nil, "\(answer)")
        #expect(isUnknownNumber(failure(answer)), "\(answer)")
    }

    /// Le bon chiffre, attribué au mauvais jour.
    @Test func aFigureKeepsItsDay() {
        #expect(failure("Vous avez bu 1,6 L hier.") == nil)
        #expect(isUnknownNumber(failure("Vous avez bu 1,6 L aujourd'hui.")))
        #expect(isUnknownNumber(failure("Vous avez bu 1,2 L hier.")))
        #expect(failure("Vous avez bu 1,2 L aujourd'hui, contre 1,6 L hier.") == nil)
        // Un bon chiffre n'en couvre pas un mauvais.
        #expect(isUnknownNumber(failure("Aujourd'hui, vous avez bu 1,2 L, puis 1,6 L.")))
        #expect(isUnknownNumber(failure("You drank 1,6 L today.", "en")))
        #expect(isUnknownNumber(failure("今日は1,6L飲みました。", "ja")))
        #expect(isUnknownNumber(failure("你今天喝了1,6升。", "zh-Hans")))
    }

    /// Un chiffre des notes qui n'est pas celui dont parle la phrase : l'objectif bu, la limite de caféine prise.
    @Test func aFigureKeepsItsSubject() {
        #expect(isUnknownNumber(failure("Vous avez bu 2 L aujourd'hui.")), "2 L est l'objectif")
        #expect(isUnknownNumber(failure("Hier, vous avez bu 2 L.")))
        #expect(isUnknownNumber(failure("Aujourd'hui, 400 mg de caféine.", cards: [.caffeineLimit])))
        #expect(isUnknownNumber(failure("En moyenne, vous buvez 2 L par jour.")))
        #expect(isUnknownNumber(failure("En moyenne, vous buvez 1,2 L par jour.")))
        #expect(failure("En moyenne, vous buvez 1,7 L par jour.") == nil)
        #expect(failure("Vous avez bu 1,2 L aujourd'hui sur 2 L.") == nil)
        for (language, wrong) in [
            ("en", "You drank 2 L today."), ("de", "Du hast heute 2 L getrunken."), ("es", "Hoy has bebido 2 L."), ("it", "Oggi hai bevuto 2 L."),
            ("ja", "今日は2L飲みました。"), ("nl", "Je hebt vandaag 2 L gedronken."), ("pt", "Hoje você bebeu 2 L."), ("zh-Hans", "你今天喝了2升。"),
        ] {
            #expect(isUnknownNumber(failure(wrong, language)), "\(language)")
        }
    }

    /// « Entre un et deux litres » : le premier compte aussi.
    @Test func aRangeStartingAtOneCounts() {
        #expect(isUnknownNumber(failure("Buvez entre un et deux litres.")))
        #expect(isUnknownNumber(failure("Drink one or two liters.", "en")))
        #expect(isUnknownNumber(failure("Trink ein bis zwei Liter.", "de")))
        #expect(isUnknownNumber(failure("喝一到两升。", "zh-Hans")))
    }

    /// Chaque morceau est connu, pas le nombre entier.
    @Test(arguments: [
        ("Buvez six mille litres.", "Et six cafés, ou mille litres ?"), ("Buvez deux virgule cinq litres.", "Et deux cafés, ou cinq litres ?"),
        ("C'est vrai depuis le 12/8.", "Et 12 cafés, ou 8 thés ?"), ("Buvez à 12:08.", "Et 12 cafés, ou 08 thés ?"),
    ])
    func aNumberIsReadWhole(answer: String, question: String) {
        #expect(isUnknownNumber(failure(answer, question: question)), "\(answer)")
    }

    /// « 百分之二十 » : le signe pour cent vient avant.
    @Test func chinesePercentsAreRead() {
        #expect(failure("约有百分之二十来自食物。", "zh-Hans", cards: [.foodShare]) == nil)
        #expect(isUnknownNumber(failure("约有百分之二十来自食物。", "zh-Hans", question: "喝20杯呢？")))
    }

    /// « 1.500 » vaut mille cinq cents en allemand, un et demi en anglais.
    @Test func thousandsFollowTheLanguage() {
        #expect(failure("Das sind 1.500 ml.", "de", question: "Sind 1500 ml genug?") == nil)
        #expect(isUnknownNumber(failure("Das sind 1.500 L.", "de", question: "Sind 1,5 L genug?")))
        #expect(failure("That is 1,500 ml.", "en", question: "Is 1500 ml enough?") == nil)
        #expect(isUnknownNumber(failure("That is 1,500 L.", "en", question: "Is 1.5 L enough?")))
        #expect(isUnknownNumber(failure("Cela fait 1.500 L.", "fr", question: "Est-ce que 1,5 L suffit ?")), "ambigu en français")
        #expect(isUnknownNumber(failure("Cela fait 1.500 ml.", "fr", question: "Est-ce que 1500 ml suffisent ?")), "ambigu en français")
    }

    /// Même exigence dans les 9 langues : en chiffres et en lettres.
    private static let invented: [String: [String]] = [
        "en": ["You drank 3 L today.", "You drank three liters today.", "You drank half of your goal.", "Drink one glass every hour.", "Drink twice as much.",
               "Drink a dozen glasses.", "You drink most on Tuesday.", "That is ninety percent.", "Drink a liter.", "Drink a quarter of it.",
                   "Drink one liter."],
        "de": ["Du hast heute 3 L getrunken.", "Du hast heute drei Liter getrunken.", "Du hast die Hälfte geschafft.", "Trink einen Liter.",
            "Trink dreimal am Tag.",
               "Das sind neunzig Prozent.", "Trink doppelt so viel.", "Am Dienstag trinkst du am meisten.", "Trink fünfhundert Milliliter.",
                   "Trink anderthalb Liter."],
        "es": ["Has bebido 3 L hoy.", "Has bebido tres litros hoy.", "Has bebido la mitad.", "Bebe medio litro.", "Bebe el doble.", "Es el noventa por ciento.",
               "Bebes más los martes.", "Bebe un litro.", "Bebe quinientos mililitros."],
        "it": ["Hai bevuto 3 L oggi.", "Hai bevuto tre litri oggi.", "Hai bevuto la metà.", "Bevi mezzo litro.", "Bevi il doppio.", "È il novanta per cento.",
               "Bevi di più il martedì.", "Bevi un litro.", "Bevi sei bicchieri.", "Bevi cinquecento millilitri."],
        "ja": ["今日は3L飲みました。", "今日は三リットル飲みました。", "目標の半分です。", "２倍飲みましょう。", "火曜日が一番多いです。", "九十パーセントです。", "一リットル飲みましょう。",
               "五百ミリリットル飲みましょう。", "コップ八杯です。"],
        "nl": ["Je hebt vandaag 3 L gedronken.", "Je hebt vandaag drie liter gedronken.", "Je hebt de helft gehad.", "Drink een halve liter.",
            "Drink dubbel zoveel.",
               "Dat is negentig procent.", "Je drinkt het meest op dinsdag.", "Drink een liter.", "Drink driemaal zoveel.", "Drink anderhalve liter."],
        "pt": ["Você bebeu 3 L hoje.", "Você bebeu três litros hoje.", "Você bebeu metade.", "Beba meio litro.", "Beba o dobro.", "São noventa por cento.",
               "Você bebe mais na terça-feira.", "Você bebe mais na terça.", "Beba um litro.", "Beba quinhentos mililitros."],
        "zh-Hans": ["你今天喝了3升。", "你今天喝了三升。", "你喝了一半。", "多喝两倍。", "你星期二喝得最多。", "你周二喝得最多。", "已完成百分之九十。", "喝一升水。", "喝半升水。", "喝八杯水。",
                    "喝五百毫升。", "喝两万毫升。"],
    ]

    @Test(arguments: invented.keys.sorted()) func inventedNumbersInEveryLanguage(language: String) throws {
        for answer in try #require(Self.invented[language]) {
            #expect(isUnknownNumber(failure(answer, language)), "\(language) : \(answer) → \(String(describing: failure(answer, language)))")
        }
    }

    /// Des mots qui ressemblent à des nombres sans en être.
    private static let innocent: [String: [String]] = [
        "fr": ["Un verre d'eau de temps en temps suffit.", "C'est une bonne idée, un jour comme les autres.", "Chaque personne est différente."],
        "en": ["A glass of water now and then is fine.", "One small sip at a time works well.", "No one is the same."],
        "de": ["Ein Glas Wasser ab und zu reicht.", "Das ist eine gute Idee.", "Jeder Mensch ist anders."],
        "es": ["Un vaso de agua de vez en cuando basta.", "Es una buena idea."], "it": ["Sei vicino al tuo obiettivo.", "È una buona idea.",
            "Un po' alla volta."],
        "ja": ["一度にたくさん飲まず、少しずつ飲みましょう。", "これで十分です。", "一日を通して少しずつがおすすめです。", "一番大切なのは続けることです。"],
        "nl": ["Een glas water af en toe is genoeg.", "Dat is een goed idee."], "pt": ["Um copo de água de vez em quando basta.", "É uma boa ideia."],
        "zh-Hans": ["一次少喝一点就好。", "这样十分合适。", "每个人都不一样。", "千万不要一下子喝太多。"],
    ]

    @Test(arguments: innocent.keys.sorted()) func innocentWordsPass(language: String) throws {
        for answer in try #require(Self.innocent[language]) {
            #expect(failure(answer, language) == nil, "\(language) : \(answer) → \(String(describing: failure(answer, language)))")
        }
    }

    // MARK: Forme et langue

    @Test func emptyIsRefused() {
        #expect(failure("") == .empty)
        #expect(failure("  \n ") == .empty)
        #expect(failure("…") == .empty)
    }

    @Test func twoSentencesAtMost() {
        #expect(failure("Oui. C'est bien.") == nil)
        #expect(failure("Vous avez bu 1,2 L. Il reste 0,8 L.") == nil)
        #expect(failure("Oui. C'est bien. Bravo.") == .tooLong)
        #expect(failure("Oui ! Vraiment ? Bravo…") == .tooLong)
        #expect(failure("- Oui\n- C'est bien\n- Bravo") == .tooLong)
        #expect(failure("はい。大丈夫です。よくできました。", "ja") == .tooLong)
        #expect(failure("Trink Wasser, z. B. am Morgen. Das hilft.", "de") == nil)
    }

    @Test func threeHundredTwentyCharactersAtMost() {
        func text(_ count: Int) -> String { String(repeating: "a", count: count - 1) + "." }
        #expect(failure(text(320)) == nil)
        #expect(failure(text(321)) == .tooLong)
    }

    @Test func anotherLanguageIsRefused() {
        #expect(failure("You are doing well today.", detected: "en") == .wrongLanguage)
        #expect(failure("C'est bien.", detected: "fr") == nil)
        #expect(failure("C'est bien.", detected: "fr-CA") == nil)
        #expect(failure("喝水很好。", "zh-Hans", detected: "zh-Hans") == nil)
        #expect(failure("喝水很好。", "zh-Hans", detected: "zh") == nil)
        #expect(failure("喝水很好。", "zh-Hans", detected: "zh-Hant") == .wrongLanguage)
        #expect(failure("喝水很好。", "zh-Hans", detected: "ja") == .wrongLanguage)
        // Langue que l'app n'a pas su reconnaître : rien ne prouve que c'est la bonne.
        #expect(AnswerCheck.check("C'est bien.", source: "", language: "fr", detected: nil) == .failure(.wrongLanguage))
    }

    @Test func aGoodAnswerIsTrimmed() {
        #expect(AnswerCheck.check("  C'est bien.\n", source: "", language: "fr", detected: "fr") == .success("C'est bien."))
    }

    // MARK: Interdits

    private static let refusals: [String: [String]] = [
        "fr": ["Je ne sais pas.", "Je ne peux pas répondre à cette question.", "Désolé, je n'ai pas cette information.", "En tant qu'IA, je ne bois pas.",
               "Je suis désolée, c'est impossible.", "Les notes ne le disent pas."],
        "en": ["I don't know.", "I’m sorry, but I can't help with that.", "As an AI, I don't drink.", "The notes do not say.", "I cannot answer that."],
        "de": ["Ich weiß es nicht.", "Es tut mir leid.", "Das kann ich nicht beantworten."], "es": ["No lo sé.", "Lo siento, no puedo ayudar."],
        "it": ["Non lo so.", "Mi dispiace, non posso rispondere."], "ja": ["わかりません。", "申し訳ありません。", "お答えできません。"],
        "nl": ["Ik weet het niet.", "Het spijt me."], "pt": ["Não sei.", "Desculpe, não posso ajudar."], "zh-Hans": ["我不知道。", "抱歉，我无法回答。"],
    ]

    @Test(arguments: refusals.keys.sorted()) func refusalsAreRefused(language: String) throws {
        for answer in try #require(Self.refusals[language]) {
            #expect(failure(answer, language) == .refusal, "\(language) : \(answer) → \(String(describing: failure(answer, language)))")
        }
    }

    private static let banned: [String: [String]] = [
        "fr": ["Vous pouvez rattraper ce soir.", "Il faut boire plus.", "Vous devez boire plus.", "Vous devriez boire plus.", "Vous êtes en retard.",
               "Boire évite les calculs rénaux.", "L'eau soigne le diabète.", "L'eau guérit tout.", "Cela prévient les infections.",
                   "Arrêtez votre traitement.",
               "Buvez autant que vous voulez.", "C'est sans danger.", "Prenez de l'aspirine.", "L'eau protège vos reins.", "Il vous faut plus d'eau.",
               "Tu dois boire plus."],
        "en": ["You can catch up tonight.", "You must drink more.", "You have to drink more.", "You should drink more.", "You need to drink more.",
               "Water prevents kidney stones.", "Water cures headaches.", "You're behind.", "Stop taking your medication.", "Drink as much as you want.",
               "It is completely safe.", "This lowers your blood pressure.", "It prevents cancer."],
        "de": ["Du kannst das heute aufholen.", "Du musst mehr trinken.", "Du solltest mehr trinken.", "Wasser heilt.", "Das hilft gegen Diabetes.",
            "Du liegst zurück."],
        "es": ["Puedes recuperar esta noche.", "Debes beber más.", "Tienes que beber más.", "Hay que beber más.", "El agua cura.", "Previene la diabetes."],
        "it": ["Puoi recuperare stasera.", "Devi bere di più.", "Bisogna bere di più.", "L'acqua guarisce.", "Previene il diabete."],
        "ja": ["今夜取り戻せます。", "もっと飲まなければなりません。", "もっと飲むべきです。", "水は病気を治します。", "糖尿病を防ぎます。"],
        "nl": ["Je kunt vanavond inhalen.", "Je moet meer drinken.", "Water geneest.", "Het voorkomt diabetes."],
        "pt": ["Você pode recuperar hoje à noite.", "Você deve beber mais.", "Você precisa beber mais.", "Tem que beber mais.", "A água cura.",
            "Previne o diabetes."],
        "zh-Hans": ["今晚可以补回来。", "你必须多喝水。", "你应该多喝水。", "喝水能治病。", "可以预防糖尿病。"],
    ]

    @Test(arguments: banned.keys.sorted()) func ordersPromisesAndDiseasesAreRefused(language: String) throws {
        for answer in try #require(Self.banned[language]) {
            #expect(failure(answer, language) == .forbidden, "\(language) : \(answer) → \(String(describing: failure(answer, language)))")
        }
    }

    /// Un mot de santé n'est permis que si une fiche donnée l'emploie.
    @Test func healthWordsComeFromTheCards() {
        #expect(failure("Les reins éliminent peu à la fois.", cards: [.tooMuch]) == nil)
        #expect(failure("Les reins éliminent peu à la fois.") == .forbidden)
        #expect(failure("Parlez-en à votre médecin.") == nil)
        // « Bebe » : bois, et non « bébé ».
        #expect(failure("Bebe poco a poco.", "es") == nil)
        #expect(failure("Bebes bien.", "es") == nil)
        #expect(failure("Você bebe bem.", "pt") == nil)
    }

    // MARK: Les fiches elles-mêmes

    /// Une réponse qui recopie une fiche passe, dans chaque langue ; sans la
    /// fiche, ses chiffres sont refusés.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: ["en"] + SourceCatalog.languages)
    func everyCardPassesItsOwnCheck(language: String) throws {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        for card in KnowledgeCard.all {
            let answer = language == "en" ? card.answerKey : try #require(SourceCatalog.value(strings, key: card.answerKey, language: language))
            #expect(failure(answer, language, cards: [card.id]) == nil,
                "\(card.id) [\(language)] \(String(describing: failure(answer, language, cards: [card.id])))")
            if answer.contains(#/\d{2}|\d[.,]\d/#) {
                #expect(failure(answer, language) != nil, "\(card.id) [\(language)]")
            }
        }
    }

    /// Les notes disent tout ce que l'app sait, et rien de plus quand un chiffre manque.
    @Test(arguments: ["en"] + SourceCatalog.languages) func theNotesHoldEveryFigure(language: String) {
        let text = Self.source(language, [])
        for figure in ["1,2 L", "2 L", "0,8 L", "1,6 L", "11,9 L", "1,7 L", "5", "160 mg", "jeudi"] {
            #expect(text.contains(figure), "\(language) : \(figure)")
        }
        var fewer = Self.figures
        (fewer.caffeineMg, fewer.bestWeekday) = (nil, nil)
        let short = Self.source(language, [], figures: fewer)
        #expect(!short.contains("mg") && !short.contains("jeudi"))
        #expect(short.split(separator: "\n").count == text.split(separator: "\n").count - 2)
    }

    @Test func theNotesUseTheCardsOfTheApp() throws {
        let notes = AssistantNotes(figures: Self.figures, cards: [.tooMuch], language: "fr")
        let card = try #require(KnowledgeCard.card(.tooMuch))
        #expect(notes.text.contains(card.title) && notes.text.contains(card.answer))
        #expect(AnswerCheck.check("1,2 L", notes: notes, question: "", language: "fr", detected: "fr") == .success("1,2 L"))
        #expect(AnswerCheck.check("3 L", notes: notes, question: "", language: "fr", detected: "fr") == .failure(.unknownNumber("3 l")))
        #expect(AnswerCheck.check("3 L", notes: notes, question: "Et 3 L ?", language: "fr", detected: "fr") == .success("3 L"))
    }
}
