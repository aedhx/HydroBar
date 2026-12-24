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
    ///   - publishedHere: les jours publiés par cet appareil. Lui seul retire
    ///     un jour redevenu insuffisant : un autre n'a peut-être pas encore
    ///     reçu tout le journal.
    static func changes(goodDays: Set<String>, snapshot: DuoSnapshot, publishedHere: Set<String>,
                        now: Date, calendar: Calendar) -> Changes {
        let published = snapshot.mine.goodDays
        let kept = DuoDays.last(keptDays + 1, now: now, calendar: calendar)
        guard snapshot.isTogether, let oldest = kept.first, let firstDay = snapshot.firstDay(calendar: calendar) else { return Changes() }
        return Changes(write: goodDays.intersection(kept.filter { $0 >= firstDay }).subtracting(published),
                       remove: published.filter { $0 < oldest || (publishedHere.contains($0) && !goodDays.contains($0)) })
    }
}
