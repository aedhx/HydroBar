//
//  WallpaperStyle.swift
//  HydroBarCore
//
//  Fonds d'écran de l'app iPhone (spec § 5.2). Les couleurs vivent dans
//  HydroBarBrand. Fichier à part : le widget compile HydroBarBrand, donc
//  il doit voir ce type (la conformité PackItem reste dans SupportPack).
//

import Foundation

enum WallpaperStyle: String, CaseIterable, Codable {
    case origin, night, aurora, lagoon

    var isFree: Bool { self == .origin }
    static let defaultItem = WallpaperStyle.origin

    init(storedValue: String?) {
        self = storedValue.flatMap(WallpaperStyle.init(rawValue:)) ?? .defaultItem
    }
}
