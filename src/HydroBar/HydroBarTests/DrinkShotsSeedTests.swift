//
//  DrinkShotsSeedTests.swift
//  HydroBarTests
//
//  Le journal des captures App Store (`-HBDrinks shots`, DEBUG) : 75 % de
//  l'objectif dans chaque unité, rien après l'heure de la barre d'état, et
//  une heure d'ancrage invalide qui retombe sur « maintenant ». Et une seule
//  histoire d'une image à l'autre : série, record, jalons, objectif de l'année.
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

// MARK: - Les chiffres des images concordent

private func shots(_ unit: AppUnit) -> (days: [HistoryEntry], status: StreakStatus) {
    let now = at(14, 5)
    let log = DrinkDemo.shotsLog(now: now, anchor: at(11, 20), calendar: utc, unit: unit)
    let goal = DrinkDemo.shotsGoalMl(unit: unit)
    let days = log.dailyEntries(calendar: utc, defaultGoal: 1)
    let status = StreakEngine.status(entries: days, pauses: [], leave: nil, today: now,
                                     todayAmountMl: log.total(on: now, calendar: utc), todayGoalMl: goal, calendar: utc)
    return (days, status)
}

@Test(arguments: [AppUnit.cl, .ml, .oz])
func theStreakSheetTellsAYearOfData(unit: AppUnit) {
    let (days, status) = shots(unit)
    #expect(status.current == 31)
    // Le mois en cours est entier : la moyenne de sa carte et celle du tableau de bord se
    // rejoignent, quel que soit le jour des captures.
    #expect(days.suffix(31).allSatisfy { $0.amountMl > 0 })
    #expect(status.best == 47)
    #expect(status.graceBank == StreakEngine.maxGrace)
    // Chaque jour noté est régulier : le total de la feuille Série est celui de l'année.
    #expect(status.totalRegularDays == days.count)
    #expect((300..<365).contains(days.count))
    // Un jour à l'objectif est un jour régulier : jamais plus nombreux.
    let goalDays = days.filter { GoalReach.isReached(amountMl: $0.amountMl, goalMl: $0.targetMl) }.count
    #expect((150..<days.count).contains(goalDays))
    #expect(Milestones.reached(best: status.best, hasClosedRing: goalDays > 0) == [.firstRing, .days7, .days30])
}

@Test(arguments: [AppUnit.cl, .oz])
func theLastWeekIsTheOneTheWidgetsDraw(unit: AppUnit) {
    let shares = shots(unit).days.suffix(7).map { $0.amountMl / $0.targetMl }
    #expect(shares.count == 7)
    for (share, expected) in zip(shares, DrinkDemo.shotsWeek + [0.75]) { #expect(abs(share - expected) < 0.000_1) }
    // Le jalon du premier anneau est allumé : la semaine montre des jours à l'objectif.
    #expect(shares.contains { $0 >= 1 })
}

@Test func theGoalNeverChangesDuringTheDemoYear() {
    let goal = DrinkDemo.shotsGoalMl(unit: .oz)
    let year = DrinkDemo.yearLog(now: at(14, 5), calendar: utc, goalMl: goal)
    #expect(year.dailyGoals.count == 365)
    #expect(year.dailyGoals.values.allSatisfy { $0.ml == goal })
    #expect(year.events.allSatisfy { $0.amountMl > 0 && $0.date <= at(14, 5) })
}

@Test func theDashboardShowsNoDrySpell() {
    let log = DrinkDemo.shotsLog(now: at(14, 5), anchor: at(11, 20), calendar: utc, unit: .cl)
    for period in DashboardPeriod.allCases {
        let averages = Dashboard.snapshot(log: log, query: DashboardQuery(period: period), now: at(14, 5),
                                          calendar: utc, defaultGoalMl: 2000).hourly.averages
        // La plage active par défaut : « Votre plus long creux » n'a rien à dire.
        #expect(HydrationStats.quietestStretch(averages: averages, activeStartHour: 8, activeEndHour: 22) == nil,
                "\(period)")
    }
}

