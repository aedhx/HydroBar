//
//  HydrationManager+Sync.swift
//  HydroBar
//
//  Le manager vu par la synchro (`SyncHost`) : ce que fait une réception
//  (spec § 5.4) et la sauvegarde d'avant la première synchro. Le
//  coordinateur appelle tout ceci sur le fil principal.
//

import Combine
import Foundation
import os

extension HydrationManager: SyncHost {
    var syncLog: IntakeLog { journal.log }

    var journalChanges: AnyPublisher<HydrationStore.Change, Never> { journal.changes.eraseToAnyPublisher() }

    /// Le journal vient d'une version plus récente de HydroBar : rien ne
    /// s'écrit, ni ici ni vers iCloud (le coordinateur ne démarre pas).
    var isLogReadOnly: Bool { journal.isReadOnly }

    /// Une réception : comme une prise locale pour l'anneau, le journal, le
    /// widget, l'allure, les rappels et la fête de l'objectif ; sans retour
    /// haptique, sans son, sans pile d'annulation et sans `intakeAdded`.
    func applyRemoteSync(_ outcome: SyncMerge.Outcome) {
        dispatchPrecondition(condition: .onQueue(.main))
        guard !isLogReadOnly else { return }
        rollOverIfNewDay()
        let previousTotal = journal.todayTotal
        let previousGoal = targetMl

        var settingsChanged = false
        // Chaque réglage reçu est écrit ; il suffit d'un seul pour tout relire.
        for update in outcome.settings where settingsSync.applyRemote(update) {
            settingsChanged = true
        }
        // Tout de suite : la suite (objectif, rappels, fête) lit les valeurs reçues.
        if settingsChanged { reloadSyncedStorage() }
        if outcome.logChanged {
            journal.applyRemote(outcome.log)
        }
        // Objectif reçu (par défaut, par jour de semaine ou plan des jours) :
        // la journée se juge contre lui, comme après un réglage local. Si
        // l'autre appareil a déjà envoyé l'objectif du jour, rien à noter.
        let now = Date()
        if settingsChanged, targetMl != previousGoal,
           journal.log.goal(on: now, calendar: journal.calendar) != targetMl {
            journal.setTodayGoal(targetMl)
        }
        publishJournal()

        // Les rappels partent de la dernière prise, d'où qu'elle vienne.
        if let latest = outcome.latestIntakeDate(notAfter: now),
           getLastWaterAddedDate().map({ latest > $0 }) ?? true {
            lastWaterAddedDateString = DateFormat.iso8601.string(from: latest)
        }
        // Bu sur l'autre appareil : le rappel affiché ici n'a plus lieu d'être.
        if outcome.addsIntake(sameDayAs: now, calendar: journal.calendar) {
            showReminderBadge = false
            clearDeliveredReminders()
        }
        scheduleNotifications()
        celebrateIfGoalJustReached(previousTotal: previousTotal)
        syncToAppGroup()
    }

    /// Appelé par le coordinateur juste après `applyRemoteSync` quand le lot
    /// portait des réglages. Ils ont été écrits directement dans UserDefaults :
    /// ni les `didSet` des `@AppStorage` ni ce qui en dépend n'ont suivi. On
    /// relit les valeurs et on refait leurs effets.
    func remoteSettingsDidChange() {
        dispatchPrecondition(condition: .onQueue(.main))
        objectWillChange.send()
        reloadSyncedStorage()
        dayPlanCache = nil
        // Unité et touches : les boutons des notifications les affichent.
        refreshNotificationCategories()
        updateCallDetector()
        if notificationsEnabled {
            checkReminderStatus()
        } else {
            showReminderBadge = false
        }
        // Historique (objectif par défaut des jours sans objectif noté).
        publishJournal()
        scheduleNotifications()
        // Unité, touches, boissons masquées : le widget les affiche.
        syncToAppGroup()
    }

    func writeSyncBackup() -> Bool {
        do {
            let data = try DataPortability.backupJSON(from: journal.log)
            try SyncBackup.write(data, in: logFile.directory, at: Date())
            return true
        } catch {
            Self.logger.error("Sauvegarde d'avant synchro impossible: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }

    // MARK: - Réglages reçus

    typealias StorageReload = (key: String, reload: (HydrationManager, UserDefaults) -> Bool)

    /// Chaque réglage synchronisé et la propriété `@AppStorage` qui le lit.
    /// Un test vérifie que la liste couvre tout le registre.
    static var syncedStorage: [StorageReload] {
        [
            stored("targetMl", \.storedTargetMl),
            stored("weekdayGoals", \.weekdayGoalsRaw),
            stored(QuickPresetStorage.key, \.quickPresetsRaw),
            stored("selectedUnit", \.storedSelectedUnitRaw),
            stored("dismissedPresetSuggestions", \.dismissedSuggestionsRaw),
            stored("activeHoursStart", \.activeHoursStart),
            stored("activeHoursEnd", \.activeHoursEnd),
            stored("dayPlan", \.dayPlanRaw),
            stored("bottleModeEnabled", \.bottleModeEnabled),
            stored("bottleCapacityMl", \.bottleCapacityMl),
            stored("notificationsEnabled", \.notificationsEnabled),
            stored("notificationInterval", \.storedNotificationInterval),
            stored("customNotificationMinutes", \.customNotificationMinutes),
            stored("adaptiveReminders", \.adaptiveReminders),
            stored("lastCallEnabled", \.lastCallEnabled),
            stored("remindersSnoozedUntil", \.snoozedUntilTimestamp),
            stored("weeklySummaryEnabled", \.weeklySummaryEnabled),
            stored("hiddenDrinks", \.hiddenDrinksRaw),
        ]
    }

    private static func stored<Value: Equatable>(
        _ key: String, _ path: ReferenceWritableKeyPath<HydrationManager, Value>
    ) -> StorageReload {
        (key, { manager, defaults in StoredSettingReload.reload(path, of: manager, fromKey: key, in: defaults) })
    }

    /// Recharge chaque `@AppStorage` synchronisé depuis UserDefaults. Seules
    /// les valeurs qui diffèrent sont réécrites (avec leurs `didSet`).
    private func reloadSyncedStorage() {
        for entry in Self.syncedStorage {
            _ = entry.reload(self, .standard)
        }
    }
}

/// `@AppStorage` hors d'une vue garde en mémoire la dernière valeur qu'il a
/// écrite : une valeur posée ensuite dans UserDefaults par un autre chemin
/// (une réception de la synchro) ne se voit pas, et le prochain
/// enregistrement local l'écraserait. Réaffecter la valeur stockée remet le
/// `@AppStorage` à jour ; la même valeur réécrite ne tamponne rien
/// (`SettingsSyncStore` compare au dernier JSON vu).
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
