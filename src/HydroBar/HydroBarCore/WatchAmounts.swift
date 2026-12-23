//
//  WatchAmounts.swift
//  HydroBarCore
//
//  Les touches de la montre (spec Apple Watch § 4) : celles de l'app, les
//  quantités que la couronne propose, celle qui est choisie, et ce qu'un ajout
//  change. Pur.
//

import Foundation

extension HydrationSnapshot {
    /// Unité inconnue : centilitres, comme les widgets.
    var displayUnit: AppUnit { AppUnit(rawValue: unit) ?? .cl }
}

enum WatchAmounts {
    /// L'écran Boissons : les touches de l'app, dans son ordre. Vide si
    /// l'iPhone n'en a aucune : des touches par défaut n'y seraient pas les siennes.
    static func keys(snapshot: HydrationSnapshot) -> [SnapshotPreset] {
        (snapshot.presets ?? snapshot.widgetPresets(limit: .max)).filter { WatchInbox.isValid(ml: $0.ml) }
    }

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
/// changent la quantité choisie. Elle est oubliée après une longue absence.
struct WatchPick: Equatable {
    /// Absence au-delà de laquelle la touche redevient la première de l'app.
    static let longestAbsence: TimeInterval = 3_600

    /// Les crans au début d'une rotation.
    private struct Turning: Equatable {
        let choices: [Double]
        let startMl: Double
    }

    private var chosenMl: Double?
    /// Quand l'écran a cessé d'être actif ; `nil` : il l'est.
    private var leftAt: Date?
    private var turning: Turning?

    init() {}

    /// L'écran n'est pas actif : la quantité peut encore changer, la touche ne
    /// doit rien noter.
    var isAway: Bool { leftAt != nil }

    func choices(in snapshot: HydrationSnapshot) -> [Double] {
        turning?.choices ?? WatchAmounts.choices(snapshot: snapshot, keeping: chosenMl)
    }

    func index(in snapshot: HydrationSnapshot) -> Int {
        let choices = choices(in: snapshot)
        guard let ml = chosenMl ?? turning?.startMl else { return WatchAmounts.startIndex(snapshot: snapshot, choices: choices) }
        return WatchAmounts.index(of: ml, in: choices)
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

    // MARK: - La couronne

    /// Un état reçu pendant la rotation ne déplace pas les crans sous le doigt.
    mutating func crownTurned(in snapshot: HydrationSnapshot) {
        guard turning == nil else { return }
        turning = Turning(choices: choices(in: snapshot), startMl: key(in: snapshot).ml)
    }

    mutating func crownRested() {
        turning = nil
    }

    // MARK: - L'écran

    /// À appeler à chaque changement de l'écran, et de temps en temps pendant
    /// une absence. La quantité choisie est oubliée après plus d'une heure, ou
    /// un autre jour. Une horloge reculée de plus d'une heure ne dit plus
    /// combien de temps a passé : même règle.
    mutating func screenChanged(isActive: Bool, at date: Date, calendar: Calendar) {
        crownRested()
        if let leftAt, abs(date.timeIntervalSince(leftAt)) > Self.longestAbsence || !calendar.isDate(date, inSameDayAs: leftAt) {
            chosenMl = nil
        }
        leftAt = isActive ? nil : leftAt ?? date
    }
}
