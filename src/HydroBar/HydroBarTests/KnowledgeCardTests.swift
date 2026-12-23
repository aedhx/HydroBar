//
//  KnowledgeCardTests.swift
//  HydroBarTests
//
//  Les fiches « Comprendre » (spec Coach et assistant § A1) : complètes,
//  sourcées, courtes, et tenues par les mêmes garde-fous dans les 9 langues.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct KnowledgeCardTests {
    /// Ce que l'app dit d'elle-même : aucune source extérieure.
    private static let ownCards: Set<KnowledgeCard.ID> = [.goalMethod, .drinkShare]
    private static let languages = ["en"] + SourceCatalog.languages
    private static let maxAnswerLength = 260

    /// Ce qu'aucune fiche ne dit : rattraper, être en retard, devoir, une
    /// maladie nommée, une promesse de guérison.
    private static let forbidden: [String: [String]] = [
        "en": ["catch up", "behind", "you must", "you have to", "cure", "migraine", "kidney stone", "diabetes", "obes", "infection"],
        "de": ["aufhol", "nachhol", "im rückstand", "du musst", "heilt", "migräne", "nierenstein", "diabetes", "adipos", "infektion"],
        "es": ["recuperar", "ponerte al día", "con retraso", "debes", "tienes que", " cura ", "migraña", "cálculo", "diabetes", "obes", "infecci"],
        "fr": ["rattrap", "en retard", "il faut", "vous devez", "guéri", "migraine", "calcul rén", "diabète", "obès", "obésité", "infection"],
        "it": ["recuperare", "in ritardo", "devi", "bisogna", "guari", " cura ", "emicrania", "calcoli", "diabete", "obes", "infezion"],
        "ja": ["取り戻", "挽回", "遅れ", "なければな", "治", "片頭痛", "結石", "糖尿病", "肥満", "感染"],
        "nl": ["inhalen", "achterstand", "je moet", "genees", "migraine", "nierste", "diabetes", "obes", "infectie"],
        "pt": ["recuperar", "atrasad", "você deve", "tem de", "tem que", " cura ", "enxaqueca", "cálculo", "diabetes", "obes", "infecç"],
        "zh-Hans": ["补回", "追上", "落后", "必须", "治", "偏头痛", "结石", "糖尿病", "肥胖", "感染"],
    ]
    /// Réservé à `skinDetox`, qui dit justement ce qu'on n'en sait pas.
    private static let detoxWords = ["detox", "détox", "entgift", "デトックス", "排毒"]

    @Test func everyCardIsThereOnceInOrder() {
        #expect(KnowledgeCard.all.map(\.id) == KnowledgeCard.ID.allCases)
        for id in KnowledgeCard.ID.allCases {
            #expect(KnowledgeCard.card(id)?.id == id)
        }
    }

    @Test func everyClaimHasAnHTTPSSource() {
        for card in KnowledgeCard.all {
            #expect(card.sources.isEmpty == Self.ownCards.contains(card.id), "\(card.id)")
            for source in card.sources {
                #expect(source.url.scheme == "https" && source.url.host() != nil, "\(card.id)")
                #expect(!source.organisation.isEmpty, "\(card.id)")
                if let year = source.year { #expect((2000...2026).contains(year), "\(card.id)") }
            }
        }
    }

    /// Indépendant de la langue du Mac hôte.
    @Test func everyCardSpeaks() {
        #expect(KnowledgeCard.all.allSatisfy { !$0.title.isEmpty && !$0.answer.isEmpty })
        #expect(Set(KnowledgeCard.all.map(\.title)).count == KnowledgeCard.all.count)
        #expect(Set(KnowledgeCard.all.map(\.answer)).count == KnowledgeCard.all.count)
    }

    /// Un nombre reste sur la ligne de son unité.
    @Test func figuresStayWithTheirUnit() {
        #expect(KnowledgeCard.all.allSatisfy { !$0.answer.contains(/\d \S/) })
        #expect(KnowledgeCard.all.contains { $0.answer.contains("\u{a0}") })
    }

    @Test(.enabled(if: SourceCatalog.isReadable), arguments: KnowledgeCard.ID.allCases)
    func everyLanguageIsShortAndCareful(_ id: KnowledgeCard.ID) throws {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        let card = try #require(KnowledgeCard.card(id))
        for language in Self.languages {
            let title = try #require(Self.text(card.titleKey, language, strings), "\(id) [\(language)]")
            let answer = try #require(Self.text(card.answerKey, language, strings), "\(id) [\(language)]")
            #expect(!title.isEmpty && title.count <= 50, "\(id) [\(language)] \(title.count)")
            #expect(!answer.isEmpty && answer.count <= Self.maxAnswerLength, "\(id) [\(language)] \(answer.count)")
            #expect(Self.sentenceCount(answer) <= 2, "\(id) [\(language)]")
            let spoken = (title + " " + answer).lowercased()
            let banned = try #require(Self.forbidden[language]) + (id == .skinDetox ? [] : Self.detoxWords)
            #expect(banned.filter(spoken.contains) == [], "\(id) [\(language)]")
            if language == "fr" {
                #expect(SourceCatalog.hasFrenchSpacing(title) && SourceCatalog.hasFrenchSpacing(answer), "\(id)")
                #expect(!spoken.contains("’"), "\(id)")
            }
        }
    }

    /// Un chiffre perdu ou changé par une traduction fausserait la source.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: KnowledgeCard.ID.allCases)
    func everyLanguageKeepsTheSameFigures(_ id: KnowledgeCard.ID) throws {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        let card = try #require(KnowledgeCard.card(id))
        for language in SourceCatalog.languages {
            var answer = Self.text(card.answerKey, language, strings) ?? ""
            // « 1日 », « 1件 » : en japonais, ce 1 est un mot (« par jour », « un seul »).
            if language == "ja" {
                answer = answer.replacingOccurrences(of: "(?<!\\d)1(?=日|件|時間|杯|kg)", with: "", options: .regularExpression)
            }
            #expect(Self.figures(answer) == Self.figures(card.answerKey), "\(id) [\(language)]")
        }
    }

    /// Les totaux européens comprennent l'eau des aliments ; le repère des
    /// urines ne vaut pas après 65 ans et n'est pas un diagnostic.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: languages)
    func theLimitsAreSaid(_ language: String) throws {
        let foodWater = ["en": "including the water in food", "de": "das wasser im essen eingerechnet",
                         "es": "con el agua de los alimentos incluida", "fr": "eau des aliments comprise",
                         "it": "compresa l'acqua degli alimenti", "ja": "食べ物に含まれる水分も合わせて",
                         "nl": "inclusief het water in je eten", "pt": "incluindo a água dos alimentos",
                         "zh-Hans": "包含食物中的水分"]
        for id in [KnowledgeCard.ID.needs, .pregnancy] {
            #expect(try Self.answer(id, language).contains(try #require(foodWater[language])), "\(id)")
        }
        let urine = try Self.answer(.urine, language)
        #expect(urine.contains("65"))
        #expect(["diagnos", "diagnós", "診断", "诊断"].contains(where: urine.contains))
    }

    /// Les fiches sur l'app suivent son code : un taux modifié ici sans la
    /// fiche fait échouer ce test. Le supplément n'existe que pour une
    /// réponse de l'accueil, citée telle qu'elle y est écrite.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: languages)
    func theGoalCardMatchesTheCode(_ language: String) throws {
        let answer = try Self.answer(.goalMethod, language)
        #expect(Self.figures(answer.replacingOccurrences(of: "1kg", with: "kg"))
            == [2, GoalSuggestion.millilitersPerKilogram, 50, UsageReason.active.goalSuggestionExtraMl].sorted())
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        let reason = try #require(Self.text("I exercise or it's hot", language, strings))
        #expect(answer.contains(reason.lowercased()))
    }

    /// Chaque boisson intégrée, par son nom, devant sa part à elle.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: languages)
    func theShareCardMatchesEveryDrink(_ language: String) throws {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        let answer = try Self.answer(.drinkShare, language)
        for drink in DrinkCatalog.builtIns where drink.id != "sparkling" {
            let names = try #require(Self.text(drink.name, language, strings)).lowercased()
                .components(separatedBy: CharacterSet(charactersIn: "/・"))
                .map { $0.trimmingCharacters(in: .whitespaces) }
            let found = try #require(names.compactMap { answer.range(of: $0) }.first, "\(drink.id) [\(language)]")
            let share = answer[found.upperBound...].firstMatch(of: /(\d+)\s?%/)
            #expect(share.flatMap { Double($0.1) } == (drink.factor * 100).rounded(), "\(drink.id) [\(language)]")
        }
        // Absente du texte : elle compte comme l'eau.
        #expect(DrinkCatalog.builtIn("sparkling")?.factor == DrinkCatalog.water.factor)
    }

    /// L'avertissement renvoie au médecin pour un traitement ou une restriction.
    @Test func theDisclaimerSendsToTheDoctor() {
        #expect(KnowledgeCardText.disclaimer.contains(KnowledgeCardText.askYourDoctor))
        #expect(KnowledgeCardText.disclaimer != KnowledgeCardText.askYourDoctor)
    }

    /// Onces et livres pour qui les utilise, calculées depuis les mêmes constantes.
    @Test func theGoalCardConvertsForOunces() throws {
        let american = Locale(identifier: "en_US")
        #expect(KnowledgeCardText.goalUnits(unit: .cl, locale: Locale(identifier: "fr_FR")) == nil)
        #expect(KnowledgeCardText.goalUnits(unit: .oz, locale: american) == "2 L ≈ 68 oz · 30 ml/kg ≈ 0.46 oz/lb · 500 ml ≈ 17 oz")
        #expect(KnowledgeCardText.goalUnits(unit: .ozUK, locale: Locale(identifier: "en_GB"))
            == "2 L ≈ 70 oz · 30 ml/kg ≈ 0.48 oz/lb · 500 ml ≈ 18 oz")
    }

    /// Propositions coupées, ici ou depuis un autre appareil : la fiche sur le
    /// calcul de l'objectif quitte la liste, les autres restent dans l'ordre.
    @Test func theGoalCardLeavesTheListWhenSuggestionsAreOff() {
        #expect(KnowledgeCard.visible(goalSuggestionsOff: false) == KnowledgeCard.all)
        let ids = KnowledgeCard.visible(goalSuggestionsOff: true).map(\.id)
        #expect(ids == KnowledgeCard.ID.allCases.filter { $0 != .goalMethod })
    }

    /// Ce que l'app lit pour en décider, dans des réglages propres au test.
    @Test func suggestionsAreOffForAMedicalProfileOrAnotherDevice() throws {
        let name = "HydroBarTests.knowledge.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(!UsageReasonGate.suggestionsAreOff(defaults: defaults))
        defaults.set(UsageReason.medical.rawValue, forKey: UsageReasonGate.key)
        #expect(UsageReasonGate.suggestionsAreOff(defaults: defaults))
        defaults.set(UsageReason.habit.rawValue, forKey: UsageReasonGate.key)
        #expect(!UsageReasonGate.suggestionsAreOff(defaults: defaults))
        // Le drapeau reçu, sans la raison.
        defaults.set(true, forKey: UsageReasonStore.suggestionsOffKey)
        #expect(UsageReasonGate.suggestionsAreOff(defaults: defaults))
    }

    /// Une fiche informe : aucune ne dit de boire plus, ce qui serait faux
    /// pour une personne qui doit limiter les liquides.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: KnowledgeCard.ID.allCases)
    func noCardOrdersToDrinkMore(_ id: KnowledgeCard.ID) throws {
        let orders = ["en": ["drink more"], "de": ["trink mehr"], "es": ["bebe más"], "fr": ["buvez davantage", "buvez plus"],
                      "it": ["bevi di più"], "ja": ["多めに飲み", "たくさん飲み"], "nl": ["drink meer"], "pt": ["beba mais"],
                      "zh-Hans": ["要多喝", "请多喝"]]
        for language in Self.languages {
            let answer = try Self.answer(id, language)
            #expect(try #require(orders[language]).filter(answer.contains) == [], "\(id) [\(language)]")
        }
    }

    @Test(.enabled(if: SourceCatalog.isReadable), arguments: ["HydroBariOS/HydrationSettingsForm.swift", "HydroBar/HydrationSettingsPage.swift"])
    func theSettingsAskTheManagerBeforeTheGoalLink(_ path: String) {
        let source = SourceCatalog.source(path)
        #expect(source.components(separatedBy: "GoalOriginButton()").count == 2)
        #expect(source.contains(/if !manager\.goalSuggestionsAreOff \{\s+GoalOriginButton\(\)/))
    }

    /// Les deux listes reçoivent la même réponse ; la vue ne lit aucun réglage.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: ["HydroBariOS/KnowledgeSettingsForm.swift", "HydroBar/HydrationSettingsPage.swift"])
    func theListsAskTheManager(_ path: String) {
        #expect(SourceCatalog.source(path).contains("goalSuggestionsOff: manager.goalSuggestionsAreOff"))
    }

    // MARK: - Outils

    /// La réponse, en minuscules.
    private static func answer(_ id: KnowledgeCard.ID, _ language: String) throws -> String {
        let card = try #require(KnowledgeCard.card(id))
        return try #require(text(card.answerKey, language, SourceCatalog.strings(SourceCatalog.localizable))).lowercased()
    }

    /// La clé est le texte anglais.
    private static func text(_ key: String, _ language: String, _ strings: [String: Any]) -> String? {
        guard strings[key] != nil else { return nil }
        return language == "en" ? key : SourceCatalog.value(strings, key: key, language: language)
    }

    /// Un point suivi d'une espace ou de la fin ; le point idéographique partout.
    private static func sentenceCount(_ text: String) -> Int {
        text.matches(of: /[.!?](?=\s|$)|[。！？]/).count
    }

    /// Les nombres d'un texte, triés ; « 2,5 » et « 2.5 » se valent.
    private static func figures(_ text: String) -> [Double] {
        text.matches(of: /\d+(?:[.,]\d+)?/)
            .compactMap { Double($0.output.replacingOccurrences(of: ",", with: ".")) }
            .sorted()
    }
}
