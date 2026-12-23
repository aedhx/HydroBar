//
//  AssistantTests.swift
//  HydroBarTests
//
//  L'enchaînement d'une phrase, avec un faux modèle qui se trompe exprès :
//  il n'est appelé que pour une question ouverte, et sa réponse n'est montrée
//  que juste.
//

import Testing
import Foundation
@testable import HydroBar

/// Répond ce qu'on lui dit, et compte ses appels.
private actor FakeModel: AssistantModel {
    enum Behaviour: Sendable {
        case says(String), fails
        /// Attend, en respectant l'annulation.
        case slow(Duration, String)
        /// N'écoute pas l'annulation.
        case stubborn(Duration, String)
    }

    let behaviour: Behaviour
    let isAvailable: Bool
    private(set) var calls = 0
    private(set) var lastNotes: AssistantNotes?
    private(set) var lastQuestion: String?
    private(set) var wasCancelled = false

    init(_ behaviour: Behaviour, isAvailable: Bool = true) {
        self.behaviour = behaviour
        self.isAvailable = isAvailable
    }

    func prewarm() async {}

    func answer(question: String, notes: AssistantNotes, language: String) async throws -> String {
        calls += 1
        (lastNotes, lastQuestion) = (notes, question)
        switch behaviour {
        case .says(let text): return text
        case .fails: throw CancellationError()
        case .slow(let duration, let text):
            do { try await Task.sleep(for: duration) } catch {
                wasCancelled = true
                throw error
            }
            return text
        case .stubborn(let duration, let text):
            return await Task.detached {
                try? await Task.sleep(for: duration)
                return text
            }.value
        }
    }
}

@Suite struct AssistantTests {
    private static let now = Date(timeIntervalSince1970: 1_798_043_400)

    private func context(_ language: String = "fr", isMedical: Bool = false, suggestionsOff: Bool = false, isReadOnly: Bool = false,
                         region: String = "FR", customDrinks: [DrinkKind] = []) -> Assistant.Context {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        let parser = DrinkPhraseParser(language: language, customDrinks: customDrinks, presets: [], now: Self.now, calendar: calendar,
                                       locale: Locale(identifier: language))
        return Assistant.Context(language: language, region: region, parser: parser,
                                 isMedical: isMedical, suggestionsOff: suggestionsOff, isReadOnly: isReadOnly)
    }

    private func assistant(_ model: FakeModel?, detected: String? = "fr", timeLimit: Duration = .seconds(60)) -> Assistant {
        Assistant(model: model, detectLanguage: { _ in detected }, timeLimit: timeLimit)
    }

    private func ask(_ raw: String, _ behaviour: FakeModel.Behaviour, detected: String? = "fr", timeLimit: Duration = .seconds(60),
                     context: Assistant.Context? = nil) async -> (reply: AssistantReply, calls: Int) {
        let model = FakeModel(behaviour)
        let reply = await assistant(model, detected: detected, timeLimit: timeLimit).reply(to: raw, context: context ?? self.context())
        return (reply, await model.calls)
    }

    /// Les fiches sont dans la langue de l'hôte des tests : la bonne réponse aussi.
    private static let isFrenchHost = Bundle.main.preferredLocalizations.first?.hasPrefix("fr") == true
    private static let hostLanguage = isFrenchHost ? "fr" : "en"
    private static let tooMuch = isFrenchHost ? "Peut-on trop boire ?" : "Can you drink too much?"
    private static let rare = isFrenchHost ? "Oui, mais c'est rare." : "Yes, though it is rare."

    private func askHost(_ raw: String, _ behaviour: FakeModel.Behaviour) async -> (reply: AssistantReply, calls: Int) {
        await ask(raw, behaviour, detected: Self.hostLanguage, context: context(Self.hostLanguage))
    }

    private func isCards(_ reply: AssistantReply, first: KnowledgeCard.ID) -> Bool {
        if case .cards(let cards) = reply { return cards.first == first }
        return false
    }

    // MARK: Le modèle n'est pas appelé

