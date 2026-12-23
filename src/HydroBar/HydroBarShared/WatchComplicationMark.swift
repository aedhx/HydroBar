//
//  WatchComplicationMark.swift
//  HydroBar
//
//  Ce que la complication de la montre montre déjà. Le système compte les
//  envois qui la réveillent : seul un changement visible en vaut un. `WatchFace`
//  fait le même tri côté montre. L'iPhone, lui, compare au pourcentage, pas au
//  millilitre.
//

import Foundation

struct WatchComplicationMark {
    let defaults: UserDefaults
    /// Le pont vit autant que l'app : le calendrier suit un changement de fuseau.
    var calendar: Calendar = .autoupdatingCurrent

    /// Rien de tel n'a été envoyé : la complication montrerait autre chose.
    func isNews(_ state: WatchState) -> Bool {
        defaults.string(forKey: WatchLinkKeys.complicationMark) != text(state)
    }

    /// Répondu à l'app de la montre, qui redessine elle-même la complication.
    /// Une file vide ne sera pas renvoyée si la réponse se perd : la
    /// complication reste alors à prévenir.
    func noteReply(_ state: WatchState, to outbox: WatchOutbox) {
        if !outbox.commands.isEmpty { noteShown(state) }
    }

    /// L'état est parti vers la complication.
    func noteShown(_ state: WatchState) {
        defaults.set(text(state), forKey: WatchLinkKeys.complicationMark)
    }

    /// L'envoi n'est pas arrivé : l'état est à renvoyer, sauf si un plus récent
    /// l'a remplacé.
    func transferFailed(_ state: WatchState) {
        if !isNews(state) { forget() }
    }

    /// Une autre montre, ou une complication vide : tout est à envoyer.
    func forget() {
        defaults.removeObject(forKey: WatchLinkKeys.complicationMark)
    }

    func watchStateChanged(isAppInstalled: Bool, isComplicationEnabled: Bool) {
        if !isAppInstalled || !isComplicationEnabled { forget() }
    }

    private func text(_ state: WatchState) -> String {
        let shown = state.snapshot
        // Sans l'heure du calcul, qui change à chaque état.
        let streak = shown.streak.map { "\($0.current),\($0.todayRegular),\($0.paused)" } ?? ""
        let nextGoal = WatchGlance.nextGoalMl(of: shown, after: shown.lastUpdated, calendar: calendar)
        return [IntakeLog.dayKey(for: shown.lastUpdated, calendar: calendar), "\(ProgressPercent.whole(shown.rawProgress))",
                "\(shown.targetMl)", "\(nextGoal)", shown.unit, streak].joined(separator: "|")
    }
}
