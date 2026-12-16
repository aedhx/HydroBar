//
//  SupportPackTests.swift
//  HydroBarTests
//
//  Pack Soutien : palettes, règles de déblocage, anciens acheteurs,
//  choix effectif, mention unique et cliché du widget.
//

import Foundation
import Testing
@testable import HydroBar

struct SupportPackTests {
    // MARK: Valeurs stockées

    @Test func rawValuesAreStable() {
        #expect(RingTheme.allCases.map(\.rawValue) == ["ocean", "lagoon", "amber", "coral", "violet"])
        #expect(WallpaperStyle.allCases.map(\.rawValue) == ["origin", "night", "aurora", "lagoon"])
        #expect(AppIconChoice.allCases.map(\.rawValue) == ["primary", "night", "lagoon", "amber", "coral"])
    }

    @Test func onlyDefaultsAreFree() {
        #expect(RingTheme.allCases.filter(\.isFree) == [.ocean])
        #expect(WallpaperStyle.allCases.filter(\.isFree) == [.origin])
        #expect(AppIconChoice.allCases.filter(\.isFree) == [.primary])
        #expect(RingTheme.defaultItem == .ocean)
        #expect(WallpaperStyle.defaultItem == .origin)
        #expect(AppIconChoice.defaultItem == .primary)
    }

    @Test func unknownStoredValuesFallBackToDefault() {
        #expect(RingTheme(storedValue: nil) == .ocean)
        #expect(RingTheme(storedValue: "neon") == .ocean)
        #expect(RingTheme(storedValue: "coral") == .coral)
        #expect(WallpaperStyle(storedValue: "x") == .origin)
    }

    @Test func oceanMatchesTheBrandColours() {
        let ocean = RingTheme.ocean.palette
        #expect(ocean == RingTheme.Palette(water: 0x0a84ff, waterLight: 0x64d2ff, goal: 0x30d158, goalLight: 0x66d4cf))
    }

    @Test func everyPaletteKeepsGoalDistinctFromWater() {
        for theme in RingTheme.allCases {
            let p = theme.palette
            #expect(Set([p.water, p.waterLight, p.goal, p.goalLight]).count == 4, "\(theme)")
        }
    }

    @Test func appIconNamesMatchTheAssetCatalog() {
        #expect(AppIconChoice.primary.alternateIconName == nil)
        #expect(AppIconChoice.night.alternateIconName == "AppIcon-Night")
        #expect(AppIconChoice(alternateIconName: "AppIcon-Coral") == .coral)
        #expect(AppIconChoice(alternateIconName: nil) == .primary)
        #expect(AppIconChoice(alternateIconName: "Bogus") == .primary)
    }

    // MARK: Déblocage

