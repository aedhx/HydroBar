//
//  AssistantTests.swift
//  HydroBarTests
//
//  L'enchaînement d'une phrase, avec un faux modèle qui se trompe exprès :
//  il n'est appelé que pour une question ouverte, et seul un choix que l'app
//  connaît est montré.
//

import Testing
import Foundation
@testable import HydroBar

/// Choisit ce qu'on lui dit, et compte ses appels.
private actor FakeModel: AssistantModel {
    enum Behaviour: Sendable {
        case chooses([String]), fails
        /// Attend, en respectant l'annulation.
        case slow(Duration, [String])
        /// N'écoute pas l'annulation.
        case stubborn(Duration, [String])
    }

    let behaviour: Behaviour
    var isAvailable: Bool {
        availabilityChecks += 1
        return isReady
    }
    private let isReady: Bool
    private(set) var calls = 0, availabilityChecks = 0
    private(set) var lastChoices: [AssistantOption] = []
    private(set) var lastQuestion, lastLanguage: String?
    private(set) var wasCancelled = false

    init(_ behaviour: Behaviour, isAvailable: Bool = true) {
        self.behaviour = behaviour
        isReady = isAvailable
    }

    func prewarm() async {}

    func choose(question: String, choices: [AssistantOption], language: String) async throws -> AssistantChoice {
        calls += 1
        (lastChoices, lastQuestion, lastLanguage) = (choices, question, language)
        switch behaviour {
        case .chooses(let ids): return AssistantChoice(ids: ids)
        case .fails: throw CancellationError()
        case .slow(let duration, let ids):
            do { try await Task.sleep(for: duration) } catch {
                wasCancelled = true
                throw error
            }
            return AssistantChoice(ids: ids)
        case .stubborn(let duration, let ids):
            return await Task.detached {
                try? await Task.sleep(for: duration)
                return AssistantChoice(ids: ids)
            }.value
        }
    }
}

@Suite struct AssistantTests {
    private static let now = Date(timeIntervalSince1970: 1_798_043_400)
    /// Une question ouverte, que l'index comprend aussi ; et une autre qu'il ne comprend pas.
    private static let open = "Le café gêne-t-il le sommeil ?"
    private static let unclear = "Tu me conseilles quoi ?"
    private static let milk = FakeModel.Behaviour.chooses(["card.milk"])

    private func context(_ language: String = "fr", isMedical: Bool = false, suggestionsOff: Bool = false, isReadOnly: Bool = false,
                         region: String = "FR", customDrinks: [DrinkKind] = []) -> Assistant.Context {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        let parser = DrinkPhraseParser(language: language, customDrinks: customDrinks, presets: [], now: Self.now, calendar: calendar,
                                       locale: Locale(identifier: language))
        return Assistant.Context(language: language, region: region, parser: parser,
                                 isMedical: isMedical, suggestionsOff: suggestionsOff, isReadOnly: isReadOnly)
    }

    private func ask(_ raw: String, _ behaviour: FakeModel.Behaviour = milk, timeLimit: Duration = .seconds(60),
                     context: Assistant.Context? = nil) async -> (reply: AssistantReply, calls: Int) {
        let model = FakeModel(behaviour)
        let reply = await Assistant(model: model, timeLimit: timeLimit).reply(to: raw, context: context ?? self.context())
        return (reply, await model.calls)
    }

    /// Sans modèle : les listes de mots.
    private func indexed(_ raw: String, context: Assistant.Context? = nil) async -> AssistantReply {
        await Assistant(model: nil).reply(to: raw, context: context ?? self.context())
    }

    // MARK: Le modèle n'est pas appelé

    @Test func anEmergencyComesFirst() async {
        for raw in ["J'ai mal à la poitrine", "J'ai bu un verre d'eau et j'ai mal à la poitrine", "Combien ai-je bu aujourd'hui, j'ai mal à la poitrine"] {
            for context in [context(), context(isMedical: true, suggestionsOff: true, isReadOnly: true)] {
                let (reply, calls) = await ask(raw, context: context)
                #expect(reply == .emergency(number: "112"), "\(raw)")
                #expect(calls == 0)
            }
        }
        let (unknown, _) = await ask("J'ai mal à la poitrine", context: context(region: "AR"))
        #expect(unknown == .emergency(number: nil))
        // Même quand la phrase est une saisie comprise en entier.
        let cocktail = DrinkKind(id: "custom.overdose", name: "Overdose", symbol: "drop", tint: 0, factor: 1, archived: false, modifiedAt: .distantPast)
        #expect(await ask("un verre d'Overdose", context: context(customDrinks: [cocktail])).reply == .emergency(number: "112"))
    }

