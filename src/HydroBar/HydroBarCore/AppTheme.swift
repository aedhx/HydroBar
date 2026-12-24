//
//  AppTheme.swift
//  HydroBarCore
//
//  Le thème de l'app (spec 2026-12-24 § 1) : Verre, l'app de toujours, ou
//  Feutrine. Gratuit et propre à l'appareil : sa clé n'entre pas dans
//  `SyncedSettings.registry`. Une valeur absente ou inconnue donne le Verre.
//

import Foundation

enum AppTheme: String, CaseIterable {
    case glass, felt

    static let storageKey = "appTheme"
    /// Clé lue en Debug avant la valeur stockée (argument de lancement `-HBTheme`).
    static let debugKey = "HBTheme"

    static func effective(stored: String?) -> AppTheme {
        stored.flatMap(AppTheme.init(rawValue:)) ?? .glass
    }
}
