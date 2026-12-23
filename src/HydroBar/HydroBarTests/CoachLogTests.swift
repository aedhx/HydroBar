//
//  CoachLogTests.swift
//  HydroBarTests
//
//  Ce que le coach retient (réglage synchronisé `coachLog`) : acceptés,
//  refusés, arrêtés après trois refus de suite.
//

import Foundation
import Testing
@testable import HydroBar

private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private func day(_ day: Int, hour: Int = 12, month: Int = 12) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
}

@Suite struct CoachLogTests {
    private func allows(_ log: CoachLog, _ date: Date, _ kind: CoachAdviceKind = .dip) -> Bool {
        log.allows(kind, on: date, calendar: calendar)
    }

    @Test func anEmptyLogAllowsEverything() {
        for kind in CoachAdviceKind.allCases {
            #expect(allows(CoachLog(), day(16), kind))
            #expect(!CoachLog().isStopped(kind))
        }
    }

    @Test func anAcceptedAdviceIsBackTheNextDay() {
        var log = CoachLog()
        log.noteAccepted(.dip, day: "2026-12-16")
        #expect(!allows(log, day(16, hour: 23)))
        #expect(allows(log, day(17, hour: 0)))
        // Les autres conseils ne bougent pas.
        #expect(allows(log, day(16), .coffee))
    }

    /// « Compris » ne demande rien à noter : le revoir chaque jour lasserait.
    @Test func anAcceptedCoffeeIsBackSevenDaysLater() {
        var log = CoachLog()
        log.noteAccepted(.coffee, day: "2026-12-10")
        log.noteAccepted(.weakDay, day: "2026-12-10")
        #expect(!allows(log, day(10), .coffee))
        #expect(!allows(log, day(16, hour: 23), .coffee))
        #expect(allows(log, day(17, hour: 0), .coffee))
        #expect(allows(log, day(11), .weakDay))
        // Comme un refus : une horloge déréglée ne le fait pas taire des années.
        log.noteAccepted(.coffee, day: "2031-01-01")
        #expect(allows(log, day(16), .coffee))
    }

    @Test func aRefusedAdviceIsBackSevenDaysLater() {
        var log = CoachLog()
        log.noteDismissed(.dip, day: "2026-12-10")
        #expect(!allows(log, day(10)))
        #expect(!allows(log, day(16, hour: 23)))
        #expect(allows(log, day(17, hour: 0)))
        #expect(!log.isStopped(.dip))
    }

