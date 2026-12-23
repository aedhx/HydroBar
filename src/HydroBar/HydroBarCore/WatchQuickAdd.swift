//
//  WatchQuickAdd.swift
//  HydroBarCore
//
//  Siri et le bouton Action de la montre (spec Apple Watch § 6) : noter la
//  première touche de l'app sans l'écran, et ce qu'il faut répondre. Pur :
//  `AddFirstKeyIntent` branche.
//

import Foundation

enum WatchQuickAdd {
    /// Rien n'est noté, et la réponse le dit.
    enum Refusal: Error, Equatable {
        /// Le fichier ne se lit pas avant le premier déverrouillage de la montre.
        case locked
        /// L'iPhone n'a encore rien envoyé : les touches et l'objectif sont inconnus.
        case noState
        /// L'écran, lui, garde le geste en mémoire. Ici l'app peut disparaître
        /// sitôt la réponse donnée : ce qui n'est pas écrit n'est pas noté.
        case notSaved
    }

    /// Une demande : son heure, et l'identifiant de la prise.
    struct Request {
        /// L'heure d'un appui plus ancien ne dit plus rien de cette demande.
        private static let longestDelay: TimeInterval = 60

        let date: Date
        let id: UUID

        /// - Parameter precise: l'heure de l'appui sur le bouton Action, seul cas
        ///   où le système la donne. Elle fait l'identifiant : le même appui
        ///   exécuté deux fois reste une seule prise, jusque dans le journal de
        ///   l'iPhone. Siri ne donne rien : chaque demande est une prise.
        init(precise: Date?, now: Date) {
            guard let precise, (0...Self.longestDelay).contains(now.timeIntervalSince(precise)) else {
                date = now
                id = UUID()
                return
            }
            date = precise
            id = Self.id(of: precise)
        }

        private static func id(of press: Date) -> UUID {
            var bytes = Array("HydroBar".utf8)
            withUnsafeBytes(of: press.timeIntervalSinceReferenceDate.bitPattern.bigEndian) { bytes += $0 }
            return bytes.withUnsafeBytes { UUID(uuid: $0.loadUnaligned(as: uuid_t.self)) }
        }
    }

    struct Answer {
        let drink: WatchDrink
        let snapshot: HydrationSnapshot
        /// C'est cette prise qui a fait passer l'objectif.
        let reachesGoal: Bool
    }

    /// La quantité et la boisson de la première touche de l'app, où qu'en soit
    /// la couronne de l'écran.
    /// - Returns: la file enregistrée, et la prise.
    static func note(_ request: Request, in ledger: WatchLedger?, calendar: Calendar,
                     save: (WatchLedger) throws -> Void) throws -> (ledger: WatchLedger, drink: WatchDrink) {
        guard var edited = ledger else { throw Refusal.locked }
        guard let snapshot = edited.snapshot(at: request.date, calendar: calendar) else { throw Refusal.noState }
        let key = WatchPick().key(in: snapshot)
        let pending = PendingDrink(date: request.date, amountMl: key.ml, drinkID: key.isWater ? nil : key.drinkID, id: request.id)
        guard edited.add(ml: key.ml, drinkID: pending.drinkID, now: request.date, id: request.id) != nil,
              let drink = WatchDrink(waiting: pending, in: snapshot) else { throw Refusal.notSaved }
        do {
            try save(edited)
        } catch {
            throw Refusal.notSaved
        }
        return (edited, drink)
    }

    /// Noter d'abord : l'app peut s'arrêter pendant qu'elle attend l'iPhone.
    /// Un refus est réessayé une fois la session activée : l'état de l'iPhone
    /// a pu l'attendre.
    @MainActor
    static func run(note: () throws -> WatchDrink, connect: () async -> Void) async throws -> WatchDrink {
        if let drink = try? note() {
            await connect()
            return drink
        }
        await connect()
        return try note()
    }

    /// Calculée après l'attente : un état plus récent a pu arriver.
    static func answer(for drink: WatchDrink, in ledger: WatchLedger, at date: Date, calendar: Calendar) -> Answer? {
        guard let snapshot = ledger.snapshot(at: date, calendar: calendar) else { return nil }
        let reachesGoal = ledger.holds(drink.id)
            && GoalCelebration.justReached(previousTotalMl: snapshot.currentMl - drink.countedMl,
                                           newTotalMl: snapshot.currentMl, goalMl: snapshot.targetMl)
        return Answer(drink: drink, snapshot: snapshot, reachesGoal: reachesGoal)
    }
}
