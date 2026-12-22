//
//  WatchLedger.swift
//  HydroBarCore
//
//  Ce que la montre sait : le dernier état reçu de l'iPhone, et ses gestes
//  pas encore confirmés. L'affichage est l'un corrigé par les autres. Pur :
//  l'app de la montre l'enregistre après chaque changement.
//

import Foundation

struct WatchLedger: Codable {
    private(set) var state: WatchState?
    private(set) var outbox = WatchOutbox(commands: [])

    // MARK: - Recevoir

    /// Un état plus ancien que le courant est ignoré, mais ses confirmations
    /// comptent toujours : le courant les contient déjà. Les deux dates viennent
    /// de l'iPhone (`WatchState.nextSentAt`), jamais de l'horloge de la montre.
    mutating func receive(_ received: WatchState) {
        confirm(Set(received.acknowledged))
        if let state, received.sentAt < state.sentAt { return }
        state = received
    }

    /// Un retrait confirmé emporte aussi son ajout, envoyé avant lui dans la
    /// même file : la confirmation de l'ajout a pu sortir de la liste.
    private mutating func confirm(_ acknowledged: Set<UUID>) {
        let settled = Set(outbox.commands.compactMap { command -> UUID? in
            guard case .remove(let id, let drink) = command, acknowledged.contains(id) else { return nil }
            return drink
        })
        outbox.commands.removeAll { command in
            if case .add(let id, _, _, _) = command, settled.contains(id) { return true }
            return acknowledged.contains(command.id)
        }
    }

    // MARK: - Gestes

    /// - Returns: l'identifiant de la prise ; `nil` sans état reçu, ou volume refusé.
    mutating func add(ml: Double, drinkID: String?, now: Date) -> UUID? {
        guard state != nil, WatchInbox.isValid(ml: ml) else { return nil }
        let id = UUID()
        outbox.commands.append(.add(id: id, date: now, ml: ml, drinkID: drinkID))
        return id
    }

    /// Sans effet si un retrait de cette prise attend déjà. Un ajout encore en
    /// file y reste : l'iPhone l'a peut-être déjà reçu. Une prise absente de
    /// l'état part aussi : passé minuit, il ne liste plus le verre d'hier soir.
    mutating func remove(drink: UUID) {
        guard !removed.contains(drink) else { return }
        outbox.commands.append(.remove(id: UUID(), drink: drink))
    }

    // MARK: - Affichage

    /// Le jour de `date` : l'état reçu, moins les prises retirées, plus celles
    /// en file. `nil` tant que l'iPhone n'a rien envoyé.
    func snapshot(at date: Date, calendar: Calendar) -> HydrationSnapshot? {
        guard let state else { return nil }
        let base = state.snapshot.asOf(date, calendar: calendar)
        var shown = base
        // Le total reçu compte toutes les prises de l'état, même datées de la
        // veille dans un autre fuseau. Passé minuit, il est remis à zéro.
        let isCurrent = calendar.isDate(base.lastUpdated, inSameDayAs: date)
        let taken = isCurrent ? state.drinks.filter { removed.contains($0.id) } : []
        if !taken.isEmpty {
            shown = shown.withTotal(max(0, shown.currentMl - taken.map(\.countedMl).reduce(0, +)), on: date, calendar: calendar)
        }
        for drink in shownAdds(on: date, calendar: calendar) {
            shown = shown.adding(ml: drink.amountMl, drinkID: drink.drinkID, now: date, calendar: calendar) ?? shown
        }
        // La montre n'a pas les jours passés : après un retrait, elle ne
        // recalcule pas la série, l'iPhone le fera.
        if !taken.isEmpty { shown.streak = base.streak }
        return shown
    }

    /// Les prises du jour de `date`, gestes en file compris, la plus récente d'abord.
    func drinks(at date: Date, calendar: Calendar) -> [WatchDrink] {
        guard let state else { return [] }
        let received = state.drinks.filter { !removed.contains($0.id) && calendar.isDate($0.date, inSameDayAs: date) }
        let queued = shownAdds(on: date, calendar: calendar).reversed().map { watchDrink($0, in: state.snapshot) }
        return (queued + received).sorted { $0.date > $1.date }
    }

    /// Prise notée au poignet que l'iPhone n'a pas encore.
    func isWaiting(_ drink: UUID) -> Bool {
        !isInState(drink) && queuedAdds.contains { $0.id == drink }
    }

    // MARK: - File

    private var queuedAdds: [PendingDrink] {
        outbox.commands.compactMap { command in
            guard case .add(let id, let date, let ml, let drinkID) = command else { return nil }
            return PendingDrink(date: date, amountMl: ml, drinkID: drinkID, id: id)
        }
    }

    private var removed: Set<UUID> {
        Set(outbox.commands.compactMap { command in
            guard case .remove(_, let drink) = command else { return nil }
            return drink
        })
    }

    private func isInState(_ drink: UUID) -> Bool {
        state?.drinks.contains { $0.id == drink } ?? false
    }

    /// Les ajouts en file à montrer ce jour-là : ni retirés, ni déjà dans l'état.
    private func shownAdds(on date: Date, calendar: Calendar) -> [PendingDrink] {
        let removed = removed
        return queuedAdds.filter { drink in
            guard let id = drink.id else { return false }
            return calendar.isDate(drink.date, inSameDayAs: date) && !removed.contains(id) && !isInState(id)
        }
    }

    /// Même part comptée que `HydrationSnapshot.adding` : une boisson inconnue
    /// de l'instantané compte à 100 %.
    private func watchDrink(_ drink: PendingDrink, in snapshot: HydrationSnapshot) -> WatchDrink {
        let water = SnapshotPreset.water(drink.amountMl)
        let kind = drink.drinkID.flatMap { $0 == SnapshotPreset.waterID ? nil : SnapshotDrink.lookup([$0], in: snapshot.drinks).first }
        return WatchDrink(id: drink.id ?? UUID(), date: drink.date, ml: drink.amountMl,
                          countedMl: drink.amountMl * (kind?.factor ?? water.factor),
                          drinkID: kind?.id ?? water.drinkID, name: kind?.name ?? water.name,
                          symbol: kind?.symbol ?? water.symbol, tintHex: kind?.tintHex ?? water.tintHex)
    }
}

extension WatchLedger {
    /// Un état enregistré illisible se redemande à l'iPhone ; la file, elle,
    /// n'existe qu'ici.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(state: try? container.decode(WatchState.self, forKey: .state),
                  outbox: try container.decode(WatchOutbox.self, forKey: .outbox))
    }
}

private extension HydrationSnapshot {
    /// Le même instantané avec un autre total du jour ; la case du jour le suit.
    func withTotal(_ total: Double, on date: Date, calendar: Calendar) -> HydrationSnapshot {
        var week = weekHistory.filter { !calendar.isDate($0.date, inSameDayAs: date) }
        week.append(HistoryEntrySnapshot(date: calendar.startOfDay(for: date), amountMl: total, targetMl: targetMl))
        return HydrationSnapshot(currentMl: total, targetMl: targetMl, unit: unit, lastUpdated: lastUpdated,
                                 weekHistory: Array(week.suffix(7)), presetsMl: presetsMl, presets: presets,
                                 drinks: drinks, streak: streak, ringTheme: ringTheme, estimatedMl: estimatedMl)
    }
}
