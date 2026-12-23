//
//  OnboardingDraftTests.swift
//  HydroBarTests
//
//  Le brouillon de l'accueil : unité, objectif et touches ne s'écrivent qu'à
//  « Terminé », et seulement ce que la personne a changé.
//

import Foundation
import Testing
@testable import HydroBar

/// Les réglages de l'app, sur un domaine de test : écrits dans les vraies
/// clés, pour que `SettingsSyncStore` les voie.
final class DraftSettings: OnboardingSettings {
    let defaults: UserDefaults
    var writes = 0
    init(_ defaults: UserDefaults) { self.defaults = defaults }

    var selectedUnit: AppUnit {
        get { defaults.string(forKey: "selectedUnit").flatMap(AppUnit.init(rawValue:)) ?? .cl }
        set { writes += 1; defaults.set(newValue.rawValue, forKey: "selectedUnit") }
    }
    var defaultTargetMl: Double {
        get { defaults.object(forKey: "targetMl") as? Double ?? 2000 }
        set { writes += 1; defaults.set(newValue, forKey: "targetMl") }
    }
    var storedQuickPresets: [QuickPreset] {
        QuickPresetStorage.load(quickRaw: defaults.string(forKey: QuickPresetStorage.key), legacyRaw: nil)
    }
    var quickPresets: [QuickPreset] {
        get { storedQuickPresets }
        set { writes += 1; defaults.set(QuickPresetStorage.encode(newValue), forKey: QuickPresetStorage.key) }
    }
}

@Suite @MainActor struct OnboardingDraftTests {
    private func withSettings(_ body: (DraftSettings) throws -> Void) throws {
        let name = "OnboardingDraftTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(DraftSettings(defaults))
    }

    @Test func anUntouchedDraftShowsTheSettingsAndWritesNothing() throws {
        try withSettings { settings in
            let draft = OnboardingDraft()
            #expect(draft.unit(in: settings) == .cl)
            #expect(draft.goalMl(in: settings) == 2000)
            #expect(draft.presetVolumesMl(in: settings) == [200, 500, 750])
            draft.write(to: settings)
            #expect(settings.writes == 0)
            #expect(OnboardingGate.isNeeded(in: settings.defaults, hasEvents: false))
        }
    }

    /// Les étapes suivantes lisent le brouillon ; les réglages n'ont pas bougé.
    @Test func theStepsReadTheDraftBeforeItIsWritten() throws {
        try withSettings { settings in
            var draft = OnboardingDraft()
            draft.unit = .ml
            draft.goalMl = 2500
            draft.presetVolumesMl[1] = 330
            #expect(draft.goalMl(in: settings) == 2500)
            #expect(draft.presetVolumesMl(in: settings) == [200, 330, 750])
            #expect(draft.displayValue(for: 330, in: settings) == AppUnit.ml.format(ml: 330))
            #expect(settings.writes == 0)
            #expect(settings.defaultTargetMl == 2000)

            draft.write(to: settings)
            #expect(settings.selectedUnit == .ml)
            #expect(settings.defaultTargetMl == 2500)
            #expect(settings.quickPresets.map(\.ml) == [200, 330, 750])
        }
    }

    /// Un réglage reçu d'iCloud pendant l'accueil : il l'emporte s'il n'a pas
    /// été modifié ici, sinon c'est le choix de la personne.
    @Test func aReceivedValueWinsUnlessThePersonChangedIt() throws {
        try withSettings { settings in
            var draft = OnboardingDraft()
            draft.presetVolumesMl[0] = 250
            settings.defaultTargetMl = 3000
            settings.quickPresets = [QuickPreset(ml: 300, drinkID: "coffee"), .water(400)]
            #expect(draft.goalMl(in: settings) == 3000)
            // La boisson reçue reste sur sa touche.
            #expect(draft.presetVolumesMl(in: settings) == [250, 400])
            draft.write(to: settings)
            #expect(settings.defaultTargetMl == 3000)
            #expect(settings.quickPresets == [QuickPreset(ml: 250, drinkID: "coffee"), .water(400)])

            draft.goalMl = 2200
            settings.defaultTargetMl = 2800
            #expect(draft.goalMl(in: settings) == 2200)
            draft.write(to: settings)
            #expect(settings.defaultTargetMl == 2200)
        }
    }

    /// Une touche disparue des touches reçues est ignorée ; l'objectif reste borné.
    @Test func outOfRangeDraftsAreHarmless() throws {
        try withSettings { settings in
            var draft = OnboardingDraft()
            draft.presetVolumesMl[2] = 600
            draft.goalMl = 50_000
            settings.quickPresets = [.water(200)]
            settings.writes = 0
            #expect(draft.presetVolumesMl(in: settings) == [200])
            #expect(draft.goalMl(in: settings) == HydrationLimits.goal.upperBound)
            draft.write(to: settings)
            // L'objectif seul : aucune touche à changer.
            #expect(settings.writes == 1)
            #expect(settings.defaultTargetMl == HydrationLimits.goal.upperBound)
        }
    }

    /// Le défaut corrigé : réinstallation hors ligne, objectif saisi, app fermée
    /// avant « Terminé », puis retour du réseau. L'objectif du Mac reste.
    @Test func anUnfinishedOnboardingNeverStampsTheGoal() throws {
        try withSettings { settings in
            let sync = SettingsSyncStore(defaults: settings.defaults)
            var changed: [String] = []
            sync.onLocalChange = { changed.append($0) }
            sync.startObserving()
            defer { sync.stopObserving() }

            var draft = OnboardingDraft()
            draft.unit = .ml
            draft.goalMl = 2500
            draft.presetVolumesMl[0] = 250
            #expect(changed.isEmpty)
            #expect(sync.syncedValue(forKey: "targetMl") == nil)
            #expect(sync.syncedValue(forKey: QuickPresetStorage.key) == nil)

            draft.write(to: settings)
            #expect(Set(changed) == ["selectedUnit", "targetMl", QuickPresetStorage.key])
        }
    }

    /// Écrit une fois : fermer la fenêtre après « Terminé » ne réécrit rien.
    @Test func aSavedDraftIsEmpty() throws {
        try withSettings { settings in
            let holder = OnboardingDraftHolder()
            holder.draft.goalMl = 2500
            holder.save(to: settings)
            #expect(settings.defaultTargetMl == 2500)
            #expect(holder.draft == OnboardingDraft())
            settings.defaultTargetMl = 3000
            settings.writes = 0
            holder.save(to: settings)
            #expect(settings.writes == 0)
            #expect(settings.defaultTargetMl == 3000)
        }
    }

    // MARK: - Branchement

    /// Dans l'accueil, sur les deux appareils, seul le brouillon connaît
    /// l'unité, l'objectif et les touches ; il s'écrit à « Terminé ».
    @Test(.enabled(if: SourceCatalog.isReadable))
    func theOnboardingNeverTouchesTheSettingsDirectly() throws {
        let files = try SourceCatalog.appSources().filter { $0.hasPrefix("HydroBarUI/Onboarding") }
        #expect(files.count >= 6)
        for file in files {
            let source = SourceCatalog.source(file)
            for direct in ["manager.selectedUnit", "manager.targetMl", "manager.defaultTargetMl", "manager.presetVolumesMl",
                           "manager.quickPresets", "manager.setPresetVolume", "manager.displayValue", "manager.mlValue"] {
                #expect(!source.contains(direct), "\(file) : \(direct)")
            }
        }
        let finish = SourceCatalog.declaration("func finishOnboarding(", in: "HydroBarUI/OnboardingView.swift")
        #expect(finish.contains("drafting.save(to: manager)"))
    }
}
