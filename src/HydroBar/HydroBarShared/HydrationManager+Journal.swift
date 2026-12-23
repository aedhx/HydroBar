//
//  HydrationManager+Journal.swift
//  HydroBar
//
//  Chargement du journal, migration depuis la v1, et ce qu'on fait d'un
//  fichier abîmé ou illisible : ne jamais l'écraser, réessayer dès qu'il peut
//  se lire, et laisser iCloud rendre ce qui manque.
//

import Combine
import Foundation
import os
#if os(iOS)
import UIKit
#endif

extension HydrationManager: JournalHost {
    /// Faux : le fichier existe mais ne se lit pas. `log` est vide sans l'être
    /// vraiment, rien ne s'écrit ni ne se publie.
    var isJournalAvailable: Bool { !journal.isUnavailable }

    var journalBecameAvailable: AnyPublisher<Void, Never> { journalAvailability.eraseToAnyPublisher() }

    /// Charge le journal, ou le construit depuis l'ancien format au premier
    /// lancement de la v2.
    func loadLog() {
        switch logFile.load() {
        case .loaded(let loaded):
            journal.replaceLog(loaded, persist: false)
        case .loadedPartially(let loaded, let skipped, let copyName):
            Self.logger.error("Journal : \(skipped, privacy: .public) prise(s) illisible(s), original gardé")
            report(issue: String(format: String(localized: "Some entries in %1$@ could not be read and were left out. The original file was kept as %2$@.",
                                                comment: "Data issue: part of the log was unreadable; both are file names"),
                                 IntakeLogStore.fileName, copyName))
            // Le repère avant l'écriture : un arrêt entre les deux ne l'oublie pas.
            JournalRecovery.noteLoss(in: .standard)
            journal.replaceLog(loaded, persist: true)
        case .missing:
            rebuildLog()
            // Le total en cours est désormais dans le journal. Laissé en place, il
            // serait repris une seconde fois par une migration de secours.
            storedCurrentMl = 0
        case .newerVersion(let newer):
            // Écrit par une version plus récente de HydroBar : on l'affiche
            // tel qu'on a pu le lire, sans jamais l'écrire (spec § 4).
            Self.logger.error("Journal d'une version plus récente (v\(newer.version, privacy: .public)) : lecture seule")
            journal.replaceLog(newer, persist: false)
        case .corrupt(let backupName):
            Self.logger.error("Journal illisible, mis de côté sous \(backupName, privacy: .public)")
            report(issue: String(format: String(localized: "%@ was unreadable and has been set aside as %@.",
                                                comment: "Data issue: corrupt file quarantined; %@ are file names"),
                                 IntakeLogStore.fileName, backupName))
            rebuildLog()
        case .unreadable:
            Self.logger.error("Journal présent mais lecture refusée : nouvel essai plus tard")
            journal.markUnavailable()
        }
        repairDayKeysIfNeeded()
        moveHealthAnswersOffSync()
        publishJournal()
    }

    /// Avant que quoi que ce soit ne lise une clé ou n'observe les réglages.
    private func repairDayKeysIfNeeded() {
        // L'app hôte des tests part de réglages et d'un journal vides
        // (`TestIsolation`) : les tests jouent la réparation sur les leurs.
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        repairDayKeys(in: .standard) { keys in
            // La synchro n'écoute pas encore : elle trouvera ces fiches en
            // démarrant, même si iCloud en connaît déjà une version.
            let directory = logFile.directory
            SyncCoordinator.onMain {
                SyncStateStore(directory: directory).addPendingRecordNames(keys)
            }
        }
        // Écrit sans passer par `@AppStorage` ; les autres se lisent à la demande.
        StoredSettingReload.reload(\.dayPlanRaw, of: self, fromKey: "dayPlan", in: .standard)
    }

    /// Avis médical et pauses « malade » d'avant (`HealthAnswers`). Comme la
    /// réparation des clés de jour : avant l'observation des réglages, et par la
    /// file de la synchro, qui n'écoute pas encore.
    private func moveHealthAnswersOffSync() {
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        let moved = HealthAnswers.moveOffSync(in: .standard, stamping: settingsSync)
        guard !moved.isEmpty else { return }
        let directory = logFile.directory
        SyncCoordinator.onMain {
            SyncStateStore(directory: directory).addPendingRecordNames(moved.map { SyncRecordRef.setting($0).recordName })
        }
    }

    /// Plus de journal : iCloud le rend si cet appareil a déjà synchronisé,
    /// sinon l'ancien historique v1, s'il existe, vaut mieux que rien.
    private func rebuildLog() {
        let synced = JournalRecovery.hasSynced(in: .standard)
        JournalRecovery.noteLoss(in: .standard)
        journal.replaceLog(synced ? IntakeLog() : migratedLegacyLog(), persist: true)
    }

    /// Reprend historyEntries.json et le total en cours stocké dans
    /// UserDefaults. Les journées passées deviennent un événement agrégé
    /// chacune ; l'ancien fichier reste en place.
    private func migratedLegacyLog() -> IntakeLog {
        let pendingDay = DateFormat.iso8601.date(from: lastResetDateString)
        return IntakeLog.migrating(history: logFile.loadLegacyHistory() ?? [],
                                   pendingDay: pendingDay,
                                   pendingMl: pendingDay == nil ? 0 : storedCurrentMl,
                                   defaultGoal: targetMl,
                                   calendar: .current)
    }

    /// Au lancement comme au retour du journal, avant que la synchro ne
    /// démarre : le coordinateur, déjà abonné, voit partir les totaux retirés.
    func repairDoubledLegacyHistory() {
        // L'app hôte des tests part d'un journal vide (`TestIsolation`) : les
        // tests jouent cette réparation sur le leur.
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        let removed = journal.collapseLegacyDuplicates(keepingCopy: journal.keepCopyBeforeDedup)
        guard removed > 0 else { return }
        Self.logger.notice("Historique v1 doublé : \(removed, privacy: .public) total(aux) retiré(s)")
        publishJournal()
        scheduleNotifications()
        syncToAppGroup()
    }

    var pendingDrinks: PendingDrinkQueue { AppGroupStore.pendingDrinks }

    func journalDidReturn() {
        // Les réglages aussi pouvaient se lire vides au lancement.
        knownBottleCapacityMl = bottleCapacityMl
        updateLastResetDate()
        // La synchro d'abord : elle doit voir passer les prises du widget.
        journalAvailability.send()
        applyPendingWidgetDrinks()
        scheduleNotifications()
        syncToAppGroup()
    }

    /// « Annuler la dernière boisson » (Siri, Raccourcis) : la dernière prise du
    /// jour, pas la dernière action comme `undo()`. S'annule dans l'app, comme
    /// toute suppression.
    /// - Returns: `nil` s'il n'y a rien à retirer aujourd'hui.
    @discardableResult
    func removeLatestDrinkToday() -> IntakeEvent? {
        prepareForOutsideAction()
        guard let removed = journal.removeLatestToday() else { return nil }
        publishJournal()
        scheduleNotifications()
        syncToAppGroup()
        return removed
    }

    #if os(iOS)
    func observeProtectedData() {
        NotificationCenter.default.addObserver(forName: UIApplication.protectedDataDidBecomeAvailableNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            self?.reloadJournalIfUnavailable()
        }
    }
    #endif
}
