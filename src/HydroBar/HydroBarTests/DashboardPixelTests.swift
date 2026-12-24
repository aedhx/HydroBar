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
                    let image = try ScreenPixels(chart, png: name)
                    let last = try #require(image.lastInkedColumn)
                    #expect(last <= 60 + width, "\(period) au \(now.formatted(.iso8601)), \(width) pt : dépasse de \(last - 60 - width)")
                    // Un axe vide ne dépasserait pas non plus. Les textes gris de la dernière ligne,
                    // à partir de la première barre : ni l'échelle des quantités, ni son filet.
                    let first = try #require(image.inkedColumns(rows: 60 + 129...60 + 131, grey: false).first).lowerBound
                    let labels = image.inkedColumns(rows: 60 + 139...60 + 150, gap: 3.5, grey: true).filter { $0.lowerBound > first - 1 }
                    #expect(labels.count >= 2, "\(period) au \(now.formatted(.iso8601)), \(width) pt : \(labels.count) date")
                }
            }
        }
    }

    /// Sur 7 jours, l'initiale de chaque jour est au milieu de sa barre.
    @Test(arguments: ["en", "fr", "ja"])
    func weekdayLettersAreCentredUnderTheirBars(language: String) throws {
        for width in [CGFloat(280), 311, 368] {
            let chart = DashboardVolumeChart(snapshot: snapshot(.week, now: Self.days[0]), unit: .cl, onOpenDay: { _ in })
                .environment(\.locale, Locale(identifier: language))
                .frame(width: width)
                .padding(20)
            let image = try ScreenPixels(chart, png: width == 311 ? "week-\(language)" : nil)
            // Le graphique fait 150 pt : le bas des barres, puis la ligne des lettres.
            let plot = CGFloat(20 + 32)
            let bars = image.inkedColumns(rows: 142...143).filter { $0.lowerBound > plot - 8 && $0.upperBound - $0.lowerBound > 12 }
            let letters = image.inkedColumns(rows: 157...169, gap: 3).filter { $0.lowerBound > plot - 8 }
            #expect(bars.count == 7 && letters.count == 7, "\(width) : \(bars.count) barres, \(letters.count) lettres")
            for (bar, letter) in zip(bars, letters) {
                let off = (letter.lowerBound + letter.upperBound - bar.lowerBound - bar.upperBound) / 2
                #expect(abs(off) <= 1.5, "\(language), \(width) pt : décalage de \(off)")
            }
        }
    }

    /// Une case sans prise : visible sur la carte, sans jamais peser plus qu'elle, ni prendre de couleur.
    @Test(arguments: CardStyle.available(supportsLiquidGlass: true), [true, false])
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

    /// La même case sur l'iPhone. Sa palette n'est pas compilée dans l'app Mac : on relit ses
    /// couleurs, posées sur les fonds d'écran, du plus clair au plus sombre.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: [0x5A9CEC, 0x3F86A6, 0x22389E, 0x7AB0EC, 0x0A1030])
    func theEmptyCellIsQuietOnTheIPhoneCardsToo(wallpaper: Int) throws {
        let empty = try PhonePalette.color("emptyCell")
        // Vitre (et Liquide, qui y retombe), Plein, Contour.
        for name in ["matDark", "solidNeutral", "outlineVeil"] {
            let card = try PhonePalette.color(name)
            let image = try ScreenPixels(HStack(spacing: 0) {
                Rectangle().fill(card).frame(width: 20, height: 20)
                Rectangle().fill(card).overlay(empty).frame(width: 20, height: 20)
            }.background(Color(.sRGB, red: Double(wallpaper >> 16) / 255, green: Double(wallpaper >> 8 & 255) / 255,
                               blue: Double(wallpaper & 255) / 255)))
            let (bare, cell) = (image.color(10, 10), image.color(30, 10))
            #expect((12...45).contains(ScreenPixels.gap(cell, bare)), "\(name) : \(bare) puis \(cell)")
            // Un voile clair : jamais un trou noir ni une couleur.
            #expect(cell.x > bare.x && cell.y > bare.y && cell.z > bare.z, "\(name) : \(bare) puis \(cell)")
        }
    }
}

/// Les couleurs de l'iPhone, lues dans leurs sources.
private enum PhonePalette {
    static func color(_ name: String) throws -> Color {
        let source = SourceCatalog.source("HydroBarBrand/BrandPalette.swift") + SourceCatalog.source("HydroBariOS/CardSurface.swift")
        let line = try #require(source.components(separatedBy: "\n").first { $0.contains("static let \(name) = ") })
        let code = line.components(separatedBy: "//")[0]
        let opacity = code.firstMatch(of: /opacity\(([0-9.]+)\)/).flatMap { Double($0.1) } ?? 1
        if code.contains("Color.white") { return .white.opacity(opacity) }
        let parts = code.matches(of: /: (0x[0-9A-F]+|[0-9]+)/).compactMap { match -> Double? in
            let text = String(match.1)
            return text.hasPrefix("0x") ? Int(text.dropFirst(2), radix: 16).map(Double.init) : Double(text)
        }
        try #require(parts.count == 3, "\(name) : \(code)")
        return Color(red: parts[0] / 255, green: parts[1] / 255, blue: parts[2] / 255).opacity(opacity)
    }
}
