//
//  PopoverGround.swift
//  HydroBar
//
//  Le popover selon le thème : son en-tête et son fond. Le verre dépoli, ou
//  le ciel de feutrine, abricot le jour et bleu nuit la nuit, qui suit
//  l'apparence du Mac.
//

import SwiftUI

/// Statistiques à gauche, le titre, les Réglages à droite.
struct PopoverHeader: View {
    let title: String
    let isStatistics: Bool
    let onToggleStatistics: () -> Void
    @Environment(\.isFelt) private var isFelt

    var body: some View {
        if isFelt {
            // À même le ciel, le même carreau au même endroit : ce qui défile passe dessous.
            VStack(spacing: 0) {
                bar
                Color.clear.frame(height: 1)
            }
            .background { FeltCloth(\.sky).padding(-PopoverSky.bleed).padding(.bottom, PopoverSky.bleed) }
            .zIndex(1)
        } else {
            // Un fond, pour une meilleure visibilité.
            bar.background(.ultraThinMaterial)
            Divider()
        }
    }

    private var bar: some View {
        HStack {
            Button(action: onToggleStatistics) {
                Image(systemName: "chart.bar.fill")
                    .font(Theme.Font.control)
                    .foregroundStyle(isStatistics ? ThemedColor(Theme.water, \.skyAccent) : ThemedColor(.secondary, \.skyInk2))
            }
            .popoverPlainButton()
            .help(String(localized: "Statistics", comment: "Title for statistics view"))
            .accessibilityLabel(Text("Statistics", comment: "Title for statistics view"))
            .accessibilityAddTraits(isStatistics ? .isSelected : [])

            Spacer()

            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.label)

            Spacer()

            // Ouvre la fenêtre de réglages (v2).
            Button(action: { SettingsWindowController.shared.show() }) {
                Image(systemName: "gearshape.fill")
                    .font(Theme.Font.control)
                    .foregroundStyle(ThemedColor(.secondary, \.skyInk2))
            }
            .popoverPlainButton()
            .help(String(localized: "Settings", comment: "Title for settings view"))
            .accessibilityLabel(Text("Settings", comment: "Title for settings view"))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
}

/// Le fond du popover, et ce que tout son contenu hérite. À poser sous `CardStyleRoot`.
struct PopoverGround: ViewModifier {
    @Environment(\.isFelt) private var isFelt
    @Environment(\.colorScheme) private var scheme

    /// Un seul chemin pour les deux thèmes : passer de l'un à l'autre garde la saisie en cours et le jour ouvert.
    func body(content: Content) -> some View {
        let palette = FeltPalette.of(scheme)
        content
            // Pas `foregroundStyle` : sous le Verre, même `.primary` changerait les champs et les liens du
            // système. Et un seul niveau : ses menus prennent le deuxième et le troisième pour leur fond.
            .foregroundColor(isFelt ? Color(palette.ink) : nil)
            .tint(isFelt ? Color(palette.accent) : nil)
            .background(isFelt ? AnyShapeStyle(.clear) : AnyShapeStyle(.regularMaterial))
            .cornerRadius(isFelt ? 0 : 16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(isFelt ? 0 : 0.1), lineWidth: 1)
            )
            .background { if isFelt { PopoverSky() } }
    }
}

/// Le ciel derrière tout. Le carreau de feutrine se répète et déborde dans la flèche, que le système
/// découpe. Plus loin, un simple aplat, qui ne pèse rien : pendant qu'une hauteur s'anime, la
/// fenêtre peut dépasser le contenu de plusieurs centaines de points.
struct PopoverSky: View {
    static let bleed: CGFloat = 24, reach: CGFloat = 900
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            Color(FeltPalette.of(scheme).sky).padding(.horizontal, -Self.bleed).padding(.vertical, -Self.reach)
            FeltCloth(\.sky).padding(-Self.bleed)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
