//
//  WatchCourier.swift
//  HydroBarCore
//
//  Quand la montre envoie sa file à l'iPhone, et par quel canal (spec Apple
//  Watch § 3). Chaque envoi porte toute la file : un doublon ne change rien,
//  un envoi de trop réveille l'iPhone pour rien. Pur : `PhoneLink` exécute.
//

import Foundation

struct WatchCourier {
    enum Trigger: CaseIterable {
        /// Ajout ou retrait au poignet.
        case gesture
        /// L'app est à l'écran.
        case opened
        case activated
        case reachable
        /// L'app quitte l'écran : elle peut s'endormir d'un instant à l'autre.
        case leaving
        /// État arrivé autrement que par la réponse à un message.
        case stateDelivered
    }

    /// La session au moment de décider.
    struct Link {
        let isActivated: Bool
        let isReachable: Bool
        let isOnScreen: Bool
        /// Les files confiées au système, pas encore remises à l'iPhone.
        let transfers: [WatchOutbox]
    }

    struct Sending: Equatable {
        static let nothing = Sending(message: nil, transfer: false)

        /// Numéro à rendre à `answered` ou `failed`.
        var message: Int?
        /// Remplace les transferts en attente.
        var transfer: Bool
    }

    /// Messages sans réponse ni erreur pour l'instant, et leurs gestes.
    private var messages: [Int: Set<UUID>] = [:]
    private var lastNumber = 0
    /// Une demande d'état par passage à l'écran, file ou message vide : lever
    /// de poignet, activation et iPhone joignable arrivent presque ensemble.
    private var hasAskedForState = false
    /// L'état qui a déjà fait repartir la file : il arrive souvent par deux canaux.
    private var relaunchedBy: Date?

    mutating func plan(_ trigger: Trigger, ledger: WatchLedger, link: Link) -> Sending {
        if trigger == .leaving {
            hasAskedForState = false
            // Leur réponse peut ne jamais venir : au retour, la file repart.
            messages = [:]
        }
        guard link.isActivated else { return .nothing }
        guard !ledger.outbox.commands.isEmpty else { return askForState(trigger, link: link) }

        let gestures = ledger.outbox.ids
        let isMessaged = messages.values.contains { $0.isSuperset(of: gestures) }
        let isHandedOver = link.transfers.contains { $0.ids.isSuperset(of: gestures) }
        if trigger == .stateDelivered {
            guard !isMessaged, !isHandedOver, relaunchedBy != ledger.state?.sentAt else { return .nothing }
            relaunchedBy = ledger.state?.sentAt
        }
        // Un message se perd si l'app s'endort avant qu'il parte ; un
        // transfert continue sans elle.
        let mayFallAsleep = trigger == .leaving || !link.isOnScreen
        let sendsMessage = link.isReachable && trigger != .leaving && !isMessaged
        if sendsMessage, link.isOnScreen { hasAskedForState = true }
        return Sending(message: sendsMessage ? register(gestures) : nil,
                       transfer: (mayFallAsleep || !link.isReachable) && !isHandedOver)
    }

    /// Réponse reçue, vide ou non. Vide : l'iPhone n'a rien confirmé, la file
    /// reste et attend le prochain déclencheur ; insister ne servirait à rien.
    mutating func answered(_ number: Int) {
        messages[number] = nil
    }

    /// Le message a pu arriver malgré l'erreur : le renvoyer est sans effet.
    /// Une demande d'état ratée ne réveille l'iPhone plus tard que si la montre
    /// n'a rien pour aujourd'hui.
    /// - Returns: `true` : confier la file au système.
    mutating func failed(_ number: Int, ledger: WatchLedger, link: Link, now: Date, calendar: Calendar) -> Bool {
        messages[number] = nil
        let gestures = ledger.outbox.ids
        guard link.isActivated, !gestures.isEmpty || needsState(ledger, now: now, calendar: calendar) else { return false }
        return !(Array(messages.values) + link.transfers.map(\.ids)).contains { $0.isSuperset(of: gestures) }
    }

    // MARK: - Demander l'état

    /// Une file vide demande l'état, même s'il date d'aujourd'hui : un verre
    /// noté depuis le widget de l'iPhone n'envoie rien. Par message seulement :
    /// l'iPhone hors de portée enverra son état à sa prochaine écriture.
    private mutating func askForState(_ trigger: Trigger, link: Link) -> Sending {
        guard trigger != .leaving, trigger != .stateDelivered, link.isReachable, link.isOnScreen, !hasAskedForState else { return .nothing }
        hasAskedForState = true
        return Sending(message: register([]), transfer: false)
    }

    /// Aucun état, ou celui d'un autre jour : l'objectif a pu changer depuis.
    private func needsState(_ ledger: WatchLedger, now: Date, calendar: Calendar) -> Bool {
        guard let state = ledger.state else { return true }
        return !calendar.isDate(state.snapshot.lastUpdated, inSameDayAs: now)
    }

    private mutating func register(_ gestures: Set<UUID>) -> Int {
        lastNumber += 1
        messages[lastNumber] = gestures
        return lastNumber
    }
}

/// Réessayer d'activer la session, sans insister : au plus une fois de suite
/// tant que l'app reste à l'écran, puis au passage ou au réveil suivant.
struct WatchActivation {
    private(set) var hasFailed = false
    private var hasRetriedOnScreen = false

    /// L'app arrive à l'écran.
    mutating func opened() { hasRetriedOnScreen = false }

    /// - Returns: `true` : réessayer tout de suite.
    mutating func completed(isActivated: Bool, isOnScreen: Bool) -> Bool {
        hasFailed = !isActivated
        guard hasFailed, isOnScreen, !hasRetriedOnScreen else { return false }
        hasRetriedOnScreen = true
        return true
    }

    /// - Returns: `false` : rien n'a échoué, ou l'essai est déjà en route.
    mutating func retry() -> Bool {
        defer { hasFailed = false }
        return hasFailed
    }
}

private extension WatchOutbox {
    var ids: Set<UUID> { Set(commands.map(\.id)) }
}
