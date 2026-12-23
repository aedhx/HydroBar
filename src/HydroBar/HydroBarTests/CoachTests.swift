//
//  CoachTests.swift
//  HydroBarTests
//
//  Les trois conseils du coach (spec Coach § A2) : le cas qui donne chacun,
//  puis chaque condition cassée une par une, bornes exactes comprises.
//

import Foundation
import Testing
@testable import HydroBar

private func paris(_ identifier: Calendar.Identifier = .gregorian) -> Calendar {
    var calendar = Calendar(identifier: identifier)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}

/// Une situation et les réglages du coach ; chaque test n'en change qu'un point.
private struct Scenario {
    /// Le jour « aujourd'hui » : un mercredi, sans changement d'heure depuis 28 jours.
    var today = DateComponents(year: 2026, month: 12, day: 16)
    var hour = 14, minute = 0, second = 0
    var calendar = paris()
    var startHour = 8, endHour = 22
    var events: [IntakeEvent] = []
    var customDrinks: [DrinkKind] = []
    var presets: [QuickPreset] = [.water(200), .water(500)]
    var currentMl = 800.0, goalMl = 2000.0
    var isEnabled = true, isMedical = false, isReadOnly = false, limitsCoffee = false
    var log = CoachLog()

    /// `back` jours avant aujourd'hui, à l'heure de l'horloge.
    func at(_ back: Int, _ hour: Int, _ minute: Int = 0, _ second: Int = 0) -> Date {
        var parts = today
        parts.day = today.day! - back
        parts.hour = hour
        parts.minute = minute
        parts.second = second
        return paris().date(from: parts)!
    }

    func key(_ back: Int) -> String { IntakeLog.dayKey(for: at(back, 12), calendar: paris()) }

    var now: Date { at(0, hour, minute, second) }

    func at(clock hour: Int, _ minute: Int = 0, _ second: Int = 0) -> Scenario {
        var copy = self
        (copy.hour, copy.minute, copy.second) = (hour, minute, second)
        return copy
    }

    func with(_ change: (inout Scenario) -> Void) -> Scenario {
        var copy = self
        change(&copy)
        return copy
    }

    /// Un verre d'eau par heure active, sauf pendant `quiet`.
    mutating func drinkHourly(_ days: ClosedRange<Int>, quiet: Range<Int> = 0..<0, ml: (Int) -> Double = { _ in 200 }) {
        for back in days {
            for hour in startHour..<endHour where !quiet.contains(hour) {
                events.append(IntakeEvent(date: at(back, hour, 10), amountMl: ml(back)))
            }
        }
    }

    var advice: CoachAdvice? {
        Coach.advice(Coach.Inputs(
            now: now, window: ActiveWindow.resolved(on: now, startHour: startHour, endHour: endHour, calendar: calendar),
            startHour: startHour, endHour: endHour, events: events, customDrinks: customDrinks, presets: presets,
            currentMl: currentMl, goalMl: goalMl, isEnabled: isEnabled, isMedical: isMedical, isReadOnly: isReadOnly,
            limitsCoffee: limitsCoffee, log: log, calendar: calendar))
    }

    // MARK: Les trois cas qui donnent un conseil

    /// Rien entre 14 h et 17 h depuis `days` jours.
    static func dip(_ days: ClosedRange<Int> = 1...28) -> Scenario {
        var scenario = Scenario()
        scenario.drinkHourly(days, quiet: 14..<17)
        return scenario
    }

    /// Plage 8 h – 22 h : limite à 14 h ; un café à 16 h 30 ces trois derniers jours.
    static func coffee(_ days: [Int] = [1, 2, 3], drinkID: String = "coffee", hour: Int = 16, minute: Int = 30) -> Scenario {
        var scenario = Scenario(hour: 13, minute: 30)
        scenario.drinkHourly(1...28)
        for back in days {
            scenario.events.append(IntakeEvent(date: scenario.at(back, hour, minute), amountMl: 100, drinkID: drinkID, factor: 0.8))
        }
        return scenario
    }

    /// Le mercredi, `ml` par heure au lieu de 200.
    static func weakDay(_ ml: Double = 100) -> Scenario {
        var scenario = Scenario(hour: 10)
        scenario.drinkHourly(1...28) { $0.isMultiple(of: 7) ? ml : 200 }
        return scenario
    }
}

