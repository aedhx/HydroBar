//
//  DashboardText.swift
//  HydroBar
//
//  Les textes du tableau de bord, calculés hors des vues pour être testés :
//  libellés de période, pastilles de filtre, comparaison, valeur d'une barre
//  ou d'une case pour VoiceOver.
//

import Foundation

enum DashboardText {

    // MARK: Période

    /// Segment du contrôle de période.
    static func shortLabel(_ period: DashboardPeriod) -> String {
        switch period {
        case .week: return String(localized: "7 d", comment: "Dashboard period control: 7 days (keep it very short)")
        case .month: return String(localized: "30 d", comment: "Dashboard period control: 30 days (keep it very short)")
        case .quarter: return String(localized: "3 mo", comment: "Dashboard period control: 3 months (keep it very short)")
        case .half: return String(localized: "6 mo", comment: "Dashboard period control: 6 months (keep it very short)")
        case .year: return String(localized: "1 yr", comment: "Dashboard period control: 1 year (keep it very short)")
        }
    }

    /// Libellé VoiceOver du segment.
    static func longLabel(_ period: DashboardPeriod) -> String {
        switch period {
        case .week: return String(localized: "Last 7 days", comment: "Dashboard period, read by VoiceOver")
        case .month: return String(localized: "Last 30 days", comment: "Dashboard period, read by VoiceOver")
        case .quarter: return String(localized: "Last 3 months", comment: "Dashboard period, read by VoiceOver")
        case .half: return String(localized: "Last 6 months", comment: "Dashboard period, read by VoiceOver")
        case .year: return String(localized: "Last 12 months", comment: "Dashboard period, read by VoiceOver")
        }
    }

    // MARK: Filtres

    static var workdaysLabel: String {
        String(localized: "Weekdays", comment: "Dashboard filter: Monday to Friday")
    }

    static var weekendLabel: String {
        String(localized: "Weekend", comment: "Dashboard filter: Saturday and Sunday")
    }

    /// Les jours (`Calendar.weekday`) à partir du premier jour de la semaine
    /// de l'utilisateur.
    static func orderedWeekdays(_ calendar: Calendar) -> [Int] {
        (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }
    }

    /// Pastille des boissons : jusqu'à trois noms, sinon deux et « +N ».
    static func drinkSummary(names: [String]) -> String? {
        guard !names.isEmpty else { return nil }
        guard names.count > 3 else { return names.joined(separator: ", ") }
        return names.prefix(2).joined(separator: ", ") + " +\(names.count - 2)"
    }

    /// Pastille des jours : « Jours ouvrés », « Week-end », ou les jours
    /// choisis en abrégé, dans l'ordre de la semaine de l'utilisateur.
    static func weekdaySummary(_ weekdays: Set<Int>, calendar: Calendar) -> String? {
        guard !weekdays.isEmpty else { return nil }
        if weekdays == DashboardQuery.workdays { return workdaysLabel }
        if weekdays == DashboardQuery.weekend { return weekendLabel }
        let symbols = calendar.shortWeekdaySymbols
        return orderedWeekdays(calendar)
            .filter(weekdays.contains)
            .map { symbols[$0 - 1] }
            .joined(separator: ", ")
    }

    // MARK: Chiffres

    static var samePeriodLabel: String {
        String(localized: "Same as previous period", comment: "Dashboard: the daily average did not change")
    }

    /// « +8 % vs période précédente ». Le signe est toujours écrit ; aucune
    /// couleur ni aucun mot de jugement ici (la vue met le vert à la hausse).
    static func comparison(deltaPercent: Int?, locale: Locale = .current) -> String? {
        guard let delta = deltaPercent else { return nil }
        guard delta != 0 else { return samePeriodLabel }
        let percent = (Double(delta) / 100)
            .formatted(.percent.sign(strategy: .always()).locale(locale))
        return String(format: String(localized: "%@ vs previous period",
                                     comment: "Dashboard comparison; %@ is a signed percentage like +8 %"),
                      percent)
    }

    /// Valeur d'une barre ou d'une case : « 1,2 L, objectif 2 L », ou le
    /// volume seul quand l'objectif n'a pas de sens (filtre de boisson).
    static func dayValue(hydrated: String, goal: String?) -> String {
        guard let goal else { return hydrated }
        return String(format: String(localized: "%1$@, goal %2$@",
                                     comment: "Dashboard bar or day value: amount counted, then the goal"),
                      hydrated, goal)
    }

    /// Titre du détail d'un jour : « vendredi 11 décembre », avec l'année
    /// seulement pour un jour d'une autre année que celle de `now`. En tête
    /// de phrase, comme `Text(_:format:)` : « Vendredi » et non « vendredi ».
    static func dayTitle(_ day: Date, now: Date, calendar: Calendar, locale: Locale = .current) -> String {
        var style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone,
                                     capitalizationContext: .beginningOfSentence)
            .weekday(.wide).day().month(.wide)
        if calendar.component(.year, from: day) != calendar.component(.year, from: now) {
            style = style.year()
        }
        return day.formatted(style)
    }
}
