//
//  ShareCardTests.swift
//  HydroBarTests
//
//  Les cartes de partage en image (spec Cartes en feutrine § 1.5 et 5) :
//  1 080 × 1 350 et opaques. Avec `TEST_RUNNER_HB_CARDS_DIR=<dossier>`,
//  chaque carte s'écrit aussi en PNG pour la relecture à l'œil.
//

import AppKit
import Foundation
import SwiftUI
import Testing
@testable import HydroBar

enum CardPNG {
    static func write(_ image: CGImage, _ name: String) throws {
        guard let folder = ProcessInfo.processInfo.environment["HB_CARDS_DIR"] else { return }
        let url = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let data = try #require(NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]))
        try data.write(to: url.appendingPathComponent("\(name).png"))
    }
}

@Suite @MainActor struct ShareCardTests {
    private static let week = [0.72, 1, 0.61, 0.88, 1, 0.55, 0.93]

    private static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = 2
        return calendar
    }()

    /// Un mois entier : un jour vide, des jours à l'objectif, des jours en partie.
    static func recap(month: Int, name: String) -> MonthlyRecap {
        let first = utc.date(from: DateComponents(year: 2026, month: month, day: 1))!
        let history = (0..<31).map { offset in
            HistoryEntry(date: utc.date(byAdding: .day, value: offset, to: first)!,
                         amountMl: offset == 9 ? 0 : Double(700 + (offset * 370) % 1500), targetMl: 2000)
        }
        let later = HydrationStats.Today(date: utc.date(byAdding: .month, value: 2, to: first)!, amountMl: 0, targetMl: 2000)
        return MonthlyRecap(monthName: name,
                            drops: .make(month: first, history: history, today: later, calendar: utc),
                            average: "1,9 L", averageCaption: "par jour en moyenne",
                            goalLine: "Objectif atteint 11 jours sur 31",
                            drinksLines: ["Eau 80\u{202F}% · Café 15\u{202F}% · Thé 5\u{202F}%"],
                            streakLine: "Série en cours\u{202F}: 14 jours.")
    }

    private func check(_ card: some View, _ name: String) throws {
        let image = try #require(FeltCardRenderer.image(card))
        #expect(image.width == 1080)
        #expect(image.height == 1350)
        #expect([.none, .noneSkipFirst, .noneSkipLast].contains(image.alphaInfo), "\(name) : canal alpha")
        try CardPNG.write(image, name)
    }

    @Test(arguments: Milestone.allCases)
    func milestoneCardsAreOpaqueAndFullSize(milestone: Milestone) throws {
        try check(MilestoneCard(milestone: milestone, shares: Self.week), "milestone-\(milestone.rawValue)")
    }

    @Test func emptyAndFullWeeksRender() throws {
        try check(MilestoneCard(milestone: .days365, shares: []), "milestone-empty-week")
        try check(MilestoneCard(milestone: .days7, shares: Array(repeating: 1, count: 7)), "milestone-full-week")
    }

    @Test func recapCardsAreOpaqueAndFullSize() throws {
        try check(MonthlyRecapCard(recap: Self.recap(month: 12, name: "Décembre")), "month-5-weeks")
        try check(MonthlyRecapCard(recap: Self.recap(month: 8, name: "Août")), "month-6-weeks")
        try check(MonthlyRecapCard(recap: Self.recap(month: 10, name: "Octobre")), "month-no-mascot")
    }

    @Test func theMonthNameTakesACapitalAndNoYear() {
        let december = Self.utc.date(from: DateComponents(year: 2026, month: 12, day: 1))!
        #expect(MonthlyRecap.monthName(december, locale: Locale(identifier: "fr_FR"), calendar: Self.utc) == "Décembre")
        #expect(MonthlyRecap.monthName(december, locale: Locale(identifier: "de_DE"), calendar: Self.utc) == "Dezember")
        #expect(MonthlyRecap.monthName(december, locale: Locale(identifier: "ja_JP"), calendar: Self.utc) == "12月")
    }

    /// Le bilan est borné par le calendrier de l'appareil : sur un iPhone en
    /// calendrier hébraïque, du 1er au 30 kislev. Le nom suit les mêmes bornes ;
    /// « Novembre » serait faux pour des gouttes qui vont du 11 novembre au 10 décembre.
    @Test(arguments: [(Calendar.Identifier.gregorian, "December"), (.hebrew, "Kislev"), (.persian, "Azar")])
    func theMonthNameFollowsTheCalendarOfTheRecap(identifier: Calendar.Identifier, name: String) throws {
        var calendar = Calendar(identifier: identifier)
        calendar.timeZone = Self.utc.timeZone
        // 1er décembre 2026, midi UTC.
        let today = HydrationStats.Today(date: Date(timeIntervalSince1970: 1_796_126_400), amountMl: 500, targetMl: 2000)
        let summary = try #require(HydrationStats.monthlySummaries(history: [], today: today, months: 1, calendar: calendar).first)
        let drops = MonthDrops.make(month: summary.month, history: [], today: today, calendar: calendar)
        let lastDrop = try #require(DayMath.day(drops.drops.count - 1, after: summary.month, calendar: calendar))
        #expect(calendar.isDate(lastDrop, inSameDayAs: today.date))
        for day in [summary.month, lastDrop] {
            #expect(MonthlyRecap.monthName(day, locale: Locale(identifier: "en_US"), calendar: calendar) == name)
        }
    }

    @Test func theRecapIsReadInOneGo() {
        #expect(Self.recap(month: 12, name: "Décembre").spoken
                == "Décembre, 1,9 L par jour en moyenne, Objectif atteint 11 jours sur 31")
    }

    /// « Objectif atteint 0 jour sur 14 » n'a rien à faire sur une carte à
    /// partager : la ligne disparaît, à l'image comme à l'oreille.
    @Test func aMonthWithoutAReachedGoalSaysNothingAboutIt() throws {
        #expect(MonthlyRecap.goalLine(goalDays: 0, trackedDays: 14) == nil)
        #expect(MonthlyRecap.goalLine(goalDays: 1, trackedDays: 14)?.contains("14") == true)
        var recap = Self.recap(month: 12, name: "Décembre")
        recap.goalLine = nil
        #expect(recap.spoken == "Décembre, 1,9 L par jour en moyenne")
        try check(MonthlyRecapCard(recap: recap), "month-no-goal-line")
        recap.drinksLines = []
        recap.streakLine = nil
        try check(MonthlyRecapCard(recap: recap), "month-average-only")
    }

    /// Chaque ligne perd la dernière boisson nommée de la précédente, versée
    /// dans « Autres » : la somme reste 100, et la première boisson reste nommée.
    @Test func shorterDrinkLinesPourTheLastDrinkIntoOthers() {
        func lines(_ parts: [(String?, Int)]) -> [String] {
            MonthlyRecap.drinksLines(parts.map { .init(drinkID: $0.0, percent: $0.1) }) { $0 ?? "Autres" }
        }
        func line(_ parts: [(String, Int)]) -> String {
            parts.map { $0.0 + " " + DrinkBreakdown.percentText($0.1) }.joined(separator: " · ")
        }
        #expect(lines([("A", 50), ("B", 30), ("C", 15), (nil, 5)]) == [
            line([("A", 50), ("B", 30), ("C", 15), ("Autres", 5)]),
            line([("A", 50), ("B", 30), ("Autres", 20)]),
            line([("A", 50), ("Autres", 50)]),
        ])
        #expect(lines([("A", 60), ("B", 40)]) == [line([("A", 60), ("B", 40)]), line([("A", 60), ("Autres", 40)])])
        #expect(lines([("A", 100)]) == [line([("A", 100)])])
        #expect(lines([]).isEmpty)
    }

    @Test(.enabled(if: SourceCatalog.isReadable))
    func theWordsOfTheCardsAreTranslated() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        for key in ["regular days", "a day on average", "Opens the card"] {
            for language in SourceCatalog.languages {
                #expect(SourceCatalog.value(strings, key: key, language: language)?.isEmpty == false, "\(key) [\(language)]")
            }
        }
    }
}