private let dip = CoachAdvice(detail: .dip(startHour: 14, endHour: 17), amountMl: 200)
private let coffee = CoachAdvice(detail: .coffee, amountMl: nil)
private let weakDay = CoachAdvice(detail: .weakDay(weekday: 4), amountMl: 200)

private func custom(_ id: String, _ traits: DrinkTraits) -> DrinkKind {
    DrinkKind(id: id, name: "Maison", symbol: "bolt.fill", tint: 0, factor: 1, archived: false,
              modifiedAt: Date(timeIntervalSince1970: 0), traits: traits)
}

// MARK: - Creux

@Suite struct CoachDipTests {
    @Test func aGlassIsOfferedInTheQuietHours() {
        #expect(Scenario.dip().advice == dip)
        #expect(Scenario.dip().advice?.kind == .dip)
    }

    @Test func itRunsFromFifteenMinutesBeforeToThirtyMinutesBeforeTheEnd() {
        let scenario = Scenario.dip()
        #expect(scenario.at(clock: 13, 44, 59).advice == nil)
        #expect(scenario.at(clock: 13, 45).advice == dip)
        #expect(scenario.at(clock: 16, 30).advice == dip)
        #expect(scenario.at(clock: 16, 30, 1).advice == nil)
    }

    @Test func aDrinkLessThanAnHourAgoKeepsItQuiet() {
        func drinking(at hour: Int, _ minute: Int, _ second: Int = 0, aggregate: Bool = false) -> CoachAdvice? {
            Scenario.dip().at(clock: 15).with {
                $0.events.append(IntakeEvent(date: $0.at(0, hour, minute, second), amountMl: 200, isAggregate: aggregate))
            }.advice
        }
        #expect(drinking(at: 14, 0) == dip)
        #expect(drinking(at: 14, 0, 1) == nil)
        // Une prise à venir (horloge en avance) ou un total repris ne comptent pas.
        #expect(drinking(at: 15, 10) == dip)
        #expect(drinking(at: 14, 30, aggregate: true) == dip)
    }

    @Test func aReachedOrMissingGoalKeepsItQuiet() {
        #expect(Scenario.dip().with { $0.currentMl = 1900 }.advice == dip)
        #expect(Scenario.dip().with { $0.currentMl = 2000 }.advice == nil)
        #expect(Scenario.dip().with { $0.goalMl = 0 }.advice == nil)
    }

    @Test func aQuietStretchUnderTwoHoursIsNotADip() {
        var scenario = Scenario()
        scenario.drinkHourly(1...28, quiet: 14..<15)
        #expect(scenario.advice == nil)
        var two = Scenario()
        two.drinkHourly(1...28, quiet: 14..<16)
        #expect(two.advice == CoachAdvice(detail: .dip(startHour: 14, endHour: 16), amountMl: 200))
    }

    /// Le creux va jusqu'à la fin de la plage : proposé, puis coupé à 20 h.
    @Test func aDipOverTheLastTwoHoursStopsBeforeThem() {
        var scenario = Scenario()
        scenario.drinkHourly(1...28, quiet: 18..<22)
        let evening = CoachAdvice(detail: .dip(startHour: 18, endHour: 22), amountMl: 200)
        #expect(scenario.at(clock: 19, 59, 59).advice == evening)
        #expect(scenario.at(clock: 20).advice == nil)
        #expect(scenario.at(clock: 21).advice == nil)
    }

    // MARK: Plus de 6 h de calme : ce n'est pas un creux

    /// Aucun conseil, à toute heure du jour.
    private func isSilentAllDay(_ scenario: Scenario) -> Bool {
        (0..<24).allSatisfy { scenario.at(clock: $0, 5).advice == nil }
    }

    /// Une prise à chacune de ces heures, chacun des 28 jours.
    private func drinking(_ ml: Double, at times: [(Int, Int)]) -> Scenario {
        Scenario().with { scenario in
            for back in 1...28 {
                for (hour, minute) in times {
                    scenario.events.append(IntakeEvent(date: scenario.at(back, hour, minute), amountMl: ml))
                }
            }
        }
    }

