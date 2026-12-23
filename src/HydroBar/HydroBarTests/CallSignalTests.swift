//
//  CallSignalTests.swift
//  HydroBarTests
//
//  Une dictée (superwhisper, Siri, dictée macOS) prend le micro quelques
//  secondes : ce n'est pas un appel, et sa fin ne doit pas envoyer
//  « Appel terminé. Un verre ? ».
//

import Foundation
import Testing
@testable import HydroBar

struct CallSignalTests {
    private let t0 = Date(timeIntervalSinceReferenceDate: 0)

    private func at(_ seconds: TimeInterval) -> Date { t0.addingTimeInterval(seconds) }

    @Test func shortMicrophoneUseIsNotACall() {
        var signal = CallSignal()
        #expect(signal.update(active: true, at: at(0)) == false)
        #expect(signal.update(active: true, at: at(45)) == false)
        #expect(signal.update(active: false, at: at(60)) == false)
        #expect(signal.isInCall == false)
    }

    @Test func sustainedUseBecomesACall() {
        var signal = CallSignal()
        _ = signal.update(active: true, at: at(0))
        #expect(signal.update(active: true, at: at(CallSignal.confirmation - 1)) == false)
        #expect(signal.update(active: true, at: at(CallSignal.confirmation)) == true)
        #expect(signal.isInCall)
        #expect(signal.update(active: true, at: at(CallSignal.confirmation + 15)) == false)
    }

    @Test func callEndsWhenMicrophoneIsReleased() {
        var signal = CallSignal()
        _ = signal.update(active: true, at: at(0))
        _ = signal.update(active: true, at: at(CallSignal.confirmation))
        #expect(signal.update(active: false, at: at(CallSignal.confirmation + 15)) == true)
        #expect(signal.isInCall == false)
    }

    /// Les rappels sont retenus à partir de la confirmation : ceux d'avant ont sonné.
    @Test func theStartOfACallIsWhenRemindersAreHeld() {
        var signal = CallSignal()
        _ = signal.update(active: true, at: at(0))
        #expect(signal.startedAt == nil)
        _ = signal.update(active: true, at: at(CallSignal.confirmation))
        _ = signal.update(active: true, at: at(600))
        #expect(signal.startedAt == at(CallSignal.confirmation))
        // Encore connu quand la fin est annoncée.
        #expect(signal.update(active: false, at: at(900)) == true)
        #expect(signal.startedAt == at(CallSignal.confirmation))
    }

    @Test func dictationsSeparatedByPausesNeverAddUp() {
        var signal = CallSignal()
        var time: TimeInterval = 0
        for _ in 0..<10 {
            #expect(signal.update(active: true, at: at(time)) == false)
            #expect(signal.update(active: true, at: at(time + 30)) == false)
            #expect(signal.update(active: false, at: at(time + 45)) == false)
            time += 60
        }
        #expect(signal.isInCall == false)
    }

    @Test func turningTheDetectionOffIsNotTheEndOfACall() {
        var signal = CallSignal()
        _ = signal.update(active: true, at: at(0))
        _ = signal.update(active: true, at: at(CallSignal.confirmation))
        let detector = CallDetector(signal: signal)
        var announced: [Bool] = []
        detector.onChange = { announced.append($0) }
        #expect(detector.isInCall)
        detector.stop()
        #expect(!detector.isInCall)
        // Sinon « L'appel est fini. Un verre ? » en plein appel.
        #expect(announced.isEmpty)
    }
}
