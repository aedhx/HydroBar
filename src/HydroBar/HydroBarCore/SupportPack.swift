//
//  SupportPack.swift
//  HydroBarCore
//
//  Pack « Soutenir HydroBar » : règles pures (spec § 2 à § 6). StoreKit
//  vit dans SupportStore (HydroBarShared) ; ici, aucune dépendance.
//

import Foundation

/// Un élément cosmétique : gratuit (l'élément par défaut) ou réservé au pack.
protocol PackItem: Equatable {
    var isFree: Bool { get }
    static var defaultItem: Self { get }
}

extension RingTheme: PackItem {}

extension WallpaperStyle: PackItem {}

/// Icônes d'app iPhone (spec § 5.3). Les noms suivent les jeux d'icônes du catalogue.
enum AppIconChoice: String, CaseIterable, PackItem {
    case primary, night, lagoon, amber, coral

    var isFree: Bool { self == .primary }
    static let defaultItem = AppIconChoice.primary

    var alternateIconName: String? {
        switch self {
        case .primary: return nil
        case .night:   return "AppIcon-Night"
        case .lagoon:  return "AppIcon-Lagoon"
        case .amber:   return "AppIcon-Amber"
        case .coral:   return "AppIcon-Coral"
        }
    }

    init(alternateIconName: String?) {
        self = Self.allCases.first { $0.alternateIconName == alternateIconName && $0 != .primary }
            ?? .primary
    }
}

/// Où l'app a été installée : App Store (achat intégré) ou DMG (tout débloqué).
enum SupportFlavour: Equatable {
    case appStore, direct
}

enum SupportPack {
    static let productIDs = [
        "com.adxcool.HydroBar.support.small",
        "com.adxcool.HydroBar.support.medium",
        "com.adxcool.HydroBar.support.large"
    ]

    /// Jour où la fiche App Store passe de 1,99 € à gratuit. `nil` : l'app est
    /// encore payante, donc toute copie App Store vérifiée a été achetée.
    /// À régler dans le build soumis avant le lancement de l'iPhone
    /// (docs/PUBLICATION_MAC_APP_STORE.md).
    static let paidEraEnd: Date? = nil

    /// Clé du cache local du statut d'ancien acheteur (quand AppTransaction échoue).
    static let legacyCacheKey = "supportLegacyCache"
    /// Clé du cache local de l'achat du pack : un acheteur retrouve son thème
    /// dès le lancement, avant la lecture des droits StoreKit qui le confirme.
    static let purchaseCacheKey = "supportPurchaseCache"

    /// Seule une copie de production a pu être achetée du temps où l'app était
    /// payante : sandbox, TestFlight, Xcode et l'App Review ne le sont jamais.
    static func isLegacyBuyer(originalPurchaseDate: Date?, paidEraEnd: Date?, isProduction: Bool) -> Bool {
        guard isProduction, let original = originalPurchaseDate else { return false }
        guard let end = paidEraEnd else { return true }
        return original < end
    }

    static func isUnlocked(flavour: SupportFlavour, hasPurchase: Bool, isLegacy: Bool) -> Bool {
        flavour == .direct || hasPurchase || isLegacy
    }

    /// L'élément à afficher : le choix enregistré, ou l'élément par défaut s'il est verrouillé.
    static func effective<Item: PackItem>(_ stored: Item, unlocked: Bool) -> Item {
        canSelect(stored, unlocked: unlocked) ? stored : Item.defaultItem
    }

    static func canSelect<Item: PackItem>(_ item: Item, unlocked: Bool) -> Bool {
        item.isFree || unlocked
    }

    /// Thème écrit dans le cliché du widget. Tant que l'état du pack n'est pas
    /// établi, on garde celui du cliché précédent : « pas encore su » n'est
    /// pas « verrouillé », et un acheteur ne doit pas repasser à Océan.
    static func snapshotRingTheme(known: Bool, effective: RingTheme,
                                  previous: @autoclosure () -> String?) -> String? {
        known ? effective.rawValue : previous()
    }
}

/// La mention unique « soutenez HydroBar », après 7 jours (spec § 6.1).
enum SupportNudge {
    static let shownKey = "supportNudgeShown"
    static let threshold = 7
    /// Le jour où la mention s'est affichée : pas d'astuce ce jour-là (spec
    /// 2026-12-21 § 3.2, écart 8). Local.
    static let shownDayKey = "supportNudgeShownDay"

    static func noteShown(now: Date = Date(), in defaults: UserDefaults = .standard) {
        defaults.set(now.timeIntervalSince1970, forKey: shownDayKey)
    }

    static func shownDay(in defaults: UserDefaults = .standard) -> Date? {
        let stamp = defaults.double(forKey: shownDayKey)
        return stamp > 0 ? Date(timeIntervalSince1970: stamp) : nil
    }

    // swiftlint:disable:next function_parameter_count
    static func isDue(flavour: SupportFlavour, onboardingSettled: Bool, unlocked: Bool,
                      alreadyShown: Bool, reasonPromptShowing: Bool, showStreak: Bool,
                      totalRegularDays: Int, daysWithIntake: Int) -> Bool {
        guard flavour == .appStore, onboardingSettled, !unlocked, !alreadyShown, !reasonPromptShowing else {
            return false
        }
        return (showStreak ? totalRegularDays : daysWithIntake) >= threshold
    }
}
