//
//  KPICardView.swift
//  HydroBar
//
//  Carte de chiffre clé, partagée par les statistiques et le tableau de bord.
//

import SwiftUI

// MARK: - KPICardView
struct KPICardView: View {
    let title: String
    let value: String
    let unit: String
    let icon: String
    /// Ligne sous la valeur (la comparaison du tableau de bord).
    var detail: String?
    /// Vert pour une hausse ; neutre sinon, jamais de rouge (spec § 4.2).
    var detailIsRise = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Icône et Titre en haut
            HStack(spacing: 6) {
                Image(systemName: icon)
                    #if os(iOS)
                    .font(StatsFont.caption)
                    #else
                    .font(Theme.Font.caption)
                    #endif
                    .foregroundColor(.secondary)

                Text(title)
                    #if os(iOS)
                    .font(StatsFont.captionMedium)
                    #else
                    .font(Theme.Font.captionMedium)
                    #endif
                    .foregroundColor(.secondary)
                    #if os(iOS)
                    // Très grand Dynamic Type : réduit le mot avant de le couper.
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    #endif
            }

            Spacer(minLength: 0)

            // Valeur en grand et gras
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    #if os(iOS)
                    .font(BrandFonts.display(26, weight: .bold, relativeTo: .title))
                    .monospacedDigit()
                    #else
                    .font(Theme.Font.kpiValue)
                    #endif
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    // 280 pt de large sur Mac, grandes tailles de texte sur iPhone.
                    .minimumScaleFactor(0.6)

                if !unit.isEmpty {
                    Text(unit)
                        #if os(iOS)
                        .font(StatsFont.controlMedium)
                        #else
                        .font(Theme.Font.controlMedium)
                        #endif
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            if let detail {
                Text(verbatim: detail)
                    #if os(iOS)
                    .font(StatsFont.footnoteEmphasis)
                    .foregroundStyle(detailIsRise ? Brand.goal : Brand.labelOnDark2)
                    #else
                    .font(Theme.Font.footnoteEmphasis)
                    .foregroundStyle(detailIsRise ? Theme.goal : Color.secondary)
                    #endif
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        // Toute la hauteur proposée : deux cartes côte à côte, sous
        // `fixedSize(vertical:)`, ont la même hauteur.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(16)
        #if os(iOS)
        .statCardBackground(.plate)
        #else
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            // strokeBorder : le trait reste dans la tuile, sur la marge commune.
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
        )
        #endif
        .accessibilityElement(children: .combine)
    }
}
