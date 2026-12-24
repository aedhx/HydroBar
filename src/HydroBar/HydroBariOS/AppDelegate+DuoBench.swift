//
//  AppDelegate+DuoBench.swift
//  HydroBariOS
//
//  Le banc « À deux » reçoit les liens touchés. SwiftUI n'a pas d'équivalent :
//  il faut un délégué de scène, posé ici.
//

#if DEBUG
import CloudKit
import UIKit

extension AppDelegate {
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        if DuoBench.isOpen { configuration.delegateClass = DuoBenchSceneDelegate.self }
        return configuration
    }
}

final class DuoBenchSceneDelegate: UIResponder, UIWindowSceneDelegate {
    /// App fermée : le lien vient avec la scène.
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard DuoBench.isOpen else { return }
        // Absente du journal, cette ligne dit qu'aucun lien touché n'arrivera.
        DuoBench.shared.note("Prêt à recevoir un lien touché")
        if let metadata = options.cloudKitShareMetadata { DuoBench.shared.receive(metadata, cold: true) }
    }

    /// App déjà ouverte, ou en arrière-plan.
    func windowScene(_ windowScene: UIWindowScene, userDidAcceptCloudKitShareWith metadata: CKShare.Metadata) {
        guard DuoBench.isOpen else { return }
        DuoBench.shared.receive(metadata, cold: false)
    }
}
#endif
