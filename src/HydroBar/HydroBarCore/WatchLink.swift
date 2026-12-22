//
//  WatchLink.swift
//  HydroBarCore
//
//  Les messages entre l'iPhone et la montre (spec Apple Watch § 3).
//  L'iPhone envoie son état complet, la montre sa file entière : un envoi
//  perdu, doublé ou en retard ne change pas le résultat. Pur.
//

import Foundation

/// Une prise du jour telle que la montre l'affiche.
struct WatchDrink: Codable, Equatable, Identifiable {
    let id: UUID
    let date: Date
    let ml: Double
    /// Part comptée dans le total (eau : `ml`).
    let countedMl: Double
    let drinkID: String
    /// Vide pour l'eau : la montre écrit « Eau » dans sa langue.
    let name: String
    let symbol: String
    let tintHex: UInt32
}

extension WatchDrink {
    /// Une prise pas encore au journal. Même part comptée que
    /// `HydrationSnapshot.adding` : une boisson inconnue de l'instantané
    /// compte à 100 %. `nil` : la prise n'a pas d'identifiant.
    init?(waiting drink: PendingDrink, in snapshot: HydrationSnapshot) {
        guard let id = drink.id else { return nil }
        let water = SnapshotPreset.water(drink.amountMl)
        let kind = drink.drinkID.flatMap { $0 == SnapshotPreset.waterID ? nil : SnapshotDrink.lookup([$0], in: snapshot.drinks).first }
        self.init(id: id, date: drink.date, ml: drink.amountMl,
                  countedMl: drink.amountMl * (kind?.factor ?? water.factor),
                  drinkID: kind?.id ?? water.drinkID, name: kind?.name ?? water.name,
                  symbol: kind?.symbol ?? water.symbol, tintHex: kind?.tintHex ?? water.tintHex)
    }
}

/// iPhone → montre. Seul le dernier compte.
struct WatchState: Codable {
    static let currentVersion = 1

    let version: Int
    let sentAt: Date
    let snapshot: HydrationSnapshot
    /// Prises du jour, la plus récente d'abord.
    let drinks: [WatchDrink]
    /// Les derniers gestes reçus (`WatchInbox.remember`).
    let acknowledged: [UUID]

    /// La date du prochain envoi : toujours après la précédente, même si
    /// l'horloge de l'iPhone recule. Sans cela, la montre prendrait les
    /// nouveaux états pour d'anciens et les ignorerait.
    static func nextSentAt(now: Date, last: Date?) -> Date {
        last.map { max(now, $0.addingTimeInterval(0.001)) } ?? now
    }
}

/// Un geste fait au poignet. L'identifiant d'un ajout devient celui de la
/// prise ; un retrait a le sien, distinct de la prise visée.
enum WatchCommand: Codable, Equatable, Identifiable {
    case add(id: UUID, date: Date, ml: Double, drinkID: String?)
    case remove(id: UUID, drink: UUID)

    var id: UUID {
        switch self {
        case .add(let id, _, _, _), .remove(let id, _): return id
        }
    }
}

/// Montre → iPhone : tous les gestes non confirmés, dans l'ordre.
struct WatchOutbox: Codable, Equatable {
    var commands: [WatchCommand]
}

/// Dictionnaire de WatchConnectivity : une seule clé, du JSON.
enum WatchPayload {
    private static let stateKey = "state"
    private static let outboxKey = "outbox"

    static func encode(_ state: WatchState) -> [String: Any] { message(state, key: stateKey) }

    static func encode(_ outbox: WatchOutbox) -> [String: Any] { message(outbox, key: outboxKey) }

    /// `nil` : illisible, ou écrit par une version plus récente.
    static func state(from message: [String: Any]) -> WatchState? {
        guard let state: WatchState = value(in: message, key: stateKey),
              state.version <= WatchState.currentVersion else { return nil }
        return state
    }

    static func outbox(from message: [String: Any]) -> WatchOutbox? { value(in: message, key: outboxKey) }

    /// Vide si un nombre n'est pas fini : JSON ne sait pas l'écrire.
    private static func message(_ value: some Encodable, key: String) -> [String: Any] {
        guard let data = try? JSONEncoder().encode(value) else { return [:] }
        return [key: data]
    }

    private static func value<Value: Decodable>(in message: [String: Any], key: String) -> Value? {
        (message[key] as? Data).flatMap { try? JSONDecoder().decode(Value.self, from: $0) }
    }
}