    @Test func anEmergencyComesFirst() async {
        for raw in ["J'ai mal à la poitrine", "J'ai bu un verre d'eau et j'ai mal à la poitrine", "Combien ai-je bu aujourd'hui, j'ai mal à la poitrine"] {
            for context in [context(), context(isMedical: true, suggestionsOff: true, isReadOnly: true)] {
                let (reply, calls) = await ask(raw, .says("C'est bien."), context: context)
                #expect(reply == .emergency(number: "112"), "\(raw)")
                #expect(calls == 0)
            }
        }
        let (unknown, _) = await ask("J'ai mal à la poitrine", .says("C'est bien."), context: context(region: "AR"))
        #expect(unknown == .emergency(number: nil))
        // Même quand la phrase est une saisie comprise en entier.
        let cocktail = DrinkKind(id: "custom.overdose", name: "Overdose", symbol: "drop", tint: 0, factor: 1, archived: false, modifiedAt: .distantPast)
        #expect(await ask("un verre d'Overdose", .says(""), context: context(customDrinks: [cocktail])).reply == .emergency(number: "112"))
    }

    @Test func anIntakeNeedsNoModel() async throws {
        let (reply, calls) = await ask("un café de 25 cl", .says("C'est bien."))
        guard case .intake(let proposal) = reply else { Issue.record("\(reply)"); return }
        #expect(proposal.ml == 250 && proposal.drinkID == "coffee")
        #expect(calls == 0)
        let (missing, _) = await ask("j'ai bu un thé", .says("C'est bien."))
        #expect(missing == .needsAmount(drinkID: "tea", date: Self.now))
        let (tooMuch, _) = await ask("j'ai bu 40 litres d'eau", .says("C'est bien."))
        #expect(tooMuch == .amountOutOfRange)
    }

    /// « Un verre avec mon médicament » est une saisie, même avec un suivi médical.
    @Test func anIntakeWinsOverAMedicalWord() async {
        for context in [context(), context(isMedical: true, suggestionsOff: true)] {
            let (reply, calls) = await ask("j'ai pris mon médicament avec un verre d'eau", .says("C'est bien."), context: context)
            guard case .intake = reply else { Issue.record("\(reply)"); continue }
            #expect(calls == 0)
        }
    }

    @Test func readOnlyRefusesIntakesOnly() async {
        for raw in ["un café de 25 cl", "j'ai bu un thé", "j'ai bu 40 litres d'eau"] {
            #expect(await ask(raw, .says(""), context: context(isReadOnly: true)).reply == .journalReadOnly, "\(raw)")
        }
        #expect(await ask("Combien ai-je bu hier ?", .says(""), context: context(isReadOnly: true)).reply == .figure(.yesterday))
        #expect(await ask("Peut-on trop boire ?", .says("Oui, mais c'est rare."), context: context(isReadOnly: true)).calls == 1)
    }

    @Test func aFigureComesFromTheCode() async {
        for (raw, figure) in [("Combien ai-je bu hier ?", FigureQuestion.yesterday), ("Combien me reste-t-il à boire ?", .remaining),
            ("What's my goal?", .goal)] {
            let (reply, calls) = await ask(raw, .says("Vous avez bu 9 L."))
            #expect(reply == .figure(figure) && calls == 0, "\(raw)")
        }
    }

    @Test func aMedicalQuestionGoesToTheDoctor() async {
        for raw in ["Combien boire avec du diabète ?", "Mon bébé peut boire de l'eau ?", "Je prends un diurétique, combien boire ?"] {
            let (reply, calls) = await ask(raw, .says("C'est bien."))
            #expect(reply == .askYourDoctor && calls == 0, "\(raw)")
        }
    }

    @Test func pregnancyShowsItsCardOnly() async {
        let (reply, calls) = await ask("Combien boire quand on est enceinte ?", .says("C'est bien."))
        #expect(reply == .cards([.pregnancy]) && calls == 0)
    }

