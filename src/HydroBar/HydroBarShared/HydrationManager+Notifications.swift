//
//  HydrationManager+Notifications.swift
//  HydroBar
//
//  Rappels : programmation, actions et ménage.
//
//  Une notification sert à agir sans ouvrir l'app : ses boutons sont les
//  presets de l'utilisateur (ou les niveaux de la gourde), plus une quantité
//  libre et une pause. Son texte dit où l'on en est (cf. ReminderContent).
//

import Foundation
import UserNotifications

extension HydrationManager {

    enum NotificationID {
        static let reminderCategory = "HYDRATION_REMINDER"
        static let bottleCategory = "BOTTLE_REMINDER"
        static let presetActionPrefix = "DRINK_PRESET_"
        static let bottleActionPrefix = "BOTTLE_"
        static let customAction = "DRINK_CUSTOM"
        static let snoozeAction = "SNOOZE_ACTION"
        /// Ancienne action « Boire un verre », encore présente sur les
        /// notifications livrées avant la mise à jour.
        static let legacyDrinkAction = "DRINK_ACTION"
        static let lastCall = ReminderSchedule.lastCallIdentifier
        static let afterCall = "AFTER_CALL"
        static let thread = "hydration-reminders"
        /// Date prévue d'un rappel, en secondes depuis 1970 : sert à ceux
        /// programmés en durée (voir `ReminderTrigger.dueDate`).
        static let dueAtInfo = "dueAt"
    }

    /// Nombre de presets proposés en boutons : au-delà, le menu des actions
    /// devient une liste qu'on ne lit plus. Les touches 4 à 6 (spec
    /// Personnalisation § 3.4) n'ont pas de bouton ; avec « Après le sport »,
    /// une notification garde au plus 7 actions.
    private static let presetActionCount = 3

    // MARK: - Catégories

    /// Reconstruit les boutons des notifications. À rappeler quand les presets,
    /// l'unité ou le mode gourde changent : les libellés en dépendent.
    func refreshNotificationCategories() {
        let snooze = UNNotificationAction(
            identifier: NotificationID.snoozeAction,
            title: String(localized: "Snooze 1 Hour", comment: "Notification action button"),
            options: []
        )

        let presets = presetVolumesMl.prefix(Self.presetActionCount).enumerated().map { index, amount in
            UNNotificationAction(identifier: NotificationID.presetActionPrefix + String(index),
                                 title: "+" + displayValue(for: amount),
                                 options: [])
        }
        let custom = UNTextInputNotificationAction(
            identifier: NotificationID.customAction,
            title: String(localized: "Other Amount…", comment: "Notification action: type an amount"),
            options: [],
            textInputButtonTitle: String(localized: "Log", comment: "Notification text input button: log the typed amount"),
            textInputPlaceholder: selectedUnit.symbol
        )
        let reminder = UNNotificationCategory(identifier: NotificationID.reminderCategory,
                                              actions: presets + [custom, snooze],
                                              intentIdentifiers: [], options: [])

        let marks = Bottle.marks.map { mark in
            UNNotificationAction(identifier: NotificationID.bottleActionPrefix + String(Int(mark * 100)),
                                 title: Self.bottleActionTitle(mark),
                                 options: [])
        }
        let bottle = UNNotificationCategory(identifier: NotificationID.bottleCategory,
                                            actions: marks + [snooze],
                                            intentIdentifiers: [], options: [])

        var categories: Set<UNNotificationCategory> = [reminder, bottle]
        #if os(iOS)
        // Après le bonus, les mêmes touches que le rappel ordinaire (gourde comprise).
        let quick = bottleModeEnabled ? marks + [snooze] : presets + [custom, snooze]
        categories.formUnion(workoutBonusCategories(quick: quick))
        #endif
        UNUserNotificationCenter.current().setNotificationCategories(categories)
    }

