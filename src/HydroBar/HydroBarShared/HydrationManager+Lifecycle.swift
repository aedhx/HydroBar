//
//  HydrationManager+Lifecycle.swift
//  HydroBar
//
//  Ce qui se passe avec le temps : retour au premier plan, changement de jour,
//  minuteur, veille du Mac et détection des appels.
//

import Foundation
#if os(macOS)
import AppKit
#endif

extension HydrationManager {
    // MARK: - Retour au premier plan

    /// iPhone : l'app revient au premier plan, ou une tâche de fond la
    /// réveille. Rattrape ce que le minuteur n'a pas pu faire pendant la
    /// suspension : changement de jour, fin de pause, prises ajoutées depuis
    /// un widget, rappels à reprogrammer. Le Mac, toujours actif, ne s'en
    /// sert pas.
    func catchUp() {
        reloadJournalIfUnavailable()
        // Rappels empilés pendant la suspension : seul le plus récent reste.
        keepOnlyLatestDeliveredReminder()
        refreshNotificationAuthorization()
        rollOverIfNewDay()
        resumeRemindersIfSnoozeEnded()
        // Des prises appliquées ont déjà reprogrammé les rappels.
        let appliedDrinks = applyPendingWidgetDrinks()
        if remindersActive, !appliedDrinks { scheduleNotifications() }
        checkReminderStatus()
    }

    // MARK: - Changement de jour

    /// Passe à la nouvelle journée si la date a changé.
    ///
    /// Avec le journal, il n'y a plus rien à archiver : les prises de la veille
    /// sont déjà enregistrées avec leur date. La bascule se contente de vider la
    /// pile d'annulation — on ne retire pas d'une journée neuve un verre bu la
    /// veille — et de rafraîchir le total affiché. Toujours appelée avant un
    /// ajout ou une annulation.
    ///
    /// - Returns: `true` si un changement de jour a eu lieu.
    @discardableResult
    func rollOverIfNewDay() -> Bool {
        guard journal.rollOverIfNewDay() else { return false }
        updateLastResetDate()
        refreshDerivedState()
        syncToAppGroup()
        return true
    }

    /// Planifie les vérifications périodiques et s'abonne aux événements système
    /// qui les rendent précises.
    func setupTimers() {
        // Une vérification par minute suffit pour les rappels. La tolérance laisse
        // macOS regrouper ce réveil avec d'autres — l'ancien code n'en avait pas.
        let timer = Timer(timeInterval: 60, repeats: true) { [weak self] _ in
            self?.reloadJournalIfUnavailable()
            self?.rollOverIfNewDay()
            self?.resumeRemindersIfSnoozeEnded()
            self?.replanRemindersIfNeeded()
            #if os(macOS)
            self?.sendWeeklySummaryIfDue()
            #endif
            // Filet de sécurité si une notification Darwin du widget s'est perdue.
            self?.applyPendingWidgetDrinks()
            self?.checkReminderStatus()
        }
        timer.tolerance = 10
        RunLoop.main.add(timer, forMode: .common)
        minuteTimer = timer

        let center = NotificationCenter.default
        // Le système signale le changement de jour à minuit pile : la bascule
        // n'attend plus jusqu'à 60 s.
        center.addObserver(forName: .NSCalendarDayChanged, object: nil, queue: .main) { [weak self] _ in
            self?.rollOverIfNewDay()
        }
        observeTimeZoneChanges()
        #if os(macOS)
        // Après une veille, les minuteurs repartent en retard : on rattrape tout
        // de suite. Avant, une nuit de veille laissait l'anneau sur la veille
        // jusqu'au premier tick.
        // Écran en veille, session verrouillée ou changée : plus de rappels
        // jusqu'au retour (F6). Ils s'empilaient dans le centre de notifications.
        let workspaceCenter = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.sessionDidResignActiveNotification] {
            workspaceCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.isUserAway = true
                self?.scheduleNotifications()
            }
        }
        for name in [NSWorkspace.screensDidWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
            workspaceCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.isUserAway = false
                self?.scheduleNotifications()
            }
        }

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.rollOverIfNewDay()
            self?.resumeRemindersIfSnoozeEnded()
            self?.checkReminderStatus()
        }
        #else
        observeProtectedData()
        #endif

        checkReminderStatus()
    }

    /// Jamais avant d'avoir lu le journal : une migration de secours a besoin
    /// de la date du total en cours (`migratedLegacyLog`).
    func updateLastResetDate() {
        guard isJournalAvailable else { return }
        lastResetDateString = DateFormat.iso8601.string(from: Date())
    }

    private func replanRemindersIfNeeded() {
        guard let next = nextPlannedReminder, next <= Date() else { return }
        // Un rappel vient de partir : il remplace ceux restés affichés.
        keepOnlyLatestDeliveredReminder()
        scheduleNotifications()
    }

    // MARK: - Détection des appels

    #if os(macOS)
    var isInCall: Bool { holdRemindersDuringCalls && CallDetector.shared.isInCall }
    var callStartedAt: Date? { CallDetector.shared.callStartedAt }

    /// La détection ne tourne que si elle sert.
    func updateCallDetector() {
        if remindersActive && holdRemindersDuringCalls {
            CallDetector.shared.start()
        } else {
            // Lu ici, pas par `isInCall`, déjà faux quand le réglage vient d'être
            // coupé : les rappels retenus par l'appel se reprogramment.
            let wasInCall = CallDetector.shared.isInCall
            CallDetector.shared.stop()
            if wasInCall, remindersActive { scheduleNotifications() }
        }
    }
    #else
    /// iOS ne permet pas de savoir si un appel est en cours : jamais.
    var isInCall: Bool { false }
    var callStartedAt: Date? { nil }
    func updateCallDetector() {}
    #endif
}
