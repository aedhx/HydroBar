//
//  TipRules.swift
//  HydroBar
//
//  Les astuces au bon moment de l'iPhone (spec 2026-12-21 § 3), sans TipKit :
//  quand chaque astuce devient utile, quand elle ne l'est plus jamais, et
//  quand l'écran est assez calme pour en montrer une. TipKit (HydroBariOS)
//  ne fait qu'appliquer ces réponses.
//
//  Une prise ne dit pas d'où elle vient : `TipLedger` relève, sur cet
//  appareil, les prises faites dans l'app et l'usage du widget, de la
//  commande ou de Siri (écart 6).
//

import Foundation

/// Un instantané de l'usage, lu par les règles.
struct TipFacts: Equatable {
    /// Jours distincts avec au moins une prise.
    var daysOfUse: Int
    /// L'anneau a été fermé au moins un jour.
    var goalReachedOnce: Bool
    /// Prises ajoutées dans l'app (touches, ajout maintenu), plafonnées au seuil.
    var inAppAdds: Int
    /// Un défi a été commencé un jour.
    var challengeEverStarted: Bool
    /// Une prise est venue du widget, de la commande ou d'un intent (Siri, Raccourcis).
    var usedQuickAdd: Bool
}

enum TipRules {
    enum Kind: CaseIterable {
        /// « Votre progression sur l'écran d'accueil ».
        case widget
        /// « Envie d'un petit défi ? ».
        case challenges
        /// « Sans ouvrir l'app » : Centre de contrôle et Siri.
        case quickAdd
    }

    static let challengesMinDays = 3
    static let quickAddMinInAppAdds = 10

    /// L'astuce est utile maintenant.
    static func isEligible(_ kind: Kind, facts: TipFacts) -> Bool {
        guard !isSpent(kind, facts: facts) else { return false }
        switch kind {
        case .widget: return facts.goalReachedOnce
        case .challenges: return facts.daysOfUse >= challengesMinDays
        case .quickAdd: return facts.inAppAdds >= quickAddMinInAppAdds
        }
    }

    /// L'astuce ne sera plus jamais utile : sa fonction est déjà connue.
    static func isSpent(_ kind: Kind, facts: TipFacts) -> Bool {
        switch kind {
        case .widget, .quickAdd: return facts.usedQuickAdd
        case .challenges: return facts.challengeEverStarted
        }
    }
}

/// Ce qui se passe à l'écran au moment de montrer une astuce.
struct TipScene: Equatable {
    /// Le calme de la demande d'avis (`TodayView.isCalm`).
    var isCalm: Bool
    /// Une plaque ponctuelle ou la note de sécurité est à l'écran.
    var plateShown: Bool
    /// La dernière fête de l'objectif.
    var lastCelebration: Date?
    /// Le jour de la demande d'avis.
    var reviewAskedOn: Date?
    /// Le jour de la mention du pack Soutien.
    var supportShownOn: Date?
}

enum TipGate {
    /// Une astuce n'arrive pas pendant la fête de l'objectif ni juste après.
    static let quietAfterCelebration: TimeInterval = 60

    /// Jamais en même temps qu'autre chose (spec § 3.2, écart 7).
    static func mayShow(_ scene: TipScene, now: Date, calendar: Calendar) -> Bool {
        guard scene.isCalm, !scene.plateShown else { return false }
        if let celebration = scene.lastCelebration, now.timeIntervalSince(celebration) < quietAfterCelebration {
            return false
        }
        let busyDays = [scene.reviewAskedOn, scene.supportShownOn].compactMap { $0 }
        return !busyDays.contains { calendar.isDate($0, inSameDayAs: now) }
    }
}

/// Relevés locaux pour les astuces : jamais synchronisés (TipKit est propre à
/// chaque appareil).
enum TipLedger {
    static let inAppAddsKey = "tipsInAppAdds"
    static let usedQuickAddKey = "tipsUsedQuickAdd"
    static let challengeStartedKey = "tipsChallengeStarted"

    /// Une prise faite dans l'app. Le compte s'arrête au seuil : au-delà, il ne sert plus.
    static func noteInAppAdd(in defaults: UserDefaults = .standard) {
        let count = defaults.integer(forKey: inAppAddsKey)
        guard count < TipRules.quickAddMinInAppAdds else { return }
        defaults.set(count + 1, forKey: inAppAddsKey)
    }

    /// Une prise venue du widget, de la commande ou d'un intent.
    static func noteQuickAdd(in defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: usedQuickAddKey) else { return }
        defaults.set(true, forKey: usedQuickAddKey)
    }

    /// Un défi commencé : l'abandon efface le défi actif, pas ce drapeau.
    static func noteChallengeStarted(in defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: challengeStartedKey) else { return }
        defaults.set(true, forKey: challengeStartedKey)
    }

    /// - Parameter hasChallenge: un défi actif ou un historique non vide.
    static func facts(daysOfUse: Int, goalReachedOnce: Bool, hasChallenge: Bool,
                      in defaults: UserDefaults = .standard) -> TipFacts {
        TipFacts(daysOfUse: daysOfUse,
                 goalReachedOnce: goalReachedOnce,
                 inAppAdds: defaults.integer(forKey: inAppAddsKey),
                 challengeEverStarted: hasChallenge || defaults.bool(forKey: challengeStartedKey),
                 usedQuickAdd: defaults.bool(forKey: usedQuickAddKey))
    }
}
