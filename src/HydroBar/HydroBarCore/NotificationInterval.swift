//
//  NotificationInterval.swift
//  HydroBarCore
//
//  Intervalle des rappels choisi dans les réglages. Les valeurs brutes sont
//  stockées dans les préférences : ne pas les renommer.
//

import Foundation

enum NotificationInterval: String, CaseIterable {
    case thirtyMinutes = "30 min"
    case twoHours = "2 h"
    case custom = "Perso"

    var localizedString: String {
        switch self {
        case .thirtyMinutes:
            return String(localized: "30 min", comment: "30 minutes notification interval")
        case .twoHours:
            return String(localized: "2 h", comment: "2 hours notification interval")
        case .custom:
            return String(localized: "Custom", comment: "Custom notification interval")
        }
    }
}