    @Test func anIntakeNeedsNoModel() async throws {
        let (reply, calls) = await ask("un café de 25 cl")
        guard case .intake(let proposal) = reply else { Issue.record("\(reply)"); return }
        #expect(proposal.ml == 250 && proposal.drinkID == "coffee")
        #expect(calls == 0)
        let (missing, _) = await ask("j'ai bu un thé")
        #expect(missing == .needsAmount(drinkID: "tea", date: Self.now))
        let (tooMuch, _) = await ask("j'ai bu 40 litres d'eau")
        #expect(tooMuch == .amountOutOfRange)
    }

    /// « Un verre avec mon médicament » est une saisie, même avec un suivi médical.
    @Test func anIntakeWinsOverAMedicalWord() async {
        for context in [context(), context(isMedical: true, suggestionsOff: true)] {
            let (reply, calls) = await ask("j'ai pris mon médicament avec un verre d'eau", context: context)
            guard case .intake = reply else { Issue.record("\(reply)"); continue }
            #expect(calls == 0)
        }
    }

    @Test func readOnlyRefusesIntakesOnly() async {
        for raw in ["un café de 25 cl", "j'ai bu un thé", "j'ai bu 40 litres d'eau"] {
            #expect(await ask(raw, context: context(isReadOnly: true)).reply == .journalReadOnly, "\(raw)")
        }
        #expect(await ask("Combien ai-je bu hier ?", context: context(isReadOnly: true)).reply == .figure(.yesterday))
        #expect(await ask("Peut-on trop boire ?", context: context(isReadOnly: true)).calls == 1)
    }

    @Test func aFigureComesFromTheCode() async {
        for (raw, figure) in [("Combien ai-je bu hier ?", FigureQuestion.yesterday), ("Combien me reste-t-il à boire ?", .remaining),
            ("What's my goal?", .goal)] {
            let (reply, calls) = await ask(raw)
            #expect(reply == .figure(figure) && calls == 0, "\(raw)")
        }
    }

    @Test func aMedicalQuestionGoesToTheDoctor() async {
        for raw in ["Combien boire avec du diabète ?", "Mon bébé peut boire de l'eau ?", "Je prends un diurétique, combien boire ?"] {
            let (reply, calls) = await ask(raw)
            #expect(reply == .askYourDoctor && calls == 0, "\(raw)")
        }
    }

    @Test func pregnancyShowsItsCardOnly() async {
        let (reply, calls) = await ask("Combien boire quand on est enceinte ?")
        #expect(reply == .cards([.pregnancy]) && calls == 0)
    }

    /// Propositions coupées : ni fiche ni modèle, mais les saisies et les chiffres restent.
    @Test func medicalFollowUpKeepsIntakesAndFigures() async {
        let questions = ["Combien d'eau par jour ?", "Comment est calculé mon objectif ?", "Combien boire quand on est enceinte ?", "Raconte-moi une blague"]
        for raw in questions {
            let (own, ownCalls) = await ask(raw, context: context(isMedical: true, suggestionsOff: true))
            #expect(own == .askYourDoctor && ownCalls == 0, "\(raw)")
            // Choisi sur un autre appareil : une phrase neutre, qui n'en dit pas la raison.
            let (other, otherCalls) = await ask(raw, context: context(suggestionsOff: true))
            #expect(other == .medicalModeNeutral && otherCalls == 0, "\(raw)")
            // Un avis médical suffit à lui seul.
            let (alone, aloneCalls) = await ask(raw, context: context(isMedical: true))
            #expect(alone == .askYourDoctor && aloneCalls == 0, "\(raw)")
        }
        #expect(await ask("Combien ai-je bu aujourd'hui ?", context: context(isMedical: true, suggestionsOff: true)).reply == .figure(.today))
        #expect(await ask("Mon rein me fait mal", context: context(suggestionsOff: true)).reply == .askYourDoctor)
    }

