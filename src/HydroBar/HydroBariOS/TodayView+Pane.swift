//
//  TodayView+Pane.swift
//  HydroBariOS
//
//  La plaque « Annuler » et la vitre d'Aujourd'hui (spec Correctifs perso
//  § 5), à part pour garder `TodayView` sous la limite de longueur du lint.
//

import SwiftUI

/// La plaque « Annuler » et la vitre (spec Correctifs perso § 5), à part pour
/// garder le corps de `TodayView` sous la limite de longueur du lint.
extension TodayView {
    /// Courbe commune de la plaque « Annuler », de son emplacement et du
    /// défilement compensé (celle d'`AddUndoPlate`).
    static var plateCurve: Animation { Brand.uiCurve(0.3) }

    /// La plaque vient de prendre sa place : la zone qui défile a rétréci par
    /// le bas. Si l'on était au bout du défilement, le contenu remonte
    /// d'autant (et de la ligne de journal qui apparaît avec la prise, le cas
    /// échéant : l'ancien contenu juge « au bout », le nouveau donne la fin),
    /// pour que la dernière ligne visible reste entière. Quand la plaque
    /// s'en va, il redescend si besoin.
    func keepBottomVisible(old: PaneGeometry, new: PaneGeometry) {
        // La plaque s'en va : la zone grandit ; si le contenu était remonté
        // au-delà de la nouvelle fin, il redescend avec elle.
        if addUndo.event == nil, new.viewport > old.viewport,
           let end = PaneScroll.offsetClampedToEnd(offset: new.offset, viewport: new.viewport, contentHeight: new.content) {
            withAnimation(reduceMotion ? nil : Self.plateCurve) { paneScroll.scrollTo(y: end) }
            return
        }
        guard addUndo.event != nil,
              let target = PaneScroll.offsetKeepingBottom(offset: old.offset, oldViewport: old.viewport,
                                                          newViewport: new.viewport, oldContentHeight: old.content,
                                                          contentHeight: new.content)
        else { return }
        withAnimation(reduceMotion ? nil : Self.plateCurve) { paneScroll.scrollTo(y: target) }
    }

    /// La ligne « Boissons du jour », seulement les jours où une autre boisson
    /// que l'eau a été bue (spec Boissons sous l'anneau § 2). Après un ajout
    /// fait ici, elle apparaît sur la courbe de la plaque « Annuler »
    /// (`plateCurve`, posée sur la vitre ; rien avec « Réduire les animations »).
    @ViewBuilder
    func drinksRow(layout: TodayLayout) -> some View {
        let parts = TodayDrinks.parts(of: manager.todayEvents)
        if layout.isVisible(.drinks), !parts.isEmpty {
            TodayDrinksRow(parts: parts, unit: manager.selectedUnit, customDrinks: manager.customDrinks) {
                showsLog = true
            }
            .equatable()
            .transition(.opacity)
        }
    }

    #if DEBUG
    /// Debug : `-HBToday undolate` propose la plaque 2 s après le lancement,
    /// sur la dernière prise, pour voir le contenu remonter avec elle.
    func debugOfferUndoLater() async {
        guard UserDefaults.standard.string(forKey: "HBToday") == "undolate",
              let event = manager.todayEvents.first else { return }
        try? await Task.sleep(for: .seconds(2))
        addUndo.offer(event, manager: manager)
    }
    #endif
}

/// Ce que la vitre lit de son défilement (spec Correctifs perso § 5).
struct PaneGeometry: Equatable {
    var offset: Double
    var viewport: Double
    var content: Double
}
