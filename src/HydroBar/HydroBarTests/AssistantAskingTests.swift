//
//  AssistantAskingTests.swift
//  HydroBarTests
//
//  « Demander » dans le popover du Mac : Entrée pose la question et n'ajoute
//  rien, Échap défait une étape à la fois, et le popover fermé oublie tout.
//

import Foundation
import Testing
@testable import HydroBar

private let noon = Date(timeIntervalSince1970: 1_798_043_400)

@Suite struct AssistantAskingTests {
    private let intake = AssistantAnswer.intake(drinkID: "coffee", ml: 200, date: noon, isEstimated: false)

    private func asking(_ question: String = "un café", answer: AssistantAnswer? = nil) -> AssistantAsking {
        var asking = AssistantAsking()
        asking.open()
        asking.question = question
        if let answer { asking.submit { _ in answer } }
        return asking
    }

    @Test func itIsFoldedUntilOpened() {
        var asking = AssistantAsking()
        #expect(!asking.isOpen)
        let handled = asking.escape()
        #expect(!handled)
        asking.open()
        #expect(asking.isOpen && asking.answer == nil && asking.question.isEmpty)
    }

    // MARK: Entrée

    @Test func returnAsksTheTrimmedQuestionOnce() {
        var asking = asking("  un café \n"), asked: [String] = []
        for _ in 0..<3 { asking.submit { asked.append($0); return intake } }
        #expect(asked == ["un café"])
        #expect(asking.answer == intake)
        #expect(asking.count == 1)
        // Modifiée, elle se repose.
        asking.question = "un thé"
        #expect(asking.canSubmit)
        asking.submit { asked.append($0); return .topics }
        #expect(asked == ["un café", "un thé"])
        #expect(asking.count == 2)
    }

    @Test func anEmptyQuestionAsksNothing() {
        var asking = asking("   ")
        #expect(!asking.canSubmit)
        asking.submit { _ in Issue.record("rien à demander"); return .topics }
        #expect(asking.answer == nil)
    }

    @Test func theQuestionIsShort() {
        #expect(asking(String(repeating: "a", count: 5000)).question.count == AssistantAsking.maxLength)
    }

    @Test func anEmptiedFieldShowsTheSuggestionsAgain() {
        var asking = asking(answer: .topics)
        asking.question = ""
        #expect(asking.answer == nil && asking.isOpen)
    }

    // MARK: Entrée dans un champ de plusieurs lignes (iPhone)

    /// La quantité et l'heure corrigées sur la carte restent : la même question ne se repose pas.
    @Test func returnOnTheSameQuestionKeepsTheCard() {
        for (typed, before) in [("un café\n", "un café"), ("un\n café", "un café"), ("\nun café", "un café"), ("un café \n", "un café ")] {
            var asking = asking(answer: intake)
            asking.question = typed
            let isReturn = asking.takeReturn(before: before)
            // L'espace que le clavier ajoute ne fait pas une nouvelle question.
            #expect(isReturn && asking.question == before && !asking.canSubmit, "\(typed)")
            asking.submit { _ in Issue.record("déjà répondue"); return .topics }
            #expect(asking.answer == intake && asking.count == 1)
        }
    }

    @Test func returnOnANewQuestionAsksIt() {
        var asking = asking("deux cafés\n")
        let isReturn = asking.takeReturn(before: "deux cafés")
        #expect(isReturn && asking.question == "deux cafés" && asking.canSubmit)
        // Plusieurs lignes collées : les mots ne se touchent pas.
        asking.question = "un thé\nce matin"
        let isPasted = asking.takeReturn(before: "")
        #expect(isPasted && asking.question == "un thé ce matin")
        let isTyped = !asking.takeReturn(before: "un thé")
        #expect(isTyped && asking.question == "un thé ce matin")
    }

    /// Au plus long, Entrée pose encore la question.
    @Test func returnWorksOnTheLongestQuestion() {
        let long = String(repeating: "a", count: AssistantAsking.maxLength)
        var asking = asking(long + "\n")
        let isReturn = asking.takeReturn(before: long)
        #expect(isReturn && asking.question == long && asking.canSubmit)
        asking.question = long + "\n" + long
        _ = asking.takeReturn(before: long)
        #expect(asking.question.count == AssistantAsking.maxLength)
    }

    // MARK: Échap

    @Test func escapeUndoesOneStepAtATime() {
        var asking = asking(answer: intake)
        let first = asking.escape()
        // La réponse d'abord : la question reste, prête à être reposée.
        #expect(first && asking.isOpen && asking.answer == nil)
        #expect(asking.question == "un café" && asking.canSubmit)
        let second = asking.escape()
        #expect(second && !asking.isOpen && asking.question.isEmpty)
        // Puis le popover, qui s'en charge lui-même.
        let third = asking.escape()
        #expect(!third)
    }

    // MARK: Ajouter

