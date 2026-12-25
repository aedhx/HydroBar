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
            // À même le ciel : la grande carte commence dessous.
            bar
            Rectangle().fill(.clear).frame(height: 1)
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

    func body(content: Content) -> some View {
        if isFelt {
            let palette = FeltPalette.of(scheme)
            content
                // Un seul niveau : les menus du système prennent le deuxième et le troisième pour leur fond.
                .foregroundStyle(Color(palette.ink))
                .tint(Color(palette.accent))
                .buttonStyle(FeltPopoverButtonStyle())
                // Le ciel est un carreau qui se répète : la hauteur animée du popover ne redessine rien.
                // Il déborde jusque dans la flèche, que le système découpe.
                .background { FeltCloth(\.sky).padding(-24) }
        } else {
            content
                .background(.regularMaterial)
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        }
    }
}
