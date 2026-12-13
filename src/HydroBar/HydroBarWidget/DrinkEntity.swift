// DrinkEntity.swift
// Target Membership: les deux widgets (dossier HydroBarWidget)
//
// Le paramètre « Boisson » d'AddWaterIntent (spec § 3.5). Le widget ne voit
// pas le journal : il lit les boissons dans l'instantané écrit par l'app.

import AppIntents
import SwiftUI

struct DrinkEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Drink"
    static var defaultQuery = DrinkEntityQuery()

    let id: String
    let name: String
    let symbol: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", image: .init(systemName: symbol))
    }

    init(id: String, name: String, symbol: String) {
        self.id = id
        self.name = name
        self.symbol = symbol
    }

    init(_ drink: SnapshotDrink) {
        self.init(id: drink.id, name: drink.name, symbol: drink.symbol)
    }
}

struct DrinkEntityQuery: EntityQuery {
    func entities(for identifiers: [DrinkEntity.ID]) async throws -> [DrinkEntity] {
        SnapshotDrink.lookup(identifiers, in: AppGroupStore.read().drinks).map(DrinkEntity.init)
    }

    func suggestedEntities() async throws -> [DrinkEntity] {
        Self.all()
    }

    static func all() -> [DrinkEntity] {
        (AppGroupStore.read().drinks ?? []).map(DrinkEntity.init)
    }
}

/// Teinte d'une boisson à partir de sa valeur RGB.
func widgetTint(_ hex: UInt32) -> Color {
    Color(.sRGB,
          red: Double((hex >> 16) & 0xff) / 255,
          green: Double((hex >> 8) & 0xff) / 255,
          blue: Double(hex & 0xff) / 255)
}
