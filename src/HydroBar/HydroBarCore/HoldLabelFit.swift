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
    /// Du bord de l'écran à la vitre d'Aujourd'hui, puis de la vitre à la
    /// touche, de chaque côté (`TodayView`).
    static let paneMargin: CGFloat = 12
    static let controlsMargin: CGFloat = 16
    static let screenMargin = paneMargin + controlsMargin

    /// Le libellé entier garde une ligne à la taille d'origine ou à l'une de
    /// ces deux échelles ; en dessous, le nom de la boisson s'efface (sa
    /// pastille est sur la touche).
    static let middleFullLabelScale: CGFloat = 0.9
    static let minimumFullLabelScale: CGFloat = 0.8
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
