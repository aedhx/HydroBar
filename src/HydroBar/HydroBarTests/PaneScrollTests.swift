//
//  PaneScrollTests.swift
//  HydroBarTests
//
//  La plaque « Annuler » prend sa place sous le contenu qui défile (spec
//  Correctifs perso § 5) : le contenu remonte d'autant, pour que la
//  dernière ligne visible le reste, sans jamais dépasser la fin.
//

import Foundation
import Testing
@testable import HydroBar

@Test func paneScrollKeepsTheBottomWhenThePlateArrives() {
    #expect(PaneScroll.offsetKeepingBottom(offset: 0, oldViewport: 700, newViewport: 640, contentHeight: 1_200) == 60)
    #expect(PaneScroll.offsetKeepingBottom(offset: 100, oldViewport: 700, newViewport: 640, contentHeight: 1_200) == 160)
}

@Test func paneScrollNeverPassesTheEnd() {
    // Au bout du défilement (500 = 1 200 − 700) : la fin reste au bas.
    #expect(PaneScroll.offsetKeepingBottom(offset: 500, oldViewport: 700, newViewport: 640, contentHeight: 1_200) == 560)
    #expect(PaneScroll.offsetKeepingBottom(offset: 0, oldViewport: 700, newViewport: 640, contentHeight: 660) == 20)
}

@Test func paneScrollLeavesShortContentAlone() {
    #expect(PaneScroll.offsetKeepingBottom(offset: 0, oldViewport: 700, newViewport: 640, contentHeight: 600) == nil)
}

@Test func paneScrollIgnoresGrowthNoiseAndBadValues() {
    // La plaque s'en va : la zone grandit, rien ne remonte.
    #expect(PaneScroll.offsetKeepingBottom(offset: 60, oldViewport: 640, newViewport: 700, contentHeight: 1_200) == nil)
    #expect(PaneScroll.offsetKeepingBottom(offset: 0, oldViewport: 700, newViewport: 699.8, contentHeight: 1_200) == nil)
    #expect(PaneScroll.offsetKeepingBottom(offset: .nan, oldViewport: 700, newViewport: 640, contentHeight: 1_200) == nil)
    #expect(PaneScroll.offsetKeepingBottom(offset: 0, oldViewport: .infinity, newViewport: 640, contentHeight: 1_200) == nil)
}
