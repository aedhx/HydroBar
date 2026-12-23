//
//  DashboardCalendarLayoutTests.swift
//  HydroBarTests
//
//  Mise en page du calendrier (spec § 4.4) : remplissage des cases,
//  semaines selon le premier jour de la semaine, noms des mois, taille.
//

import Testing
import AppKit
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func date(_ month: Int, _ dayOfMonth: Int) -> Date {
    utc.date(from: DateComponents(year: 2026, month: month, day: dayOfMonth))!
}

private func cell(_ ml: Double, goal: Double = 2000, included: Bool = true, on day: Date = date(9, 1)) -> DashboardDay {
    DashboardDay(date: day, hydratedMl: ml, volumeMl: ml, goalMl: goal, intakeCount: ml > 0 ? 1 : 0, isIncluded: included)
}

private func days(from start: Date, count: Int) -> [DashboardDay] {
    (0..<count).map { cell(0, on: utc.date(byAdding: .day, value: $0, to: start)!) }
}

@Test func dashboardCellFillFollowsTheGoal() {
    func fill(_ day: DashboardDay) -> DashboardCellFill {
        DashboardCalendarLayout.fill(for: day, goalMetricsAvailable: true, maxMl: 3200)
    }
    #expect(fill(cell(0)) == .empty)
    #expect(fill(cell(1000)) == .partial(0.5))
    #expect(fill(cell(2000)) == .goal)
    #expect(fill(cell(3200)) == .beyond)
    #expect(fill(cell(3200, included: false)) == .excluded)
}

@Test func dashboardCellFillWithoutGoalFollowsTheLargestDay() {
    func fill(_ day: DashboardDay) -> DashboardCellFill {
        DashboardCalendarLayout.fill(for: day, goalMetricsAvailable: false, maxMl: 1000)
    }
    #expect(fill(cell(500)) == .partial(0.5))
    // Jamais de vert sans objectif.
    #expect(fill(cell(3200)) == .partial(1))
    #expect(fill(cell(0)) == .empty)
}

@Test func dashboardCalendarWeeksFollowTheFirstWeekday() {
    // Du mercredi 9 au mardi 15 septembre 2026.
    let week = days(from: date(9, 9), count: 7)
    var monday = utc
    monday.firstWeekday = 2
    let mondayFirst = DashboardCalendarLayout.weeks(of: week, calendar: monday)
    #expect(mondayFirst.count == 2)
    #expect(mondayFirst[0][0] == nil)
    #expect(mondayFirst[0][1] == nil)
    #expect(mondayFirst[0][2]?.date == date(9, 9))
    #expect(mondayFirst[1][1]?.date == date(9, 15))
    #expect(mondayFirst[1][2] == nil)

    var sunday = utc
    sunday.firstWeekday = 1
    let sundayFirst = DashboardCalendarLayout.weeks(of: week, calendar: sunday)
    #expect(sundayFirst.count == 2)
    #expect(sundayFirst[0][3]?.date == date(9, 9))
    #expect(sundayFirst[1][0]?.date == date(9, 13))
}

@Test func dashboardCalendarMonthLabelsAndCellSide() {
    // 90 jours, du jeudi 18 juin au mardi 15 septembre 2026, semaines au lundi.
    var monday = utc
    monday.firstWeekday = 2
    let weeks = DashboardCalendarLayout.weeks(of: days(from: date(6, 18), count: 90), calendar: monday)
    #expect(weeks.count == 14)
    let labels = DashboardCalendarLayout.monthLabels(for: weeks, calendar: monday, minimumGap: 3)
    // Juin (colonne 0) est trop près de juillet (colonne 2) : il cède sa place.
    #expect(labels.map(\.column) == [2, 6, 11])
    #expect(labels.map(\.month) == [date(7, 1), date(8, 1), date(9, 1)])

    // Placement en points : 14 colonnes de 20 pt, noms de 45 pt. Le plus récent
    // gagne ; un nom qui toucherait son voisin ou sortirait est ramené ou retiré.
    let all = DashboardCalendarLayout.monthLabels(for: weeks, calendar: monday, minimumGap: 1)
    #expect(all.map(\.column) == [0, 2, 6, 11])
    let placed = DashboardCalendarLayout.placeMonthLabels(all, pitch: 20, totalWidth: 280, spacing: 4) { _ in 45 }
    // x : 0 (juin) et 40 (juillet) se touchent -> juin part ; août 120 ; sept. 220.
    #expect(placed.map(\.month) == [date(7, 1), date(8, 1), date(9, 1)])
    #expect(placed.map(\.x) == [40, 120, 220])
    // Dernier nom qui déborderait : ramené dans la grille (280 - 45 = 235).
    let edge = DashboardCalendarLayout.placeMonthLabels(
        [DashboardMonthLabel(column: 13, month: date(9, 1))], pitch: 20, totalWidth: 280, spacing: 4) { _ in 45 }
    #expect(edge.map(\.x) == [235])
    // Ramené, il peut toucher le précédent : celui-ci s'efface.
    let crowded = DashboardCalendarLayout.placeMonthLabels(
        [DashboardMonthLabel(column: 11, month: date(8, 1)), DashboardMonthLabel(column: 13, month: date(9, 1))],
        pitch: 20, totalWidth: 280, spacing: 4) { _ in 45 }
    #expect(crowded.map(\.month) == [date(9, 1)])

    #expect(DashboardCalendarLayout.cellSide(width: 280, columns: 7, spacing: 7, maximum: 44) == 34)
    #expect(DashboardCalendarLayout.cellSide(width: 280, columns: 13, spacing: 3, maximum: 14) == 14)
    #expect(DashboardCalendarLayout.cellSide(width: 0, columns: 53, spacing: 2, maximum: 14) == 0)
}

/// Un an sur iPhone, avec la police du site : en japonais et en très grand
/// texte, un nom qui toucherait le suivant est sauté ; à la taille d'origine,
/// les douze restent.
@Test @MainActor func monthNamesNeverOverlapInAnyLanguage() throws {
    let weeks = DashboardCalendarLayout.weeks(of: days(from: date(1, 1), count: 365), calendar: utc)
    let anchors = DashboardCalendarLayout.monthLabels(for: weeks, calendar: utc, minimumGap: 1)
    // `footnote` de 13 pt à l'origine, 19 en xxLarge, 44 à la plus grande taille.
    for language in ["en", "de", "es", "fr", "it", "ja", "nl", "pt-BR", "zh-Hans"] {
        for (width, scale) in [(311.0, 1.0), (368, 1), (311, 19.0 / 13), (368, 19.0 / 13), (311, 44.0 / 13), (368, 44.0 / 13)] {
            let font = try #require(NSFont(name: MacCardFonts.text, size: 12 * scale))
            let name = { (month: Date) in
                month.formatted(Date.FormatStyle(timeZone: utc.timeZone).month(.abbreviated).locale(Locale(identifier: language)))
            }
            let side = DashboardCalendarLayout.cellSide(width: width, columns: weeks.count, spacing: 2, maximum: 16)
            let placed = DashboardCalendarLayout.placeMonthLabels(anchors, pitch: side + 2, totalWidth: width, spacing: 4) {
                DashboardTextWidth.width(name($0.month), font)
            }
            for (label, next) in zip(placed, placed.dropFirst()) {
                let drawn = NSAttributedString(string: name(label.month), attributes: [.font: font]).size().width
                #expect(label.x + drawn + 2 <= next.x, "\(language) \(width) ×\(scale) : \(name(label.month)) sur \(name(next.month))")
            }
            if language == "ja", width == 368, scale == 1 { #expect(placed.count == 12) }
        }
    }
}
