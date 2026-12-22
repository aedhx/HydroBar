//
//  MenuBarIconStyle.swift
//  HydroBar
//
//  Styles de l'icône de la barre de menu. Compilé aussi sur iPhone, où le
//  réglage existe dans le manager sans être affiché.
//

import Foundation

enum MenuBarIconStyle: String, CaseIterable, Codable {
    // Valeurs brutes stockées dans les préférences : ne pas les traduire ni
    // les renommer. L'affichage passe par `localizedName`.
    case pieRing = "Pie Ring"
    case percentage = "Percentage"
    case drop = "Drop"
    case gauge = "Gauge"

    var localizedName: String {
        switch self {
        case .pieRing:    return String(localized: "Pie Ring", comment: "Menu bar icon style: progress ring")
        case .percentage: return String(localized: "Percentage", comment: "Menu bar icon style: percentage text")
        case .drop:       return String(localized: "Drop", comment: "Menu bar icon style: water drop that fills up (Support pack)")
        case .gauge:      return String(localized: "Gauge", comment: "Menu bar icon style: vertical gauge that fills up (Support pack)")
        }
    }
}

extension MenuBarIconStyle: PackItem {
    var isFree: Bool { self == .pieRing || self == .percentage }
    static let defaultItem = MenuBarIconStyle.pieRing
}
