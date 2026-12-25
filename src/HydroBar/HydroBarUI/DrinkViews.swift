//
//  DrinkViews.swift
//  HydroBar
//
//  Pièces communes des boissons : icône, pastille ronde (iPhone), pastilles
//  du formulaire « Ajouter une boisson ». iPhone dans l'identité du site, Mac
//  natif. La teinte vient de `Color(drinkTint:)` (Theme.swift).
//

import SwiftUI

/// Icône d'une boisson, dans sa teinte. Sans `label`, VoiceOver l'ignore :
/// le nom l'accompagne alors à l'écran. Sur un fond clair, une teinte pâle
/// (crème, eau claire) est assombrie pour rester lisible.
struct DrinkIcon: View {
    let drink: DrinkKind
    var textStyle: Font.TextStyle = .caption
    var label: String?
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isFelt) private var isFelt

    var body: some View {
        let image = Image(systemName: drink.symbol)
            .font(.system(textStyle, weight: .semibold))
            .foregroundStyle(color)
        if let label {
            image.accessibilityLabel(Text(verbatim: label))
        } else {
            image.accessibilityHidden(true)
        }
    }

    private var color: Color {
        if isFelt { return Color(DrinkPalette.felt(at: drink.tint, in: .of(colorScheme))) }
        let tint = DrinkPalette.tint(at: drink.tint)
        return Color(drinkTint: colorScheme == .light ? tint.legible(on: DrinkTint(hex: 0xffffff)) : tint)
    }
}

#if os(iOS)
/// iPhone : l'icône en blanc sur un disque de la teinte assombrie. Lisible
/// sur la touche (eau à 25 %) comme sur son flash et sur une pastille choisie
/// (bleu action), même pour une boisson à la teinte de l'eau : jamais de
/// blanc sur `#0a84ff`, le disque (`DrinkTint.badgeDisc`) est assombri.
struct DrinkBadge: View {
    let drink: DrinkKind
    let diameter: CGFloat
    @Environment(\.isFelt) private var isFelt

    var body: some View {
        if isFelt { FeltDrinkBadge(drink: drink, diameter: diameter) } else { GlassDrinkBadge(drink: drink, diameter: diameter) }
    }
}

/// La pastille du Verre, sans condition : dans le menu de « Maintenir pour
/// ajouter », une condition dans l'étiquette la décale d'un pixel.
struct GlassDrinkBadge: View {
    let drink: DrinkKind
    let diameter: CGFloat

    var body: some View {
        DrinkGlyph(drink: drink, diameter: diameter)
            .background(Circle().fill(Color(drinkTint: DrinkPalette.tint(at: drink.tint).badgeDisc)))
            .accessibilityHidden(true)
    }
}

/// Le même disque, en feutrine.
struct FeltDrinkBadge: View {
    let drink: DrinkKind
    let diameter: CGFloat

    var body: some View {
        DrinkGlyph(drink: drink, diameter: diameter)
            .background { FeltFill(.capsule, tone: FeltTone(DrinkPalette.tint(at: drink.tint).badgeDisc), lift: .badge) }
            .accessibilityHidden(true)
    }
}

private struct DrinkGlyph: View {
    let drink: DrinkKind
    let diameter: CGFloat

    var body: some View {
        Image(systemName: drink.symbol)
            .font(.system(size: diameter * 0.52, weight: .semibold))
            .foregroundStyle(Brand.labelOnAction)
            .frame(width: diameter, height: diameter)
    }
}
#endif

/// Pastilles de boissons : les visibles (eau d'abord), celle choisie dans
/// « Toutes… » si elle est masquée, puis « Toutes… » (liste complète).
struct DrinkChipRow: View {
    @ObservedObject var manager: HydrationManager
    @Binding var selectedID: String
    /// La boisson dite par la phrase, en tête : hors champ, on la validerait sans la voir.
    var firstID: String?
    #if os(iOS)
    @ScaledMetric(relativeTo: .subheadline) private var badgeSize: CGFloat = 22
    #endif
    @Environment(\.isFelt) private var isFelt

