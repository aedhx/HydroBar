//
//  LaunchOrderTests.swift
//  HydroBarTests
//
//  Fin du lancement sur Mac : la synchro écoute et démarre avant les deep
//  links mis en attente, qui peuvent modifier des fiches qu'iCloud connaît.
//

import Testing
@testable import HydroBar

@MainActor @Test func syncStartsBeforeTheDeepLinksQueuedAtLaunch() {
    let order = LaunchStep.finishOrder
    #expect(order.count == LaunchStep.allCases.count)
    #expect(Set(order) == Set(LaunchStep.allCases))
    guard let sync = order.firstIndex(of: .sync),
          let deepLinks = order.firstIndex(of: .queuedDeepLinks),
          let statusBar = order.firstIndex(of: .statusBar),
          let onboarding = order.firstIndex(of: .onboarding) else { return }
    // `set-goal` ou `reset` d'un lancement à froid : sans abonné, le réglage
    // et l'objectif du jour ne partiraient jamais.
    #expect(sync < deepLinks)
    // Un deep link `open` affiche le popover de la barre de menu.
    #expect(statusBar < deepLinks)
    // L'accueil attend la première récupération.
    #expect(sync < onboarding)
}
