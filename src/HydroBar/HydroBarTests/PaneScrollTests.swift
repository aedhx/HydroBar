//
//  PaneScrollTests.swift
//  HydroBarTests
//
//  La plaque « Annuler » prend sa place sous le contenu qui défile (spec
//  Correctifs perso § 5) : le contenu ne remonte que si l'on était au bout
//  du défilement, pour que la dernière ligne visible le reste, sans jamais
//  dépasser la fin.
//

import Foundation
import Testing
@testable import HydroBar

@Test func paneScrollKeepsTheBottomWhenThePlateArrives() {
    // Au bout du défilement (500 = 1 200 − 700, à 1 pt près) : le bas reste en place.
    #expect(PaneScroll.offsetKeepingBottom(offset: 500, oldViewport: 700, newViewport: 640, oldContentHeight: 1_200, contentHeight: 1_200) == 560)
    #expect(PaneScroll.offsetKeepingBottom(offset: 499.5, oldViewport: 700, newViewport: 640, oldContentHeight: 1_200, contentHeight: 1_200) == 559.5)
}

@Test func paneScrollStaysPutWhenNotAtTheEnd() {
    // L'anneau en haut, ou au milieu : l'ajout ne fait rien bouger.
    #expect(PaneScroll.offsetKeepingBottom(offset: 0, oldViewport: 700, newViewport: 640, oldContentHeight: 1_200, contentHeight: 1_200) == nil)
    #expect(PaneScroll.offsetKeepingBottom(offset: 100, oldViewport: 700, newViewport: 640, oldContentHeight: 1_200, contentHeight: 1_200) == nil)
    #expect(PaneScroll.offsetKeepingBottom(offset: 498, oldViewport: 700, newViewport: 640, oldContentHeight: 1_200, contentHeight: 1_200) == nil)
}

@Test func paneScrollNeverPassesTheEnd() {
    // Contenu à peine plus haut que la zone : au bout, la fin reste au bas.
    #expect(PaneScroll.offsetKeepingBottom(offset: 0, oldViewport: 700, newViewport: 640, oldContentHeight: 700, contentHeight: 700) == 60)
    #expect(PaneScroll.offsetKeepingBottom(offset: 40, oldViewport: 700, newViewport: 640, oldContentHeight: 760, contentHeight: 760) == nil)
    #expect(PaneScroll.offsetKeepingBottom(offset: 60, oldViewport: 700, newViewport: 640, oldContentHeight: 760, contentHeight: 760) == 120)
}

@Test func paneScrollFollowsContentThatGrowsWithThePlate() {
    // Une ligne de journal (60 pt) apparaît avec la plaque : au bout de l'ancien
    // contenu (500 = 1 200 − 700), on arrive à la nouvelle fin (1 260 − 640 = 620).
    #expect(PaneScroll.offsetKeepingBottom(offset: 500, oldViewport: 700, newViewport: 640,
                                           oldContentHeight: 1_200, contentHeight: 1_260) == 620)
    // Pas au bout de l'ancien contenu : rien ne bouge.
    #expect(PaneScroll.offsetKeepingBottom(offset: 300, oldViewport: 700, newViewport: 640,
                                           oldContentHeight: 1_200, contentHeight: 1_260) == nil)
}

@Test func paneScrollLeavesShortContentAlone() {
    #expect(PaneScroll.offsetKeepingBottom(offset: 0, oldViewport: 700, newViewport: 640, oldContentHeight: 600, contentHeight: 600) == nil)
}

@Test func paneScrollIgnoresGrowthNoiseAndBadValues() {
    // La plaque s'en va : la zone grandit, rien ne remonte.
    #expect(PaneScroll.offsetKeepingBottom(offset: 560, oldViewport: 640, newViewport: 700, oldContentHeight: 1_200, contentHeight: 1_200) == nil)
    #expect(PaneScroll.offsetKeepingBottom(offset: 500, oldViewport: 700, newViewport: 699.8, oldContentHeight: 1_200, contentHeight: 1_200) == nil)
    #expect(PaneScroll.offsetKeepingBottom(offset: .nan, oldViewport: 700, newViewport: 640, oldContentHeight: 1_200, contentHeight: 1_200) == nil)
    #expect(PaneScroll.offsetKeepingBottom(offset: 500, oldViewport: .infinity, newViewport: 640, oldContentHeight: 1_200, contentHeight: 1_200) == nil)
}

@Test func paneScrollClampsToTheEndWhenThePlateLeaves() {
    // Zone agrandie à 700 : le décalage 560 dépasse la fin (500).
    #expect(PaneScroll.offsetClampedToEnd(offset: 560, viewport: 700, contentHeight: 1_200) == 500)
    #expect(PaneScroll.offsetClampedToEnd(offset: 50, viewport: 700, contentHeight: 600) == 0)
}

@Test func paneScrollClampLeavesTheEndAlone() {
    #expect(PaneScroll.offsetClampedToEnd(offset: 500.4, viewport: 700, contentHeight: 1_200) == nil)
    #expect(PaneScroll.offsetClampedToEnd(offset: 200, viewport: 700, contentHeight: 1_200) == nil)
    #expect(PaneScroll.offsetClampedToEnd(offset: .nan, viewport: 700, contentHeight: 1_200) == nil)
}
