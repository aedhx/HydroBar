//
//  FeltSheet.swift
//  HydroBariOS
//
//  Les feuilles du système hors des Réglages (choix et détail d'un défi, pause
//  de la série, édition d'une touche, fiche de « Comprendre »). Sous la
//  Feutrine : le ciel derrière, des lignes crème ou nuit. Sous le Verre, et dans
//  les Réglages, qui restent en Verre, rien ne change : chaque modificateur rend
//  la vue telle quelle.
//

import SwiftUI

extension View {
    /// La feuille : le ciel, l'apparence du système et la teinte des boutons de barre.
    func feltSheet() -> some View { modifier(FeltSheetLook()) }

    /// Le formulaire laisse voir le ciel.
    func feltForm() -> some View { modifier(FeltFormLook()) }

    /// Les lignes d'une ou plusieurs sections, sur la feutrine de la carte.
    func feltRows() -> some View { modifier(FeltRows()) }

    /// Le titre de la page. Sous la Feutrine, dans la police du site et à l'encre, au milieu de la barre.
    func feltTitle(_ title: Text) -> some View { modifier(FeltTitle(title: title)) }

    /// Un texte du formulaire, dans sa couleur de feutrine.
    /// `isDisabled` : la même encre, effacée ; le système ne grise pas un texte qui a sa couleur.
    func feltText(_ role: KeyPath<FeltPalette, FeltTone>, isDisabled: Bool = false) -> some View {
        modifier(FeltText(role: role, isDisabled: isDisabled))
    }

    /// Une feuille ouverte depuis un écran en Verre (les Réglages) reste en Verre.
    @ViewBuilder func sheetTheme(isFelt: Bool) -> some View {
        if isFelt { feltSheet() } else { glassSheet() }
    }
}

extension Text {
    /// Un texte secondaire du formulaire. Le style du système reste posé sur le
    /// texte lui-même : à travers un modificateur, il se mêle au fond et change de gris.
    func feltSecondary() -> some View { FeltSecondaryText(text: self) }
}

private struct FeltSecondaryText: View {
    let text: Text
    @Environment(\.isFelt) private var isFelt

    var body: some View {
        if isFelt { text.feltText(\.ink2) } else { text.foregroundStyle(.secondary) }
    }
}

private struct FeltSheetLook: ViewModifier {
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        if isFelt {
            content
                .tint(Brand.linkOnSky)
                .presentationBackground { FeltWallpaperView(hasSea: false).ignoresSafeArea() }
                .themedColorScheme()
        } else {
            content
        }
    }
}

private struct FeltTitle: ViewModifier {
    let title: Text
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        if isFelt {
            content
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        title
                            .font(BrandFonts.display(18, relativeTo: .headline))
                            .foregroundStyle(Theme.label)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
        } else {
            content.navigationTitle(title)
        }
    }
}

private struct FeltFormLook: ViewModifier {
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        if isFelt { content.scrollContentBackground(.hidden) } else { content }
    }
}

private struct FeltRows: ViewModifier {
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        if isFelt {
            content
                .listRowBackground(FeltCloth(\.card, grain: FeltFill.cardGrain))
                .listRowSeparatorTint(Brand.hairline)
                .tint(Brand.waterLight)
        } else {
            content
        }
    }
}

private struct FeltText: ViewModifier {
    let role: KeyPath<FeltPalette, FeltTone>
    let isDisabled: Bool
    @Environment(\.isFelt) private var isFelt
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        if isFelt { content.foregroundStyle(Color(FeltPalette.of(scheme)[keyPath: role]).opacity(isDisabled ? 0.45 : 1)) } else { content }
    }
}