    @Test func sixHoursAtMost() {
        // Trois grands verres : 14 h – 20 h, six heures pile.
        let meals = drinking(300, at: [(8, 0), (13, 0), (20, 0)])
        #expect(meals.at(clock: 15).advice == CoachAdvice(detail: .dip(startHour: 14, endHour: 20), amountMl: 300))
        #expect(isSilentAllDay(drinking(300, at: [(8, 0), (13, 0), (21, 0)])))
    }

    @Test func aDayLoggedAtOnceInTheEveningHasNoDip() {
        #expect(isSilentAllDay(drinking(2000, at: [(21, 30)])))
    }

    @Test func aNightWorkerIsNotAskedToDrinkWhileAsleep() {
        #expect(isSilentAllDay(drinking(300, at: [(22, 30), (0, 30), (3, 0), (5, 0), (8, 15)])))
    }

    @Test func aDayWithoutHoursDoesNotTakeTheNightForADip() {
        var scenario = Scenario(startHour: 0, endHour: 24)
        scenario.drinkHourly(1...28, quiet: 0..<7)
        #expect(isSilentAllDay(scenario))
    }
}

// MARK: - Café

@Suite struct CoachCoffeeTests {
    @Test func theLastHourBeforeTheLimitIsOffered() {
        #expect(Scenario.coffee().advice == coffee)
        #expect(Scenario.coffee().advice?.kind == .coffee)
        #expect(Scenario.coffee().at(clock: 12, 59, 59).advice == nil)
        #expect(Scenario.coffee().at(clock: 13).advice == coffee)
        #expect(Scenario.coffee().at(clock: 13, 59, 59).advice == coffee)
        #expect(Scenario.coffee().at(clock: 14).advice == nil)
    }

    @Test func threeDaysAmongTheLastFourteenAreNeeded() {
        #expect(Scenario.coffee([1, 2]).advice == nil)
        #expect(Scenario.coffee([1, 1, 2]).advice == nil)
        #expect(Scenario.coffee([1, 2, 14]).advice == coffee)
        #expect(Scenario.coffee([1, 2, 15]).advice == nil)
        // Aujourd'hui n'est pas un jour complet.
        #expect(Scenario.coffee([0, 1, 2], hour: 14, minute: 1).advice == nil)
    }

    @Test func onlyACoffeeAfterTheLimitCounts() {
        #expect(Scenario.coffee(hour: 14, minute: 1).advice == coffee)
        #expect(Scenario.coffee(hour: 14, minute: 0).advice == nil)
        #expect(Scenario.coffee(hour: 9).advice == nil)
    }

    @Test func teaDoesNotCountButACaffeinatedCustomDrinkDoes() {
        #expect(Scenario.coffee(drinkID: "tea").advice == nil)
        #expect(Scenario.coffee(drinkID: "soda").advice == nil)
        #expect(Scenario.coffee(drinkID: "maté").with { $0.customDrinks = [custom("maté", .caffeinated)] }.advice == coffee)
        #expect(Scenario.coffee(drinkID: "maté").with { $0.customDrinks = [custom("maté", .sugary)] }.advice == nil)
        #expect(Scenario.coffee(drinkID: "maté").advice == nil)
    }

    /// Plage 8 h – 23 h : la limite est à 15 h.
    @Test func theLimitFollowsTheEndOfTheDay() {
        func late(_ hour: Int, _ minute: Int) -> Scenario {
            Scenario.coffee(hour: hour, minute: minute).with { $0.endHour = 23 }
        }
        #expect(late(15, 30).at(clock: 14, 30).advice == coffee)
        #expect(late(15, 30).at(clock: 13, 59, 59).advice == nil)
        #expect(late(15, 30).at(clock: 15).advice == nil)
        #expect(late(14, 30).at(clock: 14, 30).advice == nil)
    }

    /// Les heures actives ne sont pas l'heure du coucher : pas de limite avant midi.
    @Test func aLimitBeforeNoonSaysNothing() {
        #expect(Scenario.coffee().with { $0.endHour = 20 }.at(clock: 11, 30).advice == coffee)
        #expect(Scenario.coffee().with { $0.endHour = 19 }.at(clock: 10, 30).advice == nil)
    }

