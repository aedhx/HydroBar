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
                          goalsAhead: [String: Double]? = nil, streak: StreakSnapshot? = nil, on date: Date) -> HydrationSnapshot {
        HydrationSnapshot(currentMl: ml, targetMl: target, unit: unit.rawValue, lastUpdated: date, weekHistory: [],
                          streak: streak, goalsAhead: goalsAhead)
    }

    private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let name = "WatchGlanceTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    // MARK: - Lire l'état

    /// Jamais les chiffres d'exemple. Le système écrit les réglages dans un
    /// fichier : là sans se lire, la montre n'est pas encore déverrouillée.
    @Test func nothingWrittenIsNotTheExample() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("WatchGlanceTests-\(UUID().uuidString).plist")
        defer { try? FileManager.default.removeItem(at: file) }
        try withDefaults { defaults in
            func reading() -> WatchGlance.Reading { AppGroupStore.reading(in: defaults, file: file) }
            #expect(reading().name == "nothing")
            try Data().write(to: file)
            #expect(reading().name == "unreadable")
            try FileManager.default.removeItem(at: file)
            defaults.set(Data("{".utf8), forKey: AppGroupStore.Key.snapshot)
            #expect(reading().name == "unreadable")
            defaults.set(try JSONEncoder().encode(snapshot(330, on: at(15, 9))), forKey: AppGroupStore.Key.snapshot)
            #expect(reading().snapshot?.currentMl == 330)
        }
    }

    // MARK: - Minuit

    @Test func theDayStartsOverAtMidnight() {
        let streak = StreakSnapshot(current: 12, todayRegular: true, paused: false, computedOn: at(15, 9))
        let today = snapshot(target: 2400, goalsAhead: ["2026-09-16": 2000], streak: streak, on: at(15, 9))
        let plan = WatchGlance.plan(for: .state(today), now: at(15, 18), calendar: utc)
        #expect(plan.moments.map(\.date) == [at(15, 18), at(16)])
        #expect(plan.moments.map(\.snapshot?.currentMl) == [1450, 0])
        #expect(plan.moments.map(\.snapshot?.targetMl) == [2400, 2000])
        #expect(plan.moments.map(\.snapshot?.streak?.current) == [12, 12])
        #expect(plan.moments.map(\.snapshot?.streak?.todayRegular) == [true, false])
        #expect(plan.nextReading == at(16))
    }

    /// Un état d'hier lu ce matin : pas son total.
    @Test func yesterdaysTotalIsNeverShown() {
        let plan = WatchGlance.plan(for: .state(snapshot(on: at(14, 22))), now: at(15, 8), calendar: utc)
        #expect(plan.moments.map(\.snapshot?.currentMl) == [0, 0])
    }

    /// Montre pas encore déverrouillée : bientôt lisible. Rien reçu : l'app
    /// rechargera la complication elle-même, inutile de relire sans fin.
    @Test(arguments: [(WatchGlance.Reading.unreadable, 15.0), (.nothing, 60)])
    func withoutAStateItLooksAgain(reading: WatchGlance.Reading, minutes: Double) {
        let plan = WatchGlance.plan(for: reading, now: at(15, 8), calendar: utc)
        #expect(plan.moments.map(\.date) == [at(15, 8)])
        #expect(plan.moments[0].snapshot == nil)
        #expect(plan.nextReading == at(15, 8).addingTimeInterval(minutes * 60))
    }

    // MARK: - Pile intelligente

    /// Objectif atteint : plus rien aujourd'hui, mais demain compte, l'app ne
    /// tournera peut-être pas d'ici là.
    @Test func itMattersUntilTheGoalIsReachedAndTomorrow() {
        func intervals(_ ml: Double, on date: Date) -> [DateInterval] {
            WatchGlance.relevance(of: snapshot(ml, on: date), now: at(15, 18), calendar: utc)
        }
        let today = DateInterval(start: at(15, 18), end: at(16)), tomorrow = DateInterval(start: at(16), end: at(17))
        #expect(intervals(1450, on: at(15, 17)) == [today, tomorrow])
        #expect(intervals(2000, on: at(15, 17)) == [tomorrow])
        #expect(intervals(2000, on: at(14, 17)) == [today, tomorrow])
        #expect(WatchGlance.relevance(of: nil, now: at(15, 18), calendar: utc) == [])
    }

    // MARK: - Textes

    @Test func theTotalAndTheGoalShareOneUnit() {
        let french = Locale(identifier: "fr_FR")
        #expect(WatchGlance.total(snapshot(on: at(15)), locale: french) == "145 / 200 cl")
        #expect(WatchGlance.total(snapshot(1500, unit: .liter, on: at(15)), locale: french) == "1,5 / 2 L")
        let ounces = snapshot(AppUnit.oz.toMl(128), target: AppUnit.oz.toMl(80), unit: .oz, on: at(15))
        #expect(WatchGlance.total(ounces, locale: Locale(identifier: "en_US")) == "128 / 80 oz")
    }

    /// Un nombre coupé se lirait comme un autre : l'unité s'en va d'abord, puis
    /// le total laisse la place au pourcentage. La montre choisit à la largeur :
    /// vu au simulateur, « 354,5 cl » (8 caractères) ne tient pas dans un coin du haut.
    @Test(arguments: [(1450.0, AppUnit.cl, ["145 cl", "145", "72%"]), (3545, .cl, ["354,5 cl", "354,5", "177%"]),
                      (2450, .ml, ["2 450 ml", "2 450", "122%"]), (1500, .liter, ["1,5 L", "1,5", "75%"])])
    func theCornerOffersShorterAndShorterTexts(ml: Double, unit: AppUnit, texts: [String]) {
        let corner = WatchGlance.corner(snapshot(ml, unit: unit, on: at(15)), locale: Locale(identifier: "fr_FR"))
        #expect(corner.map { $0.replacing(#/[\u{202f}\u{a0}]/#, with: " ") } == texts)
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

private extension WatchGlance.Reading {
    var name: String {
        switch self {
        case .state: return "state"
        case .unreadable: return "unreadable"
        case .nothing: return "nothing"
        }
    }
}
