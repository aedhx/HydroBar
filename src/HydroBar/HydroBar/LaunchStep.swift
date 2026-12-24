//
//  LaunchStep.swift
//  HydroBar
//
//  Les étapes de fin de lancement sur Mac, dans leur ordre.
//

import AppKit

/// Ce que fait `applicationDidFinishLaunching`, dans l'ordre de `finishOrder`.
///
/// La synchro démarre avant tout ce qui modifie le journal ou les réglages
/// synchronisés : un deep link `set-goal` ou `reset` qui lance l'app touche
/// des fiches qu'iCloud connaît déjà, que le filet du démarrage (les fiches
/// inconnues d'iCloud) ne rattraperait pas. Le coordinateur, lui, existe et
/// écoute dès `applicationWillFinishLaunching`.
enum LaunchStep: CaseIterable {
    /// La barre de menu : un deep link `open` y affiche le popover.
    case statusBar
    /// La synchro iCloud démarre (`startSync()`), puis les prises du widget
    /// notées app fermée sont appliquées.
    case sync
    /// Les deep links reçus pendant le lancement (`set-goal`, `reset`…).
    case queuedDeepLinks
    /// L'accueil, après au plus 3 s d'attente de la première récupération.
    case onboarding

    static let finishOrder: [LaunchStep] = [.statusBar, .sync, .queuedDeepLinks, .onboarding]
}

extension AppDelegate {
    @MainActor
    func finishLaunching(_ step: LaunchStep) {
        switch step {
        case .statusBar:
            setupStatusBar()
            #if DEBUG
            showDuoBenchIfAsked()
            #endif
        case .sync:
            startSync()
        case .queuedDeepLinks:
            DeepLinkRouter.shared.markReady()
        case .onboarding:
            showOnboardingAfterFirstFetch()
        }
    }
}