    @Test func aCoffeeLessThanAnHourAgoKeepsItQuiet() {
        func drinking(_ drinkID: String?, at minute: Int, _ second: Int = 0) -> CoachAdvice? {
            Scenario.coffee().with {
                $0.customDrinks = [custom("maté", .caffeinated)]
                $0.events.append(IntakeEvent(date: $0.at(0, 12, minute, second), amountMl: 100, drinkID: drinkID))
            }.advice
        }
        #expect(drinking("coffee", at: 30) == coffee)
        #expect(drinking("coffee", at: 30, 1) == nil)
        #expect(drinking("maté", at: 45) == nil)
        #expect(drinking("tea", at: 45) == coffee)
        #expect(drinking(nil, at: 45) == coffee)
    }

    /// Un café de plus (80 mg) ne doit pas faire passer le repère de 400 mg.
    @Test func aDayNearTheCaffeineReferenceKeepsItQuiet() {
        func drinking(_ drinks: [(String, Double)], aggregate: Bool = false) -> CoachAdvice? {
            Scenario.coffee().with { scenario in
                for (index, drink) in drinks.enumerated() {
                    scenario.events.append(IntakeEvent(date: scenario.at(0, 8, index), amountMl: drink.1,
                                                       isAggregate: aggregate, drinkID: drink.0))
                }
            }.advice
        }
        let four = Array(repeating: ("coffee", 80.0), count: 4)
        #expect(drinking(four) == coffee)
        // Le thé compte, au milligramme près.
        #expect(drinking(four + [("tea", 10)]) == nil)
        #expect(drinking(four + [("coffee", 30)]) == nil)
        #expect(drinking(four + [("coffee", 30)], aggregate: true) == coffee)
        #expect(drinking([("tea", 1500)]) == nil)
    }

    @Test func aChallengeThatLimitsCoffeeKeepsItQuiet() {
        #expect(Scenario.coffee().with { $0.limitsCoffee = true }.advice == nil)
        #expect(Scenario.dip().with { $0.limitsCoffee = true }.advice == dip)
        #expect(Scenario.weakDay().with { $0.limitsCoffee = true }.advice == weakDay)
    }

    /// « Compris » vaut une semaine ; un creux accepté revient le lendemain.
    @Test func gotItLastsSevenDays() {
        func accepted(_ scenario: Scenario, _ back: Int) -> CoachAdvice? {
            scenario.with { scenario in
                let day = scenario.key(back)
                for kind in CoachAdviceKind.allCases { scenario.log.noteAccepted(kind, day: day) }
            }.advice
        }
        #expect(accepted(.coffee(), 6) == nil)
        #expect(accepted(.coffee(), 7) == coffee)
        #expect(accepted(.dip(), 1) == dip)
        #expect(accepted(.weakDay(), 1) == weakDay)
    }

    /// Il ne parle pas de quantité : un objectif atteint ne le retient pas.
    @Test func aReachedGoalDoesNotMatter() {
        #expect(Scenario.coffee().with { $0.currentMl = 2500 }.advice == coffee)
    }

    /// Plage 8 h – 16 h : la limite tombe à 8 h, l'heure d'avant est hors plage.
    @Test func aShortDayHasNoCoffeeHour() {
        for hour in 0..<24 {
            let scenario = Scenario.coffee().with { $0.endHour = 16 }.at(clock: hour)
            #expect(scenario.advice == nil, "\(hour) h")
        }
    }
}

// MARK: - Jour faible

@Suite struct CoachWeakDayTests {
    @Test func aWeekdayWellUnderTheOthersIsNamed() {
        #expect(Scenario.weakDay().advice == weakDay)
        #expect(Scenario.weakDay().advice?.kind == .weakDay)
    }

    @Test func seventyPercentIsTheBound() {
        #expect(Scenario.weakDay(140).advice == weakDay)
        #expect(Scenario.weakDay(141).advice == nil)
    }

    @Test func itIsAMorningAdvice() {
        #expect(Scenario.weakDay().at(clock: 7, 59, 59).advice == nil)
        #expect(Scenario.weakDay().at(clock: 8).advice == weakDay)
        #expect(Scenario.weakDay().at(clock: 11, 59, 59).advice == weakDay)
        #expect(Scenario.weakDay().at(clock: 12).advice == nil)
    }

