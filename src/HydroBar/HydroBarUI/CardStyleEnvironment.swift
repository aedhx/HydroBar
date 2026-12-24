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

#if os(macOS)
private struct IsFeltKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// Vrai sous le thème Feutrine. Sur iPhone, cette valeur est aussi un trait
    /// que lisent les couleurs `Brand` : voir HydroBarBrand/FeltTrait.swift.
    var isFelt: Bool {
        get { self[IsFeltKey.self] }
        set { self[IsFeltKey.self] = newValue }
    }
}
#endif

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

/// Lit le thème, le style de cartes et « Réduire la transparence », puis pose
/// le thème et le style effectifs.
struct CardStyleRoot: ViewModifier {
    /// Un thème imposé à cette partie de l'écran ; nil : celui du réglage.
    var forced: AppTheme?
    @AppStorage(AppTheme.storageKey) private var storedTheme = AppTheme.glass.rawValue
    @AppStorage(CardStyle.storageKey) private var stored = CardStyle.glass.rawValue
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .environment(\.cardStyle, CardStyle.effective(
                stored: storedValue,
                theme: theme,
                reduceTransparency: reduceTransparency,
                supportsLiquidGlass: LiquidGlass.isSupported))
            .environment(\.isFelt, theme == .felt)
    }

    private var theme: AppTheme { forced ?? Self.theme(stored: storedTheme) }

    /// Le thème du réglage, ou celui de l'argument de débogage.
    static func theme(stored: String?) -> AppTheme {
        #if DEBUG
        if let override = UserDefaults.standard.string(forKey: AppTheme.debugKey) { return .effective(stored: override) }
        #endif
        return .effective(stored: stored)
    }

    private var storedValue: String {
        #if DEBUG
        if let override = UserDefaults.standard.string(forKey: CardStyle.debugKey) { return override }
        #endif
        return stored
    }
}
