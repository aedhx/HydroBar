//
//  SupportNudgeCard.swift
//  HydroBariOS
//
//  La mention unique du pack Soutien sur Aujourd'hui, après 7 jours réguliers
//  (spec pack-soutien § 6), au format commun des plaques (spec Accueil « Et
//  aussi » § 7 a) : titre, phrase, « Découvrir » et ✕. « Découvrir », ✕ ou le
//  balayage l'écartent pour de bon (l'hôte écrit `supportNudgeShown`).
//

import SwiftUI

struct SupportNudgeCard: View {
    let onDiscover: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        PlateView(symbol: "heart.fill", symbolColor: Brand.waterLight,
                  title: String(localized: "7 days with HydroBar",
                                comment: "Today plate title: shown once after 7 regular days, invites to support the app"),
                  message: String(localized: "HydroBar is free: if it helps you, you can support it.",
                                  comment: "Today plate message under “7 days with HydroBar”"),
                  actionTitle: String(localized: "Discover",
                                      comment: "Support card button: opens the support page in Settings"),
                  onAction: onDiscover, onDismiss: onDismiss)
    }
}