    @Test func theFourSameWeekdaysMustHaveDatedDrinks() {
        let missing = Scenario.weakDay().with { scenario in
            let start = scenario.at(21, 0), end = scenario.at(20, 0)
            scenario.events.removeAll { $0.date >= start && $0.date < end }
        }
        #expect(missing.advice == nil)
        // Un total repris de la v1 ne remplace pas la prise qui manque.
        #expect(missing.with { $0.events.append(IntakeEvent(date: $0.at(21, 12), amountMl: 1400, isAggregate: true)) }.advice == nil)
        #expect(missing.with { $0.events.append(IntakeEvent(date: $0.at(21, 12), amountMl: 1400)) }.advice == weakDay)
    }

    @Test func daysWithoutDrinksDoNotLowerTheOthers() {
        // Seuls les 4 mercredis et 6 autres jours sont suivis.
        var scenario = Scenario(hour: 10)
        for back in [1, 2, 3, 4, 5, 6, 7, 14, 21, 28] {
            scenario.drinkHourly(back...back) { $0.isMultiple(of: 7) ? 140 : 200 }
        }
        #expect(scenario.advice == weakDay)
    }

    /// Un verre plus tôt ce matin n'entre pas dans la moyenne du mercredi ;
    /// un verre à l'instant fait taire le conseil.
    @Test func onlyADrinkLessThanAnHourAgoKeepsItQuiet() {
        func drinking(at hour: Int, _ minute: Int, _ second: Int = 0) -> CoachAdvice? {
            Scenario.weakDay().with {
                $0.events.append(IntakeEvent(date: $0.at(0, hour, minute, second), amountMl: 200))
            }.advice
        }
        #expect(drinking(at: 8, 30) == weakDay)
        #expect(drinking(at: 9, 0) == weakDay)
        #expect(drinking(at: 9, 0, 1) == nil)
        #expect(drinking(at: 9, 45) == nil)
    }

    /// Le même volume, mais un soda ne compte que pour 60 %.
    @Test func daysCompareWhatCountsNotTheVolume() {
        let sodas = Scenario.weakDay(200).with { scenario in
            let wednesdays = Set([7, 14, 21, 28].map { scenario.key($0) })
            scenario.events = scenario.events.map { event in
                guard wednesdays.contains(IntakeLog.dayKey(for: event.date, calendar: paris())) else { return event }
                return IntakeEvent(date: event.date, amountMl: event.amountMl, drinkID: "soda", factor: 0.6)
            }
        }
        #expect(Scenario.weakDay(200).advice == nil)
        #expect(sodas.advice == weakDay)
    }

    @Test func aReachedGoalKeepsItQuiet() {
        #expect(Scenario.weakDay().with { $0.currentMl = 2000 }.advice == nil)
    }
}

// MARK: - Règles communes

@Suite struct CoachCommonRulesTests {
    private static let all = [Scenario.dip(), .coffee(), .weakDay()]

    @Test func offMedicalOrReadOnlySaysNothing() {
        for scenario in Self.all {
            #expect(scenario.advice != nil)
            #expect(scenario.with { $0.isEnabled = false }.advice == nil)
            #expect(scenario.with { $0.isMedical = true }.advice == nil)
            #expect(scenario.with { $0.isReadOnly = true }.advice == nil)
            #expect(scenario.with { $0.events = [] }.advice == nil)
        }
    }

