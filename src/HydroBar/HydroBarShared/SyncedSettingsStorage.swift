//
//  SyncedSettingsStorage.swift
//  HydroBar
//
//  Relecture des réglages reçus par la synchro. `@AppStorage` hors d'une
//  vue garde en mémoire la dernière valeur qu'il a écrite : une valeur posée
//  ensuite dans UserDefaults par un autre chemin (une réception) ne se voit
//  pas, et le prochain enregistrement local l'écraserait. Réaffecter la
//  valeur stockée remet le `@AppStorage` à jour ; la même valeur réécrite ne
//  tamponne rien (`SettingsSyncStore` compare au dernier JSON vu).
//

import Foundation

/// Les 19 propriétés `@AppStorage` qui lisent les réglages synchronisés
/// (`SyncedSettings.registry`). `HydrationManager` les porte ; un test en
/// vérifie les clés par réflexion.
protocol SyncedSettingsStorage: AnyObject {
    var storedTargetMl: Double { get set }
    var weekdayGoalsRaw: String { get set }
    var quickPresetsRaw: String { get set }
    var storedSelectedUnitRaw: String { get set }
    var dismissedSuggestionsRaw: String { get set }
    var activeHoursStart: Int { get set }
    var activeHoursEnd: Int { get set }
    var dayPlanRaw: String { get set }
    var bottleModeEnabled: Bool { get set }
    var bottleCapacityMl: Double { get set }
    var notificationsEnabled: Bool { get set }
    var storedNotificationInterval: String { get set }
    var customNotificationMinutes: Int { get set }
    var adaptiveReminders: Bool { get set }
    var lastCallEnabled: Bool { get set }
    var snoozedUntilTimestamp: Double { get set }
    var weeklySummaryEnabled: Bool { get set }
    var hiddenDrinksRaw: String { get set }
    var showStreak: Bool { get set }
}

enum SyncedStorage {
    struct Entry<Root> {
        let key: String
        /// `true` si la propriété a changé.
        let reload: (Root, UserDefaults) -> Bool
    }

    /// Chaque réglage synchronisé et la propriété qui le lit. Un test vérifie
    /// que la liste couvre tout le registre, valeur par valeur.
    static func entries<Root: SyncedSettingsStorage>(for _: Root.Type) -> [Entry<Root>] {
        [
            entry("targetMl", \Root.storedTargetMl),
            entry("weekdayGoals", \Root.weekdayGoalsRaw),
            entry(QuickPresetStorage.key, \Root.quickPresetsRaw),
            entry("selectedUnit", \Root.storedSelectedUnitRaw),
            entry("dismissedPresetSuggestions", \Root.dismissedSuggestionsRaw),
            entry("activeHoursStart", \Root.activeHoursStart),
            entry("activeHoursEnd", \Root.activeHoursEnd),
            entry("dayPlan", \Root.dayPlanRaw),
            entry("bottleModeEnabled", \Root.bottleModeEnabled),
            entry("bottleCapacityMl", \Root.bottleCapacityMl),
            entry("notificationsEnabled", \Root.notificationsEnabled),
            entry("notificationInterval", \Root.storedNotificationInterval),
            entry("customNotificationMinutes", \Root.customNotificationMinutes),
            entry("adaptiveReminders", \Root.adaptiveReminders),
            entry("lastCallEnabled", \Root.lastCallEnabled),
            entry("remindersSnoozedUntil", \Root.snoozedUntilTimestamp),
            entry("weeklySummaryEnabled", \Root.weeklySummaryEnabled),
            entry("hiddenDrinks", \Root.hiddenDrinksRaw),
            entry("showStreak", \Root.showStreak),
        ] + SyncedSettings.directKeys.sorted().map { key in
            // Lus à la demande (`SyncedSettings.directKeys`) : rien à recharger.
            Entry<Root>(key: key) { _, _ in false }
        }
    }

    /// Recharge chaque propriété depuis `defaults`. Seules les valeurs qui
    /// diffèrent sont réécrites (avec leurs `didSet`).
    static func reload<Root: SyncedSettingsStorage>(_ root: Root, from defaults: UserDefaults) {
        for entry in entries(for: Root.self) {
            _ = entry.reload(root, defaults)
        }
    }

    private static func entry<Root: AnyObject, Value: Equatable>(
        _ key: String, _ path: ReferenceWritableKeyPath<Root, Value>
    ) -> Entry<Root> {
        Entry(key: key) { root, defaults in StoredSettingReload.reload(path, of: root, fromKey: key, in: defaults) }
    }
}

enum StoredSettingReload {
    /// - Returns: `true` si la propriété a changé.
    @discardableResult
    static func reload<Root: AnyObject, Value: Equatable>(
        _ path: ReferenceWritableKeyPath<Root, Value>, of root: Root, fromKey key: String, in defaults: UserDefaults
    ) -> Bool {
        guard let fresh = defaults.object(forKey: key) as? Value, root[keyPath: path] != fresh else { return false }
        root[keyPath: path] = fresh
        return true
    }
}