    #if os(iOS)
    /// « Après le sport » avec bonus (spec Santé § 5.3) : une catégorie par
    /// montant possible, avec « Ajouter 40 cl à l'objectif du jour » puis les
    /// touches rapides. Reconstruites avec les autres (unité, presets).
    private func workoutBonusCategories(quick: [UNNotificationAction]) -> [UNNotificationCategory] {
        let dismiss = UNNotificationAction(identifier: WorkoutReminder.dismissAction,
                                           title: String(localized: "No Thanks", comment: "Preset suggestion: dismiss"),
                                           options: [])
        return WorkoutReminder.bonusAmounts.map { amount in
            let add = UNNotificationAction(
                identifier: WorkoutReminder.bonusAction,
                title: String(format: String(localized: "Add %@ to Today's Goal",
                                             comment: "Notification action: add the workout bonus to today's goal; %@ is an amount"),
                              displayValue(for: amount)),
                options: [])
            return UNNotificationCategory(identifier: WorkoutReminder.categoryIdentifier(bonusMl: amount),
                                          actions: [add, dismiss] + quick, intentIdentifiers: [], options: [])
        }
    }
    #endif

    private static func bottleActionTitle(_ mark: Double) -> String {
        guard mark < 1 else {
            return String(localized: "Bottle Finished", comment: "Notification action: the bottle is empty")
        }
        return String(format: String(localized: "Bottle at %@", comment: "Notification action; %@ is ¼, ½ or ¾"),
                      mark == 0.25 ? "¼" : mark == 0.5 ? "½" : "¾")
    }

    var reminderCategory: String {
        bottleModeEnabled ? NotificationID.bottleCategory : NotificationID.reminderCategory
    }

    // MARK: - Actions

    /// Réponse à un bouton d'une notification. `typedText` : texte saisi pour
    /// l'action « Autre quantité ».
    func handleNotificationAction(_ identifier: String, typedText: String?) {
        prepareForOutsideAction()
        switch identifier {
        case NotificationID.snoozeAction:
            snoozeReminders(.oneHour)
        case NotificationID.customAction:
            guard let typedText,
                  let amount = ReminderContent.amountMl(fromTyped: typedText, unit: selectedUnit)
            else { return }
            logFromNotification(.amount(amount))
        case NotificationID.legacyDrinkAction:
            logFromNotification(.preset(0))
        case let id where id.hasPrefix(NotificationID.presetActionPrefix):
            guard let index = Int(id.dropFirst(NotificationID.presetActionPrefix.count)) else { return }
            logFromNotification(.preset(index))
        case let id where id.hasPrefix(NotificationID.bottleActionPrefix):
            guard let percent = Int(id.dropFirst(NotificationID.bottleActionPrefix.count)) else { return }
            logFromNotification(.bottleLevel(Double(percent) / 100))
        default:
            break
        }
    }

    // MARK: - Programmation

    /// Rappels ordinaires programmés d'un coup (voir ReminderSchedule.Input).
    #if os(macOS)
    static let plannedReminderCount = ReminderSchedule.maxPlanned
    #else
    static let plannedReminderCount = 24
    #endif

