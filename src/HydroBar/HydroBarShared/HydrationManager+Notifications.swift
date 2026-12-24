//
//  HydrationManager+Notifications.swift
//  HydroBar
//
//  Rappels : autorisation, pause, programmation, actions et ménage ; et la
//  notification d'objectif atteint.
//
//  Une notification sert à agir sans ouvrir l'app : ses boutons sont les
//  presets de l'utilisateur (ou les niveaux de la gourde), plus une quantité
//  libre et une pause. Son texte dit où l'on en est (cf. ReminderContent).
//

import Foundation
#if os(macOS)
import AppKit
#else
import UIKit
#endif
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
        static let afterCall = ReminderSchedule.afterCallIdentifier
        static let refusedAmountPrefix = "TYPED_AMOUNT_REFUSED_"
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
                  let amount = acceptedAmountMl(fromTyped: typedText)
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

    /// La quantité tapée, en ml. Refusée, elle est signalée et rien n'est noté.
    private func acceptedAmountMl(fromTyped text: String) -> Double? {
        let amount = ReminderContent.amountMl(fromTyped: text, unit: selectedUnit)
        if amount == nil { notifyRefusedAmount(text) }
        return amount
    }

    /// Avec les boutons d'un rappel, pour pouvoir retaper la quantité.
    private func notifyRefusedAmount(_ text: String) {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Amount not logged", comment: "Refused typed amount notification title")
        content.body = ReminderContent.refusedAmountBody(typed: text, example: displayValue(for: 250))
        content.categoryIdentifier = NotificationID.reminderCategory
        content.threadIdentifier = NotificationID.thread
        // L'identifiant ne commence pas comme celui d'un rappel : ni la
        // reprogrammation ni le ménage ne l'effacent.
        let request = UNNotificationRequest(identifier: "\(NotificationID.refusedAmountPrefix)\(UUID().uuidString)",
                                            content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if let error {
                Self.logger.error("Échec du signalement d'une saisie refusée: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    // MARK: - Programmation

    /// Rappels ordinaires programmés d'un coup (voir ReminderSchedule.Input).
    #if os(macOS)
    static let plannedReminderCount = ReminderSchedule.maxPlanned
    static let remindersShowAmounts = true
    #else
    static let plannedReminderCount = 24
    static let remindersShowAmounts = false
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
            // Retiré avant d'avoir sonné : il n'écarte plus ses voisins.
            if let afterCall = afterCallReminder, afterCall > Date() { afterCallReminder = nil }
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
                                   showsAmounts: Self.remindersShowAmounts,
                                   intakesToday: log.events(on: now, calendar: .current).count,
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
        let now = Date()
        if isJournalAvailable, remindersActive, !isQuietMode, !isUserAway, let callStartedAt,
           ReminderPlanner.missedDuringCall(startedAt: callStartedAt, reminderContext(now: now)) {
            afterCallReminder = now.addingTimeInterval(ReminderPlanner.afterCallDelay)
        }
        scheduleNotifications()
    }

    // MARK: - Autorisation des notifications

    /// Active ou coupe les rappels. À l'activation, demande l'autorisation des
    /// notifications si elle n'a jamais été demandée — au moment où
    /// l'utilisateur en exprime le besoin, et non plus au premier lancement,
    /// avant qu'il ait compris à quoi sert l'app (roadmap F8).
    ///
    /// - Parameter completion: `false` si le système a refusé ; les rappels
    ///   restent alors coupés.
    func setRemindersEnabled(_ enabled: Bool, completion: ((Bool) -> Void)? = nil) {
        guard enabled else {
            notificationsEnabled = false
            completion?(true)
            return
        }
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            let finish: (Bool) -> Void = { granted in
                DispatchQueue.main.async {
                    // Refusé : rien ne s'écrit (ReminderDeviceState.swift).
                    self.remindersRequestAnswered(granted: granted)
                    completion?(granted)
                }
            }
            switch settings.authorizationStatus {
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound]) { granted, _ in finish(granted) }
            case .denied:
                finish(false)
            default:
                finish(true)
            }
        }
    }

    /// Ouvre les réglages de notifications de HydroBar dans Réglages Système
    /// (Mac) ou dans Réglages (iPhone).
    func openNotificationSettings() {
        #if os(macOS)
        let bundleID = Bundle.main.bundleIdentifier ?? ""
        if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=\(bundleID)") {
            NSWorkspace.shared.open(url)
        }
        #else
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
            UIApplication.shared.open(url)
        }
        #endif
    }

    // MARK: - Pause des rappels (F19)

    /// Fin de la pause en cours, ou `nil`.
    var remindersSnoozedUntil: Date? {
        snoozedUntilTimestamp > Date().timeIntervalSince1970
            ? Date(timeIntervalSince1970: snoozedUntilTimestamp)
            : nil
    }

    /// Fin de la dernière pause, même passée : les rappels se comptent d'elle.
    private var lastSnoozeEnd: Date? {
        snoozedUntilTimestamp > 0 ? Date(timeIntervalSince1970: snoozedUntilTimestamp) : nil
    }

    func snoozeReminders(_ option: SnoozeOption) {
        objectWillChange.send()
        snoozedUntilTimestamp = option.endDate(from: Date(),
                                               activeStartHour: todayRules.startHour,
                                               activeEndHour: todayRules.endHour,
                                               calendar: .current).timeIntervalSince1970
        scheduleNotifications()
    }

    /// « Reprendre » pendant une pause, noté en négatif : le compte repart d'ici.
    /// Une version antérieure y lit « pas de pause », comme avec 0.
    private var resumedAt: Date? {
        snoozedUntilTimestamp < 0 ? Date(timeIntervalSince1970: -snoozedUntilTimestamp) : nil
    }

    func resumeReminders() {
        objectWillChange.send()
        snoozedUntilTimestamp = -Date().timeIntervalSince1970
        scheduleNotifications()
    }

    // MARK: - Quand rappeler

    static let reminderIdentifierPrefix = ReminderSchedule.identifierPrefix
    static let maxPlannedReminders = ReminderSchedule.maxPlanned

    /// Intervalle effectif des rappels, en minutes.
    ///
    /// La valeur personnalisée est bornée ici aussi, et pas seulement dans le
    /// champ de saisie : une valeur stockée par une version antérieure (0, ou
    /// négative) ferait planter `UNTimeIntervalNotificationTrigger`, qui refuse
    /// un déclencheur répétitif de moins de 60 secondes.
    var reminderIntervalMinutes: Int {
        switch notificationInterval {
        case .thirtyMinutes:
            return 30
        case .twoHours:
            return 120
        case .custom:
            return min(max(customNotificationMinutes, HydrationLimits.reminderMinutes.lowerBound),
                       HydrationLimits.reminderMinutes.upperBound)
        }
    }

    /// Vérifie si un rappel doit être affiché (badge ou notification)
    func checkReminderStatus() {
        // La pastille remplace la notification en mode Ne pas déranger : elle
        // suit les mêmes règles que les rappels (plage active, objectif atteint).
        guard isJournalAvailable, remindersActive, isQuietMode, remindersSnoozedUntil == nil else {
            showReminderBadge = false
            return
        }
        showReminderBadge = ReminderPlanner.isDue(reminderContext(now: Date()))
    }

    func reminderContext(now: Date) -> ReminderPlanner.Context {
        let calendar = Calendar.current
        let today = log.total(on: now, calendar: calendar)
        let lastDrink = ReminderPlanner.lastDrink(stored: getLastWaterAddedDate(), events: log.events, now: now) ?? now
        let rules = dayRules(on: now)
        let isBehind = { (start: Date) in
            self.adaptiveReminders && ReminderPlanner.isBehindAtTightened(
                lastDrink: start, intervalMinutes: rules.intervalMinutes, currentMl: today, targetMl: self.targetMl,
                startHour: rules.startHour, endHour: rules.endHour, calendar: calendar)
        }
        var context = ReminderPlanner.Context(
            now: now,
            lastDrink: lastDrink,
            intervalMinutes: reminderIntervalMinutes,
            activeStartHour: activeHoursStart,
            activeEndHour: activeHoursEnd,
            goalReachedToday: GoalReach.isReached(amountMl: today, goalMl: targetMl),
            behindPace: isBehind(lastDrink),
            notBefore: lastSnoozeEnd,
            resumedAt: resumedAt,
            afterCall: afterCallReminder,
            calendar: calendar,
            dayRules: dayRulesProvider(now: now),
            spacesOut: adaptiveReminders
        )
        if let resumedAt, ReminderPlanner.countsFromResume(context) { context.behindPace = isBehind(resumedAt) }
        return context
    }

    // MARK: - Objectif atteint

    func celebrateIfGoalJustReached(previousTotal: Double) {
        let calendar = Calendar.current
        let now = Date()
        let dayKey = IntakeLog.dayKey(for: now, calendar: calendar)
        guard remindersActive, !isQuietMode,
              GoalCelebration.justReached(previousTotalMl: previousTotal,
                                          newTotalMl: journal.todayTotal, goalMl: targetMl),
              lastGoalCelebrationDay != dayKey
        else { return }
        lastGoalCelebrationDay = dayKey

        let content = UNMutableNotificationContent()
        content.title = String(localized: "Goal reached!", comment: "Goal celebration notification title")
        let streak = showStreak ? currentStreak : 0
        content.body = streak > 1
            ? String(localized: "\(streak) days in a row. Well done!",
                          comment: "Goal celebration body; the number is the streak length")
            : String(localized: "You reached your daily goal. Well done!",
                     comment: "Goal celebration body without a streak")
        content.sound = .default
        let request = UNNotificationRequest(identifier: "GOAL_REACHED", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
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

    var remindersOnThisDevice: Bool {
        get { UserDefaults.standard.object(forKey: DeviceOnlyKeys.remindersOnThisDevice) as? Bool ?? true }
        set {
            objectWillChange.send()
            UserDefaults.standard.set(newValue, forKey: DeviceOnlyKeys.remindersOnThisDevice)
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
