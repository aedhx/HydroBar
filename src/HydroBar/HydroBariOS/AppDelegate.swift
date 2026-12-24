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
        let sync = AppSync.coordinator
        sync.activate()
        manager.repairDoubledLegacyHistory()
        // Les prises du widget notées app fermée, une fois la synchro à
        // l'écoute : elles partent vers iCloud comme les autres.
        manager.applyPendingWidgetDrinks()
        // Les notifications silencieuses de CloudKit réveillent CKSyncEngine.
        if sync.gate.allowsSync { application.registerForRemoteNotifications() }
        // Santé ne réveille l'app pour une séance que si l'observateur est
        // posé pendant le lancement (spec Santé § 3.4).
        MainActor.assumeIsolated { WorkoutObserver.shared.updateObservation() }
        // Le manager n'importe pas StoreKit : il reçoit le seul booléen, et
        // seulement une fois l'état établi.
        supportSubscription = support.isUnlockedPublisher
            .sink { manager.applySupportState(unlocked: $0) }
        support.start()
        prepareFelt()
        return true
    }

    /// Dès qu'un écran va s'afficher, session nouvelle ou reprise : `configurationForConnecting`
    /// n'est promis que pour une session nouvelle. Réveillée en arrière-plan, l'app n'arrive pas ici et ne dessine rien.
    private func prepareFelt() {
        NotificationCenter.default.addObserver(forName: UIScene.willConnectNotification, object: nil, queue: nil) { _ in
            MainActor.assumeIsolated { FeltReserveKeeper.prepareAtLaunch() }
        }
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
            // L'app a pu dormir depuis hier : l'instantané écrit plus bas doit
            // porter le total d'aujourd'hui et les touches du widget.
            HydrationManager.shared.prepareForOutsideAction()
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
