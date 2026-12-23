//
//  TodayLayoutPresetTests.swift
//  HydroBarTests
//
//  Essentiel et Complet (spec Cartes en feutrine § 2) : valeur vide, aller et
//  retour, combinaison libre, ce que montre l'accueil, et le bloc qu'un geste
//  remontre, jamais une valeur reçue par iCloud.
//

import Foundation
import Testing
@testable import HydroBar

private func freshDefaults() -> UserDefaults {
    let name = "HydroBarTests.layout.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

@Suite struct TodayLayoutPresetTests {
    @Test func anEmptyValueStillMeansComplete() {
        #expect(TodayLayout.decode("").preset == .complete)
        #expect(TodayLayout.decode(nil).preset == .complete)
        #expect(TodayPreset.complete.layout.encoded().isEmpty)
    }

    @Test func essentialIsWrittenOutAndReadBack() {
        let raw = TodayPreset.essential.layout.encoded()
        #expect(raw == #"{"hidden":["bonus","challenge","drinks","log"],"order":["drinks","streak","challenge","bonus","log"]}"#)
        #expect(TodayLayout.decode(raw) == .essential)
        #expect(TodayLayout.decode(raw).preset == .essential)
        #expect(TodayLayout.essential.isVisible(.streak))
        #expect(TodayLayout.essential.isVisible(.holdButton))
        #expect(TodayLayout.essential.visibleOrder == [.streak])
    }

    @Test func aFreeCombinationIsNoPreset() {
        #expect(TodayLayout.essential.setting(.challenge, visible: true).preset == nil)
        #expect(TodayLayout.standard.setting(.holdButton, visible: false).preset == nil)
        #expect(TodayLayout.standard.moving(.log, by: -1).preset == nil)
        // Revenir au même point recoche le choix.
        #expect(TodayLayout.essential.setting(.log, visible: true).setting(.log, visible: false).preset == .essential)
    }

    @Test func onboardingStartsWithEssentialUnlessALayoutIsStored() {
        #expect(TodayLayout.onboardingDraft(stored: nil) == .essential)
        #expect(TodayLayout.onboardingDraft(stored: "") == .standard)
        let custom = TodayLayout.standard.setting(.bonus, visible: false)
        #expect(TodayLayout.onboardingDraft(stored: custom.encoded()) == custom)
    }

    @Test func aGestureShowsItsBlockAgain() {
        let defaults = freshDefaults()
        defaults.set(TodayLayout.essential.encoded(), forKey: TodayLayout.key)

        TodayLayout.reveal(.challenge, in: defaults)
        var layout = TodayLayout.decode(defaults.string(forKey: TodayLayout.key))
        #expect(layout.isVisible(.challenge))
        #expect(layout.hidden == [.drinks, .bonus, .log])

        TodayLayout.reveal(.bonus, in: defaults)
        layout = TodayLayout.decode(defaults.string(forKey: TodayLayout.key))
        #expect(layout.hidden == [.drinks, .log])

        // Masquer ensuite reste possible.
        defaults.set(layout.setting(.challenge, visible: false).encoded(), forKey: TodayLayout.key)
        #expect(!TodayLayout.decode(defaults.string(forKey: TodayLayout.key)).isVisible(.challenge))
    }

    @Test func revealingAVisibleBlockWritesNothing() {
        let defaults = freshDefaults()
        TodayLayout.reveal(.challenge, in: defaults)
        #expect(defaults.object(forKey: TodayLayout.key) == nil)
    }
}
