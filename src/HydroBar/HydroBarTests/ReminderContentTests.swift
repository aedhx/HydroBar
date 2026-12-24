//
//  ReminderContentTests.swift
//  HydroBarTests
//
//  Texte des rappels, dernier appel et quantité saisie dans la notification.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func at(day: Int = 15, _ hour: Int, _ minute: Int = 0) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour, minute: minute))!
}

private func ml(_ value: Double) -> String { "\(Int(value)) ml" }

private func day(current: Double, target: Double = 2000) -> ReminderContent.Day {
    ReminderContent.Day(currentMl: current, targetMl: target, startHour: 8, endHour: 22)
}

// MARK: - Message

@Test func anOnTrackReminderSaysWhatIsLeft() {
    // 15 h : la moitié de la journée active, 1 200 ml bus sur 2 000.
    let message = ReminderContent.message(at: at(15), now: at(14), day: day(current: 1200),
                                          calendar: utc, format: ml)
    #expect(!message.isBehind)
    #expect(message.body.contains("800 ml"))
    #expect(message.body.contains("1200 ml"))
}

@Test func aBehindReminderSaysWhereYouShouldBe() {
    // 15 h : 1 000 ml attendus, 400 bus.
    let message = ReminderContent.message(at: at(15), now: at(14), day: day(current: 400),
                                          calendar: utc, format: ml)
    #expect(message.isBehind)
    #expect(message.body.contains("1000 ml"))
}

@Test func tomorrowsReminderStaysGeneric() {
    let message = ReminderContent.message(at: at(day: 16, 9), now: at(21), day: day(current: 400),
                                          calendar: utc, format: ml)
    #expect(!message.isBehind)
    #expect(!message.body.contains("ml"))
}

// MARK: - Dernier appel

@Test func theLastCallComesAnHourBeforeTheEnd() {
    #expect(ReminderContent.lastCallDate(now: at(14), day: day(current: 400), calendar: utc) == at(21))
}

@Test func noLastCallOnceTheGoalIsReachedOrTooLate() {
    #expect(ReminderContent.lastCallDate(now: at(14), day: day(current: 2000), calendar: utc) == nil)
    #expect(ReminderContent.lastCallDate(now: at(21, 30), day: day(current: 400), calendar: utc) == nil)
}

@Test func theLastCallSaysWhatIsLeft() {
    #expect(ReminderContent.lastCallBody(day: day(current: 1500), format: ml).contains("500 ml"))
}

// MARK: - Saisie

@Test func aTypedAmountIsReadInTheDisplayedUnit() {
    let french = Locale(identifier: "fr_FR")
    #expect(ReminderContent.amountMl(fromTyped: "33", unit: .cl, locale: french) == 330)
    #expect(ReminderContent.amountMl(fromTyped: " 33 cl ", unit: .cl, locale: french) == 330)
    #expect(ReminderContent.amountMl(fromTyped: "0,5", unit: .liter, locale: french) == 500)
}

@Test func aTypedUnitWinsOverTheDisplayedOne() {
    let french = Locale(identifier: "fr_FR")
    func read(_ text: String, _ unit: AppUnit) -> Double? {
        ReminderContent.amountMl(fromTyped: text, unit: unit, locale: french)
    }
    #expect(read("250 ml", .cl) == 250)
    #expect(read("250ML", .cl) == 250)
    #expect(read("250 m l", .cl) == 250)
    #expect(read("250 ml", .liter) == 250)
    #expect(read("0,5 L", .cl) == 500)
    #expect(read("33", .cl) == 330)
    #expect(read("33 Cl", .ml) == 330)
}

@Test func typedOuncesFollowTheChosenOunce() {
    let english = Locale(identifier: "en_US")
    for text in ["8 oz", "8oz", "8 fl oz", "8 FL OZ", "8floz"] {
        #expect(ReminderContent.amountMl(fromTyped: text, unit: .oz, locale: english) == AppUnit.oz.toMl(8))
        #expect(ReminderContent.amountMl(fromTyped: text, unit: .cl, locale: english) == AppUnit.oz.toMl(8))
        #expect(ReminderContent.amountMl(fromTyped: text, unit: .ozUK, locale: english) == AppUnit.ozUK.toMl(8))
    }
}

@Test func typedDecimalsFollowTheLocale() {
    let french = Locale(identifier: "fr_FR")
    let english = Locale(identifier: "en_US")
    #expect(ReminderContent.amountMl(fromTyped: "1,5 L", unit: .cl, locale: french) == 1500)
    #expect(ReminderContent.amountMl(fromTyped: "1.5 L", unit: .cl, locale: french) == 1500)
    #expect(ReminderContent.amountMl(fromTyped: "1.5 L", unit: .cl, locale: english) == 1500)
    #expect(ReminderContent.amountMl(fromTyped: "1,000 ml", unit: .cl, locale: english) == 1000)
}

@Test(arguments: ["2 verres", "2 glasses", "beaucoup", "999999", "", "   ", "ml", "8 fl", "6 l", "0 ml", "-250 ml", "250 ml 2"])
func anUnreadableUnknownOrAbsurdAmountIsRefused(text: String) {
    for unit in AppUnit.allCases {
        #expect(ReminderContent.amountMl(fromTyped: text, unit: unit, locale: Locale(identifier: "fr_FR")) == nil)
    }
}

// MARK: - Saisie refusée

@Test func aRefusalQuotesTheTextAndGivesAnExample() {
    let body = ReminderContent.refusedAmountBody(typed: " 2 verres\n", example: "25 cl")
    #expect(body.contains("2 verres"))
    #expect(body.contains("25 cl"))
    #expect(!body.contains("\n"))
}

@Test(arguments: ["en_US", "fr_FR", "de_DE", "ja_JP"])
func theExampleGivenInARefusalIsItselfAccepted(identifier: String) {
    let locale = Locale(identifier: identifier)
    for unit in AppUnit.allCases {
        let example = unit.format(ml: 250, locale: locale)
        #expect(ReminderContent.amountMl(fromTyped: example, unit: unit, locale: locale) != nil)
    }
}

@Test func aLongRefusedTextIsShortened() {
    let body = ReminderContent.refusedAmountBody(typed: String(repeating: "a", count: 200), example: "25 cl")
    #expect(body.contains(String(repeating: "a", count: 30) + "…"))
    #expect(!body.contains(String(repeating: "a", count: 31)))
}
