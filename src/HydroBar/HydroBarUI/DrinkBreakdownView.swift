//
//  DrinkBreakdownView.swift
//  HydroBar
//
//  Carte « Boissons » (période du tableau de bord) : une barre empilée en part comptée et ses
//  légendes. L'anneau, lui, reste à la couleur de l'eau (spec § 3.1).
//

import SwiftUI

struct DrinkBreakdownView: View {
    @ObservedObject var manager: HydrationManager
    let slices: [DrinkBreakdown.Slice]

    /// Fin liseré entre deux segments, pour distinguer des teintes voisines.
    private let gap: CGFloat = 2
    /// Colonne des icônes, de largeur fixe : les noms s'alignent.
    @ScaledMetric(relativeTo: .callout) private var iconWidth: CGFloat = 22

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

            ForEach(slices) { slice in
                let drink = drink(of: slice)
                HStack(spacing: 8) {
                    DrinkIcon(drink: drink, textStyle: .callout)
                        .frame(width: iconWidth)
                    Text(verbatim: manager.drinkName(drink))
                        .foregroundStyle(primaryLabel)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text(verbatim: manager.displayValue(for: slice.hydratedMl))
                        .monospacedDigit()
                        .foregroundStyle(primaryLabel)
                    Text(verbatim: slice.share.formatted(.percent.precision(.fractionLength(0))))
                        .monospacedDigit()
                        .foregroundStyle(secondaryLabel)
                        .frame(minWidth: 40, alignment: .trailing)
                }
                #if os(iOS)
                .font(StatsFont.callout)
                #else
                .font(Theme.Font.callout)
                #endif
                .accessibilityElement(children: .combine)
            }
        }
    }

    #if os(iOS)
    private var primaryLabel: Color { Brand.labelOnDark }
    private var secondaryLabel: Color { Brand.labelOnDark2 }
    #else
    private var primaryLabel: Color { .primary }
    private var secondaryLabel: Color { .secondary }
    #endif

    /// Historique : un identifiant inconnu n'est pas compté comme de l'eau.
    private func drink(of slice: DrinkBreakdown.Slice) -> DrinkKind {
        DrinkCatalog.resolveShowingUnknown(slice.drinkID, custom: manager.customDrinks)
    }

    private func color(of slice: DrinkBreakdown.Slice) -> Color {
        Color(drinkTint: DrinkPalette.tint(at: drink(of: slice).tint))
    }
}
