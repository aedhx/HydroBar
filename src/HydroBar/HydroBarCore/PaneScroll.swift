//
//  PaneScroll.swift
//  HydroBarCore
//
//  La vitre d'Aujourd'hui quand la plaque « Annuler » prend sa place
//  entre le contenu qui défile et les touches (spec Correctifs perso § 5) :
//  la zone qui défile rétrécit par le bas ; sans correction, la ligne du
//  bas est tranchée au ras de la plaque. Le contenu remonte d'autant.
//

import Foundation

enum PaneScroll {
    /// Le décalage qui garde à sa place le bas visible du contenu quand la
    /// zone qui défile rétrécit par le bas, sans dépasser la fin. `nil` si
    /// la zone ne rétrécit pas (d'au moins un demi-point), si rien ne
    /// remonte, ou pour une valeur non finie.
    static func offsetKeepingBottom(offset: Double, oldViewport: Double, newViewport: Double,
                                    contentHeight: Double) -> Double? {
        guard [offset, oldViewport, newViewport, contentHeight].allSatisfy(\.isFinite) else { return nil }
        let shrink = oldViewport - newViewport
        guard shrink > 0.5 else { return nil }
        let maxOffset = max(contentHeight - newViewport, 0)
        let target = min(offset + shrink, maxOffset)
        guard target > offset + 0.5 else { return nil }
        return target
    }
}