    private var chips: [DrinkKind] {
        var drinks = manager.visibleDrinks
        if !drinks.contains(where: { $0.id == selectedID }) {
            drinks.append(manager.drink(withID: selectedID))
        }
        guard let firstID else { return drinks }
        return [manager.drink(withID: firstID)] + drinks.filter { $0.id != firstID }
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(chips) { drink in
                    let isSelected = drink.id == selectedID
                    Button { selectedID = drink.id } label: {
                        chip(isSelected: isSelected) {
                            icon(for: drink, isSelected: isSelected)
                            Text(verbatim: manager.drinkName(drink))
                        }
                    }
                    #if os(macOS)
                    .popoverPlainButton(radius: 12)
                    #else
                    .buttonStyle(.plain)
                    #endif
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
                Menu {
                    ForEach(manager.selectableDrinks) { drink in
                        Button { selectedID = drink.id } label: {
                            Label(manager.drinkName(drink), systemImage: drink.symbol)
                        }
                    }
                } label: {
                    chip(isSelected: false, hasIcon: false) {
                        Text("All…", comment: "Drink picker: show every drink")
                    }
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .fixedSize()
                #if os(macOS)
                .popoverFocusRing(radius: 12)
                #endif
            }
            #if os(macOS)
            .padding(isFelt ? 4 : 0)
            #endif
        }
        #if os(macOS)
        // La rangée défile et se découpe : la place de l'anneau du clavier, reprise à la marge.
        .padding(isFelt ? -4 : 0)
        #endif
        #if os(iOS)
        // La rangée défile : un fondu au bord droit le dit, plutôt qu'une
        // pastille coupée net. La marge laisse « Toutes… » sortir du fondu.
        .contentMargins(.trailing, 28, for: .scrollContent)
        // Sous la Feutrine, les brins et l'ombre des pastilles dépassent de la rangée.
        .scrollClipDisabled(isFelt)
        .mask {
            LinearGradient(stops: [.init(color: .black, location: 0.86), .init(color: .clear, location: 1)],
                           startPoint: .leading, endPoint: .trailing)
                .padding(.vertical, isFelt ? -8 : 0)
                .padding(.leading, isFelt ? -4 : 0)
        }
        #endif
    }

    #if os(iOS)
    private func icon(for drink: DrinkKind, isSelected: Bool) -> some View {
        DrinkBadge(drink: drink, diameter: badgeSize)
    }

    /// iPhone : pastille de 44 pt, verre clair, bleu action une fois choisie.
    /// Le disque se pose à égale distance du haut, du bas et du bord gauche.
    private func chip<Content: View>(isSelected: Bool, hasIcon: Bool = true,
                                     @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 6) { content() }
            .font(BrandFonts.text(14, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(isSelected ? Brand.labelOnAction : Brand.labelOnDark)
            .lineLimit(1)
            .padding(.leading, hasIcon ? 11 : 14)
            .padding(.trailing, 14)
            .frame(minHeight: 44)
            .background {
                if isSelected {
                    PieceFill(Capsule(), Brand.action, felt: FeltFill(.capsule, \.action, lift: .badge))
                } else {
                    PieceFill(Capsule(), Brand.pillFill, felt: FeltFill(.capsule, \.key, lift: .badge))
                }
            }
            .contentShape(Capsule())
    }
    #else
    /// Sur la pastille bleue de la Feutrine, l'icône est blanche : celle de l'eau s'y perdrait.
    @ViewBuilder private func icon(for drink: DrinkKind, isSelected: Bool) -> some View {
        if isFelt, isSelected {
            Image(systemName: drink.symbol).font(.system(.subheadline, weight: .semibold)).accessibilityHidden(true)
        } else {
            DrinkIcon(drink: drink, textStyle: .subheadline)
        }
    }

    /// Mac : pastille native, soulignée de la couleur d'accent une fois choisie.
    private func chip<Content: View>(isSelected: Bool, hasIcon: Bool = true,
                                     @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 4) { content() }
            .font(Theme.Font.callout)
            .lineLimit(1)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .modifier(DrinkChipSurface(isSelected: isSelected))
            .contentShape(Capsule())
    }
    #endif
}

#if os(macOS)
/// La pastille du Mac : teinte et trait du Verre, ou une pièce de feutrine, bleue une fois choisie.
private struct DrinkChipSurface: ViewModifier {
    let isSelected: Bool
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        if isFelt {
            content
                .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(Theme.label))
                .background { FeltFill(.capsule, isSelected ? \.action : \.key, lift: .badge) }
        } else {
            content
                .background(Capsule().fill(isSelected ? Color.accentColor.opacity(0.18) : Theme.presetFill))
                .overlay(Capsule().strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 1))
        }
    }
}
#endif
