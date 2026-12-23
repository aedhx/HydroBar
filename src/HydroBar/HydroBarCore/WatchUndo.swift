//
//  WatchUndo.swift
//  HydroBarCore
//
//  « Annuler » sur la montre (spec Apple Watch § 4.1) : la dernière prise
//  notée, jusqu'à une heure limite. Une feuille ouverte puis fermée ne la
//  repousse pas. Pur.
//

import Foundation

struct WatchUndo: Equatable {
    let drink: UUID
    /// Sur une horloge que ni l'heure de la montre ni sa mise en veille ne décalent.
    let deadline: ContinuousClock.Instant

    init(drink: UUID, now: ContinuousClock.Instant, voiceOverRunning: Bool) {
        self.drink = drink
        deadline = now.advanced(by: .seconds(UndoPlateTiming.duration(voiceOverRunning: voiceOverRunning)))
    }

    /// Une prise supprimée depuis, au poignet ou sur l'iPhone, ne s'annule plus.
    func isOffered(at now: ContinuousClock.Instant, by ledger: WatchLedger) -> Bool {
        now < deadline && ledger.holds(drink)
    }
}

/// Une prise notée hors de l'écran, par Siri ou le bouton Action : « Annuler »
/// attend que l'écran soit visible, et ne revient pas longtemps après.
struct WatchUndoLater: Equatable {
    static let longestWait: Duration = .seconds(30)

    let drink: UUID
    let notedAt: ContinuousClock.Instant

    func undo(seenAt now: ContinuousClock.Instant, voiceOverRunning: Bool) -> WatchUndo? {
        guard notedAt.duration(to: now) <= Self.longestWait else { return nil }
        return WatchUndo(drink: drink, now: now, voiceOverRunning: voiceOverRunning)
    }
}
