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
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        let typedText = (response as? UNTextInputNotificationResponse)?.userText
        await MainActor.run {
            HydrationManager.shared.handleNotificationAction(response.actionIdentifier, typedText: typedText)
            HydrationManager.shared.flushPendingWrites()
        }
    }

    /// Comme sur Mac : les rappels s'affichent même app ouverte.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .badge]
    }
}