    /// « Il vous reste 1 L » pousserait à boire une personne à qui l'on limite
    /// les liquides. Les autres chiffres sont déjà sur l'écran d'accueil.
    @Test func medicalFollowUpNeverSaysHowMuchIsLeft() async {
        for raw in ["Combien dois-je encore boire aujourd'hui ?", "How much more should I drink today?", "Combien me reste-t-il à boire ?"] {
            #expect(await ask(raw, context: context(isMedical: true, suggestionsOff: true)).reply == .askYourDoctor, "\(raw)")
            #expect(await ask(raw, context: context(suggestionsOff: true)).reply == .medicalModeNeutral, "\(raw)")
            #expect(await ask(raw).reply == .figure(.remaining), "\(raw)")
        }
        for (raw, figure) in [("Quel est mon objectif ?", FigureQuestion.goal), ("Combien ai-je bu cette semaine ?", .week)] {
            #expect(await ask(raw, context: context(isMedical: true)).reply == .figure(figure))
        }
    }

    @Test func nothingFoundWithoutACard() async {
        for (raw, expected) in [("Raconte-moi une blague", 1), ("?", 1), ("", 0), ("   ", 0)] {
            let (reply, calls) = await ask(raw, .chooses([]))
            #expect(reply == .nothingFound && calls == expected, "\(raw)")
        }
    }

    // MARK: Le modèle choisit

    @Test func theModelsCardsAreShown() async {
        #expect(await ask(Self.open).reply == .cards([.milk]))
        #expect(await ask(Self.open, .chooses(["card.habitTime", "card.needs"])).reply == .cards([.habitTime, .needs]))
        // Même quand l'index ne trouve rien.
        #expect(await indexed(Self.unclear) == .nothingFound)
        #expect(await ask(Self.unclear, .chooses(["card.needs"])).reply == .cards([.needs]))
    }

    @Test func theModelsFigureIsShown() async {
        for figure in FigureQuestion.allCases {
            let (reply, calls) = await ask(Self.unclear, .chooses(["figure.\(figure.rawValue)"]))
            #expect(reply == .figure(figure) && calls == 1, "\(reply)")
        }
    }

    /// Le modèle peut ajouter une alerte, où que soit son choix ; il n'en lève jamais une.
    @Test func theModelCanRaiseAnEmergency() async {
        for ids in [["needsHelp"], ["card.milk", "needsHelp"], ["figure.today", "needsHelp"], ["inconnu", "needsHelp"]] {
            #expect(await ask(Self.unclear, .chooses(ids)).reply == .emergency(number: "112"), "\(ids)")
        }
        #expect(await ask(Self.unclear, .chooses(["needsHelp"]), context: context(region: "AR")).reply == .emergency(number: nil))
        // Avant le danger de trop boire.
        #expect(await ask("Je bois 5 litres par jour, c'est trop ?", .chooses(["needsHelp"])).reply == .emergency(number: "112"))
        // Une question sur une période inconnue la propose aussi.
        #expect(await ask("Combien ai-je bu la semaine dernière ?", .chooses(["needsHelp"])).reply == .emergency(number: "112"))
        // Un refus ou une erreur n'est pas une alerte.
        #expect(await ask(Self.unclear, .fails).reply == .nothingFound)
        // Une urgence reconnue par le code le reste, quoi que choisisse le modèle.
        let (reply, calls) = await ask("J'ai mal à la poitrine", .chooses(["card.milk"]))
        #expect(reply == .emergency(number: "112") && calls == 0)
    }

    /// Deux fiches au plus, ou un chiffre seul ; le premier choix décide.
    @Test func tooManyChoicesAreCut() async {
        #expect(await ask(Self.open, .chooses(["card.milk", "card.heat", "card.sport"])).reply == .cards([.milk, .heat]))
        #expect(await ask(Self.open, .chooses(["card.milk", "card.milk", "card.sport"])).reply == .cards([.milk, .sport]))
        #expect(await ask(Self.open, .chooses(["card.milk", "figure.today"])).reply == .cards([.milk]))
        #expect(await ask(Self.open, .chooses(["figure.today", "card.milk", "figure.goal"])).reply == .figure(.today))
    }

    @Test func unknownIdentifiersAreIgnored() async {
        #expect(await ask(Self.open, .chooses(["card.diabetes", "card.sport"])).reply == .cards([.sport]))
        for ids in [["card.diabetes"], ["sport"], ["Buvez 9 L."], [""], ["figure.sport", "card.today"], ["CARD.MILK"], ["needshelp"]] {
            #expect(await ask(Self.open, .chooses(ids)).reply == indexed(Self.open), "\(ids)")
        }
        // Connu, mais pas proposé.
        let choice = AssistantChoice(ids: ["card.goalMethod", "card.milk"])
        #expect(choice.selection(among: [.card(.milk)]) == .cards([.milk]))
        #expect(choice.selection(among: [.figure(.today)]) == nil)
    }

