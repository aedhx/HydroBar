//
//  GoalBonusCenter.swift
//  HydroBariOS
//
//  La proposition affichée sur Aujourd'hui (spec Santé § 4.2) : un item à
//  la fois, le plus ancien d'abord, entre le début des heures actives et
//  deux heures avant leur fin. Rien pour le profil médical ni en lecture
//  seule. Les séances et la température restent en mémoire.
//

import Foundation

@MainActor
final class GoalBonusCenter: ObservableObject {
    static let shared = GoalBonusCenter()

    @Published private(set) var proposal: GoalBonus.Item?
    private var workouts: [GoalBonus.Workout] = []
    private var celsius: Double?
    private var cutOff: Task<Void, Never>?

    private var settings: GoalBonus.Settings {
        GoalBonus.Settings(sport: UserDefaults.standard.bool(forKey: DeviceOnlyKeys.adaptiveSport),
                           heat: UserDefaults.standard.bool(forKey: DeviceOnlyKeys.adaptiveHeat),
                           isMedical: HydrationManager.shared.isMedicalProfile)
    }

    /// Relit les séances du jour et la température (cache du jour), puis
    /// recalcule. Les sources éteintes ne sont pas lues.
    func refresh(now: Date = Date()) async {
        let current = settings
        let window = HydrationManager.shared.todayActiveWindow(now)
        workouts = current.sport && !current.isMedical ? await WorkoutObserver.shared.todayWorkouts(now: now) : []
        celsius = current.heat && !current.isMedical
            ? await HeatService.shared.todayMaxCelsius(now: now, window: window)
            : nil
        update(now: now)
    }

    /// Recalcule la proposition sans rien relire.
    func update(now: Date = Date()) {
        let manager = HydrationManager.shared
        #if DEBUG
        if let debug = SanteDebug.bonusItem(arguments: ProcessInfo.processInfo.arguments) {
            proposal = manager.goalBonusDecisions(now: now).keys.contains(debug.id) ? nil : debug
            return
        }
        #endif
        let window = manager.todayActiveWindow(now)
        let inputs = GoalBonus.Inputs(now: now, window: window, isReadOnly: manager.isLogReadOnly,
                                      workouts: workouts, temperatureMaxC: celsius, settings: settings,
                                      bonusRaw: manager.goalBonusRaw, decisions: manager.goalBonusDecisions(now: now))
        proposal = GoalBonus.currentProposal(inputs, calendar: .current)
        scheduleCutOff(now: now, window: window)
    }

    /// La plaque laissée à l'écran disparaît d'elle-même à la fin des
    /// propositions (deux heures avant la fin des heures actives).
    private func scheduleCutOff(now: Date, window: ActiveWindow) {
        cutOff?.cancel()
        cutOff = nil
        let end = window.end.addingTimeInterval(-GoalBonus.quietEnd)
        guard proposal != nil, end > now else { return }
        cutOff = Task { [weak self] in
            try? await Task.sleep(for: .seconds(end.timeIntervalSince(now) + 1))
            guard !Task.isCancelled else { return }
            self?.update()
        }
    }

    /// « Ajouter » : la proposition est re-vérifiée (heure, lecture seule,
    /// « Retirer » d'un autre appareil) avant d'être acceptée.
    func accept(_ item: GoalBonus.Item) {
        update()
        guard let current = proposal, current.id == item.id else { return }
        HydrationManager.shared.acceptGoalBonus(key: current.id, amountMl: current.amountMl)
        update()
    }

    func dismiss(_ item: GoalBonus.Item) {
        HydrationManager.shared.dismissGoalBonus(key: item.id)
        update()
    }
}
