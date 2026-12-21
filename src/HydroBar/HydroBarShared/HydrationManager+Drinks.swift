//
//  HydrationManager+Drinks.swift
//  HydroBar
//
//  Boissons et touches typées (spec § 3) : la logique vit ici, les réglages
//  (@AppStorage) restent dans la classe.
//

import Foundation

extension HydrationManager {

    // MARK: - Boissons

    /// Boissons perso, archivées comprises.
    var customDrinks: [DrinkKind] { log.customDrinks }

    /// Boissons intégrées masquées. L'eau ne se masque pas.
    var hiddenDrinks: Set<String> {
        get {
            guard let data = hiddenDrinksRaw.data(using: .utf8),
                  let ids = try? JSONDecoder().decode([String].self, from: data)
            else { return [] }
            return Set(ids).subtracting([DrinkCatalog.waterID])
        }
        set {
            objectWillChange.send()
            let ids = newValue.subtracting([DrinkCatalog.waterID]).sorted()
            hiddenDrinksRaw = (try? String(data: JSONEncoder().encode(ids), encoding: .utf8)) ?? "[]"
            syncToAppGroup()
        }
    }

    /// Les pastilles : intégrées non masquées, puis perso non archivées.
    var visibleDrinks: [DrinkKind] {
        DrinkCatalog.visible(custom: log.customDrinks, hidden: hiddenDrinks)
    }

    /// La liste complète du choix « Toutes… ».
    var selectableDrinks: [DrinkKind] {
        DrinkCatalog.selectable(custom: log.customDrinks)
    }

    func drink(withID id: String?) -> DrinkKind {
        DrinkCatalog.resolve(id, custom: log.customDrinks)
    }

    func drinkName(_ drink: DrinkKind) -> String {
        DrinkCatalog.displayName(drink)
    }

    /// Crée ou modifie une boisson perso.
    @discardableResult
    func saveCustomDrink(_ drink: DrinkKind) -> DrinkKind? {
        guard let saved = journal.saveCustomDrink(drink) else { return nil }
        publishJournal()
        syncToAppGroup()
        return saved
    }

    /// Archive une boisson perso. Les touches qui la portaient reviennent à
    /// l'eau, au même volume, et c'est écrit ; les autres touches restent
    /// telles qu'écrites (`storedQuickPresets`).
    func archiveCustomDrink(id: String) {
        guard journal.archiveCustomDrink(id: id) != nil else { return }
        publishJournal()
        let stored = storedQuickPresets
        let presets = QuickPresetStorage.archiving(id, in: stored)
        if presets != stored {
            quickPresets = presets
        } else {
            // Aucune touche ne la portait : seuls le widget et les boutons
            // des notifications (pastilles) la perdent.
            refreshNotificationCategories()
            syncToAppGroup()
        }
    }

    // MARK: - Touches typées

    /// Ajoute la boisson d'une touche.
    @discardableResult
    func add(_ preset: QuickPreset) -> IntakeEvent? {
        addDrink(amount: preset.ml, drink: drink(withID: preset.drinkID))
    }

    /// Les touches telles qu'écrites, sans le retour à l'eau des boissons
    /// archivées ou inconnues : c'est cette liste qu'on modifie, pour ne pas
    /// réécrire en eau la touche d'une boisson qui n'est pas encore arrivée.
    var storedQuickPresets: [QuickPreset] {
        QuickPresetStorage.load(quickRaw: quickPresetsRaw,
                                legacyRaw: UserDefaults.standard.string(forKey: QuickPresetStorage.legacyKey))
    }

    func setPresetVolume(_ ml: Double, at index: Int) {
        guard let presets = QuickPresetStorage.settingVolume(ml, at: index, in: storedQuickPresets) else { return }
        quickPresets = presets
    }

    func setPresetDrink(_ drinkID: String, at index: Int) {
        guard let presets = QuickPresetStorage.settingDrink(drinkID, at: index, in: storedQuickPresets) else { return }
        quickPresets = presets
    }

    /// « 25 cl » pour l'eau, « 25 cl · Café » sinon.
    func presetTitle(_ preset: QuickPreset) -> String {
        let amount = displayValue(for: preset.ml)
        guard !preset.isWater else { return amount }
        return String(format: String(localized: "%1$@ · %2$@",
                                     comment: "A key: the amount, then the drink name"),
                      amount, drinkName(drink(withID: preset.drinkID)))
    }

    /// Recopie une fois les anciens volumes (`presetsMl`) en touches d'eau,
    /// sans toucher à l'ancienne clé.
    func migrateLegacyPresetsIfNeeded() {
        guard let raw = QuickPresetStorage.migratedRaw(quickRaw: quickPresetsRaw, defaults: .standard) else { return }
        quickPresetsRaw = raw
    }

