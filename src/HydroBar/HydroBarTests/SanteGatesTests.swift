//
//  SanteGatesTests.swift
//  HydroBarTests
//
//  Garde médicale, cache météo, plage active à l'heure murale, drapeaux de
//  service et clés locales (spec Santé § 4.2, 4.4, 7).
//

import Testing
import Foundation
@testable import HydroBar

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private func at(_ hour: Int, _ minute: Int = 0, day: Int = 14, month: Int = 12) -> Date {
    paris.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
}

private func freshDefaults() -> UserDefaults {
    let name = "HydroBarTests.sante.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

@Test func usageReasonReadsTheRawKeyDefensively() {
    let defaults = freshDefaults()
    #expect(!UsageReasonGate.isMedical(defaults: defaults))
    defaults.set("sport", forKey: UsageReasonGate.key)
    #expect(!UsageReasonGate.isMedical(defaults: defaults))
    defaults.set(3, forKey: UsageReasonGate.key)
    #expect(!UsageReasonGate.isMedical(defaults: defaults))
    defaults.set("medical", forKey: UsageReasonGate.key)
    #expect(UsageReasonGate.isMedical(defaults: defaults))
}

@Test func heatCacheFetchesOnceADayAfterTheStart() throws {
    let window = try #require(ActiveWindow(on: at(12), startHour: 8, endHour: 22, calendar: paris))
    #expect(!HeatCache.needsFetch(nil, now: at(7), window: window, calendar: paris))
    #expect(HeatCache.needsFetch(nil, now: at(8, 5), window: window, calendar: paris))
    // Un échec du jour est gardé : pas de nouvelle requête, pas de bonus Chaleur.
    let failedToday = HeatCache(day: "2026-12-14", celsius: nil).encoded()
    #expect(!HeatCache.needsFetch(failedToday, now: at(15), window: window, calendar: paris))
    #expect(HeatCache.today(failedToday, now: at(15), calendar: paris) != nil)
    let yesterday = HeatCache(day: "2026-12-13", celsius: 30).encoded()
    #expect(HeatCache.needsFetch(yesterday, now: at(9), window: window, calendar: paris))
    #expect(HeatCache.today(HeatCache(day: "2026-12-14", celsius: 30.5).encoded(), now: at(9), calendar: paris)?.celsius == 30.5)
}

@Test func activeWindowKeepsWallClockHoursAcrossDST() throws {
    // 29 mars 2026 : passage à l'heure d'été à Paris (2 h → 3 h).
    let day = at(12, day: 29, month: 3)
    let window = try #require(ActiveWindow(on: day, startHour: 8, endHour: 22, calendar: paris))
    #expect(paris.component(.hour, from: window.start) == 8)
    #expect(paris.component(.hour, from: window.end) == 22)
    let toMidnight = try #require(ActiveWindow(on: day, startHour: 8, endHour: 24, calendar: paris))
    #expect(toMidnight.end == paris.date(from: DateComponents(year: 2026, month: 3, day: 30)))
}

@Test func activeWindowFallsBackToTheDefaultHours() {
    #expect(ActiveWindow(on: at(12), startHour: 22, endHour: 8, calendar: paris) == nil)
    #expect(ActiveWindow(on: at(12), startHour: 8, endHour: 25, calendar: paris) == nil)
    let fallback = ActiveWindow.resolved(on: at(12), startHour: 22, endHour: 8, calendar: paris)
    #expect(fallback.start == at(8))
    #expect(fallback.end == at(22))
}

@Test func serviceGateNeedsTheFlagAndNoTests() {
    #expect(ServiceGate.isEnabled(flag: "YES", environment: [:]))
    #expect(!ServiceGate.isEnabled(flag: "NO", environment: [:]))
    #expect(!ServiceGate.isEnabled(flag: nil, environment: [:]))
    #expect(!ServiceGate.isEnabled(flag: "YES", environment: ["XCTestConfigurationFilePath": "/tmp/x"]))
}

@Test func deviceOnlyKeysAreNeverSynced() {
    #expect(SyncedSettings.keys.isDisjoint(with: DeviceOnlyKeys.all))
    #expect(DeviceOnlyKeys.all.contains(DeviceOnlyKeys.remindersOnThisDevice))
    #expect(DeviceOnlyKeys.all.count == 12)
}
