// AddWaterIntent.swift
// Target Membership: HydroBarWidget ONLY

import AppIntents
import Foundation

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

    func perform() async throws -> some IntentResult {
        guard amountMl > 0 else { return .result() }
        let now = Date()
        // asOf : un verre ajouté après minuit ne s'additionne pas au total d'hier.
        let current = AppGroupStore.read().asOf(now)
        // L'anneau montre la part comptée, comme l'app.
        let factor = drink.flatMap { chosen in current.drinks?.first { $0.id == chosen.id }?.factor } ?? 1
        let updated = HydrationSnapshot(
            currentMl: current.currentMl + amountMl * factor,
            targetMl: current.targetMl,
            unit: current.unit,
            lastUpdated: now,
            weekHistory: current.weekHistory,
            presetsMl: current.presetsMl,
            presets: current.presets,
            drinks: current.drinks,
            streak: current.streak,
            // Le thème reste celui écrit par l'app : un ajout depuis le widget
            // ne doit pas ramener l'anneau à Océan.
            ringTheme: current.ringTheme
        )
        AppGroupStore.write(updated)
        // L'heure du tap voyage avec la prise : l'app peut ne l'appliquer que
        // des heures plus tard (iPhone suspendu).
        AppGroupStore.addPendingDrink(amountMl, drinkID: drink?.id, at: now)
        AppGroupStore.postWidgetDidAddWater()
        return .result()
    }
}
