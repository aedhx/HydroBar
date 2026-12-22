// AddWaterIntent.swift
// Target Membership: HydroBarWidget ONLY

import AppIntents
import Foundation
import WidgetKit

struct AddWaterIntent: AppIntent {
    static var title: LocalizedStringResource = "Add Water"
    static var description = IntentDescription("Add water from the HydroBar widget")

    @Parameter(title: "Amount (ml)")
    var amountMl: Double

    /// Facultatif : sans boisson, c'est de l'eau.
    @Parameter(title: "Drink")
    var drink: DrinkEntity?

    init() { self.amountMl = 0 }
    init(amountMl: Double) { self.amountMl = amountMl }

    /// La touche d'un widget : son volume et sa boisson.
    init(preset: SnapshotPreset) {
        self.amountMl = preset.ml
        self.drink = preset.isWater ? nil : DrinkEntity(id: preset.drinkID, name: preset.name, symbol: preset.symbol)
    }

    /// Sur le fil principal : deux touches rapides ne lisent pas le même
    /// instantané, la seconde s'ajoute à la première.
    @MainActor
    func perform() async throws -> some IntentResult {
        let now = Date()
        guard let updated = AppGroupStore.read().adding(ml: amountMl, drinkID: drink?.id, now: now) else {
            throw WidgetTapError.amountOutOfRange
        }
        AppGroupStore.write(updated)
        // L'heure du tap voyage avec la prise : l'app peut ne l'appliquer que
        // des heures plus tard (iPhone suspendu).
        AppGroupStore.addPendingDrink(amountMl, drinkID: drink?.id, at: now)
        AppGroupStore.postWidgetDidAddWater()
        // Depuis le Centre de contrôle, rien d'autre ne redessine le widget.
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetKeys.widgetKind)
        return .result()
    }
}
