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

    /// Le journal vient d'une version plus récente de HydroBar, ou ne se lit
    /// pas pour l'instant (`isJournalAvailable`) : rien ne s'écrit, ni ici ni
    /// vers iCloud (le coordinateur ne démarre pas).
    var isLogReadOnly: Bool { journal.isReadOnly }

    /// Une réception (spec § 5.4) : la logique est dans `SyncReception`.
    func applyRemoteSync(_ outcome: SyncMerge.Outcome) {
        dispatchPrecondition(condition: .onQueue(.main))
        SyncReception.apply(outcome, to: self)
    }

    /// Appelé par le coordinateur juste après `applyRemoteSync` quand le lot
    /// portait des réglages. Ils ont été écrits directement dans UserDefaults :
    /// ni les `didSet` des `@AppStorage` ni ce qui en dépend n'ont suivi. On
    /// relit les valeurs et on refait leurs effets.
    func remoteSettingsDidChange() {
        dispatchPrecondition(condition: .onQueue(.main))
        objectWillChange.send()
        // Un autre appareil a déjà réglé l'app : l'accueil commencé ici ne revient pas.
        OnboardingGate.forgetStart(in: .standard)
        reloadSyncedStorage()
        dayPlanCache = nil
        // Unité et touches : les boutons des notifications les affichent.
        refreshNotificationCategories()
        updateCallDetector()
        if remindersActive {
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

    func keepCopyBeforeDedup() -> Bool { journal.keepCopyBeforeDedup() }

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

    func reloadSyncedStorage() {
        SyncedStorage.reload(self, from: .standard)
    }
}

extension HydrationManager: SyncedSettingsStorage {}

extension HydrationManager: SyncReceptionHost {
    var lastDrinkDate: Date? {
        get { getLastWaterAddedDate() }
        set { lastWaterAddedDateString = newValue.map { DateFormat.iso8601.string(from: $0) } ?? "" }
    }

    func reminderAnsweredElsewhere() {
        showReminderBadge = false
        clearDeliveredReminders()
    }

    /// Import en bloc de la première synchro : ni notification « Objectif
    /// atteint ! » ni gerbe de l'iPhone (`GoalCelebrator`) pour ce jour.
    func skipGoalCelebration(on day: Date) {
        lastGoalCelebrationDay = IntakeLog.dayKey(for: day, calendar: .current)
        UserDefaults.standard.set(DailyCelebration.dayKey(for: day, calendar: .current),
                                  forKey: DailyCelebration.storageKey)
    }
}
