//
//  WatchInbox.swift
//  HydroBarCore
//
//  Côté iPhone : quoi faire de la file reçue de la montre. Chaque envoi porte
//  toute la file, et un ancien envoi peut arriver après un plus récent : un
//  geste n'a d'effet qu'une fois, et il est confirmé à chaque fois. Pur.
//

import Foundation

enum WatchInbox {
    struct Plan: Equatable {
        var adds: [PendingDrink]
        var removes: [UUID]
        /// Tous les gestes de la file, avec ou sans effet.
        var acknowledged: [UUID]
    }

    static func isValid(ml: Double) -> Bool {
        ml.isFinite && ml > 0 && ml <= HydrationSnapshot.maxTapMl
    }

    /// - Parameters:
    ///   - known: prises du journal, et celles qui attendent encore dans la file des widgets.
    ///   - deleted: prises supprimées.
    ///   - acknowledged: gestes déjà confirmés (`remember`). Un verre ajouté puis
    ///     retiré dans la même file n'est ni connu ni supprimé : c'est ce qui
    ///     empêche un ancien envoi de le ramener.
    static func plan(_ outbox: WatchOutbox, known: Set<UUID>, deleted: Set<UUID>, acknowledged: Set<UUID>) -> Plan {
        let removedHere = Set(outbox.commands.compactMap { command -> UUID? in
            guard case .remove(_, let drink) = command else { return nil }
            return drink
        })
        let settled = known.union(deleted).union(acknowledged).union(removedHere)
        var plan = Plan(adds: [], removes: [], acknowledged: [])
        var received = Set<UUID>()
        for command in outbox.commands where received.insert(command.id).inserted {
            plan.acknowledged.append(command.id)
            switch command {
            case .add(let id, let date, let ml, let drinkID):
                guard isValid(ml: ml), !settled.contains(id) else { continue }
                plan.adds.append(PendingDrink(date: date, amountMl: ml, drinkID: drinkID, id: id))
            case .remove(let id, let drink):
                guard known.contains(drink), !acknowledged.contains(id), !plan.removes.contains(drink) else { continue }
                plan.removes.append(drink)
            }
        }
        return plan
    }

    /// Les derniers gestes reçus, les plus récents à la fin, `limit` au plus.
    /// Un geste reçu de nouveau repasse à la fin : la montre attend encore sa
    /// confirmation.
    static func remember(_ new: [UUID], in old: [UUID], limit: Int = 200) -> [UUID] {
        var seen = Set<UUID>()
        let latestFirst = (old + new).reversed().filter { seen.insert($0).inserted }
        return latestFirst.prefix(max(limit, 0)).reversed()
    }
}