    /// Boisson de la touche `index`, l'eau si l'index n'existe plus.
    func presetDrinkID(at index: Int) -> String {
        let presets = quickPresets
        return presets.indices.contains(index) ? presets[index].drinkID : DrinkCatalog.waterID
    }

    // MARK: - Journal

    /// « +25 cl » pour l'eau, « +25 cl · compte 20 cl » pour une autre boisson.
    /// Une boisson comptée à 100 % (eau gazeuse) ne répète pas le volume :
    /// l'icône dit déjà la boisson.
    func logAmountText(for event: IntakeEvent) -> String {
        let volume = "+" + displayValue(for: event.amountMl)
        guard event.drinkID != nil, event.hydratedMl != event.amountMl else { return volume }
        return String(format: String(localized: "%1$@ · counts %2$@",
                                     comment: "Log row for a non-water drink: volume drunk, then the part counted toward the goal"),
                      volume, displayValue(for: event.hydratedMl))
    }

    #if DEBUG
    /// `-HBDrinks demo|year|shots` : journal de démonstration pour les captures
    /// (deux semaines, ou un an pour le tableau de bord). Il n'est pas écrit
    /// tout de suite, mais la prochaine prise l'écrira : simulateur seulement.
    func applyDrinkDemoIfRequested() {
        let demo: IntakeLog
        switch UserDefaults.standard.string(forKey: "HBDrinks") {
        case "demo": demo = DrinkDemo.log(now: Date(), calendar: .current)
        case "year":
            // Même objectif rond que `shots` (64 oz en onces) : `year` seul est reproductible.
            var year = DrinkDemo.yearLog(now: Date(), calendar: .current)
            year.setGoal(DrinkDemo.shotsGoalMl(unit: selectedUnit), on: Date(), calendar: .current,
                         setAt: DayGoal.unknownDate)
            demo = year
        case "shots":
            let now = Date()
            let anchor = DrinkDemo.anchor(arguments: UserDefaults.standard.string(forKey: "HBDrinksAt"),
                                          now: now, calendar: .current) ?? now
            demo = DrinkDemo.shotsLog(now: now, anchor: min(anchor, now), calendar: .current, unit: selectedUnit)
        default: return
        }
        // Captures : objectif et touches rondes dans l'unité (réglages du simulateur).
        // Avant le journal : fixer l'objectif écrit le journal (`goalDidChange`), ce
        // qui sauverait la démo ; le journal de démonstration, lui, n'est jamais écrit.
        if ["shots", "year"].contains(UserDefaults.standard.string(forKey: "HBDrinks")) {
            defaultTargetMl = DrinkDemo.shotsGoalMl(unit: selectedUnit)
            quickPresets = DrinkDemo.shotsPresets(unit: selectedUnit)
        }
        journal.replaceLog(demo, persist: false)
        publishJournal()
    }
    #endif

    /// « Maintenant » pour l'allure (repère de l'anneau, « Dans les temps ») et
    /// l'heure proposée par le formulaire de boisson oubliée : l'heure réelle,
    /// sauf en Debug avec `-HBDrinks shots -HBDrinksAt HH:mm`, où elle suit
    /// l'heure figée de la barre d'état des captures (`DrinkDemo.displayedNow`).
    var displayedNow: Date {
        #if DEBUG
        DrinkDemo.displayedNow(mode: UserDefaults.standard.string(forKey: "HBDrinks"),
                               anchorArgument: UserDefaults.standard.string(forKey: "HBDrinksAt"),
                               now: Date(), calendar: .current)
        #else
        Date()
        #endif
    }

    // MARK: - Instantané du widget

    func snapshotPreset(_ preset: QuickPreset) -> SnapshotPreset {
        let drink = drink(withID: preset.drinkID)
        return SnapshotPreset(ml: preset.ml, drinkID: drink.id, name: drinkName(drink), symbol: drink.symbol,
                              tintHex: DrinkPalette.tint(at: drink.tint).hex, factor: drink.factor)
    }

    /// Les boissons qu'une touche peut porter (suggestions) : visibles, non archivées.
    var allowedPresetDrinkIDs: Set<String> { Set(visibleDrinks.map(\.id)) }

    /// Boissons visibles, puis celles des touches qui seraient masquées.
    var snapshotDrinks: [SnapshotDrink] {
        var drinks = visibleDrinks
        for preset in quickPresets where !drinks.contains(where: { $0.id == preset.drinkID }) {
            drinks.append(drink(withID: preset.drinkID))
        }
        return drinks.map { drink in
            SnapshotDrink(id: drink.id, name: drinkName(drink), symbol: drink.symbol,
                          tintHex: DrinkPalette.tint(at: drink.tint).hex, factor: drink.factor)
        }
    }
}
