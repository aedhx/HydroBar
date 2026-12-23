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

    struct Answer {
        enum Outcome {
            case added
            /// Ajoutée, et c'est elle qui a fait passer l'objectif.
            case reachedGoal
            /// Retirée pendant l'attente, au poignet ou sur l'iPhone.
            case removed
        }

        let drink: WatchDrink
        let snapshot: HydrationSnapshot
        let outcome: Outcome
    }

    /// La quantité et la boisson de la première touche de l'app, où qu'en soit
    /// la couronne de l'écran. Chaque exécution est une prise : rien ne permet
    /// de reconnaître une relance, et perdre un vrai verre serait pire.
    /// - Returns: la file enregistrée, et la prise.
    static func note(at now: Date, in ledger: WatchLedger?, calendar: Calendar,
                     save: (WatchLedger) throws -> Void) throws -> (ledger: WatchLedger, drink: WatchDrink) {
        guard var edited = ledger else { throw Refusal.locked }
        guard let snapshot = edited.snapshot(at: now, calendar: calendar) else { throw Refusal.noState }
        let key = WatchPick().key(in: snapshot)
        let drinkID = key.isWater ? nil : key.drinkID
        guard let id = edited.add(ml: key.ml, drinkID: drinkID, now: now),
              let drink = WatchDrink(waiting: PendingDrink(date: now, amountMl: key.ml, drinkID: drinkID, id: id), in: snapshot)
        else { throw Refusal.notSaved }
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
        return Answer(drink: drink, snapshot: snapshot, outcome: outcome(of: drink, in: ledger, snapshot: snapshot, at: date, calendar: calendar))
    }

    /// Une seconde demande a pu être notée pendant l'attente, et l'iPhone les
    /// avoir déjà toutes les deux : l'objectif se juge sans les prises suivantes.
    private static func outcome(of drink: WatchDrink, in ledger: WatchLedger, snapshot: HydrationSnapshot,
                                at date: Date, calendar: Calendar) -> Answer.Outcome {
        guard ledger.holds(drink.id) else {
            // Un verre de 23:59:59 confirmé après minuit : l'état du lendemain
            // ne liste plus la veille, son absence ne dit rien.
            let isListed = ledger.state.map { calendar.isDate($0.snapshot.lastUpdated, inSameDayAs: drink.date) } ?? false
            return isListed || ledger.isRemoved(drink.id) ? .removed : .added
        }
        // La plus récente d'abord.
        let later = ledger.drinks(at: date, calendar: calendar).prefix { $0.id != drink.id }
        let total = snapshot.currentMl - later.map(\.countedMl).reduce(0, +)
        let reachesGoal = GoalCelebration.justReached(previousTotalMl: total - drink.countedMl, newTotalMl: total, goalMl: snapshot.targetMl)
        return reachesGoal ? .reachedGoal : .added
    }
}
