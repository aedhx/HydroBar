//
//  UndoPlateTiming.swift
//  HydroBarCore
//
//  Combien de temps une plaque « Annuler » reste affichée (journal du jour,
//  écran Aujourd'hui) : cinq secondes, dix avec VoiceOver, le temps
//  d'atteindre le bouton.
//

import Foundation

enum UndoPlateTiming {
    static let standard: TimeInterval = 5
    static let withVoiceOver: TimeInterval = 10

    static func duration(voiceOverRunning: Bool) -> TimeInterval {
        voiceOverRunning ? withVoiceOver : standard
    }
}
