//
//  AppDelegate.swift
//  HydroBariOS
//
//  Délégué des notifications : il doit être en place avant la fin du
//  lancement, sinon une action choisie app fermée (« Ajouter 25 cl ») se perd.
//  Il porte aussi le pack Soutien, démarré à chaque lancement, y compris en
//  arrière-plan : le cliché du widget y est réécrit sans aucune scène.
//

import Combine
import UIKit
import UserNotifications

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    /// Pack Soutien : achat intégré sur iPhone, toujours la version App Store.
    /// Injecté dans les vues par HydroBariOSApp. L'AppDelegate est créé par
    /// SwiftUI sur le fil principal.
    let support = MainActor.assumeIsolated { SupportStore(flavour: .appStore) }
    private var supportSubscription: AnyCancellable?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        let manager = HydrationManager.shared
        // Le manager n'importe pas StoreKit : il reçoit le seul booléen, et
        // seulement une fois l'état établi.
        supportSubscription = support.isUnlockedPublisher
            .sink { manager.applySupportState(unlocked: $0) }
        support.start()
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
