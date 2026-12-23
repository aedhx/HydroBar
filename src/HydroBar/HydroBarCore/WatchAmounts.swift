//
//  WatchAmounts.swift
//  HydroBarCore
//
//  La touche de la montre (spec Apple Watch § 4.1) : les quantités que la
//  couronne propose, celle qui est choisie, et ce qu'un ajout change. Pur.
//

import Foundation

extension HydrationSnapshot {
    /// Unité inconnue : centilitres, comme les widgets.
    var displayUnit: AppUnit { AppUnit(rawValue: unit) ?? .cl }
}

enum WatchAmounts {
    /// Volumes des touches de l'app et volumes courants, triés. Deux volumes
    /// écrits pareil dans l'unité affichée ne font qu'un cran : le premier
    /// cité garde son volume exact.
    /// - Parameter chosen: quantité à garder parmi les choix, d'où qu'elle vienne.
    static func choices(snapshot: HydrationSnapshot, keeping chosen: Double? = nil) -> [Double] {
        let unit = snapshot.displayUnit
        let keys = snapshot.widgetPresets(limit: .max).map(\.ml)
        var seen = Set<String>()
        return ([chosen].compactMap { $0 } + keys + WidgetKeys.amountChoicesMl(unit: unit, appKeys: []))
            .filter { WatchInbox.isValid(ml: $0) && seen.insert(unit.formattedNumber(ml: $0)).inserted }
            .sorted()
    }

    /// La première touche de l'app.
    static func startIndex(snapshot: HydrationSnapshot, choices: [Double]) -> Int {
        index(of: firstKey(snapshot).ml, in: choices)
    }

    /// Ce geste fait passer l'objectif, même règle que l'app, sur le volume compté.
    static func reachesGoal(from before: HydrationSnapshot, to after: HydrationSnapshot) -> Bool {
        GoalCelebration.justReached(previousTotalMl: before.currentMl, newTotalMl: after.currentMl, goalMl: after.targetMl)
    }

    fileprivate static func firstKey(_ snapshot: HydrationSnapshot) -> SnapshotPreset {
        snapshot.widgetPresets(limit: 1).first ?? .water(HydrationSnapshot.defaultPresetsMl[0])
    }

    /// Le cran de ce volume, sinon le plus proche.
    fileprivate static func index(of ml: Double, in choices: [Double]) -> Int {
        choices.indices.min { abs(choices[$0] - ml) < abs(choices[$1] - ml) } ?? 0
    }
}

/// Ce que la touche ajoutera. Tant que la couronne n'a pas tourné, elle suit la
/// première touche de l'app ; ensuite, ni un ajout ni un nouvel état reçu ne
/// changent la quantité choisie.
struct WatchPick: Equatable {
    private var chosenMl: Double?

    init() {}

    func choices(in snapshot: HydrationSnapshot) -> [Double] {
        WatchAmounts.choices(snapshot: snapshot, keeping: chosenMl)
    }

    func index(in snapshot: HydrationSnapshot) -> Int {
        let choices = choices(in: snapshot)
        guard let chosenMl else { return WatchAmounts.startIndex(snapshot: snapshot, choices: choices) }
        return WatchAmounts.index(of: chosenMl, in: choices)
    }

    /// La quantité choisie, avec la boisson de la première touche de l'app.
    func key(in snapshot: HydrationSnapshot) -> SnapshotPreset {
        let first = WatchAmounts.firstKey(snapshot)
        let choices = choices(in: snapshot)
        let index = index(in: snapshot)
        return SnapshotPreset(ml: choices.indices.contains(index) ? choices[index] : first.ml, drinkID: first.drinkID,
                              name: first.name, symbol: first.symbol, tintHex: first.tintHex, factor: first.factor)
    }

    /// Le système peut rendre le cran courant sans que la couronne ait tourné :
    /// ce n'est pas un choix.
    mutating func turn(to index: Int, in snapshot: HydrationSnapshot) {
        let choices = choices(in: snapshot)
        guard choices.indices.contains(index), index != self.index(in: snapshot) else { return }
        chosenMl = choices[index]
    }
}
