//
//  FeltTrait.swift
//  HydroBarBrand
//
//  Le thème Feutrine vu par les couleurs (spec 2026-12-24 § 4). `isFelt` est à
//  la fois une valeur d'environnement SwiftUI et un trait UIKit : une couleur
//  `Brand` se résout toute seule, dans une vue, un `Canvas`, un dégradé ou une
//  teinte de contrôle, et change à chaud. Faux par défaut : le widget, qui
//  compile ce dossier, reste en Verre.
//
//  Une feuille ne reçoit pas l'environnement de la vue qui l'ouvre pour une clé
//  liée à un trait : elle relit les traits de la scène. `FeltSceneTrait` pose
//  donc le trait sur la scène aussi.
//
//  La montre compile aussi ce dossier. Elle n'a ni traits ni Feutrine : `felt`
//  y rend la couleur telle quelle.
//

import SwiftUI
import UIKit

#if os(watchOS)
extension EnvironmentValues {
    /// Toujours faux : la montre reste en Verre.
    @Entry var isFelt = false
}
#else
struct FeltTrait: UITraitDefinition {
    static let defaultValue = false
    static let affectsColorAppearance = true
    static let name = "isFelt"
    static let identifier = "com.adxcool.HydroBar.isFelt"
}

private struct IsFeltKey: EnvironmentKey, UITraitBridgedEnvironmentKey {
    static let defaultValue = FeltTrait.defaultValue
    static func read(from traitCollection: UITraitCollection) -> Bool { traitCollection[FeltTrait.self] }
    static func write(to mutableTraits: inout any UIMutableTraits, value: Bool) { mutableTraits[FeltTrait.self] = value }
}

extension EnvironmentValues {
    /// Vrai sous le thème Feutrine.
    var isFelt: Bool {
        get { self[IsFeltKey.self] }
        set { self[IsFeltKey.self] = newValue }
    }
}
#endif

extension Color {
    init(_ tone: FeltTone) {
        self.init(.sRGB, red: tone.channels[0], green: tone.channels[1], blue: tone.channels[2], opacity: tone.alpha)
    }

    /// Cette couleur sous le Verre ; sous la Feutrine, ce rôle, de jour ou de nuit.
    func felt(_ role: KeyPath<FeltPalette, FeltTone>) -> Color {
        felt(day: FeltPalette.day[keyPath: role], night: FeltPalette.night[keyPath: role])
    }

    func felt(day: FeltTone, night: FeltTone) -> Color {
        #if os(watchOS)
        return self
        #else
        let (glass, day, night) = (UIColor(self), UIColor(Color(day)), UIColor(Color(night)))
        return Color(uiColor: UIColor { traits in
            guard traits[FeltTrait.self] else { return glass.resolvedColor(with: traits) }
            return traits.userInterfaceStyle == .dark ? night : day
        })
        #endif
    }
}

#if !os(watchOS)

/// Pose le trait sur la scène de la fenêtre, pour les feuilles, les plein écran
/// et les alertes. À mettre une fois, à la racine, sous `CardStyleRoot`.
struct FeltSceneTrait: UIViewRepresentable {
    @Environment(\.isFelt) private var isFelt

    func makeUIView(context: Context) -> Probe {
        let view = Probe()
        view.isHidden = true
        view.isUserInteractionEnabled = false
        view.isFelt = isFelt
        return view
    }

    func updateUIView(_ view: Probe, context: Context) { view.isFelt = isFelt }

    final class Probe: UIView {
        var isFelt = false { didSet { apply() } }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            apply()
        }

        private func apply() {
            guard let scene = window?.windowScene, scene.traitCollection[FeltTrait.self] != isFelt else { return }
            scene.traitOverrides[FeltTrait.self] = isFelt
        }
    }
}

/// Le Verre sur toute une feuille. Une page poussée dans sa pile de navigation et
/// la teinte d'un bouton de barre relisent les traits de la feuille, pas
/// l'environnement SwiftUI (vu au simulateur) : on pose donc le trait sur elle.
struct GlassSheetTrait: UIViewRepresentable {
    /// Les Réglages sous la Feutrine : les gris du système, à 3,4:1, prennent leur version « contraste augmenté ».
    /// Tous à la fois, notes et valeurs, sans rien changer sous le Verre.
    let raisesContrast: Bool

    func makeUIView(context: Context) -> Probe {
        let view = Probe()
        view.isHidden = true
        view.isUserInteractionEnabled = false
        view.raisesContrast = raisesContrast
        return view
    }

    func updateUIView(_ view: Probe, context: Context) { view.raisesContrast = raisesContrast }

    final class Probe: UIView {
        var raisesContrast = false {
            didSet { if raisesContrast != oldValue { apply() } }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            apply()
        }

        private func apply() {
            guard window != nil else { return }
            let sheet = sequence(first: self as UIResponder, next: \.next).lazy
                .compactMap { $0 as? UIViewController }
                .first { $0.parent == nil && $0.presentingViewController != nil }
            sheet?.traitOverrides[FeltTrait.self] = false
            if raisesContrast {
                sheet?.traitOverrides.accessibilityContrast = .high
            } else {
                sheet?.traitOverrides.remove(UITraitAccessibilityContrast.self)
            }
        }
    }
}
#endif
