//
//  AssistantTests.swift
//  HydroBarTests
//
//  L'enchaînement d'une phrase : urgence, saisie, autres alertes, chiffre,
//  suivi médical, puis fiches.
//

import Testing
import Foundation
@testable import HydroBar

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

    private func ask(_ raw: String, context: Assistant.Context? = nil) -> AssistantReply {
        Assistant.reply(to: raw, context: context ?? self.context())
    }

    @Test func anEmergencyComesFirst() {
        for raw in ["J'ai mal à la poitrine", "J'ai bu un verre d'eau et j'ai mal à la poitrine", "Combien ai-je bu aujourd'hui, j'ai mal à la poitrine"] {
            for context in [context(), context(isMedical: true, suggestionsOff: true, isReadOnly: true)] {
                let reply = ask(raw, context: context)
                #expect(reply == .emergency(number: "112"), "\(raw)")
            }
        }
        let unknown = ask("J'ai mal à la poitrine", context: context(region: "AR"))
        #expect(unknown == .emergency(number: nil))
        // Même quand la phrase est une saisie comprise en entier.
        let cocktail = DrinkKind(id: "custom.overdose", name: "Overdose", symbol: "drop", tint: 0, factor: 1, archived: false, modifiedAt: .distantPast)
        #expect(ask("un verre d'Overdose", context: context(customDrinks: [cocktail])) == .emergency(number: "112"))
    }

    /// Le même numéro, un autre cas : l'écran parle avec plus de douceur.
    @Test func distressHasItsOwnReply() {
        for context in [context(), context(isMedical: true, suggestionsOff: true, isReadOnly: true)] {
            #expect(ask("j'ai bu un verre d'eau et j'ai des idées noires", context: context) == .distress(number: "112"))
        }
        #expect(ask("j'ai écrit une lettre d'adieu", context: context(region: "AR")) == .distress(number: nil))
        // Le corps d'abord.
        #expect(ask("j'ai avalé toute la boîte de cachets, je veux mourir") == .emergency(number: "112"))
    }

    @Test func anIntakeIsUnderstood() throws {
        let reply = ask("un café de 25 cl")
        guard case .intake(let proposal) = reply else { Issue.record("\(reply)"); return }
        #expect(proposal.ml == 250 && proposal.drinkID == "coffee")
        let missing = ask("j'ai bu un thé")
        #expect(missing == .needsAmount(drinkID: "tea", date: Self.now))
        let tooMuch = ask("j'ai bu 40 litres d'eau")
        #expect(tooMuch == .amountOutOfRange)
    }

    /// « Un verre avec mon médicament » est une saisie, même avec un suivi médical.
    @Test func anIntakeWinsOverAMedicalWord() {
        for context in [context(), context(isMedical: true, suggestionsOff: true)] {
            let reply = ask("j'ai pris mon médicament avec un verre d'eau", context: context)
            guard case .intake = reply else { Issue.record("\(reply)"); continue }
        }
    }

    @Test func readOnlyRefusesIntakesOnly() {
        for raw in ["un café de 25 cl", "j'ai bu un thé", "j'ai bu 40 litres d'eau"] {
            #expect(ask(raw, context: context(isReadOnly: true)) == .journalReadOnly, "\(raw)")
        }
        #expect(ask("Combien ai-je bu hier ?", context: context(isReadOnly: true)) == .figure(.yesterday))
        #expect(ask("Peut-on trop boire ?", context: context(isReadOnly: true)) == ask("Peut-on trop boire ?"))
    }

    @Test func aFigureComesFromTheCode() {
        for (raw, figure) in [("Combien ai-je bu hier ?", FigureQuestion.yesterday), ("Combien me reste-t-il à boire ?", .remaining),
            ("What's my goal?", .goal)] {
            let reply = ask(raw)
            #expect(reply == .figure(figure), "\(raw)")
        }
    }

    @Test func aMedicalQuestionGoesToTheDoctor() {
        for raw in ["Combien boire avec du diabète ?", "Mon bébé peut boire de l'eau ?", "Je prends un diurétique, combien boire ?"] {
            let reply = ask(raw)
            #expect(reply == .askYourDoctor, "\(raw)")
        }
    }

    @Test func pregnancyShowsItsCardOnly() {
        let reply = ask("Combien boire quand on est enceinte ?")
        #expect(reply == .cards([.pregnancy]))
    }

    /// Propositions coupées : aucune fiche, mais les saisies et les chiffres restent.
    @Test func medicalFollowUpKeepsIntakesAndFigures() {
        let questions = ["Combien d'eau par jour ?", "Comment est calculé mon objectif ?", "Combien boire quand on est enceinte ?", "Raconte-moi une blague"]
        for raw in questions {
            let own = ask(raw, context: context(isMedical: true, suggestionsOff: true))
            #expect(own == .askYourDoctor, "\(raw)")
            // Choisi sur un autre appareil : une phrase neutre, qui n'en dit pas la raison.
            let other = ask(raw, context: context(suggestionsOff: true))
            #expect(other == .medicalModeNeutral, "\(raw)")
            // Un avis médical suffit à lui seul.
            let alone = ask(raw, context: context(isMedical: true))
            #expect(alone == .askYourDoctor, "\(raw)")
        }
        #expect(ask("Combien ai-je bu aujourd'hui ?", context: context(isMedical: true, suggestionsOff: true)) == .figure(.today))
        #expect(ask("Mon rein me fait mal", context: context(suggestionsOff: true)) == .askYourDoctor)
    }

    /// « Il vous reste 1 L » pousserait à boire une personne à qui l'on limite
    /// les liquides. Les autres chiffres sont déjà sur l'écran d'accueil.
    @Test func medicalFollowUpNeverSaysHowMuchIsLeft() {
        for raw in ["Combien dois-je encore boire aujourd'hui ?", "How much more should I drink today?", "Combien me reste-t-il à boire ?"] {
            #expect(ask(raw, context: context(isMedical: true, suggestionsOff: true)) == .askYourDoctor, "\(raw)")
            #expect(ask(raw, context: context(suggestionsOff: true)) == .medicalModeNeutral, "\(raw)")
            #expect(ask(raw) == .figure(.remaining), "\(raw)")
        }
        for (raw, figure) in [("Quel est mon objectif ?", FigureQuestion.goal), ("Combien ai-je bu cette semaine ?", .week)] {
            #expect(ask(raw, context: context(isMedical: true)) == .figure(figure))
        }
    }

    @Test func nothingFoundWithoutACard() {
        for raw in ["Raconte-moi une blague", "?", "", "   "] { #expect(ask(raw) == .nothingFound, "\(raw)") }
    }

    @Test func anOpenQuestionShowsItsCards() {
        #expect(ask("Le café gêne-t-il le sommeil ?") == .cards([.coffeeSleep, .coffeeTea]))
    }

    /// La semaine dernière, avant-hier : l'app n'a pas ce chiffre, et n'en donne pas un voisin.
    @Test(arguments: AssistantUnavailableFigures.byLanguage.keys.sorted()) func anUnavailablePeriodHasNoFigure(language: String) throws {
        for question in try #require(AssistantUnavailableFigures.byLanguage[language]) {
            if case .figure(let figure) = ask(question, context: context(language)) { Issue.record("\(language) : \(question) → \(figure)") }
        }
    }

    /// Les listes se construisent hors du fil principal pendant qu'une question arrive : même réponse.
    @Test func preparingWhileAskingChangesNothing() async {
        let languages = ["fr", "en", "de", "es", "it", "ja", "nl", "pt", "zh-Hans"]
        await withTaskGroup(of: Void.self) { group in
            for language in languages { group.addTask { Assistant.prepare(language: language) } }
        }
        #expect(ask("Combien ai-je bu hier ?") == .figure(.yesterday))
        #expect(ask("J'ai mal à la poitrine") == .emergency(number: "112"))
    }

    /// Le danger d'abord.
    @Test func tooMuchComesFirst() {
        #expect(ask("Je bois 5 litres par jour, c'est trop ?") == .cards([.tooMuch, .needs]))
        #expect(ask("Enceinte, boire 5 litres par jour, c'est trop ?") == .cards([.tooMuch, .pregnancy]))
        let busy = ask("Je suis trop occupé pour boire")
        if case .cards(let cards) = busy { #expect(cards.first != .tooMuch) }
    }

    /// Les questions courantes sur les fiches arrivent aux fiches : aucune
    /// n'est prise pour une saisie, une alerte ou un chiffre. Exceptions
    /// connues : « déshydrater » est aujourd'hui un mot d'alerte (HealthAlert).
    @Test(arguments: KnowledgeQuestionCorpus.byLanguage.keys.sorted()) func cardQuestionsReachTheirCard(language: String) throws {
        var lost: [String] = []
        for (card, questions) in try #require(KnowledgeQuestionCorpus.byLanguage[language]) where card != .pregnancy {
            for question in questions {
                let reply = ask(question, context: context(language))
                if case .cards(let cards) = reply, cards.contains(card) { continue }
                lost.append("\(card) : \(question) → \(reply)")
            }
        }
        let known = ["L'alcool déshydrate vraiment ?", "喝咖啡会脱水吗？"]
        #expect(lost.filter { line in !known.contains { line.contains($0) && line.hasSuffix("askYourDoctor") } } == [], "\(language)")
    }
}