    @Test func productIDsAreTheThreeTiers() {
        #expect(SupportPack.productIDs == [
            "com.adxcool.HydroBar.support.small",
            "com.adxcool.HydroBar.support.medium",
            "com.adxcool.HydroBar.support.large"
        ])
    }

    @Test func directBuildIsAlwaysUnlocked() {
        #expect(SupportPack.isUnlocked(flavour: .direct, hasPurchase: false, isLegacy: false))
    }

    @Test func appStoreUnlocksWithPurchaseOrLegacy() {
        #expect(!SupportPack.isUnlocked(flavour: .appStore, hasPurchase: false, isLegacy: false))
        #expect(SupportPack.isUnlocked(flavour: .appStore, hasPurchase: true, isLegacy: false))
        #expect(SupportPack.isUnlocked(flavour: .appStore, hasPurchase: false, isLegacy: true))
    }

    @Test func legacyBuyerRule() {
        let end = Date(timeIntervalSince1970: 2_000_000_000)
        let before = end.addingTimeInterval(-1)
        let after = end.addingTimeInterval(1)
        // Pas de date de fin : l'app est encore payante, toute copie vérifiée a été achetée.
        #expect(SupportPack.isLegacyBuyer(originalPurchaseDate: before, paidEraEnd: nil, isProduction: true))
        #expect(SupportPack.isLegacyBuyer(originalPurchaseDate: before, paidEraEnd: end, isProduction: true))
        #expect(!SupportPack.isLegacyBuyer(originalPurchaseDate: after, paidEraEnd: end, isProduction: true))
        #expect(!SupportPack.isLegacyBuyer(originalPurchaseDate: end, paidEraEnd: end, isProduction: true))
        // Pas de transaction vérifiée : on ne conclut rien.
        #expect(!SupportPack.isLegacyBuyer(originalPurchaseDate: nil, paidEraEnd: nil, isProduction: true))
    }

    /// Sandbox, TestFlight, Xcode, App Review : jamais anciens acheteurs, sinon
    /// les boutons d'achat ne s'affichent pour personne avant la production.
    @Test func nonProductionCopyIsNeverALegacyBuyer() {
        let end = Date(timeIntervalSince1970: 2_000_000_000)
        let before = end.addingTimeInterval(-1)
        #expect(!SupportPack.isLegacyBuyer(originalPurchaseDate: before, paidEraEnd: nil, isProduction: false))
        #expect(!SupportPack.isLegacyBuyer(originalPurchaseDate: before, paidEraEnd: end, isProduction: false))
        #expect(!SupportPack.isLegacyBuyer(originalPurchaseDate: end.addingTimeInterval(1), paidEraEnd: end,
                                           isProduction: false))
    }

    @Test func lockedChoiceShowsDefaultButStaysStored() {
        #expect(SupportPack.effective(RingTheme.coral, unlocked: false) == .ocean)
        #expect(SupportPack.effective(RingTheme.coral, unlocked: true) == .coral)
        #expect(SupportPack.effective(WallpaperStyle.night, unlocked: false) == .origin)
        #expect(SupportPack.canSelect(RingTheme.ocean, unlocked: false))
        #expect(!SupportPack.canSelect(RingTheme.violet, unlocked: false))
        #expect(SupportPack.canSelect(RingTheme.violet, unlocked: true))
    }

    // MARK: Mention unique

    private func nudge(flavour: SupportFlavour = .appStore, settled: Bool = true, unlocked: Bool = false,
                       shown: Bool = false, reasonPrompt: Bool = false, showStreak: Bool = true,
                       regular: Int = 7, withIntake: Int = 7) -> Bool {
        SupportNudge.isDue(flavour: flavour, onboardingSettled: settled, unlocked: unlocked,
                           alreadyShown: shown, reasonPromptShowing: reasonPrompt,
                           showStreak: showStreak, totalRegularDays: regular, daysWithIntake: withIntake)
    }

    @Test func nudgeAppearsAfterSevenRegularDays() {
        #expect(SupportNudge.threshold == 7)
        #expect(nudge())
        #expect(!nudge(regular: 6))
    }

    @Test func nudgeUsesDaysWithIntakeWhenStreakIsHidden() {
        #expect(nudge(showStreak: false, regular: 0, withIntake: 7))
        #expect(!nudge(showStreak: false, regular: 30, withIntake: 6))
    }

    @Test func nudgeNeverShowsWhenBlocked() {
        #expect(!nudge(flavour: .direct))
        #expect(!nudge(settled: false))
        #expect(!nudge(unlocked: true))
        #expect(!nudge(shown: true))
        #expect(!nudge(reasonPrompt: true))
    }

    // MARK: Cliché du widget

    @Test func oldSnapshotWithoutThemeStillDecodes() throws {
        let json = """
        {"currentMl":500,"targetMl":2000,"unit":"ml","lastUpdated":0,"weekHistory":[]}
        """
        let snapshot = try JSONDecoder().decode(HydrationSnapshot.self, from: Data(json.utf8))
        #expect(snapshot.ringTheme == nil)
        #expect(RingTheme(storedValue: snapshot.ringTheme) == .ocean)
    }

    // MARK: Barre de menus

    @Test func menuBarStylesKeepTheirRawValues() {
        #expect(MenuBarIconStyle.allCases.map(\.rawValue) == ["Pie Ring", "Percentage", "Drop", "Gauge"])
        #expect(MenuBarIconStyle.allCases.filter(\.isFree) == [.pieRing, .percentage])
        #expect(SupportPack.effective(MenuBarIconStyle.drop, unlocked: false) == .pieRing)
        #expect(MenuBarIconStyle(rawValue: "Bogus") == nil)
    }

    @Test func newMenuBarRenderersMatchTheRingSize() {
        let ring = MenuBarIconRenderer.ring(progress: 0.5, showBadge: false)
        #expect(MenuBarIconRenderer.drop(progress: 0.5, showBadge: true).size == ring.size)
        #expect(MenuBarIconRenderer.gauge(progress: 0.5, showBadge: false).size == ring.size)
        #expect(MenuBarIconRenderer.drop(progress: 0.5, showBadge: false).isTemplate)
        #expect(!MenuBarIconRenderer.gauge(progress: 0.5, showBadge: false, tint: .systemBlue).isTemplate)
    }
}
