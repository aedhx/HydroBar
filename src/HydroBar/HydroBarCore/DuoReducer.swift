//
//  DuoReducer.swift
//  HydroBar
//
//  « À deux » : des fiches vers l'état affiché. Le chiffre et les sept jours
//  se lisent dans le calendrier de l'appareil, à l'instant `now` : on ne
//  cherche que des jours qui existent, du lien à aujourd'hui. Une clé
//  impossible, à venir, ou d'un fuseau déjà demain ne compte donc jamais.
//

import Foundation

enum DuoReducer {
    // MARK: - Lien

    /// - Parameters:
    ///   - reading: une lecture de la zone. `nil` : iCloud a répondu, et la
    ///     zone n'existe pas. Une erreur ne conclut jamais rien.
    ///   - known: ce que l'appareil savait avant.
    static func link(after reading: Result<DuoSnapshot?, any Error>, known: DuoLink, calendar: Calendar) -> DuoLink {
        switch reading {
        case .failure:
            return known
        case .success(let snapshot?):
            // Parti depuis un autre appareil : rien à annoncer.
            if snapshot.mine.left { return .none }
            if snapshot.theirs.left || (!snapshot.isGuestThere && wasTogether(known, in: snapshot)) { return .ended }
            return .live(snapshot, since: start(of: snapshot, known: known, calendar: calendar))
        case .success(nil):
            switch known {
            case .none: return .none
            case .ended: return .ended
            // Une invitation retirée avant que quelqu'un n'entre n'est pas une fin.
            case .live(let last, _): return last.isTogether ? .ended : .none
            }
        }
    }

    /// L'invité peut sortir du partage sans écrire `left`. Sa fiche reste :
    /// le même `linkedAt` dit que c'est la même zone, et non une nouvelle
    /// invitation, faite depuis un autre appareil après l'avoir retiré.
    private static func wasTogether(_ known: DuoLink, in snapshot: DuoSnapshot) -> Bool {
        switch known {
        case .none: false
        case .live(let last, let since): last.isTogether && since != nil && since?.linkedAt == snapshot.linkedAt
        case .ended: snapshot.linkedAt != nil
        }
    }

    /// Appris une fois, le jour du lien ne suit plus les voyages. Si la fiche
    /// de l'invité manque un instant, le début connu reste.
    private static func start(of snapshot: DuoSnapshot, known: DuoLink, calendar: Calendar) -> DuoLink.Start? {
        if case .live(_, let start?) = known, start.linkedAt == snapshot.linkedAt || (snapshot.linkedAt == nil && snapshot.isGuestThere) {
            return start
        }
        return snapshot.linkedAt.map { DuoLink.Start(linkedAt: $0, dayKey: DayKey.string(for: $0, calendar: calendar)) }
    }

    // MARK: - État

    static func state(of link: DuoLink, now: Date, calendar: Calendar) -> DuoState {
        switch link {
        case .none: .none
        case .ended: .ended
        case .live(let snapshot, let since):
            snapshot.isTogether ? .together(together(snapshot, firstDay: since?.dayKey, now: now, calendar: calendar)) : .waiting
        }
    }

    private static func together(_ snapshot: DuoSnapshot, firstDay: String?, now: Date, calendar: Calendar) -> DuoTogether {
        func day(_ key: String) -> DuoTogether.Day {
            let linked = firstDay.map { $0 <= key } ?? false
            return DuoTogether.Day(dayKey: key, mine: linked && snapshot.mine.goodDays.contains(key),
                                   theirs: linked && snapshot.theirs.goodDays.contains(key))
        }
        // `yyyy-MM` : le mois grégorien d'aujourd'hui, 31 jours au plus.
        let month = DayKey.string(for: now, calendar: calendar).prefix(7)
        let thisMonth = DuoDays.last(31, now: now, calendar: calendar).filter { $0.hasPrefix(month) }.map(day)
        // `cheersAt` vient du serveur : une horloge en avance, ici ou en
        // face, ne le date pas de demain et ne bloque pas le bouton demain.
        func isToday(_ date: Date?) -> Bool { date.map { calendar.isDate($0, inSameDayAs: now) } ?? false }
        return DuoTogether(myName: DuoName.cleaned(snapshot.mine.name),
                           theirName: DuoName.cleaned(snapshot.theirs.name),
                           goodDaysThisMonth: thisMonth.filter { $0.mine && $0.theirs }.count,
                           recentDays: DuoDays.last(StreakEngine.recentDayCount, now: now, calendar: calendar).map(day),
                           cheersSentToday: isToday(snapshot.mine.cheersAt),
                           cheersReceivedToday: isToday(snapshot.theirs.cheersAt))
    }

    // MARK: - Accepter une invitation

    enum Acceptance: Equatable {
        case accept
        /// Notre invitation, où il n'y a personne, est à supprimer d'abord.
        case acceptAfterDroppingOwn
        case refusedOwnInvitation
        case refusedAlreadyTogether
    }

    /// - Parameter snapshot: une lecture réussie et toute fraîche, `nil` sans
    ///   zone. Quelqu'un a pu entrer depuis la dernière.
    static func acceptance(isOwnInvitation: Bool, snapshot: DuoSnapshot?) -> Acceptance {
        if isOwnInvitation { return .refusedOwnInvitation }
        guard let snapshot else { return .accept }
        if snapshot.isTogether { return .refusedAlreadyTogether }
        return snapshot.role == .owner ? .acceptAfterDroppingOwn : .accept
    }
}