    @Test func tenTrackedDaysAreNeeded() {
        #expect(Scenario.dip(1...10).advice == dip)
        #expect(Scenario.dip(1...9).advice == nil)
        // Le 28e jour compte, pas le 29e.
        #expect(Scenario.dip(19...28).advice == dip)
        #expect(Scenario.dip(20...29).advice == nil)
        // Ni aujourd'hui, ni un total repris de la v1.
        #expect(Scenario.dip(1...9).with { $0.events.append(IntakeEvent(date: $0.at(0, 9), amountMl: 200)) }.advice == nil)
        #expect(Scenario.dip(1...9).with {
            $0.events.append(IntakeEvent(date: $0.at(10, 12), amountMl: 1800, isAggregate: true))
        }.advice == nil)
    }

    /// Une plage qui finit à 16 h : tout se tait à 14 h, creux compris.
    @Test func nothingInTheLastTwoActiveHours() {
        var scenario = Scenario(endHour: 16)
        scenario.drinkHourly(1...28, quiet: 12..<15)
        #expect(scenario.at(clock: 13, 59, 59).advice == CoachAdvice(detail: .dip(startHour: 12, endHour: 15), amountMl: 200))
        #expect(scenario.at(clock: 14).advice == nil)
    }

    @Test func aWindowOfTwoHoursOrLessNeverSpeaks() {
        for end in 9...10 {
            var scenario = Scenario(endHour: end)
            scenario.drinkHourly(1...28) { $0.isMultiple(of: 7) ? 50 : 200 }
            #expect(scenario.at(clock: 8).advice == nil)
            #expect(scenario.at(clock: 9).advice == nil)
        }
    }

    /// Plage 8 h – 20 h, 11 h 15 un mercredi : les trois sont vrais.
    @Test func dipThenCoffeeThenWeakDay() {
        var scenario = Scenario(hour: 11, minute: 15, endHour: 20)
        scenario.drinkHourly(1...28, quiet: 10..<13) { $0.isMultiple(of: 7) ? 100 : 200 }
        for back in 1...3 {
            scenario.events.append(IntakeEvent(date: scenario.at(back, 15), amountMl: 100, drinkID: "coffee", factor: 0.8))
        }
        #expect(CoachAdviceKind.allCases == [.dip, .coffee, .weakDay])
        #expect(scenario.advice?.kind == .dip)
        scenario.log.noteAccepted(.dip, day: scenario.key(0))
        #expect(scenario.advice?.kind == .coffee)
        // Refuser l'un fait taire les autres jusqu'au lendemain.
        #expect(scenario.with { $0.log.noteDismissed(.coffee, day: $0.key(0)) }.advice == nil)
        #expect(scenario.with { $0.log.noteDismissed(.dip, day: $0.key(0)) }.advice == nil)
        #expect(scenario.with { $0.log.noteDismissed(.weakDay, day: $0.key(1)) }.advice?.kind == .coffee)
        scenario.log.noteAccepted(.coffee, day: scenario.key(0))
        #expect(scenario.advice?.kind == .weakDay)
        scenario.log.noteAccepted(.weakDay, day: scenario.key(0))
        #expect(scenario.advice == nil)
    }

    @Test func aRefusalLastsSevenDaysAndThreeStopIt() {
        func refused(_ days: Int...) -> CoachAdvice? {
            Scenario.dip().with { scenario in
                for back in days { scenario.log.noteDismissed(.dip, day: scenario.key(back)) }
            }.advice
        }
        #expect(refused(0) == nil)
        #expect(refused(6) == nil)
        #expect(refused(7) == dip)
        #expect(refused(17, 10) == dip)
        #expect(refused(27, 17, 10) == nil)
    }

    // MARK: Calendriers et changements d'heure

    @Test(arguments: [Calendar.Identifier.buddhist, .japanese, .persian])
    func anotherCalendarGivesTheSameAnswers(_ identifier: Calendar.Identifier) {
        let expected = [dip, coffee, weakDay]
        for (scenario, advice) in zip(Self.all, expected) {
            var other = scenario
            other.calendar = paris(identifier)
            #expect(other.advice == advice)
            other.log.noteDismissed(advice.kind, day: scenario.key(6))
            #expect(other.advice == nil)
            other.log = CoachLog()
            other.log.noteDismissed(advice.kind, day: scenario.key(7))
            #expect(other.advice == advice)
        }
    }

    /// Paris, 25 octobre 2026 (25 h), 29 mars 2026 (23 h), et deux jours
    /// après, quand l'historique est de part et d'autre du changement.
    @Test(arguments: [(10, 25), (10, 27), (3, 29), (3, 31)])
    func theClockChangeMovesNothing(_ month: Int, _ day: Int) throws {
        let date = DateComponents(year: 2026, month: month, day: day)
        func moved(_ make: (inout Scenario) -> Void) -> Scenario {
            var scenario = Scenario(today: date)
            make(&scenario)
            return scenario
        }
        let quiet = moved { $0.drinkHourly(1...28, quiet: 14..<17) }
        #expect(quiet.at(clock: 13, 44, 59).advice == nil)
        #expect(quiet.at(clock: 13, 45).advice == dip)
        #expect(quiet.at(clock: 16, 30).advice == dip)
        #expect(quiet.at(clock: 16, 30, 1).advice == nil)

        func coffees(_ minute: Int) -> Scenario {
            moved { scenario in
                scenario.drinkHourly(1...28)
                for back in 1...3 {
                    scenario.events.append(IntakeEvent(date: scenario.at(back, 14, minute), amountMl: 100, drinkID: "coffee"))
                }
            }
        }
        #expect(coffees(1).at(clock: 13).advice == coffee)
        #expect(coffees(1).at(clock: 12, 59, 59).advice == nil)
        #expect(coffees(1).at(clock: 14).advice == nil)
        #expect(coffees(0).at(clock: 13).advice == nil)

        let weak = moved { $0.drinkHourly(1...28) { $0.isMultiple(of: 7) ? 140 : 200 } }
        let weekday = paris().component(.weekday, from: weak.now)
        #expect(weak.at(clock: 8).advice?.detail == .weakDay(weekday: weekday))
        #expect(weak.at(clock: 7, 59, 59).advice == nil)
        #expect(weak.at(clock: 12).advice == nil)
    }
}

