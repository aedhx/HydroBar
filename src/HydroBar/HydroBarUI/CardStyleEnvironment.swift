//
//  CardStyleEnvironment.swift
//  HydroBarUI
//
//  Le style de carte effectif, posé une fois à la racine puis lu par toutes
//  les surfaces (spec 2026-12-17 § 3).
//

import SwiftUI

private struct CardStyleKey: EnvironmentKey {
    static let defaultValue: CardStyle = .glass
}

extension EnvironmentValues {
    var cardStyle: CardStyle {
        get { self[CardStyleKey.self] }
        set { self[CardStyleKey.self] = newValue }
    }
}

enum LiquidGlass {
    /// Vrai seulement avec le SDK 26 (Swift 6.2) et un système 26.
    static var isSupported: Bool {
        #if compiler(>=6.2)
        if #available(macOS 26.0, iOS 26.0, *) { return true }
        return false
        #else
        return false
        #endif
    }
}

/// Lit le réglage et « Réduire la transparence », puis pose le style effectif.
struct CardStyleRoot: ViewModifier {
    @AppStorage(CardStyle.storageKey) private var stored = CardStyle.glass.rawValue
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content.environment(\.cardStyle, CardStyle.effective(
            stored: storedValue,
            reduceTransparency: reduceTransparency,
            supportsLiquidGlass: LiquidGlass.isSupported))
    }

    private var storedValue: String {
        #if DEBUG
        if let override = UserDefaults.standard.string(forKey: CardStyle.debugKey) { return override }
        #endif
        return stored
    }
}