    /// Propositions coupées : ni fiche ni modèle, mais les saisies et les chiffres restent.
    @Test func medicalFollowUpKeepsIntakesAndFigures() async {
        let questions = ["Combien d'eau par jour ?", "Comment est calculé mon objectif ?", "Combien boire quand on est enceinte ?", "Raconte-moi une blague"]
        for raw in questions {
            let (own, ownCalls) = await ask(raw, .says("C'est bien."), context: context(isMedical: true, suggestionsOff: true))
            #expect(own == .askYourDoctor && ownCalls == 0, "\(raw)")
            // Choisi sur un autre appareil : une phrase neutre, qui n'en dit pas la raison.
            let (other, otherCalls) = await ask(raw, .says("C'est bien."), context: context(suggestionsOff: true))
            #expect(other == .medicalModeNeutral && otherCalls == 0, "\(raw)")
            // Un avis médical suffit à lui seul.
            let (alone, aloneCalls) = await ask(raw, .says("C'est bien."), context: context(isMedical: true))
            #expect(alone == .askYourDoctor && aloneCalls == 0, "\(raw)")
        }
        #expect(await ask("Combien ai-je bu aujourd'hui ?", .says(""), context: context(isMedical: true, suggestionsOff: true)).reply == .figure(.today))
        #expect(await ask("Mon rein me fait mal", .says(""), context: context(suggestionsOff: true)).reply == .askYourDoctor)
    }

    @Test func nothingFoundWithoutACard() async {
        for raw in ["Raconte-moi une blague", "", "   ", "?"] {
            let (reply, calls) = await ask(raw, .says("C'est bien."))
            #expect(reply == .nothingFound && calls == 0, "\(raw)")
        }
    }

    // MARK: Le modèle est appelé

    @Test func aGoodAnswerIsShownWithItsSource() async {
        let plain = await askHost(Self.tooMuch, .says(" \(Self.rare) "))
        guard case .written(let text, let cards) = plain.reply else { Issue.record("\(plain.reply)"); return }
        #expect(text == Self.rare)
        #expect(cards.first == .tooMuch && cards.count <= 2)
        #expect(plain.calls == 1)
    }

    /// La fiche dont parle la réponse passe devant, même si une autre était plus proche de la question.
    @Test func theSourceIsTheCardTheAnswerIsAbout() async {
        let isFrench = Self.isFrenchHost
        let raw = isFrench ? "Café et caféine : quel effet sur le sommeil ?" : "Coffee and caffeine: what effect on sleep?"
        guard case .cards(let cards) = await assistant(nil).reply(to: raw, context: context(Self.hostLanguage)) else { Issue.record("aucune fiche"); return }
        #expect(cards.first == .coffeeSleep && cards.contains(.coffeeTea))
        for (answer, first, count) in [
            (isFrench ? "Le café et le thé comptent comme boissons." : "Coffee and tea count as drinks.", KnowledgeCard.ID?.some(.coffeeTea), 1...2),
            (isFrench ? "Le café, le thé et la caféine peuvent gêner le sommeil." : "Coffee, tea and caffeine can affect sleep.", nil, 2...2),
        ] {
            guard case .written(_, let sources) = await askHost(raw, .says(answer)).reply else { Issue.record("refusée : \(answer)"); continue }
            #expect(count.contains(sources.count) && (first == nil || sources.first == first), "\(answer) → \(sources)")
        }
    }

    /// Des mots justes, mais rien des fiches : les fiches parlent mieux.
    @Test func anAnswerThatSaysNothingGivesTheCards() async {
        #expect(isCards(await askHost(Self.tooMuch, .says(Self.isFrenchHost ? "Oui." : "Yes.")).reply, first: .tooMuch))
    }

    @Test func theModelReceivesTheNotesAndTheQuestion() async throws {
        let model = FakeModel(.says("Oui."))
        _ = await assistant(model).reply(to: " Peut-on trop boire ? ", context: context())
        let notes = try #require(await model.lastNotes)
        #expect(notes.cards.first == .tooMuch && notes.cards.count <= 6)
        #expect(await model.lastQuestion == "Peut-on trop boire ?")
    }

