//
//  WatchGlanceTests.swift
//  HydroBarTests
//
//  Ce que montre la complication de la montre : lire l'état ou dire qu'il n'y
//  en a pas, passer minuit, et les textes.
//

import Testing
import Foundation
@testable import HydroBar

struct WatchGlanceTests {

    private let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private func at(_ day: Int, _ hour: Int = 0) -> Date {
        utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!
    }

    private func snapshot(_ ml: Double = 1450, target: Double = 2000, unit: AppUnit = .cl,
                          streak: StreakSnapshot? = nil, on date: Date) -> HydrationSnapshot {
        HydrationSnapshot(currentMl: ml, targetMl: target, unit: unit.rawValue, lastUpdated: date, weekHistory: [],
                          streak: streak)
    }

    private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let name = "WatchGlanceTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    // MARK: - Lire l'état

    /// Jamais les chiffres d'exemple : rien d'écrit, ou illisible, se dit.
    @Test func nothingWrittenIsNotTheExample() throws {
        try withDefaults { defaults in
            #expect(AppGroupStore.written(in: defaults) == nil)
            defaults.set(Data("{".utf8), forKey: AppGroupStore.Key.snapshot)
            #expect(AppGroupStore.written(in: defaults) == nil)
            defaults.set(try JSONEncoder().encode(snapshot(330, on: at(15, 9))), forKey: AppGroupStore.Key.snapshot)
            #expect(AppGroupStore.written(in: defaults)?.currentMl == 330)
        }
    }

    // MARK: - Minuit

    @Test func theDayStartsOverAtMidnight() {
        let streak = StreakSnapshot(current: 12, todayRegular: true, paused: false, computedOn: at(15, 9))
        let plan = WatchGlance.plan(for: snapshot(streak: streak, on: at(15, 9)), now: at(15, 18), calendar: utc)
        #expect(plan.moments.map(\.date) == [at(15, 18), at(16)])
        #expect(plan.moments.map(\.snapshot?.currentMl) == [1450, 0])
        #expect(plan.moments.map(\.snapshot?.streak?.current) == [12, 12])
        #expect(plan.moments.map(\.snapshot?.streak?.todayRegular) == [true, false])
        #expect(plan.nextReading == at(16))
    }

    /// Un état d'hier lu ce matin : pas son total.
    @Test func yesterdaysTotalIsNeverShown() {
        let plan = WatchGlance.plan(for: snapshot(on: at(14, 22)), now: at(15, 8), calendar: utc)
        #expect(plan.moments.map(\.snapshot?.currentMl) == [0, 0])
    }

    /// Pas d'état, ou montre pas encore déverrouillée, ce que rien ne
    /// distingue : relire bientôt.
    @Test func withoutAStateItLooksAgainSoon() {
        let plan = WatchGlance.plan(for: nil, now: at(15, 8), calendar: utc)
        #expect(plan.moments.map(\.date) == [at(15, 8)])
        #expect(plan.moments[0].snapshot == nil)
        #expect(plan.nextReading > at(15, 8) && plan.nextReading <= at(15, 9))
    }

    // MARK: - Pile intelligente

    @Test func itMattersUntilTheGoalIsReached() {
        func interval(_ ml: Double, on date: Date) -> DateInterval? {
            WatchGlance.relevance(of: snapshot(ml, on: date), now: at(15, 18), calendar: utc)
        }
        #expect(interval(1450, on: at(15, 17)) == DateInterval(start: at(15, 18), end: at(16)))
        #expect(interval(2000, on: at(15, 17)) == nil)
        #expect(interval(2000, on: at(14, 17)) != nil)
        #expect(WatchGlance.relevance(of: nil, now: at(15, 18), calendar: utc) == nil)
    }

    // MARK: - Textes

    @Test func theTotalAndTheGoalShareOneUnit() {
        let french = Locale(identifier: "fr_FR")
        #expect(WatchGlance.total(snapshot(on: at(15)), locale: french) == "145 / 200 cl")
        #expect(WatchGlance.total(snapshot(1500, unit: .liter, on: at(15)), locale: french) == "1,5 / 2 L")
        let ounces = snapshot(AppUnit.oz.toMl(128), target: AppUnit.oz.toMl(80), unit: .oz, on: at(15))
        #expect(WatchGlance.total(ounces, locale: Locale(identifier: "en_US")) == "128 / 80 oz")
    }

    /// VoiceOver lit l'unité en toutes lettres, avec les décimales de l'écran.
    @Test(arguments: [(AppUnit.liter, 1500.0, "fr_FR", "1,5 litre"), (.liter, 2000, "fr_FR", "2 litres"),
                      (.cl, 1450, "fr_FR", "145 centilitres"), (.ml, 1450, "de_DE", "1.450 Milliliter"),
                      (.oz, AppUnit.oz.toMl(8.5), "en_US", "8.5 fluid ounces")])
    func amountsAreSpokenInFull(unit: AppUnit, ml: Double, locale: String, text: String) {
        let spoken = WatchGlance.spoken(ml: ml, unit: unit, locale: Locale(identifier: locale))
        // Espace insécable entre le nombre et l'unité, selon la langue.
        #expect(spoken.replacing("\u{a0}", with: " ") == text)
    }

    /// Une once britannique se dit « once », pas un nombre de millilitres.
    @Test func theImperialOunceKeepsItsNumber() {
        let spoken = WatchGlance.spoken(ml: AppUnit.ozUK.toMl(20), unit: .ozUK, locale: Locale(identifier: "en_GB"))
        #expect(spoken.hasPrefix("20 ") && spoken.contains("ounces"))
    }
}
