//
//  UndoPlateTiming.swift
//  HydroBarCore
//
//  Combien de temps une plaque « Annuler » reste affichée (journal du jour,
//  écran Aujourd'hui) : cinq secondes, dix avec VoiceOver, le temps
//  d'atteindre le bouton. Et ce qui la périme avant.
//

import Foundation

enum UndoPlateTiming {
    static let standard: TimeInterval = 5
    static let withVoiceOver: TimeInterval = 10

    static func duration(voiceOverRunning: Bool) -> TimeInterval {
        voiceOverRunning ? withVoiceOver : standard
    }
}

/// La plaque « Boisson supprimée » rend la prise par `undo()`, la dernière
/// action : dès que le journal bouge après la suppression (ajout, ou prise
/// retirée par Siri ou un autre appareil), elle en rendrait une autre.
struct DeletionPlateCheck: Equatable {
    /// Nombre de prises juste après la suppression.
    let eventCount: Int

    func stillOffers(eventCount current: Int) -> Bool { current == eventCount }
}
