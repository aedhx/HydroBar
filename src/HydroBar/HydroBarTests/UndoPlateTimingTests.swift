//
//  UndoPlateTimingTests.swift
//  HydroBarTests
//
//  Durée des plaques « Annuler » (journal et Aujourd'hui, spec
//  Personnalisation § 7) : 5 s, 10 s avec VoiceOver.
//

import Testing
import Foundation
@testable import HydroBar

@Test func undoPlateTimingGivesVoiceOverTimeToReachTheButton() {
    #expect(UndoPlateTiming.duration(voiceOverRunning: false) == 5)
    #expect(UndoPlateTiming.duration(voiceOverRunning: true) == 10)
}
