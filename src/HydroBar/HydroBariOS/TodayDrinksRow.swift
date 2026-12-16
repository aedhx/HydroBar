//
//  TodayDrinksRow.swift
//  HydroBariOS
//
//  « Boissons du jour » sous l'anneau (spec Boissons sous l'anneau § 2) :
//  seulement les jours où une autre boisson que l'eau a été bue. Pastille,
//  nom et part comptée de chaque boisson, l'eau d'abord : la ligne fait la
//  somme de la légende « 1,8 L / 2 L ». Toucher ouvre le Journal du jour.
//  L'anneau, lui, reste à la couleur de l'eau.
//

import SwiftUI

/// Des valeurs, pas le manager : la vitre se redessine 20 fois par seconde
/// pendant « Maintenir pour ajouter », la ligne seulement si ses parts changent.
struct TodayDrinksRow: View, Equatable {
    let parts: [TodayDrinks.Part]
    let unit: AppUnit
    /// Pour retrouver le nom et la pastille d'une boisson perso.
    let customDrinks: [DrinkKind]
    let onOpenLog: () -> Void
    @ScaledMetric(relativeTo: .footnote) private var badgeSize: CGFloat = 18
    @ScaledMetric(relativeTo: .footnote) private var chevronSize: CGFloat = 12

    /// Les données seules.
    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.parts == rhs.parts && lhs.unit == rhs.unit && lhs.customDrinks == rhs.customDrinks
    }

    var body: some View {
        // Coins de 22 pt : une capsule sur une ligne, propre sur deux.
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        Button(action: onOpenLog) {
            HStack(spacing: 8) {
                // Les noms si la ligne tient ; sinon pastilles et quantités ;
                // aux tailles d'accessibilité, à la ligne. Rien n'est tronqué.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { segments(showsNames: true) }
                    HStack(spacing: 8) { segments(showsNames: false) }
                    ChipFlowLayout(spacing: 10) { segments(showsNames: false, dots: false) }
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: chevronSize, weight: .semibold))
                    .foregroundStyle(Brand.labelOnDark2)
                    .accessibilityHidden(true)
            }
            .font(BrandFonts.text(14, weight: .medium, relativeTo: .footnote))
            .monospacedDigit()
            .padding(.leading, 12)
            .padding(.trailing, 14)
            .padding(.vertical, 6)
            .frame(minHeight: 44)
            .background(shape.fill(Brand.glassControl))
            .overlay(shape.strokeBorder(Brand.keyRim, lineWidth: 1))
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        // Un seul élément : le titre, la liste en valeur (noms toujours lus).
        .accessibilityLabel(Text("Today's Drinks",
                                 comment: "Today: the drinks row under the ring, and its block name in edit mode"))
        .accessibilityValue(Text(verbatim: summary))
        .accessibilityHint(Text("Counted toward your goal. Opens today's log.",
                                comment: "VoiceOver hint of the drinks row under the ring on Today"))
    }

    /// Les segments, séparés par le point de la légende de l'anneau (sauf à la ligne).
    @ViewBuilder
    private func segments(showsNames: Bool, dots: Bool = true) -> some View {
        ForEach(Array(parts.enumerated()), id: \.element.id) { index, part in
            if dots && index > 0 {
                Circle().fill(Brand.labelOnDark2.opacity(0.5)).frame(width: 3, height: 3)
            }
            HStack(spacing: 5) {
                badge(part)
                if showsNames {
                    Text(verbatim: name(part))
                        .foregroundStyle(Brand.labelOnDark2)
                }
                Text(verbatim: unit.format(ml: part.hydratedMl))
                    .foregroundStyle(Brand.labelOnDark)
                    .contentTransition(.numericText(value: part.hydratedMl))
            }
            .lineLimit(1)
            .fixedSize()
        }
    }

    /// La pastille de la boisson ; « Autres » : points de suspension sur un disque neutre.
    /// Une boisson inconnue (supprimée) passe par `resolveShowingUnknown` : nom et icône de repli.
    @ViewBuilder
    private func badge(_ part: TodayDrinks.Part) -> some View {
        if let id = part.drinkID {
            DrinkBadge(drink: DrinkCatalog.resolveShowingUnknown(id, custom: customDrinks), diameter: badgeSize)
        } else {
            Image(systemName: "ellipsis")
                .font(.system(size: badgeSize * 0.52, weight: .bold))
                .foregroundStyle(Brand.labelOnDark)
                .frame(width: badgeSize, height: badgeSize)
                .background(Circle().fill(Brand.pillFill))
                .accessibilityHidden(true)
        }
    }

    private func name(_ part: TodayDrinks.Part) -> String {
        guard let id = part.drinkID else {
            return String(localized: "Others", comment: "Monthly recap drinks line: the drinks beyond the first three")
        }
        return DrinkCatalog.displayName(DrinkCatalog.resolveShowingUnknown(id, custom: customDrinks))
    }

    /// « Eau 1,2 L, Café 0,3 L, Thé 0,2 L » pour VoiceOver.
    private var summary: String {
        parts.map { "\(name($0)) \(unit.format(ml: $0.hydratedMl))" }.joined(separator: ", ")
    }
}