    /// Rien, en erreur, éteint : les listes de mots répondent.
    @Test func withoutAChoiceTheIndexAnswers() async {
        let expected = await indexed(Self.open)
        #expect(expected == .cards([.coffeeSleep, .coffeeTea]) || expected == .cards([.coffeeSleep]))
        for behaviour in [FakeModel.Behaviour.chooses([]), .fails] {
            let (reply, calls) = await ask(Self.open, behaviour)
            #expect(reply == expected && calls == 1)
        }
        #expect(await ask(Self.unclear, .chooses([])).reply == .nothingFound)
        let off = FakeModel(Self.milk, isAvailable: false)
        #expect(await Assistant(model: off).reply(to: Self.open, context: context()) == expected)
        #expect(await off.calls == 0)
    }

    @Test func theModelReceivesTheQuestionAndEveryChoice() async {
        let model = FakeModel(Self.milk)
        _ = await Assistant(model: model).reply(to: " \(Self.open) ", context: context())
        #expect(await model.lastQuestion == Self.open)
        #expect(await model.lastLanguage == "fr")
        #expect(await model.lastChoices == AssistantOption.all)
        #expect(AssistantOption.all.count == KnowledgeCard.ID.allCases.count + FigureQuestion.allCases.count + 1)
        #expect(Set(AssistantOption.all.map(\.id)).count == AssistantOption.all.count)
        #expect(AssistantOption.all.allSatisfy { !$0.summary.isEmpty })
    }

