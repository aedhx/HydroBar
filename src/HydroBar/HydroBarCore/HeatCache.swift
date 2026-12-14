//
//  HeatCache.swift
//  HydroBar
//
//  La température maximale du jour, gardée sur l'appareil (spec Santé § 4.4).
//  Une requête par jour, après le début des heures actives ; un échec est
//  gardé aussi (`celsius == nil`) : pas de bonus Chaleur ce jour-là, sans
//  nouvel essai. La position n'est jamais stockée, ici ni ailleurs.
//

import Foundation

struct HeatCache: Codable, Equatable {
    static let key = "heatCache"

    var day: String
    var celsius: Double?

    /// Le cache s'il est du jour de `now`.
    static func today(_ raw: String?, now: Date, calendar: Calendar) -> HeatCache? {
        guard let data = raw?.data(using: .utf8),
              let cache = try? JSONDecoder().decode(HeatCache.self, from: data),
              cache.day == IntakeLog.dayKey(for: now, calendar: calendar)
        else { return nil }
        return cache
    }

    /// Faut-il interroger la météo maintenant ?
    static func needsFetch(_ raw: String?, now: Date, window: ActiveWindow, calendar: Calendar) -> Bool {
        today(raw, now: now, calendar: calendar) == nil && now >= window.start
    }

    func encoded() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(self)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }
}
