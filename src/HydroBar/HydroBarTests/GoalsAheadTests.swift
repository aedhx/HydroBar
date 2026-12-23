//
//  GoalsAheadTests.swift
//  HydroBarTests
//
//  L'objectif d'un widget quand l'app n'a pas tourné depuis la veille ou
//  plus : celui du jour affiché, pas celui du dernier instantané.
//

import Testing
import Foundation
@testable import HydroBar

struct GoalsAheadTests {

    private func calendar(_ zone: String = "UTC", _ identifier: Calendar.Identifier = .gregorian) -> Calendar {
        var calendar = Calendar(identifier: identifier)
        calendar.timeZone = TimeZone(identifier: zone)!
        return calendar
    }

    private func at(_ day: Int, _ hour: Int = 0, _ calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!
    }

    /// Écrit le vendredi 18, bonus du jour compris. Samedi off à 1500, dimanche
    /// à 1800, les autres jours à 2000.
    private func friday(_ calendar: Calendar, goalsAhead: [String: Double]?) -> HydrationSnapshot {
        HydrationSnapshot(currentMl: 1200, targetMl: 2400, unit: "cl", lastUpdated: at(18, 22, calendar), weekHistory: [],
                          streak: StreakSnapshot(current: 3, todayRegular: true, paused: false, computedOn: at(18, 22, calendar)),
                          goalsAhead: goalsAhead)
    }

    private let week = ["2026-09-19": 1500.0, "2026-09-20": 1800, "2026-09-21": 2000, "2026-09-22": 2000,
                        "2026-09-23": 2000, "2026-09-24": 2000, "2026-09-25": 2000]

    @Test func eachDayShowsItsOwnGoal() {
        let utc = calendar()
        let snapshot = friday(utc, goalsAhead: week)
        let goals = [18, 19, 20, 21].map { snapshot.asOf(at($0, 23, utc), calendar: utc).targetMl }
        #expect(goals == [2400, 1500, 1800, 2000])
        // Un instantané déjà passé par `asOf` y repasse.
        #expect(snapshot.asOf(at(19, 9, utc), calendar: utc).asOf(at(21, 9, utc), calendar: utc).targetMl == 2000)
    }

    /// Dimanche, seul le widget a servi : le verre compte contre l'objectif du
    /// dimanche, et lundi garde le sien.
    @Test func aGlassOnSundayDoesNotChangeMonday() throws {
        let utc = calendar()
        let sunday = try #require(friday(utc, goalsAhead: week).adding(ml: 1000, drinkID: nil, now: at(20, 11, utc), calendar: utc))
        #expect(sunday.currentMl == 1000)
        #expect(sunday.targetMl == 1800)
        #expect(sunday.weekHistory.last?.targetMl == 1800)
        // Plus de la moitié, mais la série date de vendredi : l'app la calculera.
        #expect(sunday.streak?.todayRegular == false)
        #expect(sunday.asOf(at(21, 9, utc), calendar: utc).targetMl == 2000)
    }

    /// Écrit samedi matin à Paris, lu samedi à Los Angeles, où le dernier
    /// envoi date de vendredi : c'est toujours l'objectif de samedi.
    @Test func flyingWestKeepsTheGoalOfTheDay() {
        let paris = calendar("Europe/Paris"), losAngeles = calendar("America/Los_Angeles")
        let saturday = HydrationSnapshot(currentMl: 300, targetMl: 1500, unit: "cl", lastUpdated: at(19, 8, paris), weekHistory: [],
                                         goalsAhead: week.filter { $0.key > "2026-09-19" })
        #expect(saturday.asOf(at(19, 9, losAngeles), calendar: losAngeles).targetMl == 1500)
        #expect(saturday.asOf(at(20, 9, losAngeles), calendar: losAngeles).targetMl == 1800)
    }

    @Test func withoutGoalsAheadTheLastOneStays() throws {
        let utc = calendar()
        #expect(friday(utc, goalsAhead: nil).asOf(at(21, 9, utc), calendar: utc).targetMl == 2400)
        // Au-delà des jours prévus.
        #expect(friday(utc, goalsAhead: week).asOf(at(28, 9, utc), calendar: utc).targetMl == 2400)
        let old = #"{"currentMl":500,"targetMl":2000,"unit":"ml","lastUpdated":0,"weekHistory":[]}"#
        let decoded = try JSONDecoder().decode(HydrationSnapshot.self, from: Data(old.utf8))
        #expect(decoded.goalsAhead == nil)
        #expect(decoded.asOf(at(21, 9, utc), calendar: utc).targetMl == 2000)
    }

    /// Les widgets ne compilent pas `DayKey` : ils doivent écrire la même clé.
    @Test(arguments: [("UTC", Calendar.Identifier.gregorian), ("Asia/Bangkok", .buddhist), ("Asia/Tokyo", .japanese),
                      ("America/Los_Angeles", .gregorian), ("Pacific/Kiritimati", .gregorian)])
    func theWidgetReadsTheKeysOfTheApp(zone: String, identifier: Calendar.Identifier) {
        let calendar = calendar(zone, identifier)
        let start = Date(timeIntervalSince1970: 1_798_700_000)
        for hour in stride(from: 0, to: 96, by: 5) {
            let date = start.addingTimeInterval(Double(hour) * 3_600)
            let snapshot = HydrationSnapshot(currentMl: 0, targetMl: 2000, unit: "cl", lastUpdated: .distantPast, weekHistory: [],
                                             goalsAhead: [DayKey.string(for: date, calendar: calendar): 1234])
            #expect(snapshot.asOf(date, calendar: calendar).targetMl == 1234)
        }
    }
}

/// Les sept jours suivants, sans le bonus accepté aujourd'hui.
@Test @MainActor func theAppPlansTheNextSevenGoals() throws {
    precondition(TestIsolation.home != nil, "Écrirait dans les vrais réglages")
    let defaults = UserDefaults.standard, saved = defaults.object(forKey: GoalBonusState.key)
    defer { defaults.set(saved, forKey: GoalBonusState.key) }
    let manager = HydrationManager.shared, calendar = Calendar.current, now = Date()
    defaults.set(GoalBonusState(day: DayKey.string(for: now, calendar: calendar), ml: 400).encoded(), forKey: GoalBonusState.key)
    let goals = manager.goalsAhead(from: now)
    #expect(goals.count == 7)
    // Ce que reçoivent la montre et les widgets.
    #expect(manager.shownSnapshot(now: now).goalsAhead == goals)
    #expect(goals[DayKey.string(for: now, calendar: calendar)] == nil)
    for day in 1...7 {
        let date = try #require(calendar.date(byAdding: .day, value: day, to: now))
        #expect(goals[DayKey.string(for: date, calendar: calendar)] == manager.clampedGoal(manager.scheduledGoal(on: date)))
    }
}
