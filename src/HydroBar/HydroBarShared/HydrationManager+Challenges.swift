//
//  HydrationManager+Challenges.swift
//  HydroBar
//
//  Défis calmes (spec Santé § 6) côté manager : défi actif et historique
//  (réglages synchronisés, lus dans UserDefaults), progression du jour,
//  démarrer, abandonner, fermer le bilan. Un seul défi à la fois.
//  L'historique s'écrit à la fin d'une semaine réussie, au premier passage
//  qui la voit finie (`recordFinishedChallenge`), jamais pendant un rendu.
//

import Foundation

extension HydrationManager {

    var activeChallenge: ActiveChallenge? {
        ActiveChallenge.decode(UserDefaults.standard.string(forKey: ActiveChallenge.key) ?? "")
    }

    var challengeHistory: [ChallengeRecord] {
        ChallengeHistory.decode(UserDefaults.standard.string(forKey: ChallengeHistory.key) ?? "")
    }

    /// Ce qu'un jour demande : sa plage active et son objectif (celui noté
    /// dans le journal s'il existe, sinon l'objectif prévu sans bonus).
    func challengeDay(on date: Date) -> Challenge.Day {
        let rules = dayRules(on: date)
        let goal = log.goal(on: date, calendar: .current) ?? clampedGoal(scheduledGoal(on: date))
        return Challenge.Day(startHour: rules.startHour, endHour: rules.endHour, goalMl: goal)
    }

    func challengeProgress(now: Date = Date()) -> ChallengeProgress? {
        guard let active = activeChallenge else { return nil }
        return Challenge.progress(of: active, log: log, now: now, activeHours: challengeDay(on:), calendar: .current)
    }

    /// Un défi en cours, ou prévu pour demain : on n'en commence pas d'autre.
    func isChallengeRunning(now: Date = Date()) -> Bool {
        guard let progress = challengeProgress(now: now) else { return false }
        return !progress.isFinished
    }

    /// Le défi actif attend son premier jour (lancé trop tard la veille).
    func isChallengeScheduled(now: Date = Date()) -> Bool {
        challengeProgress(now: now)?.phase == .scheduled
    }

    /// Commence aujourd'hui, ou demain si le jour ne peut plus être réussi
    /// (`Challenge.startDay`). Refusé tant qu'un défi est en cours ; depuis
    /// un bilan, la semaine finie est d'abord rangée dans l'historique.
    /// Refusé tant que le journal est illisible : une semaine réussie ne
    /// pourrait pas être rangée, et serait remplacée.
    func startChallenge(_ id: ChallengeID, now: Date = Date()) {
        guard isJournalAvailable else { return }
        recordFinishedChallenge(now: now)
        guard !isChallengeRunning(now: now) else { return }
        let start = Challenge.startDay(for: id, log: log, now: now, activeHours: challengeDay(on:), calendar: .current)
        objectWillChange.send()
        UserDefaults.standard.set(ActiveChallenge(id: id, start: start, calendar: .current).encoded(), forKey: ActiveChallenge.key)
        // Lu par l'astuce Défis de l'iPhone : un abandon n'efface pas ce souvenir.
        TipLedger.noteChallengeStarted()
        #if os(iOS)
        // Un défi reçu par iCloud ne passe pas ici : l'écran ne change qu'au geste.
        TodayLayout.reveal(.challenge, in: .standard)
        #endif
    }

    /// Abandon libre : rien n'est gardé de l'essai.
    func abandonChallenge() {
        objectWillChange.send()
        UserDefaults.standard.set("", forKey: ActiveChallenge.key)
    }

    /// Page Défis : « Commencer » sur un autre défi pendant qu'un défi tourne,
    /// une fois confirmé. L'essai en cours est abandonné, le nouveau commence
    /// aujourd'hui ou demain (`Challenge.startDay`).
    func switchChallenge(to id: ChallengeID, now: Date = Date()) {
        // Sinon l'essai en cours s'effacerait sans que l'autre commence.
        guard isJournalAvailable else { return }
        abandonChallenge()
        startChallenge(id, now: now)
    }

    /// « Fermer » le bilan. Journal illisible : il reste, pour être rangé.
    func closeChallengeSummary(now: Date = Date()) {
        guard isJournalAvailable else { return }
        recordFinishedChallenge(now: now)
        abandonChallenge()
    }

    /// Range une semaine réussie dans l'historique (sans doublon). N'écrit
    /// jamais le défi actif : un appareil en retard qui voit un défi « fini »
    /// effacerait sinon (dernier écrivain gagnant) un défi démarré ailleurs.
    /// Un défi au-delà de son bilan reste donc en place, masqué par la carte
    /// et remplacé au prochain départ. Appelée au démarrage d'un défi, à la
    /// fermeture du bilan, au retour au premier plan (iPhone) et à
    /// l'ouverture du popover (Mac).
    func recordFinishedChallenge(now: Date = Date()) {
        guard isJournalAvailable, let progress = challengeProgress(now: now), progress.isFinished else { return }
        if let record = Challenge.record(for: progress, calendar: .current) {
            let history = challengeHistory
            let updated = ChallengeHistory.appending(record, to: history)
            if updated != history {
                objectWillChange.send()
                UserDefaults.standard.set(ChallengeHistory.encode(updated), forKey: ChallengeHistory.key)
            }
        }
    }

    func challengeSuccessCount(_ id: ChallengeID) -> Int {
        ChallengeHistory.successCount(of: id, in: challengeHistory)
    }

    /// « Afficher une suggestion de défi sur Aujourd'hui » : local, éteint par défaut.
    var showsChallengeSuggestion: Bool {
        get { UserDefaults.standard.bool(forKey: DeviceOnlyKeys.challengeSuggestion) }
        set {
            objectWillChange.send()
            UserDefaults.standard.set(newValue, forKey: DeviceOnlyKeys.challengeSuggestion)
            #if os(iOS)
            // Sans quoi l'interrupteur resterait sans effet, pastille masquée.
            if newValue { TodayLayout.reveal(.challenge, in: .standard) }
            #endif
        }
    }

    /// Ce qu'affichent les cartes : le défi prévu, en cours ou son bilan,
    /// rien au-delà, ni tant que le journal est illisible (tous les jours
    /// sembleraient manqués). Debug : `-HBChallenge` impose une progression (captures).
    func cardChallengeProgress(now: Date = Date()) -> ChallengeProgress? {
        #if DEBUG
        if let debug = SanteDebug.challengeProgress(arguments: ProcessInfo.processInfo.arguments,
                                                    now: now, calendar: .current) {
            return debug
        }
        #endif
        guard isJournalAvailable, let progress = challengeProgress(now: now), progress.phase != .over else { return nil }
        return progress
    }
}
