//
//  WatchHost.swift
//  HydroBar
//
//  Ce que l'iPhone fait de la file de la montre, et l'état qu'il lui rend
//  (spec Apple Watch § 3), séparé de `HydrationManager` pour être testé avec
//  un vrai journal sans faire tourner le manager de l'app.
//

import Foundation

/// Clés UserDefaults, sur l'iPhone seulement, jamais synchronisées.
enum WatchLinkKeys {
    /// Les derniers gestes reçus (`WatchInbox.remember`).
    static let acknowledged = "watch.acknowledged"
    /// Date du dernier état construit, pour tous les envois.
    static let lastSentAt = "watch.lastSentAt"
    /// Ce que la complication montre déjà (`WatchComplicationMark`).
    static let complicationMark = "watch.complicationMark"
}

protocol WatchHost: JournalHost {
    var watchDefaults: UserDefaults { get }
    /// L'accueil de l'iPhone n'a plus lieu d'être.
    var onboardingIsSettled: Bool { get }
    /// Ce que l'iPhone affiche, appui long en cours compris, sans les prises
    /// qui attendent dans la file.
    func shownSnapshot(now: Date) -> HydrationSnapshot
    /// Une écriture différée de l'instantané attend son délai.
    var hasPendingWrites: Bool { get }
    /// Comme `applyPendingWidgetDrinks()`, pour des prises venues de la montre.
    @discardableResult func applyPendingWatchDrinks() -> Bool
    func removeEvent(id: UUID)
    func flushPendingWrites()
}

extension WatchHost {
    /// Avant l'accueil, un verre de la montre ferait croire l'app déjà réglée,
    /// et l'accueil ne s'ouvrirait plus. Une montre déjà servie le reste, même
    /// si le journal se vide.
    private var answersWatch: Bool {
        onboardingIsSettled || watchDefaults.object(forKey: WatchLinkKeys.lastSentAt) != nil
    }

    /// Applique la file de la montre. Chaque étape est écrite avant la
    /// suivante, les confirmations en dernier : l'app peut s'arrêter n'importe
    /// où, la montre renvoie sa file et rien n'est perdu ni compté deux fois.
    /// - Returns: l'état à répondre ; `nil` : rien n'est confirmé, la montre
    ///   renverra. Accueil à faire : rien n'est noté non plus.
    func applyWatchOutbox(_ outbox: WatchOutbox, now: Date = Date()) -> WatchState? {
        prepareForOutsideAction()
        guard answersWatch, !journal.isReadOnly else { return nil }
        let queue = pendingDrinks
        // Lus avant d'y ajouter les gestes de cette file : `plan` les croirait déjà faits.
        let acknowledged = (watchDefaults.stringArray(forKey: WatchLinkKeys.acknowledged) ?? []).compactMap(UUID.init)
        let plan = WatchInbox.plan(outbox,
                                   known: Set(journal.log.events.map(\.id)).union(queue.waiting.compactMap(\.id)),
                                   deleted: Set(journal.log.deletedIDs.keys.compactMap(UUID.init)),
                                   acknowledged: Set(acknowledged))
        if !plan.adds.isEmpty {
            plan.adds.forEach(queue.enqueue)
            applyPendingWatchDrinks()
        }
        for id in plan.removes where !queue.remove(id: id) { removeEvent(id: id) }

        // Un verre seulement en mémoire (disque plein) ne se confirme pas : la
        // montre en a alors la seule copie durable.
        if !journal.isSaved { journal.save() }
        guard journal.isSaved else { return nil }
        // Une file plus longue que la limite reste confirmée en entier.
        let confirmed = WatchInbox.remember(plan.acknowledged, in: acknowledged, limit: max(200, plan.acknowledged.count))
        watchDefaults.set(confirmed.map(\.uuidString), forKey: WatchLinkKeys.acknowledged)
        // Une file vide ou répétée ne recharge pas les widgets pour rien.
        if !plan.adds.isEmpty || !plan.removes.isEmpty || hasPendingWrites { flushPendingWrites() }
        return watchState(now: now)
    }

    /// L'état complet pour la montre. Le total et la liste sont lus au même
    /// instant : la montre retranche du total les prises qu'elle retire.
    /// - Returns: `nil` : journal illisible, il paraîtrait vide ; ou accueil à
    ///   faire, l'objectif serait celui par défaut.
    func watchState(now: Date = Date()) -> WatchState? {
        guard answersWatch, !journal.isUnavailable else { return nil }
        rollOverIfNewDay()
        let calendar = journal.calendar
        // Journal en lecture seule : comme pour le widget, la file ne compte pas.
        let waiting = journal.isReadOnly ? [] : pendingDrinks.waiting
        // Le total du journal : un appui long en cours n'est pas encore une prise.
        let snapshot = shownSnapshot(now: now)
            .withTotal(journal.log.total(on: now, calendar: calendar), on: now, calendar: calendar)
            .counting(waiting, now: now, calendar: calendar)
        let logged = journal.log.events(on: now, calendar: calendar).map { watchDrink($0) }
        let queued = waiting.compactMap { countedDrink($0, in: snapshot, now: now, calendar: calendar) }

        let sentAt = WatchState.nextSentAt(now: now, last: watchDefaults.object(forKey: WatchLinkKeys.lastSentAt) as? Date)
        watchDefaults.set(sentAt, forKey: WatchLinkKeys.lastSentAt)
        return WatchState(version: WatchState.currentVersion, sentAt: sentAt, snapshot: snapshot,
                          drinks: (logged + queued).sorted { $0.date > $1.date },
                          acknowledged: (watchDefaults.stringArray(forKey: WatchLinkKeys.acknowledged) ?? []).compactMap(UUID.init))
    }

    private func watchDrink(_ event: IntakeEvent) -> WatchDrink {
        let kind = DrinkCatalog.resolve(event.drinkID, custom: journal.log.customDrinks)
        return WatchDrink(id: event.id, date: event.date, ml: event.amountMl, countedMl: event.hydratedMl,
                          drinkID: kind.id, name: kind.id == DrinkCatalog.waterID ? "" : DrinkCatalog.displayName(kind),
                          symbol: kind.symbol, tintHex: DrinkPalette.tint(at: kind.tint).hex)
    }

    /// Une prise en attente, si `HydrationSnapshot.counting` l'a comptée dans
    /// le total : du jour, sans niveau de gourde, d'une quantité acceptée.
    private func countedDrink(_ drink: PendingDrink, in snapshot: HydrationSnapshot, now: Date, calendar: Calendar) -> WatchDrink? {
        let date = min(drink.date, now)
        guard drink.bottle == nil, WatchInbox.isValid(ml: drink.amountMl), calendar.isDate(date, inSameDayAs: now) else { return nil }
        return WatchDrink(waiting: PendingDrink(date: date, amountMl: drink.amountMl, drinkID: drink.drinkID, id: drink.id), in: snapshot)
    }
}
