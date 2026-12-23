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
    /// Chaque lecture porte son jour : passé minuit, elle est jetée.
    private var workouts: DayStamped<[GoalBonus.Workout]>?
    private var celsius: DayStamped<Double?>?
    /// Vrai pendant qu'une actualisation lit les séances et la météo : Aujourd'hui
    /// attend qu'elle finisse pour appliquer la priorité des plaques.
    @Published private(set) var isRefreshing = false
    private var refreshesInFlight = 0
    private var cutOff: Task<Void, Never>?

    private var settings: GoalBonus.Settings { HydrationManager.shared.goalBonusInputs().settings }

    /// Relit les séances du jour et la température (cache du jour), puis
    /// recalcule. Les sources éteintes ne sont pas lues.
    func refresh(now: Date = Date()) async {
        refreshesInFlight += 1
        isRefreshing = true
        defer {
            refreshesInFlight -= 1
            isRefreshing = refreshesInFlight > 0
        }
        let current = settings
        let window = HydrationManager.shared.todayActiveWindow(now)
        let calendar = Calendar.current
        let read = current.sport && !current.suggestionsOff ? await WorkoutObserver.shared.todayWorkouts(now: now) : []
        workouts = DayStamped(read, at: now, calendar: calendar)
        let degrees = current.heat && !current.suggestionsOff
            ? await HeatService.shared.todayMaxCelsius(now: now, window: window)
            : nil
        celsius = DayStamped(degrees, at: now, calendar: calendar)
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
        let calendar = Calendar.current
        let window = manager.todayActiveWindow(now)
        // Une lecture d'hier ne devient jamais la proposition d'aujourd'hui.
        let todayWorkouts = workouts?.value(on: now, calendar: calendar) ?? []
        let todayCelsius = celsius?.value(on: now, calendar: calendar) ?? nil
        let inputs = manager.goalBonusInputs(workouts: todayWorkouts, temperatureMaxC: todayCelsius, now: now)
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
