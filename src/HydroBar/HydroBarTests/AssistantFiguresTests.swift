//
//  AssistantFiguresTests.swift
//  HydroBarTests
//
//  Les chiffres des réponses fixes : exactement ceux du tableau de bord sur
//  7 jours, dans l'unité de la personne ; une période vide n'a pas de moyenne.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct AssistantFiguresTests {
    private static let paris: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        return calendar
    }()

    private static func at(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        paris.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
    }

    /// Mercredi 23 décembre 2026, 17 h 30.
    private static let now = at(12, 23, 17, 30)

    private func figures(_ events: [IntakeEvent], now: Date = Self.now, goalMl: Double = 2000, unit: AppUnit = .ml,
                         locale: String = "fr_FR") -> AssistantFigures {
        AssistantFigures(log: IntakeLog(events: events), now: now, calendar: Self.paris, goalMl: goalMl, streakDays: 4,
                         unit: unit, locale: Locale(identifier: locale))
    }

    private func water(_ day: Int, _ ml: Double, hour: Int = 10) -> IntakeEvent {
        IntakeEvent(date: Self.at(12, day, hour), amountMl: ml)
    }

    @Test func eachFigureCoversItsOwnPeriod() {
        // Le 16 est hors des 7 derniers jours ; les 17, 18, 20 et 21 sont vides.
        let result = figures([water(16, 900), water(19, 700), water(22, 400), water(23, 300), water(23, 200, hour: 15)])
        #expect(result.today == "500 ml")
        #expect(result.goal == AppUnit.ml.format(ml: 2000, locale: Locale(identifier: "fr_FR")))
        #expect(result.remaining == AppUnit.ml.format(ml: 1500, locale: Locale(identifier: "fr_FR")))
        #expect(result.yesterday == "400 ml")
        #expect(result.weekTotal == AppUnit.ml.format(ml: 1600, locale: Locale(identifier: "fr_FR")))
        // Les jours vides comptent, comme au tableau de bord : 1 600 / 7.
        #expect(result.dailyAverage == "229 ml")
        #expect(result.averageDays == 7)
        #expect(result.streakDays == 4)
        #expect(result.caffeineMg == nil)
    }

    @Test(arguments: [[23], [22], [19, 22], [17, 23], [10, 22, 23]])
    func theAverageIsTheDashboardOne(days: [Int]) {
        let events = days.map { water($0, Double($0) * 37) }
        let totals = Dashboard.snapshot(log: IntakeLog(events: events), query: DashboardQuery(period: .week), now: Self.now,
                                        calendar: Self.paris, defaultGoalMl: 2000).totals
        let result = figures(events)
        #expect(result.averageDays == totals.eligibleDays)
        #expect(result.dailyAverage == AppUnit.ml.format(ml: totals.averageDailyMl, locale: Locale(identifier: "fr_FR")))
    }

    /// Un matin sans prise ne compte pas : ni dans la moyenne, ni dans « sur N jours ».
    @Test func anEmptyTodayIsNotCounted() {
        let result = figures([water(21, 600), water(22, 400)])
        #expect(result.today == "0 ml")
        #expect(result.dailyAverage == "500 ml")
        #expect(result.averageDays == 2)
    }

    /// « Rien noté sur cette période », jamais une moyenne de zéro : journal
    /// vide, ou dernière prise trop ancienne.
    @Test func nothingLoggedHasNoAverage() {
        #expect(figures([]).averageDays == 0)
        #expect(figures([water(2, 500)]).averageDays == 0)
    }

    @Test func nothingRemainsOnceTheGoalIsPassed() {
        #expect(figures([water(23, 2400)]).remaining == "0 ml")
    }

    @Test func daysSurviveTheClockChanges() {
        // Heure d'été le 29 mars, heure d'hiver le 25 octobre.
        for (month, day) in [(3, 29), (10, 25)] {
            let events = [IntakeEvent(date: Self.at(month, day, 0, 15), amountMl: 100),
                          IntakeEvent(date: Self.at(month, day, 23, 30), amountMl: 400),
                          IntakeEvent(date: Self.at(month, day + 1, 0, 15), amountMl: 300)]
            let result = figures(events, now: Self.at(month, day + 1, 0, 30))
            #expect(result.today == "300 ml")
            #expect(result.yesterday == "500 ml")
            #expect(result.dailyAverage == "400 ml")
            #expect(result.averageDays == 2)
        }
    }

    @Test func figuresUseThePersonsUnitAndLanguage() {
        let events = [water(23, 1250)]
        #expect(figures(events, unit: .cl).today == "125 cl")
        #expect(figures(events, unit: .liter).remaining == "0,75 L")
        #expect(figures(events, unit: .liter, locale: "en_GB").remaining == "0.75 L")
        #expect(figures([water(23, 295.735295625)], unit: .oz, locale: "en_US").today == "10 oz")
    }

    @Test func caffeineIsTodaysOnly() {
        let coffee = { (day: Int) in IntakeEvent(date: Self.at(12, day, 9), amountMl: 200, drinkID: "coffee") }
        #expect(figures([coffee(22)]).caffeineMg == nil)
        #expect(figures([coffee(22), coffee(23)]).caffeineMg == 90)
    }

    // MARK: « Ajouter »

    private func isNow(_ date: Date, now: Date = Self.now) -> Bool {
        DrinkPhraseParser.Proposal(ml: 200, drinkID: "water", date: date, isEstimated: false).isNow(now, calendar: Self.paris)
    }

    @Test func aProposalReadAMomentAgoIsAddedNow() {
        #expect(isNow(Self.now))
        #expect(isNow(Self.now.addingTimeInterval(-120)))
        // L'horloge a reculé entre-temps.
        #expect(isNow(Self.now.addingTimeInterval(30)))
        // « Il y a 5 minutes » garde son heure.
        #expect(!isNow(Self.now.addingTimeInterval(-300)))
    }

    /// Une heure dite, ou corrigée sur la carte, reste celle de la carte.
    @Test func aTimeThatWasSaidIsNotNow() {
        let said = Self.now.addingTimeInterval(-240)
        let proposal = DrinkPhraseParser.Proposal(ml: 200, drinkID: "water", date: said, isEstimated: false)
        #expect(!proposal.isNow(Self.now, askedAt: Self.now, calendar: Self.paris))
        #expect(proposal.isNow(Self.now, askedAt: said, calendar: Self.paris))
    }

    @Test func aProposalReadBeforeMidnightStaysOnItsDay() {
        #expect(!isNow(Self.at(12, 23, 23, 59), now: Self.at(12, 24, 0, 1)))
    }
}
