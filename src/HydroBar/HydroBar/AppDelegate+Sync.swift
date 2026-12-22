//
//  AppDelegate+Sync.swift
//  HydroBar
//
//  Démarrage de la synchro iCloud sur Mac et question du nouveau compte
//  (spec § 5.3). La récupération à l'ouverture du popover est dans
//  `togglePopover(for:)`.
//

import AppKit
import Combine

extension AppDelegate {
    /// À la fin du lancement. Synchro coupée par sa barrière (build non signé,
    /// `-HBSync off`) : rien ne touche CloudKit.
    @MainActor
    func startSync() {
        let sync = AppSync.coordinator
        sync.activate()
        HydrationManager.shared.repairDoubledLegacyHistory()
        // Les prises du widget notées app fermée, une fois la synchro à
        // l'écoute : elles partent vers iCloud comme les autres.
        HydrationManager.shared.applyPendingWidgetDrinks()
        // Les notifications silencieuses de CloudKit réveillent CKSyncEngine.
        if sync.gate.allowsSync { NSApplication.shared.registerForRemoteNotifications() }
        sync.$pendingAccountQuestion
            .removeDuplicates()
            .filter { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.askAboutNewICloudAccount() }
            .store(in: &syncObservers)
        // Rappels allumés par l'iPhone sur un Mac jamais interrogé : la
        // demande d'autorisation suit la première récupération.
        if sync.isAwaitingFirstFetch {
            Task {
                await sync.waitForFirstFetch(timeout: .seconds(30))
                HydrationManager.shared.refreshNotificationAuthorization()
            }
        }
    }

    /// Premier lancement avec une synchro qui démarre : comme sur iPhone
    /// (spec § 7), l'accueil attend au plus 3 s la première récupération ;
    /// si des données arrivent, il est sauté. Synchro coupée par sa barrière
    /// ou l'interrupteur : décision immédiate, comme avant.
    @MainActor
    func showOnboardingAfterFirstFetch() {
        let sync = AppSync.coordinator
        guard sync.isAwaitingFirstFetch else { return OnboardingWindowController.shared.showIfNeeded() }
        Task {
            await sync.waitForFirstFetch(timeout: .seconds(3))
            OnboardingWindowController.shared.showIfNeeded()
        }
    }

    /// Spec § 5.3, point 5 : rien n'est fusionné sans accord.
    @MainActor
    private func askAboutNewICloudAccount() {
        let alert = NSAlert()
        alert.messageText = String(localized: "New iCloud account. Merge your data with this account?",
                                   comment: "Question when the device signs in to another iCloud account")
        alert.informativeText = String(localized: "Keep Separate turns iCloud sync off on this device. Your data stays here.",
                                       comment: "Explanation of the new iCloud account question")
        alert.addButton(withTitle: String(localized: "Merge", comment: "Button: merge local data with the new iCloud account"))
        alert.addButton(withTitle: String(localized: "Keep Separate", comment: "Button: do not merge with the new iCloud account"))
        NSApp.activate()
        let merge = alert.runModal() == .alertFirstButtonReturn
        Task { await AppSync.coordinator.resolveNewAccount(merge: merge) }
    }
}
