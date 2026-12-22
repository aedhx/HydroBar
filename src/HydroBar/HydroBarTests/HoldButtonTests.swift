//
//  HoldButtonTests.swift
//  HydroBarTests
//
//  Le bouton « Maintenir » du Mac : l'arrêt différé d'un appui VoiceOver ne
//  coupe pas l'appui qui l'a suivi.
//

import AppKit
import Testing
@testable import HydroBar

@MainActor
@Test func aVoiceOverPressStopsByItself() async throws {
    let button = HoldButtonNSView()
    var releases = 0
    button.onRelease = { releases += 1 }
    #expect(button.accessibilityPerformPress())
    try await Task.sleep(for: .seconds(1.5))
    #expect(releases == 1)
}

@MainActor
@Test func theDelayedStopOfVoiceOverSparesAFollowingClick() async throws {
    let button = HoldButtonNSView()
    var releases = 0
    button.onRelease = { releases += 1 }
    #expect(button.accessibilityPerformPress())
    let click = try #require(NSEvent.mouseEvent(with: .leftMouseDown, location: .zero, modifierFlags: [],
                                                timestamp: 0, windowNumber: 0, context: nil,
                                                eventNumber: 0, clickCount: 1, pressure: 1))
    button.mouseDown(with: click)
    try await Task.sleep(for: .seconds(1.5))
    #expect(releases == 0)
}
