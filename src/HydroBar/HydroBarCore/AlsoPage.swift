//
//  AlsoPage.swift
//  HydroBar
//
//  La page « Et aussi » de l'accueil (spec 2026-12-21 § 2.2) : le lien App
//  Store, en un seul endroit, et ce que dit la carte « L'autre appareil »
//  selon l'état de la synchro. Les textes sont dans AlsoPageText (HydroBarUI).
//

import Foundation

enum AppLinks {
    /// La fiche App Store : achat universel, la même pour l'iPhone et le Mac.
    static let appStore = URL(string: "https://apps.apple.com/app/id6822246305")!
}

enum AlsoPage {
    enum Platform {
        case iPhone, mac
    }

    /// Ce que la carte « L'autre appareil » dit de la synchro.
    enum SyncNote: Equatable {
        /// « Tout se synchronise par iCloud, sans compte HydroBar. »
        case synced
        /// La même phrase, plus « Connectez-vous à iCloud… ».
        case signIn
        /// Synchro coupée ou build sans iCloud : rien sur la synchro.
        case hidden
    }

    static func syncNote(for state: SyncState) -> SyncNote {
        switch state {
        case .disabled: .hidden
        case .noAccount: .signIn
        default: .synced
        }
    }

    /// Le défi cité en exemple, nommé par le catalogue (`ChallengeText`).
    static let featuredChallenge: ChallengeID = .noSoda
}
