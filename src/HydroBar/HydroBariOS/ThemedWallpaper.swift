//
//  ThemedWallpaper.swift
//  HydroBariOS
//
//  Le fond de l'écran et des feuilles : le fond choisi sous le Verre, le ciel
//  et la mer cousue sous la Feutrine.
//

import SwiftUI

struct ThemedWallpaper: View {
    let style: WallpaperStyle
    /// L'écran principal, sous ses pages. Une feuille a un ciel plus calme.
    var isMainScreen = false
    /// Les étoiles de la nuit : seulement où rien ne s'écrit à leur place.
    var hasStars = false
    @Environment(\.isFelt) private var isFelt

    var body: some View {
        if isFelt { FeltWallpaperView(hasStars: hasStars, isQuiet: !isMainScreen) } else { WallpaperView(style: style) }
    }
}
