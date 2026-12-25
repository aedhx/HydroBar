//
//  DrinkBreakdownView.swift
//  HydroBar
//
//  Carte « Boissons » (période du tableau de bord) : une barre empilée en part comptée et ses
//  légendes. L'anneau, lui, reste à la couleur de l'eau (spec § 3.1).
//

import SwiftUI

/// Des valeurs, pas le manager (revue finale, I-1).
struct DrinkBreakdownView: View, Equatable {
    let slices: [DrinkBreakdown.Slice]
    let unit: AppUnit
    /// Pour retrouver le nom, l'icône et la teinte d'une boisson perso.
    let customDrinks: [DrinkKind]

    /// Fin liseré entre deux segments, pour distinguer des teintes voisines.
    private let gap: CGFloat = 2
    /// Colonne des icônes, de largeur fixe : les noms s'alignent.
    @ScaledMetric(relativeTo: .callout) private var iconWidth: CGFloat = 22

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isFelt) private var isFelt
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            GeometryReader { proxy in
                let usable = max(proxy.size.width - gap * CGFloat(max(slices.count - 1, 0)), 0)
                HStack(spacing: gap) {
                    ForEach(slices) { slice in
                        Rectangle()
                            .fill(color(of: slice))
                            .frame(width: usable * slice.share)
                    }
                }
            }
            .frame(height: 12)
            .clipShape(Capsule())
            .accessibilityHidden(true)

            // Mêmes pourcentages que la ligne de la carte de partage.
            let percents = DrinkBreakdown.percents(of: slices)
            ForEach(Array(zip(slices, percents)), id: \.0.id) { slice, percent in
                legend(slice, percent: percent)
                #if os(iOS)
                .font(StatsFont.callout)
                #else
                .font(Theme.Font.callout)
                #endif
                .accessibilityElement(children: .combine)
            }
        }
    }

    /// Une boisson et sa part. Aux tailles d'accessibilité, les chiffres passent sous le nom, qui reste entier.
    @ViewBuilder private func legend(_ slice: DrinkBreakdown.Slice, percent: Int) -> some View {
        let drink = drink(of: slice), name = Text(verbatim: DrinkCatalog.displayName(drink)).foregroundStyle(primaryLabel)
        let amount = Text(verbatim: unit.format(ml: slice.hydratedMl)).monospacedDigit().foregroundStyle(primaryLabel)
        let share = Text(verbatim: DrinkBreakdown.percentText(percent)).monospacedDigit().foregroundStyle(secondaryLabel)
        if dynamicTypeSize.isAccessibilitySize {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                DrinkIcon(drink: drink, textStyle: .callout)
                    .frame(width: iconWidth)
                VStack(alignment: .leading, spacing: 2) {
                    name.fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 12) {
                        amount
                        share
                    }
                }
                Spacer(minLength: 0)
            }
        } else {
            HStack(spacing: 8) {
                DrinkIcon(drink: drink, textStyle: .callout)
                    .frame(width: iconWidth)
                name.lineLimit(1)
                Spacer(minLength: 8)
                amount
                share.frame(minWidth: 40, alignment: .trailing)
            }
        }
    }

    /// Les données seules.
    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.slices == rhs.slices && lhs.unit == rhs.unit && lhs.customDrinks == rhs.customDrinks
    }

    #if os(iOS)
    private var primaryLabel: Color { Brand.labelOnDark }
    private var secondaryLabel: Color { Brand.labelOnDark2 }
    #else
    private var primaryLabel: ThemedLabel { Theme.label }
    private var secondaryLabel: ThemedLabel { Theme.label2 }
    #endif

    /// Historique : un identifiant inconnu n'est pas compté comme de l'eau.
    private func drink(of slice: DrinkBreakdown.Slice) -> DrinkKind {
        DrinkCatalog.resolveShowingUnknown(slice.drinkID, custom: customDrinks)
    }

    private func color(of slice: DrinkBreakdown.Slice) -> Color {
        let tint = drink(of: slice).tint
        return isFelt ? Color(DrinkPalette.felt(at: tint, in: .of(colorScheme))) : Color(drinkTint: DrinkPalette.tint(at: tint))
    }
}
