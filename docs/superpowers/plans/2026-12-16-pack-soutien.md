# Pack Soutien Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** make HydroBar free on Mac and iPhone and add an optional cosmetic purchase, « Soutenir HydroBar ». It has three pay-what-you-want tiers, each a non-consumable StoreKit 2 product. It unlocks ring and water colour themes, iPhone wallpapers, iPhone app icons and Mac menu-bar icon styles.

**Architecture:**
- **Core** holds pure data and rules: `RingTheme`, `WallpaperStyle`, `AppIconChoice`, `SupportPack` and `SupportNudge`. Everything there is unit-tested.
- **Shared** holds the only StoreKit importer, `SupportStore`, an `ObservableObject` injected into both apps.
- **iOS theming** flows through the SwiftUI environment value `@Environment(\.ringColors)` (`RingColors`, set with `.ringTheme(_:)`, both in HydroBarBrand), read by `WaterRingView`, and a `WallpaperView(style:)` parameter. The iPhone widget reads the theme from `HydrationSnapshot.ringTheme`.
- **Mac theming** goes through `Theme.palette(for:)`.

**Tech Stack:** Swift 5, SwiftUI (iOS 18, macOS 15.1), StoreKit 2, Swift Testing.

**Spec:** `docs/superpowers/specs/2026-12-16-pack-soutien-design.md`. Read it first: it is the source of truth for every value.

## Global Constraints

- **Worktree:** `/Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification`, branch `aedhx/ios-soutien`.
  - Never write in `/Users/antoinedx/orca/workspaces/HydroBar/damselfish`.
  - Run each git command alone, as `git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification …`. No `cd … &&` chains.
- **`HydroBarCore` is pure.** It may only import Foundation, Combine, UserNotifications and os. StoreKit and SwiftUI are forbidden there. Two guard scripts check this: `bash src/scripts/check-core-imports.sh` and `bash src/scripts/check-core-standalone.sh`.
- **Folder-based targets** (`PBXFileSystemSynchronizedRootGroup`): a new file in an existing folder needs no pbxproj edit.
  - The iOS widget extension (`HydroBariOSWidgetExtension`) only sees `HydroBarWidget/`, `HydroBarBrand/` and Core files added one by one (as `AppGroupStore.swift` and `RingFill.swift` are, through `PBXBuildFile` entries `7E2B…20` and `7E2B…21`).
  - Folders: `HydroBarUI` = Mac and iOS; `HydroBariOS` = iPhone only; `HydroBar` = Mac only; `HydroBarBrand` = iOS app and iOS widget.
- **Stored raw values are never renamed.**
  - `RingTheme`: `ocean`, `lagoon`, `amber`, `coral`, `violet`.
  - `WallpaperStyle`: `origin`, `night`, `aurora`, `lagoon`.
  - `AppIconChoice`: `primary`, `night`, `lagoon`, `amber`, `coral`.
  - New `MenuBarIconStyle` cases: `drop = "Drop"` and `gauge = "Gauge"`.
  - `UserDefaults` keys: `ringTheme`, `wallpaperStyle`, `supportNudgeShown`, `supportLegacyCache`.
- **Product IDs:** `com.adxcool.HydroBar.support.small` (2,99 €), `com.adxcool.HydroBar.support.medium` (4,99 €), `com.adxcool.HydroBar.support.large` (9,99 €). All three are non-consumable, with Family Sharing.
- **App Store guideline 3.1.1:** an `APP_STORE` Mac build and every iOS build show **no** GitHub Sponsors link. Sponsors (`https://github.com/sponsors/aedhx`) appears only in Mac builds without `APP_STORE`.
- **Mac flavour:** `#if APP_STORE` → `.appStore`, otherwise `.direct`. iOS is always `.appStore`.
- **UI strings:**
  - Write them in English in code (`String(localized:comment:)` / `Text("…", comment:)`).
  - Add them to `HydroBarShared/Localizable.xcstrings` in 8 languages (de, es, fr, it, ja, nl, pt, zh-Hans).
  - French uses *vous*. Other languages use the informal register already used in the catalog.
  - Exact French copy is in spec § 6.