// MARK: - src/marketing/demo.json

/// Les chiffres que les images dessinées de la fiche (popover, widgets, tableau de bord du
/// Mac) lisent dans src/marketing/demo.json. Le journal de démonstration fait foi.
private struct MarketingDemo: Codable, Equatable {
    struct Units: Codable, Equatable {
        /// Dans l'unité affichée : ml, ou onces.
        let goal: Double
        let presets: [Double]
        /// « Journal du jour (6) ».
        let logged: Int
    }

    struct Month: Codable, Equatable {
        /// Trente jours jusqu'à aujourd'hui, en part de l'objectif.
        let shares: [Double]
        let average: Double
        let total: Double
        let goalDays: Int
        let eligibleDays: Int
        let deltaPercent: Int
    }

    let percent: Int
    let streak: Int
    let metric: Units
    let oz: Units
    let month: Month

    /// Le journal de cette unité : `units` en dépend, le reste est le même en ml et en onces.
    static func units(_ unit: AppUnit) throws -> (units: Units, percent: Int, streak: Int, month: Month) {
        let now = at(14, 5)
        let log = DrinkDemo.shotsLog(now: now, anchor: at(11, 20), calendar: utc, unit: unit)
        let goal = DrinkDemo.shotsGoalMl(unit: unit)
        func rounded(_ value: Double) -> Double { (value * 10_000).rounded() / 10_000 }
        func shown(_ volume: Double) -> Double { rounded(unit == .oz ? volume / unit.millilitersPerUnit : volume) }
        let board = Dashboard.snapshot(log: log, query: DashboardQuery(period: .month), now: now,
                                       calendar: utc, defaultGoalMl: goal)
        let month = Month(shares: board.allDays.map { rounded($0.hydratedMl / $0.goalMl) },
                          average: rounded(board.totals.averageDailyMl / goal),
                          total: rounded(board.totals.totalMl / goal),
                          goalDays: board.totals.goalDays, eligibleDays: board.totals.eligibleDays,
                          deltaPercent: try #require(board.comparison.averageDailyDeltaPercent))
        let units = Units(goal: shown(goal), presets: DrinkDemo.shotsPresets(unit: unit).map { shown($0.ml) },
                          logged: log.events.filter { utc.isDate($0.date, inSameDayAs: now) }.count)
        return (units, Int((log.total(on: now, calendar: utc) / goal * 100).rounded()), shots(unit).status.current, month)
    }
}

@Test func theMarketingImagesReadTheDemoLog() throws {
    let (metric, percent, streak, month) = try MarketingDemo.units(.cl)
    let ounces = try MarketingDemo.units(.oz)
    #expect(ounces.percent == percent && ounces.streak == streak && ounces.month == month)
    let expected = MarketingDemo(percent: percent, streak: streak, metric: metric, oz: ounces.units, month: month)

    let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appendingPathComponent("marketing/demo.json")
    let written = try? JSONDecoder().decode(MarketingDemo.self, from: Data(contentsOf: file))
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let text = String(data: try encoder.encode(expected), encoding: .utf8) ?? ""
    #expect(written == expected, "src/marketing/demo.json ne suit plus DrinkDemo. Attendu : \(text)")
}

/// Le calendrier dessiné du Mac commence la semaine comme l'app : src/marketing/strings.cjs
/// l'écrit pour chaque langue, le calendrier d'Apple fait foi.
@Test func theMarketingWeekStartsLikeTheApp() throws {
    let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appendingPathComponent("marketing/strings.cjs")
    let source = try String(contentsOf: file, encoding: .utf8)
    let locales = source.matches(of: /intl: '([A-Za-z-]+)', unit: '[a-z]+', firstDay: ([0-9])/)
    #expect(locales.count == 9)
    for locale in locales {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: String(locale.1))
        #expect(Int(locale.2) == calendar.firstWeekday - 1, "\(locale.1)")
    }
}
