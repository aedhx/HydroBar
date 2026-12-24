//
//  ThemedWallpaper.swift
//  HydroBariOS
//
//  Le fond de l'écran et des feuilles : le fond choisi sous le Verre, un feutre
//  uni sous la Feutrine, avec la mer cousue là où rien ne défile dessus.
//

import SwiftUI

struct ThemedWallpaper: View {
    let style: WallpaperStyle
    /// La mer de la Feutrine : seulement si rien ne passe devant elle hors d'une carte fixe,
    /// ni texte posé à même le fond, ni liste qui défile. Sinon, le feutre est uni.
    var hasSea = false
    /// Les étoiles de la nuit : seulement où rien ne s'écrit à leur place.
    var hasStars = false
    @Environment(\.isFelt) private var isFelt

    var body: some View {
        if isFelt { FeltWallpaperView(hasSea: hasSea, hasStars: hasStars) } else { WallpaperView(style: style) }
    }
}
