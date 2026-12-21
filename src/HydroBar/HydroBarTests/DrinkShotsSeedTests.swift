//
//  DrinkShotsSeedTests.swift
//  HydroBarTests
//
//  Le journal des captures App Store (`-HBDrinks shots`, DEBUG) : 75 % de
//  l'objectif dans chaque unité, rien après l'heure de la barre d'état, et
//  une heure d'ancrage invalide qui retombe sur « maintenant ».
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func at(_ hour: Int, _ minute: Int = 0) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: hour, minute: minute))!
}

@Test(arguments: [AppUnit.cl, .ml, .oz, .ozUK])
func shotsDayTotalsSeventyFivePercentOfTheGoal(unit: AppUnit) {
    let now = at(14, 5)
    let log = DrinkDemo.shotsLog(now: now, anchor: at(14), calendar: utc, unit: unit)
    let goal = DrinkDemo.shotsGoalMl(unit: unit)
    #expect(abs(log.total(on: now, calendar: utc) - 0.75 * goal) < 0.001)
    #expect(log.goal(on: now, calendar: utc) == goal)
}

@Test func shotsGoalIsRoundInTheUnit() {
    #expect(DrinkDemo.shotsGoalMl(unit: .cl) == 2000)
    #expect(DrinkDemo.shotsGoalMl(unit: .ml) == 2000)
    #expect(abs(DrinkDemo.shotsGoalMl(unit: .oz) / AppUnit.oz.millilitersPerUnit - 64) < 0.000_001)
    #expect(abs(DrinkDemo.shotsGoalMl(unit: .ozUK) / AppUnit.ozUK.millilitersPerUnit - 64) < 0.000_001)
}

@Test(arguments: [(10, 0), (14, 0), (18, 20)])
func shotsHaveNoEventAfterTheAnchor(hour: Int, minute: Int) {
    let anchor = at(hour, minute)
    // Lancée quelques minutes après l'ancre, comme la capture.
    let now = anchor.addingTimeInterval(4 * 60)
    for unit in [AppUnit.cl, .oz] {
        let log = DrinkDemo.shotsLog(now: now, anchor: anchor, calendar: utc, unit: unit)
        let today = log.events.filter { utc.isDate($0.date, inSameDayAs: now) }
        #expect(!today.isEmpty)
        #expect(today.allSatisfy { $0.date <= anchor.addingTimeInterval(-25 * 60 + 1) })
        #expect(today.map(\.date).min()! >= at(7, 30))
    }
}

@Test func shotsNeverPutAnEventInTheFutureBeforeTheWindow() {
    // Hors de la fenêtre (tôt le matin), les prises se tassent mais restent passées.
    let now = at(6, 0)
    let log = DrinkDemo.shotsLog(now: now, anchor: now, calendar: utc, unit: .cl)
    #expect(log.events.allSatisfy { $0.date <= now })
}

@Test func invalidOrMissingAnchorFallsBack() {
    let now = at(14, 5)
    for raw in [nil, "", "abc", "14", "14:xx", "14:30:00", ":"] as [String?] {
        #expect(DrinkDemo.anchor(arguments: raw, now: now, calendar: utc) == nil, "\(raw ?? "nil")")
    }
    #expect(DrinkDemo.anchor(arguments: "09:07", now: now, calendar: utc) == at(9, 7))
    // Comme `applyDrinkDemoIfRequested` : sans ancre valide, « maintenant ».
    let anchor = DrinkDemo.anchor(arguments: "pas une heure", now: now, calendar: utc) ?? now
    let log = DrinkDemo.shotsLog(now: now, anchor: min(anchor, now), calendar: utc, unit: .cl)
    #expect(log.events.allSatisfy { $0.date <= now })
}

@Test func displayedNowFollowsTheShotsAnchorOnly() {
    let now = at(14, 5)
    // Captures : l'allure se calcule à l'heure de la barre d'état.
    #expect(DrinkDemo.displayedNow(mode: "shots", anchorArgument: "11:20", now: now, calendar: utc) == at(11, 20))
    // Jamais après maintenant, comme le journal.
    #expect(DrinkDemo.displayedNow(mode: "shots", anchorArgument: "18:00", now: now, calendar: utc) == now)
    // Sans `shots` ou sans ancre valide : maintenant.
    for (mode, raw) in [("demo", "11:20"), ("year", "11:20"), (nil, "11:20"), ("shots", nil), ("shots", "11h20")] as [(String?, String?)] {
        #expect(DrinkDemo.displayedNow(mode: mode, anchorArgument: raw, now: now, calendar: utc) == now)
    }
}
