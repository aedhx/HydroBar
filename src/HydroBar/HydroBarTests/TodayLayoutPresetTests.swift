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

    /// Un bloc absent de `order` n'existait pas à l'enregistrement : Essentiel
    /// reste Essentiel quand une version en ajoute un.
    @Test func essentialSurvivesABlockAddedLater() {
        for raw in [#"{"hidden":["bonus","challenge","log"],"order":["streak","challenge","bonus","log"]}"#,
                    #"{"hidden":["challenge","drinks","log"],"order":["drinks","streak","challenge","log"]}"#,
                    #"{"hidden":["bonus","challenge","drinks","log"],"order":["drinks","challenge","bonus","log"]}"#] {
            #expect(TodayLayout.decode(raw) == .essential, "\(raw)")
        }
        // Lire ne réécrit rien.
        let defaults = freshDefaults()
        let old = #"{"hidden":["bonus","challenge","log"],"order":["streak","challenge","bonus","log"]}"#
        defaults.set(old, forKey: TodayLayout.key)
        TodayLayout.reveal(.streak, in: defaults)
        #expect(defaults.string(forKey: TodayLayout.key) == old)
    }

    /// Une combinaison libre reçoit le bloc nouveau montré, comme avant.
    @Test func aFreeCombinationShowsABlockAddedLater() {
        for raw in [#"{"hidden":["bonus","log"],"order":["streak","challenge","bonus","log"]}"#,
                    #"{"hidden":["bonus","challenge","holdButton","log"],"order":["streak","challenge","bonus","log"]}"#,
                    #"{"hidden":["bonus","challenge","log"],"order":["streak","log","challenge","bonus"]}"#,
                    #"{"hidden":["bonus","challenge","log"]}"#] {
            let layout = TodayLayout.decode(raw)
            #expect(layout.preset == nil, "\(raw)")
            #expect(layout.isVisible(.drinks), "\(raw)")
        }
        // Rien de masqué : Complet, même si aucun bloc n'est connu.
        #expect(TodayLayout.decode("{}") == .standard)
        #expect(TodayLayout.decode(#"{"order":["streak"]}"#) == .standard)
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

    /// Un défi commencé sur le Mac arrive ici sans changer l'écran.
    @Test @MainActor func aValueReceivedFromICloudChangesNoBlock() {
        let defaults = freshDefaults()
        let raw = TodayLayout.essential.encoded()
        defaults.set(raw, forKey: TodayLayout.key)
        let settings = SettingsSyncStore(defaults: defaults, now: { Date(timeIntervalSince1970: 1_790_000_000) })
        settings.startObserving()
        defer { settings.stopObserving() }
        #expect(settings.applyRemote(.init(key: ActiveChallenge.key, json: "\"noSoda|2026-12-22\"",
                                           modifiedAt: Date(timeIntervalSince1970: 1_790_000_000))))
        #expect(defaults.string(forKey: TodayLayout.key) == raw)
        // La série rallumée sur le Mac non plus, son bloc masqué ici.
        let withoutStreak = TodayLayout.essential.setting(.streak, visible: false).encoded()
        defaults.set(withoutStreak, forKey: TodayLayout.key)
        #expect(settings.applyRemote(.init(key: "showStreak", json: "true", modifiedAt: Date(timeIntervalSince1970: 1_790_000_000))))
        #expect(defaults.string(forKey: TodayLayout.key) == withoutStreak)
        // Les interrupteurs de l'objectif adaptatif et la disposition ne se synchronisent pas.
        #expect(SyncedSettings.keys.isDisjoint(with: [TodayLayout.key, DeviceOnlyKeys.adaptiveSport, DeviceOnlyKeys.adaptiveHeat]))
    }

    /// Les gestes de l'iPhone passent par `reveal`, la réception jamais : ces
    /// appels-là, dans ces fichiers-là, et nulle part ailleurs dans l'app.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func onlyGesturesReveal() throws {
        let sources = try SourceCatalog.appSources()
        #expect(sources.count > 200)
        var calls: [String: Int] = [:]
        for path in sources {
            let source = SourceCatalog.source(path)
            #expect(!source.isEmpty, "\(path)")
            let count = source.components(separatedBy: "TodayLayout.reveal(").count - 1
            if count > 0 { calls[path] = count }
        }
        #expect(calls == ["HydroBarShared/HydrationManager+Challenges.swift": 2,
                          "HydroBariOS/AdaptiveGoalSettingsForm.swift": 2,
                          "HydroBariOS/StreakSettingsForm.swift": 1])
        for (file, block, count) in [("HydroBarShared/HydrationManager+Challenges.swift", "challenge", 2),
                                     ("HydroBariOS/AdaptiveGoalSettingsForm.swift", "bonus", 2),
                                     ("HydroBariOS/StreakSettingsForm.swift", "streak", 1)] {
            let found = SourceCatalog.source(file).components(separatedBy: "TodayLayout.reveal(.\(block), in: .standard)").count - 1
            #expect(found == count, "\(file)")
        }
        for file in ["HydroBarShared/SyncReception.swift", "HydroBarShared/SyncedSettingsStorage.swift",
                     "HydroBarShared/HydrationManager+Sync.swift"] {
            #expect(sources.contains(file), "\(file)")
            #expect(!SourceCatalog.source(file).contains("TodayLayout"), "\(file)")
        }
    }
}
