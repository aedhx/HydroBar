//
//  Landscape.swift
//  HydroBarCore
//
//  Le paysage en feutrine (spec 2026-12-23-paysage-feutrine-design.md § 2 à 4) :
//  la n-ième journée régulière du mois coud la n-ième pièce du lieu. Tout vient
//  du journal à chaque appel : rien à stocker, rien à synchroniser. Pur.
//

import Foundation

enum LandscapePlace: String, CaseIterable, Codable {
    case garden, river, sea, mountain
}

enum LandscapeLight: String, CaseIterable, Codable {
    case morning, day, evening
}

/// La scène d'un mois : un lieu et une lumière.
struct Landscape: Hashable {
    let place: LandscapePlace
    let light: LandscapeLight

    /// Quatre lieux et trois lumières tournent ensemble : douze couples
    /// différents en douze mois, et jamais deux mois de suite au même lieu,
    /// décembre et janvier compris. Publié, cet ordre ne change plus.
    static func scene(for month: Date, calendar: Calendar) -> Landscape {
        let index = DayKey.gregorian(like: calendar).component(.month, from: month) - 1
        return Landscape(place: LandscapePlace.allCases[index % LandscapePlace.allCases.count],
                         light: LandscapeLight.allCases[index % LandscapeLight.allCases.count])
    }

    /// Où en est la scène d'un mois. `nil` pour un lieu qui n'est pas encore
    /// dessiné : rien, plutôt qu'une scène vide.
    ///
    /// - Parameters:
    ///   - month: une date quelconque du mois.
    ///   - history: une entrée par jour ayant au moins une prise (`IntakeLog.dailyEntries`).
    ///   - today: la journée en cours, qui fait foi plutôt que son entrée d'historique.
    static func state(month: Date, history: [HistoryEntry], today: HydrationStats.Today, calendar: Calendar) -> LandscapeState? {
        let scene = scene(for: month, calendar: calendar)
        guard let order = scene.place.pieceIDs else { return nil }

        // Les clés de jour sont grégoriennes : un mois n'a jamais plus de 31 jours.
        let monthKey = DayKey.string(for: month, calendar: calendar).prefix(7)
        let todayKey = DayKey.string(for: today.date, calendar: calendar)
        var regularDays = Set<String>()
        for entry in history where StreakEngine.isRegular(amountMl: entry.amountMl, goalMl: entry.targetMl) {
            let key = DayKey.string(for: entry.date, calendar: calendar)
            if key < todayKey, key.hasPrefix(monthKey) { regularDays.insert(key) }
        }

        guard todayKey.hasPrefix(monthKey) else {
            return LandscapeState(scene: scene, sewn: Array(order.prefix(regularDays.count)), today: nil, next: nil)
        }
        let isTodayRegular = StreakEngine.isRegular(amountMl: today.amountMl, goalMl: today.targetMl)
        let count = min(regularDays.count + (isTodayRegular ? 1 : 0), order.count)
        // La pièce de demain n'existe que si demain est du même mois.
        let isTomorrowInMonth = DayMath.day(1, after: today.date, calendar: calendar)
            .map { DayKey.string(for: $0, calendar: calendar).hasPrefix(monthKey) } ?? false
        let hasNext = count < order.count && (!isTodayRegular || isTomorrowInMonth)
        return LandscapeState(scene: scene, sewn: Array(order.prefix(count)),
                              today: isTodayRegular ? order[count - 1] : nil,
                              next: hasNext ? order[count] : nil)
    }
}

struct LandscapeState: Equatable {
    let scene: Landscape
    /// Les pièces cousues, dans l'ordre où elles sont arrivées.
    let sewn: [String]
    /// La pièce cousue par la journée d'aujourd'hui.
    let today: String?
    /// La pièce à venir : celle d'aujourd'hui, ou celle de demain si la journée
    /// est déjà régulière. `nil` pour un mois passé et quand demain change de mois.
    let next: String?
}

extension LandscapePlace {
    /// Les 31 pièces, dans l'ordre où elles se cousent. Un ordre publié ne
    /// change plus jamais : les mois passés changeraient d'image. `nil` tant
    /// que le lieu n'est pas dessiné.
    var pieceIDs: [String]? {
        switch self {
        case .mountain:
            ["summit", "lake", "forest", "hut", "tent", "path", "cloud", "tallFir", "ridge",
             "campfire", "stream", "bridge", "waterfall", "larch", "glacier", "balloon", "rowboat",
             "ibex", "boulder", "signpost", "eagle", "cow", "gentian", "backpack", "cableCar",
             "fence", "marmot", "edelweiss", "lantern", "butterfly", "flag"]
        case .garden, .river, .sea: nil
        }
    }
}
