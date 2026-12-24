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
    /// avec un nouveau lien, c'est-à-dire un autre `DuoLink.Start.linkedAt` :
    /// le lien peut changer sans passer par `.ended`.
    struct Ledger: Equatable, Codable {
        /// Les jours publiés par cet appareil depuis son dernier voyage. Lui
        /// seul retire un jour redevenu insuffisant : un autre n'a peut-être
        /// pas encore reçu tout le journal.
        private(set) var days: Set<String> = []
        /// Le fuseau de la dernière publication.
        private(set) var timeZone: String?
        /// Avant ce jour, cet appareil n'écrit plus rien : vues d'un autre
        /// fuseau, les prises du soir changent de journée.
        private(set) var frozenBefore: String?

        /// Un voyage oublie `days` : rien de publié avant lui n'est retiré, pas
        /// même un jour que l'on revit vers l'ouest. Un registre vide alors que
        /// des jours sont déjà publiés (app réinstallée, autre appareil) ne
        /// sait pas d'où ils viennent : il ne touche pas au passé non plus.
        fileprivate mutating func noteZone(published: Set<String>, now: Date, calendar: Calendar) {
            let today = DayKey.string(for: now, calendar: calendar)
            let moved = timeZone.map { !Self.sameTime($0, calendar.timeZone, before: now) } ?? !published.isEmpty
            // Figé dans le futur : l'horloge était en avance.
            let ahead = frozenBefore.map { $0 > today } ?? false
            if moved || ahead { frozenBefore = today }
            if moved { days = [] }
            timeZone = calendar.timeZone.identifier
        }

        /// Même heure sur tous les jours gardés : Paris et Bruxelles
        /// découpent les journées pareil, et l'heure d'été n'est pas un voyage.
        private static func sameTime(_ identifier: String, _ zone: TimeZone, before now: Date) -> Bool {
            guard let other = TimeZone(identifier: identifier) else { return false }
            return (0...keptDays).map { now.addingTimeInterval(TimeInterval(-86_400 * $0)) }
                .allSatisfy { other.secondsFromGMT(for: $0) == zone.secondsFromGMT(for: $0) }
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

    /// Rien sans être à deux, ni sans avoir relu le début du lien : la zone
    /// peut être neuve, et l'autre une nouvelle personne. Ne pas appeler avec
    /// un journal illisible : ses journées passeraient pour corrigées.
    /// - Parameters:
    ///   - goodDays: le résultat de `goodDays(history:today:calendar:)`.
    ///   - ledger: à garder dès le retour, même si l'envoi échoue, puis à
    ///     compléter par `record` s'il réussit.
    static func changes(goodDays: Set<String>, link: DuoLink, ledger: inout Ledger, now: Date, calendar: Calendar) -> Changes {
        let kept = DuoDays.last(keptDays + 1, now: now, calendar: calendar)
        guard case .live(let snapshot, let since?) = link, snapshot.isTogether, snapshot.linkedAt != nil,
              let oldest = kept.first else { return Changes() }
        let published = snapshot.mine.goodDays
        ledger.noteZone(published: published, now: now, calendar: calendar)
        let frozenBefore = ledger.frozenBefore ?? ""
        let corrected = ledger.days.subtracting(goodDays)
        return Changes(write: goodDays.intersection(kept.filter { $0 >= since.dayKey && $0 >= frozenBefore }).subtracting(published),
                       remove: published.filter { $0 < oldest || corrected.contains($0) })
    }
}
