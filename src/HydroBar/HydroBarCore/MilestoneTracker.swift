//
//  MilestoneTracker.swift
//  HydroBar
//
//  Quel jalon reste à célébrer sur cet appareil. « Célébré » se synchronise
//  par union (`SyncedSettings.unionKeys`) : un médaillon fêté sur un appareil
//  ne se rejoue pas sur l'autre. « Amorcé » (`seededKey`) reste local.
//
//  Au premier calcul avec des données, tout ce qui est déjà acquis est marqué
//  célébré sans rien jouer : un utilisateur ancien ne reçoit pas cinq
//  médaillons d'un coup en installant cette version.
//

import Combine
import Foundation

final class MilestoneTracker: ObservableObject {
    static let celebratedKey = "celebratedMilestones"
    static let seededKey = "milestonesSeeded"

    /// Le plus petit jalon acquis mais pas encore célébré.
    @Published private(set) var pending: Milestone?

    private let defaults: UserDefaults
    private var reached: Set<Milestone> = []

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var celebrated: Set<Milestone> {
        Set((defaults.stringArray(forKey: Self.celebratedKey) ?? []).compactMap(Milestone.init(rawValue:)))
    }

    /// - Parameter hasData: faux tant que le journal est vide ou pas encore
    ///   chargé ; l'amorçage silencieux attend d'avoir des données.
    func update(reached: Set<Milestone>, hasData: Bool) {
        self.reached = reached
        if !defaults.bool(forKey: Self.seededKey) {
            guard hasData else { return }
            save(celebrated.union(reached))
            defaults.set(true, forKey: Self.seededKey)
        }
        refreshPending()
    }

    func markCelebrated(_ milestone: Milestone) {
        save(celebrated.union([milestone]))
        refreshPending()
    }

    /// Débogage et captures : présente un jalon sans condition.
    func force(_ milestone: Milestone) {
        pending = milestone
    }

    private func refreshPending() {
        let next = reached.subtracting(celebrated).min()
        if next != pending { pending = next }
    }

    private func save(_ milestones: Set<Milestone>) {
        defaults.set(milestones.map(\.rawValue).sorted(), forKey: Self.celebratedKey)
    }
}
