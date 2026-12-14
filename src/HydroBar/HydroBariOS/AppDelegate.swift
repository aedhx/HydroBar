//
//  AppDelegate.swift
//  HydroBariOS
//
//  Délégué des notifications : il doit être en place avant la fin du
//  lancement, sinon une action choisie app fermée (« Ajouter 25 cl ») se perd.
//

import UIKit
import UserNotifications

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        _ = HydrationManager.shared
        let sync = AppSync.coordinator
        sync.activate()
        // Les prises du widget notées app fermée, une fois la synchro à
        // l'écoute : elles partent vers iCloud comme les autres.
        HydrationManager.shared.applyPendingWidgetDrinks()
        // Les notifications silencieuses de CloudKit réveillent CKSyncEngine.
        if sync.gate.allowsSync { application.registerForRemoteNotifications() }
        // Santé ne réveille l'app pour une séance que si l'observateur est
        // posé pendant le lancement (spec Santé § 3.4).
        MainActor.assumeIsolated { WorkoutObserver.shared.updateObservation() }
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        let typedText = (response as? UNTextInputNotificationResponse)?.userText
        let action = response.actionIdentifier
        let userInfo = response.notification.request.content.userInfo
        let bonusKey = userInfo[WorkoutReminder.bonusKeyInfo] as? String
        let bonusMl = userInfo[WorkoutReminder.bonusMlInfo] as? Double
        let issuedAt = response.notification.date
        await MainActor.run {
            if action == WorkoutReminder.dismissAction {
                // « Non merci » : l'item est écarté, la plaque ne le reproposera pas.
                if let bonusKey, HydrationManager.shared.dismissWorkoutBonusFromNotification(key: bonusKey, issuedAt: issuedAt) {
                    GoalBonusCenter.shared.update()
                }
            } else if action == WorkoutReminder.bonusAction {
                // « Ajouter 40 cl à l'objectif du jour » : mêmes gardes qu'à
                // l'écran, relues maintenant (Retirer, heure limite, médical).
                if let bonusKey, let bonusMl,
                   HydrationManager.shared.acceptWorkoutBonusFromNotification(key: bonusKey, amountMl: bonusMl, issuedAt: issuedAt) {
                    GoalBonusCenter.shared.update()
                }
            } else {
                HydrationManager.shared.handleNotificationAction(action, typedText: typedText)
            }
            HydrationManager.shared.flushPendingWrites()
        }
    }

    /// Comme sur Mac : les rappels s'affichent même app ouverte.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .badge]
    }
}
