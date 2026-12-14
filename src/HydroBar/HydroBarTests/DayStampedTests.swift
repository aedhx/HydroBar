//
//  DayStampedTests.swift
//  HydroBarTests
//
//  Le cache en mémoire des propositions ne passe pas minuit.
//

import Testing
import Foundation
@testable import HydroBar

private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
}

@Test func dayStampedKeepsItsValueAllDay() {
    let stamped = DayStamped(["run"], at: date(14, 7), calendar: calendar)
    #expect(stamped.value(on: date(14, 7), calendar: calendar) == ["run"])
    #expect(stamped.value(on: date(14, 23, 59), calendar: calendar) == ["run"])
}

@Test func dayStampedDropsItsValueAfterMidnight() {
    let stamped = DayStamped(21.0, at: date(14, 23, 30), calendar: calendar)
    #expect(stamped.value(on: date(15, 0, 1), calendar: calendar) == nil)
    #expect(stamped.value(on: date(13, 12), calendar: calendar) == nil)
}
