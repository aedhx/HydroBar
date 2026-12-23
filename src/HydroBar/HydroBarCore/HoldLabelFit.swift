//
//  HoldLabelFit.swift
//  HydroBarCore
//
//  La place du libellé de « Maintenir pour ajouter » sur iPhone : les mesures
//  de la touche, partagées avec le test qui y fait tenir les neuf langues.
//

import Foundation

enum HoldLabelFit {
    /// Corps du libellé, à la taille de texte d'origine.
    static let fontSize: CGFloat = 18
    /// Marge du libellé, de chaque côté.
    static let labelPadding: CGFloat = 12
    /// Segment « Choisir la boisson » et son filet.
    static let segmentWidth: CGFloat = 58
    static let maximumSegmentWidth: CGFloat = 78
    static let dividerWidth: CGFloat = 1
    /// Du bord de l'écran au bord de la touche, de chaque côté.
    static let screenMargin: CGFloat = 28

    /// Le libellé entier garde une ligne à l'une de ces tailles ; en dessous,
    /// le nom de la boisson s'efface (sa pastille est sur la touche).
    static let fullLabelScales: [CGFloat] = [1, 0.9, 0.8]
    /// Sur une ligne, aux tailles de texte ordinaires.
    static let minimumScale: CGFloat = 0.65
    /// Sur deux lignes, à partir de xxLarge.
    static let minimumTwoLineScale: CGFloat = 0.6

    /// Largeur du libellé pour un écran ; `textScale` : l'échelle de Dynamic Type.
    static func room(screenWidth: CGFloat, textScale: CGFloat) -> CGFloat {
        screenWidth - 2 * screenMargin - 2 * labelPadding - dividerWidth
            - min(segmentWidth * textScale, maximumSegmentWidth)
    }
}