    /// Programme les prochains rappels et le dernier appel du soir.
    /// Journal illisible pour l'instant : ceux déjà programmés restent, sauf
    /// ce que l'utilisateur a coupé ou mis en pause.
    func scheduleNotifications() {
        // Coupé par l'utilisateur : retiré même sans journal lisible.
        if !weeklySummaryEnabled { cancelWeeklySummary() }
        // Mode Ne pas déranger : la pastille remplace la notification. En
        // appel, les rappels attendent la fin de l'appel.
        let allowed = remindersActive && !isQuietMode && !isUserAway && !isInCall
        switch ReminderSchedule.step(allowed: allowed, journalAvailable: isJournalAvailable, snoozedUntil: remindersSnoozedUntil) {
        case .clear:
            removePendingReminders()
            nextPlannedReminder = nil
            checkReminderStatus()
            return
        case .keepPlanned(let end):
            if let end { removePendingReminders(dueBefore: end) }
            return
        case .plan:
            removePendingReminders()
        }
        showReminderBadge = false

        let now = Date()
        let rules = todayRules
        let day = ReminderContent.Day(currentMl: log.total(on: now, calendar: .current), targetMl: targetMl,
                                      startHour: rules.startHour, endHour: rules.endHour)
        let planned = ReminderSchedule.plan(
            ReminderSchedule.Input(context: reminderContext(now: now), day: day,
                                   lastCallEnabled: lastCallEnabled,
                                   remindersEnabledToday: rules.remindersEnabled,
                                   snoozedUntil: remindersSnoozedUntil,
                                   maxPlanned: Self.plannedReminderCount,
                                   programs: reminderPrograms,
                                   firstIntakeToday: firstIntakeToday(now: now)),
            format: displayValue(for:))
        nextPlannedReminder = ReminderSchedule.nextRing(of: planned)

        for reminder in planned {
            let title = reminder.kind == .lastCall
                ? String(localized: "Last Call", comment: "Last call notification title")
                : nil
            add(reminder: reminder.body, at: reminder.date, now: now, identifier: reminder.identifier,
                sound: reminder.playsSound, title: title)
        }
        #if os(iOS)
        scheduleWeeklySummary(now: now)
        #endif
    }

