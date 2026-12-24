//
//  StatsComponents.swift
//  HydroBar
//
//  Created by Antoine DX on 13/01/2026.
//

import SwiftUI

// MARK: - StatsSection

/// Une section des statistiques : son titre, puis son contenu. Le même écart
/// entre les deux partout — chaque section réglait le sien, et chaque bloc sa
/// marge.
struct StatsSection<Content: View>: View {
    private let title: Text
    private let content: Content
    #if os(iOS)
    /// Sur iPhone, le contenu repose sur une vitre ; la carte du récap, déjà
    /// pleine, s'en passe.
    private var glassed = true

    func plain() -> StatsSection {
        var copy = self
        copy.glassed = false
        return copy
    }
    #endif

    init(_ title: Text, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.title) {
            title
                #if os(iOS)
                .font(BrandFonts.display(18, weight: .bold, relativeTo: .headline))
                #else
                .font(Theme.Font.bodyEmphasis)
                #endif
                .foregroundStyle(Theme.label)
                .accessibilityAddTraits(.isHeader)

            #if os(iOS)
            if glassed {
                content
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .statCardBackground()
            } else {
                content
            }
            #else
            content
            #endif
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - StatsEmptyState

/// Bloc sans données : une icône et une phrase centrées, dans un cadre de la
/// largeur des autres blocs. C'était une phrase seule, avec son propre retrait.
struct StatsEmptyState: View {
    let systemImage: String
    let message: Text

    var body: some View {
        VStack(spacing: Theme.Spacing.title) {
            Image(systemName: systemImage)
                .font(.system(size: 20, weight: .light))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)

            message
                #if os(iOS)
                .font(StatsFont.callout)
                #else
                .font(Theme.Font.callout)
                #endif
                .foregroundStyle(Theme.label2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Theme.Spacing.tile)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .fill(Theme.label.opacity(0.03))
        )
        .overlay(
            // Pointillés, comme les cases hors période de la heatmap : « rien
            // ici pour l'instant ».
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Theme.label2.opacity(0.3),
                              style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
        )
    }
}

// MARK: - Bulle de valeur

extension View {
    /// Bulle affichée sur un graphique pour le jour ou l'heure pointés.
    func statsTooltip() -> some View {
        padding(6)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: Theme.Radius.row))
    }
}
