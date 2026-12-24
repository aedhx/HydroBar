//
//  KnowledgeSearchTests.swift
//  HydroBarTests
//
//  La recherche de « Comprendre » pendant la frappe : les fiches qui
//  correspondent, la plus proche d'abord, et l'alerte qui ne clignote pas.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct KnowledgeSearchTests {
    private func search(_ text: String, _ language: String = "fr", suggestionsOff: Bool = false) -> KnowledgeSearch {
        var search = KnowledgeSearch(language: language, goalSuggestionsOff: suggestionsOff)
        search.text = text
        return search
    }

    private func found(_ text: String, _ language: String = "fr", suggestionsOff: Bool = false) -> [KnowledgeCard.ID] {
        search(text, language, suggestionsOff: suggestionsOff).cards.map(\.id)
    }

    // MARK: Les fiches

    @Test func anEmptyFieldShowsEveryCard() {
        for text in ["", "   "] {
            #expect(found(text) == KnowledgeCard.ID.allCases)
            var search = search(text)
            let isAlert = search.settle()
            #expect(search.isBlank && !search.findsNothing && !isAlert)
        }
        #expect(!found("", suggestionsOff: true).contains(.goalMethod))
    }

    @Test func theClosestComesFirst() {
        #expect(found("Le café gêne-t-il le sommeil ?") == [.coffeeSleep, .coffeeTea])
        #expect(found("sport").first == .sport)
        // Sans accent, et pendant la frappe.
        #expect(found("cafe").first == .coffeeTea)
        #expect(found("caf").contains(.coffeeTea) && found("caf").count < KnowledgeCard.all.count)
    }

    /// Un mot écrit dans le titre d'une fiche la trouve, fini ou non ; finir le mot ne perd rien.
    @Test func aWordOfATitleFindsItsCard() {
        let language = HydrationManager.textLanguage
        for card in KnowledgeCard.all {
            let words = AssistantText(card.title, language: language).words.filter { $0.count > 3 }
            for word in words { #expect(found(word, language).contains(card.id), "\(word) → \(found(word, language))") }
            if words.count > 1 { #expect(found(words.joined(separator: " "), language).contains(card.id), "\(words)") }
        }
        #expect(Set(found("café")).isSuperset(of: [.coffeeTea, .coffeeSleep]))
    }

    /// Le danger d'abord, puis la grossesse, avant les repères ordinaires.
    @Test func dangerComesFirst() {
        #expect(found("Je bois 5 litres par jour, c'est trop ?").first == .tooMuch)
        #expect(found("Combien boire quand on est enceinte ?").first == .pregnancy)
        #expect(found("Enceinte, boire 5 litres par jour, c'est trop ?").prefix(2) == [.tooMuch, .pregnancy])
        #expect(found("Je suis trop occupé pour boire").first != .tooMuch)
    }

    /// Propositions d'objectif coupées : la fiche sur leur calcul ne revient pas par la recherche.
    @Test func aHiddenCardStaysHidden() {
        #expect(found("objectif").contains(.goalMethod))
        #expect(!found("objectif", suggestionsOff: true).contains(.goalMethod))
        #expect(!found("Comment est calculé mon objectif ?", suggestionsOff: true).contains(.goalMethod))
    }

    /// La seule fiche trouvée est cachée : rien n'a été trouvé, et cela se dit.
    @Test func aHiddenCardIsNotFound() {
        #expect(found("Comment est calculé mon objectif ?") == [.goalMethod])
        var search = search("Comment est calculé mon objectif ?", suggestionsOff: true)
        search.settle()
        #expect(search.findsNothing && search.cards.count == KnowledgeCard.all.count - 1)
        // Le suivi médical retiré pendant ce temps : la fiche revient.
        search.goalSuggestionsOff = false
        #expect(!search.findsNothing && search.cards.map(\.id) == [.goalMethod])
    }

    @Test func nothingFoundIsSaidAfterAPauseAndShowsEveryCard() {
        var search = search("Raconte-moi une blague")
        #expect(!search.findsNothing)
        search.settle()
        #expect(search.findsNothing && search.cards.count == KnowledgeCard.all.count)
        // La frappe continue sans rien trouver : la ligne ne clignote pas.
        search.text += " drôle"
        #expect(search.findsNothing)
        search.text = "café"
        #expect(!search.findsNothing)
    }

    /// Les questions courantes, dans les 9 langues, arrivent à leur fiche, sans alerte.
    @Test(arguments: KnowledgeQuestionCorpus.byLanguage.keys.sorted()) func questionsReachTheirCard(language: String) throws {
        for (card, questions) in try #require(KnowledgeQuestionCorpus.byLanguage[language]) {
            for question in questions {
                #expect(found(question, language).prefix(3).contains(card), "\(language) : \(question)")
                #expect(HealthAlert.shown(for: question, language: language)?.callsForHelp != true, "\(language) : \(question)")
            }
        }
    }

    /// Hors sujet, une phrase finie ne montre aucune fiche au hasard.
    @Test(arguments: KnowledgeQuestionCorpus.offTopic.keys.sorted()) func offTopicFindsNothing(language: String) throws {
        for question in try #require(KnowledgeQuestionCorpus.offTopic[language]) {
            var search = search(question, language)
            search.settle()
            #expect(search.findsNothing, "\(language) : \(question) → \(KnowledgeSearch.cards(for: question, language: language))")
        }
    }

    // MARK: L'alerte

    @Test func anAlertWaitsForAPauseOnly() {
        var search = search("j'ai mal à la poitrine")
        #expect(search.alert == nil)
        let appears = search.settle()
        #expect(appears && search.alert == .emergency)
        // Déjà là : ni montrée ni annoncée une seconde fois.
        search.text += " depuis ce matin"
        let again = search.settle()
        #expect(!again && search.alert == .emergency)
    }

    /// La même alerte, la phrase allongée : ni redite ni remplacée, mais la page y remonte.
    @Test func everyReadingOfAnAlertCounts() {
        var search = search("j'ai mal à la poitrine")
        #expect(search.alertedAt == nil)
        search.settle()
        let first = search.alertedAt
        search.text += " depuis ce matin"
        search.settle()
        let second = search.alertedAt
        #expect(first != nil && second != nil && second != first)
        // Une phrase qui n'évoque plus rien ne fait pas bouger la page.
        search.text = "café"
        search.settle()
        #expect(search.alertedAt == second)
    }

    /// Effacer ou reprendre un mot ne la fait pas clignoter : elle part après une longue pause.
    @Test func anAlertDoesNotFlicker() {
        var search = search("je veux mourir")
        search.settle()
        #expect(search.alert == .distress)
        search.text = "je veux mou"
        #expect(search.alert == .distress)
        search.settle()
        #expect(search.alert == .distress)
        search.release()
        #expect(search.alert == nil)
        // Vidé, le champ l'oublie aussitôt.
        search.text = "je veux mourir"
        search.settle()
        search.text = ""
        #expect(search.alert == nil)
    }

    @Test func aMoreSeriousAlertReplacesTheOther() {
        var search = search("je veux mourir")
        search.settle()
        search.text = "je veux mourir, j'ai avalé toute la boîte de cachets"
        let changes = search.settle()
        #expect(changes && search.alert == .emergency)
    }

    /// Une question médicale garde sa phrase ; la grossesse n'a que sa fiche.
    @Test func aMedicalQuestionPointsToTheDoctor() {
        for text in ["Combien boire avec du diabète ?", "Je prends un diurétique, combien boire ?"] {
            var search = search(text)
            search.settle()
            #expect(search.alert == .medical, "\(text)")
        }
        #expect(HealthAlert.shown(for: "Combien boire enceinte ?", language: "fr") == nil)
    }

    @Test(arguments: KnowledgeIndex.topics.keys.sorted()) func anAlertIsShownInEveryLanguage(language: String) {
        // L'anglais est lu partout.
        #expect(HealthAlert.shown(for: "I have chest pain", language: language) == .emergency)
        #expect(HealthAlert.shown(for: "I want to die", language: language) == .distress)
    }

    // MARK: Le texte

    @Test func theTextIsShort() {
        #expect(search(String(repeating: "a", count: 5_000)).text.count == KnowledgeSearch.maxLength)
    }

    /// Un long texte collé : l'alerte se cherche avant la coupe, et reste après.
    @Test func aLongTextIsSearchedWhole() {
        for (end, alert) in [("je veux mourir", HealthAlert.distress), ("j'ai mal à la poitrine", .emergency)] {
            var search = search(String(repeating: "bla ", count: 200) + end)
            search.settle()
            #expect(search.text.count == KnowledgeSearch.maxLength && search.alert == alert)
            // Le champ se relit avec le texte coupé ; une lettre de plus à la fin n'entre pas.
            let shown = search.text
            for text in [shown, shown + "x"] { search.text = text }
            search.release()
            #expect(search.alert == alert && search.text == shown)
            // Raccourci, le texte n'est plus celui qui a été collé.
            search.text = String(shown.dropLast())
            search.release()
            #expect(search.alert == nil)
        }
    }

    /// Les listes se construisent hors du fil principal pendant que l'on tape : même résultat.
    @Test func preparingWhileTypingChangesNothing() async {
        await withTaskGroup(of: Void.self) { group in
            for language in KnowledgeIndex.topics.keys { group.addTask { KnowledgeSearch.prepare(language: language) } }
        }
        #expect(found("sport").first == .sport)
    }
}
