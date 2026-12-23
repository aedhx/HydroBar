//
//  OnboardingDraft.swift
//  HydroBarCore
//
//  Le brouillon de l'accueil, iPhone et Mac : l'unité, l'objectif et les
//  touches choisis, écrits à « Terminé » seulement (sur Mac, aussi quand la
//  fenêtre passe derrière, se ferme, ou que l'app se quitte). Écrits à leur étape, ils
//  partaient vers iCloud avec un tampon récent : un accueil abandonné après
//  une réinstallation hors ligne écrasait les réglages de l'autre appareil.
//

import Combine
import Foundation

/// Les réglages que l'accueil lit et écrit (`HydrationManager`).
protocol OnboardingSettings: AnyObject {
    var selectedUnit: AppUnit { get set }
    var defaultTargetMl: Double { get set }
    /// Les touches montrées, et celles qu'on modifie (telles qu'écrites).
    var quickPresets: [QuickPreset] { get set }
    var storedQuickPresets: [QuickPreset] { get }
}

/// Ne retient que ce que la personne a changé. Le reste se lit dans les
/// réglages au moment de l'afficher : une valeur reçue d'iCloud pendant
/// l'accueil y paraît, et n'est pas réécrite.
struct OnboardingDraft: Equatable {
    var unit: AppUnit?
    var goalMl: Double?
    /// Volume choisi, par rang de touche.
    var presetVolumesMl: [Int: Double] = [:]

    // MARK: - Ce que les étapes montrent

    func unit(in settings: some OnboardingSettings) -> AppUnit { unit ?? settings.selectedUnit }

    func goalMl(in settings: some OnboardingSettings) -> Double {
        goalMl.map { min(max($0, HydrationLimits.goal.lowerBound), HydrationLimits.goal.upperBound) } ?? settings.defaultTargetMl
    }

    func presetVolumesMl(in settings: some OnboardingSettings) -> [Double] {
        applied(to: settings.quickPresets).map(\.ml)
    }

    func displayValue(for ml: Double, in settings: some OnboardingSettings) -> String {
        unit(in: settings).format(ml: ml)
    }

    // MARK: - « Terminé »

    /// Écrit ce qui a été changé, et rien d'autre.
    func write(to settings: some OnboardingSettings) {
        if let unit { settings.selectedUnit = unit }
        let stored = settings.storedQuickPresets
        let presets = applied(to: stored)
        if presets != stored { settings.quickPresets = presets }
        if goalMl != nil { settings.defaultTargetMl = goalMl(in: settings) }
    }

    private func applied(to presets: [QuickPreset]) -> [QuickPreset] {
        presetVolumesMl.reduce(presets) { result, change in
            QuickPresetStorage.settingVolume(change.value, at: change.key, in: result) ?? result
        }
    }
}

/// Le brouillon tenu hors de la vue : la fenêtre du Mac l'écrit quand on la quitte.
final class OnboardingDraftHolder: ObservableObject {
    @Published var draft = OnboardingDraft()

    /// Écrit le brouillon et le vide : l'écrire de nouveau ne change rien.
    func save(to settings: some OnboardingSettings) {
        draft.write(to: settings)
        draft = OnboardingDraft()
    }
}
