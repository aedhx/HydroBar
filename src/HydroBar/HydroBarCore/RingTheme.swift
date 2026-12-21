//
//  RingTheme.swift
//  HydroBarCore
//
//  Couleurs de l'anneau et de l'eau (pack Soutien, spec § 5.1). Données
//  pures en hexadécimal 0xRRGGBB : la conversion en Color vit côté
//  interface. Ce fichier est aussi compilé dans le widget iPhone.
//  Valeurs brutes stockées dans les préférences : ne jamais les renommer.
//

import Foundation

enum RingTheme: String, CaseIterable, Codable {
    case ocean, lagoon, amber, coral, violet

    struct Palette: Equatable {
        let water: UInt32
        let waterLight: UInt32
        let goal: UInt32
        let goalLight: UInt32
    }

    var palette: Palette {
        switch self {
        case .ocean:  return Palette(water: 0x0a84ff, waterLight: 0x64d2ff, goal: 0x30d158, goalLight: 0x66d4cf)
        case .lagoon: return Palette(water: 0x00a3a3, waterLight: 0x5ee6d8, goal: 0x7ed957, goalLight: 0xc5f27a)
        case .amber:  return Palette(water: 0xff9f0a, waterLight: 0xffd166, goal: 0x30d158, goalLight: 0x9be15d)
        case .coral:  return Palette(water: 0xff6b5a, waterLight: 0xffb199, goal: 0xffd60a, goalLight: 0xffe680)
        case .violet: return Palette(water: 0x8e5cf6, waterLight: 0xc4a7ff, goal: 0xff7ad9, goalLight: 0xffc2ec)
        }
    }

    var isFree: Bool { self == .ocean }
    static let defaultItem = RingTheme.ocean

    init(storedValue: String?) {
        self = storedValue.flatMap(RingTheme.init(rawValue:)) ?? .defaultItem
    }
}