    /// - Parameter sound: seulement quand le rappel compte (retard, dernier
    ///   appel) ; dans les temps, il s'affiche sans bruit.
    private func add(reminder body: String, at date: Date, now: Date, identifier: String,
                     sound: Bool, title: String? = nil) {
        let content = UNMutableNotificationContent()
        content.title = title ?? "HydroBar"
        content.body = body
        content.sound = sound ? .default : nil
        content.categoryIdentifier = reminderCategory
        content.threadIdentifier = NotificationID.thread
        content.userInfo = [NotificationID.dueAtInfo: date.timeIntervalSince1970]

        // Déclencheurs non répétitifs : un intervalle fixe répété ignorait
        // la plage active et l'objectif atteint.
        let trigger = ReminderTrigger.confirmed(ReminderTrigger.make(at: date, now: now, calendar: .current),
                                                at: date, now: now)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request) { error in
            if let error {
                Self.logger.error("Échec de programmation d'un rappel: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    /// Ce qu'une pause peut retirer : les rappels, et le bilan programmé.
    static var snoozableIdentifiers: [String] { plannedIdentifiers + [weeklySummaryID] }

    private static var plannedIdentifiers: [String] {
        [Self.reminderIdentifierPrefix, NotificationID.lastCall, NotificationID.afterCall,
                   ReminderSchedule.wakeIdentifier, ReminderSchedule.bedtimeIdentifier]
            + (0..<Self.plannedReminderCount).map { "\(Self.reminderIdentifierPrefix)_\($0)" }
    }

    /// Bilan programmé compris.
    func removePendingReminders() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: Self.plannedIdentifiers)
        cancelWeeklySummary()
    }

    /// Pause posée pendant que le journal est illisible : ce qui est prévu
    /// avant sa fin est retiré.
    private func removePendingReminders(dueBefore end: Date) {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { [weak self] requests in
            let ours = requests.filter { Self.snoozableIdentifiers.contains($0.identifier) }
            let due = Dictionary(ours.map { request in
                (request.identifier, ReminderTrigger.dueDate(of: request.trigger,
                                                             plannedAt: request.content.userInfo[NotificationID.dueAtInfo] as? Double))
            }, uniquingKeysWith: { first, _ in first })
            DispatchQueue.main.async {
                // Le journal est revenu entre-temps : tout a été reprogrammé
                // sous les mêmes identifiants.
                guard self?.isJournalAvailable == false else { return }
                let removed = ReminderSchedule.identifiers(dueBefore: end, in: due)
                center.removePendingNotificationRequests(withIdentifiers: removed)
                if removed.contains(Self.weeklySummaryID) { self?.cancelWeeklySummary() }
            }
        }
    }

    // MARK: - Fuseau

    /// Voyage : la plage active et le jour suivent la nouvelle heure.
    func observeTimeZoneChanges() {
        NotificationCenter.default.addObserver(forName: .NSSystemTimeZoneDidChange, object: nil, queue: .main) { [weak self] _ in
            guard let self else { return }
            // Sans bascule, le total change quand même : la veille au soir à New
            // York est peut-être aujourd'hui à Paris.
            if !self.rollOverIfNewDay() {
                self.publishJournal()
                self.syncToAppGroup()
            }
            if self.remindersActive { self.scheduleNotifications() }
        }
    }

    // MARK: - Ménage

    private static func isReminder(_ identifier: String) -> Bool {
        identifier.hasPrefix(reminderIdentifierPrefix)
            || identifier == NotificationID.lastCall
            || identifier == NotificationID.afterCall
    }

    /// Après une prise, les rappels restés dans le Centre de notifications
    /// n'ont plus lieu d'être.
    func clearDeliveredReminders() {
        let center = UNUserNotificationCenter.current()
        center.getDeliveredNotifications { delivered in
            let ids = delivered.map(\.request.identifier).filter(HydrationManager.isReminder)
            center.removeDeliveredNotifications(withIdentifiers: ids)
        }
    }

    /// Un seul rappel visible à la fois : le plus récent remplace les autres.
    func keepOnlyLatestDeliveredReminder() {
        let center = UNUserNotificationCenter.current()
        center.getDeliveredNotifications { delivered in
            let reminders = delivered
                .filter { HydrationManager.isReminder($0.request.identifier) }
                .sorted { $0.date < $1.date }
            let stale = reminders.dropLast().map(\.request.identifier)
            guard !stale.isEmpty else { return }
            center.removeDeliveredNotifications(withIdentifiers: stale)
        }
    }

    // MARK: - Appels

    /// Fin d'un appel : si un rappel est tombé pendant, il part maintenant,
    /// avec une minute de battement pour raccrocher.
    func callDidEnd() {
        scheduleNotifications()
        guard isJournalAvailable, remindersActive, !isQuietMode, !isUserAway,
              ReminderPlanner.isDue(reminderContext(now: Date()))
        else { return }
        let now = Date()
        add(reminder: String(localized: "Call's over. Time for a glass?", comment: "Reminder sent right after a call"),
            at: now.addingTimeInterval(60), now: now, identifier: NotificationID.afterCall, sound: true)
    }
}

// MARK: - Ce que le système impose à l'appareil (ReminderDeviceState.swift)

extension HydrationManager: ReminderPermissionHost, ReminderSnoozeHost {
    /// Lancement et popover (Mac), Aujourd'hui et retour au premier plan
    /// (iPhone) : l'autorisation a pu changer dans les réglages du système.
    /// Un refus coupe les rappels de cet appareil sans toucher au réglage
    /// synchronisé ; jamais demandée alors que la synchro les a allumés, elle
    /// est demandée une fois.
    func refreshNotificationAuthorization() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let permission = NotificationPermission(settings.authorizationStatus)
            DispatchQueue.main.async { self.noteNotificationPermission(permission) }
        }
    }

    func requestNotificationPermission(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            DispatchQueue.main.async { completion(granted) }
        }
    }

    func reminderAuthorizationDidChange() {
        // `scheduleNotifications` retire les rappels et réévalue la pastille
        // quand ils ne sont plus actifs.
        scheduleNotifications()
        updateCallDetector()
    }

    func remindersDidResume() {
        // `remindersSnoozedUntil` vaut maintenant `nil` : l'affichage suit.
        objectWillChange.send()
        scheduleNotifications()
    }
}
