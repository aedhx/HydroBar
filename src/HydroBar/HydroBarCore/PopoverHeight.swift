//
//  PopoverHeight.swift
//  HydroBar
//
//  La hauteur du popover Mac sur un petit écran : le journal du jour cède
//  d'abord la sienne, puis Aujourd'hui défile. Le bas reste accessible. Pur.
//

import Foundation

enum PopoverHeight {
    /// La liste du journal : sa hauteur habituelle, et trois prises au moins.
    static let logList: CGFloat = 150, smallestLogList: CGFloat = 80
    /// L'en-tête du popover, sa flèche et un peu d'air.
    static let chrome: CGFloat = 46 + 24

    /// La place d'Aujourd'hui sur un écran dont `screen` est la hauteur libre
    /// (sans la barre des menus ni le Dock).
    static func content(screen: CGFloat) -> CGFloat { screen - chrome }

    /// La liste du journal, `rest` étant la hauteur de tout le reste ; 0 avant
    /// la première mesure.
    static func logList(available: CGFloat, rest: CGFloat) -> CGFloat {
        guard rest > 0 else { return logList }
        return min(max(available - rest, smallestLogList), logList)
    }
}
