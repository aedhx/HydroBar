//
//  DashboardPixelTests.swift
//  HydroBarTests
//
//  Le tableau de bord relu à l'image : aucune date de l'axe ne sort de la
//  carte, et un jour sans prise reste une case discrète et neutre.
//

import SwiftUI
import Testing
@testable import HydroBar

private let calendar: Calendar = {
    var calendar = Calendar.current
    calendar.firstWeekday = 2
    return calendar
}()

private func snapshot(_ period: DashboardPeriod, now: Date, skipping skipped: Set<Int> = []) -> DashboardSnapshot {
    let events = (0..<period.dayCount).filter { !skipped.contains($0) }.map { back in
        IntakeEvent(date: calendar.date(byAdding: .day, value: -back, to: now)!, amountMl: 1500 + Double(back % 5) * 200,
                    drinkID: nil, factor: nil)
    }
    return Dashboard.snapshot(log: IntakeLog(events: events), query: DashboardQuery(period: period),
                              now: now, calendar: calendar, defaultGoalMl: 2000)
}

private func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
}

@Suite @MainActor struct DashboardPixelTests {
    /// Des fins de période qui serrent la dernière date : début, milieu et fin de mois.
    private static let days = [day(2026, 12, 23), day(2027, 1, 2), day(2026, 9, 8), day(2026, 10, 31)]

    @Test(arguments: ["en", "de", "es", "fr", "it", "ja", "nl", "pt-BR", "zh-Hans"])
    func noAxisDateLeavesTheChart(language: String) throws {
        // Le popover du Mac, un petit iPhone, un grand.
        for width in [CGFloat(280), 311, 368] {
            for period in DashboardPeriod.allCases {
                for now in Self.days {
                    let chart = DashboardVolumeChart(snapshot: snapshot(period, now: now), unit: .ml, onOpenDay: { _ in })
                        .environment(\.locale, Locale(identifier: language))
                        .frame(width: width)
                        .padding(60)
                    let name = width == 280 && now == Self.days[0] ? "axis-\(language)-\(period.rawValue)" : nil
                    let last = try #require(try ScreenPixels(chart, png: name).lastInkedColumn)
                    #expect(last <= 60 + width, "\(period) au \(now.formatted(.iso8601)), \(width) pt : dépasse de \(last - 60 - width)")
                }
            }
        }
    }

    /// Une case sans prise : visible sur la carte, sans jamais peser plus qu'elle, ni prendre de couleur.
    @Test(arguments: CardStyle.allCases, [true, false])
    func aDayWithoutIntakeIsAQuietNeutralCell(style: CardStyle, dark: Bool) throws {
        let now = day(2026, 12, 23), side: CGFloat = 280
        // Le fond du popover dans les deux apparences.
        let window = dark ? Color(white: 0.17) : Color(white: 0.93)
        func render(_ skipped: Set<Int>, png: String? = nil) throws -> ScreenPixels {
            try ScreenPixels(DashboardCalendarView(snapshot: snapshot(.month, now: now, skipping: skipped), unit: .cl, onOpenDay: { _ in })
                .frame(width: side)
                .modifier(GlassSurface())
                .environment(\.cardStyle, style)
                .padding(20)
                .background(window), dark: dark, png: png)
        }
        // Décembre, semaine du 7 au 13 : 16, 15 et 14 jours avant le 23.
        let image = try render([16, 15, 14], png: "calendar-\(style.rawValue)-\(dark ? "dark" : "light")")
        // Troisième ligne : l'en-tête, puis des cases de 34 pt tous les 41 pt.
        let grid = try #require((0..<60).map { CGFloat($0) }.first { offset in
            ScreenPixels.gap(image.color(20 + 41 * 3 + 17, 20 + offset), image.color(20 + 41 * 3 + 37, 20 + offset)) > 40
        })
        let y = 20 + grid + 41 * 2 + 17
        let empty = image.color(20 + 17, y), card = image.color(20 + 37.5, y)
        #expect(ScreenPixels.gap(empty, image.color(20 + 41 + 17, y)) < 6, "pas la bonne ligne")
        let contrast = abs(empty.x - card.x)
        #expect((12...45).contains(contrast), "\(style) : écart de \(contrast)")
        // Du côté du texte (plus clair dans le noir), jamais un trou noir.
        #expect(dark ? empty.x > card.x : empty.x < card.x)
        #expect(max(empty.x, empty.y, empty.z) - min(empty.x, empty.y, empty.z) < 16)
    }
}