- **SwiftLint:** `file_length` errors at 1400 lines and `type_body_length` at 1100. Keep new files small.
- **Commit trailer:** `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Commit messages are in French, like the history.
- **Verification commands** (run from `src/HydroBar` unless noted):
  - TEST: `xcodebuild test -project HydroBar.xcodeproj -scheme HydroBar -destination 'platform=macOS' -only-testing:HydroBarTests CODE_SIGNING_ALLOWED=NO 2>&1 | tail -20`
  - BUILD_IOS: `xcodebuild build -project HydroBar.xcodeproj -scheme HydroBariOS -destination 'generic/platform=iOS Simulator' -derivedDataPath ../../build/dd-ios CODE_SIGNING_ALLOWED=NO 2>&1 | tail -5`
  - BUILD_APPSTORE: `xcodebuild build -project HydroBar.xcodeproj -scheme HydroBar -configuration Release -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO SWIFT_ACTIVE_COMPILATION_CONDITIONS=APP_STORE ENABLE_OUTGOING_NETWORK_CONNECTIONS=NO 2>&1 | tail -5`
  - GUARDS: from the repo root, `bash src/scripts/check-core-imports.sh && bash src/scripts/check-core-standalone.sh`
  - LINT: from the repo root, `swiftlint lint --config src/HydroBar/.swiftlint.yml --quiet | grep ": error:"` (expect no output).
- **Simulator** (screenshots only): iPhone 18 Pro Max `0F6CB3BD-C3FA-448E-8335-DA52F0F680CE`, and no other. Never launch the Mac dev app, because it touches the user's real defaults.

---

### Task 1: Core — themes, icons, pack rules, nudge, snapshot field

**Files:**
- Create: `src/HydroBar/HydroBarCore/RingTheme.swift`
- Create: `src/HydroBar/HydroBarCore/SupportPack.swift`
- Modify: `src/HydroBar/HydroBarCore/AppGroupStore.swift`: add `var ringTheme: String? = nil` to `HydrationSnapshot`, after `streak`.
- Modify: `src/HydroBar/HydroBar.xcodeproj/project.pbxproj`: add `RingTheme.swift` to the `HydroBariOSWidgetExtension` Sources. Copy the `AppGroupStore.swift` pattern: one `PBXFileReference` with `path = HydroBarCore/RingTheme.swift; sourceTree = SOURCE_ROOT`, plus one `PBXBuildFile` listed in that target's Sources build phase. Use fresh unique 24-hex ids.
- Test: `src/HydroBar/HydroBarTests/SupportPackTests.swift`

**Interfaces — Produces:**
- `enum RingTheme: String, CaseIterable, Codable, PackItem` with `palette: RingTheme.Palette` (`water`, `waterLight`, `goal`, `goalLight`: `UInt32`), `isFree`, `static let defaultItem`, `init(storedValue: String?)`.
- `enum WallpaperStyle: String, CaseIterable, Codable, PackItem`, with the same members (no palette; the colours live in HydroBarBrand).
- `enum AppIconChoice: String, CaseIterable, PackItem` with `alternateIconName: String?` (nil, `"AppIcon-Night"`, `"AppIcon-Lagoon"`, `"AppIcon-Amber"`, `"AppIcon-Coral"`) and `init(alternateIconName: String?)`.
- `protocol PackItem { var isFree: Bool { get }; static var defaultItem: Self { get } }`.
- `enum SupportFlavour { case appStore, direct }`.
- `enum SupportPack`:
  - `productIDs: [String]`
  - `paidEraEnd: Date?`
  - `isLegacyBuyer(originalPurchaseDate:paidEraEnd:)`
  - `isUnlocked(flavour:hasPurchase:isLegacy:)`
  - `effective(_:unlocked:)`
  - `canSelect(_:unlocked:)`
- `enum SupportNudge`: `shownKey`, `threshold`, `isDue(...)`.

- [ ] **Step 1: Write the failing tests** in `HydroBarTests/SupportPackTests.swift`:

```swift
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
        #expect(SupportPack.isLegacyBuyer(originalPurchaseDate: before, paidEraEnd: nil))
        #expect(SupportPack.isLegacyBuyer(originalPurchaseDate: before, paidEraEnd: end))
        #expect(!SupportPack.isLegacyBuyer(originalPurchaseDate: after, paidEraEnd: end))
        #expect(!SupportPack.isLegacyBuyer(originalPurchaseDate: end, paidEraEnd: end))
        // Pas de transaction vérifiée : on ne conclut rien.
        #expect(!SupportPack.isLegacyBuyer(originalPurchaseDate: nil, paidEraEnd: nil))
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
}
```

- [ ] **Step 2: Run the tests and confirm they fail.** Run TEST. Expected: a compile error for `RingTheme` not found.

- [ ] **Step 3: Implement `HydroBarCore/RingTheme.swift`:**

```swift
//
//  RingTheme.swift
//  HydroBarCore
//
//  Couleurs de l'anneau et de l'eau (pack Soutien, spec § 5.1). Données
//  pures en hexadécimal 0xRRGGBB : la conversion en Color vit côté
//  interface. Ce fichier est aussi compilé dans le widget iPhone.
//  Valeurs brutes stockées dans les préférences : ne jamais les renommer.
//

import Foundation

enum RingTheme: String, CaseIterable, Codable {
    case ocean, lagoon, amber, coral, violet

    struct Palette: Equatable {
        let water: UInt32
        let waterLight: UInt32
        let goal: UInt32
        let goalLight: UInt32
    }

    var palette: Palette {
        switch self {
        case .ocean:  return Palette(water: 0x0a84ff, waterLight: 0x64d2ff, goal: 0x30d158, goalLight: 0x66d4cf)
        case .lagoon: return Palette(water: 0x00a3a3, waterLight: 0x5ee6d8, goal: 0x7ed957, goalLight: 0xc5f27a)
        case .amber:  return Palette(water: 0xff9f0a, waterLight: 0xffd166, goal: 0x30d158, goalLight: 0x9be15d)
        case .coral:  return Palette(water: 0xff6b5a, waterLight: 0xffb199, goal: 0xffd60a, goalLight: 0xffe680)
        case .violet: return Palette(water: 0x8e5cf6, waterLight: 0xc4a7ff, goal: 0xff7ad9, goalLight: 0xffc2ec)
        }
    }

    var isFree: Bool { self == .ocean }
    static let defaultItem = RingTheme.ocean

    init(storedValue: String?) {
        self = storedValue.flatMap(RingTheme.init(rawValue:)) ?? .defaultItem
    }
}
```

- [ ] **Step 4: Implement `HydroBarCore/SupportPack.swift`:**

```swift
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

/// Fonds d'écran de l'app iPhone (spec § 5.2). Les couleurs vivent dans HydroBarBrand.
enum WallpaperStyle: String, CaseIterable, Codable, PackItem {
    case origin, night, aurora, lagoon

    var isFree: Bool { self == .origin }
    static let defaultItem = WallpaperStyle.origin

    init(storedValue: String?) {
        self = storedValue.flatMap(WallpaperStyle.init(rawValue:)) ?? .defaultItem
    }
}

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
    /// À régler au lancement de l'iPhone (docs/PUBLICATION_MAC_APP_STORE.md).
    static let paidEraEnd: Date? = nil

    /// Clé du cache local du statut d'ancien acheteur (quand AppTransaction échoue).
    static let legacyCacheKey = "supportLegacyCache"

    static func isLegacyBuyer(originalPurchaseDate: Date?, paidEraEnd: Date?) -> Bool {
        guard let original = originalPurchaseDate else { return false }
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
}

