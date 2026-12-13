# HydroBar : synchro iCloud et types de boissons — plan d'implémentation (sous-projet 2)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ajouter les types de boissons (coefficient figé dans chaque prise, touches rapides typées, réglages Boissons, répartition dans les statistiques) et la synchronisation iCloud privée entre l'iPhone et le Mac avec CKSyncEngine, en ne migrant le format du journal qu'une seule fois (v3).

**Architecture:**
- **`HydroBarCore/` (pur, testé sur Mac).** Catalogue des boissons, journal v3 (objectifs datés, pierres tombales, boissons perso), sommes en part comptée, touches typées, et toute la logique de synchro sans CloudKit : `SyncRecord`, `SyncMapper`, `SyncMerge`, `SyncedSettings`, `SyncState`, `SyncEntitlement`.
- **`HydroBarSync/` (nouveau dossier synchronisé).** Le seul code qui importe CloudKit : `RecordCodec`, `SyncStateStore`, `SyncEngineDriving` (et son implémentation `CloudSyncEngine` autour de `CKSyncEngine`), `SyncCoordinator`, `AppSync`. Membre des deux apps seulement, jamais des widgets.
- **`HydrationManager`.** Il reste la façade : les réglages synchronisés sont interceptés par observation KVO de `UserDefaults.standard` (§ 6.1), les prises distantes entrent par `HydrationStore.applyRemote(_:)`, sans pile d'annulation ni émission locale.
- **Interfaces.** iPhone dans l'identité du sous-projet 1 (Brand, vitre, Bricolage / Instrument Sans), feuille Réglages au thème système. Mac natif.

**Tech Stack:** Swift 5 (`SWIFT_VERSION = 5.0`), SwiftUI (iOS 18, macOS 15.1), CloudKit (`CKSyncEngine`), AppIntents, WidgetKit, Swift Testing, SwiftLint.

**Spec:** `docs/superpowers/specs/2026-12-13-synchro-boissons-design.md`. La lire en entier avant la Task 1. Ce plan la suit ; les écarts assumés sont listés en fin de document (« Décisions prises pendant la rédaction du plan »).

## Global Constraints

- **Branche.** Tout se fait sur `aedhx/ios-sync-boissons`. Une autre session a déjà changé la branche de ce worktree : avant **chaque** commit, `git branch --show-current` doit afficher `aedhx/ios-sync-boissons`. Sinon, s'arrêter et le signaler.
- **Git.**
  - Ne jamais committer `.superpowers/`.
  - Ne jamais utiliser `git stash` nu. Pour mettre du travail de côté : un commit WIP temporaire.
- **Cibles de déploiement.** iOS 18.0 et macOS 15.1, inchangées. Toute API, tout symbole SF doit exister sur ces versions.
- **Core pur.** `HydroBarCore/*.swift` n'importe que `Foundation`, `Combine`, `UserNotifications` et `os` (scripts `check-core-imports.sh` et `check-core-standalone.sh`). CloudKit n'apparaît que dans `HydroBarSync/` (et dans les tests).
- **`HydroBarSync/`.** Membre de `HydroBar` (app Mac, `7E79EE3C2F1683FE00D2D070`) et de `HydroBariOS` (`7E2A00000000000000000001`), d'aucune autre cible. Les tests y accèdent par `@testable import HydroBar` (l'hôte des tests est l'app Mac).
- **Mac.** Apparence native. Ce sous-projet modifie volontairement l'app Mac (spec § 1) : la règle « Mac identique à l'octet » ne s'applique pas.
- **iPhone.** Les nouveaux écrans suivent l'identité du sous-projet 1 : jetons `Brand`, vitre, Bricolage Grotesque pour les titres et les chiffres, Instrument Sans pour le texte, toujours avec `relativeTo:`. Les feuilles Réglages suivent le thème du système. Pas de texte blanc sur `#0a84ff`. Le vert n'apparaît qu'à l'objectif atteint : aucune teinte de boisson n'est verte.
- **Chaînes.** Chaque chaîne visible entre dans `HydroBarShared/Localizable.xcstrings` (ou `HydroBarWidget/Localizable.xcstrings` pour le widget) avec ses 8 traductions (de, es, fr, it, ja, nl, pt, zh-Hans), dans la tâche qui la crée. Le français vouvoie, comme le reste du catalogue. Réutiliser une clé existante quand le sens est le même. Le catalogue ne perd rien.
- **Tests.** Les 260 tests du départ restent verts. Un test existant ne change que lorsque l'API qu'il appelle change (listé dans la tâche concernée). Chaque tâche indique le compte attendu.
- **Langue.** Commentaires, documentation et messages de commit en français.
- **Commits.** Un commit par tâche, message en français qui se termine par une ligne vide puis `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- **Confidentialité.** Ne jamais afficher la valeur de `DEVELOPMENT_TEAM` (ni dans une commande, ni dans un rapport, ni dans un document).
- **Lint.** Aucune erreur SwiftLint (`file_length` 1400, `type_body_length` 1100). `HydrationManager.swift` fait déjà 1328 lignes : le nouveau code du manager va dans des extensions (`HydrationManager+Drinks.swift`, `HydrationManager+Sync.swift`). Seules les propriétés stockées (`@AppStorage`, `let`) entrent dans la classe.

## Commandes de référence

Elles s'exécutent depuis `/Users/antoinedx/orca/workspaces/HydroBar/damselfish`, avec la signature désactivée (`CODE_SIGNING_ALLOWED=NO`). Pas de BUILD_DMG : il exige le certificat Developer ID d'Antoine (la Task 10 valide le script autrement).

```bash
# TEST — tous les tests Mac (≈ 2 min)
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd \
  -skip-testing:HydroBarUITests CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|TEST (SUCCEEDED|FAILED)"

# TEST_ONE — une suite (fichier de tests sans suite : utiliser le nom du fichier sans .swift)
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd \
  -only-testing:HydroBarTests/<Suite> CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|✔|TEST (SUCCEEDED|FAILED)"

# COUNT
xcrun xcresulttool get test-results summary \
  --path "$(ls -td build/dd/Logs/Test/*.xcresult | head -1)" | grep -E '"(passed|failed)Tests"'

# GUARDS
bash src/scripts/check-core-imports.sh && bash src/scripts/check-core-standalone.sh

# BUILD_APPSTORE — variante App Store Mac
xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Release -destination 'platform=macOS' -derivedDataPath build/dd-appstore \
  CODE_SIGNING_ALLOWED=NO SWIFT_ACTIVE_COMPILATION_CONDITIONS=APP_STORE \
  ENABLE_OUTGOING_NETWORK_CONNECTIONS=NO 2>&1 | grep -E "error:|BUILD (SUCCEEDED|FAILED)"

# BUILD_IOS — app iPhone (et son widget) pour le simulateur
xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBariOS \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/dd-ios CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|warning: .*deprecated|BUILD (SUCCEEDED|FAILED)"

# LINT
swiftlint lint --config src/HydroBar/.swiftlint.yml --quiet | grep ": error:" ; echo "lint exit: done"

# SIM — simulateur iPhone 18 Pro (iOS 27.0)
DEV=51015D1B-BDC8-4FD9-9B92-CD63B9A5E9E0
xcrun simctl boot $DEV 2>/dev/null; xcrun simctl bootstatus $DEV -b >/dev/null
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl install $DEV build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app

# SHOT — lance un écran donné (build Debug) et le capture
xcrun simctl launch $DEV com.adxcool.HydroBar -HBScreen today && sleep 4
xcrun simctl io $DEV screenshot build/shot-today.png

# STRINGS — clés sans leurs 8 traductions (aucune sortie attendue)
for f in src/HydroBar/HydroBarShared/Localizable.xcstrings src/HydroBar/HydroBarWidget/Localizable.xcstrings; do
python3 -I - "$f" <<'EOF'
import json, sys
langs = ["de", "es", "fr", "it", "ja", "nl", "pt", "zh-Hans"]
strings = json.load(open(sys.argv[1]))["strings"]
for key, value in sorted(strings.items()):
    if value.get("shouldTranslate") is False or value.get("extractionState") == "stale" or not key.strip():
        continue
    missing = [l for l in langs if l not in value.get("localizations", {})]
    if missing:
        print(sys.argv[1].split("/")[-2], repr(key), missing)
EOF
done
```

- **Commit.** Chaque bloc « Commit » d'une tâche commence par la vérification de branche :

```bash
test "$(git branch --show-current)" = "aedhx/ios-sync-boissons" || { echo "✗ Mauvaise branche"; exit 1; }
```

- **Captures.** Elles restent dans `build/`, qui n'est pas versionné. On les lit avec l'outil Read.
- **Lanceurs Debug existants :** `-HBScreen today|log|stats|settings|onboarding`, `-HBLog form|undo`. Ce plan ajoute `-HBDrinks demo` (Task 5), `-HBSync off` (Task 7) et `-HBSyncState <état>` (Task 9).

## File Structure

| Fichier | Rôle | Tâche |
|---|---|---|
| `src/scripts/add-strings.py` | Ajoute des clés traduites au catalogue, depuis un JSON lu sur l'entrée standard | 1 |
| `HydroBarCore/DrinkKind.swift` | `DrinkTint`, `DrinkPalette`, `DrinkKind`, `DrinkCatalog` | 1 |
| `HydroBarCore/IntakeLog.swift` | v3 : `DayGoal`, pierres tombales, boissons perso, fusions, sommes en part comptée | 2, 3 |
| `HydroBarCore/IntakeLogStore.swift` | `.newerVersion`, copie `intakeLog.v2-backup.json`, refus d'écrire une version supérieure | 2 |
| `HydroBarCore/HydrationStore.swift` | `Change` v3, boisson à l'ajout, lecture seule, `applyRemote`, boissons perso | 3 |
| `HydroBarCore/DataPortability.swift` | CSV `volume_ml`, import v3 (version, coefficient, pierres tombales) | 3 |
| `HydroBarCore/HydrationStats.swift`, `Bottle.swift` | Sommes : part comptée (statistiques), volume (gourde) | 3 |
| `HydroBarCore/QuickPreset.swift` | `QuickPreset`, `QuickPresetStorage` (migration de `presetsMl`) | 4 |
| `HydroBarCore/GoalPlanning.swift` | `PresetSuggestion` typée | 4 |
| `HydroBarCore/AppGroupStore.swift` | `PendingDrink.drinkID`, `SnapshotPreset`, `SnapshotDrink` | 4 |
| `HydroBarWidget/DrinkEntity.swift` | `DrinkEntity` / `DrinkEntityQuery` pour Raccourcis | 4 |
| `HydroBarShared/HydrationManager+Drinks.swift` | Boissons, touches typées, libellés | 4, 5 |
| `HydroBarCore/DrinkBreakdown.swift` | Répartition des boissons (statistiques), journal de démonstration | 5 |
| `HydroBarUI/DrinkViews.swift` | `Color(drinkTint:)`, `DrinkIcon`, `DrinkChipRow` | 5 |
| `HydroBarUI/DrinkEditor.swift` | Création et modification d'une boisson perso | 5 |
| `HydroBarUI/DrinkBreakdownView.swift` | Carte « Boissons » des statistiques | 5 |
| `HydroBariOS/DrinksSettingsForm.swift` | Réglages › Boissons (iPhone) | 5 |
| `HydroBar/DrinksSettingsPage.swift` | Réglages › Boissons (Mac, nouvel onglet) | 5 |
| `HydroBarCore/SyncRecord.swift` | `SyncValue`, `SyncRecordKind`, `SyncRecord`, `SyncRecordRef` | 6 |
| `HydroBarCore/SyncMapper.swift` | Données ↔ `SyncRecord` | 6 |
| `HydroBarCore/SyncMerge.swift` | Application d'un lot distant | 6 |
| `HydroBarCore/SyncedSettings.swift` | Registre des réglages, `SettingsSyncStore` (tampons, KVO) | 6 |
| `HydroBarCore/SyncState.swift` | `SyncState`, `SyncEntitlement`, `SyncBackup` | 6, 8 |
| `HydroBarSync/RecordCodec.swift` | `SyncRecord` ↔ `CKRecord`, champs système | 7 |
| `HydroBarSync/SyncStateStore.swift` | État du moteur, champs système, préférences de synchro | 7 |
| `HydroBarSync/SyncEngineDriving.swift` | Protocole du moteur, `CloudSyncEngine` (CKSyncEngine) | 7 |
| `HydroBarSync/SyncCoordinator.swift` | Cycle de vie, première synchro, comptes, erreurs | 7 |
| `HydroBarSync/AppSync.swift` | Barrière (`HBCloudKitEnabled`, `-HBSync off`), instance partagée | 7 |
| `HydroBarShared/HydrationManager+Sync.swift` | `SyncHost` : effets d'une réception, sauvegarde | 8 |
| `HydroBarUI/SyncStatusText.swift` | Libellé de l'état | 9 |
| `HydroBariOS/SyncSettingsSection.swift`, `HydroBar/SyncSettingsCard.swift` | Section iCloud | 9 |
| Entitlements, `Info.plist`, `src/scripts/*.sh`, `docs/*.md` | Signature, DMG, documentation | 10 |

Les chemins `HydroBarCore/…`, `HydroBarUI/…` etc. sont relatifs à `src/HydroBar/`. Les tests vont dans `src/HydroBar/HydroBarTests/`.

---

### Task 1: Catalogue des boissons (Core)

**Files:**
- Create: `src/HydroBar/HydroBarCore/DrinkKind.swift`
- Create: `src/scripts/add-strings.py`
- Create: `src/HydroBar/HydroBarTests/DrinkCatalogTests.swift`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (8 noms de boissons)

**Interfaces:**
- Consumes: rien.
- Produces:
  - `struct DrinkTint: Hashable { let hex: UInt32; var red, green, blue: Double }`
  - `enum DrinkPalette { static let tints: [DrinkTint]; static let water, waterLight, amber, brown, cream, orange, red, sage, violet, pink: Int; static func tint(at: Int) -> DrinkTint }`
  - `struct DrinkKind: Codable, Identifiable, Hashable { let id: String; var name, symbol: String; var tint: Int; var factor: Double; var archived: Bool; var modifiedAt: Date; var isBuiltIn: Bool }`
  - `enum DrinkCatalog { waterID, builtInIDs, builtIns, water, factorRange, factorStep, maxNameLength, customSymbols; builtIn(_:), displayName(_:), validatedName(_:), snappedFactor(_:), newCustom(name:symbol:tint:factor:now:), resolve(_:custom:), visible(custom:hidden:), selectable(custom:) }`

**Vérification déjà faite à la rédaction (macOS 27, simulateur iOS 27, `name_availability.plist`) :** `carton.fill` (lait) **n'existe ni sur iOS ni sur macOS**. Il est remplacé par `drop.halffull` (2023 : iOS 17, macOS 14). Tous les autres symboles du tableau de la spec existent, au plus tard en 2024 (iOS 18.0, macOS 15.0). La liste des symboles perso ci-dessous a été vérifiée de la même façon.

- [ ] **Step 0: Vérifier la note « Réseau » de la spec (§ 8), avant tout code**

La spec affirme que CloudKit passe par le service système (`cloudd`) et que l'app Mac sandboxée n'a donc pas besoin de `com.apple.security.network.client`. Toute la suite en dépend (le contrôle de `build-appstore.sh` reste tel quel).

1. Chercher une source Apple (documentation, note technique, réponse DTS sur developer.apple.com/forums) qui tranche. Point de départ trouvé à la rédaction : le fil DTS https://developer.apple.com/forums/thread/835400 (le bac à sable autorise la connexion à `com.apple.cloudd` dès que l'app lie CloudKit et porte les entitlements iCloud ; pas besoin de `network.client`), et les fils 717838, 842234, 857789. Aucune page de documentation officielle ne le dit explicitement.
2. **Si une source Apple indique que `network.client` est nécessaire pour CloudKit dans une app sandboxée : s'arrêter, ne pas ajouter l'entitlement, ne rien committer, et le signaler** (le contrôle « pas d'accès réseau sortant » de `build-appstore.sh` et la promesse de confidentialité en dépendent ; c'est une décision d'Antoine).
3. Sinon, continuer. La Task 10 refait la vérification avant de toucher aux entitlements, et la recette TestFlight (Task 10) confirme sur un build App Store signé.

- [ ] **Step 1: Tests qui échouent**

`src/HydroBar/HydroBarTests/DrinkCatalogTests.swift` :

```swift
//
//  DrinkCatalogTests.swift
//  HydroBarTests
//
//  Catalogue des boissons (spec § 3.1 et § 3.2) : boissons intégrées,
//  palette, symboles disponibles sur iOS 18 et macOS 15, règles des
//  boissons perso.
//

import Testing
import Foundation
import AppKit
@testable import HydroBar

@Test func builtInsAreTheEightOfTheSpecWithWaterFirst() {
    #expect(DrinkCatalog.builtIns.map(\.id)
            == ["water", "sparkling", "tea", "coffee", "milk", "juice", "soda", "soup"])
    #expect(DrinkCatalog.water.id == DrinkCatalog.waterID)
    let allBuiltIn = DrinkCatalog.builtIns.allSatisfy { $0.isBuiltIn && !$0.archived }
    #expect(allBuiltIn)
}

@Test func builtInFactorsMatchTheSpec() {
    let factors = Dictionary(uniqueKeysWithValues: DrinkCatalog.builtIns.map { ($0.id, $0.factor) })
    #expect(factors == ["water": 1.0, "sparkling": 1.0, "tea": 0.9, "coffee": 0.8,
                        "milk": 0.9, "juice": 0.8, "soda": 0.6, "soup": 0.9])
}

@Test func thePaletteHasTenTintsAndNeverTheGoalGreen() {
    let hexes = DrinkPalette.tints.map(\.hex)
    #expect(hexes.count == 10)
    #expect(Set(hexes).count == 10)
    #expect(!hexes.contains(0x30d158))   // Brand.goal
    #expect(!hexes.contains(0x66d4cf))   // Brand.goalLight
    #expect(DrinkPalette.tint(at: 99) == DrinkPalette.tints[DrinkPalette.water])
}

/// Chaque symbole existe sur ce Mac, et la table d'Apple le date au plus tard
/// de 2024 (iOS 18.0, macOS 15.0) : les cibles de déploiement l'affichent.
@Test func everySymbolShipsWithIOS18AndMacOS15() throws {
    let url = URL(fileURLWithPath: "/System/Library/CoreServices/CoreGlyphs.bundle/Contents/Resources/name_availability.plist")
    let plist = try #require(NSDictionary(contentsOf: url) as? [String: Any])
    let years = try #require(plist["symbols"] as? [String: Any])
    let symbols = Set(DrinkCatalog.builtIns.map(\.symbol) + DrinkCatalog.customSymbols)
    for symbol in symbols.sorted() {
        #expect(NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil, "\(symbol) absent")
        let year = Double("\(years[symbol] ?? "9999")") ?? 9999
        #expect(year <= 2024, "\(symbol) date de \(year)")
    }
}

@Test func customSymbolsAreTwentyFourDistinctOnes() {
    #expect(DrinkCatalog.customSymbols.count == 24)
    #expect(Set(DrinkCatalog.customSymbols).count == 24)
}

@Test func aNameIsTrimmedAndLimitedToThirtyCharacters() {
    #expect(DrinkCatalog.validatedName("  Kombucha ") == "Kombucha")
    #expect(DrinkCatalog.validatedName("   ") == nil)
    #expect(DrinkCatalog.validatedName(String(repeating: "a", count: 30)) != nil)
    #expect(DrinkCatalog.validatedName(String(repeating: "a", count: 31)) == nil)
}

@Test func factorsSnapToFiveHundredthsWithinTheRange() {
    #expect(DrinkCatalog.snappedFactor(0.83) == 0.85)
    #expect(DrinkCatalog.snappedFactor(0.8) == 0.8)
    #expect(DrinkCatalog.snappedFactor(1.5) == 1.2)
    #expect(DrinkCatalog.snappedFactor(-0.3) == 0)
    #expect(DrinkCatalog.snappedFactor(.nan) == 1)
}

@Test func aNewCustomDrinkSanitizesItsInputs() throws {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let drink = try #require(DrinkCatalog.newCustom(name: " Kéfir ", symbol: "not.a.symbol",
                                                   tint: 42, factor: 0.93, now: now))
    #expect(UUID(uuidString: drink.id) != nil)
    #expect(drink.name == "Kéfir")
    #expect(drink.symbol == DrinkCatalog.customSymbols[0])
    #expect(drink.tint == DrinkPalette.water)
    #expect(drink.factor == 0.95)
    #expect(drink.modifiedAt == now)
    #expect(!drink.isBuiltIn)
    #expect(DrinkCatalog.newCustom(name: "", symbol: "leaf.fill", tint: 0, factor: 1, now: now) == nil)
}

@Test func resolvingKeepsArchivedCustomsAndFallsBackToWater() throws {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    var kombucha = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                      tint: DrinkPalette.amber, factor: 0.9, now: now))
    kombucha.archived = true
    #expect(DrinkCatalog.resolve(nil, custom: [kombucha]).id == "water")
    #expect(DrinkCatalog.resolve("coffee", custom: []).factor == 0.8)
    #expect(DrinkCatalog.resolve(kombucha.id, custom: [kombucha]) == kombucha)
    #expect(DrinkCatalog.resolve("from-a-newer-version", custom: []).id == "water")
}

@Test func visibleDrinksHideWhatIsHiddenButNeverWater() throws {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let kombucha = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                      tint: DrinkPalette.amber, factor: 0.9, now: now))
    var archived = try #require(DrinkCatalog.newCustom(name: "Old", symbol: "leaf.fill",
                                                      tint: DrinkPalette.amber, factor: 0.9, now: now))
    archived.archived = true
    let visible = DrinkCatalog.visible(custom: [kombucha, archived], hidden: ["water", "soda", "tea"])
    #expect(visible.map(\.id) == ["water", "sparkling", "coffee", "milk", "juice", "soup", kombucha.id])
    let selectable = DrinkCatalog.selectable(custom: [kombucha, archived])
    #expect(selectable.count == 9)
}

@Test func builtInNamesAreLocalizedAndCustomNamesKept() throws {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let kombucha = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                      tint: DrinkPalette.amber, factor: 0.9, now: now))
    #expect(DrinkCatalog.displayName(kombucha) == "Kombucha")
    let names = DrinkCatalog.builtIns.map(DrinkCatalog.displayName)
    #expect(names.allSatisfy { !$0.isEmpty })
    #expect(Set(names).count == 8)
}
```

- [ ] **Step 2: Lancer les tests, vérifier l'échec**

Run: TEST_ONE avec `-only-testing:HydroBarTests/DrinkCatalogTests`
Expected: échec de compilation (`cannot find 'DrinkCatalog' in scope`).

- [ ] **Step 3: Implémenter**

`src/HydroBar/HydroBarCore/DrinkKind.swift` :

```swift
//
//  DrinkKind.swift
//  HydroBar
//
//  Types de boissons (spec § 3) : un café de 250 ml compte pour 200 ml. Le
//  coefficient est copié dans la prise au moment de la saisie (IntakeEvent),
//  si bien que modifier une boisson ne réécrit jamais l'historique.
//
//  Pur : pas de SwiftUI. Les vues convertissent les teintes (`Color(drinkTint:)`).
//

import Foundation

/// Teinte d'une boisson, en RGB `0xRRGGBB`.
struct DrinkTint: Hashable {
    let hex: UInt32

    var red: Double { Double((hex >> 16) & 0xff) / 255 }
    var green: Double { Double((hex >> 8) & 0xff) / 255 }
    var blue: Double { Double(hex & 0xff) / 255 }
}

/// Dix teintes nommées. Une boisson stocke un index, jamais une couleur : les
/// index sont donc stables, on n'en retire ni n'en réordonne aucun.
///
/// Le vert est réservé à l'objectif atteint : la sauge est désaturée et
/// aucune teinte n'est `Brand.goal` ni `Brand.goalLight`.
enum DrinkPalette {
    static let water = 0, waterLight = 1, amber = 2, brown = 3, cream = 4
    static let orange = 5, red = 6, sage = 7, violet = 8, pink = 9

    static let tints: [DrinkTint] = [
        DrinkTint(hex: 0x0a84ff),   // eau (Brand.water)
        DrinkTint(hex: 0x64d2ff),   // eau claire (Brand.waterLight)
        DrinkTint(hex: 0xd9a441),   // ambre
        DrinkTint(hex: 0xa9744f),   // brun
        DrinkTint(hex: 0xefe3c8),   // crème
        DrinkTint(hex: 0xff9f0a),   // orange
        DrinkTint(hex: 0xff453a),   // rouge
        DrinkTint(hex: 0x8fa98a),   // vert sauge, désaturé
        DrinkTint(hex: 0xbf5af2),   // violet
        DrinkTint(hex: 0xff6fa8),   // rose
    ]

    /// Un index inconnu (donnée d'une version plus récente) prend la teinte de l'eau.
    static func tint(at index: Int) -> DrinkTint {
        tints.indices.contains(index) ? tints[index] : tints[water]
    }
}

/// Une boisson. Les 8 boissons intégrées ont un identifiant stable et jamais
/// traduit ; une boisson perso a un UUID.
struct DrinkKind: Codable, Identifiable, Hashable {
    let id: String
    /// Nom saisi (boisson perso) ; pour une boisson intégrée, le nom anglais,
    /// qui n'est jamais affiché tel quel (`DrinkCatalog.displayName`).
    var name: String
    var symbol: String
    /// Index dans `DrinkPalette`.
    var tint: Int
    /// Part comptée : de 0 à 1,2, par pas de 0,05.
    var factor: Double
    /// « Supprimer » archive : la boisson quitte les sélecteurs, les prises
    /// passées gardent son nom et son icône.
    var archived: Bool
    var modifiedAt: Date

    var isBuiltIn: Bool { DrinkCatalog.builtInIDs.contains(id) }
}

enum DrinkCatalog {
    static let waterID = "water"
    static let factorRange: ClosedRange<Double> = 0...1.2
    static let factorStep = 0.05
    static let maxNameLength = 30
    /// Les boissons intégrées ne changent pas et ne se synchronisent pas.
    private static let builtInDate = Date(timeIntervalSince1970: 0)

    static let builtIns: [DrinkKind] = [
        builtIn("water", "Water", "drop.fill", DrinkPalette.water, 1.0),
        builtIn("sparkling", "Sparkling Water", "bubbles.and.sparkles.fill", DrinkPalette.waterLight, 1.0),
        builtIn("tea", "Tea / Herbal Tea", "cup.and.saucer.fill", DrinkPalette.amber, 0.9),
        builtIn("coffee", "Coffee", "mug.fill", DrinkPalette.brown, 0.8),
        // `carton.fill` (spec) n'existe sur aucune des deux plateformes.
        builtIn("milk", "Milk", "drop.halffull", DrinkPalette.cream, 0.9),
        builtIn("juice", "Juice", "waterbottle.fill", DrinkPalette.orange, 0.8),
        builtIn("soda", "Soda", "takeoutbag.and.cup.and.straw.fill", DrinkPalette.red, 0.6),
        builtIn("soup", "Soup / Broth", "fork.knife", DrinkPalette.sage, 0.9),
    ]

    static let builtInIDs: Set<String> = Set(builtIns.map(\.id))

    static var water: DrinkKind { builtIns[0] }

    /// Symboles proposés pour une boisson perso, tous vérifiés sur iOS 18 et
    /// macOS 15 (test `everySymbolShipsWithIOS18AndMacOS15`).
    static let customSymbols: [String] = [
        "drop.fill", "drop.halffull", "bubbles.and.sparkles.fill", "cup.and.saucer.fill",
        "mug.fill", "cup.and.heat.waves.fill", "waterbottle.fill", "takeoutbag.and.cup.and.straw.fill",
        "fork.knife", "leaf.fill", "carrot.fill", "birthday.cake.fill",
        "popcorn.fill", "flame.fill", "snowflake", "bolt.fill",
        "heart.fill", "star.fill", "sun.max.fill", "moon.fill",
        "sparkles", "dumbbell.fill", "figure.run", "pills.fill",
    ]

    private static func builtIn(_ id: String, _ name: String, _ symbol: String,
                                _ tint: Int, _ factor: Double) -> DrinkKind {
        DrinkKind(id: id, name: name, symbol: symbol, tint: tint, factor: factor,
                  archived: false, modifiedAt: builtInDate)
    }

    static func builtIn(_ id: String) -> DrinkKind? {
        builtIns.first { $0.id == id }
    }

    /// Nom affiché : traduit pour une boisson intégrée, saisi pour une perso.
    static func displayName(_ drink: DrinkKind) -> String {
        switch drink.id {
        case "water": return String(localized: "Water", comment: "Drink type")
        case "sparkling": return String(localized: "Sparkling Water", comment: "Drink type")
        case "tea": return String(localized: "Tea / Herbal Tea", comment: "Drink type")
        case "coffee": return String(localized: "Coffee", comment: "Drink type")
        case "milk": return String(localized: "Milk", comment: "Drink type")
        case "juice": return String(localized: "Juice", comment: "Drink type")
        case "soda": return String(localized: "Soda", comment: "Drink type")
        case "soup": return String(localized: "Soup / Broth", comment: "Drink type")
        default: return drink.name
        }
    }

    // MARK: Boissons perso

    /// Nom sans espaces autour, de 1 à 30 caractères ; `nil` sinon.
    static func validatedName(_ raw: String) -> String? {
        let name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= maxNameLength else { return nil }
        return name
    }

    /// Ramené dans 0…1,2 au pas de 0,05. Une valeur non finie vaut 1.
    static func snappedFactor(_ value: Double) -> Double {
        guard value.isFinite else { return 1 }
        let snapped = (value * 20).rounded() / 20
        return min(max(snapped, factorRange.lowerBound), factorRange.upperBound)
    }

    /// Nouvelle boisson perso ; `nil` si le nom n'est pas valide. Un symbole
    /// hors liste ou une teinte inconnue prennent la première valeur.
    static func newCustom(name: String, symbol: String, tint: Int, factor: Double, now: Date) -> DrinkKind? {
        guard let name = validatedName(name) else { return nil }
        return DrinkKind(id: UUID().uuidString,
                         name: name,
                         symbol: customSymbols.contains(symbol) ? symbol : customSymbols[0],
                         tint: DrinkPalette.tints.indices.contains(tint) ? tint : DrinkPalette.water,
                         factor: snappedFactor(factor),
                         archived: false,
                         modifiedAt: now)
    }

    // MARK: Recherche

    /// La boisson d'une prise : `nil` est l'eau ; une perso archivée reste
    /// trouvée (l'historique garde son nom) ; un identifiant inconnu,
    /// venu d'une version plus récente, s'affiche comme de l'eau.
    static func resolve(_ drinkID: String?, custom: [DrinkKind]) -> DrinkKind {
        guard let drinkID else { return water }
        return builtIn(drinkID) ?? custom.first { $0.id == drinkID } ?? water
    }

    /// Les pastilles du formulaire : intégrées non masquées (l'eau ne se masque
    /// pas), puis les perso non archivées.
    static func visible(custom: [DrinkKind], hidden: Set<String>) -> [DrinkKind] {
        builtIns.filter { $0.id == waterID || !hidden.contains($0.id) }
            + custom.filter { !$0.archived }
    }

    /// La liste complète (« Toutes… ») : masquées comprises, archivées exclues.
    static func selectable(custom: [DrinkKind]) -> [DrinkKind] {
        builtIns + custom.filter { !$0.archived }
    }
}
```

`src/scripts/add-strings.py` (réutilisé par les tâches suivantes) :

```python
#!/usr/bin/env python3
"""Ajoute des clés traduites à un String Catalog.

Usage : python3 -I src/scripts/add-strings.py <catalogue.xcstrings> < entrees.json

Entrée : une liste d'objets
  {"key": "...", "comment": "...", "de": "...", "es": "...", "fr": "...",
   "it": "...", "ja": "...", "nl": "...", "pt": "...", "zh-Hans": "..."}
Une clé déjà présente garde ses traductions existantes et reçoit celles qui
manquent. Le fichier est réécrit au format d'Xcode.
"""
import json
import sys

LANGS = ["de", "es", "fr", "it", "ja", "nl", "pt", "zh-Hans"]

path = sys.argv[1]
entries = json.load(sys.stdin)
with open(path, encoding="utf-8") as f:
    catalog = json.load(f)

for entry in entries:
    missing = [lang for lang in LANGS if not entry.get(lang)]
    if missing:
        sys.exit(f"✗ {entry['key']!r} : traductions manquantes {missing}")
    item = catalog["strings"].setdefault(entry["key"], {})
    item.setdefault("comment", entry["comment"])
    item.setdefault("extractionState", "manual")
    localizations = item.setdefault("localizations", {})
    for lang in LANGS:
        localizations.setdefault(lang, {"stringUnit": {"state": "translated", "value": entry[lang]}})

with open(path, "w", encoding="utf-8") as f:
    # Comme Xcode : pas de saut de ligne final.
    json.dump(catalog, f, ensure_ascii=False, indent=2, separators=(",", " : "))
print(f"✓ {len(entries)} clé(s) dans {path}")
```

Vérifier d'abord que l'écriture ne change rien d'autre :

```bash
cp src/HydroBar/HydroBarShared/Localizable.xcstrings build/catalog-before.xcstrings
echo '[]' | python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings
diff build/catalog-before.xcstrings src/HydroBar/HydroBarShared/Localizable.xcstrings && echo "identique"
```

Expected : `identique`. Sinon, adapter le formatage du script jusqu'à obtenir un `diff` vide (ne jamais committer un catalogue reformaté).

Puis ajouter les noms des boissons :

```bash
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings <<'EOF'
[
 {"key": "Water", "comment": "Drink type", "de": "Wasser", "es": "Agua", "fr": "Eau", "it": "Acqua", "ja": "水", "nl": "Water", "pt": "Água", "zh-Hans": "水"},
 {"key": "Sparkling Water", "comment": "Drink type", "de": "Sprudelwasser", "es": "Agua con gas", "fr": "Eau gazeuse", "it": "Acqua frizzante", "ja": "炭酸水", "nl": "Bruisend water", "pt": "Água com gás", "zh-Hans": "气泡水"},
 {"key": "Tea / Herbal Tea", "comment": "Drink type", "de": "Tee / Kräutertee", "es": "Té / infusión", "fr": "Thé / tisane", "it": "Tè / tisana", "ja": "お茶・ハーブティー", "nl": "Thee / kruidenthee", "pt": "Chá / infusão", "zh-Hans": "茶 / 花草茶"},
 {"key": "Coffee", "comment": "Drink type", "de": "Kaffee", "es": "Café", "fr": "Café", "it": "Caffè", "ja": "コーヒー", "nl": "Koffie", "pt": "Café", "zh-Hans": "咖啡"},
 {"key": "Milk", "comment": "Drink type", "de": "Milch", "es": "Leche", "fr": "Lait", "it": "Latte", "ja": "牛乳", "nl": "Melk", "pt": "Leite", "zh-Hans": "牛奶"},
 {"key": "Juice", "comment": "Drink type", "de": "Saft", "es": "Zumo", "fr": "Jus", "it": "Succo", "ja": "ジュース", "nl": "Sap", "pt": "Suco", "zh-Hans": "果汁"},
 {"key": "Soda", "comment": "Drink type", "de": "Limonade", "es": "Refresco", "fr": "Soda", "it": "Bibita gassata", "ja": "炭酸飲料", "nl": "Frisdrank", "pt": "Refrigerante", "zh-Hans": "汽水"},
 {"key": "Soup / Broth", "comment": "Drink type", "de": "Suppe / Brühe", "es": "Sopa / caldo", "fr": "Soupe / bouillon", "it": "Zuppa / brodo", "ja": "スープ", "nl": "Soep / bouillon", "pt": "Sopa / caldo", "zh-Hans": "汤 / 高汤"}
]
EOF
```

- [ ] **Step 4: Vérifier sur le simulateur iOS que les symboles existent**

Le test Mac couvre macOS ; ce contrôle couvre iOS. Les fichiers vont dans le dossier scratchpad de la session (`$SCRATCH` ci-dessous), jamais dans le dépôt.

```bash
SCRATCH=<dossier scratchpad de la session>/sym; mkdir -p "$SCRATCH"
python3 -I - > "$SCRATCH/list.txt" <<'EOF'
import re
src = "\n".join(l for l in open("src/HydroBar/HydroBarCore/DrinkKind.swift") if not l.strip().startswith("//"))
print("\n".join(sorted(set(re.findall(r'"([a-z0-9]+(?:\.[a-z0-9]+)+)"', src)))))
EOF
cat > "$SCRATCH/ios.swift" <<'EOF'
import UIKit
let names = try! String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8).split(separator: "\n")
for name in names where UIImage(systemName: String(name)) == nil { print("MISSING", name) }
print("checked", names.count)
EOF
xcrun --sdk iphonesimulator swiftc -target arm64-apple-ios18.0-simulator "$SCRATCH/ios.swift" -o "$SCRATCH/iossym"
DEV=51015D1B-BDC8-4FD9-9B92-CD63B9A5E9E0
xcrun simctl boot $DEV 2>/dev/null; xcrun simctl bootstatus $DEV -b >/dev/null
xcrun simctl spawn $DEV "$SCRATCH/iossym" "$SCRATCH/list.txt"
```

Expected : aucune ligne `MISSING`, puis `checked 24` (les 8 symboles intégrés font partie des 24 symboles perso ; les commentaires sont ignorés). Si un symbole manque, le remplacer par un symbole proche qui passe ce contrôle et le test Mac, puis relancer.

- [ ] **Step 5: Lancer les tests**

Run: TEST_ONE `DrinkCatalogTests`, puis TEST, COUNT, GUARDS, STRINGS.
Expected: `TEST SUCCEEDED`, COUNT `"passedTests" : 271`, `"failedTests" : 0` ; GUARDS sans erreur ; STRINGS sans sortie.

- [ ] **Step 6: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sync-boissons" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/DrinkKind.swift src/HydroBar/HydroBarTests/DrinkCatalogTests.swift \
  src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "Boissons : catalogue intégré, palette et règles des boissons perso

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Journal v3 (IntakeLog, IntakeLogStore)

**Files:**
- Modify (réécrit en entier) : `src/HydroBar/HydroBarCore/IntakeLog.swift`
- Modify: `src/HydroBar/HydroBarCore/IntakeLogStore.swift`
- Modify: `src/HydroBar/HydroBarCore/HydrationStore.swift` (3 appels : dates de suppression et de restauration)
- Modify: `src/HydroBar/HydroBarShared/HydrationManager.swift` (`loadLog()` : nouveau cas `.newerVersion`)
- Modify: `src/HydroBar/HydroBarTests/IntakeLogTests.swift` (signatures `remove`, `removeEvents`, `restore`)
- Create: `src/HydroBar/HydroBarTests/IntakeLogV3Tests.swift`

**Interfaces:**
- Consumes: `DrinkKind`, `DrinkCatalog` (Task 1).
- Produces:
  - `IntakeEvent` : `+ drinkID: String?`, `+ factor: Double?`, `+ restoredAt: Date?`, `var hydratedMl: Double`, `func withRestoredAt(_:) -> IntakeEvent`, `init(id:date:amountMl:isAggregate:bottle:drinkID:factor:restoredAt:)` (les nouveaux paramètres ont `nil` par défaut).
  - `struct DayGoal: Codable, Equatable { var ml: Double; var setAt: Date; static let unknownDate: Date }`
  - `IntakeLog.currentVersion == 3`, `version`, `events`, `dailyGoals: [String: DayGoal]`, `deletedIDs: [String: Date]`, `customDrinks: [DrinkKind]`, `isFromNewerVersion`, `static func placeholder(forNewerVersion:) -> IntakeLog`
  - `IntakeLog.remove(id:at:)`, `removeEvents(on:calendar:at:)`, `restore(_:at:) -> [IntakeEvent]`, `setGoal(_:on:calendar:setAt:)`, `dayGoal(forKey:)`, `upsertCustomDrink(_:)`
  - `IntakeLog.mergeIntake(id:incoming:deletedAt:) -> IntakeMergeResult`, `mergeGoal(_:forKey:) -> MergeOutcome`, `mergeCustomDrink(_:) -> MergeOutcome`, `merge(_:) -> Int`
  - `enum MergeOutcome { tookIncoming, keptLocal, identical }`, `struct IntakeMergeResult { changed, added, remoteIsStale }`
  - `extension Sequence where Element == IntakeEvent { var totalVolumeMl: Double; var totalHydratedMl: Double }`
  - `extension Date { var wholeSeconds: Date }`
  - `IntakeLogStore.LoadResult.newerVersion(IntakeLog)`, `IntakeLogStore.WriteError.newerVersion`, `static let previousVersionBackupFileName = "intakeLog.v2-backup.json"`, `static func storedVersion(of: Data) -> Int?`

**Règles fixées ici (voir aussi « Décisions » en fin de plan) :**
- **Date inconnue = l'époque Unix.** Un objectif v2 lu en simple nombre prend `setAt = 1970-01-01T00:00:00Z` (`DayGoal.unknownDate`), pas `Date.distantPast` : l'ISO 8601 du fichier le relit à l'identique.
- **Secondes entières.** Les tampons créés par l'app (`setAt`, `deletedAt`, `restoredAt`, `modifiedAt`) sont arrondis à la seconde (`Date.wholeSeconds`). Le fichier les écrit sans fraction : en mémoire, sur disque et dans iCloud, la même valeur se compare donc égale.
- **Suppression, puis annulation.** La pierre tombale gagne, sauf contre une restauration plus récente (`restoredAt > deletedAt`). L'annulation pose `restoredAt` au moins une seconde après la suppression : ainsi, un autre appareil qui a déjà reçu la suppression accepte la restauration. Sans ce champ, une annulation serait écrasée par la pierre tombale reçue d'iCloud.
- **Égalités.** Deux objectifs de même `setAt` : le plus grand `ml` gagne. Deux boissons perso de même `modifiedAt` : la clé de tri `archived|name|symbol|tint|factor` la plus grande gagne. Les deux appareils tranchent donc pareil.

- [ ] **Step 1: Tests qui échouent**

`src/HydroBar/HydroBarTests/IntakeLogV3Tests.swift` :

```swift
//
//  IntakeLogV3Tests.swift
//  HydroBarTests
//
//  Journal v3 (spec § 4) : lecture du v2, écriture en v3, coefficient dans la
//  prise, pierres tombales, fusions au plus récent, fichier d'une version plus
//  récente jamais réécrit.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func at(day: Int = 15, _ hour: Int, _ minute: Int = 0) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour, minute: minute))!
}

private func temporaryStore() -> IntakeLogStore {
    IntakeLogStore(directory: FileManager.default.temporaryDirectory
        .appendingPathComponent("IntakeLogV3Tests-\(UUID().uuidString)", isDirectory: true))
}

private func write(_ json: String, to store: IntakeLogStore) throws {
    try FileManager.default.createDirectory(at: store.directory, withIntermediateDirectories: true)
    try Data(json.utf8).write(to: store.fileURL)
}

private let versionTwoJSON = #"""
{"dailyGoals":{"2026-09-15":2200},"events":[{"amountMl":250,"date":"2026-09-15T09:00:00Z","id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","isAggregate":false}],"version":2}
"""#

// MARK: - Format

@Test func readsAVersionTwoLogWithBareGoals() throws {
    let log = try IntakeLogStore.decoder.decode(IntakeLog.self, from: Data(versionTwoJSON.utf8))
    #expect(log.version == 2)
    #expect(log.events.count == 1)
    #expect(log.goal(on: at(12), calendar: utc) == 2200)
    #expect(log.dayGoal(forKey: "2026-09-15")?.setAt == DayGoal.unknownDate)
    #expect(log.deletedIDs.isEmpty)
    #expect(log.customDrinks.isEmpty)
    #expect(!log.isFromNewerVersion)
}

@Test func alwaysWritesVersionThree() throws {
    let log = try IntakeLogStore.decoder.decode(IntakeLog.self, from: Data(versionTwoJSON.utf8))
    let data = try IntakeLogStore.encoder.encode(log)
    let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    #expect(object["version"] as? Int == 3)
    let goals = try #require(object["dailyGoals"] as? [String: [String: Any]])
    #expect(goals["2026-09-15"]?["ml"] as? Double == 2200)
    #expect(goals["2026-09-15"]?["setAt"] as? String == "1970-01-01T00:00:00Z")
}

@Test func anEventCarriesItsDrinkAndFrozenFactor() throws {
    let coffee = IntakeEvent(date: at(9), amountMl: 250, drinkID: "coffee", factor: 0.8)
    #expect(coffee.hydratedMl == 200)
    #expect(IntakeEvent(date: at(9), amountMl: 250).hydratedMl == 250)
    let decoded = try IntakeLogStore.decoder.decode(IntakeEvent.self,
                                                    from: IntakeLogStore.encoder.encode(coffee))
    #expect(decoded == coffee)
    #expect([coffee, IntakeEvent(date: at(10), amountMl: 300)].totalHydratedMl == 500)
    #expect([coffee, IntakeEvent(date: at(10), amountMl: 300)].totalVolumeMl == 550)
}

@Test func waterEventsWriteNoDrinkFields() throws {
    let water = IntakeEvent(date: at(9), amountMl: 250)
    let json = try #require(String(data: IntakeLogStore.encoder.encode(water), encoding: .utf8))
    #expect(!json.contains("drinkID"))
    #expect(!json.contains("factor"))
    #expect(!json.contains("restoredAt"))
}

// MARK: - Pierres tombales

@Test func removingAnEventLeavesATombstone() throws {
    let glass = IntakeEvent(date: at(9), amountMl: 250)
    var log = IntakeLog(events: [glass])
    #expect(log.remove(id: glass.id, at: at(10)) == glass)
    #expect(log.events.isEmpty)
    #expect(log.deletedIDs[glass.id.uuidString] == at(10))
}

@Test func restoringClearsTheTombstoneAndStampsTheRestore() throws {
    let glass = IntakeEvent(date: at(9), amountMl: 250)
    var log = IntakeLog(events: [glass])
    log.remove(id: glass.id, at: at(10))
    // Annulé dans la même seconde : la restauration passe une seconde après.
    let back = log.restore([glass], at: at(10))
    #expect(back.map(\.id) == [glass.id])
    #expect(log.deletedIDs.isEmpty)
    #expect(log.events.first?.restoredAt == at(10).addingTimeInterval(1))
}

@Test func anImportedEventDeletedHereStaysDeleted() {
    let glass = IntakeEvent(date: at(9), amountMl: 250)
    var log = IntakeLog(events: [glass])
    log.remove(id: glass.id, at: at(10))
    let oldBackup = IntakeLog(events: [glass])
    #expect(log.merge(oldBackup) == 0)
    #expect(log.events.isEmpty)
}

@Test func aDeviceBackFromOfflineResurrectsNothing() {
    // Le Mac a supprimé la prise ; l'iPhone, resté hors ligne, l'a encore.
    let glass = IntakeEvent(date: at(9), amountMl: 250)
    var phone = IntakeLog(events: [glass])
    var mac = IntakeLog(events: [glass])
    mac.remove(id: glass.id, at: at(11))

    let toMac = mac.mergeIntake(id: glass.id, incoming: glass, deletedAt: nil)
    #expect(!toMac.changed)
    #expect(toMac.remoteIsStale)
    #expect(mac.events.isEmpty)

    let toPhone = phone.mergeIntake(id: glass.id, incoming: nil, deletedAt: at(11))
    #expect(toPhone.changed)
    #expect(!toPhone.remoteIsStale)
    #expect(phone.events.isEmpty)
    #expect(phone.deletedIDs[glass.id.uuidString] == at(11))
}

@Test func aLaterRestoreBeatsAnOlderDeletion() throws {
    let glass = IntakeEvent(date: at(9), amountMl: 250)
    var other = IntakeLog()
    other.mergeIntake(id: glass.id, incoming: nil, deletedAt: at(10))
    let restored = glass.withRestoredAt(at(10, 1))
    let result = other.mergeIntake(id: glass.id, incoming: restored, deletedAt: nil)
    #expect(result.changed)
    #expect(result.added == restored)
    #expect(other.deletedIDs.isEmpty)
    #expect(other.events == [restored])
}

// MARK: - Objectifs et boissons

@Test func goalsMergeToTheMostRecent() {
    var log = IntakeLog()
    log.setGoal(2500, on: at(8), calendar: utc, setAt: at(8))
    #expect(log.mergeGoal(DayGoal(ml: 1800, setAt: at(7)), forKey: "2026-09-15") == .keptLocal)
    #expect(log.goal(on: at(12), calendar: utc) == 2500)
    #expect(log.mergeGoal(DayGoal(ml: 3000, setAt: at(9)), forKey: "2026-09-15") == .tookIncoming)
    #expect(log.goal(on: at(12), calendar: utc) == 3000)
    #expect(log.mergeGoal(DayGoal(ml: 3000, setAt: at(9)), forKey: "2026-09-15") == .identical)
}

@Test func goalTiesResolveTheSameWayOnBothDevices() {
    var a = IntakeLog(), b = IntakeLog()
    a.setGoal(2000, on: at(8), calendar: utc)
    b.setGoal(2400, on: at(8), calendar: utc)
    let fromB = b.dayGoal(forKey: "2026-09-15")!, fromA = a.dayGoal(forKey: "2026-09-15")!
    a.mergeGoal(fromB, forKey: "2026-09-15")
    b.mergeGoal(fromA, forKey: "2026-09-15")
    #expect(a.goal(on: at(8), calendar: utc) == 2400)
    #expect(b.goal(on: at(8), calendar: utc) == 2400)
}

@Test func customDrinksMergeToTheMostRecent() throws {
    let kombucha = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                      tint: DrinkPalette.amber, factor: 0.9, now: at(8)))
    var log = IntakeLog()
    #expect(log.mergeCustomDrink(kombucha) == .tookIncoming)
    var renamed = kombucha
    renamed.name = "Kombucha maison"
    renamed.modifiedAt = at(9)
    #expect(log.mergeCustomDrink(renamed) == .tookIncoming)
    #expect(log.mergeCustomDrink(kombucha) == .keptLocal)
    #expect(log.customDrinks == [renamed])
}

// MARK: - Fichier

@Test func aNewerFileIsNeverRewrittenNorSetAside() throws {
    let store = temporaryStore()
    // Un format futur que cette version ne sait pas lire.
    try write(#"{"version":4,"events":[],"dailyGoals":{"2026-09-15":{"ml":"?"}}}"#, to: store)
    guard case .newerVersion(let log) = store.load() else {
        Issue.record("Un fichier v4 doit être signalé comme plus récent")
        return
    }
    #expect(log.isFromNewerVersion)
    #expect(throws: IntakeLogStore.WriteError.newerVersion) { try store.save(log) }
    #expect(FileManager.default.fileExists(atPath: store.fileURL.path))
}

@Test func keepsTheVersionTwoFileOnceBeforeTheFirstV3Write() throws {
    let store = temporaryStore()
    try write(versionTwoJSON, to: store)
    guard case .loaded(let log) = store.load() else {
        Issue.record("Le v2 doit se lire")
        return
    }
    let backup = store.directory.appendingPathComponent(IntakeLogStore.previousVersionBackupFileName)
    #expect(try String(contentsOf: backup, encoding: .utf8) == versionTwoJSON)

    try store.save(log)
    // Relu en v3 : la copie du v2 ne bouge plus.
    _ = store.load()
    #expect(try String(contentsOf: backup, encoding: .utf8) == versionTwoJSON)
}
```

Adapter `src/HydroBar/HydroBarTests/IntakeLogTests.swift` (seules les signatures changent ; les attentes restent) :
- ligne 70 : `let removedEvent = log.remove(id: lunch.id, at: at(day: 15, 13))`
- ligne 74 : `log.restore([removed], at: at(day: 15, 14))`
- ligne 80 : `let removed = log.removeEvents(on: at(day: 15, 0), calendar: utc, at: at(day: 15, 12))`
- ligne 89 : `log.restore([glass], at: at(day: 15, 10))`

- [ ] **Step 2: Lancer les tests, vérifier l'échec**

Run: TEST_ONE `IntakeLogV3Tests`
Expected: échec de compilation (`DayGoal`, `mergeIntake`, `.newerVersion` inconnus).

- [ ] **Step 3: Implémenter `IntakeLog.swift`**

Remplacer tout le fichier `src/HydroBar/HydroBarCore/IntakeLog.swift` par :

```swift
//
//  IntakeLog.swift
//  HydroBar
//
//  Journal des prises : un événement par verre, au lieu d'un total par jour
//  (roadmap F5). Le total d'une journée devient une agrégation, pas une donnée
//  stockée — ce qui supprime toute la classe de bugs où un total en cache était
//  réécrit sur la mauvaise journée (cf. AUDIT § R3-1, R3-5).
//
//  Version 3 (synchro et boissons, spec § 4) : chaque prise porte sa boisson et
//  son coefficient, les objectifs du jour sont datés, les suppressions laissent
//  une pierre tombale, et les boissons perso vivent dans le journal.
//
//  Ce fichier est pur : aucune lecture de Date(), de UserDefaults ni du disque.
//  La persistance est dans `IntakeLogStore`.
//

import Foundation

// MARK: - Événement

struct IntakeEvent: Codable, Identifiable, Hashable {
    let id: UUID
    let date: Date
    /// Volume bu. Les bornes de saisie (`HydrationLimits`) portent sur lui.
    let amountMl: Double
    /// Journée reprise de l'ancien format, qui ne stockait qu'un total : ce n'est
    /// pas une prise réelle, et elle est datée à midi plutôt que d'inventer une
    /// répartition dans la journée.
    let isAggregate: Bool
    /// Numéro de la gourde du jour (mode gourde), `nil` pour une prise ordinaire.
    let bottle: Int?
    /// Boisson, `nil` pour l'eau.
    let drinkID: String?
    /// Coefficient copié au moment de la saisie, `nil` pour 1. Modifier une
    /// boisson ne réécrit donc jamais l'historique.
    let factor: Double?
    /// Date de la dernière annulation d'une suppression : elle bat une pierre
    /// tombale plus ancienne reçue d'un autre appareil.
    let restoredAt: Date?

    init(id: UUID = UUID(), date: Date, amountMl: Double, isAggregate: Bool = false, bottle: Int? = nil,
         drinkID: String? = nil, factor: Double? = nil, restoredAt: Date? = nil) {
        self.id = id
        self.date = date
        self.amountMl = amountMl
        self.isAggregate = isAggregate
        self.bottle = bottle
        self.drinkID = drinkID
        self.factor = factor
        self.restoredAt = restoredAt
    }

    /// Part comptée : c'est elle qu'additionnent l'objectif, l'anneau, l'allure,
    /// les rappels, la série et les statistiques. Jamais `amountMl`.
    var hydratedMl: Double { amountMl * (factor ?? 1) }

    func withRestoredAt(_ date: Date?) -> IntakeEvent {
        IntakeEvent(id: id, date: self.date, amountMl: amountMl, isAggregate: isAggregate, bottle: bottle,
                    drinkID: drinkID, factor: factor, restoredAt: date)
    }

    private enum CodingKeys: String, CodingKey {
        case id, date, amountMl, isAggregate, bottle, drinkID, factor, restoredAt
    }

    // `isAggregate` est facultatif à la lecture : un fichier importé écrit à la
    // main, ou par un futur outil, n'a pas à le préciser. Les champs de la v3
    // sont absents des fichiers v2.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        date = try container.decode(Date.self, forKey: .date)
        amountMl = try container.decode(Double.self, forKey: .amountMl)
        isAggregate = try container.decodeIfPresent(Bool.self, forKey: .isAggregate) ?? false
        bottle = try container.decodeIfPresent(Int.self, forKey: .bottle)
        drinkID = try container.decodeIfPresent(String.self, forKey: .drinkID)
        factor = try container.decodeIfPresent(Double.self, forKey: .factor)
        restoredAt = try container.decodeIfPresent(Date.self, forKey: .restoredAt)
    }
}

extension Sequence where Element == IntakeEvent {
    /// Somme des parts comptées. Le seul endroit, avec `totalVolumeMl`, où
    /// l'on additionne des prises (test `noCodeSumsTheVolumeOutsideIntakeLog`).
    var totalHydratedMl: Double { reduce(0) { $0 + $1.hydratedMl } }
    /// Somme des volumes bus (niveau de la gourde, colonne `volume_ml` du CSV).
    var totalVolumeMl: Double { reduce(0) { $0 + $1.amountMl } }
}

extension Date {
    /// Arrondie à la seconde : le fichier (ISO 8601) n'en garde pas plus, et
    /// un tampon doit se comparer égal avant et après une relecture.
    var wholeSeconds: Date { Date(timeIntervalSinceReferenceDate: timeIntervalSinceReferenceDate.rounded(.down)) }
}

// MARK: - Objectif du jour

struct DayGoal: Codable, Equatable {
    var ml: Double
    /// Date du réglage : entre deux appareils, le plus récent gagne.
    var setAt: Date

    /// Date d'un objectif v2, qui n'en avait pas : plus ancienne que tout réglage réel.
    static let unknownDate = Date(timeIntervalSince1970: 0)

    init(ml: Double, setAt: Date) {
        self.ml = ml
        self.setAt = setAt
    }

    private enum CodingKeys: String, CodingKey { case ml, setAt }

    /// Accepte le v2 (`2200`) comme le v3 (`{ "ml": 2200, "setAt": … }`).
    init(from decoder: Decoder) throws {
        if let single = try? decoder.singleValueContainer(), let ml = try? single.decode(Double.self) {
            self.init(ml: ml, setAt: Self.unknownDate)
            return
        }
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(ml: try container.decode(Double.self, forKey: .ml),
                  setAt: try container.decodeIfPresent(Date.self, forKey: .setAt) ?? Self.unknownDate)
    }

    /// `true` si `self` doit remplacer `other` : le plus récent, et à égalité
    /// de date le plus grand, pour que deux appareils tranchent pareil.
    func wins(over other: DayGoal) -> Bool {
        setAt != other.setAt ? setAt > other.setAt : ml > other.ml
    }
}

// MARK: - Résultats de fusion

enum MergeOutcome: Equatable {
    /// La valeur reçue remplace la valeur locale.
    case tookIncoming
    /// La valeur locale est plus récente : l'autre côté est en retard.
    case keptLocal
    case identical
}

struct IntakeMergeResult: Equatable {
    /// Le journal local a changé.
    var changed = false
    /// Prise qui apparaît ici (nouvelle, ou restaurée ailleurs).
    var added: IntakeEvent?
    /// L'autre côté a un état plus ancien que le nôtre : à lui renvoyer.
    var remoteIsStale = false
}

// MARK: - Journal

struct IntakeLog: Codable, Equatable {
    static let currentVersion = 3

    /// Version lue sur le disque. L'écriture se fait toujours en
    /// `currentVersion`, sauf pour un journal plus récent, qui n'est jamais écrit.
    private(set) var version: Int = IntakeLog.currentVersion
    /// Triés par date croissante.
    private(set) var events: [IntakeEvent] = []
    /// Objectif de chaque journée, par clé `yyyy-MM-dd` dans le calendrier local.
    /// Une journée se juge contre l'objectif qu'elle avait, pas contre l'actuel.
    private(set) var dailyGoals: [String: DayGoal] = [:]
    /// Pierres tombales : UUID d'une prise supprimée → date de suppression.
    /// Gardées sans limite (quelques Ko par an).
    private(set) var deletedIDs: [String: Date] = [:]
    /// Boissons perso, archivées comprises.
    private(set) var customDrinks: [DrinkKind] = []

    init(events: [IntakeEvent] = [], dailyGoals: [String: DayGoal] = [:],
         deletedIDs: [String: Date] = [:], customDrinks: [DrinkKind] = []) {
        self.events = events.sorted { $0.date < $1.date }
        self.dailyGoals = dailyGoals
        self.deletedIDs = deletedIDs
        self.customDrinks = customDrinks
    }

    /// Écrit par une version plus récente de HydroBar : lecture seule.
    var isFromNewerVersion: Bool { version > Self.currentVersion }

    /// Journal vide qui porte la version d'un fichier illisible par cette
    /// version : l'app reste en lecture seule et n'écrit rien.
    static func placeholder(forNewerVersion version: Int) -> IntakeLog {
        var log = IntakeLog()
        log.version = version
        return log
    }

    private enum CodingKeys: String, CodingKey {
        case version, events, dailyGoals, deletedIDs, customDrinks
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decodeIfPresent(Int.self, forKey: .version) ?? 2
        events = try container.decode([IntakeEvent].self, forKey: .events).sorted { $0.date < $1.date }
        dailyGoals = try container.decodeIfPresent([String: DayGoal].self, forKey: .dailyGoals) ?? [:]
        deletedIDs = try container.decodeIfPresent([String: Date].self, forKey: .deletedIDs) ?? [:]
        customDrinks = try container.decodeIfPresent([DrinkKind].self, forKey: .customDrinks) ?? []
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(max(version, Self.currentVersion), forKey: .version)
        try container.encode(events, forKey: .events)
        try container.encode(dailyGoals, forKey: .dailyGoals)
        try container.encode(deletedIDs, forKey: .deletedIDs)
        try container.encode(customDrinks, forKey: .customDrinks)
    }

    // MARK: Clé de journée

    static func dayKey(for date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    // MARK: Lecture

    func events(on day: Date, calendar: Calendar) -> [IntakeEvent] {
        events.filter { calendar.isDate($0.date, inSameDayAs: day) }
    }

    func total(on day: Date, calendar: Calendar) -> Double {
        events(on: day, calendar: calendar).reduce(0) { $0 + $1.amountMl }
    }

    func goal(on day: Date, calendar: Calendar) -> Double? {
        dailyGoals[Self.dayKey(for: day, calendar: calendar)]?.ml
    }

    func dayGoal(forKey key: String) -> DayGoal? {
        dailyGoals[key]
    }

    var lastEvent: IntakeEvent? { events.last }

    /// Une entrée par journée ayant au moins une prise, triées par date.
    /// Une journée sans objectif enregistré prend `defaultGoal`.
    func dailyEntries(calendar: Calendar, defaultGoal: Double) -> [HistoryEntry] {
        var totals: [Date: Double] = [:]
        for event in events {
            totals[calendar.startOfDay(for: event.date), default: 0] += event.amountMl
        }
        return totals.keys.sorted().map { day in
            HistoryEntry(date: day,
                         amountMl: totals[day] ?? 0,
                         targetMl: goal(on: day, calendar: calendar) ?? defaultGoal)
        }
    }

    // MARK: Écriture

    mutating func add(_ event: IntakeEvent) {
        // Insertion à sa place : un import ou un widget peuvent livrer un
        // événement plus ancien que le dernier.
        let index = events.firstIndex { $0.date > event.date } ?? events.endIndex
        events.insert(event, at: index)
    }

    /// Retire un événement, pose sa pierre tombale et le renvoie, pour qu'il
    /// puisse être restauré.
    @discardableResult
    mutating func remove(id: UUID, at deletedAt: Date) -> IntakeEvent? {
        guard let index = events.firstIndex(where: { $0.id == id }) else { return nil }
        deletedIDs[id.uuidString] = deletedAt
        return events.remove(at: index)
    }

    /// Retire toutes les prises d'une journée et les renvoie.
    @discardableResult
    mutating func removeEvents(on day: Date, calendar: Calendar, at deletedAt: Date) -> [IntakeEvent] {
        let removed = events(on: day, calendar: calendar)
        for event in removed { remove(id: event.id, at: deletedAt) }
        return removed
    }

    /// Remet des événements retirés (annulation). Ignore ceux déjà présents.
    /// La restauration est datée au moins une seconde après la suppression,
    /// pour gagner contre la pierre tombale déjà partie vers les autres appareils.
    /// - Returns: les prises remises, avec leur `restoredAt`.
    @discardableResult
    mutating func restore(_ restored: [IntakeEvent], at date: Date) -> [IntakeEvent] {
        let existing = Set(events.map(\.id))
        var back: [IntakeEvent] = []
        for event in restored where !existing.contains(event.id) {
            let key = event.id.uuidString
            let stamp = max(date, (deletedIDs[key] ?? .distantPast).addingTimeInterval(1))
            deletedIDs[key] = nil
            let revived = event.withRestoredAt(stamp)
            add(revived)
            back.append(revived)
        }
        return back
    }

    mutating func setGoal(_ goalMl: Double, on day: Date, calendar: Calendar,
                          setAt: Date = DayGoal.unknownDate) {
        dailyGoals[Self.dayKey(for: day, calendar: calendar)] = DayGoal(ml: goalMl, setAt: setAt)
    }

    /// Ajoute ou remplace une boisson perso (même identifiant).
    mutating func upsertCustomDrink(_ drink: DrinkKind) {
        if let index = customDrinks.firstIndex(where: { $0.id == drink.id }) {
            customDrinks[index] = drink
        } else {
            customDrinks.append(drink)
        }
    }

    // MARK: Fusion (import et synchro)

    /// Fusionne l'état d'une prise connu ailleurs.
    ///
    /// - Parameters:
    ///   - incoming: la prise, si l'autre côté l'a vivante (éventuellement restaurée).
    ///   - deletedAt: la date de suppression connue de l'autre côté.
    ///
    /// La suppression gagne toujours, sauf contre une restauration plus
    /// récente. Les deux côtés finissent avec le même état.
    @discardableResult
    mutating func mergeIntake(id: UUID, incoming: IntakeEvent?, deletedAt remoteDeletedAt: Date?) -> IntakeMergeResult {
        let key = id.uuidString
        let localIndex = events.firstIndex { $0.id == id }
        let localEvent = localIndex.map { events[$0] }
        let localDeletedAt = deletedIDs[key]
        let deletedAt = [localDeletedAt, remoteDeletedAt].compactMap { $0 }.max()
        let restoredAt = [localEvent?.restoredAt, incoming?.restoredAt].compactMap { $0 }.max()
        let body = localEvent ?? incoming
        var result = IntakeMergeResult()

        let isAlive: Bool
        if let deletedAt {
            isAlive = body != nil && (restoredAt.map { $0 > deletedAt } ?? false)
        } else {
            isAlive = body != nil
        }

        if isAlive, let body {
            let merged = body.withRestoredAt(restoredAt)
            if localDeletedAt != nil {
                deletedIDs[key] = nil
                result.changed = true
            }
            if let localIndex {
                if events[localIndex].restoredAt != restoredAt {
                    events[localIndex] = merged
                    result.changed = true
                }
            } else {
                add(merged)
                result.changed = true
                result.added = merged
            }
            let remoteAlive = incoming != nil && remoteDeletedAt == nil
            result.remoteIsStale = !remoteAlive || incoming?.restoredAt != restoredAt
        } else if let deletedAt {
            if let localIndex {
                events.remove(at: localIndex)
                result.changed = true
            }
            if localDeletedAt != deletedAt {
                deletedIDs[key] = deletedAt
                result.changed = true
            }
            result.remoteIsStale = remoteDeletedAt != deletedAt
        }
        return result
    }

    /// L'objectif le plus récent gagne (`DayGoal.wins(over:)`).
    @discardableResult
    mutating func mergeGoal(_ incoming: DayGoal, forKey key: String) -> MergeOutcome {
        guard let local = dailyGoals[key] else {
            dailyGoals[key] = incoming
            return .tookIncoming
        }
        if local == incoming { return .identical }
        if incoming.wins(over: local) {
            dailyGoals[key] = incoming
            return .tookIncoming
        }
        return .keptLocal
    }

    /// La boisson perso la plus récente gagne ; à égalité, la plus grande clé de tri.
    @discardableResult
    mutating func mergeCustomDrink(_ incoming: DrinkKind) -> MergeOutcome {
        guard !incoming.isBuiltIn else { return .identical }
        guard let local = customDrinks.first(where: { $0.id == incoming.id }) else {
            customDrinks.append(incoming)
            return .tookIncoming
        }
        if local == incoming { return .identical }
        let incomingWins = incoming.modifiedAt != local.modifiedAt
            ? incoming.modifiedAt > local.modifiedAt
            : Self.tieKey(incoming) > Self.tieKey(local)
        guard incomingWins else { return .keptLocal }
        upsertCustomDrink(incoming)
        return .tookIncoming
    }

    private static func tieKey(_ drink: DrinkKind) -> String {
        "\(drink.archived)|\(drink.name)|\(drink.symbol)|\(drink.tint)|\(drink.factor)"
    }

    /// Fusionne une sauvegarde : prises, pierres tombales, objectifs (le plus
    /// récent gagne) et boissons perso. Les identifiants rendent l'opération
    /// idempotente : importer deux fois la même sauvegarde ne compte rien en
    /// double, et une prise supprimée ici ne revient pas.
    ///
    /// - Returns: le nombre de prises ajoutées.
    @discardableResult
    mutating func merge(_ other: IntakeLog) -> Int {
        var added = 0
        for event in other.events {
            if mergeIntake(id: event.id, incoming: event, deletedAt: nil).added != nil { added += 1 }
        }
        for (key, date) in other.deletedIDs {
            guard let id = UUID(uuidString: key) else { continue }
            mergeIntake(id: id, incoming: nil, deletedAt: date)
        }
        for (key, goal) in other.dailyGoals {
            mergeGoal(goal, forKey: key)
        }
        for drink in other.customDrinks {
            mergeCustomDrink(drink)
        }
        return added
    }

    // MARK: Migration

    /// Construit le journal à partir de l'ancien format (un total par jour).
    ///
    /// - Parameters:
    ///   - history: contenu de historyEntries.json.
    ///   - pendingDay: journée du total en cours stocké dans UserDefaults
    ///     (`currentMl`), qui peut être plus récent que l'historique : il n'était
    ///     archivé qu'à la bascule de jour, ou par l'écriture différée.
    ///   - pendingMl: ce total.
    static func migrating(history: [HistoryEntry],
                          pendingDay: Date?,
                          pendingMl: Double,
                          defaultGoal: Double,
                          calendar: Calendar) -> IntakeLog {
        var log = IntakeLog()
        let pendingKey = pendingDay.map { dayKey(for: $0, calendar: calendar) }

        for entry in history {
            let day = calendar.startOfDay(for: entry.date)
            let key = dayKey(for: day, calendar: calendar)
            log.dailyGoals[key] = DayGoal(ml: entry.targetMl, setAt: DayGoal.unknownDate)
            // La valeur en cours fait foi sur l'entrée archivée du même jour.
            guard key != pendingKey, entry.amountMl > 0 else { continue }
            log.add(aggregateEvent(on: day, amountMl: entry.amountMl, calendar: calendar))
        }

        if let pendingDay, pendingMl > 0 {
            let day = calendar.startOfDay(for: pendingDay)
            log.add(aggregateEvent(on: day, amountMl: pendingMl, calendar: calendar))
            if log.goal(on: day, calendar: calendar) == nil {
                log.setGoal(defaultGoal, on: day, calendar: calendar)
            }
        }
        return log
    }

    private static func aggregateEvent(on day: Date, amountMl: Double, calendar: Calendar) -> IntakeEvent {
        let noon = calendar.date(byAdding: .hour, value: 12, to: day) ?? day
        return IntakeEvent(date: noon, amountMl: amountMl, isAggregate: true)
    }
}
```

Note : `total(on:)` et `dailyEntries` additionnent encore `amountMl`. La Task 3 les fait passer à la part comptée, test à l'appui.

- [ ] **Step 4: Implémenter `IntakeLogStore.swift`**

Dans `src/HydroBar/HydroBarCore/IntakeLogStore.swift` :

1. Sous `static let legacyHistoryFileName`, ajouter :

```swift
    /// Copie du fichier tel qu'il était avant la première écriture v3, faite
    /// une seule fois : on peut toujours revenir à l'app d'avant les boissons.
    static let previousVersionBackupFileName = "intakeLog.v2-backup.json"

    /// Refus d'écrire : le journal vient d'une version plus récente.
    enum WriteError: Error, Equatable {
        case newerVersion
    }
```

2. Remplacer `enum LoadResult` et `load()` par :

```swift
    enum LoadResult: Equatable {
        /// Aucun journal : premier lancement, ou migration à faire.
        case missing
        case loaded(IntakeLog)
        /// Fichier présent mais illisible, mis de côté sous ce nom (`nil` si le
        /// renommage a échoué lui aussi).
        case corrupt(backupName: String?)
        /// Écrit par une version plus récente : ni mis de côté, ni réécrit.
        /// Le journal est celui qu'on a pu lire, ou un journal vide qui porte
        /// la version du fichier.
        case newerVersion(IntakeLog)
    }

    func load() -> LoadResult {
        guard fileManager.fileExists(atPath: fileURL.path) else { return .missing }
        guard let data = try? Data(contentsOf: fileURL) else {
            return .corrupt(backupName: quarantine(fileURL))
        }
        if let version = Self.storedVersion(of: data), version > IntakeLog.currentVersion {
            let log = (try? Self.decoder.decode(IntakeLog.self, from: data))
                ?? .placeholder(forNewerVersion: version)
            return .newerVersion(log)
        }
        do {
            let log = try Self.decoder.decode(IntakeLog.self, from: data)
            if log.version < IntakeLog.currentVersion { keepPreviousVersion(data) }
            return .loaded(log)
        } catch {
            return .corrupt(backupName: quarantine(fileURL))
        }
    }

    /// Version annoncée par un journal ou une sauvegarde, sans le décoder en
    /// entier : un format futur peut ne pas se lire.
    static func storedVersion(of data: Data) -> Int? {
        struct Probe: Decodable { let version: Int? }
        return (try? decoder.decode(Probe.self, from: data))?.version
    }

    private func keepPreviousVersion(_ data: Data) {
        let backup = directory.appendingPathComponent(Self.previousVersionBackupFileName)
        guard !fileManager.fileExists(atPath: backup.path) else { return }
        try? data.write(to: backup, options: [.atomic])
    }
```

3. Dans `save(_:)`, en première ligne :

```swift
        guard !log.isFromNewerVersion else { throw WriteError.newerVersion }
```

- [ ] **Step 5: Adapter `HydrationStore` et `HydrationManager` (compilation)**

Dans `src/HydroBar/HydroBarCore/HydrationStore.swift` :
- `remove(id:)` : `guard let removed = log.remove(id: id, at: now().wholeSeconds) else { return nil }`
- `resetToday()` : `let removed = log.removeEvents(on: now(), calendar: calendar, at: now().wholeSeconds)`
- `undo()`, cas `.added(let id)` : `if let removed = log.remove(id: id, at: now().wholeSeconds) {`
- `undo()`, cas `.removed(let events)` : remplacer les deux lignes par
  ```swift
              let back = log.restore(events, at: now().wholeSeconds)
              changes.send(.restored(back))
  ```
- Les trois `log.setGoal(goalMl, on: date, calendar: calendar)` de `add`, `addPending` et `setTodayGoal` reçoivent `setAt: now().wholeSeconds`. Celui de `addPast` aussi (il ne pose l'objectif que d'une journée qui n'en a pas).

Dans `src/HydroBar/HydroBarShared/HydrationManager.swift`, `loadLog()`, ajouter avant `case .corrupt` :

```swift
        case .newerVersion(let newer):
            // Écrit par une version plus récente de HydroBar : on l'affiche
            // tel qu'on a pu le lire, sans jamais l'écrire (spec § 4).
            Self.logger.error("Journal d'une version plus récente (v\(newer.version, privacy: .public)) : lecture seule")
            journal.replaceLog(newer, persist: false)
```

Le test existant `changesAreEmittedInOrder` (HydrationStoreTests) attend encore `.restored([event])` : la prise restaurée porte maintenant `restoredAt`. Le remplacer par :

```swift
    let restored = event.withRestoredAt(at(10).addingTimeInterval(1))
    #expect(received == [.added(event), .removed([event]), .restored([restored]),
                         .goalChanged(dayKey: "2026-09-15", goalMl: 2500)])
```

(La Task 3 ajoute la date de suppression à `.removed`.)

- [ ] **Step 6: Lancer les tests**

Run: TEST_ONE `IntakeLogV3Tests`, puis TEST, COUNT, GUARDS.
Expected: `TEST SUCCEEDED`, COUNT `"passedTests" : 285`, `"failedTests" : 0`.

- [ ] **Step 7: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sync-boissons" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/IntakeLog.swift src/HydroBar/HydroBarCore/IntakeLogStore.swift \
  src/HydroBar/HydroBarCore/HydrationStore.swift src/HydroBar/HydroBarShared/HydrationManager.swift \
  src/HydroBar/HydroBarTests/IntakeLogV3Tests.swift src/HydroBar/HydroBarTests/IntakeLogTests.swift \
  src/HydroBar/HydroBarTests/HydrationStoreTests.swift
git commit -m "Journal v3 : boisson dans la prise, objectifs datés, pierres tombales

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: Part comptée partout, store v3 et portabilité

**Files:**
- Modify: `src/HydroBar/HydroBarCore/IntakeLog.swift` (`total`, `dailyEntries`, `dailyVolumes`)
- Modify (réécrit en entier) : `src/HydroBar/HydroBarCore/HydrationStore.swift`
- Modify: `src/HydroBar/HydroBarCore/HydrationStats.swift` (ligne 83), `src/HydroBar/HydroBarCore/Bottle.swift` (ligne 28)
- Modify: `src/HydroBar/HydroBarCore/DataPortability.swift`
- Modify: `src/HydroBar/HydroBarShared/HydrationManager.swift` (ligne 1177)
- Modify: `src/HydroBar/HydroBar/DataSettingsSection.swift`, `src/HydroBar/HydroBariOS/DataSettingsForm.swift` (message d'import `.newerVersion`)
- Modify: `src/HydroBar/HydroBarTests/DataPortabilityTests.swift` (en-tête CSV), `src/HydroBar/HydroBarTests/HydrationStoreTests.swift` (`.removed`)
- Create: `src/HydroBar/HydroBarTests/HydratedSumsTests.swift`, `HydrationStoreV3Tests.swift`, `DataPortabilityV3Tests.swift`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (1 clé)

**Interfaces:**
- Consumes: Task 2 (`IntakeEvent.hydratedMl`, `totalHydratedMl`, `totalVolumeMl`, `wholeSeconds`, `merge`, `upsertCustomDrink`, `isFromNewerVersion`), Task 1 (`DrinkKind`, `DrinkCatalog`).
- Produces:
  - `IntakeLog.dailyVolumes(calendar:) -> [Date: Double]`
  - `HydrationStore.Change` : `.added(IntakeEvent)`, `.removed([IntakeEvent], deletedAt: Date)`, `.restored([IntakeEvent])`, `.merged(count: Int)`, `.goalChanged(dayKey: String, goalMl: Double)`, `.drinksChanged([DrinkKind])`
  - `HydrationStore.isReadOnly`, `add(amountMl:bottle:drink:goalMl:)`, `addPast(amountMl:at:drink:goalMl:)`, `saveCustomDrink(_:) -> DrinkKind?`, `archiveCustomDrink(id:) -> DrinkKind?`, `applyRemote(_:) -> Bool`, `static func makeEvent(amountMl:date:bottle:drink:) -> IntakeEvent`
  - `DataPortability.ImportError.newerVersion` ; CSV `date,amount_ml,target_ml,goal_reached,volume_ml`

**Recensement des sommes** (`grep` sur tout le code hors tests, fait à la rédaction) :

| Site | Avant | Après |
|---|---|---|
| `IntakeLog.total(on:)` | `reduce { $0 + $1.amountMl }` | `.totalHydratedMl` |
| `IntakeLog.dailyEntries` | `+= event.amountMl` | `.totalHydratedMl` par jour |
| `HydrationStats.hourlyAverages` (l. 83) | `+= event.amountMl` | `+= event.hydratedMl` |
| `Bottle.drunkMl` (l. 28) | `reduce { $0 + $1.amountMl }` | `.totalVolumeMl` (niveau physique de la gourde) |
| `HydrationManager.applyPendingWidgetDrinks` (l. 1177) | `+= event.amountMl` | `+= event.hydratedMl` |
| `HydrationStats` l. 34 et l. 189 | sommes de `HistoryEntry.amountMl` | inchangées : `HistoryEntry` est déjà en part comptée (il vient de `dailyEntries`) |
| `AddWaterIntent` (widget) | `current.currentMl + amountMl` | Task 4 : part comptée via le coefficient de l'instantané |

Tout le reste (`HydrationStats`, série, allure, rappels, statistiques, widget, CSV) lit `HistoryEntry`, `total(on:)` ou `currentMl`, donc la part comptée.

- [ ] **Step 1: Tests qui échouent**

`src/HydroBar/HydroBarTests/HydratedSumsTests.swift` :

```swift
//
//  HydratedSumsTests.swift
//  HydroBarTests
//
//  Toutes les sommes passent par la part comptée (spec § 3.3). Le test de
//  garde relit les sources : aucune somme de `amountMl` hors d'IntakeLog.swift.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func at(day: Int = 15, _ hour: Int) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!
}

private func coffee(_ date: Date, _ ml: Double = 250, bottle: Int? = nil) -> IntakeEvent {
    IntakeEvent(date: date, amountMl: ml, bottle: bottle, drinkID: "coffee", factor: 0.8)
}

@Test func totalsAndHistoryCountTheHydratedPart() throws {
    let log = IntakeLog(events: [coffee(at(9)), IntakeEvent(date: at(11), amountMl: 300)])
    #expect(log.total(on: at(12), calendar: utc) == 500)
    let entry = try #require(log.dailyEntries(calendar: utc, defaultGoal: 2000).first)
    #expect(entry.amountMl == 500)
    #expect(log.dailyVolumes(calendar: utc)[utc.startOfDay(for: at(12))] == 550)
}

@Test func hourlyAveragesUseTheHydratedPart() {
    let events = [coffee(at(day: 14, 9)), IntakeEvent(date: at(day: 14, 9), amountMl: 300)]
    let result = HydrationStats.hourlyAverages(events: events, days: 30, today: at(12), calendar: utc)
    #expect(result.dayCount == 1)
    #expect(result.averages[9] == 500)
}

@Test func theBottleLevelFollowsTheVolumeDrunk() {
    let events = [coffee(at(9), bottle: 1), IntakeEvent(date: at(10), amountMl: 250, bottle: 1)]
    #expect(Bottle.drunkMl(events: events, bottle: 1, on: at(12), calendar: utc) == 500)
}

// MARK: - Garde

/// `src/HydroBar`, retrouvé depuis ce fichier.
private let sourceRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
private let scannedFolders = ["HydroBarCore", "HydroBarShared", "HydroBarUI", "HydroBariOS", "HydroBar",
                              "HydroBarWidget", "HydroBarIntents", "HydroBarBrand", "HydroBarSync"]
/// Sommes de `HistoryEntry.amountMl` : une journée déjà en part comptée.
private let allowedSnippets = ["entry(on: day, in: history, calendar: calendar)?.amountMl",
                               "inMonth.reduce(0) { $0 + $1.amountMl }"]

/// Faux dans un test lancé depuis Xcode avec signature (bac à sable) : les
/// deux tests de garde sont alors sautés. La ligne de commande (TEST) les lance.
private var sourcesAreReadable: Bool {
    FileManager.default.isReadableFile(atPath: sourceRoot.appendingPathComponent("HydroBarCore/IntakeLog.swift").path)
}

private func swiftFiles() -> [URL] {
    scannedFolders.flatMap { folder -> [URL] in
        let directory = sourceRoot.appendingPathComponent(folder, isDirectory: true)
        guard let items = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil) else { return [] }
        return items.compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
    }
}

@Test(.enabled(if: sourcesAreReadable))
func noCodeSumsTheVolumeOutsideIntakeLog() throws {
    let patterns = try [#"\+=.*\bamountMl\b"#,
                        #"\+\s*\$1\.amountMl\b"#,
                        #"\\\.amountMl\)\s*\.reduce"#,
                        #"\.reduce\([^)]*\)\s*\{[^}]*\bamountMl\b"#].map { try Regex($0) }
    var offenders: [String] = []
    for file in swiftFiles() where file.lastPathComponent != "IntakeLog.swift" {
        let text = try String(contentsOf: file, encoding: .utf8)
        for (index, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            let code = line.trimmingCharacters(in: .whitespaces)
            guard !code.hasPrefix("//"), !allowedSnippets.contains(where: { code.contains($0) }) else { continue }
            if patterns.contains(where: { code.contains($0) }) {
                offenders.append("\(file.lastPathComponent):\(index + 1): \(code)")
            }
        }
    }
    #expect(offenders.isEmpty, "Sommes de amountMl hors d'IntakeLog.swift : \(offenders)")
}

@Test(.enabled(if: sourcesAreReadable))
func theGuardScansTheWholeApp() {
    // Une garde qui ne lit rien passerait toujours.
    #expect(swiftFiles().count > 50)
}
```

`src/HydroBar/HydroBarTests/HydrationStoreV3Tests.swift` :

```swift
//
//  HydrationStoreV3Tests.swift
//  HydroBarTests
//
//  Store v3 : boisson à l'ajout, pierre tombale dans les changements,
//  réception distante sans écho, lecture seule, boissons perso.
//

import Testing
import Foundation
import Combine
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func at(day: Int = 15, _ hour: Int) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!
}

private func makeStore(at date: Date, log: IntakeLog = IntakeLog(),
                       persistence: IntakeLogStore? = nil) -> HydrationStore {
    HydrationStore(log: log, persistence: persistence, calendar: utc, now: { date })
}

private func temporaryStore() -> IntakeLogStore {
    IntakeLogStore(directory: FileManager.default.temporaryDirectory
        .appendingPathComponent("HydrationStoreV3Tests-\(UUID().uuidString)", isDirectory: true))
}

@Test func addingACoffeeCopiesItsFactor() throws {
    let store = makeStore(at: at(10))
    let coffee = try #require(DrinkCatalog.builtIn("coffee"))
    let event = try #require(store.add(amountMl: 250, drink: coffee, goalMl: 2000))
    #expect(event.drinkID == "coffee")
    #expect(event.factor == 0.8)
    #expect(store.todayTotal == 200)
    let water = try #require(store.addPast(amountMl: 100, at: at(8), drink: DrinkCatalog.water, goalMl: 2000))
    #expect(water.drinkID == nil)
    #expect(water.factor == nil)
}

@Test func aRemovalAnnouncesItsTombstone() throws {
    let store = makeStore(at: at(10))
    let event = try #require(store.add(amountMl: 250, goalMl: 2000))
    var received: [HydrationStore.Change] = []
    let subscription = store.changes.sink { received.append($0) }
    store.remove(id: event.id)
    subscription.cancel()
    #expect(received == [.removed([event], deletedAt: at(10))])
    #expect(store.log.deletedIDs[event.id.uuidString] == at(10))
}

@Test func applyingRemoteDataEmitsNothingAndKeepsUndo() {
    let store = makeStore(at: at(10))
    store.add(amountMl: 250, goalMl: 2000)
    var remote = store.log
    remote.add(IntakeEvent(date: at(9), amountMl: 300))
    var received: [HydrationStore.Change] = []
    let subscription = store.changes.sink { received.append($0) }
    #expect(store.applyRemote(remote))
    #expect(!store.applyRemote(remote))
    subscription.cancel()
    #expect(received.isEmpty)
    #expect(store.todayTotal == 550)
    #expect(store.canUndo)
}

@Test func aReadOnlyStoreChangesNothing() {
    let persistence = temporaryStore()
    let store = makeStore(at: at(10), log: .placeholder(forNewerVersion: 4), persistence: persistence)
    let other = IntakeLog(events: [IntakeEvent(date: at(9), amountMl: 300)])
    #expect(store.isReadOnly)
    #expect(store.add(amountMl: 250, goalMl: 2000) == nil)
    #expect(store.importBackup(other) == 0)
    #expect(!store.applyRemote(other))
    #expect(persistence.load() == .missing)
}

@Test func customDrinksAreSavedArchivedAndAnnounced() throws {
    let store = makeStore(at: at(10))
    var received: [HydrationStore.Change] = []
    let subscription = store.changes.sink { received.append($0) }
    let draft = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                   tint: DrinkPalette.amber, factor: 0.9, now: at(8)))
    let saved = try #require(store.saveCustomDrink(draft))
    #expect(saved.modifiedAt == at(10))
    let archived = try #require(store.archiveCustomDrink(id: saved.id))
    subscription.cancel()
    #expect(archived.archived)
    #expect(store.log.customDrinks == [archived])
    #expect(received == [.drinksChanged([saved]), .drinksChanged([archived])])
    #expect(store.saveCustomDrink(DrinkCatalog.water) == nil)
}
```

`src/HydroBar/HydroBarTests/DataPortabilityV3Tests.swift` :

```swift
//
//  DataPortabilityV3Tests.swift
//  HydroBarTests
//
//  Export et import v3 (spec § 4) : CSV en part comptée avec `volume_ml`,
//  sauvegarde complète, version plus récente refusée, pierres tombales respectées.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func at(day: Int = 14, _ hour: Int) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!
}

@Test func theCSVCountsTheHydratedPartAndAddsTheVolume() {
    var log = IntakeLog(events: [
        IntakeEvent(date: at(9), amountMl: 250, drinkID: "coffee", factor: 0.8),
        IntakeEvent(date: at(10), amountMl: 300),
    ])
    log.setGoal(500, on: at(0), calendar: utc)
    #expect(DataPortability.dailyCSV(from: log, calendar: utc, defaultGoal: 2000) == """
        date,amount_ml,target_ml,goal_reached,volume_ml
        2026-09-14,500,500,true,550

        """)
}

@Test func anImportFromANewerVersionIsRefused() {
    let data = Data(#"{"version":4,"events":[]}"#.utf8)
    #expect(throws: DataPortability.ImportError.newerVersion) {
        try DataPortability.readBackup(data, calendar: utc, defaultGoal: 2000)
    }
}

@Test func anImportWithAnInvalidFactorIsRefused() throws {
    let log = IntakeLog(events: [IntakeEvent(date: at(9), amountMl: 250, drinkID: "x", factor: 5)])
    let data = try DataPortability.backupJSON(from: log)
    #expect(throws: DataPortability.ImportError.invalidAmounts) {
        try DataPortability.readBackup(data, calendar: utc, defaultGoal: 2000)
    }
}

@Test func anImportDoesNotBringBackADeletedEntry() throws {
    let store = HydrationStore(calendar: utc, now: { at(day: 15, 10) })
    let event = try #require(store.add(amountMl: 250, goalMl: 2000))
    store.remove(id: event.id)
    #expect(store.importBackup(IntakeLog(events: [event])) == 0)
    #expect(store.log.events.isEmpty)
}

@Test func aBackupKeepsDrinksGoalsAndTombstones() throws {
    let kombucha = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                      tint: DrinkPalette.amber, factor: 0.9, now: at(8)))
    var log = IntakeLog(events: [IntakeEvent(date: at(9), amountMl: 250, drinkID: kombucha.id, factor: 0.9),
                                 IntakeEvent(date: at(10), amountMl: 300)],
                        customDrinks: [kombucha])
    log.setGoal(2400, on: at(0), calendar: utc, setAt: at(7))
    log.remove(id: log.events[1].id, at: at(11))
    let restored = try DataPortability.readBackup(DataPortability.backupJSON(from: log),
                                                  calendar: utc, defaultGoal: 2000)
    #expect(restored == log)
}
```

Adapter les tests existants :
- `DataPortabilityTests.exportsOneCSVLinePerDayWithAHeader` : l'attente devient
  ```swift
      #expect(csv == """
          date,amount_ml,target_ml,goal_reached,volume_ml
          2026-09-14,2200,2000,true,2200
          2026-09-15,333.3,2500,false,333.3

          """)
  ```
- `HydrationStoreTests.changesAreEmittedInOrder` : `.removed([event])` devient `.removed([event], deletedAt: at(10))`.

- [ ] **Step 2: Lancer les tests, vérifier l'échec**

Run: TEST
Expected: échec de compilation (`dailyVolumes`, `drink:`, `applyRemote`, `.newerVersion`…). Une fois `dailyVolumes` et les signatures en place (Step 3), avant les corrections de sommes, `noCodeSumsTheVolumeOutsideIntakeLog` doit échouer en citant `HydrationStats.swift:83`, `Bottle.swift:28` et `HydrationManager.swift:1177`. Le constater, puis corriger.

- [ ] **Step 3: Implémenter**

**`IntakeLog.swift`** — remplacer `total(on:)` et `dailyEntries`, et ajouter `dailyVolumes` :

```swift
    /// Part comptée de la journée.
    func total(on day: Date, calendar: Calendar) -> Double {
        events(on: day, calendar: calendar).totalHydratedMl
    }
```

```swift
    /// Une entrée par journée ayant au moins une prise, triées par date, en
    /// part comptée. Une journée sans objectif enregistré prend `defaultGoal`.
    func dailyEntries(calendar: Calendar, defaultGoal: Double) -> [HistoryEntry] {
        let totals = Dictionary(grouping: events) { calendar.startOfDay(for: $0.date) }
            .mapValues(\.totalHydratedMl)
        return totals.keys.sorted().map { day in
            HistoryEntry(date: day,
                         amountMl: totals[day] ?? 0,
                         targetMl: goal(on: day, calendar: calendar) ?? defaultGoal)
        }
    }

    /// Volume bu par journée (début de journée → ml), pour la colonne
    /// `volume_ml` du CSV.
    func dailyVolumes(calendar: Calendar) -> [Date: Double] {
        Dictionary(grouping: events) { calendar.startOfDay(for: $0.date) }.mapValues(\.totalVolumeMl)
    }
```

**`HydrationStats.swift`**, ligne 83 : `sums[calendar.component(.hour, from: event.date)] += event.hydratedMl`

**`Bottle.swift`**, dans `drunkMl` : remplacer `.reduce(0) { $0 + $1.amountMl }` par `.totalVolumeMl`, et compléter le commentaire de la fonction : « Volume bu : le niveau d'une gourde est physique, le coefficient n'y change rien. »

**`HydrationManager.swift`**, ligne 1177 : `if journal.calendar.isDate(event.date, inSameDayAs: now) { addedTodayMl += event.hydratedMl }`

**`HydrationStore.swift`** — remplacer tout le fichier par :

```swift
//
//  HydrationStore.swift
//  HydroBar
//
//  Journal des prises, pile d'annulation et bascule de jour, sortis de
//  HydrationManager (AUDIT § P3-1). Ni interface, ni notifications, ni
//  UserDefaults : l'horloge et le calendrier sont injectés, ce qui rend tout
//  ceci testable et partageable avec l'app iPhone. `changes` alimente la
//  synchronisation iCloud ; ce qui vient d'iCloud entre par `applyRemote`.
//

import Foundation
import Combine

final class HydrationStore {

    /// Chaque modification locale du journal, dans l'ordre où elle a lieu.
    /// L'événement part même si l'écriture disque a échoué : le journal en
    /// mémoire, lui, a bien changé. `applyRemote` n'émet rien.
    enum Change: Equatable {
        case added(IntakeEvent)
        /// Prises supprimées, et la date de leur pierre tombale.
        case removed([IntakeEvent], deletedAt: Date)
        /// Prises remises par une annulation, avec leur `restoredAt`.
        case restored([IntakeEvent])
        case merged(count: Int)
        case goalChanged(dayKey: String, goalMl: Double)
        /// Boissons perso créées, modifiées ou archivées.
        case drinksChanged([DrinkKind])
    }

    /// Ce qu'annuler veut dire, action par action.
    private enum UndoAction {
        /// Annuler retire cette prise.
        case added(UUID)
        /// Annuler remet ces prises (suppression à l'unité, ou reset du jour).
        case removed([IntakeEvent])
    }

    static let maxUndoDepth = 50

    private(set) var log: IntakeLog
    let calendar: Calendar
    let changes = PassthroughSubject<Change, Never>()
    /// Appelé quand l'écriture échoue. Le journal en mémoire reste à jour :
    /// mieux vaut un verre affiché qu'un verre perdu sans trace.
    var onSaveError: ((Error) -> Void)?

    private let persistence: IntakeLogStore?
    private let now: () -> Date
    private var undoStack: [UndoAction] = []
    /// Début de la journée à laquelle appartient la pile d'annulation.
    private var currentDay: Date

    init(log: IntakeLog = IntakeLog(), persistence: IntakeLogStore? = nil,
         // autoupdatingCurrent : l'app peut rester ouverte pendant un changement de fuseau horaire.
         calendar: Calendar = .autoupdatingCurrent, now: @escaping () -> Date = Date.init) {
        self.log = log
        self.persistence = persistence
        self.calendar = calendar
        self.now = now
        self.currentDay = calendar.startOfDay(for: now())
    }

    // MARK: - Lecture

    /// Journal écrit par une version plus récente : rien ne le modifie.
    var isReadOnly: Bool { log.isFromNewerVersion }

    var canUndo: Bool { !undoStack.isEmpty }

    /// Part comptée du jour.
    var todayTotal: Double { log.total(on: now(), calendar: calendar) }

    /// Prises du jour, de la plus récente à la plus ancienne.
    var todayEvents: [IntakeEvent] { log.events(on: now(), calendar: calendar).reversed() }

    // MARK: - Journée

    /// Passe à la nouvelle journée si la date a changé. Il n'y a rien à
    /// archiver : les prises portent leur date. La bascule vide seulement la
    /// pile d'annulation. Appelée avant chaque écriture.
    /// - Returns: `true` si un changement de jour a eu lieu.
    @discardableResult
    func rollOverIfNewDay() -> Bool {
        let today = calendar.startOfDay(for: now())
        guard currentDay < today else { return false }
        currentDay = today
        undoStack.removeAll()
        return true
    }

    // MARK: - Écriture

    /// Une prise de `drink` : l'eau ne porte ni boisson ni coefficient, les
    /// autres copient le leur (coefficient figé, spec § 3.3).
    static func makeEvent(amountMl: Double, date: Date, bottle: Int? = nil, drink: DrinkKind) -> IntakeEvent {
        let isWater = drink.id == DrinkCatalog.waterID
        return IntakeEvent(date: date, amountMl: amountMl, bottle: bottle,
                           drinkID: isWater ? nil : drink.id,
                           factor: isWater || drink.factor == 1 ? nil : drink.factor)
    }

    /// Ajoute une prise maintenant et note l'objectif du jour.
    @discardableResult
    func add(amountMl: Double, bottle: Int? = nil, drink: DrinkKind = DrinkCatalog.water,
             goalMl: Double) -> IntakeEvent? {
        rollOverIfNewDay()
        guard !isReadOnly, amountMl > 0, amountMl.isFinite else { return nil }
        let date = now()
        let event = Self.makeEvent(amountMl: amountMl, date: date, bottle: bottle, drink: drink)
        log.add(event)
        log.setGoal(goalMl, on: date, calendar: calendar, setAt: date.wholeSeconds)
        pushUndo(.added(event.id))
        save()
        changes.send(.added(event))
        return event
    }

    /// Ajoute une prise oubliée, à une date passée. Une journée sans objectif
    /// noté prend `goalMl`.
    @discardableResult
    func addPast(amountMl: Double, at date: Date, drink: DrinkKind = DrinkCatalog.water,
                 goalMl: Double) -> IntakeEvent? {
        rollOverIfNewDay()
        guard !isReadOnly, amountMl > 0, amountMl.isFinite, date <= now() else { return nil }
        let event = Self.makeEvent(amountMl: amountMl, date: date, drink: drink)
        log.add(event)
        if log.goal(on: date, calendar: calendar) == nil {
            log.setGoal(goalMl, on: date, calendar: calendar, setAt: now().wholeSeconds)
        }
        pushUndo(.added(event.id))
        save()
        changes.send(.added(event))
        return event
    }

    /// Applique une prise ajoutée depuis un widget, à l'heure du tap (jamais
    /// dans le futur, si l'horloge a reculé entre-temps). Une prise du jour
    /// note l'objectif du jour, comme `add` ; une prise d'un jour passé garde
    /// l'objectif de ce jour-là, comme `addPast`.
    @discardableResult
    func addPending(_ drink: PendingDrink, goalMl: Double) -> IntakeEvent? {
        rollOverIfNewDay()
        let current = now()
        guard !isReadOnly, drink.amountMl > 0, drink.amountMl.isFinite else { return nil }
        let date = min(drink.date, current)
        let event = Self.makeEvent(amountMl: drink.amountMl, date: date, drink: DrinkCatalog.water)
        log.add(event)
        if calendar.isDate(date, inSameDayAs: current) || log.goal(on: date, calendar: calendar) == nil {
            log.setGoal(goalMl, on: date, calendar: calendar, setAt: current.wholeSeconds)
        }
        pushUndo(.added(event.id))
        save()
        changes.send(.added(event))
        return event
    }

    @discardableResult
    func remove(id: UUID) -> IntakeEvent? {
        rollOverIfNewDay()
        let deletedAt = now().wholeSeconds
        guard !isReadOnly, let removed = log.remove(id: id, at: deletedAt) else { return nil }
        pushUndo(.removed([removed]))
        save()
        changes.send(.removed([removed], deletedAt: deletedAt))
        return removed
    }

    /// Retire les prises du jour. Annulable : l'annulation les remet toutes.
    @discardableResult
    func resetToday() -> [IntakeEvent] {
        rollOverIfNewDay()
        guard !isReadOnly else { return [] }
        let deletedAt = now().wholeSeconds
        let removed = log.removeEvents(on: now(), calendar: calendar, at: deletedAt)
        guard !removed.isEmpty else { return [] }
        pushUndo(.removed(removed))
        save()
        changes.send(.removed(removed, deletedAt: deletedAt))
        return removed
    }

    /// Annule la dernière action du jour.
    /// - Returns: `false` si la pile est vide.
    @discardableResult
    func undo() -> Bool {
        rollOverIfNewDay()
        guard !isReadOnly, let action = undoStack.popLast() else { return false }
        let stamp = now().wholeSeconds
        switch action {
        case .added(let id):
            if let removed = log.remove(id: id, at: stamp) {
                changes.send(.removed([removed], deletedAt: stamp))
            }
        case .removed(let events):
            let back = log.restore(events, at: stamp)
            changes.send(.restored(back))
        }
        save()
        return true
    }

    /// Fusionne une sauvegarde : seules les prises absentes sont ajoutées, et
    /// une prise supprimée ici ne revient pas.
    /// - Returns: le nombre de prises ajoutées.
    @discardableResult
    func importBackup(_ backup: IntakeLog) -> Int {
        guard !isReadOnly else { return 0 }
        var merged = log
        let added = merged.merge(backup)
        guard added > 0 || merged != log else { return 0 }
        log = merged
        save()
        changes.send(.merged(count: added))
        return added
    }

    /// Note l'objectif du jour : une journée se juge contre l'objectif qu'elle avait.
    func setTodayGoal(_ goalMl: Double) {
        guard !isReadOnly else { return }
        let date = now()
        log.setGoal(goalMl, on: date, calendar: calendar, setAt: date.wholeSeconds)
        save()
        changes.send(.goalChanged(dayKey: IntakeLog.dayKey(for: date, calendar: calendar), goalMl: goalMl))
    }

    // MARK: - Boissons perso

    /// Crée ou modifie une boisson perso (nom validé, coefficient ramené au pas).
    /// - Returns: la boisson enregistrée, `nil` si elle est refusée.
    @discardableResult
    func saveCustomDrink(_ drink: DrinkKind) -> DrinkKind? {
        guard !isReadOnly, !drink.isBuiltIn, let name = DrinkCatalog.validatedName(drink.name) else { return nil }
        var saved = drink
        saved.name = name
        saved.factor = DrinkCatalog.snappedFactor(drink.factor)
        saved.modifiedAt = now().wholeSeconds
        log.upsertCustomDrink(saved)
        save()
        changes.send(.drinksChanged([saved]))
        return saved
    }

    /// « Supprimer » une boisson perso l'archive : les prises passées la gardent.
    @discardableResult
    func archiveCustomDrink(id: String) -> DrinkKind? {
        guard var drink = log.customDrinks.first(where: { $0.id == id }), !drink.archived else { return nil }
        drink.archived = true
        return saveCustomDrink(drink)
    }

    // MARK: - Réception (synchro)

    /// Remplace le journal par sa version fusionnée avec iCloud. N'émet aucun
    /// changement (sinon la synchro renverrait ce qu'elle vient de recevoir)
    /// et ne touche pas la pile d'annulation.
    /// - Returns: `false` si rien n'a changé.
    @discardableResult
    func applyRemote(_ newLog: IntakeLog) -> Bool {
        guard !isReadOnly, newLog != log else { return false }
        rollOverIfNewDay()
        log = newLog
        save()
        return true
    }

    /// Remplace le journal entier (chargement, migration, données de debug).
    /// Vide la pile d'annulation et n'émet aucun changement.
    func replaceLog(_ newLog: IntakeLog, persist: Bool) {
        log = newLog
        undoStack.removeAll()
        if persist { save() }
    }

    /// Écrit le journal tout de suite : une écriture différée exposerait le
    /// dernier verre à un crash.
    func save() {
        guard let persistence, !isReadOnly else { return }
        do {
            try persistence.save(log)
        } catch {
            onSaveError?(error)
        }
    }

    // MARK: - Annulation

    private func pushUndo(_ action: UndoAction) {
        undoStack.append(action)
        if undoStack.count > Self.maxUndoDepth {
            undoStack.removeFirst()
        }
    }
}
```

**`DataPortability.swift`** :
1. Commentaire et en-tête du CSV :

```swift
    /// CSV quotidien : `date,amount_ml,target_ml,goal_reached,volume_ml`.
    /// `amount_ml` est la part comptée ; `volume_ml`, le volume bu, vient en
    /// dernier pour ne pas décaler les colonnes des tableurs existants.
    ///
    /// Points fixes, pas de séparateur de milliers, dates ISO : le fichier doit
    /// s'ouvrir de la même façon dans un tableur français ou américain, et se
    /// relire par un script.
    static func dailyCSV(from log: IntakeLog, calendar: Calendar, defaultGoal: Double) -> String {
        var lines = ["date,amount_ml,target_ml,goal_reached,volume_ml"]
        let volumes = log.dailyVolumes(calendar: calendar)
        for entry in log.dailyEntries(calendar: calendar, defaultGoal: defaultGoal) {
            let reached = entry.targetMl > 0 && entry.amountMl >= entry.targetMl
            lines.append([
                IntakeLog.dayKey(for: entry.date, calendar: calendar),
                number(entry.amountMl),
                number(entry.targetMl),
                reached ? "true" : "false",
                number(volumes[entry.date] ?? entry.amountMl),
            ].joined(separator: ","))
        }
        return lines.joined(separator: "\n") + "\n"
    }
```

2. `ImportError` gagne :

```swift
        /// Écrite par une version plus récente de HydroBar.
        case newerVersion
```

3. `readBackup` : en tête de la fonction, après `let decoder = …` :

```swift
        if let version = IntakeLogStore.storedVersion(of: data), version > IntakeLog.currentVersion {
            throw ImportError.newerVersion
        }
```

   et la validation devient :

```swift
        let valid = log.events.allSatisfy { event in
            let limit = event.isAggregate ? HydrationLimits.goal.upperBound * 2 : HydrationLimits.single.upperBound
            let factorIsValid = event.factor.map { $0.isFinite && DrinkCatalog.factorRange.contains($0) } ?? true
            return event.amountMl.isFinite && event.amountMl > 0 && event.amountMl <= limit && factorIsValid
        }
```

   Le commentaire de `readBackup` devient : « Lit une sauvegarde : le journal (v2 ou v3), ou l'ancien historique (`historyEntries.json`) pour restaurer une sauvegarde de la v1. Une sauvegarde d'une version plus récente est refusée. »

**`HydroBar/DataSettingsSection.swift`** et **`HydroBariOS/DataSettingsForm.swift`** : dans l'import, avant `catch DataPortability.ImportError.invalidAmounts`, ajouter la même clause (iOS : même forme que la clause voisine) :

```swift
        } catch DataPortability.ImportError.newerVersion {
            outcome = .failure(String(localized: "This backup comes from a newer version of HydroBar. Update HydroBar to restore it.",
                                      comment: "Import error: backup written by a newer version"))
```

Chaîne :

```bash
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings <<'EOF'
[{"key": "This backup comes from a newer version of HydroBar. Update HydroBar to restore it.", "comment": "Import error: backup written by a newer version",
  "de": "Diese Sicherung stammt aus einer neueren HydroBar-Version. Aktualisiere HydroBar, um sie wiederherzustellen.",
  "es": "Esta copia viene de una versión más reciente de HydroBar. Actualiza HydroBar para restaurarla.",
  "fr": "Cette sauvegarde vient d'une version plus récente de HydroBar. Mettez HydroBar à jour pour la restaurer.",
  "it": "Questo backup proviene da una versione più recente di HydroBar. Aggiorna HydroBar per ripristinarlo.",
  "ja": "このバックアップは新しいバージョンのHydroBarで作成されています。復元するにはHydroBarをアップデートしてください。",
  "nl": "Deze reservekopie komt van een nieuwere versie van HydroBar. Werk HydroBar bij om hem te herstellen.",
  "pt": "Este backup vem de uma versão mais recente do HydroBar. Atualize o HydroBar para restaurá-lo.",
  "zh-Hans": "此备份来自更新版本的 HydroBar。请更新 HydroBar 后再恢复。"}]
EOF
```

- [ ] **Step 4: Lancer les tests**

Run: TEST, COUNT, GUARDS, BUILD_IOS, BUILD_APPSTORE, LINT, STRINGS.
Expected: `TEST SUCCEEDED`, COUNT `"passedTests" : 300`, `"failedTests" : 0` ; les deux builds `BUILD SUCCEEDED` ; pas d'erreur de lint ; STRINGS sans sortie.

- [ ] **Step 5: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sync-boissons" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore src/HydroBar/HydroBarShared src/HydroBar/HydroBarTests \
  src/HydroBar/HydroBar/DataSettingsSection.swift src/HydroBar/HydroBariOS/DataSettingsForm.swift
git commit -m "Part comptée partout, store v3 (lecture seule, réception distante) et CSV volume_ml

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: Touches rapides typées, file du widget et Raccourcis

**Files:**
- Create: `src/HydroBar/HydroBarCore/QuickPreset.swift`
- Modify: `src/HydroBar/HydroBarCore/GoalPlanning.swift` (`PresetSuggestion`)
- Modify: `src/HydroBar/HydroBarCore/AppGroupStore.swift` (`PendingDrink`, instantané)
- Modify: `src/HydroBar/HydroBarCore/HydrationStore.swift` (`addPending` lit la boisson)
- Modify: `src/HydroBar/HydroBarShared/HydrationManager.swift`, `HydrationManager+Features.swift`, `HydrationManager+Notifications.swift`
- Create: `src/HydroBar/HydroBarShared/HydrationManager+Drinks.swift`
- Create: `src/HydroBar/HydroBarWidget/DrinkEntity.swift`
- Modify: `src/HydroBar/HydroBarWidget/AddWaterIntent.swift`, `AddWaterControl.swift`, `HydroBarWidget.swift`
- Modify (sites d'appel de `presetsMl`, liste au Step 5) : `HydroBarUI/OnboardingView.swift`, `HydroBarUI/OnboardingView+iOS.swift`, `HydroBarUI/PastDrinkForm.swift`, `HydroBarUI/PresetSuggestionBanner.swift`, `HydroBariOS/PresetKey.swift`, `HydroBariOS/TodayView.swift`, `HydroBariOS/HydrationSettingsForm.swift`, `HydroBariOS/HydroBariOSApp.swift`, `HydroBar/MainView.swift`, `HydroBar/HydroBarApp.swift`, `HydroBar/HydrationSettingsPage.swift`, `HydroBar/ShortcutsSettingsPage.swift`, `HydroBar/GlobalHotkeyManager.swift`, `HydroBar/DeepLinkRouter.swift`, `HydroBar/OnboardingWindowController.swift`, `HydroBarIntents/HydroBarIntents.swift`
- Modify: `src/HydroBar/HydroBarTests/HydrationStatsTests.swift` (3 tests de suggestion, nouvelle API)
- Create: `src/HydroBar/HydroBarTests/QuickPresetTests.swift`
- Modify: les deux `Localizable.xcstrings`

**Interfaces:**
- Consumes: `DrinkCatalog`, `DrinkKind` (Task 1), `HydrationStore.makeEvent`, `add(…drink:)`, `addPast(…drink:)` (Task 3).
- Produces:
  - `struct QuickPreset: Codable, Hashable { var ml: Double; var drinkID: String; var isWater: Bool; static func water(_:) }`
  - `enum QuickPresetStorage { key, legacyKey, defaults, decode(_:), legacyDecode(_:), encode(_:), load(quickRaw:legacyRaw:), resolvingArchived(_:custom:), hasStored(in:) }`
  - `PresetSuggestion.suggest(events:presets:[QuickPreset]now:dismissed:Set<String>calendar:) -> (preset: QuickPreset, replacingIndex: Int)?`, `PresetSuggestion.token(drinkID:ml:)`, `PresetSuggestion.dismissedTokens(_:)`
  - `PendingDrink.drinkID: String?`, `storedValue: [Any]`, `AppGroupStore.addPendingDrink(_:drinkID:at:)`
  - `struct SnapshotPreset: Codable, Equatable { ml, drinkID, name, symbol, tintHex, factor; isWater; static waterID; static func water(_:) }`, `struct SnapshotDrink: Codable, Equatable { id, name, symbol, tintHex, factor }`, `HydrationSnapshot.presets`, `.drinks`, `.widgetPresets`
  - `HydrationManager` : `quickPresetsRaw`, `hiddenDrinksRaw` (`@AppStorage`), `quickPresets`, `presetVolumesMl`, `addDrink(amount:drink:bottle:)`, `addPastDrink(amount:at:drink:)`, `add(_ preset:)`, `setPresetVolume(_:at:)`, `setPresetDrink(_:at:)`, `drink(withID:)`, `drinkName(_:)`, `presetTitle(_:)`, `hiddenDrinks`, `visibleDrinks`, `saveCustomDrink(_:)`, `archiveCustomDrink(id:)`, `migrateLegacyPresetsIfNeeded()`
  - `DrinkEntity: AppEntity`, `DrinkEntityQuery`, `AddWaterIntent(preset:)`, paramètre `drink: DrinkEntity?`, `func widgetTint(_ hex: UInt32) -> Color`

**Comportement :**
- La touche typée ajoute sa boisson. Le maintien pour remplir (iPhone), le ⌥-clic sur l'icône (Mac) et les actions des notifications ajoutent de l'eau (spec § 3.4, § 3.5). Le ⌥-clic ajoute la première touche, boisson comprise, comme aujourd'hui : c'est une touche.
- `LogWaterIntent` (« Ajouter de l'eau » de Raccourcis) reste de l'eau ; `LogPresetIntent` ajoute la touche telle qu'elle est (boisson comprise). Seul `AddWaterIntent` (widget, Centre de contrôle) gagne le paramètre « Boisson » demandé par la spec.

- [ ] **Step 1: Tests qui échouent**

`src/HydroBar/HydroBarTests/QuickPresetTests.swift` :

```swift
//
//  QuickPresetTests.swift
//  HydroBarTests
//
//  Touches typées (spec § 3.4) : migration de `presetsMl`, retour à l'eau
//  d'une boisson archivée, suggestions par boisson et volume, file du widget
//  avec `drinkID`, instantané du widget.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private let now = utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 12))!

private func drinks(_ ml: Double, _ drinkID: String?, count: Int) -> [IntakeEvent] {
    (0..<count).map { day in
        IntakeEvent(date: now.addingTimeInterval(-Double(day + 1) * 86_400), amountMl: ml,
                    drinkID: drinkID, factor: drinkID == nil ? nil : 0.8)
    }
}

private let waterPresets = [200.0, 500, 750].map(QuickPreset.water)

// MARK: - Stockage

@Test func legacyVolumesBecomeWaterPresets() {
    #expect(QuickPresetStorage.load(quickRaw: nil, legacyRaw: "[250, 330]")
            == [QuickPreset.water(250), QuickPreset.water(330)])
}

@Test func theNewKeyWinsOverTheLegacyOne() {
    let typed = [QuickPreset(ml: 250, drinkID: "coffee")]
    #expect(QuickPresetStorage.load(quickRaw: QuickPresetStorage.encode(typed), legacyRaw: "[500]") == typed)
}

@Test func invalidStorageFallsBackToDefaults() {
    #expect(QuickPresetStorage.load(quickRaw: "", legacyRaw: nil) == QuickPresetStorage.defaults)
    #expect(QuickPresetStorage.load(quickRaw: "[]", legacyRaw: "pas du json") == QuickPresetStorage.defaults)
    #expect(QuickPresetStorage.defaults == waterPresets)
}

@Test func aPresetOfAnArchivedOrUnknownDrinkGoesBackToWater() throws {
    var kombucha = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                      tint: DrinkPalette.amber, factor: 0.9, now: now))
    kombucha.archived = true
    let presets = [QuickPreset(ml: 330, drinkID: kombucha.id), QuickPreset(ml: 250, drinkID: "coffee"),
                   QuickPreset(ml: 400, drinkID: "gone")]
    #expect(QuickPresetStorage.resolvingArchived(presets, custom: [kombucha])
            == [.water(330), QuickPreset(ml: 250, drinkID: "coffee"), .water(400)])
}

@Test func storedPresetsAreDetectedUnderEitherKey() throws {
    let defaults = try #require(UserDefaults(suiteName: "QuickPresetTests-\(UUID().uuidString)"))
    #expect(!QuickPresetStorage.hasStored(in: defaults))
    defaults.set("[250]", forKey: QuickPresetStorage.legacyKey)
    #expect(QuickPresetStorage.hasStored(in: defaults))
}

// MARK: - Suggestions

@Test func suggestionsAreTypedByDrinkAndVolume() throws {
    let events = drinks(250, "coffee", count: 6) + drinks(500, nil, count: 4)
    let suggestion = try #require(PresetSuggestion.suggest(events: events, presets: waterPresets,
                                                           now: now, calendar: utc))
    #expect(suggestion.preset == QuickPreset(ml: 250, drinkID: "coffee"))
    #expect(suggestion.replacingIndex == 2)
}

@Test func aWaterPresetDoesNotCoverACoffeeOfTheSameVolume() {
    let events = drinks(500, "coffee", count: 6)
    let suggestion = PresetSuggestion.suggest(events: events, presets: waterPresets, now: now, calendar: utc)
    #expect(suggestion?.preset == QuickPreset(ml: 500, drinkID: "coffee"))
    #expect(PresetSuggestion.suggest(events: events, presets: [.water(200), QuickPreset(ml: 500, drinkID: "coffee")],
                                     now: now, calendar: utc) == nil)
}

@Test func dismissedTokensReadLegacyNumbersAsWater() {
    #expect(PresetSuggestion.dismissedTokens("330,coffee:250") == ["water:330", "coffee:250"])
    #expect(PresetSuggestion.suggest(events: drinks(330, nil, count: 6), presets: waterPresets, now: now,
                                     dismissed: PresetSuggestion.dismissedTokens("330"), calendar: utc) == nil)
}

// MARK: - File du widget

@Test func aPendingDrinkCarriesItsDrink() throws {
    let defaults = try #require(UserDefaults(suiteName: "QuickPresetTests-\(UUID().uuidString)"))
    let coffee = PendingDrink(date: now, amountMl: 250, drinkID: "coffee")
    defaults.set(coffee.storedValue, forKey: "value")
    #expect(PendingDrink(storedValue: defaults.object(forKey: "value")) == coffee)
    // L'ancien format, `[t, ml]`, reste de l'eau.
    defaults.set([now.timeIntervalSinceReferenceDate, 250.0], forKey: "legacy")
    #expect(PendingDrink(storedValue: defaults.object(forKey: "legacy"))?.drinkID == nil)
    #expect(PendingDrink(storedValue: [now.timeIntervalSinceReferenceDate, 250, 7] as [Any]) == nil)
}

@Test func aPendingCoffeeKeepsItsFactorInTheStore() throws {
    let store = HydrationStore(calendar: utc, now: { now })
    let event = try #require(store.addPending(PendingDrink(date: now, amountMl: 250, drinkID: "coffee"), goalMl: 2000))
    #expect(event.factor == 0.8)
    #expect(store.todayTotal == 200)
}

// MARK: - Instantané du widget

@Test func snapshotPresetsCarryTheirDrinkAndOldSnapshotsStillDecode() throws {
    #expect(SnapshotPreset.waterID == DrinkCatalog.waterID)
    let coffee = SnapshotPreset(ml: 250, drinkID: "coffee", name: "Coffee", symbol: "mug.fill",
                                tintHex: 0xa9744f, factor: 0.8)
    let typed = HydrationSnapshot(currentMl: 0, targetMl: 2000, unit: "ml", lastUpdated: now, weekHistory: [],
                                  presetsMl: [250], presets: [coffee], drinks: nil)
    #expect(typed.widgetPresets == [coffee])
    #expect(typed.asOf(now.addingTimeInterval(86_400), calendar: utc).presets == [coffee])

    let legacy = #"{"currentMl":500,"targetMl":2000,"unit":"ml","lastUpdated":0,"weekHistory":[],"presetsMl":[330]}"#
    let decoded = try JSONDecoder().decode(HydrationSnapshot.self, from: Data(legacy.utf8))
    #expect(decoded.widgetPresets == [.water(330)])
}
```

Adapter les trois tests de suggestion de `HydrationStatsTests.swift` (lignes 194 à 211) à la nouvelle API, sans changer ce qu'ils vérifient :

```swift
private let waterPresets = [200.0, 500, 750].map(QuickPreset.water)

@Test func suggestsAFrequentAmountThatIsNotAPreset() throws {
    let events = glasses(330, count: 6) + glasses(500, count: 4)
    let suggestion = try #require(PresetSuggestion.suggest(events: events, presets: waterPresets, now: now, calendar: utc))
    #expect(suggestion.preset == .water(330))
    #expect(suggestion.replacingIndex == 2)   // 750 jamais utilisé ; à égalité avec 200, le dernier
}

@Test func doesNotSuggestRareAmountsOrExistingPresets() {
    #expect(PresetSuggestion.suggest(events: glasses(330, count: 4), presets: waterPresets, now: now, calendar: utc) == nil)
    #expect(PresetSuggestion.suggest(events: glasses(505, count: 9), presets: waterPresets, now: now, calendar: utc) == nil)
}

@Test func remembersADismissedSuggestion() {
    let events = glasses(330, count: 6)
    #expect(PresetSuggestion.suggest(events: events, presets: waterPresets, now: now,
                                     dismissed: ["water:330"], calendar: utc) == nil)
}
```

- [ ] **Step 2: Lancer les tests, vérifier l'échec**

Run: TEST_ONE `QuickPresetTests`
Expected: échec de compilation (`QuickPreset`, `SnapshotPreset` inconnus).

- [ ] **Step 3: Implémenter le Core**

`src/HydroBar/HydroBarCore/QuickPreset.swift` :

```swift
//
//  QuickPreset.swift
//  HydroBar
//
//  Touches rapides typées (spec § 3.4) : « boisson + volume », eau par
//  défaut. La clé `quickPresets` (JSON) remplace `presetsMl` ([Double]),
//  qui est lue une fois puis laissée en place pour pouvoir revenir en arrière.
//

import Foundation

struct QuickPreset: Codable, Hashable {
    var ml: Double
    var drinkID: String

    var isWater: Bool { drinkID == DrinkCatalog.waterID }

    static func water(_ ml: Double) -> QuickPreset {
        QuickPreset(ml: ml, drinkID: DrinkCatalog.waterID)
    }
}

enum QuickPresetStorage {
    static let key = "quickPresets"
    /// Ancien format : volumes d'eau en ml.
    static let legacyKey = "presetsMl"
    static let defaults: [QuickPreset] = [200, 500, 750].map(QuickPreset.water)

    /// `nil` pour une valeur absente, illisible ou vide.
    static func decode(_ raw: String?) -> [QuickPreset]? {
        guard let data = raw?.data(using: .utf8),
              let presets = try? JSONDecoder().decode([QuickPreset].self, from: data)
        else { return nil }
        let valid = presets.filter { $0.ml.isFinite && $0.ml > 0 }
        return valid.isEmpty ? nil : valid
    }

    /// Lit l'ancienne clé : chaque volume devient une touche d'eau.
    static func legacyDecode(_ raw: String?) -> [QuickPreset]? {
        guard let data = raw?.data(using: .utf8),
              let values = try? JSONDecoder().decode([Double].self, from: data)
        else { return nil }
        let valid = values.filter { $0.isFinite && $0 > 0 }
        return valid.isEmpty ? nil : valid.map(QuickPreset.water)
    }

    /// JSON à clés triées : la synchro compare des valeurs JSON, elles doivent
    /// être identiques d'un appareil à l'autre.
    static func encode(_ presets: [QuickPreset]) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(presets), let raw = String(data: data, encoding: .utf8) else { return "[]" }
        return raw
    }

    /// La nouvelle clé, sinon l'ancienne, sinon les valeurs par défaut.
    static func load(quickRaw: String?, legacyRaw: String?) -> [QuickPreset] {
        decode(quickRaw) ?? legacyDecode(legacyRaw) ?? defaults
    }

    /// Une touche dont la boisson perso est archivée ou inconnue revient à
    /// l'eau, au même volume (spec § 3.2).
    static func resolvingArchived(_ presets: [QuickPreset], custom: [DrinkKind]) -> [QuickPreset] {
        presets.map { preset in
            if DrinkCatalog.builtIn(preset.drinkID) != nil { return preset }
            if let drink = custom.first(where: { $0.id == preset.drinkID }), !drink.archived { return preset }
            return .water(preset.ml)
        }
    }

    /// Des touches ont-elles déjà été réglées (accueil à ne pas imposer) ?
    static func hasStored(in defaults: UserDefaults) -> Bool {
        defaults.object(forKey: key) != nil || defaults.object(forKey: legacyKey) != nil
    }
}
```

`src/HydroBar/HydroBarCore/GoalPlanning.swift` — remplacer `static func suggest(…)` de `PresetSuggestion` (garder `minimumOccurrences`) par :

```swift
    /// Jeton d'une suggestion refusée : « drinkID:ml ».
    static func token(drinkID: String, ml: Double) -> String {
        "\(drinkID):\(Int(ml.rounded()))"
    }

    /// Lit la liste des refus (séparés par des virgules). Un nombre seul,
    /// écrit avant les boissons, est un volume d'eau.
    static func dismissedTokens(_ raw: String) -> Set<String> {
        Set(raw.split(separator: ",").compactMap { part -> String? in
            let text = part.trimmingCharacters(in: .whitespaces)
            if text.contains(":") { return text }
            return Double(text).map { token(drinkID: DrinkCatalog.waterID, ml: $0) }
        })
    }

    /// Boisson et volume saisis souvent (volume arrondi à 10 ml) qui ne
    /// correspondent à aucune touche, et la touche la moins utilisée qu'ils
    /// pourraient remplacer. Une touche ne couvre que sa propre boisson.
    ///
    /// Les totaux repris de la v1 sont ignorés : ce ne sont pas des prises.
    static func suggest(events: [IntakeEvent],
                        presets: [QuickPreset],
                        now: Date,
                        dismissed: Set<String> = [],
                        calendar: Calendar = .current) -> (preset: QuickPreset, replacingIndex: Int)? {
        guard !presets.isEmpty,
              let windowStart = calendar.date(byAdding: .day, value: -30, to: now)
        else { return nil }

        let recent = events.filter { !$0.isAggregate && $0.date >= windowStart && $0.date <= now }
        func drinkID(of event: IntakeEvent) -> String { event.drinkID ?? DrinkCatalog.waterID }
        func covers(_ preset: QuickPreset, drinkID: String, amount: Double) -> Bool {
            preset.drinkID == drinkID && abs(preset.ml - amount) <= max(preset.ml * 0.05, 5)
        }

        var counts: [QuickPreset: Int] = [:]
        for event in recent {
            counts[QuickPreset(ml: (event.amountMl / 10).rounded() * 10, drinkID: drinkID(of: event)), default: 0] += 1
        }

        guard let best = counts
            .filter({ candidate in
                !presets.contains { covers($0, drinkID: candidate.key.drinkID, amount: candidate.key.ml) }
                    && !dismissed.contains(token(drinkID: candidate.key.drinkID, ml: candidate.key.ml))
            })
            .max(by: { ($0.value, $0.key.ml, $0.key.drinkID) < ($1.value, $1.key.ml, $1.key.drinkID) }),
              best.value >= minimumOccurrences
        else { return nil }

        // La touche la moins utilisée ; à égalité, la dernière.
        let usage = presets.map { preset in
            recent.filter { covers(preset, drinkID: drinkID(of: $0), amount: $0.amountMl) }.count
        }
        guard let fewest = usage.min(),
              let replacing = usage.lastIndex(of: fewest),
              fewest < best.value
        else { return nil }
        return (best.key, replacing)
    }
```

`src/HydroBar/HydroBarCore/AppGroupStore.swift` :

1. Dans `HydrationSnapshot`, après `var presetsMl: [Double]?` :

```swift
    /// Touches typées, dans l'ordre de l'app. Absent des instantanés d'avant
    /// les boissons : `widgetPresets` retombe alors sur `presetsMl`.
    var presets: [SnapshotPreset]?
    /// Boissons proposées à Raccourcis : les visibles, et celles des touches.
    var drinks: [SnapshotDrink]?
```

   après `widgetPresetsMl` :

```swift
    /// Les trois touches du widget, avec leur boisson.
    var widgetPresets: [SnapshotPreset] {
        let typed = (presets ?? []).filter { $0.ml > 0 }
        return typed.isEmpty ? widgetPresetsMl.map(SnapshotPreset.water) : Array(typed.prefix(3))
    }
```

   et dans `asOf`, l'instantané reconstruit reçoit aussi `presets: presets, drinks: drinks`.

2. Après `struct HistoryEntrySnapshot`, ajouter :

```swift
/// Une boisson telle que le widget l'affiche. Ce fichier est compilé seul dans
/// les widgets : il ne connaît ni `DrinkKind` ni `DrinkPalette`, d'où la
/// teinte en RGB et le nom déjà traduit.
struct SnapshotDrink: Codable, Equatable {
    let id: String
    let name: String
    let symbol: String
    let tintHex: UInt32
    let factor: Double
}

/// Une touche du widget : volume et boisson.
struct SnapshotPreset: Codable, Equatable {
    /// Même valeur que `DrinkCatalog.waterID` (vérifié par un test).
    static let waterID = "water"

    let ml: Double
    let drinkID: String
    let name: String
    let symbol: String
    let tintHex: UInt32
    let factor: Double

    var isWater: Bool { drinkID == Self.waterID }

    static func water(_ ml: Double) -> SnapshotPreset {
        SnapshotPreset(ml: ml, drinkID: waterID, name: "", symbol: "drop.fill", tintHex: 0x0a84ff, factor: 1)
    }
}
```

3. `addPendingDrink` :

```swift
    static func addPendingDrink(_ ml: Double, drinkID: String? = nil, at date: Date = Date()) {
        PendingDrinkQueue(defaults: defaults).enqueue(PendingDrink(date: date, amountMl: ml, drinkID: drinkID))
    }
```

4. `PendingDrink` devient :

```swift
struct PendingDrink: Equatable {
    let date: Date
    let amountMl: Double
    /// Boisson de la touche, `nil` pour l'eau.
    let drinkID: String?

    /// Valeur stockée : `[date en secondes depuis 2001, ml]` pour l'eau, et
    /// `[date, ml, drinkID]` sinon. Un tableau de deux nombres, écrit par un
    /// widget d'avant les boissons, reste lu comme de l'eau.
    var storedValue: [Any] {
        let base: [Any] = [date.timeIntervalSinceReferenceDate, amountMl]
        return drinkID.map { base + [$0] } ?? base
    }

    init(date: Date, amountMl: Double, drinkID: String? = nil) {
        self.date = date
        self.amountMl = amountMl
        self.drinkID = drinkID
    }

    /// `nil` pour une valeur illisible ou une quantité invalide.
    init?(storedValue: Any?) {
        guard let values = storedValue as? [Any], values.count == 2 || values.count == 3,
              let time = (values[0] as? NSNumber)?.doubleValue,
              let ml = (values[1] as? NSNumber)?.doubleValue,
              time.isFinite, ml.isFinite, ml > 0
        else { return nil }
        var drinkID: String?
        if values.count == 3 {
            guard let id = values[2] as? String, !id.isEmpty else { return nil }
            drinkID = id
        }
        self.init(date: Date(timeIntervalSinceReferenceDate: time), amountMl: ml, drinkID: drinkID)
    }
}
```

`src/HydroBar/HydroBarCore/HydrationStore.swift`, `addPending` : la prise prend sa boisson.

```swift
        let kind = DrinkCatalog.resolve(drink.drinkID, custom: log.customDrinks)
        let event = Self.makeEvent(amountMl: drink.amountMl, date: date, drink: kind)
```

- [ ] **Step 4: Implémenter le manager**

`src/HydroBar/HydroBarShared/HydrationManager.swift` :

0. Les extensions des autres fichiers en ont besoin : retirer `private` de `publishJournal()` (l. 346) et de `syncToAppGroup()` (l. 1211). Les commentaires ne changent pas.
1. Supprimer `enum PresetStorage` (lignes 36 à 53) : `QuickPresetStorage.legacyDecode` le remplace.
2. Remplacer la ligne `@AppStorage("presetsMl") private var storedPresetsMlRaw: …` par :

```swift
    /// Touches rapides typées, JSON de `[QuickPreset]`. Vide tant que l'ancienne
    /// clé `presetsMl` fait foi (`migrateLegacyPresetsIfNeeded`).
    @AppStorage(QuickPresetStorage.key) var quickPresetsRaw: String = ""
    /// Boissons intégrées masquées, JSON de `[String]`.
    @AppStorage("hiddenDrinks") var hiddenDrinksRaw: String = ""
```

3. Remplacer `var presetsMl: [Double] { … }` par :

```swift
    /// Les touches rapides. Une touche dont la boisson perso est archivée
    /// revient à l'eau.
    var quickPresets: [QuickPreset] {
        get {
            QuickPresetStorage.resolvingArchived(
                QuickPresetStorage.load(quickRaw: quickPresetsRaw,
                                        legacyRaw: UserDefaults.standard.string(forKey: QuickPresetStorage.legacyKey)),
                custom: log.customDrinks)
        }
        set {
            objectWillChange.send()
            quickPresetsRaw = QuickPresetStorage.encode(newValue)
            // Les boutons des notifications et le widget affichent les touches.
            refreshNotificationCategories()
            syncToAppGroup()
        }
    }

    /// Volumes des touches, pour les écrans qui ne montrent que des quantités
    /// (accueil, notifications).
    var presetVolumesMl: [Double] { quickPresets.map(\.ml) }
```

4. Dans `init`, juste après `loadLog()` : `migrateLegacyPresetsIfNeeded()`.
5. `addWater(amount:bottle:)` devient une enveloppe de `addDrink` ; le corps actuel passe dans `addDrink`, avec `journal.add(amountMl: amount, bottle: bottle, drink: drink, goalMl: targetMl)` :

```swift
    /// Ajoute de l'eau, en ml. `bottle` : numéro de la gourde du jour, en mode gourde.
    func addWater(amount: Double, bottle: Int? = nil) {
        addDrink(amount: amount, drink: DrinkCatalog.water, bottle: bottle)
    }

    /// Ajoute une prise de `drink`, en ml de volume bu.
    func addDrink(amount: Double, drink: DrinkKind, bottle: Int? = nil) {
        // Un verre bu après minuit appartient à la nouvelle journée.
        rollOverIfNewDay()
        // Total du journal, sans l'appui « Hold to Add » en cours que
        // `currentMl` inclut (AUDIT § R3-15).
        let previousTotal = journal.todayTotal
        guard journal.add(amountMl: amount, bottle: bottle, drink: drink, goalMl: targetMl) != nil else { return }
        publishJournal()

        updateLastWaterAddedDate()
        showReminderBadge = false
        clearDeliveredReminders()
        // Replanifier les rappels à partir de cette prise.
        scheduleNotifications()
        celebrateIfGoalJustReached(previousTotal: previousTotal)
        syncToAppGroup()
        intakeAdded.send(amount)
    }
```

6. `addPastDrink(amount:at:)` devient `func addPastDrink(amount: Double, at date: Date, drink: DrinkKind = DrinkCatalog.water)` et appelle `journal.addPast(amountMl: amount, at: date, drink: drink, goalMl: targetMl)`.
7. `writeWidgetSnapshot()` :

```swift
    private func writeWidgetSnapshot() {
        let presets = quickPresets
        AppGroupStore.write(HydrationSnapshot(
            currentMl: currentMl,
            targetMl: targetMl,
            unit: selectedUnit.rawValue,
            lastUpdated: Date(),
            weekHistory: getLast7DaysSnapshotsForWidget(),
            presetsMl: presets.map(\.ml),
            presets: presets.map(snapshotPreset),
            drinks: snapshotDrinks
        ))
        WidgetCenter.shared.reloadTimelines(ofKind: "HydroBarWidget")
    }
```

`src/HydroBar/HydroBarShared/HydrationManager+Drinks.swift` :

```swift
//
//  HydrationManager+Drinks.swift
//  HydroBar
//
//  Boissons et touches typées (spec § 3) : la logique vit ici, les réglages
//  (@AppStorage) restent dans la classe.
//

import Foundation

extension HydrationManager {

    // MARK: - Boissons

    /// Boissons perso, archivées comprises.
    var customDrinks: [DrinkKind] { log.customDrinks }

    /// Boissons intégrées masquées. L'eau ne se masque pas.
    var hiddenDrinks: Set<String> {
        get {
            guard let data = hiddenDrinksRaw.data(using: .utf8),
                  let ids = try? JSONDecoder().decode([String].self, from: data)
            else { return [] }
            return Set(ids).subtracting([DrinkCatalog.waterID])
        }
        set {
            objectWillChange.send()
            let ids = newValue.subtracting([DrinkCatalog.waterID]).sorted()
            hiddenDrinksRaw = (try? String(data: JSONEncoder().encode(ids), encoding: .utf8)) ?? "[]"
            syncToAppGroup()
        }
    }

    /// Les pastilles : intégrées non masquées, puis perso non archivées.
    var visibleDrinks: [DrinkKind] {
        DrinkCatalog.visible(custom: log.customDrinks, hidden: hiddenDrinks)
    }

    /// La liste complète du choix « Toutes… ».
    var selectableDrinks: [DrinkKind] {
        DrinkCatalog.selectable(custom: log.customDrinks)
    }

    func drink(withID id: String?) -> DrinkKind {
        DrinkCatalog.resolve(id, custom: log.customDrinks)
    }

    func drinkName(_ drink: DrinkKind) -> String {
        DrinkCatalog.displayName(drink)
    }

    /// Crée ou modifie une boisson perso.
    @discardableResult
    func saveCustomDrink(_ drink: DrinkKind) -> DrinkKind? {
        guard let saved = journal.saveCustomDrink(drink) else { return nil }
        publishJournal()
        syncToAppGroup()
        return saved
    }

    /// Archive une boisson perso. Les touches qui la portaient reviennent à
    /// l'eau, au même volume, et c'est écrit.
    func archiveCustomDrink(id: String) {
        guard journal.archiveCustomDrink(id: id) != nil else { return }
        publishJournal()
        quickPresets = quickPresets
    }

    // MARK: - Touches typées

    /// Ajoute la boisson d'une touche.
    func add(_ preset: QuickPreset) {
        addDrink(amount: preset.ml, drink: drink(withID: preset.drinkID))
    }

    func setPresetVolume(_ ml: Double, at index: Int) {
        var presets = quickPresets
        guard presets.indices.contains(index), ml.isFinite, ml > 0 else { return }
        presets[index].ml = ml
        quickPresets = presets
    }

    func setPresetDrink(_ drinkID: String, at index: Int) {
        var presets = quickPresets
        guard presets.indices.contains(index) else { return }
        presets[index].drinkID = drinkID
        quickPresets = presets
    }

    /// « 25 cl » pour l'eau, « 25 cl de café » sinon.
    func presetTitle(_ preset: QuickPreset) -> String {
        let amount = displayValue(for: preset.ml)
        guard !preset.isWater else { return amount }
        return String(format: String(localized: "%1$@ of %2$@",
                                     comment: "An amount of a drink: the amount, then the drink name"),
                      amount, drinkName(drink(withID: preset.drinkID)))
    }

    /// Recopie une fois les anciens volumes (`presetsMl`) en touches d'eau,
    /// sans toucher à l'ancienne clé.
    func migrateLegacyPresetsIfNeeded() {
        guard quickPresetsRaw.isEmpty,
              let legacy = QuickPresetStorage.legacyDecode(UserDefaults.standard.string(forKey: QuickPresetStorage.legacyKey))
        else { return }
        quickPresetsRaw = QuickPresetStorage.encode(legacy)
    }

    // MARK: - Instantané du widget

    func snapshotPreset(_ preset: QuickPreset) -> SnapshotPreset {
        let drink = drink(withID: preset.drinkID)
        return SnapshotPreset(ml: preset.ml, drinkID: drink.id, name: drinkName(drink), symbol: drink.symbol,
                              tintHex: DrinkPalette.tint(at: drink.tint).hex, factor: drink.factor)
    }

    /// Boissons visibles, puis celles des touches qui seraient masquées.
    var snapshotDrinks: [SnapshotDrink] {
        var drinks = visibleDrinks
        for preset in quickPresets where !drinks.contains(where: { $0.id == preset.drinkID }) {
            drinks.append(drink(withID: preset.drinkID))
        }
        return drinks.map { drink in
            SnapshotDrink(id: drink.id, name: drinkName(drink), symbol: drink.symbol,
                          tintHex: DrinkPalette.tint(at: drink.tint).hex, factor: drink.factor)
        }
    }
}
```

`src/HydroBar/HydroBarShared/HydrationManager+Features.swift`, section « Preset suggéré » :

```swift
    private var dismissedSuggestions: Set<String> {
        PresetSuggestion.dismissedTokens(dismissedSuggestionsRaw)
    }

    var presetSuggestion: (preset: QuickPreset, replacingIndex: Int)? {
        PresetSuggestion.suggest(events: log.events, presets: quickPresets, now: Date(),
                                 dismissed: dismissedSuggestions)
    }

    func acceptPresetSuggestion() {
        guard let suggestion = presetSuggestion else { return }
        var presets = quickPresets
        presets[suggestion.replacingIndex] = suggestion.preset
        quickPresets = presets
    }

    func dismissPresetSuggestion() {
        guard let suggestion = presetSuggestion else { return }
        objectWillChange.send()
        let token = PresetSuggestion.token(drinkID: suggestion.preset.drinkID, ml: suggestion.preset.ml)
        dismissedSuggestionsRaw = dismissedSuggestions.union([token]).sorted().joined(separator: ",")
    }
```

`src/HydroBar/HydroBarShared/HydrationManager+Notifications.swift` (les actions ajoutent de l'eau, spec § 3.5) : `presetsMl` devient `presetVolumesMl` aux lignes 47, 101, 104 et 106.

- [ ] **Step 5: Sites d'appel**

Après le Step 4, le compilateur signale chaque usage restant de `presetsMl` (BUILD_IOS puis BUILD_APPSTORE). Les remplacements :

| Fichier | Remplacement |
|---|---|
| `HydroBarUI/OnboardingView.swift` l. 133 | `ForEach(Array(manager.presetVolumesMl.enumerated()), id: \.offset)` |
| `HydroBarUI/OnboardingView.swift` `updatePreset(at:displayValue:)` | corps : `manager.setPresetVolume(manager.mlValue(from: displayValue), at: index)` |
| `HydroBarUI/OnboardingView+iOS.swift` l. 309, 383, 393 | `manager.presetsMl` → `manager.presetVolumesMl` |
| `HydroBarUI/PastDrinkForm.swift` l. 92 et 149 | `let preset = manager.quickPresets.first?.ml ?? 250` |
| `HydroBarUI/PresetSuggestionBanner.swift` | voir ci-dessous |
| `HydroBariOS/PresetKey.swift` | voir ci-dessous |
| `HydroBariOS/TodayView.swift` l. 262 | `ForEach(Array(manager.quickPresets.enumerated()), id: \.offset) { _, preset in PresetKey(manager: manager, preset: preset) { origin in launchDrop(from: origin) } }` |
| `HydroBariOS/HydrationSettingsForm.swift` l. 48–51 | `ForEach(manager.presetVolumesMl.indices, id: \.self)` et `valueMl: manager.presetVolumesMl[index]` ; `updatePreset(at:ml:)` : corps `manager.setPresetVolume(ml, at: index)` |
| `HydroBariOS/HydroBariOSApp.swift` l. 65 | `hasStoredPresets: QuickPresetStorage.hasStored(in: .standard))` |
| `HydroBar/OnboardingWindowController.swift` l. 32 | `hasStoredPresets: QuickPresetStorage.hasStored(in: defaults))` |
| `HydroBar/MainView.swift` l. 240 | voir ci-dessous |
| `HydroBar/HydroBarApp.swift` l. 441–442 | `if let first = manager.quickPresets.first { manager.add(first)` |
| `HydroBar/HydroBarApp.swift` l. 473 et 555 | `HydrationManager.shared.quickPresets.indices.map { HotkeyAction.preset($0) }` |
| `HydroBar/HydroBarApp.swift` l. 498–500 | `for (index, preset) in manager.quickPresets.enumerated()` ; titre `String(format: …"Add %@"…, manager.presetTitle(preset))` |
| `HydroBar/HydroBarApp.swift` l. 598–599 | `guard manager.quickPresets.indices.contains(sender.tag) else { return }` puis `manager.add(manager.quickPresets[sender.tag])` |
| `HydroBar/HydrationSettingsPage.swift` l. 77 | `ForEach(Array(manager.presetVolumesMl.enumerated()), id: \.offset)` ; `updatePreset(at:ml:)` : corps `manager.setPresetVolume(ml, at: index)` |
| `HydroBar/ShortcutsSettingsPage.swift` l. 34 | `ForEach(Array(manager.quickPresets.indices), id: \.self)` |
| `HydroBar/GlobalHotkeyManager.swift` l. 412–413 | `guard manager.quickPresets.indices.contains(index) else { return }` puis `manager.add(manager.quickPresets[index])` |
| `HydroBar/DeepLinkRouter.swift` l. 152–155 | `let presets = manager.quickPresets` ; `manager.add(presets[index])` ; `return presets[index].ml` |
| `HydroBarIntents/HydroBarIntents.swift` l. 130–134 | `let presets = manager.quickPresets` ; `manager.add(presets[preset - 1])` |

`HydroBarUI/PresetSuggestionBanner.swift`, le corps du `if` :

```swift
        if let suggestion = manager.presetSuggestion,
           manager.quickPresets.indices.contains(suggestion.replacingIndex) {
            VStack(alignment: .leading, spacing: 6) {
                Label {
                    Text(String(format: String(localized: "You often log %@. Make it a preset?",
                                               comment: "Preset suggestion; %@ is an amount"),
                                manager.presetTitle(suggestion.preset)))
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "sparkles")
                        .foregroundColor(Theme.water)
                }
                .font(Theme.Font.callout)

                HStack(spacing: 8) {
                    Button(String(format: String(localized: "Replace %@", comment: "Preset suggestion: replace this preset; %@ is an amount"),
                                  manager.presetTitle(manager.quickPresets[suggestion.replacingIndex]))) {
                        manager.acceptPresetSuggestion()
                    }
```

(le reste du fichier ne change pas).

`HydroBariOS/PresetKey.swift` : `let amountMl: Double` devient `let preset: QuickPreset` ; l'initialiseur devient `init(manager: HydrationManager, preset: QuickPreset, onAdd: @escaping (CGPoint) -> Void)` ; dans `body`, `let amount = manager.displayValue(for: preset.ml)`, l'action appelle `manager.add(preset)` et le libellé VoiceOver devient `String(format: …"Add %@"…, manager.presetTitle(preset))`. Le rendu ne change pas (l'icône arrive à la Task 5).

`HydroBar/MainView.swift`, la grille des touches :

```swift
                ForEach(Array(manager.quickPresets.enumerated()), id: \.offset) { _, preset in
                    Button(action: {
                        manager.add(preset)
                    }) {
                        Text(verbatim: manager.displayValue(for: preset.ml))
                            .font(Theme.Font.bodyMedium)
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .modifier(PresetSurface())
                    }
                    .buttonStyle(.plain)
                    // « Ajouter 25 cl » plutôt que « 25 cl » seul.
                    .accessibilityLabel(String(format: String(localized: "Add %@", comment: "Context menu item; %@ is an amount"),
                                               manager.presetTitle(preset)))
                }
```

- [ ] **Step 6: Widget et Raccourcis**

`src/HydroBar/HydroBarWidget/DrinkEntity.swift` :

```swift
// DrinkEntity.swift
// Target Membership: les deux widgets (dossier HydroBarWidget)
//
// Le paramètre « Boisson » d'AddWaterIntent (spec § 3.5). Le widget ne voit
// pas le journal : il lit les boissons dans l'instantané écrit par l'app.

import AppIntents
import SwiftUI

struct DrinkEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Drink"
    static var defaultQuery = DrinkEntityQuery()

    let id: String
    let name: String
    let symbol: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", image: .init(systemName: symbol))
    }

    init(id: String, name: String, symbol: String) {
        self.id = id
        self.name = name
        self.symbol = symbol
    }

    init(_ drink: SnapshotDrink) {
        self.init(id: drink.id, name: drink.name, symbol: drink.symbol)
    }
}

struct DrinkEntityQuery: EntityQuery {
    func entities(for identifiers: [DrinkEntity.ID]) async throws -> [DrinkEntity] {
        Self.all().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [DrinkEntity] {
        Self.all()
    }

    static func all() -> [DrinkEntity] {
        (AppGroupStore.read().drinks ?? []).map(DrinkEntity.init)
    }
}

/// Teinte d'une boisson à partir de sa valeur RGB.
func widgetTint(_ hex: UInt32) -> Color {
    Color(.sRGB,
          red: Double((hex >> 16) & 0xff) / 255,
          green: Double((hex >> 8) & 0xff) / 255,
          blue: Double(hex & 0xff) / 255)
}
```

`src/HydroBar/HydroBarWidget/AddWaterIntent.swift` :

```swift
// AddWaterIntent.swift
// Target Membership: HydroBarWidget ONLY

import AppIntents
import Foundation

struct AddWaterIntent: AppIntent {
    static var title: LocalizedStringResource = "Add Water"
    static var description = IntentDescription("Add water from the HydroBar widget")

    @Parameter(title: "Amount (ml)")
    var amountMl: Double

    /// Facultatif : sans boisson, c'est de l'eau.
    @Parameter(title: "Drink")
    var drink: DrinkEntity?

    init() { self.amountMl = 0 }
    init(amountMl: Double) { self.amountMl = amountMl }

    /// La touche d'un widget : son volume et sa boisson.
    init(preset: SnapshotPreset) {
        self.amountMl = preset.ml
        self.drink = preset.isWater ? nil : DrinkEntity(id: preset.drinkID, name: preset.name, symbol: preset.symbol)
    }

    func perform() async throws -> some IntentResult {
        guard amountMl > 0 else { return .result() }
        let now = Date()
        // asOf : un verre ajouté après minuit ne s'additionne pas au total d'hier.
        let current = AppGroupStore.read().asOf(now)
        // L'anneau montre la part comptée, comme l'app.
        let factor = drink.flatMap { chosen in current.drinks?.first { $0.id == chosen.id }?.factor } ?? 1
        let updated = HydrationSnapshot(
            currentMl: current.currentMl + amountMl * factor,
            targetMl: current.targetMl,
            unit: current.unit,
            lastUpdated: now,
            weekHistory: current.weekHistory,
            presetsMl: current.presetsMl,
            presets: current.presets,
            drinks: current.drinks
        )
        AppGroupStore.write(updated)
        // L'heure du tap voyage avec la prise : l'app peut ne l'appliquer que
        // des heures plus tard (iPhone suspendu).
        AppGroupStore.addPendingDrink(amountMl, drinkID: drink?.id, at: now)
        AppGroupStore.postWidgetDidAddWater()
        return .result()
    }
}
```

`src/HydroBar/HydroBarWidget/AddWaterControl.swift` : la commande prend la première touche avec sa boisson.

```swift
            let snapshot = AppGroupStore.read()
            let preset = snapshot.widgetPresets.first ?? .water(HydrationSnapshot.defaultPresetsMl[0])
            let unit = AppUnit(rawValue: snapshot.unit) ?? .cl
            ControlWidgetButton(action: AddWaterIntent(preset: preset)) {
                Label("+" + unit.format(ml: preset.ml), systemImage: preset.symbol)
            }
```

`src/HydroBar/HydroBarWidget/HydroBarWidget.swift` — les quatre rangées de touches parcourent `widgetPresets` par position (deux touches peuvent avoir le même volume) et montrent l'icône d'une touche typée :

- Mac, petit widget (l. 113) et moyen (l. 202), remplacer la boucle et le bouton par :

```swift
                ForEach(Array(entry.snapshot.widgetPresets.enumerated()), id: \.offset) { _, preset in
                    Button(intent: AddWaterIntent(preset: preset)) {
                        HStack(spacing: 2) {
                            if !preset.isWater {
                                Image(systemName: preset.symbol)
                                    .foregroundStyle(widgetTint(preset.tintHex))
                            }
                            Text("+\(formatMl(preset.ml, unit: unit))")
                        }
```

  (le reste de la chaîne de modificateurs du `Text` actuel s'applique au `HStack` : police, `lineLimit`, `minimumScaleFactor`, cadre, fond).
- iPhone, `WidgetPresetButton` : `let ml: Double` devient `let preset: SnapshotPreset`, le bouton devient `Button(intent: AddWaterIntent(preset: preset))`, et le libellé :

```swift
            HStack(spacing: 3) {
                if !preset.isWater {
                    Image(systemName: preset.symbol)
                        .foregroundStyle(widgetTint(preset.tintHex))
                }
                Text(verbatim: "+\(formatMl(preset.ml, unit: unit))")
            }
```

  avec les mêmes modificateurs qu'avant sur le `HStack`. Petit widget (l. 314) : `if let preset = snapshot.widgetPresets.first { WidgetPresetButton(preset: preset, unit: snapshot.unit, fontSize: 12, height: 32) }`. Moyen (l. 382) : `ForEach(Array(snapshot.widgetPresets.enumerated()), id: \.offset) { _, preset in WidgetPresetButton(preset: preset, unit: snapshot.unit, fontSize: 12, height: 28) }`.

- [ ] **Step 7: Chaînes**

```bash
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings <<'EOF'
[{"key": "%1$@ of %2$@", "comment": "An amount of a drink: the amount, then the drink name",
  "de": "%1$@ %2$@", "es": "%1$@ de %2$@", "fr": "%1$@ de %2$@", "it": "%1$@ di %2$@",
  "ja": "%2$@ %1$@", "nl": "%1$@ %2$@", "pt": "%1$@ de %2$@", "zh-Hans": "%2$@ %1$@"}]
EOF
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarWidget/Localizable.xcstrings <<'EOF'
[{"key": "Drink", "comment": "Shortcuts parameter: the drink type",
  "de": "Getränk", "es": "Bebida", "fr": "Boisson", "it": "Bevanda",
  "ja": "飲み物", "nl": "Drankje", "pt": "Bebida", "zh-Hans": "饮品"}]
EOF
```

- [ ] **Step 8: Lancer les tests et les builds**

Run: TEST, COUNT, GUARDS, BUILD_IOS, BUILD_APPSTORE, LINT, STRINGS. Puis `grep -rn "presetsMl" src/HydroBar --include='*.swift' | grep -v HydroBarTests`.
Expected: `TEST SUCCEEDED`, COUNT `"passedTests" : 311`, `"failedTests" : 0` ; builds `BUILD SUCCEEDED` ; le `grep` ne trouve plus que `AppGroupStore.swift` (champ de compatibilité de l'instantané), `AddWaterIntent.swift` (`presetsMl: current.presetsMl`), `QuickPreset.swift` (`legacyKey`) et `HydrationManager.swift` (`presetsMl: presets.map(\.ml)`).

Contrôle au simulateur (régression visuelle) : SIM, SHOT `today` ; l'écran Aujourd'hui garde ses trois touches d'eau, à l'identique de la capture d'avant la tâche (prendre `build/shot-today-before.png` au début de la tâche, sur le commit de la Task 3).

- [ ] **Step 9: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sync-boissons" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar
git status --short   # seuls les fichiers de la liste « Files » ci-dessus, tous indexés
git commit -m "Touches rapides typées, file du widget avec boisson, paramètre Boisson pour Raccourcis

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```


---

### Task 5: Interface des boissons (iPhone et Mac)

**Files:**
- Create: `src/HydroBar/HydroBarCore/DrinkBreakdown.swift`
- Create: `src/HydroBar/HydroBarUI/DrinkViews.swift`, `src/HydroBar/HydroBarUI/DrinkEditor.swift`, `src/HydroBar/HydroBarUI/DrinkBreakdownView.swift`
- Create: `src/HydroBar/HydroBariOS/DrinksSettingsForm.swift`, `src/HydroBar/HydroBar/DrinksSettingsPage.swift`
- Modify: `src/HydroBar/HydroBarShared/HydrationManager+Drinks.swift`, `src/HydroBar/HydroBarShared/HydrationManager.swift` (appel Debug dans `init`)
- Modify: `src/HydroBar/HydroBarUI/PastDrinkForm.swift`, `src/HydroBar/HydroBarUI/TodayLogView.swift`, `src/HydroBar/HydroBarUI/StatisticsView.swift`
- Modify: `src/HydroBar/HydroBariOS/PresetKey.swift`, `src/HydroBar/HydroBariOS/TodayView.swift` (`LogEventRow`), `src/HydroBar/HydroBariOS/SettingsSheet.swift`, `src/HydroBar/HydroBariOS/HydrationSettingsForm.swift`
- Modify: `src/HydroBar/HydroBar/MainView.swift`, `src/HydroBar/HydroBar/SettingsView.swift` (`SettingsTab.drinks`), `src/HydroBar/HydroBar/HydrationSettingsPage.swift`
- Create: `src/HydroBar/HydroBarTests/DrinkBreakdownTests.swift`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings`

**Interfaces:**
- Consumes: Task 1 (catalogue), Task 4 (`quickPresets`, `visibleDrinks`, `selectableDrinks`, `drink(withID:)`, `drinkName(_:)`, `hiddenDrinks`, `customDrinks`, `saveCustomDrink`, `archiveCustomDrink`, `setPresetDrink`, `addPastDrink(amount:at:drink:)`).
- Produces:
  - `enum DrinkBreakdown { struct Slice { drinkID, hydratedMl, share }; static let windowDays = 30; static func slices(events:days:now:calendar:) -> [Slice] }`
  - `enum DrinkDemo { static func log(now:calendar:) -> IntakeLog }`
  - `extension Color { init(drinkTint:) }`, `struct DrinkIcon: View (drink:textStyle:label:)`, `struct DrinkChipRow: View (manager:selectedID:)`, `struct DrinkEditor: View (manager:original:onDone:)`, `struct DrinkBreakdownView: View (manager:slices:)`
  - `HydrationManager.logAmountText(for:) -> String`, `presetDrinkID(at:) -> String`, `applyDrinkDemoIfRequested()` (Debug)
  - `SettingsTab.drinks` (Mac), `DrinksSettingsForm` (iPhone), `DrinksSettingsPage` (Mac)

- [ ] **Step 1: Tests qui échouent**

`src/HydroBar/HydroBarTests/DrinkBreakdownTests.swift` :

```swift
//
//  DrinkBreakdownTests.swift
//  HydroBarTests
//
//  Carte « Boissons » des statistiques (spec § 3.5) : répartition en part
//  comptée sur 30 jours, absente si seule l'eau a été bue.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private let now = utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 18))!

private func daysAgo(_ days: Int, _ ml: Double, _ drinkID: String? = nil, factor: Double? = nil) -> IntakeEvent {
    IntakeEvent(date: now.addingTimeInterval(-Double(days) * 86_400), amountMl: ml, drinkID: drinkID, factor: factor)
}

@Test func slicesSumTheHydratedPartPerDrink() {
    let events = [daysAgo(0, 500), daysAgo(1, 250, "coffee", factor: 0.8), daysAgo(2, 250, "coffee", factor: 0.8)]
    let slices = DrinkBreakdown.slices(events: events, now: now, calendar: utc)
    #expect(slices.map(\.drinkID) == ["water", "coffee"])
    #expect(slices.map(\.hydratedMl) == [500, 400])
    #expect(abs(slices[0].share - 500.0 / 900) < 0.000_1)
}

@Test func noSlicesWhenOnlyWaterWasDrunk() {
    #expect(DrinkBreakdown.slices(events: [daysAgo(0, 500), daysAgo(3, 250)], now: now, calendar: utc).isEmpty)
}

@Test func drinksOlderThanThirtyDaysAreLeftOut() {
    let events = [daysAgo(0, 500), daysAgo(40, 250, "coffee", factor: 0.8)]
    #expect(DrinkBreakdown.slices(events: events, now: now, calendar: utc).isEmpty)
}

@Test func theDemoLogHasVariedDrinksInThePast() {
    let log = DrinkDemo.log(now: now, calendar: utc)
    let drinkIDs = Set(log.events.map { $0.drinkID ?? DrinkCatalog.waterID })
    #expect(drinkIDs.count >= 5)
    let allInThePast = log.events.allSatisfy { $0.date <= now }
    #expect(allInThePast)
    #expect(log.customDrinks.count == 1)
    #expect(!DrinkBreakdown.slices(events: log.events, now: now, calendar: utc).isEmpty)
}
```

- [ ] **Step 2: Lancer les tests, vérifier l'échec**

Run: TEST_ONE `DrinkBreakdownTests`
Expected: échec de compilation (`DrinkBreakdown` inconnu).

- [ ] **Step 3: Implémenter le Core**

`src/HydroBar/HydroBarCore/DrinkBreakdown.swift` :

```swift
//
//  DrinkBreakdown.swift
//  HydroBar
//
//  Répartition des boissons pour la carte « Boissons » des statistiques
//  (spec § 3.5), et journal de démonstration de `-HBDrinks demo`. Pur.
//

import Foundation

enum DrinkBreakdown {
    struct Slice: Equatable, Identifiable {
        let drinkID: String
        /// Part comptée de cette boisson sur la période.
        let hydratedMl: Double
        /// Fraction du total de la période, de 0 à 1.
        let share: Double

        var id: String { drinkID }
    }

    static let windowDays = 30

    /// Part comptée par boisson sur les `days` derniers jours, aujourd'hui
    /// compris, de la plus grande à la plus petite. Vide si aucune boisson
    /// autre que l'eau n'a été bue : la carte ne s'affiche pas.
    static func slices(events: [IntakeEvent], days: Int = windowDays, now: Date, calendar: Calendar) -> [Slice] {
        guard let start = calendar.date(byAdding: .day, value: -(days - 1), to: calendar.startOfDay(for: now))
        else { return [] }
        let window = events.filter { $0.date >= start && $0.date <= now }
        guard window.contains(where: { $0.drinkID != nil }) else { return [] }
        let byDrink = Dictionary(grouping: window) { $0.drinkID ?? DrinkCatalog.waterID }.mapValues(\.totalHydratedMl)
        let total = byDrink.values.reduce(0, +)
        guard total > 0 else { return [] }
        return byDrink
            .map { Slice(drinkID: $0.key, hydratedMl: $0.value, share: $0.value / total) }
            .sorted { ($0.hydratedMl, $1.drinkID) > ($1.hydratedMl, $0.drinkID) }
    }
}

enum DrinkDemo {
    /// Une boisson perso de démonstration, d'identifiant fixe.
    static let kombucha = DrinkKind(id: "6D1F0C2E-0000-4000-8000-000000000001", name: "Kombucha",
                                    symbol: "leaf.fill", tint: DrinkPalette.violet, factor: 0.9,
                                    archived: false, modifiedAt: Date(timeIntervalSince1970: 0))

    /// Quatorze jours de prises variées, jamais dans le futur, objectif 2 L.
    static func log(now: Date, calendar: Calendar) -> IntakeLog {
        let drinks: [String: DrinkKind] = Dictionary(uniqueKeysWithValues:
            DrinkCatalog.builtIns.map { ($0.id, $0) } + [(kombucha.id, kombucha)])
        let plan: [(hour: Int, ml: Double, drinkID: String)] = [
            (8, 250, "coffee"), (10, 500, "water"), (12, 330, "sparkling"), (15, 250, "tea"),
            (17, 330, "juice"), (19, 300, kombucha.id), (21, 250, "water"),
        ]
        var log = IntakeLog(customDrinks: [kombucha])
        let today = calendar.startOfDay(for: now)
        for back in 0..<14 {
            guard let day = calendar.date(byAdding: .day, value: -back, to: today) else { continue }
            for (index, item) in plan.enumerated() where (back + index) % 5 != 0 {
                guard let date = calendar.date(byAdding: .hour, value: item.hour, to: day), date <= now,
                      let drink = drinks[item.drinkID]
                else { continue }
                log.add(HydrationStore.makeEvent(amountMl: item.ml, date: date, drink: drink))
            }
            log.setGoal(2000, on: day, calendar: calendar)
        }
        return log
    }
}
```

- [ ] **Step 4: Vues partagées**

`src/HydroBar/HydroBarUI/DrinkViews.swift` :

```swift
//
//  DrinkViews.swift
//  HydroBar
//
//  Pièces communes des boissons : teinte, icône, pastilles du formulaire
//  « Ajouter une boisson ». iPhone dans l'identité du site, Mac natif.
//

import SwiftUI

extension Color {
    init(drinkTint tint: DrinkTint) {
        self.init(.sRGB, red: tint.red, green: tint.green, blue: tint.blue)
    }
}

/// Icône d'une boisson, dans sa teinte. Sans `label`, VoiceOver l'ignore :
/// le nom l'accompagne alors à l'écran.
struct DrinkIcon: View {
    let drink: DrinkKind
    var textStyle: Font.TextStyle = .caption
    var label: String?

    var body: some View {
        let image = Image(systemName: drink.symbol)
            .font(.system(textStyle, weight: .semibold))
            .foregroundStyle(Color(drinkTint: DrinkPalette.tint(at: drink.tint)))
        if let label {
            image.accessibilityLabel(Text(verbatim: label))
        } else {
            image.accessibilityHidden(true)
        }
    }
}

/// Pastilles de boissons : les visibles (eau d'abord), celle choisie dans
/// « Toutes… » si elle est masquée, puis « Toutes… » (liste complète).
struct DrinkChipRow: View {
    @ObservedObject var manager: HydrationManager
    @Binding var selectedID: String

    private var chips: [DrinkKind] {
        var drinks = manager.visibleDrinks
        if !drinks.contains(where: { $0.id == selectedID }) {
            drinks.append(manager.drink(withID: selectedID))
        }
        return drinks
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(chips) { drink in
                    let isSelected = drink.id == selectedID
                    Button { selectedID = drink.id } label: {
                        chip(isSelected: isSelected) {
                            DrinkIcon(drink: drink, textStyle: .subheadline)
                            Text(verbatim: manager.drinkName(drink))
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
                Menu {
                    ForEach(manager.selectableDrinks) { drink in
                        Button { selectedID = drink.id } label: {
                            Label(manager.drinkName(drink), systemImage: drink.symbol)
                        }
                    }
                } label: {
                    chip(isSelected: false) {
                        Text("All…", comment: "Drink picker: show every drink")
                    }
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .fixedSize()
            }
        }
    }

    #if os(iOS)
    /// iPhone : pastille de 44 pt, verre clair, bleu action une fois choisie.
    private func chip<Content: View>(isSelected: Bool, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 5) { content() }
            .font(BrandFonts.text(14, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(Brand.labelOnDark)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(Capsule().fill(isSelected ? Brand.action : Brand.pillFill))
            .contentShape(Capsule())
    }
    #else
    /// Mac : pastille native, soulignée de la couleur d'accent une fois choisie.
    private func chip<Content: View>(isSelected: Bool, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 4) { content() }
            .font(Theme.Font.callout)
            .lineLimit(1)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(isSelected ? Color.accentColor.opacity(0.18) : Theme.presetFill))
            .overlay(Capsule().strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 1))
            .contentShape(Capsule())
    }
    #endif
}
```

`src/HydroBar/HydroBarUI/DrinkEditor.swift` :

```swift
//
//  DrinkEditor.swift
//  HydroBar
//
//  Création et modification d'une boisson perso (spec § 3.2) : nom (1 à 30
//  caractères), icône (liste fermée), teinte (palette), coefficient (0 à
//  120 %, pas de 5 %). « Supprimer » archive. Feuille aux couleurs du système.
//

import SwiftUI

struct DrinkEditor: View {
    @ObservedObject var manager: HydrationManager
    /// `nil` : nouvelle boisson.
    let original: DrinkKind?
    let onDone: () -> Void

    @State private var name: String
    @State private var symbol: String
    @State private var tint: Int
    @State private var factor: Double
    @State private var confirmsDelete = false

    init(manager: HydrationManager, original: DrinkKind?, onDone: @escaping () -> Void) {
        self.manager = manager
        self.original = original
        self.onDone = onDone
        _name = State(initialValue: original?.name ?? "")
        _symbol = State(initialValue: original?.symbol ?? "cup.and.saucer.fill")
        _tint = State(initialValue: original?.tint ?? DrinkPalette.violet)
        _factor = State(initialValue: original?.factor ?? 1)
    }

    private var canSave: Bool { DrinkCatalog.validatedName(name) != nil }
    private var tintColor: Color { Color(drinkTint: DrinkPalette.tint(at: tint)) }

    var body: some View {
        Form {
            Section {
                TextField(String(localized: "Name", comment: "Drink editor: name field"), text: $name)
                    .onChange(of: name) { _, value in
                        if value.count > DrinkCatalog.maxNameLength { name = String(value.prefix(DrinkCatalog.maxNameLength)) }
                    }
            }

            Section {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                    ForEach(DrinkCatalog.customSymbols, id: \.self) { candidate in
                        let isSelected = candidate == symbol
                        Button { symbol = candidate } label: {
                            Image(systemName: candidate)
                                .font(.system(.title3))
                                .foregroundStyle(isSelected ? tintColor : Color.secondary)
                                .frame(maxWidth: .infinity, minHeight: 40)
                                .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(isSelected ? tintColor.opacity(0.18) : .clear))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text("Icon", comment: "Drink editor: symbol picker")
            }

            Section {
                HStack(spacing: 10) {
                    ForEach(DrinkPalette.tints.indices, id: \.self) { index in
                        let isSelected = index == tint
                        Button { tint = index } label: {
                            Circle()
                                .fill(Color(drinkTint: DrinkPalette.tints[index]))
                                .frame(width: 24, height: 24)
                                .overlay(Circle().strokeBorder(Color.primary.opacity(isSelected ? 0.9 : 0), lineWidth: 2)
                                    .padding(-4))
                                .frame(minWidth: 32, minHeight: 32)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("Color", comment: "Drink editor: tint picker"))
                        .accessibilityValue(Text(verbatim: String(index + 1)))
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text("Color", comment: "Drink editor: tint picker")
            }

            Section {
                LabeledContent {
                    Text(verbatim: factor.formatted(.percent.precision(.fractionLength(0))))
                        .monospacedDigit()
                } label: {
                    Text("Counts toward the goal", comment: "Drink editor: factor slider label")
                }
                Slider(value: $factor, in: DrinkCatalog.factorRange, step: DrinkCatalog.factorStep) {
                    Text("Counts toward the goal", comment: "Drink editor: factor slider label")
                }
            }

            if let original {
                Section {
                    Button(role: .destructive) { confirmsDelete = true } label: {
                        Text("Delete Drink", comment: "Archive a custom drink")
                    }
                } footer: {
                    Text("Past entries keep this drink. Presets that use it go back to water.",
                         comment: "Explanation under Delete Drink")
                }
                .confirmationDialog(Text("Delete Drink", comment: "Archive a custom drink"),
                                    isPresented: $confirmsDelete) {
                    Button(role: .destructive) {
                        manager.archiveCustomDrink(id: original.id)
                        onDone()
                    } label: {
                        Text("Delete Drink", comment: "Archive a custom drink")
                    }
                } message: {
                    Text("Past entries keep this drink. Presets that use it go back to water.",
                         comment: "Explanation under Delete Drink")
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(original == nil ? Text("New Drink", comment: "Drink editor title: new drink")
                                         : Text("Edit Drink", comment: "Drink editor title: existing drink"))
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(String(localized: "Cancel", comment: "Cancel button")) { onDone() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(String(localized: "Save", comment: "Save the leave period")) { save() }
                    .disabled(!canSave)
            }
        }
    }

    private func save() {
        if var drink = original {
            drink.name = name
            drink.symbol = symbol
            drink.tint = tint
            drink.factor = factor
            manager.saveCustomDrink(drink)
        } else if let drink = DrinkCatalog.newCustom(name: name, symbol: symbol, tint: tint, factor: factor, now: Date()) {
            manager.saveCustomDrink(drink)
        }
        onDone()
    }
}
```

(`Save` et `Cancel` réutilisent les clés existantes avec leur commentaire exact, pour ne pas modifier le catalogue.)

`src/HydroBar/HydroBarUI/DrinkBreakdownView.swift` :

```swift
//
//  DrinkBreakdownView.swift
//  HydroBar
//
//  Carte « Boissons (30 jours) » : une barre empilée en part comptée et ses
//  légendes. L'anneau, lui, reste à la couleur de l'eau (spec § 3.1).
//

import SwiftUI

struct DrinkBreakdownView: View {
    @ObservedObject var manager: HydrationManager
    let slices: [DrinkBreakdown.Slice]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            GeometryReader { proxy in
                HStack(spacing: 0) {
                    ForEach(slices) { slice in
                        Rectangle()
                            .fill(color(of: slice))
                            .frame(width: proxy.size.width * slice.share)
                    }
                }
            }
            .frame(height: 12)
            .clipShape(Capsule())
            .accessibilityHidden(true)

            ForEach(slices) { slice in
                let drink = manager.drink(withID: slice.drinkID)
                HStack(spacing: 8) {
                    DrinkIcon(drink: drink, textStyle: .callout)
                    Text(verbatim: manager.drinkName(drink))
                    Spacer()
                    Text(verbatim: manager.displayValue(for: slice.hydratedMl))
                        .monospacedDigit()
                    Text(verbatim: slice.share.formatted(.percent.precision(.fractionLength(0))))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 40, alignment: .trailing)
                }
                #if os(iOS)
                .font(StatsFont.callout)
                #else
                .font(Theme.Font.callout)
                #endif
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func color(of slice: DrinkBreakdown.Slice) -> Color {
        Color(drinkTint: DrinkPalette.tint(at: manager.drink(withID: slice.drinkID).tint))
    }
}
```

- [ ] **Step 5: Manager**

Ajouter à `HydrationManager+Drinks.swift` :

```swift
    // MARK: - Journal

    /// « +25 cl » pour l'eau, « +25 cl · compte 20 cl » pour une autre boisson.
    func logAmountText(for event: IntakeEvent) -> String {
        let volume = "+" + displayValue(for: event.amountMl)
        guard event.drinkID != nil else { return volume }
        return String(format: String(localized: "%1$@ · counts %2$@",
                                     comment: "Log row for a non-water drink: volume drunk, then the part counted toward the goal"),
                      volume, displayValue(for: event.hydratedMl))
    }

    /// Boisson de la touche `index`, l'eau si l'index n'existe plus.
    func presetDrinkID(at index: Int) -> String {
        let presets = quickPresets
        return presets.indices.contains(index) ? presets[index].drinkID : DrinkCatalog.waterID
    }

    #if DEBUG
    /// `-HBDrinks demo` : journal de démonstration pour les captures. Il n'est
    /// pas écrit tout de suite, mais la prochaine prise l'écrira : simulateur
    /// seulement.
    func applyDrinkDemoIfRequested() {
        guard UserDefaults.standard.string(forKey: "HBDrinks") == "demo" else { return }
        journal.replaceLog(DrinkDemo.log(now: Date(), calendar: .current), persist: false)
        publishJournal()
    }
    #endif
```

Dans `HydrationManager.swift`, `init`, juste après `migrateLegacyPresetsIfNeeded()` :

```swift
        #if DEBUG
        applyDrinkDemoIfRequested()
        #endif
```

- [ ] **Step 6: Saisie et journal**

**`HydroBarUI/PastDrinkForm.swift`** :
- Ajouter `@State private var drinkID = DrinkCatalog.waterID` sous `@State private var isInvalid`.
- Dans les deux `body` (iPhone et Mac), insérer en tête du `VStack` : `DrinkChipRow(manager: manager, selectedID: $drinkID)`.
- Dans `add()`, l'appel devient `manager.addPastDrink(amount: ml, at: min(date, Date()), drink: manager.drink(withID: drinkID))`.

**`HydroBariOS/TodayView.swift`, `LogEventRow`** : la quantité est précédée de l'icône et passe par `logAmountText`.

```swift
    var body: some View {
        let drink = manager.drink(withID: event.drinkID)
        HStack {
            Group {
                if event.isAggregate {
                    Text("Earlier", comment: "Time label for a total imported from the previous version")
                } else {
                    Text(event.date, style: .time)
                }
            }
            .foregroundStyle(Brand.labelOnDark2)
            Spacer()
            DrinkIcon(drink: drink, textStyle: .subheadline, label: manager.drinkName(drink))
            Text(verbatim: manager.logAmountText(for: event))
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
        }
        .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
        .monospacedDigit()
    }
```

**`HydroBarUI/TodayLogView.swift`** (ligne Mac du journal, l. 98) :

```swift
            DrinkIcon(drink: manager.drink(withID: event.drinkID), textStyle: .callout,
                      label: manager.drinkName(manager.drink(withID: event.drinkID)))
            Text(verbatim: manager.logAmountText(for: event))
                .font(Theme.Font.bodyMedium)
```

**Touches.** `HydroBariOS/PresetKey.swift` : le libellé devient

```swift
            VStack(spacing: 2) {
                if !preset.isWater {
                    DrinkIcon(drink: manager.drink(withID: preset.drinkID), textStyle: .caption2)
                }
                Text(verbatim: amount)
                    .font(BrandFonts.text(18, weight: .bold, relativeTo: .headline))
                    .monospacedDigit()
                    .foregroundStyle(Brand.labelOnDark)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(shape.fill(flash ? Brand.action : Brand.waterTint))
            .overlay(shape.strokeBorder(Brand.keyRim, lineWidth: 1))
            .contentShape(shape)
```

`HydroBar/MainView.swift` : dans le bouton de touche, `Text(verbatim: manager.displayValue(for: preset.ml))` devient

```swift
                        HStack(spacing: 4) {
                            if !preset.isWater {
                                DrinkIcon(drink: manager.drink(withID: preset.drinkID), textStyle: .callout)
                            }
                            Text(verbatim: manager.displayValue(for: preset.ml))
                        }
```

(les modificateurs qui suivaient le `Text` s'appliquent au `HStack`).

**Boisson de chaque touche dans les réglages.**
- `HydroBariOS/HydrationSettingsForm.swift`, section des touches : chaque `AmountRow` est suivie d'un sélecteur, dans un `Group` :

```swift
                ForEach(manager.presetVolumesMl.indices, id: \.self) { index in
                    Group {
                        AmountRow(manager: manager,
                                  title: Text(String(format: String(localized: "Preset %lld", comment: "Preset label with index"), index + 1)),
                                  valueMl: manager.presetVolumesMl[index], rangeMl: HydrationLimits.single) {
                            updatePreset(at: index, ml: $0)
                        }
                        Picker(selection: Binding(get: { manager.presetDrinkID(at: index) },
                                                  set: { manager.setPresetDrink($0, at: index) })) {
                            ForEach(manager.selectableDrinks) { drink in
                                Label(manager.drinkName(drink), systemImage: drink.symbol).tag(drink.id)
                            }
                        } label: {
                            Text("Drink", comment: "Label: the drink type of a preset")
                        }
                    }
                }
```

- `HydroBar/HydrationSettingsPage.swift`, `presetsCard` : chaque touche devient un `VStack(spacing: 6)` qui contient le `AmountField` actuel (avec ses modificateurs) puis :

```swift
                        Picker(selection: Binding(get: { manager.presetDrinkID(at: index) },
                                                  set: { manager.setPresetDrink($0, at: index) })) {
                            ForEach(manager.selectableDrinks) { drink in
                                Text(verbatim: manager.drinkName(drink)).tag(drink.id)
                            }
                        } label: {
                            Text("Drink", comment: "Label: the drink type of a preset")
                        }
                        .labelsHidden()
                        .controlSize(.small)
```

- [ ] **Step 7: Réglages › Boissons**

`src/HydroBar/HydroBariOS/DrinksSettingsForm.swift` :

```swift
//
//  DrinksSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Boissons (spec § 3.5) : afficher ou masquer les boissons
//  intégrées (l'eau reste), créer, modifier ou archiver une boisson perso.
//  Les coefficients intégrés sont affichés, pas modifiables. Thème système.
//

import SwiftUI

struct DrinksSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    @State private var editing: EditorTarget?

    /// Ce que la feuille de l'éditeur ouvre.
    private enum EditorTarget: Identifiable {
        case new
        case edit(DrinkKind)

        var id: String {
            switch self {
            case .new: return "new"
            case .edit(let drink): return drink.id
            }
        }

        var drink: DrinkKind? {
            if case .edit(let drink) = self { return drink }
            return nil
        }
    }

    var body: some View {
        Form {
            Section {
                ForEach(DrinkCatalog.builtIns) { drink in
                    if drink.id == DrinkCatalog.waterID {
                        row(drink)
                    } else {
                        Toggle(isOn: visibility(of: drink)) { row(drink) }
                    }
                }
            } header: {
                Text("Drinks", comment: "Settings section and statistics card: drink types")
            } footer: {
                Text("Hidden drinks no longer appear when you add a drink. Water can't be hidden.",
                     comment: "Drinks settings footer")
            }

            Section {
                ForEach(manager.customDrinks.filter { !$0.archived }) { drink in
                    Button { editing = .edit(drink) } label: { row(drink) }
                        .foregroundStyle(.primary)
                }
                Button { editing = .new } label: {
                    Label { Text("New Drink", comment: "Drink editor title: new drink") } icon: { Image(systemName: "plus") }
                }
            } header: {
                Text("My Drinks", comment: "Settings section: custom drinks")
            }
        }
        .navigationTitle(Text("Drinks", comment: "Settings section and statistics card: drink types"))
        .sheet(item: $editing) { target in
            NavigationStack {
                DrinkEditor(manager: manager, original: target.drink) { editing = nil }
            }
        }
    }

    private func row(_ drink: DrinkKind) -> some View {
        HStack(spacing: 12) {
            DrinkIcon(drink: drink, textStyle: .body)
                .frame(minWidth: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: manager.drinkName(drink))
                Text(String(format: String(localized: "Counts as %@", comment: "Drink factor, e.g. Counts as 80 %"),
                            drink.factor.formatted(.percent.precision(.fractionLength(0)))))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func visibility(of drink: DrinkKind) -> Binding<Bool> {
        Binding(
            get: { !manager.hiddenDrinks.contains(drink.id) },
            set: { shown in
                var hidden = manager.hiddenDrinks
                if shown { hidden.remove(drink.id) } else { hidden.insert(drink.id) }
                manager.hiddenDrinks = hidden
            })
    }
}
```

`HydroBariOS/SettingsSheet.swift` : après le lien « Hydration », ajouter

```swift
                    NavigationLink { DrinksSettingsForm(manager: manager) } label: {
                        Label { Text("Drinks", comment: "Settings section and statistics card: drink types") } icon: { Image(systemName: "cup.and.saucer.fill") }
                    }
```

`src/HydroBar/HydroBar/DrinksSettingsPage.swift` :

```swift
//
//  DrinksSettingsPage.swift
//  HydroBar
//
//  Réglages › Boissons sur Mac (spec § 3.5), en composants natifs.
//

import SwiftUI

struct DrinksSettingsPage: View {
    @ObservedObject var manager: HydrationManager
    @State private var editing: EditorTarget?

    private enum EditorTarget: Identifiable {
        case new
        case edit(DrinkKind)

        var id: String {
            switch self {
            case .new: return "new"
            case .edit(let drink): return drink.id
            }
        }

        var drink: DrinkKind? {
            if case .edit(let drink) = self { return drink }
            return nil
        }
    }

    var body: some View {
        SettingsPage {
            SettingsCard(title: Text("Drinks", comment: "Settings section and statistics card: drink types"),
                         footer: Text("Hidden drinks no longer appear when you add a drink. Water can't be hidden.",
                                      comment: "Drinks settings footer")) {
                ForEach(DrinkCatalog.builtIns) { drink in
                    LabeledContent {
                        if drink.id != DrinkCatalog.waterID {
                            Toggle(isOn: visibility(of: drink)) { Text(verbatim: manager.drinkName(drink)) }
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .controlSize(.small)
                        }
                    } label: {
                        row(drink)
                    }
                }
            }

            SettingsCard(title: Text("My Drinks", comment: "Settings section: custom drinks")) {
                ForEach(manager.customDrinks.filter { !$0.archived }) { drink in
                    LabeledContent {
                        Button(String(localized: "Edit")) { editing = .edit(drink) }
                            .controlSize(.small)
                    } label: {
                        row(drink)
                    }
                }
                Button { editing = .new } label: {
                    Label { Text("New Drink", comment: "Drink editor title: new drink") } icon: { Image(systemName: "plus") }
                }
            }
        }
        .sheet(item: $editing) { target in
            DrinkEditor(manager: manager, original: target.drink) { editing = nil }
                .frame(width: 440, height: 560)
        }
    }

    private func row(_ drink: DrinkKind) -> some View {
        HStack(spacing: 10) {
            DrinkIcon(drink: drink, textStyle: .body)
                .frame(minWidth: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: manager.drinkName(drink))
                Text(String(format: String(localized: "Counts as %@", comment: "Drink factor, e.g. Counts as 80 %"),
                            drink.factor.formatted(.percent.precision(.fractionLength(0)))))
                    .font(Theme.Font.footnote)
                    .foregroundColor(.secondary)
            }
        }
    }

    private func visibility(of drink: DrinkKind) -> Binding<Bool> {
        Binding(
            get: { !manager.hiddenDrinks.contains(drink.id) },
            set: { shown in
                var hidden = manager.hiddenDrinks
                if shown { hidden.remove(drink.id) } else { hidden.insert(drink.id) }
                manager.hiddenDrinks = hidden
            })
    }
}
```

(`Edit` existe déjà dans le catalogue, sans commentaire : la clé est réutilisée telle quelle.)

`HydroBar/SettingsView.swift`, `SettingsTab` : `case general, hydration, drinks, reminders, shortcuts` ; `title` : `case .drinks: return String(localized: "Drinks", comment: "Settings section and statistics card: drink types")` ; `symbolName` : `case .drinks: return "cup.and.saucer"` ; `page` : `case .drinks: DrinksSettingsPage(manager: manager)`. `SettingsTabTests` reste vert (aller-retour de chaque onglet, anciennes valeurs inchangées).

**Statistiques.** `HydroBarUI/StatisticsView.swift`, après la section « When You Drink (30 days) » :

```swift
            // Section Boissons (30 jours) : seulement si une autre boisson que l'eau a été bue.
            let drinkSlices = DrinkBreakdown.slices(events: manager.log.events, now: Date(), calendar: .current)
            if !drinkSlices.isEmpty {
                StatsSection(Text("Drinks (30 days)", comment: "Title for the drink breakdown card")) {
                    DrinkBreakdownView(manager: manager, slices: drinkSlices)
                }
            }
```

(Si le `ViewBuilder` refuse le `let` à cet endroit, en faire une propriété calculée `private var drinkSlices` de la vue.)

- [ ] **Step 8: Chaînes**

```bash
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings <<'EOF'
[
 {"key": "%1$@ · counts %2$@", "comment": "Log row for a non-water drink: volume drunk, then the part counted toward the goal",
  "de": "%1$@ · zählt %2$@", "es": "%1$@ · cuenta %2$@", "fr": "%1$@ · compte %2$@", "it": "%1$@ · conta %2$@",
  "ja": "%1$@・%2$@ 換算", "nl": "%1$@ · telt %2$@", "pt": "%1$@ · conta %2$@", "zh-Hans": "%1$@ · 计 %2$@"},
 {"key": "All…", "comment": "Drink picker: show every drink",
  "de": "Alle…", "es": "Todas…", "fr": "Toutes…", "it": "Tutte…", "ja": "すべて…", "nl": "Alle…", "pt": "Todas…", "zh-Hans": "全部…"},
 {"key": "Drinks", "comment": "Settings section and statistics card: drink types",
  "de": "Getränke", "es": "Bebidas", "fr": "Boissons", "it": "Bevande", "ja": "飲み物", "nl": "Dranken", "pt": "Bebidas", "zh-Hans": "饮品"},
 {"key": "Drinks (30 days)", "comment": "Title for the drink breakdown card",
  "de": "Getränke (30 Tage)", "es": "Bebidas (30 días)", "fr": "Boissons (30 jours)", "it": "Bevande (30 giorni)",
  "ja": "飲み物（30日間）", "nl": "Dranken (30 dagen)", "pt": "Bebidas (30 dias)", "zh-Hans": "饮品（30 天）"},
 {"key": "Hidden drinks no longer appear when you add a drink. Water can't be hidden.", "comment": "Drinks settings footer",
  "de": "Ausgeblendete Getränke erscheinen beim Hinzufügen nicht mehr. Wasser lässt sich nicht ausblenden.",
  "es": "Las bebidas ocultas ya no aparecen al añadir una bebida. El agua no se puede ocultar.",
  "fr": "Les boissons masquées n'apparaissent plus quand vous ajoutez une boisson. L'eau ne se masque pas.",
  "it": "Le bevande nascoste non compaiono più quando aggiungi una bevanda. L'acqua non si può nascondere.",
  "ja": "非表示にした飲み物は、追加するときに表示されなくなります。水は非表示にできません。",
  "nl": "Verborgen dranken verschijnen niet meer als je een drankje toevoegt. Water kan niet worden verborgen.",
  "pt": "Bebidas ocultas não aparecem mais ao adicionar uma bebida. A água não pode ser ocultada.",
  "zh-Hans": "隐藏的饮品在添加饮品时不再显示。水无法隐藏。"},
 {"key": "Counts as %@", "comment": "Drink factor, e.g. Counts as 80 %",
  "de": "Zählt zu %@", "es": "Cuenta al %@", "fr": "Compte pour %@", "it": "Conta al %@",
  "ja": "%@ として計算", "nl": "Telt voor %@", "pt": "Conta como %@", "zh-Hans": "计为 %@"},
 {"key": "My Drinks", "comment": "Settings section: custom drinks",
  "de": "Meine Getränke", "es": "Mis bebidas", "fr": "Mes boissons", "it": "Le mie bevande", "ja": "マイドリンク", "nl": "Mijn dranken", "pt": "Minhas bebidas", "zh-Hans": "我的饮品"},
 {"key": "New Drink", "comment": "Drink editor title: new drink",
  "de": "Neues Getränk", "es": "Nueva bebida", "fr": "Nouvelle boisson", "it": "Nuova bevanda", "ja": "新しい飲み物", "nl": "Nieuw drankje", "pt": "Nova bebida", "zh-Hans": "新饮品"},
 {"key": "Edit Drink", "comment": "Drink editor title: existing drink",
  "de": "Getränk bearbeiten", "es": "Editar bebida", "fr": "Modifier la boisson", "it": "Modifica bevanda", "ja": "飲み物を編集", "nl": "Drankje bewerken", "pt": "Editar bebida", "zh-Hans": "编辑饮品"},
 {"key": "Name", "comment": "Drink editor: name field",
  "de": "Name", "es": "Nombre", "fr": "Nom", "it": "Nome", "ja": "名前", "nl": "Naam", "pt": "Nome", "zh-Hans": "名称"},
 {"key": "Icon", "comment": "Drink editor: symbol picker",
  "de": "Symbol", "es": "Icono", "fr": "Icône", "it": "Icona", "ja": "アイコン", "nl": "Symbool", "pt": "Ícone", "zh-Hans": "图标"},
 {"key": "Color", "comment": "Drink editor: tint picker",
  "de": "Farbe", "es": "Color", "fr": "Couleur", "it": "Colore", "ja": "カラー", "nl": "Kleur", "pt": "Cor", "zh-Hans": "颜色"},
 {"key": "Counts toward the goal", "comment": "Drink editor: factor slider label",
  "de": "Zählt zum Ziel", "es": "Cuenta para el objetivo", "fr": "Compte dans l'objectif", "it": "Conta per l'obiettivo",
  "ja": "目標への換算", "nl": "Telt mee voor het doel", "pt": "Conta para o objetivo", "zh-Hans": "计入目标"},
 {"key": "Delete Drink", "comment": "Archive a custom drink",
  "de": "Getränk löschen", "es": "Eliminar bebida", "fr": "Supprimer la boisson", "it": "Elimina bevanda",
  "ja": "飲み物を削除", "nl": "Drankje verwijderen", "pt": "Apagar bebida", "zh-Hans": "删除饮品"},
 {"key": "Past entries keep this drink. Presets that use it go back to water.", "comment": "Explanation under Delete Drink",
  "de": "Frühere Einträge behalten dieses Getränk. Voreinstellungen damit werden wieder zu Wasser.",
  "es": "Los registros anteriores conservan esta bebida. Los preajustes que la usan vuelven a ser agua.",
  "fr": "Les entrées passées gardent cette boisson. Les presets qui l'utilisent repassent à l'eau.",
  "it": "Le voci passate mantengono questa bevanda. I preset che la usano tornano all'acqua.",
  "ja": "過去の記録にはこの飲み物が残ります。これを使うプリセットは水に戻ります。",
  "nl": "Eerdere items behouden dit drankje. Voorinstellingen die het gebruiken worden weer water.",
  "pt": "Os registros anteriores mantêm esta bebida. As predefinições que a usam voltam a ser água.",
  "zh-Hans": "过去的记录会保留此饮品。使用它的预设将改回水。"},
 {"key": "Drink", "comment": "Label: the drink type of a preset",
  "de": "Getränk", "es": "Bebida", "fr": "Boisson", "it": "Bevanda", "ja": "飲み物", "nl": "Drankje", "pt": "Bebida", "zh-Hans": "饮品"}
]
EOF
```

- [ ] **Step 9: Vérifier**

Run: TEST, COUNT, GUARDS, BUILD_IOS, BUILD_APPSTORE, LINT, STRINGS.
Expected: `TEST SUCCEEDED`, COUNT `"passedTests" : 315`, `"failedTests" : 0` ; builds `BUILD SUCCEEDED` sans avertissement `deprecated` ; pas d'erreur de lint ; STRINGS sans sortie.

Captures (SIM, puis) :

```bash
for s in today log stats; do
  xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
  xcrun simctl launch $DEV com.adxcool.HydroBar -HBScreen $s -HBDrinks demo && sleep 4
  xcrun simctl io $DEV screenshot build/drinks-$s.png
done
xcrun simctl launch $DEV com.adxcool.HydroBar -HBScreen log -HBLog form -HBDrinks demo && sleep 4
xcrun simctl io $DEV screenshot build/drinks-form.png
```

À vérifier en lisant les captures : l'anneau reste bleu (eau) ; les lignes du journal montrent l'icône teintée et « +25 cl · compte 20 cl » hors eau ; la carte « Boissons (30 jours) » apparaît sous « Quand vous buvez », avec une barre empilée sans vert ; le formulaire montre les pastilles, eau choisie, puis « Toutes… » ; aucun texte blanc sur `#0a84ff`.

- [ ] **Step 10: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sync-boissons" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar
git status --short   # seuls les fichiers de la liste « Files » ci-dessus, tous indexés
git commit -m "Boissons dans l'interface : pastilles, journal, touches, réglages et statistiques

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 6: Cœur de la synchro, sans CloudKit (Core)

**Files:**
- Create: `src/HydroBar/HydroBarCore/SyncRecord.swift`, `src/HydroBar/HydroBarCore/SyncMapper.swift`, `src/HydroBar/HydroBarCore/SyncMerge.swift`, `src/HydroBar/HydroBarCore/SyncedSettings.swift`, `src/HydroBar/HydroBarCore/SyncState.swift`
- Create: `src/HydroBar/HydroBarTests/SyncMapperTests.swift`, `src/HydroBar/HydroBarTests/SyncMergeTests.swift`, `src/HydroBar/HydroBarTests/SyncedSettingsTests.swift`

**Interfaces:**
- Consumes: Task 2 (`IntakeLog.mergeIntake/mergeGoal/mergeCustomDrink`, `dayKey`, `dayGoal(forKey:)`, `deletedIDs`, `DayGoal.unknownDate`, `Date.wholeSeconds`), Task 3 (`HydrationStore.Change`), Task 1 (`DrinkCatalog`, `DrinkPalette`), Task 5 (`DrinkDemo.kombucha`, dans les tests).
- Produces:
  - `enum SyncValue { string, number, date }` (+ `string`, `number`, `date`)
  - `enum SyncRecordKind: String { intake = "Intake", goal = "DayGoal", drink = "Drink", setting = "Setting"; var fieldKeys: [String] }`
  - `struct SyncRecord: Equatable { kind, name, fields, schema; static schemaKey = "schema", currentSchema = 3; var modifiedAt: Date? }`
  - `enum SyncRecordRef: Hashable { intake(UUID), goal(String), drink(String), setting(String); kind; recordName }`
  - `enum SyncMapper` : `record(for: IntakeEvent)`, `tombstone(id:deletedAt:)`, `record(for: DayGoal, dayKey:)`, `record(for: DrinkKind)`, `settingRecord(key:json:modifiedAt:)`, `enum Decoded`, `decode(_:)`, `refs(for:calendar:) -> [SyncRecordRef]?`, `allRefs(in:settingKeys:)`, `ref(forRecordName:in:settingKeys:)`, `record(for: SyncRecordRef, in:setting:)`, `isDayKey(_:)`
  - `enum SyncMerge { struct SettingUpdate; struct Outcome; static func apply(_:to:settingKeys:localSetting:) -> Outcome }`
  - `enum SyncedSettings { enum ValueType; static let registry: [String: ValueType]; static var keys; json(forKey:in:); write(json:forKey:to:) }`
  - `final class SettingsSyncStore: NSObject` : `stampsKey`, `onLocalChange`, `startObserving()`, `stopObserving()`, `noteLocalWrite(_:)`, `stamp(forKey:)`, `applyRemote(_:) -> Bool`, `storedKeys`, `syncedValue(forKey:)`
  - `enum SyncState: Equatable { disabled, syncing, upToDate(lastSync: Date?), noAccount, quotaFull, newerVersionElsewhere, accountChanged, error; init?(debugName:now:) }`, `enum SyncEntitlement { static let isUnlocked }`

**Choix de cette tâche (rappelés dans « Décisions » en fin de plan) :**
- Le nom d'une fiche n'a pas de préfixe : l'UUID de la prise, `yyyy-MM-dd`, l'identifiant de la boisson, la clé du réglage. Ils ne se chevauchent pas (les clés de réglage ne sont ni des dates ni des UUID). `ref(forRecordName:)` les reconnaît dans cet ordre : réglage connu, date, boisson perso du journal, UUID.
- Une prise supprimée garde sa fiche, réduite à `deletedAt` (spec § 5.2). Une prise restaurée renvoie sa fiche complète avec `restoredAt` : c'est ce qui fait gagner l'annulation contre une pierre tombale déjà partie (Task 2).
- Chaque fiche porte `schema = 3`. Une fiche de schéma supérieur est ignorée et lève `sawNewerSchema` (spec § 5.3, point 6).
- Réglages : la fiche la plus récente gagne, clé par clé. À égalité de tampon, le JSON le plus grand (ordre lexical) gagne, pour que les deux appareils tranchent pareil. Une clé jamais écrite localement prend la valeur reçue. Un réglage écrit avant cette version n'a pas de tampon : il vaut l'epoch.
- Les écritures locales sont détectées par KVO sur `UserDefaults.standard` (une observation par clé du registre) : aucune des ~40 écritures `@AppStorage` du manager n'est à modifier, et les raccourcis ou intentions qui écrivent ces clés sont couverts aussi. Une écriture qui ne change pas la valeur ne tamponne pas.

- [ ] **Step 1: Tests qui échouent**

`src/HydroBar/HydroBarTests/SyncMapperTests.swift` :

```swift
//
//  SyncMapperTests.swift
//  HydroBarTests
//
//  Conversion des données en fiches neutres (spec § 5.1, § 5.2), sans iCloud.
//

import Testing
import Foundation
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private let noSetting: (String) -> (json: String, modifiedAt: Date)? = { _ in nil }

@Test func anIntakeSurvivesTheRoundTrip() {
    let event = IntakeEvent(date: t0, amountMl: 330, bottle: 2, drinkID: "coffee", factor: 0.8,
                            restoredAt: t0.addingTimeInterval(60))
    let record = SyncMapper.record(for: event)
    #expect(record.kind == .intake)
    #expect(record.name == event.id.uuidString)
    #expect(record.schema == 3)
    #expect(SyncMapper.decode(record) == .intake(event))
}

@Test func aWaterIntakeCarriesNoDrinkFields() {
    let record = SyncMapper.record(for: IntakeEvent(date: t0, amountMl: 250))
    #expect(Set(record.fields.keys) == ["date", "amountMl", "isAggregate"])
    #expect(record.modifiedAt == t0)
}

@Test func aTombstoneCarriesOnlyItsDeletionDate() {
    let id = UUID()
    let record = SyncMapper.tombstone(id: id, deletedAt: t0)
    #expect(Set(record.fields.keys) == ["deletedAt"])
    #expect(record.modifiedAt == t0)
    #expect(SyncMapper.decode(record) == .intakeTombstone(id, deletedAt: t0))
}

@Test func goalsDrinksAndSettingsSurviveTheRoundTrip() {
    let goal = DayGoal(ml: 2200, setAt: t0)
    #expect(SyncMapper.decode(SyncMapper.record(for: goal, dayKey: "2026-09-15")) == .goal(dayKey: "2026-09-15", goal))

    let drink = DrinkKind(id: UUID().uuidString, name: "Kombucha", symbol: "leaf.fill", tint: DrinkPalette.violet,
                          factor: 0.9, archived: true, modifiedAt: t0)
    #expect(SyncMapper.decode(SyncMapper.record(for: drink)) == .drink(drink))

    let setting = SyncMapper.settingRecord(key: "targetMl", json: "2500", modifiedAt: t0)
    #expect(SyncMapper.decode(setting) == .setting(key: "targetMl", json: "2500", modifiedAt: t0))
}

@Test func aRecordFromANewerVersionIsFlagged() {
    var record = SyncMapper.record(for: IntakeEvent(date: t0, amountMl: 250))
    record.schema = 4
    #expect(SyncMapper.decode(record) == .newerSchema)
}

@Test func malformedRecordsAreRejected() {
    let records = [
        SyncRecord(kind: .intake, name: UUID().uuidString, fields: ["amountMl": .number(250)]),
        SyncRecord(kind: .intake, name: "not-a-uuid", fields: ["date": .date(t0), "amountMl": .number(250)]),
        SyncRecord(kind: .intake, name: UUID().uuidString,
                   fields: ["date": .date(t0), "amountMl": .number(250), "factor": .number(3)]),
        SyncRecord(kind: .intake, name: UUID().uuidString, fields: ["date": .date(t0), "amountMl": .number(.nan)]),
        SyncRecord(kind: .goal, name: "15/09/2026", fields: ["ml": .number(2000), "setAt": .date(t0)]),
        SyncMapper.record(for: DrinkCatalog.water),
        SyncRecord(kind: .setting, name: "targetMl", fields: ["value": .string("2500")]),
    ]
    for record in records {
        #expect(SyncMapper.decode(record) == .malformed)
    }
}

@Test func eachLocalChangeNamesTheRecordsToSend() throws {
    let morning = try #require(utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 10)))
    let event = IntakeEvent(date: morning, amountMl: 250)
    #expect(SyncMapper.refs(for: .added(event), calendar: utc) == [.intake(event.id), .goal("2026-09-15")])
    #expect(SyncMapper.refs(for: .removed([event], deletedAt: t0), calendar: utc) == [.intake(event.id)])
    #expect(SyncMapper.refs(for: .restored([event]), calendar: utc) == [.intake(event.id)])
    #expect(SyncMapper.refs(for: .goalChanged(dayKey: "2026-09-15", goalMl: 2000), calendar: utc) == [.goal("2026-09-15")])
    #expect(SyncMapper.refs(for: .drinksChanged([DrinkDemo.kombucha]), calendar: utc) == [.drink(DrinkDemo.kombucha.id)])
    // Un import touche n'importe quoi : tout est remis en attente.
    #expect(SyncMapper.refs(for: .merged(count: 3), calendar: utc) == nil)
}

@Test func recordNamesResolveToTheirKind() {
    let log = IntakeLog(customDrinks: [DrinkDemo.kombucha])
    let id = UUID()
    let keys: Set<String> = ["targetMl"]
    #expect(SyncMapper.ref(forRecordName: "targetMl", in: log, settingKeys: keys) == .setting("targetMl"))
    #expect(SyncMapper.ref(forRecordName: "2026-09-15", in: log, settingKeys: keys) == .goal("2026-09-15"))
    // L'identifiant d'une boisson perso est aussi un UUID : la boisson passe d'abord.
    #expect(SyncMapper.ref(forRecordName: DrinkDemo.kombucha.id, in: log, settingKeys: keys) == .drink(DrinkDemo.kombucha.id))
    #expect(SyncMapper.ref(forRecordName: id.uuidString, in: log, settingKeys: keys) == .intake(id))
    #expect(SyncMapper.ref(forRecordName: "menuBarIconStyle", in: log, settingKeys: keys) == nil)
}

@Test func aRefBuildsItsRecordFromTheLog() {
    var log = IntakeLog()
    let alive = IntakeEvent(date: t0, amountMl: 250)
    let gone = IntakeEvent(date: t0, amountMl: 500)
    log.add(alive)
    log.add(gone)
    log.remove(id: gone.id, at: t0.addingTimeInterval(10))

    #expect(SyncMapper.record(for: .intake(alive.id), in: log, setting: noSetting) == SyncMapper.record(for: alive))
    #expect(SyncMapper.record(for: .intake(gone.id), in: log, setting: noSetting)
            == SyncMapper.tombstone(id: gone.id, deletedAt: t0.addingTimeInterval(10)))
    #expect(SyncMapper.record(for: .intake(UUID()), in: log, setting: noSetting) == nil)
    #expect(SyncMapper.record(for: .setting("targetMl"), in: log, setting: { _ in ("2500", t0) })
            == SyncMapper.settingRecord(key: "targetMl", json: "2500", modifiedAt: t0))
}

@Test func allRefsCoverTheWholeLog() {
    var log = IntakeLog(customDrinks: [DrinkDemo.kombucha])
    let alive = IntakeEvent(date: t0, amountMl: 250)
    let gone = IntakeEvent(date: t0, amountMl: 500)
    log.add(alive)
    log.add(gone)
    log.remove(id: gone.id, at: t0)
    log.setGoal(2000, on: t0, calendar: utc)
    let refs = SyncMapper.allRefs(in: log, settingKeys: ["targetMl"])
    #expect(Set(refs) == [.intake(alive.id), .intake(gone.id), .goal(IntakeLog.dayKey(for: t0, calendar: utc)),
                          .drink(DrinkDemo.kombucha.id), .setting("targetMl")])
}
```

`src/HydroBar/HydroBarTests/SyncMergeTests.swift` :

```swift
//
//  SyncMergeTests.swift
//  HydroBarTests
//
//  Application d'un lot distant (spec § 5.2, § 9) : journaux croisés,
//  doublons, suppression contre ajout, conflit serveur, réglages.
//

import Testing
import Foundation
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)
private let settingKeys = SyncedSettings.keys
private let noLocalSetting: (String) -> (json: String, modifiedAt: Date)? = { _ in nil }

/// Toutes les fiches d'un journal, comme un appareil les enverrait.
private func records(of log: IntakeLog) -> [SyncRecord] {
    SyncMapper.allRefs(in: log, settingKeys: []).compactMap { SyncMapper.record(for: $0, in: log, setting: noLocalSetting) }
}

private func apply(_ records: [SyncRecord], to log: IntakeLog,
                   local: @escaping (String) -> (json: String, modifiedAt: Date)? = noLocalSetting) -> SyncMerge.Outcome {
    SyncMerge.apply(records, to: log, settingKeys: settingKeys, localSetting: local)
}

@Test func twoCrossedLogsConverge() {
    var mac = IntakeLog()
    var phone = IntakeLog()
    mac.add(IntakeEvent(date: t0, amountMl: 250))
    phone.add(IntakeEvent(date: t0.addingTimeInterval(60), amountMl: 330, drinkID: "coffee", factor: 0.8))
    let macAfter = apply(records(of: phone), to: mac).log
    let phoneAfter = apply(records(of: mac), to: phone).log
    #expect(macAfter.events == phoneAfter.events)
    #expect(macAfter.events.count == 2)
}

@Test func aBatchReceivedTwiceChangesNothingTheSecondTime() {
    var remote = IntakeLog()
    remote.add(IntakeEvent(date: t0, amountMl: 250))
    let first = apply(records(of: remote), to: IntakeLog())
    #expect(first.logChanged)
    #expect(first.addedEvents.count == 1)
    let second = apply(records(of: remote), to: first.log)
    #expect(!second.logChanged)
    #expect(second.addedEvents.isEmpty)
    #expect(second.staleRemote.isEmpty)
}

@Test func aRemoteDeletionRemovesTheLocalIntake() {
    let event = IntakeEvent(date: t0, amountMl: 250)
    var local = IntakeLog()
    local.add(event)
    let outcome = apply([SyncMapper.tombstone(id: event.id, deletedAt: t0.addingTimeInterval(30))], to: local)
    #expect(outcome.log.events.isEmpty)
    #expect(outcome.log.deletedIDs[event.id.uuidString] == t0.addingTimeInterval(30))
    #expect(outcome.staleRemote.isEmpty)
}

@Test func aLiveRecordNeverResurrectsALocalDeletion() {
    let event = IntakeEvent(date: t0, amountMl: 250)
    var local = IntakeLog()
    local.add(event)
    local.remove(id: event.id, at: t0.addingTimeInterval(30))
    // Un appareil resté hors ligne renvoie la prise vivante.
    let outcome = apply([SyncMapper.record(for: event)], to: local)
    #expect(outcome.log.events.isEmpty)
    #expect(!outcome.logChanged)
    // La pierre tombale repart vers iCloud.
    #expect(outcome.staleRemote == [.intake(event.id)])
}

@Test func aRemoteRestoreBeatsAnOlderLocalDeletion() {
    let event = IntakeEvent(date: t0, amountMl: 250)
    var local = IntakeLog()
    local.add(event)
    local.remove(id: event.id, at: t0.addingTimeInterval(30))
    let restored = event.withRestoredAt(t0.addingTimeInterval(31))
    let outcome = apply([SyncMapper.record(for: restored)], to: local)
    #expect(outcome.log.events == [restored])
    #expect(outcome.log.deletedIDs.isEmpty)
    #expect(outcome.addedEvents == [restored])
}

@Test func goalsKeepTheMostRecentAndFlagTheStaleSide() {
    var local = IntakeLog()
    local.setGoal(2000, on: t0, calendar: .current, setAt: t0)
    let key = IntakeLog.dayKey(for: t0, calendar: .current)

    let older = apply([SyncMapper.record(for: DayGoal(ml: 1500, setAt: t0.addingTimeInterval(-60)), dayKey: key)], to: local)
    #expect(older.log.dayGoal(forKey: key)?.ml == 2000)
    #expect(older.staleRemote == [.goal(key)])

    let newer = apply([SyncMapper.record(for: DayGoal(ml: 2500, setAt: t0.addingTimeInterval(60)), dayKey: key)], to: local)
    #expect(newer.log.dayGoal(forKey: key)?.ml == 2500)
    #expect(newer.staleRemote.isEmpty)
}

@Test func customDrinksKeepTheMostRecent() {
    var renamed = DrinkDemo.kombucha
    renamed.name = "Kéfir"
    renamed.modifiedAt = DrinkDemo.kombucha.modifiedAt.addingTimeInterval(60)
    let local = IntakeLog(customDrinks: [DrinkDemo.kombucha])
    let outcome = apply([SyncMapper.record(for: renamed)], to: local)
    #expect(outcome.log.customDrinks == [renamed])
    let back = apply([SyncMapper.record(for: DrinkDemo.kombucha)], to: outcome.log)
    #expect(back.log.customDrinks == [renamed])
    #expect(back.staleRemote == [.drink(renamed.id)])
}

/// `serverRecordChanged` : la fiche du serveur passe par la même règle ; si
/// la version locale gagne, elle est marquée à renvoyer.
@Test func aServerConflictResolvesWithTheSameRules() {
    var local = IntakeLog()
    local.setGoal(2200, on: t0, calendar: .current, setAt: t0.addingTimeInterval(120))
    let key = IntakeLog.dayKey(for: t0, calendar: .current)
    let server = SyncMapper.record(for: DayGoal(ml: 1800, setAt: t0), dayKey: key)
    let outcome = apply([server], to: local)
    #expect(outcome.log.dayGoal(forKey: key)?.ml == 2200)
    #expect(outcome.staleRemote == [.goal(key)])
}

@Test func aNewerSchemaIsSkippedAndReported() {
    var record = SyncMapper.record(for: IntakeEvent(date: t0, amountMl: 250))
    record.schema = 4
    let outcome = apply([record], to: IntakeLog())
    #expect(outcome.sawNewerSchema)
    #expect(outcome.log.events.isEmpty)
}

@Test func aNewerRemoteSettingIsTakenAnOlderOneIsStale() {
    let local: (String) -> (json: String, modifiedAt: Date)? = { _ in ("2000", t0) }
    let newer = apply([SyncMapper.settingRecord(key: "targetMl", json: "2500", modifiedAt: t0.addingTimeInterval(5))],
                      to: IntakeLog(), local: local)
    #expect(newer.settings == [SyncMerge.SettingUpdate(key: "targetMl", json: "2500", modifiedAt: t0.addingTimeInterval(5))])
    #expect(newer.staleRemote.isEmpty)

    let older = apply([SyncMapper.settingRecord(key: "targetMl", json: "2500", modifiedAt: t0.addingTimeInterval(-5))],
                      to: IntakeLog(), local: local)
    #expect(older.settings.isEmpty)
    #expect(older.staleRemote == [.setting("targetMl")])
}

@Test func settingTiesAndMissingValuesResolveTheSameWayEverywhere() {
    let tie = SyncMapper.settingRecord(key: "selectedUnit", json: "\"oz\"", modifiedAt: t0)
    // Même tampon : le JSON le plus grand gagne ("oz" > "ml").
    let taken = apply([tie], to: IntakeLog(), local: { _ in ("\"ml\"", t0) })
    #expect(taken.settings.map(\.json) == ["\"oz\""])
    // Jamais écrit ici : la valeur reçue est prise, quel que soit son tampon.
    let fresh = apply([SyncMapper.settingRecord(key: "selectedUnit", json: "\"ml\"", modifiedAt: .distantPast)], to: IntakeLog())
    #expect(fresh.settings.map(\.json) == ["\"ml\""])
    // Même valeur : rien à faire.
    let same = apply([tie], to: IntakeLog(), local: { _ in ("\"oz\"", t0.addingTimeInterval(9)) })
    #expect(same.settings.isEmpty)
    #expect(same.staleRemote.isEmpty)
}

@Test func anUnknownSettingKeyIsIgnored() {
    let outcome = apply([SyncMapper.settingRecord(key: "menuBarIconStyle", json: "\"drop\"", modifiedAt: t0)], to: IntakeLog())
    #expect(outcome.settings.isEmpty)
    #expect(outcome.staleRemote.isEmpty)
}
```

`src/HydroBar/HydroBarTests/SyncedSettingsTests.swift` :

```swift
//
//  SyncedSettingsTests.swift
//  HydroBarTests
//
//  Réglages synchronisés (spec § 6) : registre, tampons, absence de boucle.
//  Chaque test a sa propre suite UserDefaults.
//

import Testing
import Foundation
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)

private func freshDefaults() -> UserDefaults {
    let name = "HydroBarTests.synced.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

@Test func theRegistryHoldsTheSharedSettingsOnly() {
    #expect(SyncedSettings.keys.count == 18)
    #expect(SyncedSettings.keys.isSuperset(of: ["targetMl", "quickPresets", "dayPlan", "hiddenDrinks", "remindersSnoozedUntil"]))
    // Propres à l'appareil (spec § 6.3) : jamais synchronisés.
    #expect(SyncedSettings.keys.isDisjoint(with: ["menuBarIconStyle", "appLanguage", "doNotDisturb", "lastWaterAddedDate",
                                                   "allowDestructiveDeepLinks", "focusDayKind", "bottleNumber"]))
}

@Test func valuesTravelAsJSONOfTheirType() {
    let defaults = freshDefaults()
    defaults.set(2250.0, forKey: "targetMl")
    defaults.set(true, forKey: "lastCallEnabled")
    defaults.set(8, forKey: "activeHoursStart")
    defaults.set("cl", forKey: "selectedUnit")
    #expect(SyncedSettings.json(forKey: "targetMl", in: defaults) == "2250")
    #expect(SyncedSettings.json(forKey: "lastCallEnabled", in: defaults) == "true")
    #expect(SyncedSettings.json(forKey: "activeHoursStart", in: defaults) == "8")
    #expect(SyncedSettings.json(forKey: "selectedUnit", in: defaults) == "\"cl\"")
    #expect(SyncedSettings.json(forKey: "weekdayGoals", in: defaults) == nil)

    let other = freshDefaults()
    #expect(SyncedSettings.write(json: "2250", forKey: "targetMl", to: other))
    #expect(other.double(forKey: "targetMl") == 2250)
    #expect(!SyncedSettings.write(json: "\"many\"", forKey: "targetMl", to: other))
    #expect(!SyncedSettings.write(json: "true", forKey: "menuBarIconStyle", to: other))
}

@Test func aLocalWriteIsStampedAndAnnounced() {
    let defaults = freshDefaults()
    let store = SettingsSyncStore(defaults: defaults, now: { t0.addingTimeInterval(0.7) })
    var announced: [String] = []
    store.onLocalChange = { announced.append($0) }
    store.startObserving()
    defer { store.stopObserving() }

    defaults.set(2400.0, forKey: "targetMl")
    #expect(announced == ["targetMl"])
    // Tampon à la seconde entière : il se compare égal après un passage par iCloud.
    #expect(store.stamp(forKey: "targetMl") == t0)
    // Une clé hors registre n'est ni tamponnée ni annoncée.
    defaults.set("drop", forKey: "menuBarIconStyle")
    #expect(announced == ["targetMl"])
}

@Test func writingTheSameValueAgainIsNotAChange() {
    let defaults = freshDefaults()
    defaults.set(2400.0, forKey: "targetMl")
    let store = SettingsSyncStore(defaults: defaults, now: { t0 })
    var announced = 0
    store.onLocalChange = { _ in announced += 1 }
    store.startObserving()
    defer { store.stopObserving() }
    defaults.set(2400.0, forKey: "targetMl")
    #expect(announced == 0)
    #expect(store.stamp(forKey: "targetMl") == nil)
}

@Test func aReceivedValueIsWrittenWithoutEcho() {
    let defaults = freshDefaults()
    let store = SettingsSyncStore(defaults: defaults, now: { t0 })
    var announced = 0
    store.onLocalChange = { _ in announced += 1 }
    store.startObserving()
    defer { store.stopObserving() }

    let applied = store.applyRemote(SyncMerge.SettingUpdate(key: "targetMl", json: "2600", modifiedAt: t0.addingTimeInterval(-90)))
    #expect(applied)
    #expect(defaults.double(forKey: "targetMl") == 2600)
    // Pas de renvoi, et le tampon est celui de la fiche, pas « maintenant ».
    #expect(announced == 0)
    #expect(store.stamp(forKey: "targetMl") == t0.addingTimeInterval(-90))
    #expect(!store.applyRemote(SyncMerge.SettingUpdate(key: "menuBarIconStyle", json: "\"drop\"", modifiedAt: t0)))
}

@Test func onlyStoredKeysAreSentAndUnstampedOnesDateFromTheEpoch() {
    let defaults = freshDefaults()
    defaults.set(2400.0, forKey: "targetMl")
    defaults.set("drop", forKey: "menuBarIconStyle")
    let store = SettingsSyncStore(defaults: defaults, now: { t0 })
    #expect(store.storedKeys == ["targetMl"])
    let value = store.syncedValue(forKey: "targetMl")
    #expect(value?.json == "2400")
    #expect(value?.modifiedAt == Date(timeIntervalSince1970: 0))
    #expect(store.syncedValue(forKey: "bottleCapacityMl") == nil)
}

@Test func debugStateNamesMapToStates() {
    #expect(SyncState(debugName: "quotafull", now: t0) == .quotaFull)
    #expect(SyncState(debugName: "uptodate", now: t0) == .upToDate(lastSync: t0.addingTimeInterval(-120)))
    #expect(SyncState(debugName: "newer", now: t0) == .newerVersionElsewhere)
    #expect(SyncState(debugName: "bogus", now: t0) == nil)
}
```

- [ ] **Step 2: Lancer les tests, vérifier l'échec**

Run: TEST_ONE `SyncMapperTests`, puis `SyncMergeTests`, puis `SyncedSettingsTests`
Expected: échec de compilation (`SyncMapper`, `SyncMerge`, `SyncedSettings`, `SettingsSyncStore`, `SyncState` inconnus).

- [ ] **Step 3: Fiches neutres**

`src/HydroBar/HydroBarCore/SyncRecord.swift` :

```swift
//
//  SyncRecord.swift
//  HydroBar
//
//  Fiche de synchro neutre (spec § 5.1) : ce que CloudKit stockera, sans
//  CloudKit. `HydroBarSync/RecordCodec` la convertit en `CKRecord`.
//

import Foundation

/// Valeur d'un champ. Les booléens et les entiers voyagent en nombre.
enum SyncValue: Equatable {
    case string(String)
    case number(Double)
    case date(Date)

    var string: String? {
        if case .string(let value) = self { return value }
        return nil
    }

    var number: Double? {
        if case .number(let value) = self { return value }
        return nil
    }

    var date: Date? {
        if case .date(let value) = self { return value }
        return nil
    }
}

/// Types d'enregistrement CloudKit (spec § 5.1).
enum SyncRecordKind: String, CaseIterable {
    case intake = "Intake"
    case goal = "DayGoal"
    case drink = "Drink"
    case setting = "Setting"

    /// Tous les champs que ce type peut porter, hors `schema`. Le codec efface
    /// ceux qu'une fiche n'a pas (une prise restaurée perd son `deletedAt`).
    var fieldKeys: [String] {
        switch self {
        case .intake: return ["date", "amountMl", "isAggregate", "bottle", "drinkID", "factor", "restoredAt", "deletedAt"]
        case .goal: return ["ml", "setAt"]
        case .drink: return ["name", "symbol", "tint", "factor", "archived", "modifiedAt"]
        case .setting: return ["value", "modifiedAt"]
        }
    }
}

struct SyncRecord: Equatable {
    /// Champ qui porte la version du format.
    static let schemaKey = "schema"
    static let currentSchema = 3

    let kind: SyncRecordKind
    /// `recordName` : UUID de la prise, `yyyy-MM-dd`, identifiant de la
    /// boisson ou clé du réglage.
    let name: String
    var fields: [String: SyncValue]
    /// Version du format qui a écrit la fiche.
    var schema: Int

    init(kind: SyncRecordKind, name: String, fields: [String: SyncValue], schema: Int = SyncRecord.currentSchema) {
        self.kind = kind
        self.name = name
        self.fields = fields
        self.schema = schema
    }

    /// Date de la dernière modification qui compte pour la fusion.
    var modifiedAt: Date? {
        switch kind {
        case .intake: return fields["deletedAt"]?.date ?? fields["restoredAt"]?.date ?? fields["date"]?.date
        case .goal: return fields["setAt"]?.date
        case .drink, .setting: return fields["modifiedAt"]?.date
        }
    }
}

/// Désigne une fiche à envoyer, sans la construire.
enum SyncRecordRef: Hashable {
    case intake(UUID)
    case goal(String)
    case drink(String)
    case setting(String)

    var kind: SyncRecordKind {
        switch self {
        case .intake: return .intake
        case .goal: return .goal
        case .drink: return .drink
        case .setting: return .setting
        }
    }

    var recordName: String {
        switch self {
        case .intake(let id): return id.uuidString
        case .goal(let dayKey): return dayKey
        case .drink(let id): return id
        case .setting(let key): return key
        }
    }
}
```

`src/HydroBar/HydroBarCore/SyncMapper.swift` :

```swift
//
//  SyncMapper.swift
//  HydroBar
//
//  Données du journal et réglages ↔ fiches neutres (spec § 5.2).
//

import Foundation

enum SyncMapper {

    // MARK: - Vers les fiches

    static func record(for event: IntakeEvent) -> SyncRecord {
        var fields: [String: SyncValue] = [
            "date": .date(event.date),
            "amountMl": .number(event.amountMl),
            "isAggregate": .number(event.isAggregate ? 1 : 0),
        ]
        if let bottle = event.bottle { fields["bottle"] = .number(Double(bottle)) }
        if let drinkID = event.drinkID { fields["drinkID"] = .string(drinkID) }
        if let factor = event.factor { fields["factor"] = .number(factor) }
        if let restoredAt = event.restoredAt { fields["restoredAt"] = .date(restoredAt) }
        return SyncRecord(kind: .intake, name: event.id.uuidString, fields: fields)
    }

    /// La fiche d'une prise supprimée : elle reste dans iCloud, réduite à sa
    /// date de suppression, pour qu'aucun appareil ne la ressuscite.
    static func tombstone(id: UUID, deletedAt: Date) -> SyncRecord {
        SyncRecord(kind: .intake, name: id.uuidString, fields: ["deletedAt": .date(deletedAt)])
    }

    static func record(for goal: DayGoal, dayKey: String) -> SyncRecord {
        SyncRecord(kind: .goal, name: dayKey, fields: ["ml": .number(goal.ml), "setAt": .date(goal.setAt)])
    }

    static func record(for drink: DrinkKind) -> SyncRecord {
        SyncRecord(kind: .drink, name: drink.id, fields: [
            "name": .string(drink.name),
            "symbol": .string(drink.symbol),
            "tint": .number(Double(drink.tint)),
            "factor": .number(drink.factor),
            "archived": .number(drink.archived ? 1 : 0),
            "modifiedAt": .date(drink.modifiedAt),
        ])
    }

    static func settingRecord(key: String, json: String, modifiedAt: Date) -> SyncRecord {
        SyncRecord(kind: .setting, name: key, fields: ["value": .string(json), "modifiedAt": .date(modifiedAt)])
    }

    // MARK: - Depuis les fiches

    enum Decoded: Equatable {
        case intake(IntakeEvent)
        case intakeTombstone(UUID, deletedAt: Date)
        case goal(dayKey: String, DayGoal)
        case drink(DrinkKind)
        case setting(key: String, json: String, modifiedAt: Date)
        /// Écrite par une version plus récente de HydroBar : ignorée.
        case newerSchema
        /// Champ manquant ou hors bornes : ignorée.
        case malformed
    }

    static func decode(_ record: SyncRecord) -> Decoded {
        guard record.schema <= SyncRecord.currentSchema else { return .newerSchema }
        let fields = record.fields
        switch record.kind {
        case .intake:
            return decodeIntake(record)
        case .goal:
            guard isDayKey(record.name),
                  let ml = fields["ml"]?.number, ml.isFinite, ml > 0,
                  let setAt = fields["setAt"]?.date
            else { return .malformed }
            return .goal(dayKey: record.name, DayGoal(ml: ml, setAt: setAt))
        case .drink:
            guard !DrinkCatalog.builtInIDs.contains(record.name),
                  let name = fields["name"]?.string.flatMap(DrinkCatalog.validatedName),
                  let symbol = fields["symbol"]?.string, !symbol.isEmpty,
                  let tint = fields["tint"]?.number,
                  let factor = fields["factor"]?.number, DrinkCatalog.factorRange.contains(factor),
                  let archived = fields["archived"]?.number,
                  let modifiedAt = fields["modifiedAt"]?.date
            else { return .malformed }
            let tintIndex = Int(exactly: tint).flatMap { DrinkPalette.tints.indices.contains($0) ? $0 : nil }
            return .drink(DrinkKind(id: record.name, name: name, symbol: symbol,
                                    tint: tintIndex ?? DrinkPalette.water, factor: factor,
                                    archived: archived != 0, modifiedAt: modifiedAt))
        case .setting:
            guard let json = fields["value"]?.string, let modifiedAt = fields["modifiedAt"]?.date
            else { return .malformed }
            return .setting(key: record.name, json: json, modifiedAt: modifiedAt)
        }
    }

    private static func decodeIntake(_ record: SyncRecord) -> Decoded {
        guard let id = UUID(uuidString: record.name) else { return .malformed }
        let fields = record.fields
        if let deletedAt = fields["deletedAt"]?.date {
            return .intakeTombstone(id, deletedAt: deletedAt)
        }
        guard let date = fields["date"]?.date,
              let amountMl = fields["amountMl"]?.number, amountMl.isFinite, amountMl > 0
        else { return .malformed }
        let factor = fields["factor"]?.number
        if let factor, !DrinkCatalog.factorRange.contains(factor) { return .malformed }
        return .intake(IntakeEvent(id: id, date: date, amountMl: amountMl,
                                   isAggregate: (fields["isAggregate"]?.number ?? 0) != 0,
                                   bottle: fields["bottle"]?.number.flatMap { Int(exactly: $0) },
                                   drinkID: fields["drinkID"]?.string,
                                   factor: factor,
                                   restoredAt: fields["restoredAt"]?.date))
    }

    static func isDayKey(_ name: String) -> Bool {
        name.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) != nil
    }

    // MARK: - Quoi envoyer

    /// Les fiches qu'un changement local met en attente d'envoi ; `nil` pour
    /// « tout » (un import peut toucher n'importe quoi).
    static func refs(for change: HydrationStore.Change, calendar: Calendar) -> [SyncRecordRef]? {
        switch change {
        case .added(let event):
            // `add` note aussi l'objectif du jour.
            return [.intake(event.id), .goal(IntakeLog.dayKey(for: event.date, calendar: calendar))]
        case .removed(let events, _), .restored(let events):
            return events.map { .intake($0.id) }
        case .merged:
            return nil
        case .goalChanged(let dayKey, _):
            return [.goal(dayKey)]
        case .drinksChanged(let drinks):
            return drinks.map { .drink($0.id) }
        }
    }

    /// Toutes les fiches de cet appareil : prises, pierres tombales, objectifs,
    /// boissons perso et réglages écrits.
    static func allRefs(in log: IntakeLog, settingKeys: [String]) -> [SyncRecordRef] {
        var refs: [SyncRecordRef] = log.events.map { .intake($0.id) }
        refs += log.deletedIDs.keys.sorted().compactMap { UUID(uuidString: $0).map(SyncRecordRef.intake) }
        refs += log.dailyGoals.keys.sorted().map(SyncRecordRef.goal)
        refs += log.customDrinks.map { .drink($0.id) }
        refs += settingKeys.sorted().map(SyncRecordRef.setting)
        return refs
    }

    /// Retrouve la fiche désignée par un `recordName` (lot à envoyer, fiche
    /// supprimée côté serveur). Ordre : réglage connu, date, boisson perso,
    /// UUID de prise.
    static func ref(forRecordName name: String, in log: IntakeLog, settingKeys: Set<String>) -> SyncRecordRef? {
        if settingKeys.contains(name) { return .setting(name) }
        if isDayKey(name) { return .goal(name) }
        if log.customDrinks.contains(where: { $0.id == name }) { return .drink(name) }
        if let id = UUID(uuidString: name) { return .intake(id) }
        return nil
    }

    /// Construit la fiche à envoyer, d'après l'état local ; `nil` si la donnée
    /// n'existe plus ici.
    static func record(for ref: SyncRecordRef, in log: IntakeLog,
                       setting: (String) -> (json: String, modifiedAt: Date)?) -> SyncRecord? {
        switch ref {
        case .intake(let id):
            if let event = log.events.first(where: { $0.id == id }) { return record(for: event) }
            if let deletedAt = log.deletedIDs[id.uuidString] { return tombstone(id: id, deletedAt: deletedAt) }
            return nil
        case .goal(let dayKey):
            return log.dayGoal(forKey: dayKey).map { record(for: $0, dayKey: dayKey) }
        case .drink(let id):
            return log.customDrinks.first { $0.id == id }.map { record(for: $0) }
        case .setting(let key):
            return setting(key).map { settingRecord(key: key, json: $0.json, modifiedAt: $0.modifiedAt) }
        }
    }
}
```

`src/HydroBar/HydroBarCore/SyncMerge.swift` :

```swift
//
//  SyncMerge.swift
//  HydroBar
//
//  Applique un lot de fiches reçues au journal et aux réglages (spec § 5.2).
//  Les règles sont celles du journal v3 : la suppression gagne (sauf contre
//  une restauration plus récente), l'objectif et la boisson les plus récents
//  gagnent. Le même chemin résout un conflit `serverRecordChanged`.
//

import Foundation

enum SyncMerge {
    /// Un réglage reçu à écrire, avec le tampon de sa fiche.
    struct SettingUpdate: Equatable {
        let key: String
        let json: String
        let modifiedAt: Date
    }

    struct Outcome {
        var log: IntakeLog
        var logChanged = false
        /// Prises apparues ici : elles repoussent le rappel et effacent la
        /// notification affichée (spec § 5.4).
        var addedEvents: [IntakeEvent] = []
        var settings: [SettingUpdate] = []
        /// Fiches dont la version locale gagne : à renvoyer.
        var staleRemote: [SyncRecordRef] = []
        /// Au moins une fiche vient d'une version plus récente de HydroBar.
        var sawNewerSchema = false
    }

    /// - Parameters:
    ///   - settingKeys: les clés synchronisées connues ; les autres sont ignorées.
    ///   - localSetting: JSON et tampon d'un réglage local, `nil` s'il n'a
    ///     jamais été écrit sur cet appareil.
    static func apply(_ records: [SyncRecord], to log: IntakeLog, settingKeys: Set<String>,
                      localSetting: (String) -> (json: String, modifiedAt: Date)?) -> Outcome {
        var outcome = Outcome(log: log)
        for record in records {
            switch SyncMapper.decode(record) {
            case .intake(let event):
                let result = outcome.log.mergeIntake(id: event.id, incoming: event, deletedAt: nil)
                note(result, ref: .intake(event.id), in: &outcome)
            case .intakeTombstone(let id, let deletedAt):
                let result = outcome.log.mergeIntake(id: id, incoming: nil, deletedAt: deletedAt)
                note(result, ref: .intake(id), in: &outcome)
            case .goal(let dayKey, let goal):
                note(outcome.log.mergeGoal(goal, forKey: dayKey), ref: .goal(dayKey), in: &outcome)
            case .drink(let drink):
                note(outcome.log.mergeCustomDrink(drink), ref: .drink(drink.id), in: &outcome)
            case .setting(let key, let json, let modifiedAt):
                guard settingKeys.contains(key) else { continue }
                mergeSetting(SettingUpdate(key: key, json: json, modifiedAt: modifiedAt),
                             local: localSetting(key), into: &outcome)
            case .newerSchema:
                outcome.sawNewerSchema = true
            case .malformed:
                continue
            }
        }
        return outcome
    }

    private static func note(_ result: IntakeMergeResult, ref: SyncRecordRef, in outcome: inout Outcome) {
        if result.changed { outcome.logChanged = true }
        if let added = result.added { outcome.addedEvents.append(added) }
        if result.remoteIsStale { outcome.staleRemote.append(ref) }
    }

    private static func note(_ result: MergeOutcome, ref: SyncRecordRef, in outcome: inout Outcome) {
        switch result {
        case .tookIncoming: outcome.logChanged = true
        case .keptLocal: outcome.staleRemote.append(ref)
        case .identical: break
        }
    }

    /// Le plus récent gagne ; à égalité de tampon, le JSON le plus grand.
    private static func mergeSetting(_ remote: SettingUpdate, local: (json: String, modifiedAt: Date)?,
                                     into outcome: inout Outcome) {
        guard let local else {
            outcome.settings.append(remote)
            return
        }
        guard local.json != remote.json else { return }
        let remoteWins = remote.modifiedAt != local.modifiedAt
            ? remote.modifiedAt > local.modifiedAt
            : remote.json > local.json
        if remoteWins {
            outcome.settings.append(remote)
        } else {
            outcome.staleRemote.append(.setting(remote.key))
        }
    }
}
```

- [ ] **Step 4: Réglages synchronisés et état**

`src/HydroBar/HydroBarCore/SyncedSettings.swift` :

```swift
//
//  SyncedSettings.swift
//  HydroBar
//
//  Réglages synchronisés (spec § 6). Les clés `@AppStorage` restent où elles
//  sont ; `SettingsSyncStore` observe leurs écritures (KVO sur UserDefaults),
//  les tamponne et prévient la synchro. Une valeur reçue s'écrit par
//  `applyRemote`, qui ne tamponne pas « maintenant » et ne renvoie rien.
//

import Foundation

enum SyncedSettings {
    enum ValueType {
        case double, int, bool, string
    }

    /// Les 18 réglages partagés par l'iPhone et le Mac (spec § 6.2). Les
    /// réglages de la gamification arriveront avec la fusion de sa branche.
    static let registry: [String: ValueType] = [
        // Objectifs
        "targetMl": .double,
        "weekdayGoals": .string,
        // Saisie
        "quickPresets": .string,
        "selectedUnit": .string,
        "dismissedPresetSuggestions": .string,
        // Jours et horaires
        "activeHoursStart": .int,
        "activeHoursEnd": .int,
        "dayPlan": .string,
        // Gourde
        "bottleModeEnabled": .bool,
        "bottleCapacityMl": .double,
        // Rappels
        "notificationsEnabled": .bool,
        "notificationInterval": .string,
        "customNotificationMinutes": .int,
        "adaptiveReminders": .bool,
        "lastCallEnabled": .bool,
        "remindersSnoozedUntil": .double,
        "weeklySummaryEnabled": .bool,
        // Boissons
        "hiddenDrinks": .string,
    ]

    static var keys: Set<String> { Set(registry.keys) }

    /// La valeur stockée sous `key`, en JSON ; `nil` si la clé n'est pas
    /// synchronisée ou n'a jamais été écrite.
    static func json(forKey key: String, in defaults: UserDefaults) -> String? {
        guard let type = registry[key], let object = defaults.object(forKey: key) else { return nil }
        let encoder = JSONEncoder()
        let data: Data?
        switch type {
        case .double: data = (object as? NSNumber).flatMap { try? encoder.encode($0.doubleValue) }
        case .int: data = (object as? NSNumber).flatMap { try? encoder.encode($0.intValue) }
        case .bool: data = (object as? NSNumber).flatMap { try? encoder.encode($0.boolValue) }
        case .string: data = (object as? String).flatMap { try? encoder.encode($0) }
        }
        return data.flatMap { String(data: $0, encoding: .utf8) }
    }

    /// Écrit une valeur reçue. `false` si la clé n'est pas synchronisée ou si
    /// le JSON ne correspond pas à son type.
    @discardableResult
    static func write(json: String, forKey key: String, to defaults: UserDefaults) -> Bool {
        guard let type = registry[key], let data = json.data(using: .utf8) else { return false }
        let decoder = JSONDecoder()
        switch type {
        case .double:
            guard let value = try? decoder.decode(Double.self, from: data), value.isFinite else { return false }
            defaults.set(value, forKey: key)
        case .int:
            guard let value = try? decoder.decode(Int.self, from: data) else { return false }
            defaults.set(value, forKey: key)
        case .bool:
            guard let value = try? decoder.decode(Bool.self, from: data) else { return false }
            defaults.set(value, forKey: key)
        case .string:
            guard let value = try? decoder.decode(String.self, from: data) else { return false }
            defaults.set(value, forKey: key)
        }
        return true
    }
}

/// Tampons des réglages synchronisés et détection des écritures locales.
///
/// Chaque écriture d'une clé du registre, d'où qu'elle vienne (`@AppStorage`,
/// raccourcis, intentions), arrive par KVO : elle reçoit un tampon à la
/// seconde (`settingsStamps`) et `onLocalChange` est appelé avec sa clé.
final class SettingsSyncStore: NSObject {
    static let stampsKey = "settingsStamps"

    private let defaults: UserDefaults
    private let now: () -> Date
    private var isObserving = false
    private var isApplyingRemote = false
    /// Dernier JSON vu par clé : réécrire la même valeur ne tamponne pas.
    private var lastJSON: [String: String] = [:]

    /// Appelé, sur le fil de l'écriture (le principal pour l'app), après
    /// chaque écriture locale d'un réglage synchronisé.
    var onLocalChange: ((String) -> Void)?

    init(defaults: UserDefaults = .standard, now: @escaping () -> Date = Date.init) {
        self.defaults = defaults
        self.now = now
        super.init()
    }

    deinit {
        stopObserving()
    }

    func startObserving() {
        guard !isObserving else { return }
        isObserving = true
        for key in SyncedSettings.registry.keys {
            lastJSON[key] = SyncedSettings.json(forKey: key, in: defaults)
            defaults.addObserver(self, forKeyPath: key, options: [.new], context: nil)
        }
    }

    func stopObserving() {
        guard isObserving else { return }
        isObserving = false
        for key in SyncedSettings.registry.keys {
            defaults.removeObserver(self, forKeyPath: key)
        }
    }

    override func observeValue(forKeyPath keyPath: String?, of object: Any?,
                               change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        guard let key = keyPath, SyncedSettings.registry[key] != nil else { return }
        let json = SyncedSettings.json(forKey: key, in: defaults)
        guard json != lastJSON[key] else { return }
        lastJSON[key] = json
        guard !isApplyingRemote else { return }
        noteLocalWrite(key)
    }

    /// Tamponne `key` maintenant et prévient la synchro.
    func noteLocalWrite(_ key: String) {
        guard SyncedSettings.registry[key] != nil else { return }
        setStamp(now().wholeSeconds, forKey: key)
        onLocalChange?(key)
    }

    func stamp(forKey key: String) -> Date? {
        stamps[key].map { Date(timeIntervalSince1970: $0) }
    }

    /// Écrit une valeur reçue avec le tampon de sa fiche, sans `onLocalChange`.
    /// - Returns: `false` si la clé est inconnue ou la valeur invalide.
    @discardableResult
    func applyRemote(_ update: SyncMerge.SettingUpdate) -> Bool {
        guard SyncedSettings.registry[update.key] != nil else { return false }
        isApplyingRemote = true
        defer { isApplyingRemote = false }
        guard SyncedSettings.write(json: update.json, forKey: update.key, to: defaults) else { return false }
        lastJSON[update.key] = SyncedSettings.json(forKey: update.key, in: defaults)
        setStamp(update.modifiedAt, forKey: update.key)
        return true
    }

    /// Clés synchronisées qui ont une valeur sur cet appareil.
    var storedKeys: [String] {
        SyncedSettings.registry.keys.filter { defaults.object(forKey: $0) != nil }.sorted()
    }

    /// La valeur à envoyer : son JSON et son tampon (l'epoch si elle a été
    /// écrite avant cette version).
    func syncedValue(forKey key: String) -> (json: String, modifiedAt: Date)? {
        guard let json = SyncedSettings.json(forKey: key, in: defaults) else { return nil }
        return (json, stamp(forKey: key) ?? DayGoal.unknownDate)
    }

    private var stamps: [String: Double] {
        defaults.dictionary(forKey: Self.stampsKey) as? [String: Double] ?? [:]
    }

    private func setStamp(_ date: Date, forKey key: String) {
        var stamps = self.stamps
        stamps[key] = date.timeIntervalSince1970
        defaults.set(stamps, forKey: Self.stampsKey)
    }
}
```

`src/HydroBar/HydroBarCore/SyncState.swift` :

```swift
//
//  SyncState.swift
//  HydroBar
//
//  État affiché de la synchro (spec § 5.1, § 7) et verrou de gratuité.
//

import Foundation

enum SyncState: Equatable {
    /// Interrupteur coupé, ou build sans iCloud (tests, CI, `-HBSync off`).
    case disabled
    case syncing
    case upToDate(lastSync: Date?)
    case noAccount
    case quotaFull
    /// Une fiche ou le journal viennent d'une version plus récente.
    case newerVersionElsewhere
    /// Un autre compte iCloud : en pause, en attendant « Fusionner » ou « Garder séparé ».
    case accountChanged
    case error

    /// `-HBSyncState <nom>` (Debug) : un état pour les captures.
    init?(debugName: String, now: Date) {
        switch debugName {
        case "disabled": self = .disabled
        case "syncing": self = .syncing
        case "uptodate": self = .upToDate(lastSync: now.addingTimeInterval(-120))
        case "noaccount": self = .noAccount
        case "quotafull": self = .quotaFull
        case "newer": self = .newerVersionElsewhere
        case "accountchanged": self = .accountChanged
        case "error": self = .error
        default: return nil
        }
    }
}

/// Verrou de gratuité (spec § 2) : la synchro est gratuite. Si elle cessait
/// de l'être, ce serait le seul endroit à changer.
enum SyncEntitlement {
    static let isUnlocked = true
}
```

- [ ] **Step 5: Lancer les tests**

Run: TEST_ONE `SyncMapperTests`, `SyncMergeTests`, `SyncedSettingsTests`
Expected: tout passe (10 + 12 + 7 tests).

Si `aLocalWriteIsStampedAndAnnounced` échoue parce que la notification KVO n'arrive pas pour une suite `UserDefaults(suiteName:)` : ne pas changer de mécanisme sans le signaler. Vérifier d'abord avec `UserDefaults.standard` et une clé de test retirée en fin de test ; le mécanisme de l'app, lui, observe `UserDefaults.standard`.

- [ ] **Step 6: Vérifier**

Run: TEST, COUNT, GUARDS, BUILD_IOS, BUILD_APPSTORE, LINT
Expected: `TEST SUCCEEDED`, COUNT `"passedTests" : 344`, `"failedTests" : 0` ; GUARDS sans erreur (le Core n'importe que Foundation) ; builds `BUILD SUCCEEDED` ; pas d'erreur de lint.

- [ ] **Step 7: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sync-boissons" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/SyncRecord.swift src/HydroBar/HydroBarCore/SyncMapper.swift \
  src/HydroBar/HydroBarCore/SyncMerge.swift src/HydroBar/HydroBarCore/SyncedSettings.swift \
  src/HydroBar/HydroBarCore/SyncState.swift src/HydroBar/HydroBarTests/SyncMapperTests.swift \
  src/HydroBar/HydroBarTests/SyncMergeTests.swift src/HydroBar/HydroBarTests/SyncedSettingsTests.swift
git status --short   # rien d'autre de modifié
git commit -m "Synchro : fiches neutres, fusion et réglages synchronisés dans le Core

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 7: Dossier `HydroBarSync/` (CloudKit, CKSyncEngine)

**Files:**
- Create: `src/HydroBar/HydroBarSync/RecordCodec.swift`, `src/HydroBar/HydroBarSync/SyncStateStore.swift`, `src/HydroBar/HydroBarSync/SyncEngineDriving.swift`, `src/HydroBar/HydroBarSync/SyncCoordinator.swift`, `src/HydroBar/HydroBarSync/AppSync.swift`
- Modify: `src/HydroBar/HydroBar.xcodeproj/project.pbxproj` (nouveau dossier synchronisé, membre des deux apps)
- Modify: `src/HydroBar/HydroBar/Info.plist`, `src/HydroBar/HydroBariOS/Info.plist` (`HBCloudKitEnabled`)
- Create: `src/HydroBar/HydroBarTests/RecordCodecTests.swift`, `src/HydroBar/HydroBarTests/SyncCoordinatorTests.swift`

**Interfaces:**
- Consumes: Task 6 (tout), Task 2 (`IntakeLog.isFromNewerVersion`, `placeholder(forNewerVersion:)`), Task 3 (`HydrationStore.Change`).
- Produces:
  - `enum RecordCodec { static let zoneID; recordID(for:); encode(_:onto:) -> CKRecord; decode(_:) -> SyncRecord?; systemFields(of:) -> Data; record(fromSystemFields:) -> CKRecord? }`
  - `@MainActor final class SyncStateStore` : `engineState`, `isEnabled` (vrai par défaut), `firstSyncDone`, `backupDone`, `lastSync`, `accountID`, `systemFields(forRecordName:)`, `setSystemFields(_:forRecordName:)`, `saveSystemFields()`, `knownRecordNames`, `addPendingRecordNames(_:)`, `takePendingRecordNames()`, `clear()`
  - `enum SyncEngineEvent`, `struct FailedRecordSave { recordID, code, serverRecord }`, `@MainActor protocol SyncEngineDriving`, `final class CloudSyncEngine: SyncEngineDriving`
  - `protocol SyncHost: AnyObject { syncLog; settingsSync; journalChanges; applyRemoteSync(_:); writeSyncBackup() -> Bool }`
  - `@MainActor final class SyncCoordinator: ObservableObject` : `Gate`, `state`, `isEnabled`, `pendingAccountQuestion`, `activate()`, `start() async`, `syncNow() async`, `requestFetchIfStale() -> Task<Void, Never>?`, `setEnabled(_:) async`, `resolveNewAccount(merge:) async`, `waitForFirstFetch(timeout:) async`, `freezeStateForScreenshots(_:)` (Debug)
  - `@MainActor enum AppSync { containerIdentifier; coordinator; gate(cloudKitFlag:defaults:environment:) }`

**Ce que fait le coordinateur (spec § 5.3), en bref :**
- **Barrière.** Rien ne démarre si `HBCloudKitEnabled` (Info.plist) ne vaut pas `YES`, si `-HBSync off` est passé (Debug), si l'app tourne sous XCTest, ou si `SyncEntitlement` est verrouillé. `HBCloudKitEnabled = $(CODE_SIGNING_ALLOWED)` : les builds de test et la CI (`CODE_SIGNING_ALLOWED=NO`) ne touchent jamais `CKContainer`, qui planterait sans entitlements.
- **Démarrage.** Journal d'une version plus récente → « Mettez HydroBar à jour ». Compte absent → « Aucun compte iCloud », moteur non créé. Sinon le moteur part de l'état sauvegardé.
- **Première synchro.** Sauvegarde JSON (une seule fois ; un échec arrête tout), zone, récupération complète, fusion, puis envoi de toutes les fiches locales que le cache des champs système ne connaît pas (« les UUID déjà présents dans iCloud ne sont pas renvoyés »). Elle n'est marquée faite qu'après une récupération réussie.
- **Changements locaux.** Abonnement à `HydrationStore.changes` et aux réglages. Quand le moteur ne tourne pas (pas de compte, quota), les noms de fiches attendent dans `UserDefaults` et partent au démarrage suivant.
- **Réception.** Champs système mis en cache, `SyncMerge`, puis `host.applyRemoteSync`, puis renvoi des fiches dont la version locale gagne.
- **Erreurs d'envoi.** `serverRecordChanged` : fusion avec la fiche du serveur, renvoi si la version locale gagne. `zoneNotFound` : zone recréée, renvoi. `unknownItem` : renvoi sans champs système. `quotaExceeded` : arrêt jusqu'au prochain lancement, les fiches attendent. Le reste (réseau, service) : le moteur réessaie seul.
- **Comptes.** Déconnexion : pause, « Aucun compte iCloud ». Autre compte : sauvegarde, pause, état effacé, question « Fusionner / Garder séparé » ; « Garder séparé » coupe la synchro (les données locales restent, le nouveau compte n'est pas touché).
- **Zone supprimée** (l'utilisateur a effacé les données iCloud de l'app) : l'app n'efface rien ; elle repart d'une première synchro et renvoie ses données.

> **Jusqu'à la Task 10**, les apps n'ont pas les entitlements iCloud : ne pas lancer de build **signé** depuis Xcode entre les Tasks 7 et 10 (`CKContainer` planterait). Les commandes du plan, elles, compilent avec `CODE_SIGNING_ALLOWED=NO`, donc `HBCloudKitEnabled = NO`.

- [ ] **Step 1: Déclarer le dossier dans le projet**

Le dossier synchronisé `HydroBarSync` (identifiant `7E1C00000000000000000006`) entre dans le groupe principal et dans les cibles `HydroBar` (Mac) et `HydroBariOS`, et dans aucune autre :

```bash
mkdir -p src/HydroBar/HydroBarSync
python3 -I - src/HydroBar/HydroBar.xcodeproj/project.pbxproj <<'EOF'
import sys
path = sys.argv[1]
s = open(path).read()
new = "7E1C00000000000000000006 /* HydroBarSync */"
assert new not in s, "déjà présent"

def insert_after_line(s, block_header, anchor, text):
    start = s.index(block_header)
    at = s.index(anchor, start)
    end = s.index("\n", at) + 1
    return s[:end] + text + s[end:]

# 1. Le dossier, après HydroBarBrand dans la section des dossiers synchronisés.
brand = "7E1C00000000000000000005 /* HydroBarBrand */ = {"
start = s.index(brand)
end = s.index("\t\t};\n", start) + len("\t\t};\n")
s = s[:end] + ("\t\t" + new + " = {\n"
               "\t\t\tisa = PBXFileSystemSynchronizedRootGroup;\n"
               "\t\t\tpath = HydroBarSync;\n"
               "\t\t\tsourceTree = \"<group>\";\n"
               "\t\t};\n") + s[end:]
# 2. Le groupe principal.
s = insert_after_line(s, "7E79EE342F1683FE00D2D070 = {", "7E1C00000000000000000005 /* HydroBarBrand */,",
                      "\t\t\t\t" + new + ",\n")
# 3. Les deux apps, et seulement elles.
for target in ("7E79EE3C2F1683FE00D2D070 /* HydroBar */ = {", "7E2A00000000000000000001 /* HydroBariOS */ = {"):
    s = insert_after_line(s, target, "fileSystemSynchronizedGroups = (", "\t\t\t\t" + new + ",\n")
open(path, "w").write(s)
EOF
plutil -lint src/HydroBar/HydroBar.xcodeproj/project.pbxproj
grep -c "7E1C00000000000000000006" src/HydroBar/HydroBar.xcodeproj/project.pbxproj
```

Expected: `OK`, puis `4` (définition, groupe principal, deux cibles). Si le compte diffère, `git checkout -- src/HydroBar/HydroBar.xcodeproj/project.pbxproj` et corriger le script.

Vérifier les membres :

```bash
python3 -I - src/HydroBar/HydroBar.xcodeproj/project.pbxproj <<'EOF'
import re, sys
s = open(sys.argv[1]).read()
for m in re.finditer(r'/\* (\S+) \*/ = \{\n\t\t\tisa = PBXNativeTarget;(.*?)\n\t\t\};', s, re.S):
    print(m.group(1), "HydroBarSync" in m.group(2))
EOF
```

Expected : `HydroBar True`, `HydroBariOS True`, toutes les autres cibles (widgets, tests) `False`.

- [ ] **Step 2: Tests qui échouent**

`src/HydroBar/HydroBarTests/RecordCodecTests.swift` :

```swift
//
//  RecordCodecTests.swift
//  HydroBarTests
//
//  SyncRecord ↔ CKRecord avec de vrais CKRecord (ils se construisent hors
//  ligne, sans conteneur), et le magasin d'état de la synchro.
//

import Testing
import Foundation
import CloudKit
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)

@MainActor
private func freshStore() -> (SyncStateStore, URL, UserDefaults) {
    let name = "HydroBarTests.syncstore.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true)
    return (SyncStateStore(directory: directory, defaults: defaults), directory, defaults)
}

@Test func everyKindSurvivesACKRecordRoundTrip() {
    let records = [
        SyncMapper.record(for: IntakeEvent(date: t0, amountMl: 330, bottle: 1, drinkID: "tea", factor: 0.9)),
        SyncMapper.tombstone(id: UUID(), deletedAt: t0),
        SyncMapper.record(for: DayGoal(ml: 2100, setAt: t0), dayKey: "2026-09-15"),
        SyncMapper.record(for: DrinkDemo.kombucha),
        SyncMapper.settingRecord(key: "quickPresets", json: "\"[]\"", modifiedAt: t0),
    ]
    for record in records {
        let ckRecord = RecordCodec.encode(record, onto: nil)
        #expect(ckRecord.recordType == record.kind.rawValue)
        #expect(ckRecord.recordID.recordName == record.name)
        #expect(ckRecord.recordID.zoneID == RecordCodec.zoneID)
        #expect(RecordCodec.decode(ckRecord) == record)
    }
}

@Test func encodingOntoAKnownRecordClearsWhatItNoLongerHas() {
    let event = IntakeEvent(date: t0, amountMl: 250)
    let tombstone = RecordCodec.encode(SyncMapper.tombstone(id: event.id, deletedAt: t0), onto: nil)
    let restored = RecordCodec.encode(SyncMapper.record(for: event.withRestoredAt(t0.addingTimeInterval(1))), onto: tombstone)
    #expect(restored === tombstone)
    #expect(restored.object(forKey: "deletedAt") == nil)
    #expect(restored.object(forKey: "restoredAt") as? Date == t0.addingTimeInterval(1))
    #expect(restored.object(forKey: "amountMl") as? Double == 250)
}

@Test func theSchemaTravelsWithTheRecord() {
    var record = SyncMapper.record(for: IntakeEvent(date: t0, amountMl: 250))
    record.schema = 4
    let ckRecord = RecordCodec.encode(record, onto: nil)
    #expect(ckRecord.object(forKey: SyncRecord.schemaKey) as? Int == 4)
    #expect(RecordCodec.decode(ckRecord)?.schema == 4)
    #expect(RecordCodec.decode(CKRecord(recordType: "Other")) == nil)
}

@Test func systemFieldsSurviveArchiving() {
    let ckRecord = RecordCodec.encode(SyncMapper.record(for: DrinkDemo.kombucha), onto: nil)
    let restored = RecordCodec.record(fromSystemFields: RecordCodec.systemFields(of: ckRecord))
    #expect(restored?.recordID == ckRecord.recordID)
    #expect(restored?.recordType == "Drink")
}

@MainActor @Test func theStateStoreKeepsTheSwitchAndAccountWhenCleared() {
    let (store, _, _) = freshStore()
    #expect(store.isEnabled)
    store.isEnabled = false
    store.accountID = "_abc"
    store.firstSyncDone = true
    store.backupDone = true
    store.lastSync = t0
    store.engineState = Data([1, 2, 3])
    store.setSystemFields(Data([4]), forRecordName: "targetMl")
    store.addPendingRecordNames(["2026-09-15"])
    store.clear()
    #expect(!store.isEnabled)
    #expect(store.accountID == "_abc")
    #expect(!store.firstSyncDone)
    #expect(!store.backupDone)
    #expect(store.lastSync == nil)
    #expect(store.engineState == nil)
    #expect(store.knownRecordNames.isEmpty)
    #expect(store.takePendingRecordNames().isEmpty)
}

@MainActor @Test func systemFieldsAndPendingNamesPersist() {
    let (store, directory, defaults) = freshStore()
    store.setSystemFields(Data([7]), forRecordName: "targetMl")
    store.saveSystemFields()
    store.addPendingRecordNames(["a", "b"])
    store.addPendingRecordNames(["b", "c"])
    let reopened = SyncStateStore(directory: directory, defaults: defaults)
    #expect(reopened.systemFields(forRecordName: "targetMl") == Data([7]))
    #expect(reopened.takePendingRecordNames() == ["a", "b", "c"])
    #expect(reopened.takePendingRecordNames().isEmpty)
}

@MainActor @Test func theGateNeedsTheCloudKitFlagAndHonoursOverrides() {
    let name = "HydroBarTests.gate.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    #expect(!AppSync.gate(cloudKitFlag: "NO", defaults: defaults, environment: [:]).allowsSync)
    #expect(!AppSync.gate(cloudKitFlag: nil, defaults: defaults, environment: [:]).allowsSync)
    #expect(AppSync.gate(cloudKitFlag: "YES", defaults: defaults, environment: [:]).allowsSync)
    #expect(!AppSync.gate(cloudKitFlag: "YES", defaults: defaults,
                          environment: ["XCTestConfigurationFilePath": "/tmp/x"]).allowsSync)
    defaults.set("off", forKey: "HBSync")
    #expect(!AppSync.gate(cloudKitFlag: "YES", defaults: defaults, environment: [:]).allowsSync)
}
```

`src/HydroBar/HydroBarTests/SyncCoordinatorTests.swift` :

```swift
//
//  SyncCoordinatorTests.swift
//  HydroBarTests
//
//  Le coordinateur derrière un moteur simulé (spec § 9) : démarrage,
//  première synchro, interrupteur, comptes, erreurs.
//

import Testing
import Foundation
import Combine
import CloudKit
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)

private func ck(_ record: SyncRecord) -> CKRecord {
    RecordCodec.encode(record, onto: nil)
}

@MainActor
private final class FakeDriver: SyncEngineDriving {
    var onEvent: (@MainActor (SyncEngineEvent) -> Void)?
    var recordProvider: (@MainActor (CKRecord.ID) -> CKRecord?)?
    var status: CKAccountStatus = .available
    /// Ce que le « serveur » livre pendant `fetchChanges`.
    var onFetch: (@MainActor () -> Void)?
    private(set) var isRunning = false
    private(set) var startCount = 0
    private(set) var zoneRequests = 0
    private(set) var fetchCount = 0
    private(set) var sendCount = 0
    private(set) var pending: [CKRecord.ID] = []

    func accountStatus() async -> CKAccountStatus { status }
    func start(stateData: Data?) { isRunning = true; startCount += 1 }
    func stop() { isRunning = false; pending.removeAll() }
    func ensureZone() { zoneRequests += 1 }
    func enqueueSaves(_ ids: [CKRecord.ID]) {
        for id in ids where !pending.contains(id) { pending.append(id) }
    }
    func fetchChanges() async throws { fetchCount += 1; onFetch?() }
    func sendChanges() async throws { sendCount += 1 }
}

private final class FakeHost: SyncHost {
    var syncLog = IntakeLog()
    let settingsSync: SettingsSyncStore
    let changes = PassthroughSubject<HydrationStore.Change, Never>()
    var journalChanges: AnyPublisher<HydrationStore.Change, Never> { changes.eraseToAnyPublisher() }
    var backupSucceeds = true
    private(set) var backups = 0
    private(set) var applied = 0

    init() {
        let name = "HydroBarTests.host.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        settingsSync = SettingsSyncStore(defaults: defaults)
    }

    func applyRemoteSync(_ outcome: SyncMerge.Outcome) {
        applied += 1
        syncLog = outcome.log
        for update in outcome.settings { settingsSync.applyRemote(update) }
    }

    func writeSyncBackup() -> Bool {
        backups += 1
        return backupSucceeds
    }
}

private final class TestClock {
    var now = t0
}

@MainActor
private final class Harness {
    let host = FakeHost()
    let driver = FakeDriver()
    let clock = TestClock()
    let store: SyncStateStore
    let coordinator: SyncCoordinator

    init(gate: SyncCoordinator.Gate = SyncCoordinator.Gate(cloudKitAvailable: true, forcedOff: false)) {
        let name = "HydroBarTests.coordinator.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        store = SyncStateStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true),
                               defaults: defaults)
        let clock = self.clock
        coordinator = SyncCoordinator(host: host, driver: driver, store: store, gate: gate, now: { clock.now })
    }

    func deliver(_ records: [SyncRecord]) {
        driver.onEvent?(.fetchedRecords(modified: records.map(ck), deletedIDs: []))
    }
}

@MainActor @Test func aClosedGateKeepsSyncOff() async {
    for gate in [SyncCoordinator.Gate(cloudKitAvailable: false, forcedOff: false),
                 SyncCoordinator.Gate(cloudKitAvailable: true, forcedOff: true)] {
        let h = Harness(gate: gate)
        await h.coordinator.start()
        #expect(h.coordinator.state == .disabled)
        #expect(h.driver.startCount == 0)
    }
}

@MainActor @Test func noICloudAccountPausesWithoutStartingTheEngine() async {
    let h = Harness()
    h.driver.status = .noAccount
    await h.coordinator.start()
    #expect(h.coordinator.state == .noAccount)
    #expect(h.driver.startCount == 0)
    #expect(h.host.backups == 0)
}

@MainActor @Test func aLogFromANewerVersionNeverStartsTheEngine() async {
    let h = Harness()
    h.host.syncLog = IntakeLog.placeholder(forNewerVersion: 4)
    await h.coordinator.start()
    #expect(h.coordinator.state == .newerVersionElsewhere)
    #expect(h.driver.startCount == 0)
}

@MainActor @Test func theFirstSyncBacksUpFetchesThenSendsOnlyWhatICloudLacks() async {
    let h = Harness()
    let mine = IntakeEvent(date: t0, amountMl: 250)
    let shared = IntakeEvent(date: t0.addingTimeInterval(60), amountMl: 330)
    h.host.syncLog.add(mine)
    h.host.syncLog.add(shared)
    // iCloud connaît déjà `shared`, envoyée par l'autre appareil.
    h.driver.onFetch = { [unowned h] in h.deliver([SyncMapper.record(for: shared)]) }
    await h.coordinator.start()
    #expect(h.host.backups == 1)
    #expect(h.driver.startCount == 1)
    #expect(h.driver.zoneRequests == 1)
    #expect(h.driver.pending == [RecordCodec.recordID(for: .intake(mine.id))])
    #expect(h.driver.sendCount == 1)
    #expect(h.store.firstSyncDone)
}

@MainActor @Test func aFailedBackupStopsTheFirstSync() async {
    let h = Harness()
    h.host.backupSucceeds = false
    await h.coordinator.start()
    #expect(h.coordinator.state == .error)
    #expect(h.driver.startCount == 0)
    #expect(!h.store.firstSyncDone)
}

@MainActor @Test func laterLaunchesSkipTheBackupAndTheFullUpload() async {
    let h = Harness()
    h.store.firstSyncDone = true
    h.host.syncLog.add(IntakeEvent(date: t0, amountMl: 250))
    await h.coordinator.start()
    #expect(h.host.backups == 0)
    #expect(h.driver.zoneRequests == 0)
    #expect(h.driver.pending.isEmpty)
    #expect(h.driver.fetchCount == 1)
    #expect(h.driver.sendCount == 1)
}

@MainActor @Test func localChangesAreQueuedAndKeptWhileStopped() async {
    let h = Harness()
    h.store.firstSyncDone = true
    h.driver.status = .noAccount
    await h.coordinator.start()
    let event = IntakeEvent(date: t0, amountMl: 250)
    h.host.changes.send(.added(event))
    #expect(h.driver.pending.isEmpty)

    h.driver.status = .available
    await h.coordinator.start()
    #expect(h.driver.pending.contains(RecordCodec.recordID(for: .intake(event.id))))
    h.host.changes.send(.drinksChanged([DrinkDemo.kombucha]))
    #expect(h.driver.pending.contains(RecordCodec.recordID(for: .drink(DrinkDemo.kombucha.id))))
    h.host.settingsSync.noteLocalWrite("targetMl")
    #expect(h.driver.pending.contains(RecordCodec.recordID(for: .setting("targetMl"))))
}

@MainActor @Test func receivedRecordsReachTheAppAndStaleOnesGoBack() async {
    let h = Harness()
    h.store.firstSyncDone = true
    let alive = IntakeEvent(date: t0, amountMl: 250)
    let deletedHere = IntakeEvent(date: t0, amountMl: 500)
    h.host.syncLog.add(alive)
    h.host.syncLog.add(deletedHere)
    h.host.syncLog.remove(id: deletedHere.id, at: t0.addingTimeInterval(5))
    h.driver.onFetch = { [unowned h] in
        h.deliver([SyncMapper.tombstone(id: alive.id, deletedAt: t0.addingTimeInterval(9)),
                   SyncMapper.record(for: deletedHere)])
    }
    await h.coordinator.start()
    #expect(h.host.syncLog.events.isEmpty)
    #expect(h.host.applied == 1)
    #expect(h.driver.pending == [RecordCodec.recordID(for: .intake(deletedHere.id))])
    #expect(h.store.systemFields(forRecordName: alive.id.uuidString) != nil)
}

@MainActor @Test func aServerConflictKeepsTheNewestAndResends() async {
    let h = Harness()
    h.store.firstSyncDone = true
    h.host.syncLog.setGoal(2200, on: t0, calendar: .current, setAt: t0.addingTimeInterval(120))
    let key = IntakeLog.dayKey(for: t0, calendar: .current)
    await h.coordinator.start()
    let server = ck(SyncMapper.record(for: DayGoal(ml: 1800, setAt: t0), dayKey: key))
    h.driver.onEvent?(.sentRecords(saved: [], failed: [
        FailedRecordSave(recordID: server.recordID, code: .serverRecordChanged, serverRecord: server),
    ]))
    #expect(h.host.syncLog.dayGoal(forKey: key)?.ml == 2200)
    #expect(h.driver.pending == [server.recordID])
    #expect(h.store.systemFields(forRecordName: key) != nil)
}

@MainActor @Test func aFullICloudStopsUntilTheNextLaunch() async {
    let h = Harness()
    h.store.firstSyncDone = true
    await h.coordinator.start()
    let id = RecordCodec.recordID(for: .intake(UUID()))
    h.driver.onEvent?(.sentRecords(saved: [], failed: [FailedRecordSave(recordID: id, code: .quotaExceeded, serverRecord: nil)]))
    #expect(h.coordinator.state == .quotaFull)
    #expect(!h.driver.isRunning)
    await h.coordinator.syncNow()
    #expect(h.driver.startCount == 1)
    #expect(h.store.takePendingRecordNames() == [id.recordName])
}

@MainActor @Test func aMissingZoneIsRecreatedAndTheRecordResent() async {
    let h = Harness()
    h.store.firstSyncDone = true
    await h.coordinator.start()
    let id = RecordCodec.recordID(for: .goal("2026-09-15"))
    h.driver.onEvent?(.sentRecords(saved: [], failed: [FailedRecordSave(recordID: id, code: .zoneNotFound, serverRecord: nil)]))
    #expect(h.driver.zoneRequests == 1)
    #expect(h.driver.pending == [id])
}

@MainActor @Test func signingOutPauses() async {
    let h = Harness()
    h.store.firstSyncDone = true
    await h.coordinator.start()
    h.driver.onEvent?(.accountSignedOut)
    #expect(h.coordinator.state == .noAccount)
    #expect(!h.driver.isRunning)
}

@MainActor @Test func anotherAccountAsksBeforeMerging() async {
    let h = Harness()
    h.store.firstSyncDone = true
    h.store.accountID = "_old"
    await h.coordinator.start()
    h.driver.onEvent?(.accountSwitched(userRecordName: "_new"))
    #expect(h.coordinator.pendingAccountQuestion)
    #expect(h.coordinator.state == .accountChanged)
    #expect(h.host.backups == 1)
    #expect(!h.driver.isRunning)
    #expect(!h.store.firstSyncDone)

    await h.coordinator.resolveNewAccount(merge: true)
    #expect(!h.coordinator.pendingAccountQuestion)
    #expect(h.store.accountID == "_new")
    #expect(h.driver.startCount == 2)
    // La sauvegarde du changement de compte suffit.
    #expect(h.host.backups == 1)
    #expect(h.store.firstSyncDone)
}

@MainActor @Test func keepingSeparateTurnsSyncOff() async {
    let h = Harness()
    h.store.firstSyncDone = true
    h.store.accountID = "_old"
    await h.coordinator.start()
    // Connexion à un autre compte pendant que l'app était fermée.
    h.driver.onEvent?(.accountSignedIn(userRecordName: "_new"))
    #expect(h.coordinator.pendingAccountQuestion)
    await h.coordinator.resolveNewAccount(merge: false)
    #expect(!h.coordinator.isEnabled)
    #expect(!h.store.isEnabled)
    #expect(h.coordinator.state == .disabled)
    #expect(h.store.accountID == "_new")
}

@MainActor @Test func turningSyncOffClearsItsStateAndBackOnStartsOver() async {
    let h = Harness()
    await h.coordinator.start()
    h.driver.onEvent?(.stateUpdate(Data([1, 2])))
    #expect(h.store.engineState == Data([1, 2]))
    await h.coordinator.setEnabled(false)
    #expect(h.coordinator.state == .disabled)
    #expect(!h.driver.isRunning)
    #expect(h.store.engineState == nil)
    #expect(!h.store.firstSyncDone)
    // Coupée : plus rien n'est noté.
    h.host.changes.send(.added(IntakeEvent(date: t0, amountMl: 250)))
    #expect(h.store.takePendingRecordNames().isEmpty)

    await h.coordinator.setEnabled(true)
    #expect(h.driver.startCount == 2)
    #expect(h.host.backups == 2)
    #expect(h.store.firstSyncDone)
}

@MainActor @Test func fetchRequestsAreThrottledToOneEveryThirtySeconds() async {
    let h = Harness()
    h.store.firstSyncDone = true
    await h.coordinator.start()
    await h.coordinator.requestFetchIfStale()?.value
    #expect(h.driver.fetchCount == 2)
    h.clock.now = t0.addingTimeInterval(10)
    #expect(h.coordinator.requestFetchIfStale() == nil)
    h.clock.now = t0.addingTimeInterval(31)
    await h.coordinator.requestFetchIfStale()?.value
    #expect(h.driver.fetchCount == 3)
}

@MainActor @Test func aRecordFromANewerVersionShowsTheUpdateState() async {
    let h = Harness()
    h.store.firstSyncDone = true
    var newer = SyncMapper.record(for: IntakeEvent(date: t0, amountMl: 250))
    newer.schema = 4
    h.driver.onFetch = { [unowned h] in
        h.deliver([newer])
        h.driver.onEvent?(.didFetch)
    }
    await h.coordinator.start()
    #expect(h.coordinator.state == .newerVersionElsewhere)
    #expect(h.host.syncLog.events.isEmpty)
}

@MainActor @Test func waitingForTheFirstFetchReturnsAtOnceWhenSyncIsOff() async {
    let h = Harness(gate: SyncCoordinator.Gate(cloudKitAvailable: false, forcedOff: false))
    h.coordinator.activate()
    let clock = ContinuousClock()
    let start = clock.now
    await h.coordinator.waitForFirstFetch(timeout: .seconds(3))
    #expect(clock.now - start < .seconds(1))
}
```

- [ ] **Step 3: Lancer les tests, vérifier l'échec**

Run: TEST_ONE `RecordCodecTests`
Expected: échec de compilation (`RecordCodec`, `SyncStateStore`, `SyncCoordinator`, `AppSync` inconnus).

- [ ] **Step 4: Codec et magasin d'état**

`src/HydroBar/HydroBarSync/RecordCodec.swift` :

```swift
//
//  RecordCodec.swift
//  HydroBar
//
//  SyncRecord ↔ CKRecord (spec § 5.1). Seul ce dossier importe CloudKit.
//

import CloudKit

enum RecordCodec {
    /// La zone personnalisée de la base privée.
    static let zoneID = CKRecordZone.ID(zoneName: "HydroBar", ownerName: CKCurrentUserDefaultName)

    static func recordID(for ref: SyncRecordRef) -> CKRecord.ID {
        CKRecord.ID(recordName: ref.recordName, zoneID: zoneID)
    }

    /// Écrit la fiche sur `base`, la dernière version connue du serveur (elle
    /// porte l'étiquette de modification), ou sur une fiche neuve. Les champs
    /// que la fiche n'a pas sont effacés.
    static func encode(_ record: SyncRecord, onto base: CKRecord?) -> CKRecord {
        let ckRecord = base ?? CKRecord(recordType: record.kind.rawValue,
                                        recordID: CKRecord.ID(recordName: record.name, zoneID: zoneID))
        for key in record.kind.fieldKeys {
            ckRecord.setObject(record.fields[key].map(objectValue), forKey: key)
        }
        ckRecord.setObject(NSNumber(value: record.schema), forKey: SyncRecord.schemaKey)
        return ckRecord
    }

    static func decode(_ ckRecord: CKRecord) -> SyncRecord? {
        guard let kind = SyncRecordKind(rawValue: ckRecord.recordType) else { return nil }
        var fields: [String: SyncValue] = [:]
        for key in kind.fieldKeys {
            switch ckRecord.object(forKey: key) {
            case let string as String: fields[key] = .string(string)
            case let date as Date: fields[key] = .date(date)
            case let number as NSNumber: fields[key] = .number(number.doubleValue)
            default: break
            }
        }
        let schema = (ckRecord.object(forKey: SyncRecord.schemaKey) as? NSNumber)?.intValue ?? SyncRecord.currentSchema
        return SyncRecord(kind: kind, name: ckRecord.recordID.recordName, fields: fields, schema: schema)
    }

    /// Les champs système (étiquette de modification) d'une fiche, à garder
    /// pour le prochain envoi.
    static func systemFields(of record: CKRecord) -> Data {
        let archiver = NSKeyedArchiver(requiringSecureCoding: true)
        record.encodeSystemFields(with: archiver)
        archiver.finishEncoding()
        return archiver.encodedData
    }

    static func record(fromSystemFields data: Data) -> CKRecord? {
        guard let unarchiver = try? NSKeyedUnarchiver(forReadingFrom: data) else { return nil }
        unarchiver.requiresSecureCoding = true
        defer { unarchiver.finishDecoding() }
        return CKRecord(coder: unarchiver)
    }

    private static func objectValue(_ value: SyncValue) -> CKRecordValue {
        switch value {
        case .string(let string): return string as NSString
        case .number(let number): return NSNumber(value: number)
        case .date(let date): return date as NSDate
        }
    }
}
```

`src/HydroBar/HydroBarSync/SyncStateStore.swift` :

```swift
//
//  SyncStateStore.swift
//  HydroBar
//
//  Ce que la synchro garde entre deux lancements (spec § 5.1) : l'état
//  sérialisé du moteur et les champs système des fiches, dans Application
//  Support/HydroBar ; l'interrupteur et les repères, dans UserDefaults
//  (jamais synchronisés).
//

import Foundation

@MainActor
final class SyncStateStore {
    static let engineStateFileName = "syncEngineState.data"
    static let systemFieldsFileName = "syncRecordFields.plist"

    enum Key {
        static let enabled = "syncEnabled"
        static let firstSyncDone = "syncFirstSyncDone"
        static let backupDone = "syncBackupDone"
        static let lastSync = "syncLastSync"
        static let accountID = "syncAccountID"
        static let pendingRecordNames = "syncPendingRecordNames"
    }

    let directory: URL
    private let defaults: UserDefaults
    private lazy var systemFieldsByName: [String: Data] = loadSystemFields()

    init(directory: URL, defaults: UserDefaults = .standard) {
        self.directory = directory
        self.defaults = defaults
    }

    private var engineStateURL: URL { directory.appendingPathComponent(Self.engineStateFileName) }
    private var systemFieldsURL: URL { directory.appendingPathComponent(Self.systemFieldsFileName) }

    var engineState: Data? {
        get { try? Data(contentsOf: engineStateURL) }
        set {
            if let newValue {
                try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                try? newValue.write(to: engineStateURL, options: .atomic)
            } else {
                try? FileManager.default.removeItem(at: engineStateURL)
            }
        }
    }

    /// L'interrupteur « Synchroniser avec iCloud », actif par défaut.
    var isEnabled: Bool {
        get { defaults.object(forKey: Key.enabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.enabled) }
    }

    var firstSyncDone: Bool {
        get { defaults.bool(forKey: Key.firstSyncDone) }
        set { defaults.set(newValue, forKey: Key.firstSyncDone) }
    }

    /// La sauvegarde d'avant la première synchro est écrite.
    var backupDone: Bool {
        get { defaults.bool(forKey: Key.backupDone) }
        set { defaults.set(newValue, forKey: Key.backupDone) }
    }

    var lastSync: Date? {
        get { defaults.object(forKey: Key.lastSync) as? Date }
        set { defaults.set(newValue, forKey: Key.lastSync) }
    }

    /// `recordName` de l'utilisateur iCloud de la dernière synchro.
    var accountID: String? {
        get { defaults.string(forKey: Key.accountID) }
        set { defaults.set(newValue, forKey: Key.accountID) }
    }

    // MARK: - Champs système

    func systemFields(forRecordName name: String) -> Data? {
        systemFieldsByName[name]
    }

    /// En mémoire ; `saveSystemFields()` écrit le fichier, une fois par lot.
    func setSystemFields(_ data: Data?, forRecordName name: String) {
        systemFieldsByName[name] = data
    }

    func saveSystemFields() {
        guard let data = try? PropertyListEncoder().encode(systemFieldsByName) else { return }
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: systemFieldsURL, options: .atomic)
    }

    /// Les fiches qu'iCloud connaît déjà (reçues ou envoyées).
    var knownRecordNames: Set<String> { Set(systemFieldsByName.keys) }

    private func loadSystemFields() -> [String: Data] {
        guard let data = try? Data(contentsOf: systemFieldsURL) else { return [:] }
        return (try? PropertyListDecoder().decode([String: Data].self, from: data)) ?? [:]
    }

    // MARK: - Fiches en attente, moteur arrêté

    func addPendingRecordNames(_ names: [String]) {
        let current = defaults.stringArray(forKey: Key.pendingRecordNames) ?? []
        var seen = Set(current)
        let added = names.filter { seen.insert($0).inserted }
        guard !added.isEmpty else { return }
        defaults.set(current + added, forKey: Key.pendingRecordNames)
    }

    func takePendingRecordNames() -> [String] {
        let names = defaults.stringArray(forKey: Key.pendingRecordNames) ?? []
        defaults.removeObject(forKey: Key.pendingRecordNames)
        return names
    }

    /// Interrupteur coupé, zone supprimée, autre compte : on repart de zéro.
    /// L'interrupteur et le compte connu restent.
    func clear() {
        engineState = nil
        systemFieldsByName = [:]
        try? FileManager.default.removeItem(at: systemFieldsURL)
        for key in [Key.firstSyncDone, Key.backupDone, Key.lastSync, Key.pendingRecordNames] {
            defaults.removeObject(forKey: key)
        }
    }
}
```

- [ ] **Step 5: Le moteur**

`src/HydroBar/HydroBarSync/SyncEngineDriving.swift` :

```swift
//
//  SyncEngineDriving.swift
//  HydroBar
//
//  Ce que le coordinateur attend du moteur, et son implémentation autour de
//  CKSyncEngine. Les tests remplacent le moteur par un faux (spec § 9).
//

import CloudKit

struct FailedRecordSave {
    let recordID: CKRecord.ID
    let code: CKError.Code
    /// La version du serveur, pour `serverRecordChanged`.
    let serverRecord: CKRecord?
}

/// Les événements du moteur, réduits à ce que le coordinateur traite.
enum SyncEngineEvent: @unchecked Sendable {
    case stateUpdate(Data)
    case accountSignedIn(userRecordName: String)
    case accountSignedOut
    case accountSwitched(userRecordName: String)
    case fetchedRecords(modified: [CKRecord], deletedIDs: [CKRecord.ID])
    case zoneDeleted
    case sentRecords(saved: [CKRecord], failed: [FailedRecordSave])
    case willFetch, didFetch, willSend, didSend
}

@MainActor
protocol SyncEngineDriving: AnyObject {
    var onEvent: (@MainActor (SyncEngineEvent) -> Void)? { get set }
    /// Construit la fiche d'un identifiant en attente ; `nil` : elle n'existe
    /// plus ici, elle quitte la file.
    var recordProvider: (@MainActor (CKRecord.ID) -> CKRecord?)? { get set }
    var isRunning: Bool { get }
    func accountStatus() async -> CKAccountStatus
    func start(stateData: Data?)
    func stop()
    func ensureZone()
    func enqueueSaves(_ ids: [CKRecord.ID])
    func fetchChanges() async throws
    func sendChanges() async throws
}

@MainActor
final class CloudSyncEngine: SyncEngineDriving {
    /// Fiches par envoi (CloudKit en accepte 400 par requête).
    static let batchSize = 300

    var onEvent: (@MainActor (SyncEngineEvent) -> Void)?
    var recordProvider: (@MainActor (CKRecord.ID) -> CKRecord?)?

    private let containerIdentifier: String
    private var engine: CKSyncEngine?
    private var bridge: EngineBridge?
    /// Créé au premier usage seulement : un build sans entitlements iCloud ne
    /// doit jamais y toucher.
    private lazy var container = CKContainer(identifier: containerIdentifier)

    init(containerIdentifier: String) {
        self.containerIdentifier = containerIdentifier
    }

    var isRunning: Bool { engine != nil }

    func accountStatus() async -> CKAccountStatus {
        do {
            return try await container.accountStatus()
        } catch {
            return .couldNotDetermine
        }
    }

    func start(stateData: Data?) {
        guard engine == nil else { return }
        let serialization = stateData.flatMap {
            try? JSONDecoder().decode(CKSyncEngine.State.Serialization.self, from: $0)
        }
        let bridge = EngineBridge(owner: self)
        let configuration = CKSyncEngine.Configuration(database: container.privateCloudDatabase,
                                                       stateSerialization: serialization,
                                                       delegate: bridge)
        self.bridge = bridge
        engine = CKSyncEngine(configuration)
    }

    func stop() {
        guard let engine else { return }
        self.engine = nil
        bridge = nil
        Task { await engine.cancelOperations() }
    }

    func ensureZone() {
        engine?.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: RecordCodec.zoneID))])
    }

    func enqueueSaves(_ ids: [CKRecord.ID]) {
        guard !ids.isEmpty else { return }
        engine?.state.add(pendingRecordZoneChanges: ids.map { .saveRecord($0) })
    }

    func fetchChanges() async throws {
        try await engine?.fetchChanges()
    }

    func sendChanges() async throws {
        try await engine?.sendChanges()
    }
}

/// Le délégué de CKSyncEngine. Le moteur l'appelle hors du fil principal ;
/// il passe tout au propriétaire, sur le fil principal.
private final class EngineBridge: CKSyncEngineDelegate, @unchecked Sendable {
    private weak var owner: CloudSyncEngine?

    init(owner: CloudSyncEngine) {
        self.owner = owner
    }

    func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
        guard let translated = Self.translate(event) else { return }
        let owner = self.owner
        await MainActor.run { owner?.onEvent?(translated) }
    }

    func nextRecordZoneChangeBatch(_ context: CKSyncEngine.SendChangesContext,
                                   syncEngine: CKSyncEngine) async -> CKSyncEngine.RecordZoneChangeBatch? {
        let scope = context.options.scope
        let ids: [CKRecord.ID] = syncEngine.state.pendingRecordZoneChanges.compactMap { change in
            guard scope.contains(change), case .saveRecord(let id) = change else { return nil }
            return id
        }
        guard !ids.isEmpty else { return nil }
        let owner = self.owner
        // Les fiches se construisent sur le fil principal, d'un coup.
        let built: Built? = await MainActor.run {
            guard let provider = owner?.recordProvider else { return nil }
            var result = Built()
            for id in ids where result.records.count < CloudSyncEngine.batchSize {
                if let record = provider(id) {
                    result.records.append(record)
                } else {
                    result.missing.append(id)
                }
            }
            return result
        }
        guard let built else { return nil }
        if !built.missing.isEmpty {
            syncEngine.state.remove(pendingRecordZoneChanges: built.missing.map { .saveRecord($0) })
        }
        guard !built.records.isEmpty else { return nil }
        return CKSyncEngine.RecordZoneChangeBatch(recordsToSave: built.records, recordIDsToDelete: [], atomicByZone: false)
    }

    private struct Built: @unchecked Sendable {
        var records: [CKRecord] = []
        var missing: [CKRecord.ID] = []
    }

    private static func translate(_ event: CKSyncEngine.Event) -> SyncEngineEvent? {
        switch event {
        case .stateUpdate(let update):
            guard let data = try? JSONEncoder().encode(update.stateSerialization) else { return nil }
            return .stateUpdate(data)
        case .accountChange(let change):
            switch change.changeType {
            case .signIn(let currentUser): return .accountSignedIn(userRecordName: currentUser.recordName)
            case .signOut: return .accountSignedOut
            case .switchAccounts(_, let currentUser): return .accountSwitched(userRecordName: currentUser.recordName)
            @unknown default: return nil
            }
        case .fetchedDatabaseChanges(let changes):
            return changes.deletions.contains { $0.zoneID == RecordCodec.zoneID } ? .zoneDeleted : nil
        case .fetchedRecordZoneChanges(let changes):
            return .fetchedRecords(modified: changes.modifications.map(\.record),
                                   deletedIDs: changes.deletions.map(\.recordID))
        case .sentRecordZoneChanges(let sent):
            let failed = sent.failedRecordSaves.map {
                FailedRecordSave(recordID: $0.record.recordID, code: $0.error.code, serverRecord: $0.error.serverRecord)
            }
            return .sentRecords(saved: sent.savedRecords, failed: failed)
        case .willFetchChanges: return .willFetch
        case .didFetchChanges: return .didFetch
        case .willSendChanges: return .willSend
        case .didSendChanges: return .didSend
        case .sentDatabaseChanges, .willFetchRecordZoneChanges, .didFetchRecordZoneChanges: return nil
        @unknown default: return nil
        }
    }
}
```

**À vérifier à la compilation** (signatures non vérifiables à la rédaction sur ce SDK précis) : `scope.contains(_:)` sur un `PendingRecordZoneChange` (utilisé tel quel par l'exemple officiel d'Apple), `CKSyncEngine.Event` et ses cas (`.willFetchChanges` etc. portent une valeur associée dans les SDK récents ; le motif sans parenthèses l'accepte). Si un cas manque ou change de nom, adapter `translate` sans changer `SyncEngineEvent`.

- [ ] **Step 6: Le coordinateur**

`src/HydroBar/HydroBarSync/SyncCoordinator.swift` :

```swift
//
//  SyncCoordinator.swift
//  HydroBar
//
//  Cycle de vie de la synchro (spec § 5.3) : barrière, démarrage, première
//  synchro, changements locaux, réception, erreurs, comptes, interrupteur.
//  Le moteur est derrière `SyncEngineDriving`, l'app derrière `SyncHost`.
//

import CloudKit
import Combine
import Foundation

/// Ce que la synchro demande à l'app. `HydrationManager` s'y conforme (Task 8).
protocol SyncHost: AnyObject {
    var syncLog: IntakeLog { get }
    var settingsSync: SettingsSyncStore { get }
    var journalChanges: AnyPublisher<HydrationStore.Change, Never> { get }
    /// Applique un lot fusionné : journal, réglages et effets (spec § 5.4).
    func applyRemoteSync(_ outcome: SyncMerge.Outcome)
    /// Sauvegarde JSON complète avant la première synchro ; `false` si elle échoue.
    func writeSyncBackup() -> Bool
}

@MainActor
final class SyncCoordinator: ObservableObject {
    struct Gate: Equatable {
        /// `HBCloudKitEnabled` vaut `YES` : le build est signé, avec ses entitlements.
        var cloudKitAvailable: Bool
        /// `-HBSync off` (Debug) ou tests.
        var forcedOff: Bool
        var entitlementUnlocked = SyncEntitlement.isUnlocked

        var allowsSync: Bool { cloudKitAvailable && !forcedOff && entitlementUnlocked }
    }

    static let fetchThrottle: TimeInterval = 30

    @Published private(set) var state: SyncState
    @Published private(set) var isEnabled: Bool
    /// Un autre compte iCloud attend « Fusionner » ou « Garder séparé ».
    @Published private(set) var pendingAccountQuestion = false

    let gate: Gate
    private let host: SyncHost
    private let driver: SyncEngineDriving
    private let store: SyncStateStore
    private let now: () -> Date
    private let calendar: () -> Calendar
    private var cancellables: Set<AnyCancellable> = []
    private var isStarting = false
    private var fetchAttempted = false
    private var quotaHitThisSession = false
    private var sawNewerSchema = false
    private var lastFetchRequest: Date?
    private var pendingAccountID: String?
    private var frozenState: SyncState?

    init(host: SyncHost, driver: SyncEngineDriving, store: SyncStateStore, gate: Gate,
         now: @escaping () -> Date = Date.init, calendar: @escaping () -> Calendar = { .current }) {
        self.host = host
        self.driver = driver
        self.store = store
        self.gate = gate
        self.now = now
        self.calendar = calendar
        isEnabled = store.isEnabled
        if gate.allowsSync && store.isEnabled {
            state = store.lastSync.map { .upToDate(lastSync: $0) } ?? .syncing
        } else {
            state = .disabled
        }
        driver.onEvent = { [weak self] event in self?.handle(event) }
        driver.recordProvider = { [weak self] id in self?.makeRecord(for: id) }
    }

    // MARK: - Démarrage

    private var canStart: Bool {
        gate.allowsSync && isEnabled && !driver.isRunning && !isStarting
            && !quotaHitThisSession && !pendingAccountQuestion
    }

    /// Au lancement de l'app : démarre en tâche de fond. `waitForFirstFetch`
    /// peut l'attendre aussitôt.
    func activate() {
        guard canStart else { return markIdle() }
        isStarting = true
        Task { await run() }
    }

    func start() async {
        guard canStart else { return markIdle() }
        isStarting = true
        await run()
    }

    private func markIdle() {
        if !gate.allowsSync || !isEnabled { setState(.disabled) }
    }

    private func run() async {
        defer { isStarting = false }
        subscribeToLocalChanges()
        guard !host.syncLog.isFromNewerVersion else { return setState(.newerVersionElsewhere) }
        switch await driver.accountStatus() {
        case .available:
            break
        case .noAccount, .restricted, .temporarilyUnavailable:
            return setState(.noAccount)
        case .couldNotDetermine:
            return setState(.error)
        @unknown default:
            return setState(.error)
        }
        setState(.syncing)
        if !store.firstSyncDone, !store.backupDone {
            guard host.writeSyncBackup() else { return setState(.error) }
            store.backupDone = true
        }
        driver.start(stateData: store.engineState)
        let waiting = store.takePendingRecordNames()
        driver.enqueueSaves(waiting.map { CKRecord.ID(recordName: $0, zoneID: RecordCodec.zoneID) })
        if !store.firstSyncDone { driver.ensureZone() }
        await syncRound()
    }

    /// Récupère puis envoie. La première récupération réussie termine la
    /// première synchro : tout ce qu'iCloud ne connaît pas part.
    private func syncRound() async {
        let fetched = await fetch()
        guard driver.isRunning else { return }
        if fetched, !store.firstSyncDone {
            uploadUnknownRecords()
            store.firstSyncDone = true
        }
        do {
            try await driver.sendChanges()
        } catch {
            note(error)
        }
    }

    private func fetch() async -> Bool {
        defer { fetchAttempted = true }
        do {
            try await driver.fetchChanges()
            return true
        } catch {
            note(error)
            return false
        }
    }

    private func uploadUnknownRecords() {
        let known = store.knownRecordNames
        let refs = SyncMapper.allRefs(in: host.syncLog, settingKeys: host.settingsSync.storedKeys)
            .filter { !known.contains($0.recordName) }
        driver.enqueueSaves(refs.map(RecordCodec.recordID(for:)))
    }

    private func note(_ error: Error) {
        switch (error as? CKError)?.code {
        case .networkUnavailable?, .networkFailure?, .serviceUnavailable?, .requestRateLimited?,
             .zoneBusy?, .operationCancelled?:
            // Le moteur réessaie seul ; l'état reste celui de la dernière synchro.
            setState(.upToDate(lastSync: store.lastSync))
        case .quotaExceeded?:
            hitQuota()
        case .notAuthenticated?:
            stopEngine()
            setState(.noAccount)
        default:
            setState(.error)
        }
    }

    // MARK: - Événements du moteur

    private func handle(_ event: SyncEngineEvent) {
        switch event {
        case .stateUpdate(let data):
            store.engineState = data
        case .accountSignedIn(let user):
            if let known = store.accountID, known != user {
                accountSwitched(to: user)
            } else {
                store.accountID = user
            }
        case .accountSignedOut:
            stopEngine()
            setState(.noAccount)
        case .accountSwitched(let user):
            accountSwitched(to: user)
        case .fetchedRecords(let modified, let deletedIDs):
            receive(modified, deletedIDs: deletedIDs)
        case .zoneDeleted:
            Task { await zoneWasDeleted() }
        case .sentRecords(let saved, let failed):
            sent(saved: saved, failed: failed)
        case .willFetch, .willSend:
            setState(.syncing)
        case .didFetch, .didSend:
            markUpToDate()
        }
    }

    private func receive(_ modified: [CKRecord], deletedIDs: [CKRecord.ID]) {
        for record in modified {
            store.setSystemFields(RecordCodec.systemFields(of: record), forRecordName: record.recordID.recordName)
        }
        // Une fiche effacée du serveur (à la main, depuis la console) : l'état
        // local la renvoie, s'il l'a encore.
        for id in deletedIDs {
            store.setSystemFields(nil, forRecordName: id.recordName)
        }
        store.saveSystemFields()
        merge(modified.compactMap(RecordCodec.decode))
        driver.enqueueSaves(deletedIDs)
    }

    private func merge(_ records: [SyncRecord]) {
        guard !records.isEmpty else { return }
        let settings = host.settingsSync
        let outcome = SyncMerge.apply(records, to: host.syncLog, settingKeys: SyncedSettings.keys,
                                      localSetting: { settings.syncedValue(forKey: $0) })
        if outcome.sawNewerSchema {
            sawNewerSchema = true
            setState(.newerVersionElsewhere)
        }
        if outcome.logChanged || !outcome.settings.isEmpty {
            host.applyRemoteSync(outcome)
        }
        driver.enqueueSaves(outcome.staleRemote.map(RecordCodec.recordID(for:)))
    }

    private func sent(saved: [CKRecord], failed: [FailedRecordSave]) {
        for record in saved {
            store.setSystemFields(RecordCodec.systemFields(of: record), forRecordName: record.recordID.recordName)
        }
        var retry: [CKRecord.ID] = []
        var serverRecords: [CKRecord] = []
        var overQuota: [CKRecord.ID] = []
        for failure in failed {
            let name = failure.recordID.recordName
            switch failure.code {
            case .serverRecordChanged:
                guard let server = failure.serverRecord else {
                    retry.append(failure.recordID)
                    continue
                }
                store.setSystemFields(RecordCodec.systemFields(of: server), forRecordName: name)
                serverRecords.append(server)
            case .zoneNotFound:
                driver.ensureZone()
                store.setSystemFields(nil, forRecordName: name)
                retry.append(failure.recordID)
            case .unknownItem:
                store.setSystemFields(nil, forRecordName: name)
                retry.append(failure.recordID)
            case .quotaExceeded:
                overQuota.append(failure.recordID)
            default:
                // Réseau, service, limite de débit : le moteur réessaie seul.
                break
            }
        }
        store.saveSystemFields()
        if !overQuota.isEmpty {
            store.addPendingRecordNames(overQuota.map(\.recordName))
            return hitQuota()
        }
        merge(serverRecords.compactMap(RecordCodec.decode))
        driver.enqueueSaves(retry)
    }

    private func hitQuota() {
        quotaHitThisSession = true
        stopEngine()
        setState(.quotaFull)
    }

    private func accountSwitched(to user: String) {
        _ = host.writeSyncBackup()
        stopEngine()
        store.clear()
        // La sauvegarde vient d'être écrite : la première synchro du nouveau
        // compte n'en refait pas.
        store.backupDone = true
        pendingAccountID = user
        pendingAccountQuestion = true
        setState(.accountChanged)
    }

    /// L'utilisateur a effacé les données iCloud de l'app. Rien n'est effacé
    /// ici : on repart d'une première synchro, qui renvoie tout.
    private func zoneWasDeleted() async {
        stopEngine()
        store.clear()
        await start()
    }

    private func markUpToDate() {
        guard driver.isRunning else { return }
        let date = now()
        store.lastSync = date
        setState(.upToDate(lastSync: date))
    }

    private func stopEngine() {
        if driver.isRunning { driver.stop() }
    }

    private func setState(_ new: SyncState) {
        guard frozenState == nil else { return }
        if sawNewerSchema {
            switch new {
            case .syncing, .upToDate: return
            default: break
            }
        }
        state = new
    }

    // MARK: - Changements locaux

    private func subscribeToLocalChanges() {
        guard cancellables.isEmpty else { return }
        host.journalChanges
            .sink { [weak self] change in
                Self.onMain { self?.enqueue(change) }
            }
            .store(in: &cancellables)
        host.settingsSync.onLocalChange = { [weak self] key in
            Self.onMain { self?.enqueue(refs: [.setting(key)]) }
        }
    }

    /// Presque tout arrive du fil principal ; une intention Raccourcis peut
    /// écrire un réglage d'ailleurs.
    private nonisolated static func onMain(_ work: @escaping @MainActor () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated(work)
        } else {
            Task { @MainActor in work() }
        }
    }

    private func enqueue(_ change: HydrationStore.Change) {
        let refs = SyncMapper.refs(for: change, calendar: calendar())
            ?? SyncMapper.allRefs(in: host.syncLog, settingKeys: host.settingsSync.storedKeys)
        enqueue(refs: refs)
    }

    private func enqueue(refs: [SyncRecordRef]) {
        guard gate.allowsSync, isEnabled, !refs.isEmpty else { return }
        if driver.isRunning {
            driver.enqueueSaves(refs.map(RecordCodec.recordID(for:)))
        } else {
            store.addPendingRecordNames(refs.map(\.recordName))
        }
    }

    private func makeRecord(for id: CKRecord.ID) -> CKRecord? {
        let log = host.syncLog
        let settings = host.settingsSync
        guard let ref = SyncMapper.ref(forRecordName: id.recordName, in: log, settingKeys: SyncedSettings.keys),
              let record = SyncMapper.record(for: ref, in: log, setting: { settings.syncedValue(forKey: $0) })
        else { return nil }
        let base = store.systemFields(forRecordName: id.recordName).flatMap(RecordCodec.record(fromSystemFields:))
        return RecordCodec.encode(record, onto: base)
    }

    // MARK: - Actions

    /// Passage au premier plan (iPhone), ouverture du popover (Mac) : au plus
    /// une récupération toutes les 30 s.
    @discardableResult
    func requestFetchIfStale() -> Task<Void, Never>? {
        let current = now()
        if let last = lastFetchRequest, current.timeIntervalSince(last) < Self.fetchThrottle { return nil }
        lastFetchRequest = current
        return Task { await syncNow() }
    }

    /// « Synchroniser maintenant ».
    func syncNow() async {
        if driver.isRunning {
            await syncRound()
        } else {
            await start()
        }
    }

    /// L'interrupteur « Synchroniser avec iCloud ». Coupé : moteur arrêté,
    /// état effacé, données locales et iCloud intactes. Rallumé : nouvelle
    /// première synchro, sans perte grâce aux pierres tombales.
    func setEnabled(_ enabled: Bool) async {
        guard enabled != isEnabled else { return }
        isEnabled = enabled
        store.isEnabled = enabled
        if enabled {
            await start()
        } else {
            stopEngine()
            store.clear()
            cancellables.removeAll()
            host.settingsSync.onLocalChange = nil
            setState(.disabled)
        }
    }

    /// Réponse à « Nouveau compte iCloud. Fusionner vos données avec ce compte ? ».
    func resolveNewAccount(merge: Bool) async {
        guard pendingAccountQuestion else { return }
        pendingAccountQuestion = false
        store.accountID = pendingAccountID
        pendingAccountID = nil
        if merge {
            await start()
        } else {
            await setEnabled(false)
        }
    }

    /// Premier lancement de l'iPhone (spec § 7) : attend au plus `timeout` la
    /// première récupération. Rend la main tout de suite si rien ne tourne.
    func waitForFirstFetch(timeout: Duration) async {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: timeout)
        while !fetchAttempted, isStarting || driver.isRunning, clock.now < deadline {
            try? await Task.sleep(for: .milliseconds(100))
        }
    }

    #if DEBUG
    /// `-HBSyncState <nom>` : fige l'état affiché, pour les captures.
    func freezeStateForScreenshots(_ frozen: SyncState) {
        state = frozen
        frozenState = frozen
    }
    #endif
}
```

`src/HydroBar/HydroBarSync/AppSync.swift` :

```swift
//
//  AppSync.swift
//  HydroBar
//
//  Le coordinateur de l'app et sa barrière (spec § 8, « Builds de test »).
//

import Foundation

@MainActor
enum AppSync {
    static let containerIdentifier = "iCloud.com.adxcool.HydroBar"

    static let coordinator: SyncCoordinator = {
        let manager = HydrationManager.shared
        return SyncCoordinator(host: manager,
                               driver: CloudSyncEngine(containerIdentifier: containerIdentifier),
                               store: SyncStateStore(directory: IntakeLogStore.applicationSupport().directory),
                               gate: gate(cloudKitFlag: Bundle.main.object(forInfoDictionaryKey: "HBCloudKitEnabled"),
                                          defaults: .standard,
                                          environment: ProcessInfo.processInfo.environment))
    }()

    /// `HBCloudKitEnabled` vaut `$(CODE_SIGNING_ALLOWED)` : `NO` dans les
    /// builds de test et la CI, qui n'ont pas d'entitlements iCloud.
    static func gate(cloudKitFlag: Any?, defaults: UserDefaults, environment: [String: String]) -> SyncCoordinator.Gate {
        var forcedOff = environment["XCTestConfigurationFilePath"] != nil
        #if DEBUG
        if defaults.string(forKey: "HBSync") == "off" { forcedOff = true }
        #endif
        return SyncCoordinator.Gate(cloudKitAvailable: (cloudKitFlag as? String) == "YES", forcedOff: forcedOff)
    }
}
```

`AppSync.coordinator` référence `HydrationManager.shared` comme `SyncHost` : la conformance arrive à la Task 8. Pour que cette tâche compile seule, ajouter dès maintenant le fichier `src/HydroBar/HydroBarShared/HydrationManager+Sync.swift` avec une conformance minimale, que la Task 8 complète :

```swift
//
//  HydrationManager+Sync.swift
//  HydroBar
//
//  Le manager vu par la synchro (`SyncHost`). Complété à la Task 8.
//

import Combine
import Foundation

extension HydrationManager: SyncHost {
    var syncLog: IntakeLog { journal.log }

    var journalChanges: AnyPublisher<HydrationStore.Change, Never> { journal.changes.eraseToAnyPublisher() }

    func applyRemoteSync(_ outcome: SyncMerge.Outcome) {
        // Task 8.
    }

    func writeSyncBackup() -> Bool {
        // Task 8.
        false
    }
}
```

Et, dans `HydrationManager.swift`, sous `let journal: HydrationStore` :

```swift
    /// Tampons et observation des réglages synchronisés (spec § 6.1).
    let settingsSync = SettingsSyncStore()
```

(Ajouter `HydroBarShared/HydrationManager+Sync.swift` et `HydroBarShared/HydrationManager.swift` à la liste des fichiers de ce commit.)

- [ ] **Step 7: La barrière dans les Info.plist**

Dans `src/HydroBar/HydroBar/Info.plist` et `src/HydroBar/HydroBariOS/Info.plist`, avant `</dict>` final :

```xml
	<key>HBCloudKitEnabled</key>
	<string>$(CODE_SIGNING_ALLOWED)</string>
```

- [ ] **Step 8: Lancer les tests**

Run: TEST_ONE `RecordCodecTests`, puis `SyncCoordinatorTests`
Expected: tout passe (7 + 18 tests).

- [ ] **Step 9: Vérifier la barrière et l'isolement de CloudKit**

Run: TEST (il construit l'app Mac Debug dans `build/dd`), BUILD_IOS, puis :

```bash
plutil -p build/dd/Build/Products/Debug/HydroBar.app/Contents/Info.plist | grep HBCloudKitEnabled
plutil -p build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app/Info.plist | grep HBCloudKitEnabled
otool -L build/dd/Build/Products/Debug/HydroBar.app/Contents/MacOS/HydroBar | grep -c CloudKit
for appex in $(find build/dd/Build/Products/Debug/HydroBar.app build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app -name '*.appex'); do
  name=$(basename "$appex" .appex)
  bin=$(find "$appex" -type f -name "$name" | head -1)
  echo "$name: $(otool -L "$bin" | grep -c CloudKit)"
done
grep -rl "import CloudKit" src/HydroBar --include='*.swift' | grep -v -e '/HydroBarSync/' -e '/HydroBarTests/'
```

Expected :
- les deux `plutil` affichent `"HBCloudKitEnabled" => "NO"` ;
- l'app Mac lie CloudKit (`1` ou plus) ;
- chaque extension de widget affiche `0` ;
- le dernier `grep` n'affiche rien (CloudKit n'est importé que dans `HydroBarSync/` et les tests).

- [ ] **Step 10: Vérifier**

Run: TEST, COUNT, GUARDS, BUILD_IOS, BUILD_APPSTORE, LINT
Expected: `TEST SUCCEEDED`, COUNT `"passedTests" : 369`, `"failedTests" : 0` ; builds `BUILD SUCCEEDED` ; pas d'erreur de lint.

- [ ] **Step 11: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sync-boissons" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarSync src/HydroBar/HydroBar.xcodeproj/project.pbxproj \
  src/HydroBar/HydroBar/Info.plist src/HydroBar/HydroBariOS/Info.plist \
  src/HydroBar/HydroBarShared/HydrationManager+Sync.swift src/HydroBar/HydroBarShared/HydrationManager.swift \
  src/HydroBar/HydroBarTests/RecordCodecTests.swift src/HydroBar/HydroBarTests/SyncCoordinatorTests.swift
git status --short   # rien d'autre de modifié
git commit -m "Synchro : dossier HydroBarSync (CKSyncEngine, codec, coordinateur), coupée hors build signé

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 8: Brancher la synchro dans les apps

**Files:**
- Modify: `src/HydroBar/HydroBarCore/SyncState.swift` (`SyncBackup`)
- Modify: `src/HydroBar/HydroBarShared/HydrationManager+Sync.swift` (conformance complète)
- Modify: `src/HydroBar/HydroBarShared/HydrationManager.swift` (visibilités, `startObserving`)
- Modify: `src/HydroBar/HydroBariOS/AppDelegate.swift`, `src/HydroBar/HydroBariOS/HydroBariOSApp.swift`
- Modify: `src/HydroBar/HydroBar/HydroBarApp.swift`
- Create: `src/HydroBar/HydroBarTests/SyncBackupTests.swift`

**Interfaces:**
- Consumes: Task 7 (`SyncHost`, `AppSync.coordinator`, `activate()`, `requestFetchIfStale()`, `waitForFirstFetch(timeout:)`, `gate`), Task 6 (`SyncMerge.Outcome`, `SettingsSyncStore.applyRemote`, `startObserving`), Task 3 (`HydrationStore.applyRemote`, `DataPortability.backupJSON`), Task 4 (`QuickPresetStorage.hasStored(in:)`).
- Produces:
  - `enum SyncBackup { static let folderName = "Backups"; fileName(at:timeZone:); write(_:in:at:fileManager:) throws -> URL }`
  - `HydrationManager.applyRemoteSync(_:)`, `writeSyncBackup()`, `remoteSettingsDidChange()`, `isLogReadOnly`

**Ce que fait une réception (spec § 5.4) :** réglages écrits (sans tampon local ni renvoi), journal remplacé sans pile d'annulation ni émission, anneau / journal / widget rafraîchis (le widget par l'écriture différée de 0,5 s existante), « dernière prise » avancée si la prise reçue est plus récente, notification de rappel affichée retirée si une prise du jour arrive, rappels replanifiés, fête de l'objectif possible (une fois par jour et par appareil, règle existante). Ni haptique, ni son, ni `intakeAdded`.

- [ ] **Step 1: Test qui échoue**

`src/HydroBar/HydroBarTests/SyncBackupTests.swift` :

```swift
//
//  SyncBackupTests.swift
//  HydroBarTests
//
//  Sauvegarde automatique avant la première synchro (spec § 5.3, point 2).
//

import Testing
import Foundation
@testable import HydroBar

private let moment = Date(timeIntervalSince1970: 1_790_000_000) // 2026-09-21 14:13:20 UTC

@Test func theBackupNameCarriesTheDateAndTime() {
    #expect(SyncBackup.fileName(at: moment, timeZone: TimeZone(identifier: "UTC")!)
            == "avant-synchro-2026-09-21-141320.json")
}

@Test func theBackupGoesInTheBackupsFolderAndNeverOverwrites() throws {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("HydroBarTests.backup.\(UUID().uuidString)", isDirectory: true)
    let url = try SyncBackup.write(Data("{}".utf8), in: directory, at: moment)
    #expect(url.deletingLastPathComponent().lastPathComponent == "Backups")
    #expect(try Data(contentsOf: url) == Data("{}".utf8))
    #expect(throws: (any Error).self) {
        try SyncBackup.write(Data("[]".utf8), in: directory, at: moment)
    }
    #expect(try Data(contentsOf: url) == Data("{}".utf8))
}
```

Run: TEST_ONE `SyncBackupTests`
Expected: échec de compilation (`SyncBackup` inconnu).

- [ ] **Step 2: `SyncBackup`**

À la fin de `src/HydroBar/HydroBarCore/SyncState.swift` :

```swift
/// Sauvegarde JSON écrite avant la première synchro d'un appareil, et avant
/// de passer à un autre compte iCloud : Application Support/HydroBar/Backups/
/// avant-synchro-<date>.json. Jamais écrasée.
enum SyncBackup {
    static let folderName = "Backups"

    static func fileName(at date: Date, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd-HHmmss"
        return "avant-synchro-\(formatter.string(from: date)).json"
    }

    @discardableResult
    static func write(_ data: Data, in directory: URL, at date: Date,
                      fileManager: FileManager = .default) throws -> URL {
        let folder = directory.appendingPathComponent(folderName, isDirectory: true)
        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(fileName(at: date))
        try data.write(to: url, options: .withoutOverwriting)
        return url
    }
}
```

Run: TEST_ONE `SyncBackupTests`
Expected: 2 tests passent.

- [ ] **Step 3: Visibilités du manager**

`HydrationManager+Sync.swift` est un autre fichier : il a besoin de membres aujourd'hui `private`. Dans `src/HydroBar/HydroBarShared/HydrationManager.swift`, retirer seulement le mot `private` de :
- `private let logFile: IntakeLogStore` (l. 320) ;
- `@AppStorage("lastWaterAddedDate") private var lastWaterAddedDateString` (l. 407) ;
- `private func rollOverIfNewDay() -> Bool` (l. 654) ;
- `private func celebrateIfGoalJustReached(previousTotal:)` (l. 863) ;
- `private func getLastWaterAddedDate() -> Date?` (l. 953).

(`publishJournal()` et `syncToAppGroup()` le sont déjà depuis la Task 4. Les numéros de ligne sont ceux d'avant le plan : chercher les déclarations par leur nom.)

Puis, dans `init`, après `migrateLegacyPresetsIfNeeded()` et l'appel Debug `applyDrinkDemoIfRequested()` (Tasks 4 et 5) :

```swift
        // Les réglages synchronisés sont observés à partir d'ici : la
        // migration des touches, juste au-dessus, n'est pas une modification.
        settingsSync.startObserving()
```

- [ ] **Step 4: Le manager comme hôte de la synchro**

Remplacer `src/HydroBar/HydroBarShared/HydrationManager+Sync.swift` par :

```swift
//
//  HydrationManager+Sync.swift
//  HydroBar
//
//  Le manager vu par la synchro (`SyncHost`) : ce que fait une réception
//  (spec § 5.4) et la sauvegarde d'avant la première synchro.
//

import Combine
import Foundation

extension HydrationManager: SyncHost {
    var syncLog: IntakeLog { journal.log }

    var journalChanges: AnyPublisher<HydrationStore.Change, Never> {
        journal.changes.eraseToAnyPublisher()
    }

    /// Le journal vient d'une version plus récente de HydroBar : rien ne
    /// s'écrit, ni ici ni vers iCloud.
    var isLogReadOnly: Bool { journal.isReadOnly }

    /// Une réception : comme une prise locale pour l'anneau, le journal, le
    /// widget, l'allure et les rappels ; sans retour haptique, sans son et
    /// sans pile d'annulation.
    func applyRemoteSync(_ outcome: SyncMerge.Outcome) {
        rollOverIfNewDay()
        let previousTotal = journal.todayTotal
        var settingsChanged = false
        for update in outcome.settings {
            if settingsSync.applyRemote(update) { settingsChanged = true }
        }
        if outcome.logChanged {
            journal.applyRemote(outcome.log)
        }
        publishJournal()
        if settingsChanged {
            remoteSettingsDidChange()
        }

        let now = Date()
        // Les rappels partent de la dernière prise, d'où qu'elle vienne.
        let latest = outcome.addedEvents.filter { !$0.isAggregate && $0.date <= now }.map(\.date).max()
        if let latest, getLastWaterAddedDate().map({ latest > $0 }) ?? true {
            lastWaterAddedDateString = DateFormat.iso8601.string(from: latest)
        }
        // Bu sur l'autre appareil : le rappel affiché ici n'a plus lieu d'être.
        if outcome.addedEvents.contains(where: { journal.calendar.isDate($0.date, inSameDayAs: now) }) {
            showReminderBadge = false
            clearDeliveredReminders()
        }
        scheduleNotifications()
        celebrateIfGoalJustReached(previousTotal: previousTotal)
        syncToAppGroup()
    }

    /// Les réglages reçus sont écrits directement dans UserDefaults : les
    /// `didSet` des `@AppStorage` ne passent pas. On refait ici ce qu'ils font.
    func remoteSettingsDidChange() {
        objectWillChange.send()
        // Unité et touches : les boutons des notifications les affichent.
        refreshNotificationCategories()
        updateCallDetector()
        if notificationsEnabled {
            checkReminderStatus()
        } else {
            showReminderBadge = false
        }
        // Objectif par défaut ou par jour de semaine changé : le jour en cours
        // se juge contre le nouvel objectif.
        if journal.log.goal(on: Date(), calendar: journal.calendar) != targetMl {
            goalDidChange()
        }
    }

    func writeSyncBackup() -> Bool {
        do {
            let data = try DataPortability.backupJSON(from: journal.log)
            try SyncBackup.write(data, in: logFile.directory, at: Date())
            return true
        } catch {
            Self.logger.error("Sauvegarde d'avant synchro impossible: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }
}
```

- [ ] **Step 5: Démarrage, premier plan, popover**

`src/HydroBar/HydroBariOS/AppDelegate.swift`, dans `application(_:didFinishLaunchingWithOptions:)`, après `_ = HydrationManager.shared` :

```swift
        let sync = AppSync.coordinator
        sync.activate()
        // Les notifications silencieuses de CloudKit réveillent CKSyncEngine.
        if sync.gate.allowsSync { application.registerForRemoteNotifications() }
```

`src/HydroBar/HydroBariOS/HydroBariOSApp.swift`, `RootView` :

1. Dans `.onChange(of: scenePhase)`, le cas `.active` devient :

```swift
                case .active:
                    manager.catchUp()
                    AppSync.coordinator.requestFetchIfStale()
```

2. Remplacer `.onAppear { … }` par une tâche qui, au premier lancement, attend au plus 3 s les données d'un autre appareil avant de décider de l'accueil (spec § 7). Le voile reste posé pendant l'attente :

```swift
            .task {
                var needsOnboarding = onboardingIsNeeded()
                // Premier lancement : une synchro qui démarre peut apporter les
                // réglages et le journal du Mac. L'accueil est alors sauté.
                if needsOnboarding, Self.debugScreen != "onboarding" {
                    await AppSync.coordinator.waitForFirstFetch(timeout: .seconds(3))
                    needsOnboarding = onboardingIsNeeded()
                }
                if needsOnboarding && showsLaunchVeil {
                    // Sous le voile, l'accueil est déjà là quand il s'efface,
                    // au lieu de monter par-dessus l'écran Aujourd'hui.
                    var instant = Transaction()
                    instant.disablesAnimations = true
                    withTransaction(instant) { showsOnboarding = true }
                } else {
                    showsOnboarding = needsOnboarding
                }
                liftLaunchVeil()
            }
```

et ajouter, à côté de `liftLaunchVeil()` :

```swift
    /// Accueil forcé (`-HBScreen onboarding`) pour les captures, sans toucher
    /// à hasCompletedOnboarding ; sinon, seulement pour une installation vierge.
    private func onboardingIsNeeded() -> Bool {
        Self.debugScreen == "onboarding" || OnboardingGate.isNeeded(
            completed: UserDefaults.standard.bool(forKey: OnboardingGate.completedKey),
            hasEvents: !manager.log.events.isEmpty,
            hasStoredGoal: UserDefaults.standard.object(forKey: "targetMl") != nil,
            hasStoredPresets: QuickPresetStorage.hasStored(in: .standard))
    }
```

`src/HydroBar/HydroBar/HydroBarApp.swift` :

1. À la fin de `applicationDidFinishLaunching(_:)` :

```swift
        let sync = AppSync.coordinator
        sync.activate()
        // Les notifications silencieuses de CloudKit réveillent CKSyncEngine.
        if sync.gate.allowsSync { NSApplication.shared.registerForRemoteNotifications() }
```

2. Dans `togglePopover(for:)`, branche `else`, juste avant `popover.show(…)` :

```swift
            // À l'ouverture : les prises de l'iPhone, au plus une fois toutes les 30 s.
            AppSync.coordinator.requestFetchIfStale()
```

- [ ] **Step 6: Vérifier**

Run: TEST, COUNT, GUARDS, BUILD_IOS, BUILD_APPSTORE, LINT
Expected: `TEST SUCCEEDED`, COUNT `"passedTests" : 371`, `"failedTests" : 0` ; builds `BUILD SUCCEEDED` ; pas d'erreur de lint (`HydrationManager.swift` n'a gagné que trois lignes).

Lancement au simulateur, synchro coupée par la barrière (`HBCloudKitEnabled = NO`) : SIM, puis

```bash
xcrun simctl uninstall $DEV com.adxcool.HydroBar
xcrun simctl install $DEV build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app
xcrun simctl launch $DEV com.adxcool.HydroBar && sleep 2
xcrun simctl io $DEV screenshot build/sync-first-launch.png
```

Expected (lire la capture) : l'accueil s'affiche sans attente perceptible (la barrière fermée rend la main tout de suite).

- [ ] **Step 7: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sync-boissons" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/SyncState.swift src/HydroBar/HydroBarShared/HydrationManager+Sync.swift \
  src/HydroBar/HydroBarShared/HydrationManager.swift src/HydroBar/HydroBariOS/AppDelegate.swift \
  src/HydroBar/HydroBariOS/HydroBariOSApp.swift src/HydroBar/HydroBar/HydroBarApp.swift \
  src/HydroBar/HydroBarTests/SyncBackupTests.swift
git status --short   # rien d'autre de modifié
git commit -m "Synchro branchée : réception comme une prise locale, sauvegarde, attente du premier lancement iPhone

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 9: Interface de la synchro

**Files:**
- Create: `src/HydroBar/HydroBarUI/SyncStatusText.swift`, `src/HydroBar/HydroBarUI/ReadOnlyNotice.swift`
- Create: `src/HydroBar/HydroBariOS/SyncSettingsSection.swift`, `src/HydroBar/HydroBar/SyncSettingsCard.swift`
- Modify: `src/HydroBar/HydroBariOS/DataSettingsForm.swift`, `src/HydroBar/HydroBariOS/HydroBariOSApp.swift`, `src/HydroBar/HydroBariOS/TodayView.swift`
- Modify: `src/HydroBar/HydroBar/GeneralSettingsPage.swift`, `src/HydroBar/HydroBar/HydroBarApp.swift`, `src/HydroBar/HydroBar/MainView.swift`
- Modify: `src/HydroBar/HydroBarSync/AppSync.swift` (`-HBSyncState`)
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings`
- Create: `src/HydroBar/HydroBarTests/SyncStatusTextTests.swift`

**Interfaces:**
- Consumes: Task 7 (`SyncCoordinator.state`, `isEnabled`, `gate`, `pendingAccountQuestion`, `setEnabled(_:)`, `syncNow()`, `resolveNewAccount(merge:)`, `freezeStateForScreenshots(_:)`), Task 8 (`isLogReadOnly`), Task 6 (`SyncState`, `init?(debugName:now:)`).
- Produces: `enum SyncStatusText { static func text(for:now:) -> String }`, `struct ReadOnlyNotice: View`, `struct SyncSettingsSection: View` (iPhone), `struct SyncSettingsCard: View` (Mac).

**Textes (spec § 7, en vouvoiement pour le français, comme le reste du catalogue) :**

| État | Anglais (clé) | Français |
|---|---|---|
| à jour | `Up to date · %@` / `Up to date` | À jour · il y a 2 min / À jour |
| en cours | `Syncing…` | Synchronisation… |
| sans compte | `No iCloud Account` | Aucun compte iCloud |
| quota | `iCloud Is Full` | iCloud est plein |
| version plus récente | `Update HydroBar on this device` | Mettez HydroBar à jour sur cet appareil |
| coupée | `Off` | Désactivée |
| autre compte | `Sync paused` | Synchronisation en pause |
| erreur | `Sync error` | Erreur de synchronisation |

- [ ] **Step 1: Test qui échoue**

`src/HydroBar/HydroBarTests/SyncStatusTextTests.swift` :

```swift
//
//  SyncStatusTextTests.swift
//  HydroBarTests
//
//  Chaque état de la synchro a son libellé (spec § 7).
//

import Testing
import Foundation
@testable import HydroBar

@Test func everySyncStateHasItsOwnLabel() {
    let now = Date(timeIntervalSince1970: 1_790_000_000)
    let states: [SyncState] = [.disabled, .syncing, .upToDate(lastSync: nil), .upToDate(lastSync: now.addingTimeInterval(-120)),
                               .noAccount, .quotaFull, .newerVersionElsewhere, .accountChanged, .error]
    let labels = states.map { SyncStatusText.text(for: $0, now: now) }
    #expect(Set(labels).count == states.count)
    #expect(labels.allSatisfy { !$0.isEmpty })
    // « À jour · il y a 2 min » : la date relative est dans le libellé.
    let relative = RelativeDateTimeFormatter()
    relative.unitsStyle = .abbreviated
    #expect(labels[3].contains(relative.localizedString(for: now.addingTimeInterval(-120), relativeTo: now)))
}
```

Run: TEST_ONE `SyncStatusTextTests`
Expected: échec de compilation (`SyncStatusText` inconnu).

- [ ] **Step 2: Libellé et avis de lecture seule**

`src/HydroBar/HydroBarUI/SyncStatusText.swift` :

```swift
//
//  SyncStatusText.swift
//  HydroBar
//
//  Ligne d'état de la section iCloud (spec § 7), iPhone et Mac.
//

import Foundation

enum SyncStatusText {
    static func text(for state: SyncState, now: Date) -> String {
        switch state {
        case .disabled:
            return String(localized: "Off", comment: "iCloud sync status: turned off")
        case .syncing:
            return String(localized: "Syncing…", comment: "iCloud sync status: in progress")
        case .upToDate(let lastSync?):
            let relative = RelativeDateTimeFormatter()
            relative.unitsStyle = .abbreviated
            return String(format: String(localized: "Up to date · %@",
                                         comment: "iCloud sync status; %@ is a relative time such as 2 min ago"),
                          relative.localizedString(for: min(lastSync, now), relativeTo: now))
        case .upToDate(nil):
            return String(localized: "Up to date", comment: "iCloud sync status without a known time")
        case .noAccount:
            return String(localized: "No iCloud Account", comment: "iCloud sync status: no account on this device")
        case .quotaFull:
            return String(localized: "iCloud Is Full", comment: "iCloud sync status: storage quota exceeded")
        case .newerVersionElsewhere:
            return String(localized: "Update HydroBar on this device",
                          comment: "iCloud sync status: data comes from a newer version of the app")
        case .accountChanged:
            return String(localized: "Sync paused", comment: "iCloud sync status: waiting for the new account question")
        case .error:
            return String(localized: "Sync error", comment: "iCloud sync status: unexpected error")
        }
    }
}
```

`src/HydroBar/HydroBarUI/ReadOnlyNotice.swift` :

```swift
//
//  ReadOnlyNotice.swift
//  HydroBar
//
//  Le journal vient d'une version plus récente (spec § 4) : rien ne
//  s'enregistre. On le dit au-dessus des touches plutôt que d'ignorer les
//  taps sans explication.
//

import SwiftUI

struct ReadOnlyNotice: View {
    var body: some View {
        Label {
            Text("This data comes from a newer version of HydroBar. Update HydroBar on this device to keep logging.",
                 comment: "Notice when the intake log was written by a newer version")
        } icon: {
            Image(systemName: "arrow.down.app")
        }
        #if os(iOS)
        .font(BrandFonts.text(14, weight: .medium, relativeTo: .footnote))
        .foregroundStyle(Brand.labelOnDark)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Brand.pillFill))
        #else
        .font(Theme.Font.callout)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        #endif
        .accessibilityElement(children: .combine)
    }
}
```

Placement :
- `HydroBariOS/TodayView.swift`, `controls` : première ligne du `VStack(spacing: 12)`, `if manager.isLogReadOnly { ReadOnlyNotice() }`.
- `HydroBar/MainView.swift` : juste avant le commentaire `// Grille Presets`, `if manager.isLogReadOnly { ReadOnlyNotice().padding(.horizontal, 20) }`.

- [ ] **Step 3: Section iCloud (iPhone)**

`src/HydroBar/HydroBariOS/SyncSettingsSection.swift` :

```swift
//
//  SyncSettingsSection.swift
//  HydroBariOS
//
//  Réglages › Données › iCloud (spec § 7). Feuille au thème du système.
//

import SwiftUI

struct SyncSettingsSection: View {
    @ObservedObject var sync: SyncCoordinator

    var body: some View {
        Section {
            Toggle(isOn: Binding(get: { sync.isEnabled },
                                 set: { enabled in Task { await sync.setEnabled(enabled) } })) {
                Text("Sync with iCloud", comment: "Toggle: iCloud sync")
            }
            .disabled(!sync.gate.allowsSync)
            TimelineView(.periodic(from: .now, by: 30)) { context in
                Text(verbatim: SyncStatusText.text(for: sync.state, now: context.date))
                    .foregroundStyle(.secondary)
            }
            Button(String(localized: "Sync Now", comment: "Button: sync with iCloud right away")) {
                Task { await sync.syncNow() }
            }
            .disabled(!sync.isEnabled || !sync.gate.allowsSync || sync.state == .syncing)
        } header: {
            Text(verbatim: "iCloud")
        } footer: {
            Text("Your data goes through your private iCloud. HydroBar has no server.",
                 comment: "Explanation under the iCloud sync settings")
        }
    }
}
```

`HydroBariOS/DataSettingsForm.swift` : première section du `Form`, avant la section d'export :

```swift
            SyncSettingsSection(sync: AppSync.coordinator)
```

- [ ] **Step 4: Carte iCloud (Mac)**

`src/HydroBar/HydroBar/SyncSettingsCard.swift` :

```swift
//
//  SyncSettingsCard.swift
//  HydroBar
//
//  Réglages › Général › iCloud sur Mac (spec § 7), en composants natifs.
//

import SwiftUI

struct SyncSettingsCard: View {
    @ObservedObject var sync: SyncCoordinator

    var body: some View {
        SettingsCard(title: Text(verbatim: "iCloud"),
                     footer: Text("Your data goes through your private iCloud. HydroBar has no server.",
                                  comment: "Explanation under the iCloud sync settings")) {
            LabeledContent {
                Toggle(isOn: Binding(get: { sync.isEnabled },
                                     set: { enabled in Task { await sync.setEnabled(enabled) } })) {
                    Text("Sync with iCloud", comment: "Toggle: iCloud sync")
                }
                .labelsHidden()
                .disabled(!sync.gate.allowsSync)
            } label: {
                Text("Sync with iCloud", comment: "Toggle: iCloud sync")
            }
            LabeledContent {
                Button(String(localized: "Sync Now", comment: "Button: sync with iCloud right away")) {
                    Task { await sync.syncNow() }
                }
                .controlSize(.small)
                .disabled(!sync.isEnabled || !sync.gate.allowsSync || sync.state == .syncing)
            } label: {
                TimelineView(.periodic(from: .now, by: 30)) { context in
                    Text(verbatim: SyncStatusText.text(for: sync.state, now: context.date))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
```

`HydroBar/GeneralSettingsPage.swift`, `body` : `SyncSettingsCard(sync: AppSync.coordinator)` juste avant `DataSettingsSection(manager: manager)`.

- [ ] **Step 5: La question du nouveau compte**

iPhone, `HydroBariOS/HydroBariOSApp.swift`, `RootView` : ajouter la propriété

```swift
    @ObservedObject private var sync = AppSync.coordinator
```

et, après `.fullScreenCover { … }` :

```swift
            .alert(Text("New iCloud account. Merge your data with this account?",
                        comment: "Question when the device signs in to another iCloud account"),
                   isPresented: Binding(get: { sync.pendingAccountQuestion }, set: { _ in })) {
                Button(String(localized: "Merge", comment: "Button: merge local data with the new iCloud account")) {
                    Task { await sync.resolveNewAccount(merge: true) }
                }
                Button(String(localized: "Keep Separate", comment: "Button: do not merge with the new iCloud account"),
                       role: .cancel) {
                    Task { await sync.resolveNewAccount(merge: false) }
                }
            } message: {
                Text("Keep Separate turns iCloud sync off on this device. Your data stays here.",
                     comment: "Explanation of the new iCloud account question")
            }
```

Mac, `HydroBar/HydroBarApp.swift`, `AppDelegate` : une propriété `private var syncObservers: Set<AnyCancellable> = []`, et à la fin de `applicationDidFinishLaunching(_:)`, après `sync.activate()` (Task 8) :

```swift
        sync.$pendingAccountQuestion
            .removeDuplicates()
            .filter { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.askAboutNewICloudAccount() }
            .store(in: &syncObservers)
```

et la méthode :

```swift
    /// Spec § 5.3, point 5 : rien n'est fusionné sans accord.
    private func askAboutNewICloudAccount() {
        let alert = NSAlert()
        alert.messageText = String(localized: "New iCloud account. Merge your data with this account?",
                                   comment: "Question when the device signs in to another iCloud account")
        alert.informativeText = String(localized: "Keep Separate turns iCloud sync off on this device. Your data stays here.",
                                       comment: "Explanation of the new iCloud account question")
        alert.addButton(withTitle: String(localized: "Merge", comment: "Button: merge local data with the new iCloud account"))
        alert.addButton(withTitle: String(localized: "Keep Separate", comment: "Button: do not merge with the new iCloud account"))
        NSApp.activate()
        let merge = alert.runModal() == .alertFirstButtonReturn
        Task { await AppSync.coordinator.resolveNewAccount(merge: merge) }
    }
```

(`NSApp.activate()` existe depuis macOS 14. Si `HydroBarApp.swift` utilise déjà `NSApp.activate(ignoringOtherApps:)` ailleurs, garder la même forme que le reste du fichier.)

- [ ] **Step 6: `-HBSyncState` pour les captures**

`HydroBarSync/AppSync.swift`, dans la fermeture qui crée `coordinator`, remplacer le `return SyncCoordinator(…)` par une constante `let coordinator = SyncCoordinator(…)`, puis :

```swift
        #if DEBUG
        // `-HBSyncState uptodate|syncing|noaccount|quotafull|newer|accountchanged|error|disabled`
        if let name = UserDefaults.standard.string(forKey: "HBSyncState"),
           let state = SyncState(debugName: name, now: Date()) {
            coordinator.freezeStateForScreenshots(state)
        }
        #endif
        return coordinator
```

- [ ] **Step 7: Chaînes**

```bash
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings <<'EOF'
[
 {"key": "Off", "comment": "iCloud sync status: turned off",
  "de": "Aus", "es": "Desactivada", "fr": "Désactivée", "it": "Disattivata", "ja": "オフ", "nl": "Uit", "pt": "Desativada", "zh-Hans": "已关闭"},
 {"key": "Syncing…", "comment": "iCloud sync status: in progress",
  "de": "Wird synchronisiert …", "es": "Sincronizando…", "fr": "Synchronisation…", "it": "Sincronizzazione…",
  "ja": "同期中…", "nl": "Synchroniseren…", "pt": "Sincronizando…", "zh-Hans": "正在同步…"},
 {"key": "Up to date · %@", "comment": "iCloud sync status; %@ is a relative time such as 2 min ago",
  "de": "Aktuell · %@", "es": "Al día · %@", "fr": "À jour · %@", "it": "Aggiornato · %@",
  "ja": "最新 · %@", "nl": "Bijgewerkt · %@", "pt": "Atualizado · %@", "zh-Hans": "已是最新 · %@"},
 {"key": "Up to date", "comment": "iCloud sync status without a known time",
  "de": "Aktuell", "es": "Al día", "fr": "À jour", "it": "Aggiornato", "ja": "最新", "nl": "Bijgewerkt", "pt": "Atualizado", "zh-Hans": "已是最新"},
 {"key": "No iCloud Account", "comment": "iCloud sync status: no account on this device",
  "de": "Kein iCloud-Account", "es": "Sin cuenta de iCloud", "fr": "Aucun compte iCloud", "it": "Nessun account iCloud",
  "ja": "iCloudアカウントなし", "nl": "Geen iCloud-account", "pt": "Sem conta do iCloud", "zh-Hans": "无 iCloud 账户"},
 {"key": "iCloud Is Full", "comment": "iCloud sync status: storage quota exceeded",
  "de": "iCloud ist voll", "es": "iCloud está lleno", "fr": "iCloud est plein", "it": "iCloud è pieno",
  "ja": "iCloudの容量がいっぱいです", "nl": "iCloud is vol", "pt": "O iCloud está cheio", "zh-Hans": "iCloud 储存空间已满"},
 {"key": "Update HydroBar on this device", "comment": "iCloud sync status: data comes from a newer version of the app",
  "de": "Aktualisiere HydroBar auf diesem Gerät", "es": "Actualiza HydroBar en este dispositivo",
  "fr": "Mettez HydroBar à jour sur cet appareil", "it": "Aggiorna HydroBar su questo dispositivo",
  "ja": "このデバイスのHydroBarをアップデートしてください", "nl": "Werk HydroBar bij op dit apparaat",
  "pt": "Atualize o HydroBar neste dispositivo", "zh-Hans": "请在此设备上更新 HydroBar"},
 {"key": "Sync paused", "comment": "iCloud sync status: waiting for the new account question",
  "de": "Synchronisierung pausiert", "es": "Sincronización en pausa", "fr": "Synchronisation en pause",
  "it": "Sincronizzazione in pausa", "ja": "同期を一時停止中", "nl": "Synchronisatie gepauzeerd",
  "pt": "Sincronização em pausa", "zh-Hans": "同步已暂停"},
 {"key": "Sync error", "comment": "iCloud sync status: unexpected error",
  "de": "Synchronisierungsfehler", "es": "Error de sincronización", "fr": "Erreur de synchronisation",
  "it": "Errore di sincronizzazione", "ja": "同期エラー", "nl": "Synchronisatiefout", "pt": "Erro de sincronização", "zh-Hans": "同步出错"},
 {"key": "Sync with iCloud", "comment": "Toggle: iCloud sync",
  "de": "Mit iCloud synchronisieren", "es": "Sincronizar con iCloud", "fr": "Synchroniser avec iCloud",
  "it": "Sincronizza con iCloud", "ja": "iCloudと同期", "nl": "Synchroniseer met iCloud", "pt": "Sincronizar com o iCloud", "zh-Hans": "与 iCloud 同步"},
 {"key": "Sync Now", "comment": "Button: sync with iCloud right away",
  "de": "Jetzt synchronisieren", "es": "Sincronizar ahora", "fr": "Synchroniser maintenant", "it": "Sincronizza ora",
  "ja": "今すぐ同期", "nl": "Synchroniseer nu", "pt": "Sincronizar agora", "zh-Hans": "立即同步"},
 {"key": "Your data goes through your private iCloud. HydroBar has no server.", "comment": "Explanation under the iCloud sync settings",
  "de": "Deine Daten laufen über deine private iCloud. HydroBar hat keinen Server.",
  "es": "Tus datos pasan por tu iCloud privado. HydroBar no tiene servidor.",
  "fr": "Vos données passent par votre iCloud privé. HydroBar n'a pas de serveur.",
  "it": "I tuoi dati passano dal tuo iCloud privato. HydroBar non ha server.",
  "ja": "データはあなたのプライベートなiCloudを経由します。HydroBarにはサーバーがありません。",
  "nl": "Je gegevens gaan via je privé-iCloud. HydroBar heeft geen server.",
  "pt": "Seus dados passam pelo seu iCloud privado. O HydroBar não tem servidor.",
  "zh-Hans": "你的数据经由你的私人 iCloud 传输。HydroBar 没有服务器。"},
 {"key": "New iCloud account. Merge your data with this account?", "comment": "Question when the device signs in to another iCloud account",
  "de": "Neuer iCloud-Account. Deine Daten mit diesem Account zusammenführen?",
  "es": "Nueva cuenta de iCloud. ¿Combinar tus datos con esta cuenta?",
  "fr": "Nouveau compte iCloud. Fusionner vos données avec ce compte ?",
  "it": "Nuovo account iCloud. Unire i tuoi dati a questo account?",
  "ja": "新しいiCloudアカウントです。データをこのアカウントと統合しますか？",
  "nl": "Nieuw iCloud-account. Je gegevens samenvoegen met dit account?",
  "pt": "Nova conta do iCloud. Mesclar seus dados com esta conta?",
  "zh-Hans": "新的 iCloud 账户。要将你的数据与此账户合并吗？"},
 {"key": "Merge", "comment": "Button: merge local data with the new iCloud account",
  "de": "Zusammenführen", "es": "Combinar", "fr": "Fusionner", "it": "Unisci", "ja": "統合", "nl": "Samenvoegen", "pt": "Mesclar", "zh-Hans": "合并"},
 {"key": "Keep Separate", "comment": "Button: do not merge with the new iCloud account",
  "de": "Getrennt lassen", "es": "Mantener separados", "fr": "Garder séparé", "it": "Mantieni separati",
  "ja": "統合しない", "nl": "Gescheiden houden", "pt": "Manter separado", "zh-Hans": "保持分开"},
 {"key": "Keep Separate turns iCloud sync off on this device. Your data stays here.", "comment": "Explanation of the new iCloud account question",
  "de": "„Getrennt lassen“ schaltet die iCloud-Synchronisierung auf diesem Gerät aus. Deine Daten bleiben hier.",
  "es": "«Mantener separados» desactiva la sincronización con iCloud en este dispositivo. Tus datos se quedan aquí.",
  "fr": "« Garder séparé » coupe la synchronisation iCloud sur cet appareil. Vos données restent ici.",
  "it": "«Mantieni separati» disattiva la sincronizzazione iCloud su questo dispositivo. I tuoi dati restano qui.",
  "ja": "「統合しない」を選ぶと、このデバイスのiCloud同期がオフになります。データはこのデバイスに残ります。",
  "nl": "‘Gescheiden houden’ zet iCloud-synchronisatie op dit apparaat uit. Je gegevens blijven hier.",
  "pt": "“Manter separado” desativa a sincronização com o iCloud neste dispositivo. Seus dados ficam aqui.",
  "zh-Hans": "“保持分开”会关闭此设备上的 iCloud 同步。你的数据会保留在这里。"},
 {"key": "This data comes from a newer version of HydroBar. Update HydroBar on this device to keep logging.", "comment": "Notice when the intake log was written by a newer version",
  "de": "Diese Daten stammen aus einer neueren HydroBar-Version. Aktualisiere HydroBar auf diesem Gerät, um weiter einzutragen.",
  "es": "Estos datos vienen de una versión más reciente de HydroBar. Actualiza HydroBar en este dispositivo para seguir registrando.",
  "fr": "Ces données viennent d'une version plus récente de HydroBar. Mettez HydroBar à jour sur cet appareil pour continuer à enregistrer.",
  "it": "Questi dati provengono da una versione più recente di HydroBar. Aggiorna HydroBar su questo dispositivo per continuare a registrare.",
  "ja": "このデータは新しいバージョンのHydroBarで作成されました。記録を続けるには、このデバイスのHydroBarをアップデートしてください。",
  "nl": "Deze gegevens komen van een nieuwere versie van HydroBar. Werk HydroBar bij op dit apparaat om te blijven registreren.",
  "pt": "Estes dados vêm de uma versão mais recente do HydroBar. Atualize o HydroBar neste dispositivo para continuar registrando.",
  "zh-Hans": "这些数据来自较新版本的 HydroBar。请在此设备上更新 HydroBar 以继续记录。"}
]
EOF
```

- [ ] **Step 8: Vérifier**

Run: TEST, COUNT, GUARDS, BUILD_IOS, BUILD_APPSTORE, LINT, STRINGS
Expected: `TEST SUCCEEDED`, COUNT `"passedTests" : 372`, `"failedTests" : 0` ; builds `BUILD SUCCEEDED` ; pas d'erreur de lint ; STRINGS sans sortie.

Capture Mac (la section iPhone est dans Réglages › Données, hors de portée de `simctl` : elle passe dans la recette sur appareil de la Task 10) :

```bash
APP=build/dd/Build/Products/Debug/HydroBar.app
"$APP/Contents/MacOS/HydroBar" -HBSyncState uptodate -settingsTab general & sleep 3
open -a "$APP" "hydrobar://settings" && sleep 2
screencapture -x build/sync-mac.png
pkill -f "$APP/Contents/MacOS/HydroBar"
```

Expected (lire la capture) : onglet Général, carte « iCloud » au-dessus de « Données », interrupteur grisé (build non signé), ligne « À jour · il y a 2 min » (ou sa traduction dans la langue du Mac). (`-settingsTab general` passe par le domaine des arguments : il ne modifie pas le réglage enregistré.)

- [ ] **Step 9: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sync-boissons" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar
git status --short   # seuls les fichiers de la liste « Files » ci-dessus, tous indexés
git commit -m "Synchro : section iCloud (iPhone et Mac), question du nouveau compte, avis de lecture seule

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 10: Signature, capacités et documentation

**Files:**
- Modify: `src/HydroBar/HydroBar/HydroBar.entitlements`, `src/HydroBar/HydroBariOS/HydroBariOS.entitlements`
- Modify: `src/HydroBar/HydroBariOS/Info.plist` (`UIBackgroundModes` : `remote-notification`)
- Create: `src/scripts/dmg/HydroBar-DeveloperID.entitlements`
- Modify: `src/scripts/build-dmg.sh`, `src/scripts/notarize-release.sh`, `src/scripts/build-appstore.sh`
- Modify: `README.md`, `PRIVACY.md`, `docs/PRIVACY.fr.md`, `docs/ROADMAP_FONCTIONNALITES.md`, `docs/BACKLOG.md`, `docs/TESTFLIGHT_IOS.md`, `docs/PUBLICATION_MAC_APP_STORE.md`

**Interfaces:**
- Consumes: Task 7 (`AppSync.containerIdentifier`, `HBCloudKitEnabled`), Task 9 (libellés, `-HBSyncState`), Task 5 (`-HBDrinks demo`).
- Produces: les entitlements iCloud des deux apps, le fichier d'entitlements Developer ID, des scripts de distribution qui signent avec iCloud, la documentation.

**Règle de confidentialité de cette tâche :** aucune commande ne doit afficher l'identifiant d'équipe (`DEVELOPMENT_TEAM`, `com.apple.developer.team-identifier`, préfixe de `application-identifier`). Les valeurs lues dans un profil restent dans des variables et des fichiers de `build/` ou `/tmp`, jamais dans un `echo`, un log ou un document. Pour lire un script qui en contient (`notarize-release.sh` l. 33), filtrer : `grep -v -i team`.

- [ ] **Step 1: Revérifier la note « Réseau » avant de toucher aux entitlements (spec § 8)**

La Task 1 l'a vérifiée une première fois. Refaire la recherche (documentation Apple, notes techniques, réponses DTS sur developer.apple.com/forums ; point de départ : https://developer.apple.com/forums/thread/835400) pour savoir si une app macOS **sandboxée** qui utilise CloudKit a besoin de `com.apple.security.network.client`.

- **Si une source Apple dit qu'il est nécessaire : s'arrêter ici.** Ne pas ajouter l'entitlement, ne pas toucher à `build-appstore.sh`, ne rien committer, et le signaler (la version du Store promet « aucun accès réseau » ; c'est une décision d'Antoine).
- Sinon, continuer. La preuve définitive viendra de la recette TestFlight (Step 9, point « Mac App Store »).

- [ ] **Step 2: Entitlements des deux apps**

`src/HydroBar/HydroBar/HydroBar.entitlements` :

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>com.apple.developer.aps-environment</key>
	<string>development</string>
	<key>com.apple.developer.icloud-container-identifiers</key>
	<array>
		<string>iCloud.com.adxcool.HydroBar</string>
	</array>
	<key>com.apple.developer.icloud-services</key>
	<array>
		<string>CloudKit</string>
	</array>
	<key>com.apple.security.application-groups</key>
	<array>
		<string>group.com.adxcool.HydroBar</string>
	</array>
</dict>
</plist>
```

`src/HydroBar/HydroBariOS/HydroBariOS.entitlements` :

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>aps-environment</key>
	<string>development</string>
	<key>com.apple.developer.icloud-container-identifiers</key>
	<array>
		<string>iCloud.com.adxcool.HydroBar</string>
	</array>
	<key>com.apple.developer.icloud-services</key>
	<array>
		<string>CloudKit</string>
	</array>
	<key>com.apple.security.application-groups</key>
	<array>
		<string>group.com.adxcool.HydroBar</string>
	</array>
</dict>
</plist>
```

L'export App Store passe `aps-environment` en `production` et pose l'environnement du conteneur ; les widgets ne changent pas.

`src/HydroBar/HydroBariOS/Info.plist`, `UIBackgroundModes` :

```xml
	<key>UIBackgroundModes</key>
	<array>
		<string>fetch</string>
		<string>remote-notification</string>
	</array>
```

```bash
plutil -lint src/HydroBar/HydroBar/HydroBar.entitlements src/HydroBar/HydroBariOS/HydroBariOS.entitlements src/HydroBar/HydroBariOS/Info.plist
```

Expected: trois `OK`.

- [ ] **Step 3: DMG Developer ID**

`src/scripts/dmg/HydroBar-DeveloperID.entitlements` (sans identifiant d'équipe : `build-dmg.sh` ajoute `application-identifier` et `team-identifier` lus dans le profil, au moment de signer) :

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>com.apple.developer.aps-environment</key>
	<string>production</string>
	<key>com.apple.developer.icloud-container-environment</key>
	<string>Production</string>
	<key>com.apple.developer.icloud-container-identifiers</key>
	<array>
		<string>iCloud.com.adxcool.HydroBar</string>
	</array>
	<key>com.apple.developer.icloud-services</key>
	<array>
		<string>CloudKit</string>
	</array>
</dict>
</plist>
```

`src/scripts/build-dmg.sh` :

1. En-tête, sous l'exemple `SIGNING_IDENTITY=…`, ajouter la ligne d'usage :

```bash
#   DEVELOPER_ID_PROFILE=~/Downloads/HydroBar_Developer_ID.provisionprofile \
```

et, après le paragraphe « Sans SIGNING_IDENTITY… » :

```bash
# Avec SIGNING_IDENTITY, DEVELOPER_ID_PROFILE est obligatoire : la synchro
# iCloud exige un profil de provisionnement Developer ID intégré à l'app
# (developer.apple.com › Profiles › Developer ID, App ID com.adxcool.HydroBar
# avec iCloud). Sans signature, l'app est construite avec
# CODE_SIGNING_ALLOWED=NO : HBCloudKitEnabled vaut NO et la synchro reste coupée.
```

2. Sous `NOTARY_PROFILE="${NOTARY_PROFILE:-}"` :

```bash
DEVELOPER_ID_PROFILE="${DEVELOPER_ID_PROFILE:-}"
ENTITLEMENTS_TEMPLATE="src/scripts/dmg/HydroBar-DeveloperID.entitlements"

# Vérifié avant le build : un oubli doit coûter une seconde, pas dix minutes.
if [ -n "$SIGNING_IDENTITY" ]; then
  if [ -z "$DEVELOPER_ID_PROFILE" ] || [ ! -f "$DEVELOPER_ID_PROFILE" ]; then
    echo "✗ SIGNING_IDENTITY est défini mais DEVELOPER_ID_PROFILE ne désigne aucun fichier."
    echo "  La synchro iCloud exige un profil Developer ID (voir l'en-tête du script)."
    exit 1
  fi
  if [ ! -f "$ENTITLEMENTS_TEMPLATE" ]; then
    echo "✗ $ENTITLEMENTS_TEMPLATE introuvable."
    exit 1
  fi
fi
```

3. Dans la section « Signature », remplacer le commentaire et la ligne `find "$APP_PATH" -name "embedded.provisionprofile" -delete` par :

```bash
# Le profil embarqué par le build est un profil de développement : on le
# retire dans les deux cas. En Developer ID, le profil Developer ID le
# remplace (il porte iCloud).
find "$APP_PATH" -name "embedded.provisionprofile" -delete
```

4. Dans la branche `if [ -n "$SIGNING_IDENTITY" ]; then`, juste après `echo "→ Signing with Developer ID..."` :

```bash
  cp "$DEVELOPER_ID_PROFILE" "$APP_PATH/Contents/embedded.provisionprofile"
  # Entitlements de l'app : le modèle du dépôt, plus l'identifiant d'app et
  # l'équipe lus dans le profil. Ces deux valeurs ne sont jamais affichées.
  ENTITLEMENTS="$BUILD_DIR/HydroBar-DeveloperID.entitlements"
  PROFILE_PLIST="$BUILD_DIR/profile.plist"
  cp "$ENTITLEMENTS_TEMPLATE" "$ENTITLEMENTS"
  security cms -D -i "$DEVELOPER_ID_PROFILE" > "$PROFILE_PLIST"
  APP_IDENTIFIER=$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:com.apple.application-identifier' "$PROFILE_PLIST")
  TEAM_IDENTIFIER=$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:com.apple.developer.team-identifier' "$PROFILE_PLIST")
  rm -f "$PROFILE_PLIST"
  case "$APP_IDENTIFIER" in
    *.com.adxcool.HydroBar) ;;
    *) echo "✗ Le profil Developer ID n'est pas celui de com.adxcool.HydroBar."; exit 1 ;;
  esac
  /usr/libexec/PlistBuddy -c "Add :com.apple.application-identifier string $APP_IDENTIFIER" "$ENTITLEMENTS" >/dev/null
  /usr/libexec/PlistBuddy -c "Add :com.apple.developer.team-identifier string $TEAM_IDENTIFIER" "$ENTITLEMENTS" >/dev/null
  unset APP_IDENTIFIER TEAM_IDENTIFIER
```

5. La signature de l'app (pas celle des extensions) devient :

```bash
  codesign --force --options runtime --timestamp \
    --entitlements "$ENTITLEMENTS" \
    --sign "$SIGNING_IDENTITY" "$APP_PATH"
```

6. Après `codesign --verify --deep --strict --verbose=2 "$APP_PATH"` :

```bash
  if ! codesign -d --entitlements - --xml "$APP_PATH" 2>/dev/null | grep -q "iCloud.com.adxcool.HydroBar"; then
    echo "✗ L'app signée ne porte pas le conteneur iCloud."
    exit 1
  fi
```

`src/scripts/notarize-release.sh` (l'app vient du ZIP de la CI, construit sans signature, donc avec `HBCloudKitEnabled = NO`) — section « 2. Préparer la signature » :

1. Le commentaire « Sans entitlements, comme les builds publiées. » devient :

```bash
# L'app reçoit les entitlements iCloud (modèle du dépôt, sans équipe : Xcode
# ajoute l'identifiant d'app et l'équipe en signant). La CI l'a construite
# sans signature, donc avec HBCloudKitEnabled = NO : on rallume la synchro.
```

2. Avant la boucle des extensions :

```bash
/usr/libexec/PlistBuddy -c 'Set :HBCloudKitEnabled YES' "$SRC/Contents/Info.plist"
```

3. La signature ad hoc de l'app (`codesign --force --options runtime --sign - "$SRC"`) devient :

```bash
codesign --force --options runtime \
  --entitlements "$ROOT/src/scripts/dmg/HydroBar-DeveloperID.entitlements" \
  --sign - "$SRC"
```

`src/scripts/build-appstore.sh` : dans la boucle des vérifications, après le contrôle `network.client`, ajouter pour l'app seule :

```bash
  if [ "$bundle" = "$APP" ] && ! grep -q "iCloud.com.adxcool.HydroBar" <<<"$entitlements"; then
    echo "✗ $bundle ne porte pas le conteneur iCloud."
    exit 1
  fi
```

et le message de réussite devient `echo "  ✓ Sandbox, iCloud, pas de réseau, pas de vérificateur GitHub"`.

Vérifier les scripts sans certificat :

```bash
bash -n src/scripts/build-dmg.sh && bash -n src/scripts/notarize-release.sh && bash -n src/scripts/build-appstore.sh && echo "syntaxe OK"
SIGNING_IDENTITY=x ./src/scripts/build-dmg.sh; echo "code $?"
plutil -lint src/scripts/dmg/HydroBar-DeveloperID.entitlements
```

Expected : `syntaxe OK` ; le second appel s'arrête en une seconde ou deux, avant tout build, sur « ✗ SIGNING_IDENTITY est défini mais DEVELOPER_ID_PROFILE ne désigne aucun fichier. » et `code 1` ; `OK`. (Le script se place à la racine du dépôt avant ce contrôle, d'où le chemin relatif du modèle ; le contrôle précède la lecture de `MARKETING_VERSION` par `xcodebuild`.)

- [ ] **Step 4: Les builds non signés restent verts**

Run: TEST, COUNT, BUILD_IOS, BUILD_APPSTORE, LINT
Expected: `TEST SUCCEEDED`, COUNT `"passedTests" : 372`, `"failedTests" : 0` ; builds `BUILD SUCCEEDED` (avec `CODE_SIGNING_ALLOWED=NO`, les entitlements ne sont pas appliqués) ; pas d'erreur de lint.

> Un build **signé** depuis Xcode échouera tant qu'Antoine n'aura pas fait les étapes manuelles (Step 5, `PUBLICATION_MAC_APP_STORE.md`) : le profil de développement ne porte pas encore iCloud ni Push. C'est attendu.

- [ ] **Step 5: Documentation**

Les textes ci-dessous sont à insérer tels quels (anglais pour README et PRIVACY.md, français ailleurs). Dates : celle du jour de l'exécution, `date +"%B %-d, %Y"` pour l'anglais, `date +"%-d %B %Y"` pour le français (avec `LC_TIME=fr_FR.UTF-8`).

**`README.md`**
- Section « Privacy », remplacer la deuxième puce par :

```markdown
- **Everything stays on your devices**, in HydroBar's sandbox. **iCloud sync** (iPhone and Mac) goes through your own private iCloud database: HydroBar has no server and cannot read it. Turn it off in Settings › Data. The Mac App Store version makes no other connection; the direct download only contacts GitHub when you check for updates.
```

- Section « Roadmap », remplacer les deux dernières cases par :

```markdown
- [x] Drink types (coffee, tea, your own), counted with their hydration factor *(2.1)*
- [x] iCloud sync between iPhone and Mac, private and free *(2.1)*
```

**`PRIVACY.md`** — mettre à jour « Last updated », puis ajouter après la section « What HydroBar stores, and where » :

```markdown
## iCloud sync

If you are signed in to iCloud, HydroBar syncs your drinks, daily goals, custom drinks and shared settings between your iPhone and your Mac. The data goes to your private iCloud database, managed by Apple under your Apple Account. We have no access to it and no server of our own. Before the first sync on a device, HydroBar writes a backup of your data on that device.

You can turn sync off in Settings › Data. Your data then stays on each device, and what is already in iCloud stays there until you delete it from your iCloud settings.
```

et, dans « What HydroBar stores, and where », la phrase « The Mac App Store version of HydroBar does not connect to the internet. » devient « Apart from iCloud sync, the Mac App Store version of HydroBar does not connect to the internet. »

**`docs/PRIVACY.fr.md`** — mettre à jour la date, puis ajouter avant le paragraphe « Désinstaller HydroBar… » :

```markdown
**Synchronisation iCloud.** Si vous êtes connecté à iCloud, HydroBar synchronise vos prises, vos objectifs quotidiens, vos boissons perso et les réglages communs entre votre iPhone et votre Mac. Ces données passent par votre base iCloud privée, gérée par Apple sous votre compte Apple : nous n'y avons pas accès et nous n'avons aucun serveur. Avant la première synchronisation d'un appareil, HydroBar écrit une sauvegarde de vos données sur cet appareil. Vous pouvez couper la synchronisation dans Réglages › Données.
```

et « La version Mac App Store ne se connecte pas à internet. » devient « En dehors de la synchronisation iCloud, la version Mac App Store ne se connecte pas à internet. »

**`docs/ROADMAP_FONCTIONNALITES.md`** — les titres `## F9 — Types de boissons ⭐⭐⭐` et `## F11 — Synchronisation iCloud ⭐⭐⭐` prennent ` — ✅ livré (2.1)`, et chacun reçoit, sous le titre :

```markdown
> **Livré (2.1, sous-projet 2).** Voir `docs/superpowers/specs/2026-12-13-synchro-boissons-design.md` : 8 boissons intégrées et des boissons perso, coefficient figé dans chaque prise (pas d'alcool ni de coefficient négatif), synchro CloudKit (CKSyncEngine) entre iPhone et Mac, gratuite.
```

**`docs/BACKLOG.md`** — lignes B-30 et B-38 : ajouter « ✅ livré en 2.1 (sous-projet 2). » en tête de la colonne « Pourquoi ». Dans B-38, le sujet `**Synchronisation iCloud entre deux Mac** (F11), privée, désactivée par défaut` devient `**Synchronisation iCloud entre iPhone et Mac** (F11), privée, automatique et désactivable` (spec § 2). Puis, juste après la ligne B-38 (dernière du tableau « 3. Produit — 2.x » ; le numéro B-39 est libre), une ligne :

```markdown
| **B-39** | **Synchro des réglages de la gamification** : `showStreak` et `streakPauses` comme réglages synchronisés (un seul réglage pour les pauses, la liste la plus récente gagne), `celebratedMilestones` fusionnés par union | Spec synchro § 6.2 : à brancher quand la branche `ios-gamification` sera fusionnée, en ajoutant les clés au registre `SyncedSettings` (et une règle d'union pour les jalons) | S | ★★★ |
```

**`docs/TESTFLIGHT_IOS.md`**
- Dans « 7. Vérifications sur un vrai iPhone », ajouter à la fin de la liste :

```markdown
- **Boissons** : « Ajouter une boisson » propose l'eau d'abord, puis les boissons
  visibles et « Toutes… » ; un café de 25 cl affiche « +25 cl · compte 20 cl » et
  l'anneau avance de 20 cl ; une touche réglée sur « Thé » montre son icône ; une
  boisson perso créée, modifiée puis supprimée garde son nom dans le journal passé ;
  la carte « Boissons (30 jours) » apparaît dans les statistiques.
- **Synchro iCloud, avec deux appareils réels sur le même compte** (iPhone et Mac
  signés) :
  - une prise ajoutée sur l'un apparaît sur l'autre (au premier plan sur l'iPhone, à
    l'ouverture du popover sur le Mac) ;
  - suppression croisée, puis « Annuler » sur l'appareil qui a supprimé : la prise
    revient des deux côtés ;
  - mode avion, prises sur les deux appareils, puis retour : les prises s'additionnent ;
  - première synchro avec deux historiques déjà remplis : rien ne se perd, rien ne
    se compte deux fois ; une sauvegarde `avant-synchro-…json` existe dans
    Application Support/HydroBar/Backups ;
  - un rappel affiché sur le Mac disparaît quand on boit sur l'iPhone ;
  - changer l'objectif sur l'un le change sur l'autre ;
  - nouvel iPhone (app désinstallée) : au premier lancement, l'accueil est sauté
    et les réglages du Mac sont là (attente de 3 s au plus) ;
  - déconnexion d'iCloud : « Aucun compte iCloud » dans Réglages › Données, les
    données restent ; connexion à un autre compte : la question « Fusionner / Garder
    séparé » apparaît ;
  - interrupteur coupé puis rallumé : rien ne se perd, rien ne double.
- **Mac App Store (TestFlight Mac)** : la synchro fonctionne alors que l'app n'a pas
  `com.apple.security.network.client` (spec § 8). Si elle ne fonctionne pas dans ce
  build seulement, c'est la première piste.
- **DMG Developer ID** : même vérification de synchro avec la version notarisée.
```

- Dans « Arguments de lancement de débogage », ajouter :

```markdown
- `-HBDrinks demo` : remplit le journal de deux semaines de boissons variées (non
  enregistré tant qu'aucune prise n'est ajoutée : simulateur seulement) ;
- `-HBSync off` : force la synchro à l'arrêt ;
- `-HBSyncState uptodate|syncing|noaccount|quotafull|newer|accountchanged|error|disabled` :
  fige l'état affiché dans Réglages › Données, pour les captures.
```

**`docs/PUBLICATION_MAC_APP_STORE.md`** — nouvelle section avant « ## 1. Déjà prêt dans le dépôt » :

```markdown
## 0 bis. Synchro iCloud (2.1) : quatre étapes manuelles

Le code de la synchro compile et se teste sans compte (les builds non signés ont
`HBCloudKitEnabled = NO` et ne touchent jamais à iCloud). Mais **tout build signé
depuis Xcode échoue** tant que ces étapes ne sont pas faites, parce que les profils
ne portent ni iCloud ni Push :

1. Sur developer.apple.com › Identifiers › iCloud Containers, créer le conteneur
   `iCloud.com.adxcool.HydroBar`.
2. Dans l'identifiant `com.adxcool.HydroBar`, cocher **iCloud** (CloudKit, avec le
   conteneur ci-dessus) et **Push Notifications**, puis **Save**. Les widgets ne
   changent pas.
3. Régénérer les profils : développement, App Store, et créer un profil
   **Developer ID** pour le DMG. `build-dmg.sh` le prend dans
   `DEVELOPER_ID_PROFILE=chemin/du/profil.provisionprofile`.
4. Avant la sortie : dans la console CloudKit, **Deploy Schema Changes** vers la
   production. Les types `Intake`, `DayGoal`, `Drink` et `Setting` sont créés en
   développement par les premiers envois d'un build de développement.

App Privacy (App Store Connect) : les données passent par la base iCloud privée de
l'utilisateur, à laquelle nous n'avons pas accès. « Data Not Collected » devrait
rester juste ; à confirmer avec la définition d'Apple au moment de soumettre.
```

et, dans le tableau en tête du document, la ligne `| Accès réseau | aucun | GitHub uniquement |` devient `| Accès réseau | iCloud seulement (service système) | GitHub et iCloud |`.

- [ ] **Step 6: Vérification finale**

Run: TEST, COUNT, GUARDS, BUILD_IOS, BUILD_APPSTORE, LINT, STRINGS
Expected: `TEST SUCCEEDED`, COUNT `"passedTests" : 372`, `"failedTests" : 0` ; tout le reste vert ; STRINGS sans sortie.

```bash
git diff -- docs README.md PRIVACY.md | grep -c -E "^\+.*(DEVELOPMENT_TEAM|team-identifier|TeamIdentifier)"
```

Expected : `0`. On compte, on n'affiche pas : aucune ligne de documentation ajoutée ne mentionne l'équipe, et donc aucune n'en porte la valeur.

- [ ] **Step 7: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sync-boissons" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBar/HydroBar.entitlements src/HydroBar/HydroBariOS/HydroBariOS.entitlements \
  src/HydroBar/HydroBariOS/Info.plist src/scripts/dmg/HydroBar-DeveloperID.entitlements \
  src/scripts/build-dmg.sh src/scripts/notarize-release.sh src/scripts/build-appstore.sh \
  README.md PRIVACY.md docs/PRIVACY.fr.md docs/ROADMAP_FONCTIONNALITES.md docs/BACKLOG.md \
  docs/TESTFLIGHT_IOS.md docs/PUBLICATION_MAC_APP_STORE.md
git status --short   # rien d'autre ; jamais .superpowers/
git commit -m "Synchro : entitlements iCloud, DMG et notarisation avec profil Developer ID, documentation

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

## Décisions prises pendant la rédaction du plan

Les points où la spec laissait un choix ouvert, ou où le dépôt imposait un écart. Chaque tâche concernée renvoie ici.

1. **Icône du lait** : `carton.fill` (spec) n'existe ni sur iOS ni sur macOS ; le catalogue utilise `drop.halffull` (Task 1, vérifié par le test des symboles).
2. **Horodatage « jamais modifié »** : l'époque Unix (`Date(timeIntervalSince1970: 0)`) plutôt que `distantPast`, qui ne survit pas proprement à l'aller-retour CloudKit. Tous les horodatages sont tronqués à la seconde (`wholeSeconds`) pour que les comparaisons restent justes après synchro.
3. **Annuler une suppression** : champ `restoredAt` dans la prise. Un « Annuler » se propage et l'emporte sur une pierre tombale plus ancienne ; sans lui, l'autre appareil re-supprimerait la prise.
4. **Égalités de dates** : objectif → le plus grand ml gagne ; boisson perso → `tieKey` (archivée, nom, symbole, teinte, coefficient, comparés comme texte) ; réglage → le JSON lexicalement le plus grand. Le résultat est le même sur les deux appareils, dans n'importe quel ordre.
5. **Réglages synchronisés** : observés par KVO sur `UserDefaults` (`SettingsSyncStore`), pas de passage obligé par le manager. Les 18 clés sont listées dans `SyncedSettings`. Au premier envoi, ils partent avec l'horodatage de l'époque : le réglage déjà présent dans iCloud gagne.
6. **Mac** : nouvel onglet de réglages « Boissons » (`cup.and.saucer`), symétrique de l'écran iPhone.
7. **Raccourcis et notifications** : `LogWaterIntent` et les actions des rappels restent de l'eau (spec § 4 : l'eau reste à un clic).
8. **Noms d'enregistrement sans préfixe** : un nom se résout dans l'ordre réglage → date (`yyyy-MM-dd`) → boisson perso → UUID de prise.
9. **Langue** : le français du catalogue vouvoie (comme l'existant), l'allemand tutoie, l'espagnol, l'italien, le néerlandais et le portugais sont informels.
10. **Zone supprimée côté iCloud** (`zoneDeleted`) : le moteur repart d'une première synchro et renvoie tout.
11. **Widgets** : l'instantané porte la teinte en hexadécimal ; les widgets n'importent ni le Core ni CloudKit.
12. **Distribution** : la CI construit le DMG sans signature (`HBCloudKitEnabled = NO`). `notarize-release.sh` rallume la clé et pré-signe avec les entitlements iCloud ; `build-dmg.sh` exige un profil Developer ID quand il signe. Le modèle d'entitlements du dépôt ne contient aucun identifiant d'équipe : le script le lit dans le profil, sans l'afficher.
13. **État `accountChanged`** ajouté à `SyncState` : un autre compte iCloud déclenche une sauvegarde puis la question « Fusionner / Garder séparé ». « Garder séparé » coupe la synchro.
14. **Première synchro** : marquée faite seulement après une récupération réussie. Les noms en attente sont gardés sur disque quand le moteur est arrêté ; un dépassement de quota les remet en file pour le lancement suivant.
15. **Lecture seule** (données d'une version plus récente) : un avis visible sur les écrans principaux, pas seulement dans les réglages.
16. **Synchro active par défaut** (spec § 2, « Automatique et désactivable »). `docs/BACKLOG.md` (B-38, « désactivée par défaut ») est corrigé en Task 10.
17. **Cache des champs système** : complet, environ 1 Ko par enregistrement, dans `syncRecordFields.plist`.
18. **Tests** : l'app hôte des tests coupe la synchro (`XCTestConfigurationFilePath`), et `-HBSync off` fait de même à la main.
19. **Hors périmètre** : la synchro des réglages de la gamification (`streakPauses`, `showStreak`, `celebratedMilestones`) attend la fusion de la branche `ios-gamification` ; elle est notée en B-39 (Task 10).

## Points non vérifiés à l'écriture

- **`com.apple.security.network.client`** pour une app Mac sandboxée qui utilise CloudKit : vérifié en Task 1 et en Task 10 (Step 1, règle d'arrêt). La preuve définitive est la recette TestFlight Mac.
- **Signatures exactes de `CKSyncEngine`** (Swift) : reprises de l'exemple d'Apple (`sample-cloudkit-sync-engine`). Si le compilateur diffère, adapter `CloudSyncEngine` seulement : le protocole `SyncEngineDriving` isole le reste.
- **`registerForRemoteNotifications`** : appelé par prudence. `CKSyncEngine` gère ses abonnements, mais Apple ne dit pas clairement si l'app doit s'enregistrer elle-même.
- **DMG** : profil Developer ID avec iCloud, export de `notarize-release.sh` avec ces entitlements, valeur `Production` de `icloud-container-environment`. Non testable avant les étapes manuelles d'Antoine.
- **KVO sur un `UserDefaults(suiteName:)`** dans les tests : prévu, à confirmer au premier lancement de `SyncedSettingsTests` (repli prévu en Task 6 : `UserDefaults.standard` et une clé de test).
- **`@Test(.enabled(if:))`** pour les gardes de Task 3 qui lisent les sources : la condition doit rester vraie dans l'app hôte des tests, sinon ces tests sont sautés sans échec. Vérifier qu'ils apparaissent comme passés dans COUNT.
- **Comportement réel sur appareil** : toute la liste de `docs/TESTFLIGHT_IOS.md` § 7 ajoutée en Task 10.