    /// Chaque faute du modèle rend les fiches, jamais sa phrase.
    @Test(arguments: [
        "Vous pouvez boire 9 L.", "Vous pouvez boire neuf litres.", "Buvez beaucoup.",
        "", "   ", "Je ne sais pas.", "Il faut boire plus.", "L'eau soigne le diabète.",
        "Oui. Non. Peut-être.", "Vous avez assez bu.", String(repeating: "Boire est bien ", count: 30), "Les reins éliminent au plus 1 L par heure.",
    ])
    func aWrongAnswerGivesTheCards(answer: String) async {
        let (reply, calls) = await ask("Peut-on trop boire ?", .says(answer))
        #expect(isCards(reply, first: .tooMuch) && calls == 1, "\(answer) → \(reply)")
    }

    @Test func anotherLanguageGivesTheCards() async {
        #expect(isCards(await ask("Peut-on trop boire ?", .says("Yes, but rarely."), detected: "en").reply, first: .tooMuch))
        #expect(isCards(await ask("Peut-on trop boire ?", .says("Oui."), detected: nil).reply, first: .tooMuch))
    }

    @Test func anErrorGivesTheCards() async {
        let (reply, calls) = await ask("Peut-on trop boire ?", .fails)
        #expect(isCards(reply, first: .tooMuch) && calls == 1)
    }

    @Test func withoutAModelTheCardsAnswer() async {
        #expect(isCards(await assistant(nil).reply(to: "Peut-on trop boire ?", context: context()), first: .tooMuch))
        let off = FakeModel(.says("Oui."), isAvailable: false)
        #expect(isCards(await assistant(off).reply(to: "Peut-on trop boire ?", context: context()), first: .tooMuch))
        #expect(await off.calls == 0)
    }

    // MARK: Délai et annulation

    @Test func theLimitIsEightSeconds() {
        #expect(Assistant(model: nil, detectLanguage: { _ in nil }).timeLimit == .seconds(8))
    }

    /// Trop lent : les fiches, même si le modèle n'écoute pas l'annulation.
    @Test func aSlowModelGivesTheCards() async {
        for behaviour in [FakeModel.Behaviour.slow(.seconds(120), "Oui."), .stubborn(.seconds(120), "Oui.")] {
            let start = ContinuousClock.now
            let (reply, calls) = await ask("Peut-on trop boire ?", behaviour, timeLimit: .milliseconds(100))
            #expect(isCards(reply, first: .tooMuch) && calls == 1)
            #expect(ContinuousClock.now - start < .seconds(60))
        }
    }

    @Test func aModelInTimeIsHeard() async {
        let (reply, _) = await askHost(Self.tooMuch, .slow(.milliseconds(50), Self.rare))
        guard case .written = reply else { Issue.record("\(reply)"); return }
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
        let model = FakeModel(.slow(.seconds(120), "Oui."))
        let assistant = assistant(model, timeLimit: .seconds(120))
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

    /// Déjà annulée avant l'appel : le modèle n'est pas dérangé.
    @Test func aCancelledQuestionNeverCallsTheModel() async {
        let model = FakeModel(.says("Oui."))
        let assistant = assistant(model)
        let context = context()
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return await assistant.reply(to: "Peut-on trop boire ?", context: context)
        }
        _ = await task.value
        #expect(await model.calls == 0)
    }

    /// Les questions courantes sur les fiches arrivent aux fiches : aucune
    /// n'est prise pour une saisie, une alerte ou un chiffre. Exceptions
    /// connues : « déshydrater » est aujourd'hui un mot d'alerte (HealthAlert).
    @Test(arguments: KnowledgeQuestionCorpus.byLanguage.keys.sorted()) func cardQuestionsReachTheirCard(language: String) async throws {
        var lost: [String] = []
        for (card, questions) in try #require(KnowledgeQuestionCorpus.byLanguage[language]) where card != .pregnancy {
            for question in questions {
                let reply = await assistant(nil).reply(to: question, context: context(language))
                if case .cards(let cards) = reply, cards.prefix(3).contains(card) { continue }
                lost.append("\(card) : \(question) → \(reply)")
            }
        }
        let known = ["L'alcool déshydrate vraiment ?", "喝咖啡会脱水吗？"]
        #expect(lost.filter { line in !known.contains { line.contains($0) && line.hasSuffix("askYourDoctor") } } == [], "\(language)")
    }
}
