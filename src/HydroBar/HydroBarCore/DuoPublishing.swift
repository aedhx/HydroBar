//
//  DuoPublishing.swift
//  HydroBar
//
//  « À deux » : les jours à publier et à retirer. Le journal calculé est
//  comparé à ce qui est déjà publié, à chaque ouverture : hors ligne, rien
//  n'est à mettre en file.
//

import Foundation

enum DuoPublishing {
    struct Changes: Equatable {
        var write: Set<String> = []
        var remove: Set<String> = []
    }

    static let keptDays = 35

    /// Ce que cet appareil retient d'une publication à l'autre. Repart à vide
    /// avec un nouveau lien.
    struct Ledger: Equatable, Codable {
        /// Les jours publiés par cet appareil. Lui seul retire un jour
        /// redevenu insuffisant : un autre n'a peut-être pas encore reçu tout
        /// le journal.
        private(set) var days: Set<String> = []
        /// Le fuseau de la dernière publication.
        private(set) var timeZone: String?
        /// Avant ce jour, cet appareil n'écrit ni ne retire plus rien : vues
        /// d'un autre fuseau, les prises du soir changent de journée.
        private(set) var frozenBefore: String?

        /// L'heure d'été ne change pas l'identifiant du fuseau : ce n'est pas
        /// un voyage. Un registre vide alors que des jours sont déjà publiés
        /// (app réinstallée, autre appareil) ne sait pas d'où ils viennent :
        /// il ne touche pas au passé non plus.
        fileprivate mutating func noteZone(published: Set<String>, now: Date, calendar: Calendar) {
            let today = DayKey.string(for: now, calendar: calendar)
            let zone = calendar.timeZone.identifier
            let moved = timeZone.map { $0 != zone } ?? !published.isEmpty
            // Figé dans le futur : l'horloge était en avance.
            let ahead = frozenBefore.map { $0 > today } ?? false
            if moved || ahead { frozenBefore = today }
            timeZone = zone
        }

        /// Après un envoi réussi seulement.
        mutating func record(_ changes: Changes) {
            days = days.union(changes.write).subtracting(changes.remove)
        }
    }

    /// Mes bonnes journées, aujourd'hui compris : celles de la série calme.
    /// Les prises viennent du journal, donc jamais de Santé, où HydroBar ne
    /// lit que des séances.
    /// - Parameters:
    ///   - history: une entrée par journée (`IntakeLog.dailyEntries`).
    ///   - today: fait foi plutôt que son entrée d'historique.
    static func goodDays(history: [HistoryEntry], today: HydrationStats.Today, calendar: Calendar) -> Set<String> {
        let todayKey = DayKey.string(for: today.date, calendar: calendar)
        var days = Set(history.filter { StreakEngine.isRegular(amountMl: $0.amountMl, goalMl: $0.targetMl) }
            .map { DayKey.string(for: $0.date, calendar: calendar) }
            .filter { $0 < todayKey })
        if StreakEngine.isRegular(amountMl: today.amountMl, goalMl: today.targetMl) { days.insert(todayKey) }
        return days
    }

    /// Rien sans être à deux. Ne pas appeler avec un journal illisible : ses
    /// journées passeraient pour corrigées.
    /// - Parameters:
    ///   - goodDays: le résultat de `goodDays(history:today:calendar:)`.
    ///   - ledger: à garder dès le retour, même si l'envoi échoue, puis à
    ///     compléter par `record` s'il réussit.
    static func changes(goodDays: Set<String>, link: DuoLink, ledger: inout Ledger, now: Date, calendar: Calendar) -> Changes {
        let kept = DuoDays.last(keptDays + 1, now: now, calendar: calendar)
        guard case .live(let snapshot, let firstDay?) = link, snapshot.isTogether, let oldest = kept.first else { return Changes() }
        let published = snapshot.mine.goodDays
        ledger.noteZone(published: published, now: now, calendar: calendar)
        let frozenBefore = ledger.frozenBefore ?? ""
        let corrected = ledger.days.filter { $0 >= frozenBefore }.subtracting(goodDays)
        return Changes(write: goodDays.intersection(kept.filter { $0 >= firstDay && $0 >= frozenBefore }).subtracting(published),
                       remove: published.filter { $0 < oldest || corrected.contains($0) })
    }
}
