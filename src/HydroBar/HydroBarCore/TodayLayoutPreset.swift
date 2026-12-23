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
    /// La disposition toute faite en vigueur ; `nil` pour une combinaison
    /// libre, y compris un simple changement d'ordre.
    var preset: TodayPreset? { TodayPreset.allCases.first { $0.layout == self } }

    /// Ce que l'accueil montre d'abord : Essentiel tant que rien n'est
    /// enregistré sur cet iPhone, sinon la disposition enregistrée. Une valeur
    /// vide mais présente est un choix : Complet.
    static func onboardingDraft(stored: String?) -> TodayLayout {
        stored.map { decode($0) } ?? .essential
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
