//
//  CardSwipe.swift
//  HydroBarCore
//
//  Le glissé vers le bas qui ferme la carte d'un jalon, comme « Fermer »
//  (spec Cartes en feutrine § 1.6). Pur : distances en points, vitesse
//  verticale en points par seconde, positives vers le bas.
//

import Foundation

enum CardSwipe {
    /// Assez loin pour fermer, même lentement.
    static let distance: CGFloat = 120
    /// D'un coup sec, un trajet plus court suffit.
    static let flickDistance: CGFloat = 40
    static let flickVelocity: CGFloat = 900
    /// Renvoyée vers le haut au moment de lâcher, la carte reste.
    static let cancelVelocity: CGFloat = -300

    /// De combien la carte suit le doigt : vers le bas seulement, et si le
    /// geste est plus vertical qu'horizontal.
    static func offset(for translation: CGSize) -> CGFloat {
        translation.height > abs(translation.width) ? translation.height : 0
    }

    /// Le doigt levé : la carte se ferme, ou revient en place.
    static func closes(translation: CGSize, velocity: CGFloat) -> Bool {
        let travelled = offset(for: translation)
        guard velocity > cancelVelocity else { return false }
        return travelled >= distance || (travelled >= flickDistance && velocity >= flickVelocity)
    }
}