    @Test func onlyADrinkCanBeAdded() {
        for answer in [AssistantAnswer.topics, .cards([.needs]), .sentence("x"), .readOnly, .emergency(.medical, number: "112")] {
            #expect(!asking(answer: answer).canAdd, "\(answer)")
        }
        #expect(!asking().canAdd)
        #expect(asking(answer: intake).canAdd)
    }

    /// Ajoutée, elle referme le champ : un second appel n'a plus rien à ajouter.
    @Test func addingClosesTheFieldAndOffersUndo() {
        var asking = asking(answer: intake)
        let event = IntakeEvent(id: UUID(), date: noon, amountMl: 200)
        asking.added(event, logCount: 4)
        #expect(!asking.isOpen && asking.question.isEmpty)
        #expect(!asking.canAdd)
        #expect(asking.undoable(logCount: 4) == event)
        // Le journal a bougé depuis : « Annuler » ne se propose plus.
        #expect(asking.undoable(logCount: 5) == nil)
        asking.open()
        #expect(asking.undoable(logCount: 4) == nil)
    }

    @Test func aReadOnlyLogReplacesTheCard() {
        var asking = asking(answer: intake)
        let replaced = asking.journalBecameReadOnly()
        #expect(replaced && asking.answer == .readOnly)
        var card = self.asking(answer: .cards([.needs]))
        let untouched = !card.journalBecameReadOnly()
        #expect(untouched && card.answer == .cards([.needs]))
    }

    /// Le journal revient seul : l'avis serait faux, la question se repose, même si le champ a changé depuis.
    @Test func whenTheLogComesBackTheQuestionIsAskedAgain() {
        var asking = asking(answer: .readOnly), asked = ""
        asking.question = "un café et"
        let answered = asking.journalCameBack { asked = $0; return intake }
        #expect(answered && asked == "un café")
        #expect(asking.answer == intake && asking.count == 2)
        let again = asking.journalCameBack { _ in .topics }
        #expect(!again && asking.answer == intake)
    }

    // MARK: L'heure de la question

    /// Minuit passé, « aujourd'hui » a changé : un chiffre se relit, et lui seul.
    @Test func aNewDayReadsTheFigureAgain() {
        var asking = asking("Combien aujourd'hui ?", answer: .sentence("hier")), asked = ""
        let tomorrow = noon.addingTimeInterval(86_400)
        let changed = asking.dayChanged(at: tomorrow) { asked = $0; return .sentence("0 cl") }
        #expect(changed && asked == "Combien aujourd'hui ?" && asking.answer == .sentence("0 cl"))
        #expect(asking.askedAt == tomorrow)
        // Même réponse : rien à montrer ni à annoncer.
        let same = asking.dayChanged(at: tomorrow) { _ in .sentence("0 cl") }
        #expect(!same)
        for answer in [intake, .cards([.needs]), .topics, .emergency(.medical, number: "112")] {
            var other = self.asking(answer: answer)
            let untouched = !other.dayChanged(at: tomorrow) { _ in Issue.record("rien à relire"); return .topics }
            #expect(untouched && other.answer == answer)
        }
    }

    /// L'heure comprise sans qu'on l'ait dite est celle de la question.
    @Test func itRemembersWhenTheQuestionWasAsked() {
        var asking = asking()
        #expect(asking.askedAt == nil)
        asking.submit(at: noon) { _ in intake }
        #expect(asking.askedAt == noon)
        asking.close()
        #expect(asking.askedAt == nil)
    }

    // MARK: Rien n'est gardé

    @Test func closingThePopoverForgetsEverything() {
        var asking = asking(answer: intake)
        asking.close()
        #expect(asking == AssistantAsking())
        asking.added(IntakeEvent(id: UUID(), date: noon, amountMl: 200), logCount: 1)
        asking.close()
        #expect(asking == AssistantAsking())
    }

    /// Rouvrir un champ ouvert ne perd pas ce qui s'y tape.
    @Test func openingTwiceKeepsTheQuestion() {
        var asking = asking("une question")
        asking.open()
        #expect(asking.question == "une question")
    }
}

/// « Ajouter » sur la carte : une seule fois, et jamais par une touche Entrée que personne n'a voulue.
@Suite struct IntakeConfirmationTests {
    @Test func aSecondClickAddsNothing() {
        var confirmation = IntakeConfirmation(shownAt: noon)
        let first = confirmation.claim(at: noon, key: nil), second = confirmation.claim(at: noon.addingTimeInterval(9), key: nil)
        #expect(first && !second)
    }

    @Test func aHeldOrRepeatedReturnAddsNothing() {
        var confirmation = IntakeConfirmation(shownAt: noon)
        let held = confirmation.claim(at: noon.addingTimeInterval(9), key: .held)
        let early = confirmation.claim(at: noon.addingTimeInterval(0.2), key: .pressed)
        #expect(!held && !early)
        // Refusée, elle n'a rien consommé.
        let read = confirmation.claim(at: noon.addingTimeInterval(1), key: .pressed)
        #expect(read)
        let again = confirmation.claim(at: noon.addingTimeInterval(2), key: .pressed)
        #expect(!again)
    }
}
