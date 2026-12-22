//
//  WidgetStreakTests.swift
//  HydroBarTests
//
//  Une touche du widget qui franchit la moitié de l'objectif rend le jour
//  régulier tout de suite, avec le compte que l'app calculera (StreakEngine).
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct WidgetStreakTests {
    private let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private func at(_ day: Int, _ hour: Int) -> Date {
        utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!
    }

    private func key(_ day: Int) -> String { IntakeLog.dayKey(for: at(day, 12), calendar: utc) }

    /// La série de l'app le 15 à midi, pour ces totaux par jour.
    private func status(_ days: [Int: Double], today: Double, leave: ClosedRange<String>? = nil) -> StreakStatus {
        StreakEngine.status(entries: days.map { HistoryEntry(date: at($0.key, 12), amountMl: $0.value, targetMl: 2000) },
                            pauses: [], leave: leave, today: at(15, 12), todayAmountMl: today, todayGoalMl: 2000, calendar: utc)
    }

    /// Ce que l'app écrit pour le widget (`HydrationManager.streakSnapshot`).
    private func written(_ status: StreakStatus, total: Double, on date: Date) -> HydrationSnapshot {
        HydrationSnapshot(currentMl: total, targetMl: 2000, unit: "ml", lastUpdated: date, weekHistory: [],
                          streak: status.current > 0 || status.today == .paused
                            ? StreakSnapshot(current: status.current, todayRegular: status.today == .regular,
                                             paused: status.today == .paused, computedOn: date)
                            : nil)
    }

    /// Un jour manqué (le 13) consomme une grâce : la série reste, le compte aussi.
    @Test(arguments: [[12: 2000, 13: 2000, 14: 2000], [12: 2000, 14: 1000], [11: 2000, 12: 1500], [14: 1000]])
    func crossingHalfOfTheGoalMatchesTheApp(_ days: [Int: Double]) throws {
        let before = written(status(days, today: 800), total: 800, on: at(15, 9))
        #expect(before.streak?.todayRegular == false)
        let below = try #require(before.adding(ml: 100, drinkID: nil, now: at(15, 10), calendar: utc))
        #expect(below.streak == before.streak)
        let after = try #require(below.adding(ml: 100, drinkID: nil, now: at(15, 11), calendar: utc))
        let app = status(days, today: 1000)
        #expect(after.streak?.current == app.current)
        #expect(after.streak?.todayRegular == true)
        // La touche suivante ne compte pas un jour de plus.
        let again = try #require(after.adding(ml: 500, drinkID: nil, now: at(15, 12), calendar: utc))
        #expect(again.streak == after.streak)
    }

    @Test func fiveOunceGlassesAreEnough() throws {
        let snapshot = HydrationSnapshot(currentMl: 0, targetMl: AppUnit.oz.toMl(80), unit: "oz", lastUpdated: at(15, 8), weekHistory: [],
                                         streak: StreakSnapshot(current: 3, todayRegular: false, paused: false, computedOn: at(15, 8)))
        var after = snapshot
        for _ in 0..<5 { after = try #require(after.adding(ml: AppUnit.oz.toMl(8), drinkID: nil, now: at(15, 10), calendar: utc)) }
        #expect(after.streak?.todayRegular == true)
        #expect(after.streak?.current == 4)
    }

    /// Jour off ou pause : la moitié de l'objectif compte quand même un jour
    /// régulier, comme dans l'app. En dessous, la pause reste.
    @Test func aRegularDayCountsDuringAPause() throws {
        let leave = key(15)...key(16)
        let before = written(status([14: 2000], today: 0, leave: leave), total: 0, on: at(15, 9))
        #expect(before.streak?.paused == true)
        let below = try #require(before.adding(ml: 900, drinkID: nil, now: at(15, 10), calendar: utc))
        #expect(below.streak == before.streak)
        let after = try #require(below.adding(ml: 600, drinkID: nil, now: at(15, 11), calendar: utc))
        let app = status([14: 2000], today: 1500, leave: leave)
        #expect(app.today == .regular)
        #expect(after.streak?.current == app.current)
        #expect(after.streak?.todayRegular == true)
        #expect(after.streak?.paused == false)
    }

    /// Une boisson que le widget ne connaît pas avance l'anneau, à 100 %
    /// faute de sa part ; elle ne rend jamais le jour régulier, même quand
    /// une boisson connue suit.
    @Test func anUnknownDrinkNeverMakesTheDayRegular() throws {
        let before = written(status([14: 2000], today: 800), total: 800, on: at(15, 9))
        let unknown = try #require(before.adding(ml: 300, drinkID: "kombucha", now: at(15, 10), calendar: utc))
        #expect(unknown.currentMl == 1100)
        #expect(unknown.streak == before.streak)
        let water = try #require(unknown.adding(ml: 100, drinkID: SnapshotPreset.waterID, now: at(15, 11), calendar: utc))
        #expect(water.currentMl == 1200)
        #expect(water.streak == before.streak)
        // 1 000 ml connus : la moitié est franchie sans l'estimation.
        let enough = try #require(water.adding(ml: 100, drinkID: nil, now: at(15, 12), calendar: utc))
        #expect(enough.streak?.current == 2)
        #expect(enough.streak?.todayRegular == true)
        // Le lendemain, plus rien n'est estimé.
        #expect(unknown.asOf(at(16, 9), calendar: utc).estimatedMl == nil)
    }

    /// Instantané d'hier : l'objectif d'aujourd'hui et la grâce de la veille
    /// n'y sont pas. Rien n'est avancé, même à la deuxième touche du jour.
    @Test func aSnapshotFromAnEarlierDayIsLeftToTheApp() throws {
        let yesterday = HydrationSnapshot(currentMl: 1200, targetMl: 2000, unit: "ml", lastUpdated: at(14, 20), weekHistory: [],
                                          streak: StreakSnapshot(current: 5, todayRegular: true, paused: false, computedOn: at(14, 20)))
        let first = try #require(yesterday.adding(ml: 1500, drinkID: nil, now: at(15, 9), calendar: utc))
        let second = try #require(first.adding(ml: 500, drinkID: nil, now: at(15, 10), calendar: utc))
        for snapshot in [first, second] {
            #expect(snapshot.streak?.current == 5)
            #expect(snapshot.streak?.todayRegular == false)
        }
    }

    /// Masquée ou à zéro : l'instantané ne les distingue pas.
    @Test func aMissingStreakStaysMissing() throws {
        let before = written(status([:], today: 0), total: 0, on: at(15, 9))
        #expect(before.streak == nil)
        #expect(try #require(before.adding(ml: 2000, drinkID: nil, now: at(15, 10), calendar: utc)).streak == nil)
    }

    /// Un instantané écrit avant ce champ reste lisible, et n'avance pas.
    @Test func anOlderStreakStillDecodes() throws {
        let old = try JSONDecoder().decode(StreakSnapshot.self, from: Data(#"{"current":4,"todayRegular":false,"paused":false}"#.utf8))
        #expect(old == StreakSnapshot(current: 4, todayRegular: false, paused: false))
    }
}
