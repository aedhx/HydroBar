//
//  PaneScroll.swift
//  HydroBarCore
//
//  La vitre d'Aujourd'hui quand la plaque « Annuler » prend sa place
//  entre le contenu qui défile et les touches (spec Correctifs perso § 5) :
//  la zone qui défile rétrécit par le bas ; sans correction, la ligne du
//  bas est tranchée au ras de la plaque. Si l'on était au bout du
//  défilement, le contenu remonte d'autant ; sinon rien ne bouge.
//

import Foundation

enum PaneScroll {
    /// Le décalage qui garde à sa place le bas visible du contenu quand la
    /// zone qui défile rétrécit par le bas, sans dépasser la fin, mais
    /// seulement si l'on était déjà au bout du défilement (à 1 pt près) :
    /// ailleurs, le contenu ne bouge pas.
    ///
    /// « Au bout » se juge sur l'ancien état (ancien contenu, ancienne zone) :
    /// `offset >= max(oldContentHeight - oldViewport, 0) - 1`. La cible est
    /// `min(offset + rétrécissement + croissance, nouvelle fin)`, où la
    /// croissance est celle du contenu (une ligne de journal qui apparaît en
    /// même temps que la plaque) : partant de l'ancienne fin, on arrive donc
    /// à la nouvelle, et le bas reste visible. `nil` si la zone ne rétrécit
    /// pas (d'au moins un demi-point), si l'on n'était pas au bout, si rien
    /// ne remonte, ou pour une valeur non finie.
    static func offsetKeepingBottom(offset: Double, oldViewport: Double, newViewport: Double,
                                    oldContentHeight: Double, contentHeight: Double) -> Double? {
        guard [offset, oldViewport, newViewport, oldContentHeight, contentHeight].allSatisfy(\.isFinite) else { return nil }
        let shrink = oldViewport - newViewport
        guard shrink > 0.5 else { return nil }
        guard offset >= max(oldContentHeight - oldViewport, 0) - 1 else { return nil }
        let growth = max(contentHeight - oldContentHeight, 0)
        let maxOffset = max(contentHeight - newViewport, 0)
        let target = min(offset + shrink + growth, maxOffset)
        guard target > offset + 0.5 else { return nil }
        return target
    }

    /// Le décalage ramené à la fin du contenu quand la zone a grandi et que
    /// le décalage la dépasse. `nil` s'il ne la dépasse pas (à un demi-point
    /// près) ou pour une valeur non finie.
    static func offsetClampedToEnd(offset: Double, viewport: Double, contentHeight: Double) -> Double? {
        guard [offset, viewport, contentHeight].allSatisfy(\.isFinite) else { return nil }
        let maxOffset = max(contentHeight - viewport, 0)
        return offset > maxOffset + 0.5 ? maxOffset : nil
    }
}