    /// Un refus fait taire tout le coach jusqu'au lendemain.
    @Test func aRefusalSilencesTheOthersForTheDay() {
        var log = CoachLog()
        log.noteDismissed(.dip, day: "2026-12-10")
        for kind in CoachAdviceKind.allCases { #expect(!allows(log, day(10, hour: 23), kind)) }
        #expect(allows(log, day(11, hour: 0), .coffee))
        #expect(allows(log, day(11, hour: 0), .weakDay))
        // Même celui d'un conseil que cette version ne connaît pas.
        let newer = CoachLog.decode(#"{"advice":{"later":{"dismissed":"2026-12-10","refusals":1}}}"#)
        #expect(!allows(newer, day(10)))
        #expect(allows(newer, day(11)))
    }

    /// Sept jours de calendrier, même quand l'un d'eux a 23 ou 25 h.
    @Test func sevenDaysAcrossAClockChange() {
        var log = CoachLog()
        log.noteDismissed(.dip, day: "2026-10-22")
        #expect(!allows(log, day(28, hour: 23, month: 10)))
        #expect(allows(log, day(29, hour: 0, month: 10)))
        log = CoachLog()
        log.noteDismissed(.dip, day: "2026-03-26")
        #expect(!allows(log, day(1, hour: 23, month: 4)))
        #expect(allows(log, day(2, hour: 0, month: 4)))
    }

    @Test func threeRefusalsInARowStopIt() {
        var log = CoachLog()
        log.noteDismissed(.dip, day: "2026-11-01")
        log.noteDismissed(.dip, day: "2026-11-08")
        #expect(!log.isStopped(.dip))
        log.noteDismissed(.dip, day: "2026-11-15")
        #expect(log.isStopped(.dip))
        #expect(!log.isStopped(.coffee))
        #expect(!allows(log, day(16)))
    }

    @Test func anAcceptedAdviceResetsTheCount() {
        var log = CoachLog()
        log.noteDismissed(.dip, day: "2026-11-01")
        log.noteDismissed(.dip, day: "2026-11-08")
        log.noteAccepted(.dip, day: "2026-11-15")
        log.noteDismissed(.dip, day: "2026-11-16")
        log.noteDismissed(.dip, day: "2026-11-23")
        #expect(!log.isStopped(.dip))
        log.noteDismissed(.dip, day: "2026-11-30")
        #expect(log.isStopped(.dip))
    }

    /// Le même refus noté deux fois (double geste) n'en fait qu'un.
    @Test func oneDayIsOneRefusal() {
        var log = CoachLog()
        for _ in 1...3 { log.noteDismissed(.dip, day: "2026-12-01") }
        #expect(!log.isStopped(.dip))
    }

    /// Rallumé : le compte repart de zéro, et l'attente de 7 jours est levée.
    @Test func resumingStartsTheCountAgain() {
        var log = CoachLog()
        for back in ["2026-11-01", "2026-11-08", "2026-12-14"] { log.noteDismissed(.dip, day: back) }
        log.resume(.dip)
        #expect(!log.isStopped(.dip))
        #expect(allows(log, day(14)))
        // Refusé à nouveau le jour même : un premier refus, qui compte.
        log.noteDismissed(.dip, day: "2026-12-14")
        #expect(!log.isStopped(.dip))
        #expect(!allows(log, day(14)))
        #expect(!allows(log, day(20)))
        #expect(allows(log, day(21)))
        log.noteDismissed(.dip, day: "2026-12-21")
        #expect(!log.isStopped(.dip))
        log.noteDismissed(.dip, day: "2026-12-28")
        #expect(log.isStopped(.dip))
        var untouched = CoachLog()
        untouched.resume(.coffee)
        #expect(untouched == CoachLog())
    }

    /// Une horloge un moment en avance ne fait pas taire le conseil pour des
    /// années ; un voyage vers l'ouest le garde muet.
    @Test func aRefusalFromTheFutureExpiresToo() {
        var log = CoachLog()
        log.noteDismissed(.dip, day: "2031-01-01")
        #expect(allows(log, day(16)))
        log.noteDismissed(.dip, day: "2026-12-17")
        #expect(!allows(log, day(16)))
    }

    // MARK: Stockage

    @Test func itSurvivesStorageWithSortedKeys() {
        var log = CoachLog()
        log.noteDismissed(.weakDay, day: "2026-12-02")
        log.noteAccepted(.dip, day: "2026-12-01")
        #expect(CoachLog.decode(log.encoded()) == log)
        #expect(log.encoded() == #"{"advice":{"dip":{"accepted":"2026-12-01","refusals":0},"#
            + #""weakDay":{"dismissed":"2026-12-02","refusals":1}}}"#)
        #expect(CoachLog.key == "coachLog")
    }

    @Test(arguments: ["", "x", "[]", "{}", "null", #"{"advice":3}"#, #"{"advice":{"dip":7}}"#])
    func anUnreadableLogIsEmpty(_ raw: String) {
        #expect(CoachLog.decode(raw) == CoachLog())
    }

    /// Une version plus récente : conseil inconnu, champs en plus. Ce que l'on
    /// connaît se lit, et rien du reste n'est perdu en réécrivant.
    @Test func aNewerLogIsReadWithoutLosingTheRest() {
        let raw = #"{"advice":{"dip":{"dismissed":"2026-11-15","note":"x","refusals":3},"#
            + #""later":{"dismissed":"2026-12-15","refusals":7,"weight":[1.5,true,null,"a"]},"new":3,"coffee":"?"},"version":4}"#
        var log = CoachLog.decode(raw)
        #expect(log.isStopped(.dip))
        #expect(allows(log, day(16), .coffee))
        log.noteAccepted(.coffee, day: "2026-12-16")
        #expect(log.encoded() == #"{"advice":{"coffee":{"accepted":"2026-12-16","refusals":0},"#
            + #""dip":{"dismissed":"2026-11-15","note":"x","refusals":3},"#
            + #""later":{"dismissed":"2026-12-15","refusals":7,"weight":[1.5,true,null,"a"]},"new":3},"version":4}"#)
        #expect(CoachLog.decode(log.encoded()) == log)
    }

    /// Un champ illisible ne fait perdre que lui.
    @Test func badValuesAreDropped() {
        let raw = #"{"advice":{"dip":{"accepted":12,"dismissed":"hier","refusals":3},"#
            + #""coffee":{"accepted":"2026-12-16","refusals":-9},"weakDay":{"refusals":9223372036854775807}}}"#
        var log = CoachLog.decode(raw)
        #expect(log.isStopped(.dip))
        log.resume(.dip)
        #expect(allows(log, day(16)))
        #expect(!allows(log, day(16), .coffee))
        for number in 1...3 { log.noteDismissed(.coffee, day: "2026-12-0\(number)") }
        #expect(log.isStopped(.coffee))
        log.noteDismissed(.weakDay, day: "2026-12-16")
        #expect(log.isStopped(.weakDay))
    }
}