/// La mention unique « soutenez HydroBar », après 7 jours (spec § 6.1).
enum SupportNudge {
    static let shownKey = "supportNudgeShown"
    static let threshold = 7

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
```

- [ ] **Step 5:** in `AppGroupStore.swift`, add the field to `HydrationSnapshot`, right after `streak`:

```swift
    /// Thème de l'anneau effectif (`RingTheme.rawValue`). Optionnel : absent des
    /// anciens instantanés ; nil veut dire Océan.
    var ringTheme: String? = nil
```

Check every `HydrationSnapshot(` initializer call still compiles. The field has a default, so memberwise calls without it stay valid.

- [ ] **Step 6: Add `RingTheme.swift` to the iOS widget target** in the pbxproj, as described under Files. Then run BUILD_IOS. Expected: `BUILD SUCCEEDED`.

- [ ] **Step 7: Run the checks.** Run TEST: all tests pass, including the 14 new ones. Run GUARDS: OK. Run LINT: no errors.

- [ ] **Step 8: Commit.**

```bash
git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification add -A src/HydroBar
git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification commit -m "Pack Soutien : thèmes, icônes et règles de déblocage dans Core

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: SupportStore (StoreKit 2), StoreKit config, manager settings, wiring

**Files:**
- Create: `src/HydroBar/HydroBarShared/SupportStore.swift`
- Create: `src/HydroBar/HydroBar.storekit`, a StoreKit configuration file (JSON) with the 3 non-consumables, `familyShareable: true` and prices 2.99, 4.99 and 9.99, using EUR as the reference. It is not added to any target.
- Create: `src/HydroBar/HydroBarShared/HydrationManager+Appearance.swift`
- Modify: `src/HydroBar/HydroBarShared/HydrationManager.swift`:
  - add `@AppStorage("ringTheme") var ringThemeRaw: String = RingTheme.ocean.rawValue` and `@AppStorage("wallpaperStyle") var wallpaperStyleRaw: String = WallpaperStyle.origin.rawValue` next to `showStreak`;
  - in `writeWidgetSnapshot()`, set `snapshot.ringTheme = effectiveRingTheme.rawValue`.
- Modify: `src/HydroBar/HydroBariOS/HydroBariOSApp.swift`: create `@StateObject private var support = SupportStore(flavour: .appStore)`, inject `.environmentObject(support)`, call `support.start()` in `.task`, and wire it to the manager (below).
- Modify: `src/HydroBar/HydroBar/HydroBarApp.swift`: create the store once in the app delegate or app struct with the flavour from `#if APP_STORE`, inject it into the popover root and into Settings, then call `start()`.
- Test: `src/HydroBar/HydroBarTests/SupportStoreTests.swift`. It covers only the pure override parsing; StoreKit itself is not unit-tested.

**Interfaces — Consumes:** Task 1 (`SupportPack`, `SupportFlavour`, `RingTheme`, `WallpaperStyle`).

**Interfaces — Produces:**
- `@MainActor final class SupportStore: ObservableObject`:
  - `let flavour: SupportFlavour`
  - `@Published private(set) var products: [Product]`, sorted by price ascending
  - `@Published private(set) var hasPurchase: Bool`
  - `@Published private(set) var isLegacyBuyer: Bool`
  - `@Published private(set) var state: SupportStore.State`, where `enum State: Equatable { case idle, purchasing, pending, failed(String) }`
  - `var isUnlocked: Bool`
  - `func start()`
  - `func purchase(_ product: Product) async`
  - `func restore() async`
  - `static func debugOverride(_ raw: String?) -> DebugOverride?`, where `enum DebugOverride { case locked, unlocked, legacy }`
- `HydrationManager` (extension):
  - `var supportUnlocked: Bool`, set by the app: a plain stored property on the manager with `didSet { objectWillChange... ; writeWidgetSnapshot() }`. See Step 4.
  - `var ringTheme: RingTheme { get set }` (stored choice)
  - `var wallpaperStyle: WallpaperStyle { get set }`
  - `var effectiveRingTheme: RingTheme`
  - `var effectiveWallpaper: WallpaperStyle`
  - `var daysWithIntake: Int`

- [ ] **Step 1: Write the failing test** `SupportStoreTests.swift`:

```swift
import Foundation
import Testing
@testable import HydroBar

@MainActor
struct SupportStoreTests {
    @Test func debugOverrideParsesTheThreeValues() {
        #expect(SupportStore.debugOverride("locked") == .locked)
        #expect(SupportStore.debugOverride("unlocked") == .unlocked)
        #expect(SupportStore.debugOverride("legacy") == .legacy)
        #expect(SupportStore.debugOverride(nil) == nil)
        #expect(SupportStore.debugOverride("nope") == nil)
    }

    @Test func directFlavourIsUnlockedWithoutStoreKit() {
        let store = SupportStore(flavour: .direct)
        #expect(store.isUnlocked)
    }

    @Test func appStoreFlavourStartsLocked() {
        let store = SupportStore(flavour: .appStore, legacyCache: UserDefaults(suiteName: "SupportStoreTests-\(UUID())")!)
        #expect(!store.isUnlocked)
    }
}
```

- [ ] **Step 2:** run TEST. Expected: fails, because `SupportStore` is not defined.

- [ ] **Step 3: Implement `HydroBarShared/SupportStore.swift`.** Requirements:
  - `import StoreKit`. Initializer: `init(flavour: SupportFlavour, legacyCache: UserDefaults = .standard)`. It reads `isLegacyBuyer` from the cache key `SupportPack.legacyCacheKey`, defaulting to false.
  - `isUnlocked` returns `SupportPack.isUnlocked(flavour: flavour, hasPurchase: hasPurchase, isLegacy: isLegacyBuyer)`. In DEBUG, it first applies the override from `UserDefaults.standard.string(forKey: "HBSupport")`: `.locked` → false, `.unlocked` → true. `.legacy` makes `isLegacyBuyer` true.
  - `start()`:
    - If `flavour == .direct`, return without touching StoreKit.
    - Otherwise start a detached `Task` that iterates `Transaction.updates`. For each verified transaction it calls `await transaction.finish()` and then `await refreshEntitlements()`. Keep the task handle and cancel it in `deinit`.
    - Then launch a `Task` that runs `await loadProducts()`, `await refreshEntitlements()` and `await refreshLegacy()`.
  - `loadProducts()`: `products = (try? await Product.products(for: SupportPack.productIDs))?.sorted { $0.price < $1.price } ?? []`.
  - `refreshEntitlements()`: iterate `Transaction.currentEntitlements`. Set `hasPurchase` to true if any `.verified` transaction has `productID` in `SupportPack.productIDs` and `revocationDate == nil`.
  - `refreshLegacy()`: `if case .verified(let app) = try? await AppTransaction.shared`, compute `SupportPack.isLegacyBuyer(originalPurchaseDate: app.originalPurchaseDate, paidEraEnd: SupportPack.paidEraEnd)`, assign it, and write it to the cache. On error or `.unverified`, keep the cached value (spec § 4).
  - `purchase(_:)`: set `state = .purchasing`, then `try await product.purchase()`:
    - `.success(.verified(t))` → `await t.finish()`, `await refreshEntitlements()`, `state = .idle`;
    - `.success(.unverified)` → `state = .failed(String(localized: "The purchase could not be verified.", comment: "Support pack: purchase verification failed"))`;
    - `.pending` → `state = .pending`;
    - `.userCancelled` → `state = .idle`;
    - a thrown error → `state = .failed(error.localizedDescription)`.
  - `restore()`: `try? await AppStore.sync()`, then `await refreshEntitlements()` and `await refreshLegacy()`.

- [ ] **Step 4: Implement `HydrationManager+Appearance.swift`** and the two `@AppStorage` properties. In `HydrationManager.swift`, add a stored property next to `showStreak`:

```swift
    /// Pack Soutien débloqué, recopié depuis SupportStore par l'app (le manager
    /// n'importe pas StoreKit). Réécrit le cliché du widget avec le bon thème.
    @Published var supportUnlocked = false {
        didSet { if supportUnlocked != oldValue { writeWidgetSnapshot() } }
    }
```

If `writeWidgetSnapshot()` is `private`, make it `fileprivate`→internal as needed. The extension file:

```swift
//
//  HydrationManager+Appearance.swift
//  HydroBarShared
//
//  Apparence du pack Soutien : choix enregistrés et choix effectifs (spec § 5.5).
//

import Foundation

extension HydrationManager {
    var ringTheme: RingTheme {
        get { RingTheme(storedValue: ringThemeRaw) }
        set { objectWillChange.send(); ringThemeRaw = newValue.rawValue; writeWidgetSnapshot() }
    }

    var wallpaperStyle: WallpaperStyle {
        get { WallpaperStyle(storedValue: wallpaperStyleRaw) }
        set { objectWillChange.send(); wallpaperStyleRaw = newValue.rawValue }
    }

    var effectiveRingTheme: RingTheme { SupportPack.effective(ringTheme, unlocked: supportUnlocked) }
    var effectiveWallpaper: WallpaperStyle { SupportPack.effective(wallpaperStyle, unlocked: supportUnlocked) }

    /// Jours avec au moins une prise, aujourd'hui compris (mention unique quand la série est masquée).
    var daysWithIntake: Int {
        historyEntries.filter { $0.amountMl > 0 }.count + (currentIntakeMl > 0 ? 1 : 0)
    }
}
```

Use the manager's real name for today's total (search `HydrationManager.swift` for the `@Published` current-intake property) and the real `HistoryEntry` amount field. If `historyEntries` already includes today, drop the `+ (…)` term. Check `HydrationStats.Today` / `todayForStats` to see which applies.

- [ ] **Step 5: Wire the apps.**
  - On iOS, in `HydroBariOSApp`, add `.onReceive(support.$hasPurchase.combineLatest(support.$isLegacyBuyer)) { _ in manager.supportUnlocked = support.isUnlocked }` on the root view. Also set it once in `.task` after `support.start()`, so the DEBUG override applies.
  - Do the same on Mac wherever the manager and the store meet. Use the flavour `#if APP_STORE .appStore #else .direct #endif`.

- [ ] **Step 6: Create `HydroBar.storekit`.** Use Xcode's StoreKit configuration JSON format. In `products`, add three entries:
  - `"type": "NonConsumable"`;
  - `"familyShareable": true`;
  - `"productID"`;
  - `"referenceName"`: `"Support small"`, `"Support medium"`, `"Support large"`;
  - `"displayPrice"`: `"2.99"`, `"4.99"`, `"9.99"`;
  - `"localizations": [{"locale": "en_US", "displayName": "Support HydroBar", "description": "Unlocks colours, wallpapers and icons."}, {"locale": "fr_FR", "displayName": "Soutenir HydroBar", "description": "Débloque couleurs, fonds et icônes."}]`.

  Top-level fields: `"settings": {"_storefront": "FRA"}`, `"version": {"major": 4, "minor": 0}`, and `"identifier"` / `"nonRenewingSubscriptions": []` / `"subscriptionGroups": []`, as Xcode writes them. Validate the file with `python3 -m json.tool`.

- [ ] **Step 7: Run the checks.** TEST passes. BUILD_IOS and BUILD_APPSTORE succeed. GUARDS: OK, since StoreKit is only in Shared. LINT reports no errors.

- [ ] **Step 8: Commit.** Message: « Pack Soutien : boutique StoreKit 2, anciens acheteurs et réglages d'apparence ».

---

### Task 3: iPhone theming — ring palette environment, wallpapers, widget

**Files:**
- Create: `src/HydroBar/HydroBarBrand/RingPaletteEnvironment.swift`
- Modify: `src/HydroBar/HydroBarBrand/WaterRingView.swift`, around lines 164, 174 and 220. These are the only `Brand.water*` and `Brand.goal*` reads in the ring.
- Modify: `src/HydroBar/HydroBarBrand/Wallpaper.swift`: turn it into `WallpaperView(style: WallpaperStyle = .origin)` with palettes.
- Modify: the iOS roots that draw `WallpaperView()` or `WaterRingView`:
  - `HydroBariOS/TodayView.swift:77`;
  - `StatisticsSheet.swift:44`;
  - `StreakSheet.swift:44`;
  - `TodayLogSheet.swift:91`;
  - `HydroBarUI/OnboardingView+iOS.swift:120`.
- Modify: `HydroBarWidget/HydroBarWidget.swift`, where `WaterRingView(` is at line 256. Inject the palette from `entry.snapshot.ringTheme`. The widget keeps `WallpaperView()` with no style (Origine).

**Interfaces — Consumes:** `RingTheme.Palette` and `WallpaperStyle` (Task 1); `manager.effectiveRingTheme` and `manager.effectiveWallpaper` (Task 2).

**Interfaces — Produces:**
- `struct RingColors: Equatable`, holding `water`, `waterLight`, `goal`, `goalLight`, `waterLap2` and `goalLap2` as `Color`, plus `waterGradient` and `goalGradient`;
- `extension RingColors { init(_ theme: RingTheme) }`;
- `EnvironmentValues.ringColors` (default `RingColors(.ocean)`);
- `View.ringTheme(_ theme: RingTheme) -> some View`.

- [ ] **Step 1: Create `RingPaletteEnvironment.swift`.**
  - For `.ocean`, use exactly `Brand.water`, `Brand.waterLight`, `Brand.goal`, `Brand.goalLight`, `Brand.goalLap2` and `Brand.waterLap2`, so the default look is pixel-identical.
  - For the other themes:
    - convert the hex values with a `Color(hex:)` helper (private here);
    - make `waterLap2` the water colour at 60 % brightness, by multiplying each RGB component by 0.6;
    - make `goalLap2` the goal colour at 65 % brightness;
    - build the gradients as `LinearGradient(colors: [base, light], startPoint: .topLeading, endPoint: .bottomTrailing)`, as in `BrandPalette.swift`.

```swift
import SwiftUI

struct RingColors {
    let water: Color, waterLight: Color, goal: Color, goalLight: Color
    let waterLap2: Color, goalLap2: Color
    var waterGradient: LinearGradient { LinearGradient(colors: [water, waterLight], startPoint: .topLeading, endPoint: .bottomTrailing) }
    var goalGradient: LinearGradient { LinearGradient(colors: [goal, goalLight], startPoint: .topLeading, endPoint: .bottomTrailing) }

    init(_ theme: RingTheme) {
        if theme == .ocean {
            water = Brand.water; waterLight = Brand.waterLight; goal = Brand.goal; goalLight = Brand.goalLight
            waterLap2 = Brand.waterLap2; goalLap2 = Brand.goalLap2
            return
        }
        let p = theme.palette
        water = Color(ringHex: p.water); waterLight = Color(ringHex: p.waterLight)
        goal = Color(ringHex: p.goal); goalLight = Color(ringHex: p.goalLight)
        waterLap2 = Color(ringHex: p.water, scale: 0.6); goalLap2 = Color(ringHex: p.goal, scale: 0.65)
    }
}

private struct RingColorsKey: EnvironmentKey { static let defaultValue = RingColors(.ocean) }

extension EnvironmentValues {
    var ringColors: RingColors {
        get { self[RingColorsKey.self] }
        set { self[RingColorsKey.self] = newValue }
    }
}

extension View {
    /// Teinte l'anneau et l'eau de `WaterRingView` dans cette hiérarchie (pack Soutien).
    func ringTheme(_ theme: RingTheme) -> some View { environment(\.ringColors, RingColors(theme)) }
}

extension Color {
    init(ringHex hex: UInt32, scale: Double = 1) {
        self.init(red: Double((hex >> 16) & 0xff) / 255 * scale,
                  green: Double((hex >> 8) & 0xff) / 255 * scale,
                  blue: Double(hex & 0xff) / 255 * scale)
    }
}
```

- [ ] **Step 2: Update `WaterRingView`.** Add `@Environment(\.ringColors) private var ring`. Then replace:
  - `Brand.goalGradient` / `Brand.waterGradient` with `ring.goalGradient` / `ring.waterGradient`;
  - `Brand.goalLap2` / `Brand.waterLap2` with `ring.goalLap2` / `ring.waterLap2`;
  - the Canvas water colours with `ring.goalLight` / `ring.goal` / `ring.waterLight` / `ring.water`.

  If the Canvas closure is inside a sub-view that cannot see the environment, pass `ring` down explicitly.

- [ ] **Step 3: Turn `WallpaperView` into a styled view.**
  - Add `var style: WallpaperStyle = .origin` and a private `struct WallpaperPalette { let stops: [UInt32]; let blobs: [UInt32]; let ribbons: [UInt32]; let navy: UInt32 }`.
  - Add a `static func palette(for: WallpaperStyle) -> WallpaperPalette`:
    - `origin` uses the current literal values;
    - `night`, `aurora` and `lagoon` take the hex values from spec § 5.2, in the order: gradient stops, blobs (top-left, bottom-left), ribbons 1→5, navy blob.
  - Keep every opacity, position and geometry unchanged. Only the hex values come from the palette.
  - Every existing `WallpaperView()` call stays valid.

- [ ] **Step 4: Inject the theme at the iOS roots.**
  - On `TodayView`, use `.background(WallpaperView(style: manager.effectiveWallpaper))`.
  - On the sheets, use `.presentationBackground { WallpaperView(style: manager.effectiveWallpaper) }`, following each sheet's current form.
  - For onboarding, use the same style.
  - Apply `.ringTheme(manager.effectiveRingTheme)` once on the app's root view in `HydroBariOSApp`. Sheets inherit environment from their presenter. A sheet that does not inherit it, such as one presented from a `UIHostingController`, gets the modifier directly.

- [ ] **Step 5: Theme the widget.** In `HydroBarWidget.swift`, apply `.ringTheme(RingTheme(storedValue: entry.snapshot.ringTheme))` to the view that contains `WaterRingView` (line 256). The 7-day strip cells (lines 331-333) are not the ring, so they stay on `Brand`. This is a deliberate scope choice: spec § 5.1 covers the ring and the water only.

- [ ] **Step 6: Check the screens.** Run BUILD_IOS and TEST. Then take simulator screenshots of Today with `-HBSupport unlocked -ringTheme coral -wallpaperStyle night`. Argument-domain overrides are fine for a read-only screenshot. Save them to `build/shot-soutien-coral-night.png` and to `build/shot-soutien-default.png` (no args, which must look identical to before).

  Build and install from `build/dd-ios` with:

  ```
  xcrun simctl install 0F6CB3BD-C3FA-448E-8335-DA52F0F680CE build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app
  xcrun simctl launch 0F6CB3BD-C3FA-448E-8335-DA52F0F680CE com.adxcool.HydroBar <args>
  xcrun simctl io … screenshot
  ```

  Use the real product name. Find it with `ls build/dd-ios/Build/Products/Debug-iphonesimulator`.

- [ ] **Step 7: Commit.** Message: « Pack Soutien : anneau, eau et fonds d'écran teintés sur iPhone et dans le widget ».

---

### Task 4: iPhone Settings — Apparence and Soutenir pages, alternate app icons

**Files:**
- Create: `src/HydroBar/HydroBariOS/AppearanceSettingsForm.swift`
- Create: `src/HydroBar/HydroBariOS/SupportSettingsForm.swift`
- Create: `src/HydroBar/HydroBariOS/PackLockBadge.swift`, a small shared « lock + Pack Soutien » label.
- Create: 4 icon sets `src/HydroBar/HydroBariOS/Assets.xcassets/AppIcon-{Night,Lagoon,Amber,Coral}.appiconset/`. Each holds `Contents.json`, copied from `AppIcon.appiconset/Contents.json` with the filename changed, and a generated 1024×1024 PNG with no alpha.
- Create: `src/scripts/make-alt-icons.swift`, a CoreImage script that generates the PNGs from `AppIcon-1024.png`.
- Modify: `src/HydroBar/HydroBar.xcodeproj/project.pbxproj`, on both build configurations of the `HydroBariOS` target:
  - `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES = "AppIcon-Night AppIcon-Lagoon AppIcon-Amber AppIcon-Coral";`
  - `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS = YES;`
- Modify: `src/HydroBar/HydroBariOS/SettingsSheet.swift`: in the first section, after Data, add two `NavigationLink`s:
  - « Appearance » with icon `paintpalette.fill`;
  - « Support HydroBar » with icon `heart.fill`.
- Modify: `src/HydroBar/HydroBariOS/HydroBariOSApp.swift`: debug `-HBScreen appearance|support` opens Settings and pushes that page. Follow how `debugInitialSheet` handles `settings`. Pass an initial destination into `SettingsSheet` through an optional `NavigationPath` or `@State` initial value.

**Interfaces — Consumes:**
- `SupportStore` as `@EnvironmentObject` (Task 2);
- `manager.ringTheme`, `wallpaperStyle`, `effectiveRingTheme`, `effectiveWallpaper` (Task 2);
- `RingColors` / `.ringTheme(_:)` (Task 3);
- `AppIconChoice`, `SupportPack.canSelect` (Task 1).

- [ ] **Step 1: Write the icon script and run it.** `make-alt-icons.swift` takes `<input.png> <outdir>` and writes:
  - `AppIcon-Night.png`: `CIColorControls`, brightness −0.25, saturation 0.6;
  - `AppIcon-Lagoon.png`: `CIHueAdjust`, angle −0.5 rad;
  - `AppIcon-Amber.png`: `CIHueAdjust`, 2.6 rad;
  - `AppIcon-Coral.png`: `CIHueAdjust`, 2.2 rad.

  Each is 1024×1024 sRGB with no alpha: draw onto an opaque `CGContext`. Run it with `swift src/scripts/make-alt-icons.swift src/HydroBar/HydroBariOS/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png <scratch>`. Copy each PNG into its `.appiconset`, and check it with `sips -g hasAlpha -g pixelWidth`. Look at the four PNGs with the Read tool. If a hue looks wrong, adjust the angles in the script and say so in the report.

- [ ] **Step 2: Build `PackLockBadge`.** It is `Label { Text("Support pack", comment: "Badge on a cosmetic item reserved to the support pack") } icon: { Image(systemName: "lock.fill") }` in `.caption`, styled like other secondary labels in the iOS forms, with `.accessibilityLabel` equal to the text.

- [ ] **Step 3: Build `AppearanceSettingsForm(manager:)`.** It reads `@EnvironmentObject var support: SupportStore` and has local `@State var previewTheme: RingTheme?`, `previewWallpaper: WallpaperStyle?` and `previewIcon: AppIconChoice?`. Layout:
  - **Preview** (top `Section`, no header): a 180 pt tall rounded rectangle filled with `WallpaperView(style: previewWallpaper ?? manager.effectiveWallpaper)`. On it sits a `WaterRingView` sample at 60 % progress, styled `.ringTheme(previewTheme ?? manager.effectiveRingTheme)`. Build the `WaterRingState` the way the onboarding sample does, around `OnboardingView+iOS.swift:144`. When `previewIcon != nil`, a 60 pt rounded icon image sits in the corner: read the PNG from the asset catalog with `UIImage(named: "AppIcon-…")`, and use `"AppIcon"` for primary. If `UIImage(named:)` returns nil for an app-icon set, show the icon's name instead; do not crash.
  - **« Ring colour »:** one row per `RingTheme`, with a 4-dot swatch of its palette, the localized name (« Ocean », « Lagoon », « Amber », « Coral », « Violet »), a checkmark on `manager.ringTheme` when it is selectable, and `PackLockBadge` when `!SupportPack.canSelect(theme, unlocked: support.isUnlocked)`. Tapping a selectable row sets `manager.ringTheme = theme` and clears `previewTheme`. Tapping a locked row only sets `previewTheme = theme`.
  - **« Wallpaper »:** the same pattern, with a 36×52 thumbnail `WallpaperView(style:)` in a rounded rectangle. Names: « Origin », « Night », « Aurora », « Lagoon ».
  - **« App icon »:** the same pattern, with 44 pt icon thumbnails. Tapping a selectable icon calls `UIApplication.shared.setAlternateIconName(choice.alternateIconName)`, and on success stores the choice in `@State var currentIcon`. That state is initialized from `AppIconChoice(alternateIconName: UIApplication.shared.alternateIconName)`. A locked icon only previews. Do not change the icon after a refund (spec § 5.3).
  - **Unlock button:** when anything is previewed and locked, a prominent « Unlock with the support pack » button at the bottom pushes `SupportSettingsForm`. Use `NavigationLink`, `.buttonStyle(.borderedProminent)`.
  - **Leaving:** `.onDisappear` clears all previews.
  - **Accessibility:** every row is one combined element with `.isSelected` on the current choice. The lock text is included in the label.

- [ ] **Step 4: Build `SupportSettingsForm()`** with `@EnvironmentObject var support: SupportStore`:
  - **Header text**, in English:
    - « HydroBar is free, with no ads or subscription. The support pack helps pay for the Apple membership and the tools, and unlocks colours, wallpapers and icons. »
    - French: « HydroBar est gratuit, sans pub ni abonnement. Le pack Soutien aide à payer l'adhésion Apple et les outils, et débloque des couleurs, des fonds et des icônes. »
  - **If `support.isUnlocked`:**
    - a « Thank you for your support! » row with `heart.fill`;
    - if `support.isLegacyBuyer && !support.hasPurchase`, it reads instead « Thank you for buying HydroBar: the support pack is yours. » (French: « Merci d'avoir acheté HydroBar : le pack Soutien vous est offert. »);
    - a « Choose colours and icons » `NavigationLink` to `AppearanceSettingsForm`.
  - **Otherwise:**
    - one button per `support.products` showing `product.displayPrice`;
    - a footer « All three unlock the same things. » (French: « Les trois débloquent la même chose. »);
    - while `support.products.isEmpty`, a `ProgressView` row with « Loading prices… ». After it finishes loading with no products, show « Prices are unavailable right now. » instead.
    - Disable the buttons while `state == .purchasing`.
    - `.pending` shows « Waiting for approval. ».
    - `.failed(msg)` shows `msg` in a secondary caption.
  - **Always:** a « Restore purchases » button calling `await support.restore()`.
  - **Never** show a Sponsors link on iOS.

- [ ] **Step 5: Wire `SettingsSheet` and debug.** Add the two links and the `-HBScreen appearance|support` handling. The `HydroBariOSApp` comment listing debug screens must include them.

- [ ] **Step 6: Check the screens.** BUILD_IOS and TEST must pass. Take simulator screenshots, in French (`-AppleLanguages "(fr)" -AppleLocale fr_FR`):
  - `-HBScreen appearance -HBSupport locked` → `build/shot-soutien-apparence-locked.png`;
  - `-HBScreen appearance -HBSupport unlocked` → `…-unlocked.png`;
  - `-HBScreen support -HBSupport locked` → `build/shot-soutien-page.png`. Prices may be unavailable in the simulator without the StoreKit config; that is acceptable and shows the "unavailable" text.
  - `-HBScreen support -HBSupport legacy` → `…-legacy.png`.

  Look at each screenshot.

- [ ] **Step 7: Commit.** Message: « Pack Soutien : pages Apparence et Soutenir, icônes d'app alternatives ».

---

### Task 5: iPhone Today — the one-time support card

**Files:**
- Create: `src/HydroBar/HydroBariOS/SupportNudgeCard.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift`, around lines 64 and 185-196, where `showsReasonPrompt` and `PresetSuggestionBanner` live.
- Modify: `src/HydroBar/HydroBariOS/HydroBariOSApp.swift`: DEBUG `-HBSupportNudge YES` removes `supportNudgeShown` at launch, like `applyDebugUsageReasonReset()`, and forces the card even below 7 days. Use a manager or Today flag read from `UserDefaults.standard.bool(forKey: "HBSupportNudge")` under `#if DEBUG`.

**Interfaces — Consumes:**
- `SupportNudge.isDue`, `SupportNudge.shownKey` (Task 1);
- `support.isUnlocked`, `support.flavour` (Task 2);
- `manager.onboardingIsSettled`, `manager.showStreak`, `manager.streakStatus.totalRegularDays`, `manager.daysWithIntake`;
- the existing `showsReasonPrompt`.

- [ ] **Step 1: Add the condition to `TodayView`.** Add `@EnvironmentObject private var support: SupportStore` and `@AppStorage(SupportNudge.shownKey) private var supportNudgeShown = false`. Then:

```swift
    private var showsSupportNudge: Bool {
        guard !isCovered else { return false }
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "HBSupportNudge") && !supportNudgeShown && !showsReasonPrompt { return true }
        #endif
        return SupportNudge.isDue(flavour: support.flavour, onboardingSettled: manager.onboardingIsSettled,
                                  unlocked: support.isUnlocked, alreadyShown: supportNudgeShown,
                                  reasonPromptShowing: showsReasonPrompt, showStreak: manager.showStreak,
                                  totalRegularDays: manager.streakStatus.totalRegularDays,
                                  daysWithIntake: manager.daysWithIntake)
    }
```

- [ ] **Step 2: Build `SupportNudgeCard(onDiscover:onDismiss:)`.** Use the same visual language as `UsageReasonPrompt`: a glass card with the same paddings and `Brand` tokens; read `UsageReasonPrompt.swift` and mirror it.
  - Text: « You've been drinking regularly for 7 days. HydroBar is free: if it helps you, you can support it. » (French: « Vous buvez régulièrement depuis 7 jours. HydroBar est gratuit : si l'app vous aide, vous pouvez la soutenir. »)
  - Two buttons: « Discover » / « Découvrir », and « No thanks » / « Non merci », each with a minimum height of 44 pt.
  - Both set `supportNudgeShown = true`. « Discover » also opens Settings on the Support page: reuse the mechanism from Task 4 (the Settings sheet with an initial destination).

- [ ] **Step 3: Place the card.** It goes where `UsageReasonPrompt` sits:

```swift
if showsReasonPrompt {
    UsageReasonPrompt(manager: manager)
} else if showsSupportNudge {
    SupportNudgeCard(...)
}
if !showsReasonPrompt && !showsSupportNudge {
    PresetSuggestionBanner(manager: manager)
}
```

  Keep the existing animation, and add `showsSupportNudge` to its value.

- [ ] **Step 4: Check the screens.** BUILD_IOS and TEST must pass. Take a French screenshot with `-HBSupportNudge YES -HBSupport locked -hasCompletedOnboarding YES` → `build/shot-soutien-carte.png`. If the card is below the fold, use `-HBTodayAnchor reason`, or extend `debugScroll` with a `support` anchor that has the same id pattern.

- [ ] **Step 5: Commit.** Message: « Pack Soutien : mention unique sur Aujourd'hui après 7 jours ».

---

### Task 6: Mac — ring themes, menu-bar styles, Soutenir tab

**Files:**
- Modify: `src/HydroBar/HydroBarUI/Theme.swift`: add `static func ringColors(_ theme: RingTheme) -> (water: Color, waterLight: Color, goal: Color, goalLight: Color)`. `.ocean` returns the current system colours (`.blue`, `.cyan`, `.green`, `.mint`). Other themes return hex colours. Add `Theme.NS.ringColors(_:)` with the `NSColor` equivalents under `#if os(macOS)`.
- Modify: `src/HydroBar/HydroBarUI/ProgressRingView.swift` (lines 48-69): read colours from a `var theme: RingTheme = .ocean` parameter. Its Mac callers pass `manager.effectiveRingTheme`. Also check the iOS callers of `ProgressRingView`: they keep the default.
- Modify: `src/HydroBar/HydroBarShared/HydrationManager.swift:14-24`:
  - add `case drop = "Drop"` and `case gauge = "Gauge"` to `MenuBarIconStyle`, with `localizedName` « Drop » / « Gauge »;
  - add `extension MenuBarIconStyle: PackItem { var isFree: Bool { self == .pieRing || self == .percentage }; static let defaultItem = MenuBarIconStyle.pieRing }`;
  - make `menuBarIconStyle` decoding robust to unknown raw values. `@AppStorage` with a `RawRepresentable` already falls back to the default, so confirm that and add a test.
- Modify: `src/HydroBar/HydroBar/MenuBarIconRenderer.swift`: add `static func drop(progress: Double, showBadge: Bool) -> NSImage` and `static func gauge(progress: Double, showBadge: Bool) -> NSImage`. They are template images, the same size and badge handling as `ring(progress:showBadge:)`:
  - **drop:** a drop outline built from a Bézier curve (circle bottom, point at top) filled from the bottom up to `progress`, by clipping a rect;
  - **gauge:** a vertical rounded capsule outline filled from the bottom up to `progress`.
- Modify: `src/HydroBar/HydroBar/HydroBarApp.swift` (`updateStatusBarIcon()`, about line 290; switches at 61, 314 and 325):
  - render the **effective** style, `SupportPack.effective(manager.menuBarIconStyle, unlocked: manager.supportUnlocked)`;
  - monochrome `drop`/`gauge` use the new renderers;
  - the coloured variants tint with `Theme.NS.ringColors(manager.effectiveRingTheme)`. The coloured `drop`/`gauge` fill the template path with the water or goal colour, as the coloured percentage does;
  - `MenuBarIconView` and `createPercentageImage` read the theme colours instead of `Theme.goal`/`water`.
- Modify: `src/HydroBar/HydroBar/SettingsPreviews.swift:56`: handle the new cases.
- Modify: `src/HydroBar/HydroBar/GeneralSettingsPage.swift`:
  - in `menuBarCard`, the style picker lists all cases. Locked ones show « (Support pack) » after the name and cannot be selected: the binding's `set` ignores a locked value and sets `@State var lockedHint = true`, which shows a one-line caption « Support pack: unlock it in Support. »;
  - add a « Colours » picker over `RingTheme` with the same lock behaviour, bound to `manager.ringTheme`;
  - in a DMG build (`!APP_STORE`), `support.isUnlocked` is always true, so nothing is locked.
- Create: `src/HydroBar/HydroBar/SupportSettingsPage.swift`:
  - **App Store** (`#if APP_STORE`): the same content as the iOS `SupportSettingsForm` (text, three tier buttons, thanks / legacy thanks, restore, states), in the Mac settings card style of `GeneralSettingsPage` (`SettingsCard` or equivalent).
  - **DMG** (`#else`):
    - the same header text;
    - a « Support on GitHub Sponsors » button opening `https://github.com/sponsors/aedhx`;
    - a « Buy on the Mac App Store » button opening `https://apps.apple.com/app/id6822246305`;
    - a line « Everything is already unlocked in this version. »
- Modify: `src/HydroBar/HydroBar/SettingsView.swift:58-96`: add `case support` to `SettingsTab` with title « Support », icon `heart`, and page `SupportSettingsPage()`. Keep the legacy raw-value mapping intact, and put the case last.
- Test: add to `SupportPackTests.swift`:

```swift
    @Test func menuBarStylesKeepTheirRawValues() {
        #expect(MenuBarIconStyle.allCases.map(\.rawValue) == ["Pie Ring", "Percentage", "Drop", "Gauge"])
        #expect(MenuBarIconStyle.allCases.filter(\.isFree) == [.pieRing, .percentage])
        #expect(SupportPack.effective(MenuBarIconStyle.drop, unlocked: false) == .pieRing)
        #expect(MenuBarIconStyle(rawValue: "Bogus") == nil)
    }
```

- [ ] **Step 1:** add the test and run TEST. Expected: it fails, because `.drop` does not exist.
- [ ] **Step 2:** implement the enum cases and the `PackItem` conformance, then run TEST. Expected: pass.
- [ ] **Step 3:** implement `Theme.ringColors`, the `ProgressRingView` parameter, the renderers, the `updateStatusBarIcon` changes and the previews.
- [ ] **Step 4:** implement the General page pickers and `SupportSettingsPage`, then add the tab.
- [ ] **Step 5: Verify.**
  - TEST, BUILD_APPSTORE and a plain Mac Debug build all pass (`xcodebuild build -project HydroBar.xcodeproj -scheme HydroBar -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO`), as do BUILD_IOS, GUARDS and LINT.
  - Do **not** launch the Mac app.
  - Render the menu-bar icons to PNG for review with a tiny test or script. Add a DEBUG-free unit test that calls `MenuBarIconRenderer.drop(progress: 0.5, showBadge: false)` and checks `size == ring(...).size`. Also write the TIFF data to `build/menubar-drop.png` and `build/menubar-gauge.png` from a one-off `swift` script that only touches those files; if that is impractical, skip the PNG and rely on the test.
  - Render the Mac Support page with `ImageRenderer` in a throwaway script if feasible. Otherwise note in the report that it has not been seen on screen.
- [ ] **Step 6: Commit.** Message: « Pack Soutien sur Mac : couleurs de l'anneau, styles de barre de menus et onglet Soutenir ».

---

### Task 7: Strings in 8 languages, docs, final screenshots

**Files:**
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings`: every new key from Tasks 2 to 6, translated into de, es, fr, it, ja, nl, pt and zh-Hans.
  - French uses *vous*, with the exact copy from spec § 6.
  - Theme names in French: Océan, Lagon, Ambre, Corail, Violet. Wallpapers: Origine, Nuit, Aurore, Lagon. Menu-bar styles: Goutte, Jauge.
  - « Support pack » → « Pack Soutien ».
  - Edit the JSON additively; never reorder or drop existing entries. Validate with `python3 -m json.tool`.
  - If `src/scripts/add-strings.py` exists in this branch, it may be used. It rewrites `"" : {}` and drops the trailing newline, so restore the newline.
- Modify: `docs/TESTFLIGHT_IOS.md`. Add a section « Pack Soutien » with:
  - how to attach `src/HydroBar/HydroBar.storekit` to the HydroBariOS scheme (Edit Scheme › Run › Options › StoreKit Configuration) for simulator purchases;
  - the debug args `-HBSupport locked|unlocked|legacy`, `-HBScreen appearance|support` and `-HBSupportNudge YES`;
  - the device checks from spec § 8: sandbox purchase of each tier, restore, Family Sharing, sandbox refund (the theme falls back to default, the stored choice is kept), icon change, widget colour, the nudge appearing once, and on Mac the coloured menu-bar icon with each theme plus drop and gauge.
- Modify: `docs/PUBLICATION_MAC_APP_STORE.md`. Add a « Passage au gratuit + pack Soutien » checklist from spec § 9:
  - create the 3 IAPs with Family Sharing;
  - set the price to 0 € on the day of the iPhone launch;
  - set `SupportPack.paidEraEnd` to that day in `HydroBarCore/SupportPack.swift`;
  - update the README;
  - check the Small Business Program.
  - Also update the existing price line (line 105) to say it changes at the iPhone launch.
- Modify: `docs/BACKLOG.md`. In « Décisions actées », record that the app becomes free with an optional cosmetic pack, decided on 16 December 2026, replacing « Store payant une fois ». Mark B-45 GitHub Sponsors as needed before the next DMG.
- Modify: `docs/ROADMAP_FONCTIONNALITES.md`. Add one bullet in the same style as the gamification and onboarding bullets.
- Do **not** change `README.md` pricing yet: that happens at launch (spec § 9).

- [ ] **Step 1:** add the strings and validate the JSON. Run BUILD_IOS, then check that no new key is left untranslated:

```bash
python3 - <<'EOF'
import json
d = json.load(open('src/HydroBar/HydroBarShared/Localizable.xcstrings'))
langs = ['de','es','fr','it','ja','nl','pt','zh-Hans']
missing = [k for k,v in d['strings'].items() if v.get('extractionState') != 'stale' and any(l not in v.get('localizations',{}) for l in langs)]
print(len(missing)); print(missing[:40])
EOF
```

  Expected: 0 new keys missing. Keys that were already missing before this branch can be ignored: compare against `git show aedhx/ios-onboarding-why:src/HydroBar/HydroBarShared/Localizable.xcstrings`.

- [ ] **Step 2:** write the docs.
- [ ] **Step 3: Take the final French screenshots** on the simulator, in `build/`:
  - `shot-soutien-fr-apparence.png`: locked, with Coral previewed. Tap simulation is not available, so use the unlocked + coral args.
  - `shot-soutien-fr-page.png`
  - `shot-soutien-fr-carte.png`
  - `shot-soutien-fr-today-coral.png`

  Look at each one.
- [ ] **Step 4: Run the full verification:** TEST, BUILD_IOS, BUILD_APPSTORE, GUARDS and LINT.
- [ ] **Step 5: Commit.** Message: « Pack Soutien : traductions, recette et checklist de lancement ».
