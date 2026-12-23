//
//  HabitCueEditingTests.swift
//  HydroBarTests
//
//  La saisie du déclic dans le popover Mac : gardée une demi-heure popover
//  fermé, la même règle depuis Aujourd'hui et depuis les statistiques.
//

import Foundation
import Testing
@testable import HydroBar

private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()
private func at(_ hour: Int, _ minute: Int = 0, day: Int = 12) -> Date {
    calendar.date(from: DateComponents(year: 2030, month: 6, day: day, hour: hour, minute: minute))!
}

@Suite struct HabitCueEditingTests {
    private func draft(_ text: String = "") -> HabitCueDraft {
        var draft = HabitCueDraft(original: nil, startHour: 8, endHour: 22, calendar: calendar)
        draft.choose(.custom)
        draft.text = text
        return draft
    }

    private func editing(in place: HabitCueEditing.Place = .today, fromOffer: Bool = false) -> HabitCueEditing {
        var editing = HabitCueEditing()
        editing.open(draft(), in: place, fromOffer: fromOffer)
        return editing
    }

    @Test(arguments: [HabitCueEditing.Place.today, .statistics])
    func closingThePopoverKeepsWhatWasTyped(place: HabitCueEditing.Place) throws {
        var editing = editing(in: place)
        var typed = try #require(editing.draft)
        typed.text = "je nourris le chat"
        editing.update(typed)
        editing.popoverClosed(at: at(14))
        #expect(editing.isOpen(in: place))
        let cleared = editing.popoverOpened(at: at(14, 30), isAllowed: true, calendar: calendar)
        #expect(!cleared)
        #expect(editing.draft?.text == "je nourris le chat")
        #expect(editing.isOpen(in: place))
        #expect(!editing.isOpen(in: place == .today ? .statistics : .today))
    }

    @Test(arguments: [HabitCueEditing.Place.today, .statistics])
    func afterHalfAnHourThePopoverOpensOnToday(place: HabitCueEditing.Place) {
        var editing = editing(in: place)
        editing.popoverClosed(at: at(14))
        let cleared = editing.popoverOpened(at: at(14, 30).addingTimeInterval(1), isAllowed: true, calendar: calendar)
        #expect(cleared)
        #expect(editing == HabitCueEditing())
    }

    @Test func aNewDayClearsTheDraft() {
        var editing = editing()
        editing.popoverClosed(at: at(23, 50))
        let cleared = editing.popoverOpened(at: at(0, 5, day: 13), isAllowed: true, calendar: calendar)
        #expect(cleared)
        #expect(editing.draft == nil)
    }

    /// Chaque fermeture fait repartir la demi-heure ; popover ouvert, rien ne s'efface.
    @Test func theHalfHourStartsWhenThePopoverCloses() {
        var editing = editing()
        editing.popoverClosed(at: at(14))
        let atOnce = editing.popoverOpened(at: at(14, 20), isAllowed: true, calendar: calendar)
        #expect(!atOnce)
        editing.popoverClosed(at: at(15))
        let later = editing.popoverOpened(at: at(15, 20), isAllowed: true, calendar: calendar)
        #expect(!later)
        // Sans fermeture notée entre-temps, une ouverture n'efface rien.
        let muchLater = editing.popoverOpened(at: at(18), isAllowed: true, calendar: calendar)
        #expect(!muchLater)
        #expect(editing.draft != nil)
    }

    /// Une horloge reculée ne garde pas une saisie sans fin.
    @Test func aClockSetBackClearsTheDraft() {
        var editing = editing()
        editing.popoverClosed(at: at(14))
        let cleared = editing.popoverOpened(at: at(13), isAllowed: true, calendar: calendar)
        #expect(cleared)
    }

    /// Un suivi médical choisi entre-temps : plus d'invitation à boire.
    @Test func aDraftThatIsNoLongerAllowedLeaves() {
        var editing = editing()
        editing.popoverClosed(at: at(14))
        let cleared = editing.popoverOpened(at: at(14, 1), isAllowed: false, calendar: calendar)
        #expect(cleared)
        #expect(editing.draft == nil)
    }

    @Test func withoutADraftOpeningChangesNothing() {
        var editing = HabitCueEditing()
        editing.popoverClosed(at: at(9))
        let cleared = editing.popoverOpened(at: at(18), isAllowed: false, calendar: calendar)
        #expect(!cleared)
    }

    @Test func finishingClearsEverything() {
        var editing = editing(fromOffer: true)
        #expect(editing.isFromOffer)
        editing.finish()
        #expect(editing == HabitCueEditing())
    }

    /// « Modifier » dans les statistiques, avec une saisie en cours sur Aujourd'hui : c'est elle qui continue.
    @Test func openingElsewhereContinuesTheSameDraft() {
        var editing = editing(fromOffer: true)
        let first = editing.draft?.id
        #expect(first != nil)
        editing.open(draft("autre"), in: .statistics)
        #expect(editing.draft?.id == first)
        #expect(editing.isOpen(in: .statistics) && !editing.isOpen(in: .today))
        #expect(editing.isFromOffer)
    }

    /// Un champ qui se vide en disparaissant ne rouvre pas l'éditeur.
    @Test func aLateChangeDoesNotReopenTheEditor() throws {
        var editing = editing()
        let late = try #require(editing.draft)
        editing.finish()
        editing.update(late)
        #expect(editing.draft == nil)
        editing.open(draft("nouveau"), in: .today)
        editing.update(late)
        #expect(editing.draft?.text == "nouveau")
    }
}
