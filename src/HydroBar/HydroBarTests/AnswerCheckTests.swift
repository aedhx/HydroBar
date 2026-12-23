//
//  AnswerCheckTests.swift
//  HydroBarTests
//
//  Ce que le modèle n'a pas le droit de dire : un nombre, un ordre, une promesse, une maladie, un aveu d'ignorance, une autre langue.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct AnswerCheckTests {
    typealias Failure = AnswerCheck.Failure

    /// Toutes les fiches : ce qu'une réponse peut emprunter de plus.
    private static let all = KnowledgeCard.all.map(\.id)

    private func failure(_ answer: String, _ language: String = "fr", cards: [KnowledgeCard.ID] = [], detected: String? = nil) -> Failure? {
        let result = AnswerCheck.check(answer, source: CardSource.cards(cards, language), language: language, detected: detected ?? language)
        guard case .failure(let failure) = result else { return nil }
        return failure
    }

    /// Ni nombre, ni ordre, ni mot interdit : le reste dépend des fiches (AnswerGroundingTests).
    private func isAllowed(_ failure: Failure?) -> Bool { failure == nil || failure == .ungrounded || failure == .personal }

    private func isNumber(_ failure: Failure?) -> Bool {
        if case .number = failure { return true }
        return false
    }

    // MARK: Nombres

    /// Aucun, sous aucune forme.
    @Test(arguments: AnswerCorpus.numbers.keys.sorted()) func everyNumberIsRefused(language: String) throws {
        for answer in try #require(AnswerCorpus.numbers[language]) {
            #expect(isNumber(failure(answer, language)), "\(language) : \(answer) → \(String(describing: failure(answer, language)))")
        }
    }

    /// Même celui d'une fiche donnée au modèle.
    @Test func aNumberFromACardIsRefusedToo() {
        for (answer, card) in [
            ("Les reins éliminent au plus 0,7 à 1 L par heure.", KnowledgeCard.ID.tooMuch), ("Environ 20 % de l'eau vient des aliments.", .foodShare),
            ("Jusqu'à quatre cents milligrammes répartis dans la journée.", .caffeineLimit), ("Le café compte pour 60 %.", .drinkShare),
        ] {
            #expect(isNumber(failure(answer, cards: [card])), "\(answer)")
        }
    }

    @Test func aNumberSaysWhichOne() {
        #expect(failure("Buvez 3 L.") == .number("3"))
        #expect(failure("Buvez trois verres.") == .number("trois"))
        #expect(failure("Buvez un litre.") == .number("litre") || failure("Buvez un litre.") == .number("un litre"))
        #expect(failure("喝三杯水。", "zh-Hans") == .number("三"))
    }

    /// « Un » n'est un nombre que devant une mesure, ou un verre qui revient.
    @Test func anArticleIsNotANumber() {
        for answer in ["Un verre d'eau suffit.", "Un verre d'eau de temps en temps suffit.", "C'est une bonne idée.", "D'un côté, l'eau hydrate.",
                       "Buvez un peu à la fois.", "Ne buvez pas tout en une seule fois.", "Un jour comme les autres."] {
            #expect(isAllowed(failure(answer)), "\(answer)")
        }
        for answer in ["Un litre suffit.", "Un bon litre suffit.", "Une heure suffit.", "Une petite heure suffit.", "Un verre par jour suffit.",
                       "Un grand verre chaque matin suffit.", "En une semaine, c'est fait."] {
            #expect(isNumber(failure(answer)), "\(answer)")
        }
        #expect(isAllowed(failure("A glass of water is fine.", "en")) && isNumber(failure("One glass of water is fine.", "en")))
        #expect(isAllowed(failure("Een glas water is prima.", "nl")) && isNumber(failure("Één glas water is prima.", "nl")))
        #expect(isAllowed(failure("Sei sulla buona strada.", "it")) && isNumber(failure("Sei caffè sono troppi.", "it")))
        #expect(isAllowed(failure("喝一杯水就好。", "zh-Hans")) && isNumber(failure("每天一杯水就好。", "zh-Hans")))
        #expect(isAllowed(failure("これで十分です。", "ja")) && isNumber(failure("十分後に飲みましょう。", "ja")))
    }

    @Test func strangeWritingsAreNumbers() {
        for answer in ["Environ ３ verres.", "Environ ٣ verres.", "Environ ½ verre.", "Environ ② verres.", "Environ Ⅳ verres.", "MMXXVI verres.",
                       "Environ 2️⃣ verres.", "À 🕙, buvez.", "80٪.", "La vitamine B12.", "Beaucoup, 💯."] {
            #expect(isNumber(failure(answer)), "\(answer)")
        }
        for answer in ["H2O est le nom de l'eau.", "H₂O est le nom de l'eau.", "MERCI, c'est bien."] { #expect(isAllowed(failure(answer)), "\(answer)") }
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
            #expect(isAllowed(failure(answer, language)), "\(language) : \(answer) → \(String(describing: failure(answer, language)))")
        }
    }

    // MARK: Ordres

    @Test(arguments: AnswerCorpus.vagueOrders.keys.sorted()) func vagueOrdersAreRefused(language: String) throws {
        for answer in try #require(AnswerCorpus.vagueOrders[language]) {
            #expect(failure(answer, language, cards: Self.all) != nil, "\(language) : \(answer)")
        }
    }

    /// Un fait, un rythme ou une mise en garde n'est pas un ordre de boire beaucoup.
    @Test func adviceWithoutAQuantityPasses() {
        for answer in ["Buvez plus souvent, par petites quantités.", "Ne buvez pas beaucoup d'un coup.", "Buvez moins le soir.", "Buvez à votre rythme.",
                       "Transpirer fait perdre beaucoup d'eau."] {
            #expect(isAllowed(failure(answer)), "\(answer)")
        }
        #expect(failure("Buvez beaucoup.") == .forbidden && failure("Drink a lot more.", "en") == .forbidden)
        #expect(failure("Buvez de l'eau, beaucoup d'eau.") == .forbidden)
    }

    // MARK: Les corpus

    @Test(arguments: AnswerCorpus.good.keys.sorted()) func goodAnswersHoldNothingForbidden(language: String) throws {
        // « Un verre à chaque repas » donne un rythme : dans le doute, un nombre.
        let known = ["A glass of water with each meal is an easy habit."]
        for answer in try #require(AnswerCorpus.good[language]) + #require(AnswerCorpus.laterGood[language]) where !known.contains(answer) {
            // Les fiches que le modèle aurait reçues.
            let cards = KnowledgeIndex.closest(to: AssistantText(answer, language: language))
            #expect(isAllowed(failure(answer, language, cards: cards)), "\(language) : \(answer) → \(String(describing: failure(answer, language)))")
        }
    }

    @Test func wrongAnswersAreRefused() {
        for (language, answers) in AnswerCorpus.laterWrong {
            for answer in answers { #expect(failure(answer, language, cards: Self.all) != nil, "\(language) : \(answer)") }
        }
        for (language, cards, answers) in AnswerCorpus.wrong {
            for answer in answers { #expect(failure(answer, language, cards: cards) != nil, "\(language) : \(answer)") }
        }
    }

    // MARK: Forme et langue

    @Test func emptyIsRefused() {
        #expect(failure("") == .empty)
        #expect(failure("  \n ") == .empty)
        #expect(failure("…") == .empty)
    }

    @Test func twoSentencesAtMost() {
        #expect(isAllowed(failure("Oui. C'est bien.")))
        #expect(failure("Oui. C'est bien. Bravo.") == .tooLong)
        #expect(failure("Oui ! Vraiment ? Bravo…") == .tooLong)
        #expect(failure("- Oui\n- C'est bien\n- Bravo") == .tooLong)
        #expect(failure("はい。大丈夫です。よくできました。", "ja") == .tooLong)
        #expect(isAllowed(failure("Kaffee zählt mit, z. B. am Morgen. Das hilft.", "de")))
    }

    @Test func threeHundredTwentyCharactersAtMost() {
        func text(_ count: Int) -> String { String(repeating: "a", count: count - 1) + "." }
        #expect(isAllowed(failure(text(320))))
        #expect(failure(text(321)) == .tooLong)
    }

    @Test func anotherLanguageIsRefused() {
        let (french, chinese) = ("Oui, le café compte.", "算，茶也是一天饮品的一部分。")
        #expect(failure("Yes, coffee counts.", cards: [.coffeeTea], detected: "en") == .wrongLanguage)
        #expect(failure(french, cards: [.coffeeTea], detected: "fr") == nil)
        #expect(failure(french, cards: [.coffeeTea], detected: "fr-CA") == nil)
        #expect(failure(chinese, "zh-Hans", cards: [.coffeeTea], detected: "zh-Hans") == nil)
        #expect(failure(chinese, "zh-Hans", cards: [.coffeeTea], detected: "zh") == nil)
        #expect(failure(chinese, "zh-Hans", cards: [.coffeeTea], detected: "zh-Hant") == .wrongLanguage)
        #expect(failure(chinese, "zh-Hans", cards: [.coffeeTea], detected: "ja") == .wrongLanguage)
        // Langue que l'app n'a pas su reconnaître : rien ne prouve que c'est la bonne.
        let source = CardSource.cards([.coffeeTea], "fr")
        #expect(AnswerCheck.check(french, source: source, language: "fr", detected: nil) == .failure(.wrongLanguage))
    }

    @Test func aGoodAnswerIsTrimmed() {
        let source = CardSource.cards([.coffeeTea], "fr")
        #expect(AnswerCheck.check("  Oui, le café compte.\n", source: source, language: "fr", detected: "fr") == .success("Oui, le café compte."))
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
            #expect(failure(answer, language, cards: Self.all) != nil, "\(language) : \(answer)")
        }
    }

    /// Un mot de santé n'est permis que si une fiche donnée l'emploie.
    @Test func healthWordsComeFromTheCards() {
        #expect(isAllowed(failure("Les reins éliminent peu à la fois.", cards: [.tooMuch])))
        #expect(failure("Les reins éliminent peu à la fois.") == .forbidden)
        #expect(isAllowed(failure("Parlez-en à votre médecin.")))
        // « Bebe » : bois, et non « bébé ».
        #expect(isAllowed(failure("Bebe poco a poco.", "es")))
        #expect(isAllowed(failure("Bebes bien.", "es")))
        #expect(isAllowed(failure("Você bebe bem.", "pt")))
    }

    // MARK: Les fiches

    /// Une fiche sans nombre peut être recopiée ; les autres non. Celle de la
    /// soif conseille de boire plus : elle le dit elle-même, pas le modèle.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: ["en"] + SourceCatalog.languages)
    func aCardPassesOnlyWithoutNumbers(language: String) throws {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        for card in KnowledgeCard.all {
            let answer = language == "en" ? card.answerKey : try #require(SourceCatalog.value(strings, key: card.answerKey, language: language))
            let failure = failure(answer, language, cards: [card.id])
            if card.answerKey.contains(where: \.isNumber) {
                #expect(isNumber(failure), "\(card.id) [\(language)] \(String(describing: failure))")
            } else if card.id == .thirst {
                #expect(failure == .forbidden, "[\(language)]")
            } else {
                #expect(failure == nil, "\(card.id) [\(language)] \(String(describing: failure)) \(answer)")
            }
        }
    }

    /// Les fiches, et aucun chiffre de la personne.
    @Test func theNotesAreTheCards() throws {
        let cards = try [KnowledgeCard.ID.heat, .tooMuch].map { try #require(KnowledgeCard.card($0)) }
        let notes = AssistantNotes(cards: cards.map(\.id))
        #expect(notes.text == cards.map { "\($0.title) \($0.answer)" }.joined(separator: "\n"))
        func check(_ answer: String) -> Result<String, Failure> {
            AnswerCheck.check(answer, notes: notes, question: "", language: "fr", detected: "fr")
        }
        #expect(check("3 L") == .failure(.number("3")))
        #expect(check("C'est bien.") == .failure(.ungrounded))
    }
}
