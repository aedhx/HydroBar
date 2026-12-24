//
//  ChallengeChooserSheet.swift
//  HydroBariOS
//
//  Le choix des défis en feuille (le contenu de Réglages › Défis) : ouvert
//  par « Choisir un défi » de la pastille, par « Voir les défis » de
//  l'accueil et par l'astuce Défis (spec 2026-12-21, écarts 1 et 9).
//

import SwiftUI

struct ChallengeChooserSheet: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ChallengesSettingsForm(manager: manager)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button { dismiss() } label: { Text("Done", comment: "Button to close a sheet") }
                    }
                }
        }
        .feltSheet()
    }
}
