//
//  DashboardQuery.swift
//  HydroBar
//
//  La requête du tableau de bord (sous-projet 3, spec § 3.1) : une période
//  glissante qui finit aujourd'hui, un filtre de boissons et un filtre de
//  jours de la semaine. Préférence d'affichage : gardée sur l'appareil, sous
//  `dashboardQuery`, jamais synchronisée. Pur.
//

import Foundation

enum DashboardPeriod: String, Codable, CaseIterable, Identifiable {
    case week, month, quarter, half, year

    /// Pas du graphique Volume.
    enum Granularity {
        case day, week, month

        /// Unité de calendrier d'un groupe ; la semaine suit `firstWeekday`.
        var component: Calendar.Component {
            switch self {
            case .day: return .day
            case .week: return .weekOfYear
            case .month: return .month
            }
        }
    }

    var id: String { rawValue }

    /// Nombre de jours de la période, aujourd'hui compris.
    var dayCount: Int {
        switch self {
        case .week: return 7
        case .month: return 30
        case .quarter: return 90
        case .half: return 180
        case .year: return 365
        }
    }

    var granularity: Granularity {
        switch self {
        case .week, .month: return .day
        case .quarter, .half: return .week
        case .year: return .month
        }
    }
}

struct DashboardQuery: Codable, Equatable {
    var period: DashboardPeriod
    /// Boissons retenues (`water` pour l'eau). Vide : toutes.
    private(set) var drinkIDs: Set<String>
    /// Jours retenus (`Calendar.weekday`, 1 = dimanche). Vide : tous.
    private(set) var weekdays: Set<Int>

    static let storageKey = "dashboardQuery"
    static let allWeekdays: Set<Int> = Set(1...7)
    /// Du lundi au vendredi, quel que soit le premier jour de la semaine.
    static let workdays: Set<Int> = [2, 3, 4, 5, 6]
    static let weekend: Set<Int> = [1, 7]

    init(period: DashboardPeriod = .month, drinkIDs: Set<String> = [], weekdays: Set<Int> = []) {
        self.period = period
        self.drinkIDs = drinkIDs
        self.weekdays = Self.normalized(weekdays)
    }

    // MARK: Lecture

    var hasDrinkFilter: Bool { !drinkIDs.isEmpty }
    var hasWeekdayFilter: Bool { !weekdays.isEmpty }
    var isFiltered: Bool { hasDrinkFilter || hasWeekdayFilter }

    func includesDrink(_ drinkID: String) -> Bool {
        drinkIDs.isEmpty || drinkIDs.contains(drinkID)
    }

    func includesWeekday(_ weekday: Int) -> Bool {
        weekdays.isEmpty || weekdays.contains(weekday)
    }

    // MARK: Modifications

    /// « Tout afficher » : la période reste, les filtres partent.
    var withoutFilters: DashboardQuery { DashboardQuery(period: period) }

    func withAllDrinks() -> DashboardQuery {
        DashboardQuery(period: period, weekdays: weekdays)
    }

    func withWeekdays(_ days: Set<Int>) -> DashboardQuery {
        DashboardQuery(period: period, drinkIDs: drinkIDs, weekdays: days)
    }

    /// Coche ou décoche une boisson. Tout décocher revient à « toutes ».
    func togglingDrink(_ drinkID: String) -> DashboardQuery {
        var ids = drinkIDs
        if ids.contains(drinkID) {
            ids.remove(drinkID)
        } else {
            ids.insert(drinkID)
        }
        return DashboardQuery(period: period, drinkIDs: ids, weekdays: weekdays)
    }

    /// Coche ou décoche un jour (tous sont cochés sans filtre). Le dernier
    /// jour coché ne se décoche pas : une requête sans aucun jour ne
    /// montrerait rien.
    func togglingWeekday(_ weekday: Int) -> DashboardQuery {
        var days = weekdays.isEmpty ? Self.allWeekdays : weekdays
        if days.contains(weekday) {
            guard days.count > 1 else { return self }
            days.remove(weekday)
        } else {
            days.insert(weekday)
        }
        return withWeekdays(days)
    }

    /// Hors de 1…7 : ignoré. Les sept jours : pas de filtre.
    private static func normalized(_ days: Set<Int>) -> Set<Int> {
        let valid = days.intersection(allWeekdays)
        return valid == allWeekdays ? [] : valid
    }

    // MARK: Codage

    private enum CodingKeys: String, CodingKey { case period, drinkIDs, weekdays }

    /// Une période inconnue (version plus récente, valeur abîmée) retombe sur
    /// 30 jours ; un champ illisible, sur sa valeur par défaut.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawPeriod = try? container.decodeIfPresent(String.self, forKey: .period)
        self.init(period: rawPeriod.flatMap { DashboardPeriod(rawValue: $0) } ?? .month,
                  drinkIDs: (try? container.decodeIfPresent(Set<String>.self, forKey: .drinkIDs)) ?? [],
                  weekdays: (try? container.decodeIfPresent(Set<Int>.self, forKey: .weekdays)) ?? [])
    }

    // MARK: Mémoire de l'appareil

    static func load(from defaults: UserDefaults) -> DashboardQuery {
        guard let data = defaults.data(forKey: storageKey),
              let query = try? JSONDecoder().decode(DashboardQuery.self, from: data)
        else { return DashboardQuery() }
        return query
    }

    func save(to defaults: UserDefaults) {
        guard let data = try? JSONEncoder().encode(self) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    // MARK: Menu Filtres

    /// Boissons du menu Filtres : celles qu'on peut choisir aujourd'hui, puis
    /// celles qui n'y sont plus (archivées, inconnues) mais qui ont des prises
    /// dans la période ou sont déjà cochées. Sans doublon, ordre stable.
    static func filterableDrinkIDs(selectable: [DrinkKind], present: Set<String>,
                                   selected: Set<String>) -> [String] {
        let base = selectable.map(\.id)
        return base + present.union(selected).subtracting(base).sorted()
    }
}
