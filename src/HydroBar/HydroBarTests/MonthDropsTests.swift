//
//  MonthDropsTests.swift
//  HydroBarTests
//
//  Le calendrier de gouttes du bilan du mois (spec Cartes en feutrine § 1.4) :
//  28 à 31 jours, semaine du lundi ou du dimanche, six semaines, jours à
//  venir, changement d'heure.
//

import Foundation
import Testing
@testable import HydroBar

private func paris(firstWeekday: Int = 2) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    calendar.firstWeekday = firstWeekday
    return calendar
}

private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0) -> Date {
    paris().date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}

/// Le mois entier est passé : `today` est loin après.
private func month(_ year: Int, _ month: Int, history: [HistoryEntry] = [], firstWeekday: Int = 2) -> MonthDrops {
    MonthDrops.make(month: date(year, month, 1), history: history,
                    today: .init(date: date(year + 1, month, 1), amountMl: 0, targetMl: 2000),
                    calendar: paris(firstWeekday: firstWeekday))
}

@Suite struct MonthDropsTests {
    @Test func everyDayOfTheMonthHasItsDrop() {
        #expect(month(2027, 2).drops.count == 28)
        #expect(month(2028, 2).drops.count == 29)
        #expect(month(2026, 11).drops.count == 30)
        #expect(month(2026, 12).drops.map(\.day) == Array(1...31))
    }

    @Test func daysSitUnderTheirWeekday() {
        // Le 1er décembre 2026 est un mardi.
        let monday = month(2026, 12)
        #expect(monday.drops.first?.column == 1)
        #expect(monday.rowCount == 5)
        let sunday = month(2026, 12, firstWeekday: 1)
        #expect(sunday.drops.first?.column == 2)
        #expect(sunday.drops[4].column == 6)
        #expect(sunday.drops[5].column == 0)
        #expect(sunday.drops[5].row == 1)
    }

    @Test func fourAndSixWeeksFit() {
        // Février 2027 commence un lundi : quatre semaines pile.
        #expect(month(2027, 2).rowCount == 4)
        // Août 2026 commence un samedi : six semaines.
        let six = month(2026, 8)
        #expect(six.rowCount == 6)
        #expect(six.radius < month(2026, 12).radius)
        for drops in [month(2027, 2), month(2026, 12), six] {
            for drop in drops.drops {
                let frame = drops.frame(of: drop)
                #expect(frame.x >= 0 && frame.maxX <= FeltCard.width)
                #expect(frame.y >= 230 && frame.maxY <= 870)
            }
        }
    }

    @Test func comingDaysAreNotDrawnAndTodayIsLive() {
        let history = [HistoryEntry(date: date(2026, 12, 1), amountMl: 2000, targetMl: 2000),
                       HistoryEntry(date: date(2026, 12, 3), amountMl: 500, targetMl: 2000),
                       HistoryEntry(date: date(2026, 12, 4), amountMl: 100, targetMl: 2000),
                       HistoryEntry(date: date(2026, 11, 2), amountMl: 2000, targetMl: 2000)]
        let drops = MonthDrops.make(month: date(2026, 12, 1), history: history,
                                    today: .init(date: date(2026, 12, 4, 15), amountMl: 1500, targetMl: 2000),
                                    calendar: paris())
        #expect(drops.drops.map(\.level) == [.reached, .empty, .partial(0.25), .partial(0.75)])
        // Les semaines sont celles du mois entier : le calendrier ne saute pas.
        #expect(drops.rowCount == 5)
    }

    @Test func aGoalOfZeroGivesAnEmptyDrop() {
        let drops = month(2026, 12, history: [HistoryEntry(date: date(2026, 12, 1), amountMl: 500, targetMl: 0)])
        #expect(drops.drops.first?.level == .empty)
    }

    /// « Atteint » comme partout dans l'app : l'arrondi en virgule flottante
    /// passe, un vrai millilitre de moins non.
    @Test func reachedIsJudgedLikeEverywhere() {
        let history = [HistoryEntry(date: date(2026, 12, 1), amountMl: 1999.9999999999998, targetMl: 2000),
                       HistoryEntry(date: date(2026, 12, 2), amountMl: 1999, targetMl: 2000)]
        let drops = month(2026, 12, history: history)
        #expect(drops.drops.prefix(2).map(\.level) == [.reached, .partial(0.9995)])
    }

    @Test func anEntryInTheAfternoonCountsForItsDay() {
        let history = [HistoryEntry(date: date(2026, 12, 3, 15), amountMl: 500, targetMl: 2000)]
        let drops = month(2026, 12, history: history)
        #expect(drops.drops.prefix(4).map(\.level) == [.empty, .empty, .partial(0.25), .empty])
    }

    @Test func anyDateOfTheMonthGivesTheWholeMonth() {
        let history = [HistoryEntry(date: date(2026, 12, 1), amountMl: 2000, targetMl: 2000)]
        let today = HydrationStats.Today(date: date(2027, 1, 5), amountMl: 0, targetMl: 2000)
        let fromTheMiddle = MonthDrops.make(month: date(2026, 12, 17, 15), history: history, today: today, calendar: paris())
        #expect(fromTheMiddle == month(2026, 12, history: history))
        #expect(fromTheMiddle.drops.first?.level == .reached)
    }

    /// Mars et octobre 2026 changent d'heure : 31 jours, chacun à sa place.
    @Test(arguments: [3, 10])
    func aClockChangeKeepsEveryDay(number: Int) {
        let history = (1...31).map { HistoryEntry(date: date(2026, number, $0), amountMl: Double($0) * 10, targetMl: 1000) }
        let drops = month(2026, number, history: history)
        #expect(drops.drops.map(\.level) == (1...31).map { .partial(Double($0) * 10 / 1000) })
    }

    @Test func theMascotLeavesItsPlaceToTheDays() {
        // Décembre 2026 finit un jeudi : la place est libre.
        #expect(month(2026, 12).mascotFrame != nil)
        // Octobre 2026 finit un samedi, sous la goutte.
        #expect(month(2026, 10).mascotFrame == nil)
        // Six semaines : la dernière n'a qu'un ou deux jours.
        #expect(month(2026, 8).mascotFrame != nil)
        for number in 1...12 {
            let drops = month(2026, number)
            guard let mascot = drops.mascotFrame else { continue }
            #expect(drops.drops.allSatisfy { !drops.frame(of: $0).intersects(mascot) })
        }
    }
}