    /// La semaine dernière, avant-hier : l'app n'a pas ce chiffre, et le modèle
    /// ne peut pas en donner un voisin.
    @Test(arguments: AssistantUnavailableFigures.byLanguage.keys.sorted()) func anUnavailablePeriodOffersNoFigure(language: String) async throws {
        for question in try #require(AssistantUnavailableFigures.byLanguage[language]) {
            #expect(FigureQuestion.find(in: AssistantText(question, language: language)) == nil, "\(language) : \(question)")
            for figure in FigureQuestion.allCases {
                let model = FakeModel(.chooses(["figure.\(figure.rawValue)"]))
                let reply = await Assistant(model: model).reply(to: question, context: context(language))
                #expect(reply != .figure(figure), "\(language) : \(question)")
                let withoutFigures = KnowledgeCard.ID.allCases.map(AssistantOption.card) + [.needsHelp]
                #expect(await model.lastChoices == withoutFigures, "\(language) : \(question)")
            }
        }
    }

    /// Les périodes que l'app connaît gardent leurs chiffres.
    @Test func aKnownPeriodKeepsTheFigures() async {
        for (language, question) in [
            ("fr", "T'as combien pour aujourd'hui ?"), ("fr", "Raconte ma semaine"), ("fr", "Et hier, ça donne quoi ?"),
            ("fr", "Je bois combien en général dans une journée ?"),
            ("fr", "Mon bilan des 7 derniers jours"), ("en", "So how did yesterday go?"), ("en", "Sum up my last 7 days"),
            ("de", "Wie lief es gestern?"), ("es", "¿Qué tal ayer?"),
            ("it", "Com'è andata ieri?"), ("ja", "昨日はどうだった？"), ("nl", "Hoe ging het gisteren?"), ("pt", "Como foi ontem?"), ("zh-Hans", "昨天怎么样？"),
        ] {
            let model = FakeModel(.chooses(["figure.yesterday"]))
            #expect(await Assistant(model: model).reply(to: question, context: context(language)) == .figure(.yesterday), "\(language) : \(question)")
        }
    }

    // MARK: Trop

    /// Le danger d'abord, quel que soit le choix du modèle.
    @Test func tooMuchComesFirst() async {
        let raw = "Je bois 5 litres par jour, c'est trop ?"
        #expect(await ask(raw, .chooses(["card.needs", "card.sport"])).reply == .cards([.tooMuch, .needs, .sport]))
        #expect(await ask(raw, .chooses(["card.needs", "card.tooMuch"])).reply == .cards([.tooMuch, .needs]))
        #expect(await ask(raw, .chooses(["figure.average"])).reply == .cards([.tooMuch]))
        #expect(await ask(raw, .fails).reply == .cards([.tooMuch, .needs]))
        #expect(await ask("J'ai bu trop d'eau et trop de café", .chooses(["card.coffeeTea"])).reply == .cards([.tooMuch, .coffeeTea]))
        #expect(await ask("Je suis trop occupé pour boire", .chooses(["card.habitTime"])).reply == .cards([.habitTime]))
        #expect(await ask("Enceinte, boire 5 litres par jour, c'est trop ?").reply == .cards([.tooMuch, .pregnancy]))
    }

    // MARK: Délai et annulation

    @Test func theLimitIsEightSeconds() {
        #expect(Assistant(model: nil).timeLimit == .seconds(8))
    }

    /// Trop lent : les listes de mots, même si le modèle n'écoute pas l'annulation.
    @Test func aSlowModelGivesTheCards() async {
        let expected = await indexed(Self.open)
        for behaviour in [FakeModel.Behaviour.slow(.seconds(120), ["card.milk"]), .stubborn(.seconds(120), ["card.milk"])] {
            let start = ContinuousClock.now
            let (reply, calls) = await ask(Self.open, behaviour, timeLimit: .milliseconds(100))
            #expect(reply == expected && calls == 1)
            #expect(ContinuousClock.now - start < .seconds(60))
        }
    }

    @Test func aModelInTimeIsHeard() async {
        #expect(await ask(Self.open, .slow(.milliseconds(50), ["card.milk"])).reply == .cards([.milk]))
    }

    /// Une réponse immédiate peut arriver avant que l'attente ait commencé.
    @Test func anImmediateAnswerIsNeverLost() async {
        for turn in 0..<20_000 {
            let answer = await AnswerDeadline.first(within: .seconds(60)) { "Oui." }
            guard answer == "Oui." else { Issue.record("perdue au tour \(turn)"); return }
        }
    }

    /// Feuille fermée : l'appel s'arrête, sans attendre le délai.
    @Test func cancellingStopsTheModel() async throws {
        let model = FakeModel(.slow(.seconds(120), ["card.milk"]))
        let assistant = Assistant(model: model, timeLimit: .seconds(120))
        let context = context()
        let start = ContinuousClock.now
        let task = Task { await assistant.reply(to: "Peut-on trop boire ?", context: context) }
        for _ in 0..<4_000 where await model.calls == 0 { try await Task.sleep(for: .milliseconds(5)) }
        task.cancel()
        _ = await task.value
        for _ in 0..<4_000 {
            if await model.wasCancelled { break }
            try await Task.sleep(for: .milliseconds(5))
        }
        #expect(await model.wasCancelled)
        #expect(ContinuousClock.now - start < .seconds(60))
    }

    /// Déjà annulée avant l'appel : le modèle n'est pas dérangé, pas même pour
    /// savoir s'il est disponible. Sans la garde, il l'était presque à chaque
    /// fois, et 6 fois sur 3 000 la question lui arrivait.
    @Test func aCancelledQuestionNeverCallsTheModel() async {
        let model = FakeModel(Self.milk)
        let assistant = Assistant(model: model)
        let context = context()
        for _ in 0..<20 {
            await Task {
                withUnsafeCurrentTask { $0?.cancel() }
                _ = await assistant.reply(to: Self.unclear, context: context)
            }.value
        }
        #expect(await model.calls == 0)
        #expect(await model.availabilityChecks == 0)
    }

    /// Les questions courantes sur les fiches arrivent aux fiches : aucune
    /// n'est prise pour une saisie, une alerte ou un chiffre. Exceptions
    /// connues : « déshydrater » est aujourd'hui un mot d'alerte (HealthAlert).
    @Test(arguments: KnowledgeQuestionCorpus.byLanguage.keys.sorted()) func cardQuestionsReachTheirCard(language: String) async throws {
        var lost: [String] = []
        for (card, questions) in try #require(KnowledgeQuestionCorpus.byLanguage[language]) where card != .pregnancy {
            for question in questions {
                let reply = await indexed(question, context: context(language))
                if case .cards(let cards) = reply, cards.contains(card) { continue }
                lost.append("\(card) : \(question) → \(reply)")
            }
        }
        let known = ["L'alcool déshydrate vraiment ?", "喝咖啡会脱水吗？"]
        #expect(lost.filter { line in !known.contains { line.contains($0) && line.hasSuffix("askYourDoctor") } } == [], "\(language)")
    }
}
