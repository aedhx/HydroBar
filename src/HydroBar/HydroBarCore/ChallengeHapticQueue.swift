//
//  ChallengeHapticQueue.swift
//  HydroBar
//
//  La double tape du jour de défi réussi ne tombe plus sur le médaillon de
//  jalon (spec Accueil « Et aussi » § 7 c) : si un médaillon attend ou est à
//  l'écran, elle attend sa fermeture, puis joue un court instant après. Pur :
//  la vue dit quand le jour est réussi et quand le médaillon change, la file
//  répond par un délai ou par rien.
//

import Foundation

struct ChallengeHapticQueue: Equatable {
    /// Après le versement haptique de la prise qui valide le jour.
    static let afterPour: TimeInterval = 1.1
    /// Après la fermeture du médaillon.
    static let afterMilestone: TimeInterval = 0.6

    /// Une double tape attend la fermeture du médaillon.
    private(set) var isOwed = false

    /// Le jour du défi vient d'être réussi.
    /// - Returns: le délai avant de jouer, ou `nil` si elle attend le médaillon.
    mutating func challengeDayReached(milestoneActive: Bool) -> TimeInterval? {
        guard !milestoneActive else {
            isOwed = true
            return nil
        }
        return Self.afterPour
    }

    /// Un médaillon s'annonce ou se ferme.
    /// - Returns: le délai avant de jouer la double tape due, ou `nil`.
    mutating func milestoneChanged(active: Bool) -> TimeInterval? {
        guard isOwed, !active else { return nil }
        isOwed = false
        return Self.afterMilestone
    }

    /// Au moment de jouer : un médaillon arrivé entre-temps reprend la main.
    /// - Returns: `true` s'il faut jouer maintenant.
    mutating func shouldPlay(milestoneActive: Bool) -> Bool {
        guard !milestoneActive else {
            isOwed = true
            return false
        }
        return true
    }
}