// MARK: - Quantité habituelle

@Suite struct CoachAmountTests {
    private let start = Date(timeIntervalSince1970: 1_790_000_000)

    private func glasses(_ amounts: [Double], drinkID: String? = nil, aggregate: Bool = false) -> [IntakeEvent] {
        amounts.enumerated().map { index, ml in
            IntakeEvent(date: start.addingTimeInterval(Double(index) * 3600), amountMl: ml, isAggregate: aggregate, drinkID: drinkID)
        }
    }

    private func amount(_ events: [IntakeEvent], _ presets: [QuickPreset] = [.water(500), .water(150)]) -> Double {
        Coach.usualAmountMl(events: events, presets: presets)
    }

    @Test func theMostFrequentGlassWins() {
        #expect(amount(glasses([250, 250, 200])) == 250)
        #expect(amount(glasses([250, 250, 200], drinkID: "water")) == 250)
        // À égalité, la plus récente, quel que soit l'ordre reçu.
        #expect(amount(glasses([250, 200, 250, 200])) == 200)
        #expect(amount(glasses([250, 200, 250, 200]).reversed()) == 200)
    }

    @Test func onlyWaterFromOneToThreeHundredCounts() {
        #expect(amount(glasses([500, 500, 500, 300])) == 300)
        #expect(amount(glasses([99, 99, 100])) == 100)
        #expect(amount(glasses([301, 301, 99])) == 150)
        #expect(amount(glasses([250, 250], drinkID: "coffee")) == 150)
        #expect(amount(glasses([250, 250], aggregate: true)) == 150)
    }

    /// 8 oz, à une erreur d'arrondi près, est une seule quantité.
    @Test func roundingNoiseDoesNotSplitAnAmount() {
        #expect(amount(glasses([236.588, 236.588_000_1, 200])) == 236.588_000_1)
    }

    @Test func otherwiseTheSmallestWaterPresetWithinBounds() {
        #expect(amount([]) == 150)
        #expect(amount([], [.water(500), .water(750)]) == 300)
        #expect(amount([], [.water(50), .water(200)]) == 100)
        #expect(amount([], [QuickPreset(ml: 120, drinkID: "coffee"), .water(200)]) == 200)
        #expect(amount([], [QuickPreset(ml: 120, drinkID: "coffee")]) == 250)
        #expect(amount([], []) == 250)
        #expect(amount([], [.water(.nan), .water(-5)]) == 250)
    }

    /// Le conseil suit la même règle, sans les prises à venir ni les anciennes.
    @Test func theAdviceUsesTheLast28Days() {
        let scenario = Scenario.dip(1...10).with { scenario in
            scenario.events = scenario.events.map { IntakeEvent(date: $0.date, amountMl: 400) }
            for back in 30...40 { scenario.events.append(IntakeEvent(date: scenario.at(back, 9), amountMl: 120)) }
            for minute in 1...5 { scenario.events.append(IntakeEvent(date: scenario.at(0, 18, minute), amountMl: 130)) }
        }
        #expect(scenario.advice?.amountMl == 200)
        #expect(scenario.with { $0.events.append(IntakeEvent(date: $0.at(28, 9), amountMl: 270)) }.advice?.amountMl == 270)
    }
}
