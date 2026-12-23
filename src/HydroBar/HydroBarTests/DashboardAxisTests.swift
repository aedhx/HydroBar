//
//  DashboardAxisTests.swift
//  HydroBarTests
//
//  Les dates portées sous le graphique Volume.
//

import Foundation
import Testing
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
    utc.date(from: DateComponents(year: year, month: month, day: day))!
}

@Suite struct DashboardAxisTests {
    @Test func theLastDateOfAMonthKeepsAWeekBeforeIt() {
        let ticks = DashboardAxis.ticks(for: .month, in: day(2026, 11, 24)...day(2026, 12, 24), calendar: utc)
        #expect(ticks == [day(2026, 11, 26), day(2026, 12, 3), day(2026, 12, 10), day(2026, 12, 17)])
    }

    @Test func theLastMonthOfAYearKeepsTwoMonthsBeforeIt() {
        let ticks = DashboardAxis.ticks(for: .year, in: day(2025, 12, 1)...day(2027, 1, 1), calendar: utc)
        #expect(ticks == [1, 3, 5, 7, 9, 11].map { day(2026, $0, 1) })
    }

    @Test func aQuarterNamesTheMonthsThatStartInIt() {
        let ticks = DashboardAxis.ticks(for: .quarter, in: day(2026, 9, 21)...day(2026, 12, 28), calendar: utc)
        #expect(ticks == [10, 11, 12].map { day(2026, $0, 1) })
    }

    @Test func aDateWithoutRoomIsLeftOut() {
        let domain = day(2026, 10, 5)...day(2027, 1, 4)
        let ticks = DashboardAxis.ticks(for: .quarter, in: domain, calendar: utc)
        #expect(ticks.last == day(2027, 1, 1))
        #expect(DashboardAxis.fitting(ticks, in: domain, width: 240) { _ in 25 } == Array(ticks.dropLast()))
        #expect(DashboardAxis.fitting(ticks, in: domain, width: 0) { _ in 25 }.isEmpty)
    }

    /// Très grand Dynamic Type : la dernière ne tient plus, puis une date sur deux.
    @Test func widerDatesAreThinnedOutEvenly() {
        let domain = day(2026, 11, 24)...day(2026, 12, 24)
        let ticks = DashboardAxis.ticks(for: .month, in: domain, calendar: utc)
        #expect(DashboardAxis.fitting(ticks, in: domain, width: 300) { _ in 60 } == ticks)
        #expect(DashboardAxis.fitting(ticks, in: domain, width: 300) { _ in 68 } == [ticks[0], ticks[2]])
    }

    /// Sept jours : l'initiale au milieu de sa place, une sur deux quand elles se touchent.
    @Test func weekdayInitialsUseTheirWholeDay() {
        let domain = day(2026, 12, 17)...day(2026, 12, 24)
        let ticks = DashboardAxis.ticks(for: .week, in: domain, calendar: utc)
        #expect(ticks.count == 7)
        #expect(DashboardAxis.fitting(ticks, in: domain, width: 280, centred: true) { _ in 36 } == ticks)
        #expect(DashboardAxis.fitting(ticks, in: domain, width: 280, centred: true) { _ in 39 }
                == [ticks[0], ticks[2], ticks[4], ticks[6]])
    }
}
