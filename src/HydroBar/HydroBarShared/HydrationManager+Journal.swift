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

extension HydrationManager {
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
        publishJournal()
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

    /// Minuteur, retour au premier plan, déverrouillage de l'iPhone.
    /// - Returns: `true` si le journal vient de redevenir lisible.
    @discardableResult
    func reloadJournalIfUnavailable() -> Bool {
        guard journal.isUnavailable else { return false }
        loadLog()
        guard !journal.isUnavailable else { return false }
        updateLastResetDate()
        // La synchro d'abord : elle doit voir passer les prises du widget.
        journalAvailability.send()
        applyPendingWidgetDrinks()
        scheduleNotifications()
        syncToAppGroup()
        return true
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
