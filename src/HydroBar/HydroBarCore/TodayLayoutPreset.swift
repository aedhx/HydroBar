//
//  TodayLayoutPreset.swift
//  HydroBarCore
//
//  Les deux dispositions toutes faites d'Aujourd'hui (spec Cartes en
//  feutrine § 2) : Essentiel et Complet, ce que l'accueil propose, et le bloc
//  qu'un geste remontre. La valeur reste locale à l'iPhone. Pur, sauf
//  `reveal`, qui écrit dans les préférences qu'on lui donne.
//

import Foundation

enum TodayPreset: CaseIterable {
    case essential, complete

    var layout: TodayLayout {
        switch self {
        case .essential: .essential
        case .complete: .standard
        }
    }
}

extension TodayLayout {
    /// Les blocs déplaçables connus à la naissance d'Essentiel (décembre 2026).
    /// Figée : un bloc nouveau n'entre pas ici. « Maintenir » n'est jamais dans `order`.
    static let essentialBirthBlocks: [TodayBlock] = [.drinks, .streak, .challenge, .bonus, .log]

    /// La disposition toute faite en vigueur ; `nil` pour une combinaison
    /// libre, y compris un simple changement d'ordre.
    var preset: TodayPreset? { TodayPreset.allCases.first { $0.layout == self } }

    /// Ce que l'accueil montre d'abord : Essentiel tant que rien n'est
    /// enregistré sur cet iPhone, sinon la disposition enregistrée. Une valeur
    /// vide mais présente est un choix : Complet.
    static func onboardingDraft(stored: String?) -> TodayLayout {
        stored.map { decode($0) } ?? .essential
    }

    // MARK: - Les interrupteurs de l'accueil

    /// Série n'est proposée que si la série se voit.
    static func onboardingSwitches(showsStreak: Bool) -> [TodayBlock] {
        (showsStreak ? [.streak] : []) + [.challenge, .bonus, .log]
    }

    /// Après un interrupteur de l'accueil. L'étape n'en a pas pour « Boissons
    /// du jour » : tout allumer donne pourtant Complet, boissons comprises.
    func switching(_ block: TodayBlock, visible: Bool, showsStreak: Bool) -> TodayLayout {
        setting(block, visible: visible).adoptingPreset(showsStreak: showsStreak)
    }

    /// Ce que l'étape montre en s'affichant, ou quand l'interrupteur Série
    /// arrive ou s'en va. Une disposition enregistrée que l'on n'a pas touchée
    /// reste telle quelle.
    func shownInOnboarding(stored: String?, showsStreak: Bool) -> TodayLayout {
        self == Self.onboardingDraft(stored: stored) ? self : adoptingPreset(showsStreak: showsStreak)
    }

    /// Le préréglage entier dont les interrupteurs affichés sont tous dans le
    /// même état ; sinon, ou si l'ordre ou « Maintenir » ont été changés,
    /// la disposition elle-même.
    private func adoptingPreset(showsStreak: Bool) -> TodayLayout {
        guard order == TodayLayout.standard.order, isVisible(.holdButton) else { return self }
        let switches = Self.onboardingSwitches(showsStreak: showsStreak)
        return TodayPreset.allCases.map(\.layout)
            .first { preset in switches.allSatisfy { isVisible($0) == preset.isVisible($0) } } ?? self
    }

    /// Le préréglage qui montre le plus de blocs comme celle-ci : la miniature
    /// d'une combinaison enregistrée, avant tout choix.
    var closestPreset: TodayPreset {
        let gap = { (preset: TodayPreset) in hidden.symmetricDifference(preset.layout.hidden).count }
        return gap(.essential) < gap(.complete) ? .essential : .complete
    }

    /// Remontre `block` après un geste qui l'active (défi commencé, objectif
    /// adaptatif ou série allumés). N'écrit rien s'il est déjà visible : la
    /// valeur vide reste vide. À n'appeler que depuis un geste sur cet iPhone, jamais
    /// depuis une valeur reçue par iCloud.
    static func reveal(_ block: TodayBlock, in defaults: UserDefaults) {
        let layout = decode(defaults.string(forKey: key))
        guard !layout.isVisible(block) else { return }
        defaults.set(layout.setting(block, visible: true).encoded(), forKey: key)
    }
}
