# HydroBar : personnalisation et retour arrière — plan d'implémentation (sous-projet 5)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Laisser chacun régler l'écran Aujourd'hui de l'iPhone (touches de 3 à 6 modifiables sur place, blocs montrés, masqués et réordonnés, boisson de « Maintenir pour ajouter »), configurer le widget d'accueil indépendamment de l'app, annuler un ajout juste fait et réinitialiser sa journée depuis le journal ; le popover et les réglages Mac suivent les touches de 3 à 6.

**Architecture:**
- **`HydroBarCore/` (pur, testé).** `QuickPresetEditing.swift` (bornes 3…6, ajout, retrait, `QuickPresetLayout.rows`), `TodayLayout.swift` (`TodayBlock`, `TodayLayout` : ordre, visibilité, codage tolérant, boisson du maintien), `UndoPlateTiming.swift`. `AppGroupStore.swift`, compilé seul dans les widgets, reçoit `HydrationSnapshot.widgetPresets(limit:)`, `WidgetKeyChoice` et `WidgetKeys` (résolution des boutons configurés, quantités proposées).
- **`HydroBarShared/`.** `HydrationManager.swift` retouché au minimum : `addDrink`, `addWater` et `endHoldSession` rendent la prise ajoutée ; `beginHoldSession(drink:)`. `HydrationManager+TodayEdit.swift` : ajout et retrait de touches, rangées, boisson du maintien, texte de la plaque.
- **`HydroBariOS/`.** Plaque « Annuler » après un ajout (`AddUndoPlate.swift`), réinitialisation dans `TodayLogSheet`, mode Modifier (`TodayEditPanel.swift`, `PresetKeyRows.swift`, `PresetKeyEditor.swift`), vitre en blocs dans `TodayView`, aperçu du journal sorti dans `TodayLogPreview.swift`.
- **`HydroBar/` (Mac).** Popover en rangées, réglages des touches de 3 à 6.
- **`HydroBarWidget/`.** `WidgetKeysConfiguration.swift` (iPhone seulement) : intention de configuration, entité Quantité, fournisseur ; `HydroBarWidget.swift` passe en `AppIntentConfiguration` sur iPhone.

**Tech Stack:** Swift 5 (`SWIFT_VERSION = 5.0`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`), SwiftUI, WidgetKit, AppIntents, Swift Testing, SwiftLint.

**Spec:** `docs/superpowers/specs/2026-12-15-personnalisation-design.md`. La lire en entier avant la Task 1, en particulier § 11 (décisions prises à la rédaction) et § 12 (notes de fusion). Les choix propres au plan sont listés à la fin (« Décisions prises pendant la rédaction du plan »), avec les points d'API non vérifiés.

## Global Constraints

- **Branche.** Tout se fait sur `aedhx/ios-perso` (partie de `aedhx/ios-sante` à `006f169`), dans le worktree `/Users/antoinedx/orca/workspaces/HydroBar/damselfish`. Ne jamais faire `cd` vers un autre checkout. Avant **chaque** commit, `git branch --show-current` doit afficher `aedhx/ios-perso`. Sinon, s'arrêter et le signaler.
- **Git.**
  - Ne jamais committer `.superpowers/`. Ne jamais pousser.
  - Ne jamais utiliser `git stash` nu. Pour mettre du travail de côté : un commit WIP temporaire.
- **Cibles de déploiement.** iOS 18.0 et macOS 15.1, Xcode 27. Toute API, tout symbole SF doit exister sur ces versions.
- **Core pur.** `HydroBarCore/*.swift` n'importe que `Foundation`, `Combine`, `UserNotifications` et `os`. Toute logique pure va dans le Core, avec ses tests. Les scripts `src/scripts/check-core-imports.sh` et `src/scripts/check-core-standalone.sh` doivent passer (GARDES).
- **Widgets.** Les cibles de widget ne compilent du Core que `AppGroupStore.swift` et `RingFill.swift` (références explicites du pbxproj). Ce qui ajoute à `AppGroupStore.swift` n'utilise que des symboles de ce fichier.
- **Projet Xcode.** pbxproj `objectVersion 77`, dossiers synchronisés : un fichier créé dans un dossier existant entre dans ses cibles sans modifier le projet. Ne pas éditer `project.pbxproj`. Membres : `HydroBarCore`, `HydroBarUI`, `HydroBarShared` → app Mac et app iPhone ; `HydroBariOS` → app iPhone ; `HydroBar` → app Mac ; `HydroBarWidget` → les deux extensions de widget ; `HydroBarBrand` → iPhone et widget iPhone, **jamais le Mac** (dans `HydroBarUI`, tout code de marque est sous `#if os(iOS)`).
- **Tests.** Swift Testing (`import Testing`, `@Test func …` libres, sans suite). Les tests tournent dans l'app Mac hôte `com.adxcool.HydroBar` (`@testable import HydroBar`), dont le domaine UserDefaults est **le vrai domaine de réglages d'Antoine** : aucun test n'écrit dans `UserDefaults.standard` sans restaurer la valeur d'origine ; les nouveaux réglages passent par des fonctions pures (chaîne brute en entrée) ou une suite `UserDefaults(suiteName:)`. Aucun test ne modifie `HydrationManager.shared`. Les noms de fonctions de test sont globaux au module : préfixes uniques par fichier (`keyEditing…`, `keyLayout…`, `todayLayout…`, `undoPlateTiming…`, `widgetKeys…`). Lancer un seul fichier de tests exécute 0 test dans cet Xcode : utiliser TEST, ou UN TEST.
- **Compte de tests.** Départ : **623** tests verts. Chaque tâche indique le compte attendu. Aucun test existant ne change.
- **Garde des sommes.** `HydratedSumsTests.noCodeSumsTheVolumeOutsideIntakeLog` interdit `+= … amountMl` et les `reduce` sur `amountMl` hors d'`IntakeLog.swift`.
- **Lint.** Aucune erreur SwiftLint, aucun nouvel avertissement. `file_length` avertit à **600** lignes et bloque à 1 400 ; `HydrationManager.swift` (1 345 lignes) ne gagne que les lignes de la Task 3. `line_length` avertit à 160 ; `large_tuple` à 3 éléments ; `nesting` : 2 niveaux de types ; `function_body_length` avertit à 80.
- **Chaînes.** Toute chaîne visible ou lue par VoiceOver entre, **dans la tâche qui la crée**, dans `src/HydroBar/HydroBarShared/Localizable.xcstrings` (ou `src/HydroBar/HydroBarWidget/Localizable.xcstrings` pour le widget) avec ses 8 traductions (de, es, fr, it, ja, nl, pt, zh-Hans), par `src/scripts/add-strings.py` (ADD_STRINGS). **Bug connu du script** : il réécrit `"" : {}` sur trois lignes et retire le saut de ligne final ; les rétablir (STRINGS_FIX). Français : **vouvoiement**, espace fine insécable U+202F (écrite ` ` dans les JSON de ce plan) avant `;` `:` `?` `!` `%`, avant les unités et `°C`. Allemand, espagnol, italien, néerlandais, portugais (du Brésil) : **tutoiement**, comme le reste du catalogue. Une chaîne qui contient un nombre passe par les **variations de pluriel** xcstrings (entrée `"plurals"` du script, anglais compris). Réutiliser une clé existante quand le sens est le même (clés listées dans chaque tâche, avec leur commentaire exact).
- **Apparence.** Le Mac reste natif (`Theme`, `SettingsCard`, contrôles AppKit). **Sur Mac : jamais de nouvelle fenêtre, le popover seulement** (les réglages gardent leur fenêtre existante). L'iPhone suit l'identité du site : vitres, `BrandFonts` avec `relativeTo:` (Dynamic Type), `Brand.*`, `PressableStyle`.
- **Réglages locaux.** `todayLayout` et `holdDrinkID` restent sur l'iPhone : jamais dans `SyncedSettings`, ni dans `DeviceOnlyKeys` (liste des clés de Santé, dont le test de comptage ne change pas). Les touches (`quickPresets`) restent synchronisées.
- **App Mac réelle.** Ne **jamais** lancer l'app Mac Debug : elle partage les vraies données d'Antoine. Aucune capture Mac ; les écrans Mac vont dans la liste de recette (Task 9).
- **Confidentialité.** Ne jamais afficher la valeur de `DEVELOPMENT_TEAM`.
- **Langue.** Commentaires, documentation et messages de commit en français.
- **Commits.** Un commit par tâche, message en français qui se termine par une ligne vide puis `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Commandes

Depuis `/Users/antoinedx/orca/workspaces/HydroBar/damselfish`, signature désactivée.

```bash
# TEST — tous les tests Mac (≈ 2 min)
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd -skip-testing:HydroBarUITests CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|TEST (SUCCEEDED|FAILED)"

# UN TEST — ajouter à TEST une ou plusieurs fois, sans nom de suite
#   -only-testing:'HydroBarTests/<fonction>()'

# COUNT — compte du dernier lancement (623 au départ)
xcrun xcresulttool get test-results summary --path "$(ls -td build/dd/Logs/Test/*.xcresult | head -1)" | grep -E '"(passed|failed)Tests"'

# GARDES
bash src/scripts/check-core-imports.sh && bash src/scripts/check-core-standalone.sh

# BUILD iOS — app iPhone et son widget, simulateur
xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBariOS -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath build/dd-ios CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|BUILD (SUCCEEDED|FAILED)"

# BUILD App Store Mac
xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar -configuration Release -destination 'platform=macOS' -derivedDataPath build/dd-appstore CODE_SIGNING_ALLOWED=NO SWIFT_ACTIVE_COMPILATION_CONDITIONS=APP_STORE ENABLE_OUTGOING_NETWORK_CONNECTIONS=NO 2>&1 | grep -E "error:|BUILD (SUCCEEDED|FAILED)"

# LINT — doit être vide
swiftlint lint --config src/HydroBar/.swiftlint.yml --quiet | grep ": error:"

# LINT_NEW — avertissements sur les fichiers touchés par la tâche (aucune sortie attendue)
git diff --name-only HEAD -- '*.swift' | xargs -I{} swiftlint lint --config src/HydroBar/.swiftlint.yml --quiet {} | grep ": warning:"

# SIM — simulateur iPhone 18 Pro, app installée (après BUILD iOS)
DEV=51015D1B-BDC8-4FD9-9B92-CD63B9A5E9E0
xcrun simctl boot $DEV 2>/dev/null; xcrun simctl bootstatus $DEV -b >/dev/null
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl install $DEV build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app

# SHOT — lance l'app avec des arguments et capture l'écran (relire l'image avec l'outil Read)
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo <arguments> && sleep 5
xcrun simctl io $DEV screenshot build/t<N>-<nom>.png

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

- **ADD_STRINGS.** Chaque tâche qui crée des chaînes donne un tableau JSON à écrire dans `build/strings-tN.json` (dossier non versionné), puis :

```bash
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings < build/strings-tN.json
```

- **STRINGS_FIX.** Juste après chaque ADD_STRINGS sur le catalogue partagé (le catalogue du widget n'a ni `"" : {}` ni saut de ligne final : ne rien y rétablir) :

```bash
python3 -I - src/HydroBar/HydroBarShared/Localizable.xcstrings <<'EOF'
import re, sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
text = re.sub(r'^    "" : \{\n\n    \}', '    "" : {}', text, flags=re.M)
if not text.endswith("\n"):
    text += "\n"
open(path, "w", encoding="utf-8").write(text)
EOF
git diff --stat -- src/HydroBar/HydroBarShared/Localizable.xcstrings src/HydroBar/HydroBarWidget/Localizable.xcstrings
```

Le diff ne doit montrer que des ajouts de clés (aucune ligne retirée hors de la fin du fichier).

- **Commit.** Chaque bloc « Commit » commence par la vérification de branche :

```bash
test "$(git branch --show-current)" = "aedhx/ios-perso" || { echo "✗ Mauvaise branche"; exit 1; }
```

- **Lanceurs Debug existants :** `-HBScreen today|log|stats|settings|onboarding`, `-HBLog form|undo`, `-HBDrinks demo|year`, `-HBSync off`, `-HBTodayAnchor log`, `-HBBonus workout|heat`, `-HBChallenge <id>:<jour>`. Ce plan ajoute `-HBToday undo` (Task 4), `-HBLog reset` (Task 5), `-HBToday edit` (Task 6). La disposition et la boisson du maintien se forcent par le domaine des arguments de UserDefaults : `-todayLayout '<json>'`, `-holdDrinkID coffee` (lecture seule pendant ce lancement : une modification faite à l'écran est écrite, mais l'argument reste prioritaire).

## File Structure

| Fichier | Rôle | Tâche |
|---|---|---|
| `HydroBarCore/QuickPresetEditing.swift` | `QuickPresetStorage.countRange`, `appendingKey`, `removingKey` ; `QuickPresetLayout.rows` | 1 |
| `HydroBarCore/TodayLayout.swift` | `TodayBlock`, `TodayLayout` (ordre, visibilité, codage tolérant), `holdDrinkID` | 2 |
| `HydroBarShared/HydrationManager.swift` | Prise rendue par `addDrink` / `addWater` / `endHoldSession`, `beginHoldSession(drink:)` | 3 |
| `HydroBarShared/HydrationManager+Drinks.swift` | `add(_ preset:)` rend la prise | 3 |
| `HydroBarShared/HydrationManager+TodayEdit.swift` | Ajout et retrait de touches, rangées, boisson du maintien, texte de la plaque | 3 |
| `HydroBarShared/HydrationManager+Notifications.swift` | Commentaire : 3 premières touches seulement | 3 |
| `HydroBar/MainView.swift` | Touches du popover en rangées | 3 |
| `HydroBar/HydrationSettingsPage.swift` | Carte des touches : rangées, « − », « Ajouter une touche » | 3 |
| `HydroBariOS/HydrationSettingsForm.swift` | Réglages iPhone : ajout et retrait de touches | 3 |
| `HydroBarCore/UndoPlateTiming.swift` | 5 s, 10 s avec VoiceOver | 4 |
| `HydroBariOS/AddUndoPlate.swift` | `TodayAddUndo` (état) et `AddUndoPlate` (capsule « +20 cl · Annuler ») | 4 |
| `HydroBariOS/HoldToAddButton.swift` | Boisson du maintien, libellé, prise rendue | 4 |
| `HydroBariOS/PresetKey.swift` | `onAdded` (Task 4) ; mode Modifier (Task 7) | 4, 7 |
| `HydroBariOS/DrinkSheetParts.swift` | `UndoPlateTiming` (Task 4) ; `DrinkDeletionUndo.resetDay` (Task 5) | 4, 5 |
| `HydroBariOS/TodayView.swift` | Plaque (Task 4) ; vitre en blocs, mode Modifier (Task 6) ; touches en rangées et éditeur (Task 7) | 4, 6, 7 |
| `HydroBariOS/TodayLogSheet.swift` | « Réinitialiser ma journée », confirmation, `-HBLog reset` | 5 |
| `HydroBariOS/TodayLogPreview.swift` | `LogEventRow` et `TodayLogPreview` sortis de `TodayView.swift`, lignes masquables | 6 |
| `HydroBariOS/TodayEditPanel.swift` | Panneau du mode Modifier, `EditDoneButton` | 6, 7 |
| `HydroBariOS/PresetKeyRows.swift` | Touches en rangées, touche « + » | 7 |
| `HydroBariOS/PresetKeyEditor.swift` | Éditeur d'une touche, `EditedKey` | 7 |
| `HydroBarCore/AppGroupStore.swift` | `widgetPresets(limit:)`, `WidgetKeyChoice`, `WidgetKeys` | 8 |
| `HydroBarWidget/WidgetKeysConfiguration.swift` | `WidgetAmountEntity`, `WidgetKeysIntent`, `HydroBarKeysProvider` (iPhone) | 8 |
| `HydroBarWidget/HydroBarWidget.swift` | `HydrationEntry.keys`, `WidgetKeyRow`, `AppIntentConfiguration` sur iPhone | 8 |
| `docs/TESTFLIGHT_IOS.md` | Recette sur appareil, arguments de debug | 9 |

Tests (dans `src/HydroBar/HydroBarTests/`) : `QuickPresetEditingTests.swift` (Task 1), `TodayLayoutTests.swift` (Task 2), `UndoPlateTimingTests.swift` (Task 4), `WidgetKeysTests.swift` (Task 8).

Compte attendu : 623 → 630 (T1) → 639 (T2) → 639 (T3) → 640 (T4) → 640 (T5) → 640 (T6) → 640 (T7) → 646 (T8) → 646 (T9).

---

## Task 1 : Core — touches de 3 à 6 et leurs rangées

**Files:**
- Create: `src/HydroBar/HydroBarCore/QuickPresetEditing.swift`
- Test: `src/HydroBar/HydroBarTests/QuickPresetEditingTests.swift`

**Interfaces:**
- Consumes: `QuickPreset` (`ml`, `drinkID`, `.water(_:)`), `QuickPresetStorage.defaults` (`[200, 500, 750]` en eau), dans `HydroBarCore/QuickPreset.swift`.
- Produces:
  - `extension QuickPresetStorage { static let countRange: ClosedRange<Int> /* 3...6 */; static let newKeyCandidatesMl: [Double]; static func appendingKey(to: [QuickPreset]) -> [QuickPreset]?; static func removingKey(at: Int, from: [QuickPreset]) -> [QuickPreset]? }`
  - `enum QuickPresetLayout { static let phoneMaxPerRow = 4; static let macMaxPerRow = 3; static func rows(count: Int, maxPerRow: Int) -> [Range<Int>] }`

- [ ] **Step 1: Écrire les tests qui échouent**

`src/HydroBar/HydroBarTests/QuickPresetEditingTests.swift` :

```swift
//
//  QuickPresetEditingTests.swift
//  HydroBarTests
//
//  Touches de 3 à 6 (spec Personnalisation § 3.1) : ajout d'une touche
//  d'eau au premier volume libre, plafond et plancher, rangées équilibrées.
//

import Testing
import Foundation
@testable import HydroBar

@Test func keyEditingAppendsAWaterKeyWithAnUnusedVolume() throws {
    let four = try #require(QuickPresetStorage.appendingKey(to: QuickPresetStorage.defaults))
    #expect(four.count == 4)
    #expect(four.last == QuickPreset.water(250))
    let taken = [250.0, 500, 750].map(QuickPreset.water)
    #expect(QuickPresetStorage.appendingKey(to: taken)?.last == QuickPreset.water(330))
}

@Test func keyEditingStopsAtSixDistinctKeys() {
    var keys = QuickPresetStorage.defaults
    while let next = QuickPresetStorage.appendingKey(to: keys) { keys = next }
    #expect(keys.count == QuickPresetStorage.countRange.upperBound)
    #expect(keys.map(\.ml) == [200, 500, 750, 250, 330, 150])
}

@Test func keyEditingKeepsAtLeastThreeKeys() {
    #expect(QuickPresetStorage.removingKey(at: 0, from: QuickPresetStorage.defaults) == nil)
    let coffee = QuickPreset(ml: 330, drinkID: "coffee")
    let four = QuickPresetStorage.defaults + [coffee]
    #expect(QuickPresetStorage.removingKey(at: 1, from: four) == [QuickPreset.water(200), QuickPreset.water(750), coffee])
    #expect(QuickPresetStorage.removingKey(at: 4, from: four) == nil)
    #expect(QuickPresetStorage.removingKey(at: -1, from: four) == nil)
}

@Test func keyEditingAppendKeepsTheOtherKeysAsWritten() {
    // La touche d'une boisson pas encore arrivée par la synchro reste telle quelle.
    let keys = [QuickPreset(ml: 330, drinkID: "kombucha-id"), QuickPreset.water(500), QuickPreset.water(750)]
    #expect(QuickPresetStorage.appendingKey(to: keys).map { Array($0.prefix(3)) } == keys)
}

@Test func keyLayoutKeepsOneRowUpToTheLimit() {
    #expect(QuickPresetLayout.rows(count: 3, maxPerRow: QuickPresetLayout.macMaxPerRow) == [0..<3])
    #expect(QuickPresetLayout.rows(count: 4, maxPerRow: QuickPresetLayout.phoneMaxPerRow) == [0..<4])
    #expect(QuickPresetLayout.rows(count: 0, maxPerRow: 3).isEmpty)
}

@Test func keyLayoutSplitsIntoBalancedRowsLongestFirst() {
    #expect(QuickPresetLayout.rows(count: 4, maxPerRow: 3) == [0..<2, 2..<4])
    #expect(QuickPresetLayout.rows(count: 5, maxPerRow: 3) == [0..<3, 3..<5])
    #expect(QuickPresetLayout.rows(count: 6, maxPerRow: 3) == [0..<3, 3..<6])
    #expect(QuickPresetLayout.rows(count: 5, maxPerRow: 4) == [0..<3, 3..<5])
    #expect(QuickPresetLayout.rows(count: 6, maxPerRow: 4) == [0..<3, 3..<6])
}

@Test func keyLayoutPlacesEveryKeyOnce() {
    for maxPerRow in [3, 4] {
        for count in 1...7 {
            let rows = QuickPresetLayout.rows(count: count, maxPerRow: maxPerRow)
            #expect(rows.flatMap { Array($0) } == Array(0..<count))
            #expect(rows.allSatisfy { $0.count <= maxPerRow })
        }
    }
}
```

- [ ] **Step 2: Vérifier qu'ils échouent**

Run: TEST avec `-only-testing:'HydroBarTests/keyEditingAppendsAWaterKeyWithAnUnusedVolume()'`
Expected: échec de compilation (`appendingKey` inconnu).

- [ ] **Step 3: Écrire le code**

`src/HydroBar/HydroBarCore/QuickPresetEditing.swift` :

```swift
//
//  QuickPresetEditing.swift
//  HydroBarCore
//
//  Touches rapides de 3 à 6 (spec Personnalisation § 3.1) : ajouter une
//  touche, en retirer une, et les répartir en rangées (iPhone et popover
//  Mac). Seuls les gestes d'édition respectent les bornes : une liste reçue
//  hors bornes (ancienne version, import, synchro) s'affiche telle quelle.
//

import Foundation

extension QuickPresetStorage {
    /// Nombre de touches permis par les éditeurs.
    static let countRange = 3...6

    /// Volumes proposés à une nouvelle touche : le premier absent des
    /// touches est pris (25 cl, 33 cl, 15 cl, 1 L, 40 cl, 60 cl, 10 cl).
    static let newKeyCandidatesMl: [Double] = [250, 330, 150, 1_000, 400, 600, 100]

    /// Les touches et une touche d'eau de plus, à la fin ; `nil` à 6 touches.
    /// Les autres touches restent telles qu'écrites.
    static func appendingKey(to presets: [QuickPreset]) -> [QuickPreset]? {
        guard presets.count < countRange.upperBound else { return nil }
        let used = Set(presets.map(\.ml))
        let ml = newKeyCandidatesMl.first { !used.contains($0) } ?? newKeyCandidatesMl[0]
        return presets + [.water(ml)]
    }

    /// Les touches sans celle de rang `index` ; `nil` à 3 touches ou pour un
    /// rang invalide.
    static func removingKey(at index: Int, from presets: [QuickPreset]) -> [QuickPreset]? {
        guard presets.count > countRange.lowerBound, presets.indices.contains(index) else { return nil }
        var result = presets
        result.remove(at: index)
        return result
    }
}

/// Répartition des touches en rangées : une seule jusqu'à `maxPerRow`,
/// sinon des rangées équilibrées, les plus longues en haut.
enum QuickPresetLayout {
    /// L'iPhone tient 4 touches par rangée ; le popover Mac (320 pt), 3.
    static let phoneMaxPerRow = 4
    static let macMaxPerRow = 3

    static func rows(count: Int, maxPerRow: Int) -> [Range<Int>] {
        guard count > 0 else { return [] }
        let perRow = max(maxPerRow, 1)
        let rowCount = (count + perRow - 1) / perRow
        let base = count / rowCount
        let extra = count % rowCount
        var rows: [Range<Int>] = []
        var start = 0
        for row in 0..<rowCount {
            let length = base + (row < extra ? 1 : 0)
            rows.append(start..<(start + length))
            start += length
        }
        return rows
    }
}
```

- [ ] **Step 4: Vérifier que tout passe**

Run: TEST puis COUNT
Expected: `TEST SUCCEEDED`, **630** tests (623 + 7).
Run: GARDES, LINT, LINT_NEW — aucune erreur, aucun avertissement.

- [ ] **Step 5: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-perso" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/QuickPresetEditing.swift src/HydroBar/HydroBarTests/QuickPresetEditingTests.swift
git commit -m "$(cat <<'EOF'
Touches : de 3 à 6, ajout, retrait et rangées dans le Core

Une nouvelle touche est de l'eau, au premier volume libre ; on n'en
retire plus à 3 et on n'en ajoute plus à 6. Les rangées restent sur une
ligne jusqu'à 4 touches (iPhone) ou 3 (popover Mac), puis s'équilibrent.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Task 2 : Core — disposition de l'écran Aujourd'hui et boisson du maintien

**Files:**
- Create: `src/HydroBar/HydroBarCore/TodayLayout.swift`
- Test: `src/HydroBar/HydroBarTests/TodayLayoutTests.swift`

**Interfaces:**
- Consumes: `QuickPresetStorage.resolvingArchived(_:custom:)`, `QuickPreset`, `DrinkCatalog.waterID`, `DrinkCatalog.newCustom(name:symbol:tint:factor:now:)`, `DrinkPalette.violet`, `SyncedSettings.keys`.
- Produces:
  - `enum TodayBlock: String, CaseIterable, Codable { case challenge, bonus, log, holdButton; static let movableDefaultOrder: [TodayBlock]; var isMovable: Bool }`
  - `struct TodayLayout: Equatable { static let key = "todayLayout"; static let holdDrinkKey = "holdDrinkID"; let order: [TodayBlock]; let hidden: Set<TodayBlock>; static let standard: TodayLayout; init(order: [TodayBlock], hidden: Set<TodayBlock>); var isStandard: Bool; func isVisible(_: TodayBlock) -> Bool; var visibleOrder: [TodayBlock]; func setting(_: TodayBlock, visible: Bool) -> TodayLayout; func canMove(_: TodayBlock, by: Int) -> Bool; func moving(_: TodayBlock, by: Int) -> TodayLayout; static func decode(_: String?) -> TodayLayout; func encoded() -> String; static func normalized(_: [String], defaultOrder: [TodayBlock]) -> [TodayBlock]; static func holdDrinkID(_: String?, custom: [DrinkKind]) -> String }`

- [ ] **Step 1: Écrire les tests qui échouent**

`src/HydroBar/HydroBarTests/TodayLayoutTests.swift` :

```swift
//
//  TodayLayoutTests.swift
//  HydroBarTests
//
//  Disposition de l'écran Aujourd'hui (spec Personnalisation § 4) : ordre
//  et visibilité des blocs, lecture tolérante (notes de fusion, § 12),
//  boisson du maintien, clés locales.
//

import Testing
import Foundation
@testable import HydroBar

@Test func todayLayoutStandardIsTodaysScreen() {
    let layout = TodayLayout.decode(nil)
    #expect(layout == .standard)
    #expect(layout.order == [.challenge, .bonus, .log])
    #expect(TodayBlock.allCases.allSatisfy(layout.isVisible))
    #expect(layout.isStandard)
    #expect(!TodayBlock.holdButton.isMovable)
}

@Test func todayLayoutRoundTripsThroughItsString() {
    let layout = TodayLayout.standard.moving(.log, by: -2).setting(.challenge, visible: false)
    #expect(layout.order == [.log, .challenge, .bonus])
    #expect(TodayLayout.decode(layout.encoded()) == layout)
}

@Test func todayLayoutIgnoresUnknownBlocksAndInsertsMissingOnes() {
    // Un bloc d'une autre version (« streak ») est ignoré ; « bonus », absent,
    // revient juste avant le premier bloc qui le suit par défaut (« log »).
    let raw = #"{"hidden":["streak","log"],"order":["streak","log","challenge"]}"#
    let layout = TodayLayout.decode(raw)
    #expect(layout.order == [.bonus, .log, .challenge])
    #expect(layout.hidden == [.log])
    // Un bloc manquant en tête reprend sa place devant son suivant.
    #expect(TodayLayout.normalized(["bonus", "log"]) == [.challenge, .bonus, .log])
}

@Test func todayLayoutUnreadableValueFallsBackToStandard() {
    #expect(TodayLayout.decode("") == .standard)
    #expect(TodayLayout.decode("pas du JSON") == .standard)
    #expect(TodayLayout.decode(#"{"order":["log","log","holdButton"]}"#) == .standard)
}

@Test func todayLayoutMovesWithinBounds() {
    let standard = TodayLayout.standard
    #expect(standard.moving(.log, by: -1).order == [.challenge, .log, .bonus])
    #expect(standard.moving(.challenge, by: 1).order == [.bonus, .challenge, .log])
    #expect(!standard.canMove(.challenge, by: -1))
    #expect(!standard.canMove(.log, by: 1))
    #expect(standard.moving(.challenge, by: -1) == standard)
    #expect(standard.moving(.holdButton, by: 1) == standard)
}

@Test func todayLayoutHidesAndShowsBlocks() {
    let hidden = TodayLayout.standard.setting(.holdButton, visible: false).setting(.bonus, visible: false)
    #expect(!hidden.isVisible(.holdButton))
    #expect(hidden.visibleOrder == [.challenge, .log])
    #expect(!hidden.isStandard)
    #expect(hidden.setting(.holdButton, visible: true).setting(.bonus, visible: true).isStandard)
}

@Test func todayLayoutStandardEncodesAsEmptyString() {
    #expect(TodayLayout.standard.encoded().isEmpty)
    let layout = TodayLayout.standard.setting(.holdButton, visible: false)
    #expect(layout.encoded() == #"{"hidden":["holdButton"],"order":["challenge","bonus","log"]}"#)
}

@Test func todayLayoutHoldDrinkFallsBackToWater() throws {
    var kombucha = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                      tint: DrinkPalette.violet, factor: 0.9, now: .now))
    #expect(TodayLayout.holdDrinkID(nil, custom: []) == DrinkCatalog.waterID)
    #expect(TodayLayout.holdDrinkID("", custom: []) == DrinkCatalog.waterID)
    #expect(TodayLayout.holdDrinkID("coffee", custom: []) == "coffee")
    #expect(TodayLayout.holdDrinkID(kombucha.id, custom: [kombucha]) == kombucha.id)
    kombucha.archived = true
    #expect(TodayLayout.holdDrinkID(kombucha.id, custom: [kombucha]) == DrinkCatalog.waterID)
    #expect(TodayLayout.holdDrinkID("gone", custom: []) == DrinkCatalog.waterID)
}

@Test func todayLayoutKeysStayOnTheDevice() {
    #expect(TodayLayout.key == "todayLayout")
    #expect(TodayLayout.holdDrinkKey == "holdDrinkID")
    #expect(SyncedSettings.keys.isDisjoint(with: [TodayLayout.key, TodayLayout.holdDrinkKey]))
}
```

- [ ] **Step 2: Vérifier qu'ils échouent**

Run: TEST avec `-only-testing:'HydroBarTests/todayLayoutStandardIsTodaysScreen()'`
Expected: échec de compilation (`TodayLayout` inconnu).

- [ ] **Step 3: Écrire le code**

`src/HydroBar/HydroBarCore/TodayLayout.swift` :

```swift
//
//  TodayLayout.swift
//  HydroBarCore
//
//  Disposition de l'écran Aujourd'hui sur l'iPhone (spec Personnalisation
//  § 4) : ordre et visibilité des blocs, boisson de « Maintenir pour
//  ajouter ». Réglages locaux à l'appareil, jamais synchronisés.
//
//  La lecture est tolérante (spec § 4.4 et § 12) : un bloc inconnu (version
//  plus récente, bloc « Série » d'une branche pas encore fusionnée) est
//  ignoré, un bloc nouveau absent d'une disposition enregistrée reprend sa
//  place par défaut. Rien ne se perd, rien n'échoue.
//

import Foundation

/// Un bloc de l'écran Aujourd'hui que l'on peut montrer ou masquer.
enum TodayBlock: String, CaseIterable, Codable {
    case challenge
    case bonus
    case log
    case holdButton

    /// Les blocs de la vitre qui défile, dans l'ordre par défaut. « Maintenir
    /// pour ajouter » reste sous les touches : on le masque, on ne le
    /// déplace pas.
    static let movableDefaultOrder: [TodayBlock] = [.challenge, .bonus, .log]

    var isMovable: Bool { Self.movableDefaultOrder.contains(self) }
}

struct TodayLayout: Equatable {
    /// Chaîne JSON `{"hidden":[…],"order":[…]}`, vide pour la disposition par défaut.
    static let key = "todayLayout"
    /// Identifiant de la boisson du maintien, vide pour l'eau.
    static let holdDrinkKey = "holdDrinkID"

    /// Les blocs déplaçables, dans l'ordre affiché (masqués compris).
    let order: [TodayBlock]
    let hidden: Set<TodayBlock>

    static let standard = TodayLayout(order: TodayBlock.movableDefaultOrder, hidden: [])

    init(order: [TodayBlock], hidden: Set<TodayBlock>) {
        self.init(rawOrder: order.map(\.rawValue), hidden: hidden)
    }

    private init(rawOrder: [String], hidden: Set<TodayBlock>) {
        self.order = Self.normalized(rawOrder)
        self.hidden = hidden
    }

    var isStandard: Bool { self == .standard }

    func isVisible(_ block: TodayBlock) -> Bool { !hidden.contains(block) }

    var visibleOrder: [TodayBlock] { order.filter(isVisible) }

    // MARK: - Modifier

    func setting(_ block: TodayBlock, visible: Bool) -> TodayLayout {
        var hidden = hidden
        if visible { hidden.remove(block) } else { hidden.insert(block) }
        return TodayLayout(order: order, hidden: hidden)
    }

    func canMove(_ block: TodayBlock, by offset: Int) -> Bool {
        guard offset != 0, let index = order.firstIndex(of: block) else { return false }
        return order.indices.contains(index + offset)
    }

    /// Le bloc monté (`offset` négatif) ou descendu ; inchangé hors bornes.
    func moving(_ block: TodayBlock, by offset: Int) -> TodayLayout {
        guard canMove(block, by: offset), let index = order.firstIndex(of: block) else { return self }
        var order = order
        order.remove(at: index)
        order.insert(block, at: index + offset)
        return TodayLayout(order: order, hidden: hidden)
    }

    // MARK: - Stockage

    /// Champs facultatifs : une valeur partielle se lit encore.
    private struct Stored: Codable {
        var order: [String]?
        var hidden: [String]?
    }

    /// Valeur absente ou illisible : la disposition par défaut.
    static func decode(_ raw: String?) -> TodayLayout {
        guard let data = raw?.data(using: .utf8), !data.isEmpty,
              let stored = try? JSONDecoder().decode(Stored.self, from: data) else { return .standard }
        return TodayLayout(rawOrder: stored.order ?? [],
                           hidden: Set((stored.hidden ?? []).compactMap(TodayBlock.init(rawValue:))))
    }

    /// `""` pour la disposition par défaut : la clé garde sa valeur initiale.
    /// Clés et blocs masqués triés, pour une valeur stable.
    func encoded() -> String {
        guard !isStandard else { return "" }
        let stored = Stored(order: order.map(\.rawValue), hidden: hidden.map(\.rawValue).sorted())
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(stored), let raw = String(data: data, encoding: .utf8) else { return "" }
        return raw
    }

    /// L'ordre lu : blocs inconnus, doublons et blocs non déplaçables
    /// ignorés ; un bloc manquant est inséré juste avant le premier bloc qui
    /// le suit dans l'ordre par défaut et qui est présent, sinon à la fin.
    static func normalized(_ raw: [String],
                           defaultOrder: [TodayBlock] = TodayBlock.movableDefaultOrder) -> [TodayBlock] {
        var result: [TodayBlock] = []
        for value in raw {
            guard let block = TodayBlock(rawValue: value), defaultOrder.contains(block),
                  !result.contains(block) else { continue }
            result.append(block)
        }
        for (position, block) in defaultOrder.enumerated() where !result.contains(block) {
            let next = defaultOrder[(position + 1)...].first { result.contains($0) }
            if let next, let index = result.firstIndex(of: next) {
                result.insert(block, at: index)
            } else {
                result.append(block)
            }
        }
        return result
    }

    // MARK: - Boisson du maintien

    /// La boisson de « Maintenir pour ajouter » : l'eau par défaut, et l'eau
    /// si la boisson perso choisie est archivée ou inconnue (même règle que
    /// les touches, `QuickPresetStorage.resolvingArchived`).
    static func holdDrinkID(_ raw: String?, custom: [DrinkKind]) -> String {
        guard let raw, !raw.isEmpty else { return DrinkCatalog.waterID }
        return QuickPresetStorage.resolvingArchived([QuickPreset(ml: 1, drinkID: raw)], custom: custom)
            .first?.drinkID ?? DrinkCatalog.waterID
    }
}
```

- [ ] **Step 4: Vérifier que tout passe**

Run: TEST puis COUNT
Expected: `TEST SUCCEEDED`, **639** tests (630 + 9).
Run: GARDES, LINT, LINT_NEW — aucune erreur, aucun avertissement.

- [ ] **Step 5: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-perso" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/TodayLayout.swift src/HydroBar/HydroBarTests/TodayLayoutTests.swift
git commit -m "$(cat <<'EOF'
Aujourd'hui : disposition des blocs et boisson du maintien dans le Core

Ordre et visibilité de la pastille du défi, des plaques de bonus, de
l'aperçu du journal et de « Maintenir pour ajouter », codés en JSON
local. La lecture ignore un bloc inconnu et remet un bloc manquant à sa
place par défaut, pour accueillir le bloc Série à la fusion.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Task 3 : Manager et Mac — touches de 3 à 6, prise rendue, boisson du maintien

**Files:**
- Modify: `src/HydroBar/HydroBarShared/HydrationManager.swift` (ajouts et maintien)
- Modify: `src/HydroBar/HydroBarShared/HydrationManager+Drinks.swift` (`add(_ preset:)`)
- Modify: `src/HydroBar/HydroBarShared/HydrationManager+Notifications.swift` (commentaire)
- Create: `src/HydroBar/HydroBarShared/HydrationManager+TodayEdit.swift`
- Modify: `src/HydroBar/HydroBar/MainView.swift` (rangées du popover)
- Modify: `src/HydroBar/HydroBar/HydrationSettingsPage.swift` (carte des touches)
- Modify: `src/HydroBar/HydroBariOS/HydrationSettingsForm.swift` (ajout et retrait)
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (2 clés)

**Interfaces:**
- Consumes: Task 1 (`QuickPresetStorage.appendingKey/removingKey/countRange`, `QuickPresetLayout`), Task 2 (`TodayLayout.holdDrinkID`) ; manager : `storedQuickPresets`, `quickPresets` (setter : écrit, rafraîchit notifications et widget), `drink(withID:)`, `drinkName(_:)`, `displayValue(for:)`, `log.customDrinks`.
- Produces (utilisées par les Tasks 4 à 7) :
  - `@discardableResult func addDrink(amount: Double, drink: DrinkKind, bottle: Int? = nil) -> IntakeEvent?`
  - `@discardableResult func addWater(amount: Double, bottle: Int? = nil) -> IntakeEvent?`
  - `@discardableResult func add(_ preset: QuickPreset) -> IntakeEvent?`
  - `func beginHoldSession(drink: DrinkKind = DrinkCatalog.water)` ; `@discardableResult func endHoldSession() -> IntakeEvent?`
  - `var canAddQuickPreset: Bool`, `var canRemoveQuickPreset: Bool`, `@discardableResult func appendQuickPreset() -> Int?`, `func removeQuickPreset(at: Int)`, `func holdDrink(raw: String?) -> DrinkKind`, `func addedText(for: IntakeEvent) -> String`
  - Chaînes : `"Add a Key"` (commentaire `Button: add a quick key (from 3 to 6)`), `"Remove This Key"` (commentaire `Button: remove a quick key (at least 3 stay)`).

- [ ] **Step 1: La prise rendue et la boisson du maintien dans `HydrationManager.swift`**

Ces retouches ajoutent 9 lignes (le fichier reste sous 1 400). Remplacer :

```swift
    /// Total de l'appui en cours, affiché sur le bouton pendant l'appui.
    @Published private(set) var holdTotalMl: Double = 0

    func beginHoldSession() {
        holdSessionTotal = 0
        holdTotalMl = 0
    }
```

par :

```swift
    /// Total de l'appui en cours, affiché sur le bouton pendant l'appui.
    @Published private(set) var holdTotalMl: Double = 0
    /// La boisson de l'appui en cours (iPhone, spec Personnalisation § 4.3).
    private var holdDrink = DrinkCatalog.water

    /// `drink` : la boisson du geste ; l'anneau suit sa part comptée pendant
    /// l'appui. L'eau par défaut (Mac).
    func beginHoldSession(drink: DrinkKind = DrinkCatalog.water) {
        holdDrink = drink
        holdSessionTotal = 0
        holdTotalMl = 0
    }
```

Remplacer :

```swift
    /// Clôt l'appui : une seule prise dans le journal, une seule entrée
    /// d'annulation, une seule reprogrammation des notifications.
    func endHoldSession() {
        guard let total = holdSessionTotal else { return }
        holdSessionTotal = nil
        holdTotalMl = 0
        if total > 0 {
            addWater(amount: total)
        } else {
            refreshDerivedState()
        }
        flushPendingWrites()
    }
```

par :

```swift
    /// Clôt l'appui : une seule prise dans le journal, une seule entrée
    /// d'annulation, une seule reprogrammation des notifications.
    /// - Returns: la prise ajoutée, `nil` si l'appui n'a rien ajouté.
    @discardableResult
    func endHoldSession() -> IntakeEvent? {
        guard let total = holdSessionTotal else { return nil }
        holdSessionTotal = nil
        holdTotalMl = 0
        var event: IntakeEvent?
        if total > 0 {
            event = addDrink(amount: total, drink: holdDrink)
        } else {
            refreshDerivedState()
        }
        holdDrink = DrinkCatalog.water
        flushPendingWrites()
        return event
    }
```

Dans `refreshDerivedState()`, remplacer :

```swift
        currentMl = log.total(on: Date(), calendar: calendar) + (holdSessionTotal ?? 0)
```

par :

```swift
        currentMl = log.total(on: Date(), calendar: calendar) + (holdSessionTotal ?? 0) * holdDrink.factor
```

Remplacer :

```swift
    /// Ajoute de l'eau, en ml. `bottle` : numéro de la gourde du jour, en mode gourde.
    func addWater(amount: Double, bottle: Int? = nil) {
        addDrink(amount: amount, drink: DrinkCatalog.water, bottle: bottle)
    }

    /// Ajoute une prise de `drink`, en ml de volume bu.
    func addDrink(amount: Double, drink: DrinkKind, bottle: Int? = nil) {
```

par :

```swift
    /// Ajoute de l'eau, en ml. `bottle` : numéro de la gourde du jour, en mode gourde.
    @discardableResult
    func addWater(amount: Double, bottle: Int? = nil) -> IntakeEvent? {
        addDrink(amount: amount, drink: DrinkCatalog.water, bottle: bottle)
    }

    /// Ajoute une prise de `drink`, en ml de volume bu.
    /// - Returns: la prise ajoutée (l'écran Aujourd'hui propose de l'annuler).
    @discardableResult
    func addDrink(amount: Double, drink: DrinkKind, bottle: Int? = nil) -> IntakeEvent? {
```

Dans le corps d'`addDrink`, remplacer :

```swift
        guard journal.add(amountMl: amount, bottle: bottle, drink: drink, goalMl: targetMl) != nil else { return }
```

par :

```swift
        guard let event = journal.add(amountMl: amount, bottle: bottle, drink: drink, goalMl: targetMl) else { return nil }
```

et la dernière ligne du corps, `        intakeAdded.send(amount)`, par :

```swift
        intakeAdded.send(amount)
        return event
```

- [ ] **Step 2: `add(_ preset:)` rend la prise**

Dans `src/HydroBar/HydroBarShared/HydrationManager+Drinks.swift`, remplacer :

```swift
    /// Ajoute la boisson d'une touche.
    func add(_ preset: QuickPreset) {
        addDrink(amount: preset.ml, drink: drink(withID: preset.drinkID))
    }
```

par :

```swift
    /// Ajoute la boisson d'une touche.
    @discardableResult
    func add(_ preset: QuickPreset) -> IntakeEvent? {
        addDrink(amount: preset.ml, drink: drink(withID: preset.drinkID))
    }
```

Les appels existants (`manager.add(preset)`, `manager.addWater(amount:)`, `manager.endHoldSession()`, en instruction ou en fermeture d'une seule expression) compilent sans changement : le résultat est ignoré.

- [ ] **Step 3: Commentaire des actions de notification**

Dans `src/HydroBar/HydroBarShared/HydrationManager+Notifications.swift`, remplacer :

```swift
    /// Nombre de presets proposés en boutons : au-delà, le menu des actions
    /// devient une liste qu'on ne lit plus.
```

par :

```swift
    /// Nombre de presets proposés en boutons : au-delà, le menu des actions
    /// devient une liste qu'on ne lit plus. Les touches 4 à 6 (spec
    /// Personnalisation § 3.4) n'ont pas de bouton ; avec « Après le sport »,
    /// une notification garde au plus 7 actions.
```

- [ ] **Step 4: Extension du manager**

`src/HydroBar/HydroBarShared/HydrationManager+TodayEdit.swift` :

```swift
//
//  HydrationManager+TodayEdit.swift
//  HydroBar
//
//  Personnalisation (spec Personnalisation § 3, 4.3 et 7) : touches de 3 à
//  6, boisson de « Maintenir pour ajouter », texte de la plaque « Annuler »
//  après un ajout. Les touches restent le réglage synchronisé `quickPresets`.
//

import Foundation

extension HydrationManager {

    // MARK: - Touches de 3 à 6

    var canAddQuickPreset: Bool {
        QuickPresetStorage.appendingKey(to: storedQuickPresets) != nil
    }

    var canRemoveQuickPreset: Bool {
        storedQuickPresets.count > QuickPresetStorage.countRange.lowerBound
    }

    /// Ajoute une touche d'eau à la fin.
    /// - Returns: son rang, pour ouvrir aussitôt son éditeur ; `nil` à 6 touches.
    @discardableResult
    func appendQuickPreset() -> Int? {
        guard let presets = QuickPresetStorage.appendingKey(to: storedQuickPresets) else { return nil }
        quickPresets = presets
        return presets.count - 1
    }

    /// Retire la touche de rang `index` ; rien à 3 touches.
    func removeQuickPreset(at index: Int) {
        guard let presets = QuickPresetStorage.removingKey(at: index, from: storedQuickPresets) else { return }
        quickPresets = presets
    }

    // MARK: - Boisson du maintien (iPhone, réglage local)

    /// La boisson de « Maintenir pour ajouter » pour la valeur brute de
    /// `TodayLayout.holdDrinkKey` : l'eau par défaut ou si elle est archivée.
    func holdDrink(raw: String?) -> DrinkKind {
        drink(withID: TodayLayout.holdDrinkID(raw, custom: log.customDrinks))
    }

    // MARK: - Plaque « Annuler » après un ajout

    /// « +20 cl » pour l'eau, « +20 cl · Café » sinon (volume bu).
    func addedText(for event: IntakeEvent) -> String {
        let amount = "+" + displayValue(for: event.amountMl)
        guard let id = event.drinkID, id != DrinkCatalog.waterID else { return amount }
        return String(format: String(localized: "%1$@ · %2$@", comment: "A key: the amount, then the drink name"),
                      amount, drinkName(drink(withID: id)))
    }
}
```

- [ ] **Step 5: Popover Mac en rangées**

Dans `src/HydroBar/HydroBar/MainView.swift`, remplacer tout le bloc qui va de `            // Grille Presets` jusqu'au `.padding(.horizontal, 20)` qui suit la `LazyVGrid` (inclus) par :

```swift
            // Touches : de 3 à 6, sur une ou deux rangées (spec Personnalisation § 3.3).
            VStack(spacing: 12) {
                let presets = manager.quickPresets
                ForEach(QuickPresetLayout.rows(count: presets.count, maxPerRow: QuickPresetLayout.macMaxPerRow),
                        id: \.lowerBound) { row in
                    HStack(spacing: 12) {
                        ForEach(row, id: \.self) { index in
                            presetButton(presets[index])
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
```

Puis ajouter dans `MainContentView`, juste avant `    private func startHolding() {` :

```swift
    /// Une touche du popover : volume, et l'icône de la boisson hors eau.
    private func presetButton(_ preset: QuickPreset) -> some View {
        Button(action: {
            manager.add(preset)
        }) {
            HStack(spacing: 4) {
                if !preset.isWater {
                    DrinkIcon(drink: manager.drink(withID: preset.drinkID), textStyle: .callout)
                }
                Text(verbatim: manager.displayValue(for: preset.ml))
            }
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

- [ ] **Step 6: Réglages Mac : 3 à 6 touches**

Dans `src/HydroBar/HydroBar/HydrationSettingsPage.swift`, remplacer toute la propriété `presetsCard` (du commentaire `/// Les trois touches du popover, éditées sur place.` jusqu'à l'accolade qui la ferme, juste avant `    private func updatePreset(at index: Int, ml: Double) {`) par :

```swift
    /// Les touches du popover (3 à 6), éditées sur place, sur une ou deux
    /// rangées (spec Personnalisation § 3.3).
    private var presetsCard: some View {
        SettingsCard(title: Text("Your usual glasses", comment: "Onboarding step title"),
                     footer: Text("One click on a preset logs it. Set them to the glasses and bottles you actually use.",
                                  comment: "Onboarding step subtitle")) {
            VStack(alignment: .leading, spacing: 12) {
                let volumes = manager.presetVolumesMl
                ForEach(QuickPresetLayout.rows(count: volumes.count, maxPerRow: QuickPresetLayout.macMaxPerRow),
                        id: \.lowerBound) { row in
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(row, id: \.self) { index in
                            presetCell(index: index, ml: volumes[index])
                        }
                    }
                }
                Button {
                    manager.appendQuickPreset()
                } label: {
                    Label(String(localized: "Add a Key", comment: "Button: add a quick key (from 3 to 6)"),
                          systemImage: "plus")
                }
                .disabled(!manager.canAddQuickPreset)
            }
            .padding(.vertical, 5)
        }
    }

    /// Une touche : volume, boisson et « − » (désactivé à 3 touches).
    private func presetCell(index: Int, ml: Double) -> some View {
        VStack(spacing: 6) {
            AmountField(manager: manager, valueMl: ml, rangeMl: HydrationLimits.single,
                        fieldWidth: 54, isBordered: false) {
                updatePreset(at: index, ml: $0)
            }
            .font(Theme.Font.bodyMedium)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .modifier(PresetSurface())
            .accessibilityLabel(Text(verbatim: HotkeyAction.preset(index).localizedName))

            HStack(spacing: 4) {
                // Menu « Boisson » de la touche (spec § 3.4).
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

                Button {
                    manager.removeQuickPreset(at: index)
                } label: {
                    Image(systemName: "minus.circle")
                }
                .buttonStyle(.borderless)
                .disabled(!manager.canRemoveQuickPreset)
                .help(String(localized: "Remove This Key", comment: "Button: remove a quick key (at least 3 stay)"))
                .accessibilityLabel(String(localized: "Remove This Key", comment: "Button: remove a quick key (at least 3 stay)"))
            }
        }
        .frame(maxWidth: .infinity)
    }
```

- [ ] **Step 7: Réglages iPhone : ajout et retrait**

Dans `src/HydroBar/HydroBariOS/HydrationSettingsForm.swift`, dans la section des touches, remplacer :

```swift
                        } label: {
                            Text("Drink", comment: "Label: the drink type of a preset")
                        }
                    }
                }
            } header: {
                Text("Your usual glasses", comment: "Onboarding step title")
```

par :

```swift
                        } label: {
                            Text("Drink", comment: "Label: the drink type of a preset")
                        }
                    }
                }
                // De 3 à 6 touches (spec Personnalisation § 3.2) : balayer pour retirer.
                .onDelete { offsets in
                    if let index = offsets.first { manager.removeQuickPreset(at: index) }
                }
                .deleteDisabled(!manager.canRemoveQuickPreset)
                Button {
                    manager.appendQuickPreset()
                } label: {
                    Label(String(localized: "Add a Key", comment: "Button: add a quick key (from 3 to 6)"),
                          systemImage: "plus.circle")
                }
                .disabled(!manager.canAddQuickPreset)
            } header: {
                Text("Your usual glasses", comment: "Onboarding step title")
```

- [ ] **Step 8: Chaînes**

`build/strings-t3.json` :

```json
[
  {"key": "Add a Key", "comment": "Button: add a quick key (from 3 to 6)",
   "de": "Taste hinzufügen", "es": "Añadir un botón", "fr": "Ajouter une touche", "it": "Aggiungi un tasto",
   "ja": "ボタンを追加", "nl": "Knop toevoegen", "pt": "Adicionar um botão", "zh-Hans": "添加按钮"},
  {"key": "Remove This Key", "comment": "Button: remove a quick key (at least 3 stay)",
   "de": "Diese Taste entfernen", "es": "Quitar este botón", "fr": "Retirer cette touche", "it": "Rimuovi questo tasto",
   "ja": "このボタンを削除", "nl": "Deze knop verwijderen", "pt": "Remover este botão", "zh-Hans": "移除此按钮"}
]
```

Run: ADD_STRINGS avec `build/strings-t3.json`, STRINGS_FIX, puis STRINGS (aucune sortie).

- [ ] **Step 9: Vérifier que tout passe**

Run: `wc -l src/HydroBar/HydroBarShared/HydrationManager.swift` — 1 354 lignes au plus.
Run: TEST puis COUNT — `TEST SUCCEEDED`, **639** tests.
Run: BUILD iOS et BUILD App Store Mac — `BUILD SUCCEEDED`.
Run: GARDES, LINT, LINT_NEW — aucune erreur, aucun avertissement.

- [ ] **Step 10: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-perso" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarShared/HydrationManager.swift src/HydroBar/HydroBarShared/HydrationManager+Drinks.swift \
  src/HydroBar/HydroBarShared/HydrationManager+Notifications.swift src/HydroBar/HydroBarShared/HydrationManager+TodayEdit.swift \
  src/HydroBar/HydroBar/MainView.swift src/HydroBar/HydroBar/HydrationSettingsPage.swift \
  src/HydroBar/HydroBariOS/HydrationSettingsForm.swift src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "$(cat <<'EOF'
Touches : de 3 à 6 sur iPhone et Mac, prise rendue par les ajouts

Le popover affiche toutes les touches sur une ou deux rangées ; les
réglages Mac et iPhone ajoutent et retirent des touches entre 3 et 6.
addDrink, addWater et endHoldSession rendent la prise ajoutée, et
l'appui long peut porter une autre boisson que l'eau.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Task 4 : iPhone — plaque « Annuler » après un ajout, boisson du maintien

**Files:**
- Create: `src/HydroBar/HydroBarCore/UndoPlateTiming.swift`
- Create: `src/HydroBar/HydroBariOS/AddUndoPlate.swift`
- Modify: `src/HydroBar/HydroBariOS/HoldToAddButton.swift` (réécrit)
- Modify: `src/HydroBar/HydroBariOS/PresetKey.swift` (`onAdded`)
- Modify: `src/HydroBar/HydroBariOS/DrinkSheetParts.swift` (durée partagée)
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift` (plaque, rappels)
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (2 clés)
- Test: `src/HydroBar/HydroBarTests/UndoPlateTimingTests.swift`

**Interfaces:**
- Consumes: Task 3 (`addDrink(...) -> IntakeEvent?`, `beginHoldSession(drink:)`, `endHoldSession() -> IntakeEvent?`, `holdDrink(raw:)`, `addedText(for:)`), Task 2 (`TodayLayout.holdDrinkKey`), `HydrationManager.removeEvent(id:)`, `todayEvents`.
- Produces:
  - `enum UndoPlateTiming { static let standard: TimeInterval; static let withVoiceOver: TimeInterval; static func duration(voiceOverRunning: Bool) -> TimeInterval }`
  - `@MainActor final class TodayAddUndo: ObservableObject { init(event: IntakeEvent? = nil); @Published private(set) var event: IntakeEvent?; func offer(_: IntakeEvent, manager: HydrationManager); func undo(_: HydrationManager); func withdraw() }`
  - `struct AddUndoPlate: View { init(undo: TodayAddUndo, manager: HydrationManager) }`
  - `PresetKey(manager:preset:reservesBadgeRow:onAdded:onAdd:)` ; `HoldToAddButton(manager:onHoldChange:onAdded:)`
  - Argument Debug `-HBToday undo`. Chaînes : `"Added: %@"`, `"Hold to Add · %@"`.

- [ ] **Step 1: Écrire le test qui échoue**

`src/HydroBar/HydroBarTests/UndoPlateTimingTests.swift` :

```swift
//
//  UndoPlateTimingTests.swift
//  HydroBarTests
//
//  Durée des plaques « Annuler » (journal et Aujourd'hui, spec
//  Personnalisation § 7) : 5 s, 10 s avec VoiceOver.
//

import Testing
import Foundation
@testable import HydroBar

@Test func undoPlateTimingGivesVoiceOverTimeToReachTheButton() {
    #expect(UndoPlateTiming.duration(voiceOverRunning: false) == 5)
    #expect(UndoPlateTiming.duration(voiceOverRunning: true) == 10)
}
```

Run: TEST avec `-only-testing:'HydroBarTests/undoPlateTimingGivesVoiceOverTimeToReachTheButton()'` — échec de compilation attendu.

- [ ] **Step 2: `UndoPlateTiming`**

`src/HydroBar/HydroBarCore/UndoPlateTiming.swift` :

```swift
//
//  UndoPlateTiming.swift
//  HydroBarCore
//
//  Combien de temps une plaque « Annuler » reste affichée (journal du jour,
//  écran Aujourd'hui) : cinq secondes, dix avec VoiceOver, le temps
//  d'atteindre le bouton.
//

import Foundation

enum UndoPlateTiming {
    static let standard: TimeInterval = 5
    static let withVoiceOver: TimeInterval = 10

    static func duration(voiceOverRunning: Bool) -> TimeInterval {
        voiceOverRunning ? withVoiceOver : standard
    }
}
```

Dans `src/HydroBar/HydroBariOS/DrinkSheetParts.swift`, remplacer :

```swift
        let delay: TimeInterval = UIAccessibility.isVoiceOverRunning ? 10 : 5
```

par :

```swift
        let delay = UndoPlateTiming.duration(voiceOverRunning: UIAccessibility.isVoiceOverRunning)
```

- [ ] **Step 3: La plaque**

`src/HydroBar/HydroBariOS/AddUndoPlate.swift` :

```swift
//
//  AddUndoPlate.swift
//  HydroBariOS
//
//  « +20 cl · Annuler » sous la légende de l'anneau, après un ajout fait
//  sur Aujourd'hui (spec Personnalisation § 7) : toucher une touche, choisir
//  une boisson dans son menu, relâcher « Maintenir pour ajouter ». Jamais
//  pour le widget, une notification ou Raccourcis. Annuler supprime la prise
//  par le chemin normal (`removeEvent`, pierre tombale, Santé) : pas par
//  `undo()`, qui viserait la dernière action de la pile, peut-être une autre.
//

import SwiftUI
import UIKit

/// L'état de la plaque : la prise proposée à l'annulation, et le jeton qui
/// périme un minuteur dépassé.
@MainActor
final class TodayAddUndo: ObservableObject {
    @Published private(set) var event: IntakeEvent?
    private var token = 0

    /// `event` : plaque visible d'emblée (capture de recette `-HBToday undo`).
    init(event: IntakeEvent? = nil) {
        self.event = event
    }

    /// Propose d'annuler `event` ; remplace la plaque précédente et relance
    /// la durée. VoiceOver annonce la prise.
    func offer(_ event: IntakeEvent, manager: HydrationManager) {
        self.event = event
        let text = manager.addedText(for: event)
        AccessibilityNotification.Announcement(
            String(format: String(localized: "Added: %@",
                                  comment: "VoiceOver announcement after adding a drink on Today; %@ is the amount (and drink)"),
                   text)).post()
        token += 1
        let current = token
        let delay = UndoPlateTiming.duration(voiceOverRunning: UIAccessibility.isVoiceOverRunning)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self, current == self.token else { return }
            self.event = nil
        }
    }

    /// Supprime la prise proposée. Déjà supprimée ailleurs : rien.
    func undo(_ manager: HydrationManager) {
        guard let event else { return }
        withdraw()
        manager.removeEvent(id: event.id)
    }

    /// Retire la plaque et périme son minuteur.
    func withdraw() {
        token += 1
        event = nil
    }
}

/// La capsule de verre : la prise, puis le bouton « Annuler ».
struct AddUndoPlate: View {
    @ObservedObject var undo: TodayAddUndo
    let manager: HydrationManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if let event = undo.event {
                HStack(spacing: 6) {
                    Text(verbatim: manager.addedText(for: event))
                        .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                        .monospacedDigit()
                        .foregroundStyle(Brand.labelOnDark)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Button { undo.undo(manager) } label: {
                        Text("Undo", comment: "Undo menu item")
                            .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                            .foregroundStyle(Brand.waterLight)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle())
                }
                .padding(.leading, 16)
                .padding(.trailing, 4)
                .background(Capsule().fill(Brand.glassControl))
                .overlay(Capsule().strokeBorder(Brand.glassControlRim, lineWidth: 1))
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
        .animation(reduceMotion ? nil : Brand.uiCurve(0.3), value: undo.event?.id)
    }
}
```

- [ ] **Step 4: « Maintenir pour ajouter » : boisson, libellé, prise rendue**

Remplacer tout `src/HydroBar/HydroBariOS/HoldToAddButton.swift` par :

```swift
//
//  HoldToAddButton.swift
//  HydroBariOS
//
//  Le pendant iPhone du HoldButton Mac : on maintient le doigt, le bouton se
//  remplit comme un verre, un retour haptique marque chaque palier. Une seule
//  prise, une seule entrée d'annulation à la fin (endHoldSession).
//
//  La boisson du geste se règle dans le mode Modifier (spec Personnalisation
//  § 4.3, réglage local `holdDrinkID`) : « Maintenir pour ajouter · Café »
//  au repos, « +20 cl · Café » pendant l'appui. L'eau ne se nomme pas.
//
//  Habillage du site : bleu action (plus sombre pendant l'appui), coins de
//  14 pt, libellé blanc en Instrument Sans gras. Le remplissage est un voile
//  blanc qui monte, liseré d'eau claire : le libellé blanc reste lisible.
//

import SwiftUI

struct HoldToAddButton: View {
    @ObservedObject var manager: HydrationManager
    /// Prévient l'écran à chaque début et fin d'appui (il fait monter des
    /// bulles dans l'anneau). Un rappel plutôt qu'un Binding : l'état reste
    /// la propriété du bouton, l'écran ne fait que l'écouter.
    var onHoldChange: (Bool) -> Void = { _ in }
    /// La prise ajoutée à la fin de l'appui : l'écran propose « Annuler ».
    var onAdded: (IntakeEvent) -> Void = { _ in }
    @AppStorage(TodayLayout.holdDrinkKey) private var holdDrinkRaw = ""
    @State private var isHolding = false
    @State private var timer: Timer?
    @State private var lastTotal: Double = 0
    @State private var steps = 0
    /// Numéro de la prise en cours : l'arrêt différé de VoiceOver ne coupe
    /// que la prise qui l'a lancé, jamais une prise plus récente.
    @State private var sessionID = 0
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var drink: DrinkKind { manager.holdDrink(raw: holdDrinkRaw) }

    private var label: String {
        let isWater = drink.id == DrinkCatalog.waterID
        if isHolding {
            let amount = "+" + manager.displayValue(for: manager.holdTotalMl)
            guard !isWater else { return amount }
            return String(format: String(localized: "%1$@ · %2$@", comment: "A key: the amount, then the drink name"),
                          amount, manager.drinkName(drink))
        }
        guard !isWater else {
            return String(localized: "Hold to Add", comment: "Button to add water continuously while pressed")
        }
        return String(format: String(localized: "Hold to Add · %@",
                                     comment: "Hold to Add button when it logs another drink than water; %@ is the drink name"),
                      manager.drinkName(drink))
    }

    var body: some View {
        let fill = min(manager.holdTotalMl / HoldToAdd.fullFillMl, 1)
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        // Le libellé porte la taille : le bouton grandit avec Dynamic Type.
        Text(verbatim: label)
            .font(BrandFonts.text(18, weight: .bold, relativeTo: .headline))
            .foregroundStyle(.white)
            .monospacedDigit()
            .multilineTextAlignment(.center)
            .padding(.vertical, 14)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background {
                shape.fill(isHolding ? Brand.actionPressed : Brand.action)
                    .overlay(alignment: .bottom) {
                        GeometryReader { proxy in
                            // L'eau qui monte pendant l'appui : un voile, pas
                            // un liseré, d'où la valeur écrite en clair.
                            Rectangle()
                                .fill(Color.white.opacity(0.14))
                                .overlay(alignment: .top) {
                                    Rectangle().fill(Brand.waterLight.opacity(0.9)).frame(height: 2)
                                }
                                .frame(height: isHolding ? proxy.size.height * fill : 0)
                                .frame(maxHeight: .infinity, alignment: .bottom)
                        }
                    }
            }
            .overlay(shape.strokeBorder(Brand.keyRim, lineWidth: 1))
            .clipShape(shape)
            // L'appui enfonce la touche comme PressableStyle (0,97, courbe
            // du site en 0,2 s). L'animation ne porte que sur l'échelle : le
            // fond, le voile et le libellé changent comme avant, et le geste
            // ne change pas.
            .animation(reduceMotion ? nil : Brand.uiCurve(0.2)) {
                $0.scaleEffect(isHolding ? 0.97 : 1)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in if !isHolding { start() } }
                    .onEnded { _ in stop() }
            )
            .sensoryFeedback(.increase, trigger: steps)
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: label))
            .accessibilityAddTraits(.isButton)
            // VoiceOver : un « appui » équivaut à maintenir une seconde, comme sur Mac.
            .accessibilityAction {
                guard !isHolding else { return }
                start()
                let session = sessionID
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    if session == sessionID { stop() }
                }
            }
            .onChange(of: isHolding) { onHoldChange(isHolding) }
            .onDisappear { stop() }
            // En arrière-plan, le geste peut ne jamais se terminer : on referme la prise.
            .onChange(of: scenePhase) { _, phase in
                if phase != .active { stop() }
            }
    }

    private func start() {
        // Jamais deux prises ni deux minuteurs en même temps.
        guard !isHolding else { return }
        timer?.invalidate()
        sessionID += 1
        isHolding = true
        lastTotal = 0
        manager.beginHoldSession(drink: drink)
        timer = Timer.scheduledTimer(withTimeInterval: HoldToAdd.tickInterval, repeats: true) { _ in
            guard isHolding else { return }
            manager.addHeldWater(HoldToAdd.gulpMl)
            let total = manager.holdTotalMl
            steps += HoldToAdd.stepsCrossed(from: lastTotal, to: total)
            lastTotal = total
        }
    }

    private func stop() {
        guard isHolding else { return }
        isHolding = false
        timer?.invalidate()
        timer = nil
        if let event = manager.endHoldSession() { onAdded(event) }
    }
}
```

- [ ] **Step 5: `PresetKey` prévient de la prise ajoutée**

Dans `src/HydroBar/HydroBariOS/PresetKey.swift` :

Remplacer :

```swift
    let reservesBadgeRow: Bool
    let onAdd: (CGPoint) -> Void
```

par :

```swift
    let reservesBadgeRow: Bool
    /// La prise ajoutée (toucher ou menu) : l'écran propose « Annuler ».
    let onAdded: (IntakeEvent) -> Void
    let onAdd: (CGPoint) -> Void
```

Remplacer :

```swift
    init(manager: HydrationManager, preset: QuickPreset, reservesBadgeRow: Bool = false,
         onAdd: @escaping (CGPoint) -> Void) {
        self.manager = manager
        self.preset = preset
        self.reservesBadgeRow = reservesBadgeRow
        self.onAdd = onAdd
    }
```

par :

```swift
    init(manager: HydrationManager, preset: QuickPreset, reservesBadgeRow: Bool = false,
         onAdded: @escaping (IntakeEvent) -> Void = { _ in },
         onAdd: @escaping (CGPoint) -> Void) {
        self.manager = manager
        self.preset = preset
        self.reservesBadgeRow = reservesBadgeRow
        self.onAdded = onAdded
        self.onAdd = onAdd
    }
```

Remplacer :

```swift
        manager.addDrink(amount: preset.ml, drink: drink)
        flash = true
```

par :

```swift
        if let event = manager.addDrink(amount: preset.ml, drink: drink) { onAdded(event) }
        flash = true
```

- [ ] **Step 6: La plaque sur Aujourd'hui**

Dans `src/HydroBar/HydroBariOS/TodayView.swift` :

Remplacer :

```swift
    /// La proposition d'objectif adaptatif (spec Santé § 4.2).
    @ObservedObject private var bonusCenter: GoalBonusCenter
```

par :

```swift
    /// La proposition d'objectif adaptatif (spec Santé § 4.2).
    @ObservedObject private var bonusCenter: GoalBonusCenter
    /// La plaque « Annuler » après un ajout fait ici (spec Personnalisation § 7).
    @StateObject private var addUndo = TodayAddUndo()
```

Remplacer :

```swift
        _bonusCenter = ObservedObject(wrappedValue: GoalBonusCenter.shared)
    }
```

par :

```swift
        _bonusCenter = ObservedObject(wrappedValue: GoalBonusCenter.shared)
        #if DEBUG
        // Captures de recette : `-HBToday undo` montre la plaque « Annuler »
        // sur la dernière prise du jour.
        if UserDefaults.standard.string(forKey: "HBToday") == "undo" {
            _addUndo = StateObject(wrappedValue: TodayAddUndo(event: manager.todayEvents.first))
        }
        #endif
    }
```

Remplacer :

```swift
        .onChange(of: isHidden) { playPendingBurst(after: 0.35) }
```

par :

```swift
        .onChange(of: isHidden) {
            playPendingBurst(after: 0.35)
            // Une feuille ou une autre page couvre l'écran : la plaque s'en va.
            if isHidden { addUndo.withdraw() }
        }
```

Remplacer :

```swift
                        ring
                        caption
                        GoalBonusMention(manager: manager)
```

par :

```swift
                        ring
                        caption
                        // Juste sous la légende : « +20 cl · Annuler » après un ajout fait ici.
                        AddUndoPlate(undo: addUndo, manager: manager)
                        GoalBonusMention(manager: manager)
```

Remplacer :

```swift
                    PresetKey(manager: manager, preset: preset, reservesBadgeRow: hasTypedKey) { origin in
                        launchDrop(from: origin)
                    }
```

par :

```swift
                    PresetKey(manager: manager, preset: preset, reservesBadgeRow: hasTypedKey,
                              onAdded: { addUndo.offer($0, manager: manager) }) { origin in
                        launchDrop(from: origin)
                    }
```

Remplacer :

```swift
            HoldToAddButton(manager: manager) { isHolding = $0 }
```

par :

```swift
            HoldToAddButton(manager: manager,
                            onHoldChange: { isHolding = $0 },
                            onAdded: { addUndo.offer($0, manager: manager) })
```

- [ ] **Step 7: Chaînes**

Clés réutilisées : `"Undo"` (commentaire `Undo menu item`), `"%1$@ · %2$@"` (`A key: the amount, then the drink name`), `"Hold to Add"` (`Button to add water continuously while pressed`).

`build/strings-t4.json` :

```json
[
  {"key": "Added: %@", "comment": "VoiceOver announcement after adding a drink on Today; %@ is the amount (and drink)",
   "de": "Hinzugefügt: %@", "es": "Añadido: %@", "fr": "Ajouté : %@", "it": "Aggiunto: %@",
   "ja": "追加しました：%@", "nl": "Toegevoegd: %@", "pt": "Adicionado: %@", "zh-Hans": "已添加：%@"},
  {"key": "Hold to Add · %@", "comment": "Hold to Add button when it logs another drink than water; %@ is the drink name",
   "de": "Gedrückt halten zum Hinzufügen · %@", "es": "Mantener para agregar · %@", "fr": "Maintenir pour ajouter · %@",
   "it": "Tieni premuto per aggiungere · %@", "ja": "長押しして追加 · %@", "nl": "Ingedrukt houden om toe te voegen · %@",
   "pt": "Manter pressionado para adicionar · %@", "zh-Hans": "按住添加 · %@"}
]
```

Run: ADD_STRINGS avec `build/strings-t4.json`, STRINGS_FIX, puis STRINGS (aucune sortie).

- [ ] **Step 8: Compiler et capturer**

Run: BUILD iOS — `BUILD SUCCEEDED`. Puis SIM et :

```bash
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo -HBToday undo && sleep 5
xcrun simctl io $DEV screenshot build/t4-undo.png
xcrun simctl terminate $DEV com.adxcool.HydroBar
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo -holdDrinkID coffee && sleep 5
xcrun simctl io $DEV screenshot build/t4-hold-coffee.png
```

Lire les deux images : la capsule « +… · Annuler » sous la légende, sans chevauchement ; le bouton du bas « Maintenir pour ajouter · Café » sur une ou deux lignes, lisible.

- [ ] **Step 9: Vérifier que tout passe**

Run: TEST puis COUNT — `TEST SUCCEEDED`, **640** tests (639 + 1).
Run: BUILD App Store Mac, GARDES, LINT, LINT_NEW — aucune erreur, aucun avertissement.

- [ ] **Step 10: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-perso" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/UndoPlateTiming.swift src/HydroBar/HydroBarTests/UndoPlateTimingTests.swift \
  src/HydroBar/HydroBariOS/AddUndoPlate.swift src/HydroBar/HydroBariOS/HoldToAddButton.swift \
  src/HydroBar/HydroBariOS/PresetKey.swift src/HydroBar/HydroBariOS/DrinkSheetParts.swift \
  src/HydroBar/HydroBariOS/TodayView.swift src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "$(cat <<'EOF'
Aujourd'hui : « Annuler » après un ajout, boisson du maintien

Après une touche, un choix dans son menu ou « Maintenir pour ajouter »,
« +20 cl · Annuler » reste 5 s sous l'anneau (10 s avec VoiceOver, qui
l'annonce) ; Annuler supprime la prise par le chemin normal. Le maintien
ajoute la boisson réglée et la nomme quand ce n'est pas de l'eau.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Task 5 : iPhone — « Réinitialiser ma journée » dans le Journal du jour

**Files:**
- Modify: `src/HydroBar/HydroBariOS/DrinkSheetParts.swift` (`DrinkDeletionUndo`)
- Modify: `src/HydroBar/HydroBariOS/TodayLogSheet.swift` (réécrit)
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (3 clés, dont un pluriel)

**Interfaces:**
- Consumes: `HydrationManager.resetDay()` (pierres tombales par `HydrationStore.resetToday()`, Santé par la réconciliation), `undo()`, `currentMl`, `todayEvents`, `isLogReadOnly` ; `UndoPlateTiming` (Task 4).
- Produces: `DrinkDeletionUndo.Kind { case drink, day }`, `DrinkDeletionUndo.kind`, `DrinkDeletionUndo.resetDay(_ manager: HydrationManager)` ; argument Debug `-HBLog reset`. Chaînes : `"Reset your day?"`, `"The %lld drinks logged today will be removed. You can undo right after."` (pluriel), `"Day reset"`.

- [ ] **Step 1: La plaque sait rendre une journée**

Dans `src/HydroBar/HydroBariOS/DrinkSheetParts.swift`, remplacer le début de la classe, de `@MainActor` jusqu'à la fin de `message(_:)` inclus :

```swift
@MainActor
final class DrinkDeletionUndo: ObservableObject {
    @Published private(set) var isShown: Bool
    @Published private(set) var removedAmountMl: Double?
    private var token = 0

    /// `isShown` : plaque visible d'emblée (capture de recette `-HBLog undo`).
    init(isShown: Bool = false) {
        self.isShown = isShown
    }

    /// Supprime la prise et propose de l'annuler.
    func remove(_ event: IntakeEvent, from manager: HydrationManager) {
        removedAmountMl = event.amountMl
        manager.removeEvent(id: event.id)
        offer(message: message(manager))
    }

    /// « Drink deleted · 20 cl » : la quantité reprend la mise en forme du journal.
    func message(_ manager: HydrationManager) -> String {
        let base = String(localized: "Drink deleted",
                          comment: "Undo plate message after deleting a drink in today's log")
        guard let ml = removedAmountMl else { return base }
        return base + " · " + manager.displayValue(for: ml)
    }
```

par :

```swift
@MainActor
final class DrinkDeletionUndo: ObservableObject {
    /// Ce que la plaque propose de rendre : une prise, ou toute la journée.
    enum Kind { case drink, day }

    @Published private(set) var isShown: Bool
    @Published private(set) var removedAmountMl: Double?
    @Published private(set) var kind: Kind = .drink
    private var token = 0

    /// `isShown` : plaque visible d'emblée (capture de recette `-HBLog undo`).
    init(isShown: Bool = false) {
        self.isShown = isShown
    }

    /// Supprime la prise et propose de l'annuler.
    func remove(_ event: IntakeEvent, from manager: HydrationManager) {
        kind = .drink
        removedAmountMl = event.amountMl
        manager.removeEvent(id: event.id)
        offer(message: message(manager))
    }

    /// « Réinitialiser ma journée » (spec Personnalisation § 5) : retire les
    /// prises du jour par le chemin du Mac (`resetDay` : pierres tombales
    /// synchronisées, échantillons Santé retirés) et propose de les rendre
    /// toutes. La plaque montre la part comptée retirée.
    func resetDay(_ manager: HydrationManager) {
        guard !manager.todayEvents.isEmpty else { return }
        kind = .day
        removedAmountMl = manager.currentMl
        manager.resetDay()
        offer(message: message(manager))
    }

    /// « Drink deleted · 20 cl » ou « Day reset · 1,2 L » : la quantité
    /// reprend la mise en forme du journal.
    func message(_ manager: HydrationManager) -> String {
        let base = kind == .day
            ? String(localized: "Day reset", comment: "Undo plate message after resetting the day in today's log")
            : String(localized: "Drink deleted", comment: "Undo plate message after deleting a drink in today's log")
        guard let ml = removedAmountMl else { return base }
        return base + " · " + manager.displayValue(for: ml)
    }
```

`undo(_:)` reste `manager.undo()` : juste après la réinitialisation, la dernière action de la pile est `resetToday`, qui rend toutes les prises ; la plaque se retire déjà dès qu'une prise est ajoutée (`DrinkUndoPlate`).

- [ ] **Step 2: Le bouton et sa confirmation**

Remplacer tout `src/HydroBar/HydroBariOS/TodayLogSheet.swift` par :

```swift
//
//  TodayLogSheet.swift
//  HydroBariOS
//
//  Journal complet du jour : balayer pour supprimer, plaque « Annuler »
//  pour restaurer, prise oubliée en bas, puis « Réinitialiser ma journée »
//  (spec Personnalisation § 5) avec sa confirmation. Fond d'écran du site,
//  vitre profonde, lignes fines.
//

import SwiftUI

struct TodayLogSheet: View {
    @ObservedObject var manager: HydrationManager
    @StateObject private var undo = DrinkDeletionUndo()
    @State private var addsPastDrink = false
    /// La confirmation de « Réinitialiser ma journée ».
    @State private var confirmsReset = false

    init(manager: HydrationManager) {
        self.manager = manager
        #if DEBUG
        // Captures de recette : `-HBLog form|undo|reset` ouvre le formulaire,
        // affiche la plaque Annuler ou la confirmation de réinitialisation.
        let debug = UserDefaults.standard.string(forKey: "HBLog")
        _addsPastDrink = State(initialValue: debug == "form")
        _undo = StateObject(wrappedValue: DrinkDeletionUndo(isShown: debug == "undo"))
        _confirmsReset = State(initialValue: debug == "reset")
        #endif
    }

    var body: some View {
        let events = manager.todayEvents
        VStack(spacing: 14) {
            header
            List {
                if events.isEmpty {
                    Text("Nothing logged yet today.", comment: "Empty state of today's log")
                        .font(BrandFonts.text(15, relativeTo: .subheadline))
                        .foregroundStyle(Brand.labelOnDark2)
                        .rowStyle()
                }
                ForEach(events) { event in
                    LogEventRow(manager: manager, event: event)
                        .rowStyle()
                        .swipeActions {
                            Button(role: .destructive) {
                                undo.remove(event, from: manager)
                            } label: {
                                Label(String(localized: "Remove entry",
                                             comment: "VoiceOver label of the delete button in today's log"),
                                      systemImage: "trash")
                            }
                        }
                }
                PastDrinkSection(manager: manager, isAdding: $addsPastDrink)
                    .rowStyle(separator: false)
                // En bas, comme « Reset my day » sur le Mac ; seulement s'il y a
                // quelque chose à retirer.
                if !events.isEmpty && !manager.isLogReadOnly {
                    resetButton
                        .rowStyle(separator: false)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            // Le champ de quantité du formulaire ouvre le pavé décimal, sans
            // touche Entrée : OK au-dessus du clavier pour le refermer.
            .modifier(KeyboardDoneToolbar())
            .glassPane(.deep, cornerRadius: 26)
        }
        .padding(.horizontal, 16)
        .padding(.top, 20)
        .padding(.bottom, 12)
        .drinkUndoPlate(undo, manager: manager, isAddingPastDrink: addsPastDrink)
        .confirmationDialog(Text("Reset your day?", comment: "Confirmation title before removing all of today's drinks"),
                            isPresented: $confirmsReset, titleVisibility: .visible) {
            Button(String(localized: "Reset my day", comment: "Button to reset daily progress"), role: .destructive) {
                undo.resetDay(manager)
            }
            Button(String(localized: "Cancel", comment: "Cancel button"), role: .cancel) {}
        } message: {
            Text("The \(events.count) drinks logged today will be removed. You can undo right after.",
                 comment: "Confirmation message before resetting the day; %lld is the number of drinks")
        }
        .presentationBackground { WallpaperView() }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack {
            Text("Today", comment: "Title for today's view")
                .font(BrandFonts.display(22, relativeTo: .title2))
                .foregroundStyle(Brand.labelOnDark)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            SheetDoneButton()
        }
        .padding(.horizontal, 4)
    }

    /// Discret, sous la prise oubliée : le geste est rare et se confirme.
    private var resetButton: some View {
        Button { confirmsReset = true } label: {
            Label(String(localized: "Reset my day", comment: "Button to reset daily progress"),
                  systemImage: "arrow.counterclockwise")
                .font(BrandFonts.text(15, weight: .medium, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark2)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
    }
}
```

- [ ] **Step 3: Chaînes**

Clés réutilisées : `"Reset my day"` (commentaire du code : `Button to reset daily progress`), `"Cancel"` (`Cancel button`), `"Drink deleted"`.

`build/strings-t5.json` :

```json
[
  {"key": "Reset your day?", "comment": "Confirmation title before removing all of today's drinks",
   "de": "Deinen Tag zurücksetzen?", "es": "¿Reiniciar tu día?", "fr": "Réinitialiser votre journée ?",
   "it": "Reimpostare la tua giornata?", "ja": "今日をリセットしますか？", "nl": "Je dag resetten?",
   "pt": "Reiniciar seu dia?", "zh-Hans": "要重置今天吗？"},
  {"key": "Day reset", "comment": "Undo plate message after resetting the day in today's log",
   "de": "Tag zurückgesetzt", "es": "Día reiniciado", "fr": "Journée réinitialisée", "it": "Giornata reimpostata",
   "ja": "今日をリセットしました", "nl": "Dag gereset", "pt": "Dia reiniciado", "zh-Hans": "已重置今天"},
  {"key": "The %lld drinks logged today will be removed. You can undo right after.",
   "comment": "Confirmation message before resetting the day; %lld is the number of drinks",
   "plurals": {
     "en": {"one": "The drink logged today will be removed. You can undo right after.",
            "other": "The %lld drinks logged today will be removed. You can undo right after."},
     "de": {"one": "Das heute erfasste Getränk wird entfernt. Du kannst es gleich danach rückgängig machen.",
            "other": "Die %lld heute erfassten Getränke werden entfernt. Du kannst es gleich danach rückgängig machen."},
     "es": {"one": "Se quitará la bebida registrada hoy. Podrás deshacerlo justo después.",
            "other": "Se quitarán las %lld bebidas registradas hoy. Podrás deshacerlo justo después."},
     "fr": {"one": "La boisson notée aujourd'hui sera retirée. Vous pourrez annuler juste après.",
            "other": "Les %lld boissons notées aujourd'hui seront retirées. Vous pourrez annuler juste après."},
     "it": {"one": "La bevanda registrata oggi verrà rimossa. Potrai annullare subito dopo.",
            "other": "Le %lld bevande registrate oggi verranno rimosse. Potrai annullare subito dopo."},
     "ja": {"other": "今日記録した%lld件の飲み物を削除します。直後に取り消せます。"},
     "nl": {"one": "Het drankje van vandaag wordt verwijderd. Je kunt dit meteen daarna ongedaan maken.",
            "other": "De %lld drankjes van vandaag worden verwijderd. Je kunt dit meteen daarna ongedaan maken."},
     "pt": {"one": "A bebida registrada hoje será removida. Você pode desfazer logo depois.",
            "other": "As %lld bebidas registradas hoje serão removidas. Você pode desfazer logo depois."},
     "zh-Hans": {"other": "将移除今天记录的 %lld 杯饮品。之后可立即撤销。"}
   }}
]
```

Run: ADD_STRINGS avec `build/strings-t5.json`, STRINGS_FIX, puis STRINGS (aucune sortie).

- [ ] **Step 4: Compiler et capturer**

Run: BUILD iOS — `BUILD SUCCEEDED`. Puis SIM et :

```bash
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo -HBScreen log && sleep 5
xcrun simctl io $DEV screenshot build/t5-log.png
xcrun simctl terminate $DEV com.adxcool.HydroBar
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo -HBScreen log -HBLog reset && sleep 6
xcrun simctl io $DEV screenshot build/t5-confirm.png
```

Lire les images : « Réinitialiser ma journée » sous « Ajouter une boisson oubliée… » (faire défiler la liste n'est pas nécessaire si `-HBDrinks demo` laisse peu de prises aujourd'hui ; sinon le bouton est en bas de la liste) ; la confirmation porte le titre, le message au bon pluriel, le bouton destructif et « Annuler ».

- [ ] **Step 5: Vérifier que tout passe**

Run: TEST puis COUNT — `TEST SUCCEEDED`, **640** tests.
Run: GARDES, LINT, LINT_NEW — aucune erreur, aucun avertissement.

- [ ] **Step 6: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-perso" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBariOS/DrinkSheetParts.swift src/HydroBar/HydroBariOS/TodayLogSheet.swift \
  src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "$(cat <<'EOF'
Journal : « Réinitialiser ma journée » sur iPhone, avec Annuler

En bas du journal du jour, comme sur le Mac : une confirmation avec un
Annuler explicite, puis la plaque « Journée réinitialisée » qui rend
toutes les prises. Même chemin que le Mac : pierres tombales pour la
synchro, échantillons retirés de Santé.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Task 6 : iPhone — vitre en blocs et mode Modifier (blocs, boisson du maintien)

**Files:**
- Create: `src/HydroBar/HydroBariOS/TodayLogPreview.swift` (sorti de `TodayView.swift`)
- Create: `src/HydroBar/HydroBariOS/TodayEditPanel.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift` (réécrit)
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (9 clés)

**Interfaces:**
- Consumes: Task 2 (`TodayBlock`, `TodayLayout`), Task 3 (`holdDrink(raw:)`), Task 4 (`TodayAddUndo`, `AddUndoPlate`, `PresetKey(…onAdded:…)`, `HoldToAddButton(manager:onHoldChange:onAdded:)`) ; existants : `ChallengeCard`, `GoalBonusPlate`, `GoalBonusCenter`, `GoalBonusMention`, `DayKindChip`, `BottleView`, `PresetSuggestionBanner`, `LiveWaterRing`, `GlassIconButton`, `PressableStyle`.
- Produces:
  - `struct TodayLogPreview: View { init(manager: HydrationManager, showsRows: Bool = true, onShowAll: @escaping () -> Void) }`, `struct LogEventRow` (inchangé, déplacé)
  - `struct TodayEditPanel: View { init(manager: HydrationManager) }`, `struct EditDoneButton: View { init(action: @escaping () -> Void) }`
  - Dans `TodayView` : `@State private var isEditing`, `private var keyRow: some View` (remplacé par la Task 7), `private var currentLayout: TodayLayout`.
  - Argument Debug `-HBToday edit`. Chaînes : `"Edit Today"`, `"Blocks on Today"`, `"Challenge Pill"`, `"Goal Bonus Plates"`, `"Log Preview"`, `"Move Up: %@"`, `"Move Down: %@"`, `"Restore Default Layout"`, `"The log row always stays, to open the full log."`.

- [ ] **Step 1: L'aperçu du journal dans son fichier**

Créer `src/HydroBar/HydroBariOS/TodayLogPreview.swift` :

```swift
//
//  TodayLogPreview.swift
//  HydroBariOS
//
//  Une prise du journal (partagée par l'aperçu et la feuille du journal) et
//  l'aperçu du journal sur Aujourd'hui. Masqué dans le mode Modifier (spec
//  Personnalisation § 4.1), l'aperçu perd ses trois lignes mais garde
//  « Journal du jour (n) », seul accès au journal complet.
//

import SwiftUI

/// Une prise du journal : heure (ou « Plus tôt » pour un total repris de la
/// v1) en chiffres tabulaires, quantité.
struct LogEventRow: View {
    @ObservedObject var manager: HydrationManager
    let event: IntakeEvent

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
            // Icône de la boisson, puis « +25 cl · compte 20 cl » hors eau.
            DrinkIcon(drink: drink, textStyle: .subheadline, label: manager.drinkName(drink))
            Text(verbatim: manager.logAmountText(for: event))
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
        }
        .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
        .monospacedDigit()
    }
}

/// Les trois dernières prises du jour en lignes fines (filets blancs à
/// 12 %), puis l'accès au journal complet.
struct TodayLogPreview: View {
    @ObservedObject var manager: HydrationManager
    /// Faux quand le bloc est masqué : seule reste la ligne du journal.
    var showsRows = true
    let onShowAll: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .subheadline) private var chevronSize = 13.0

    /// Une nouvelle prise glisse depuis le haut ; celle qui sort du top 3
    /// s'en va par le bas, poussée.
    private static let rowTransition = AnyTransition.asymmetric(
        insertion: .move(edge: .top).combined(with: .opacity),
        removal: .move(edge: .bottom).combined(with: .opacity))

    var body: some View {
        let events = manager.todayEvents
        let shown = showsRows ? Array(events.prefix(3)) : []
        VStack(spacing: 0) {
            if events.isEmpty && showsRows {
                Text("Nothing logged yet today.", comment: "Empty state of today's log")
                    .font(BrandFonts.text(15, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 12)
                hairline
            }
            ForEach(shown) { event in
                LogEventRow(manager: manager, event: event)
                    .padding(.vertical, 12)
                    .transition(Self.rowTransition)
                hairline
            }
            Button(action: onShowAll) {
                HStack {
                    Text(String(format: String(localized: "Today's log (%lld)",
                                               comment: "Disclosure title for today's intake list; %lld is the number of entries"),
                                events.count))
                        .monospacedDigit()
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: chevronSize, weight: .semibold))
                        .foregroundStyle(Brand.labelOnDark2)
                        .accessibilityHidden(true)
                }
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
        }
        // Seules les trois lignes affichées comptent : la clé reste de trois
        // identifiants, quelle que soit la longueur du journal.
        .animation(reduceMotion ? nil : Brand.uiCurve(0.45), value: shown.map(\.id))
    }

    private var hairline: some View {
        Rectangle().fill(Brand.hairline).frame(height: 1)
    }
}
```

- [ ] **Step 2: Le panneau du mode Modifier**

Créer `src/HydroBar/HydroBariOS/TodayEditPanel.swift` :

```swift
//
//  TodayEditPanel.swift
//  HydroBariOS
//
//  Le mode Modifier de l'écran Aujourd'hui (spec Personnalisation § 4.2) :
//  à la place des blocs, la liste des blocs (montrer, masquer, monter,
//  descendre), la boisson de « Maintenir pour ajouter » et « Rétablir la
//  disposition par défaut ». Réglages locaux à l'iPhone, jamais
//  synchronisés. On réordonne par flèches, accessibles à VoiceOver sans
//  geste particulier.
//

import SwiftUI

struct TodayEditPanel: View {
    @ObservedObject var manager: HydrationManager
    @AppStorage(TodayLayout.key) private var layoutRaw = ""
    @AppStorage(TodayLayout.holdDrinkKey) private var holdDrinkRaw = ""

    var body: some View {
        let layout = TodayLayout.decode(layoutRaw)
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 0) {
                heading(Text("Blocks on Today", comment: "Edit mode of Today: title of the list of blocks"))
                ForEach(layout.order, id: \.self) { block in
                    row(block, layout: layout)
                    hairline
                }
                row(.holdButton, layout: layout)
            }
            Text("The log row always stays, to open the full log.",
                 comment: "Edit mode of Today: what hiding the log preview keeps")
                .font(BrandFonts.text(13, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
            holdDrinkPicker
            Button { layoutRaw = "" } label: {
                Text("Restore Default Layout",
                     comment: "Edit mode of Today: put the blocks back in their default order, all shown")
                    .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Capsule().fill(Brand.glassControl))
                    .overlay(Capsule().strokeBorder(Brand.glassControlRim, lineWidth: 1))
                    .contentShape(Capsule())
            }
            .buttonStyle(PressableStyle())
            .disabled(layout.isStandard)
            .opacity(layout.isStandard ? 0.45 : 1)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Brand.inset))
    }

    // MARK: - Blocs

    private func row(_ block: TodayBlock, layout: TodayLayout) -> some View {
        HStack(spacing: 8) {
            Image(systemName: Self.symbol(block))
                .frame(width: 24)
                .foregroundStyle(Brand.labelOnDark2)
                .accessibilityHidden(true)
            Toggle(isOn: Binding(get: { layout.isVisible(block) },
                                 set: { save(layout.setting(block, visible: $0)) })) {
                Text(verbatim: Self.name(block))
            }
            .tint(Brand.action)
            if block.isMovable {
                moveButton(block, by: -1, layout: layout)
                moveButton(block, by: 1, layout: layout)
            }
        }
        .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
        .foregroundStyle(Brand.labelOnDark)
        .frame(minHeight: 48)
    }

    private func moveButton(_ block: TodayBlock, by offset: Int, layout: TodayLayout) -> some View {
        let enabled = layout.canMove(block, by: offset)
        let title = offset < 0
            ? String(localized: "Move Up: %@", comment: "Edit mode of Today: VoiceOver label; %@ is a block name")
            : String(localized: "Move Down: %@", comment: "Edit mode of Today: VoiceOver label; %@ is a block name")
        return Button { save(layout.moving(block, by: offset)) } label: {
            Image(systemName: offset < 0 ? "chevron.up" : "chevron.down")
                .font(.system(size: 14, weight: .semibold))
                .frame(width: 36, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.3)
        .accessibilityLabel(String(format: title, Self.name(block)))
    }

    private func save(_ layout: TodayLayout) {
        layoutRaw = layout.encoded()
    }

    static func name(_ block: TodayBlock) -> String {
        switch block {
        case .challenge: String(localized: "Challenge Pill", comment: "Edit mode of Today: block name")
        case .bonus: String(localized: "Goal Bonus Plates", comment: "Edit mode of Today: block name")
        case .log: String(localized: "Log Preview", comment: "Edit mode of Today: block name")
        case .holdButton: String(localized: "Hold to Add", comment: "Button to add water continuously while pressed")
        }
    }

    static func symbol(_ block: TodayBlock) -> String {
        switch block {
        case .challenge: "flag.fill"
        case .bonus: "plus.circle.fill"
        case .log: "list.bullet"
        case .holdButton: "hand.tap.fill"
        }
    }

    // MARK: - Boisson du maintien

    /// Les boissons visibles (eau comprise), plus la boisson actuelle si elle est masquée.
    private var holdDrinkPicker: some View {
        let current = manager.holdDrink(raw: holdDrinkRaw)
        let visible = manager.visibleDrinks
        let choices = visible.contains { $0.id == current.id } ? visible : visible + [current]
        return VStack(alignment: .leading, spacing: 0) {
            heading(Text("Hold to Add", comment: "Button to add water continuously while pressed"))
            LabeledContent {
                Picker(selection: Binding(get: { current.id },
                                          set: { holdDrinkRaw = $0 == DrinkCatalog.waterID ? "" : $0 })) {
                    ForEach(choices) { drink in
                        Label(manager.drinkName(drink), systemImage: drink.symbol).tag(drink.id)
                    }
                } label: {
                    Text("Drink", comment: "Label: the drink type of a preset")
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .tint(Brand.waterLight)
            } label: {
                Text("Drink", comment: "Label: the drink type of a preset")
            }
            .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
            .foregroundStyle(Brand.labelOnDark)
            .frame(minHeight: 44)
        }
    }

    // MARK: - Habillage

    private func heading(_ text: Text) -> some View {
        text
            .font(BrandFonts.text(13, weight: .semibold, relativeTo: .footnote))
            .foregroundStyle(Brand.labelOnDark2)
            .textCase(.uppercase)
            .accessibilityAddTraits(.isHeader)
            .padding(.bottom, 4)
    }

    private var hairline: some View {
        Rectangle().fill(Brand.hairline).frame(height: 1)
    }
}

/// « Terminé » en capsule de verre : ferme le mode Modifier (même habillage
/// que `SheetDoneButton`, sans `dismiss`).
struct EditDoneButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("Done", comment: "Onboarding navigation")
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 18)
                .frame(minHeight: 44)
                .background(Capsule().fill(Brand.glassControl))
                .overlay(Capsule().strokeBorder(Brand.glassControlRim, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
    }
}
```

- [ ] **Step 3: La vitre en blocs**

Remplacer tout `src/HydroBar/HydroBariOS/TodayView.swift` par (le contenu inclut les changements de la Task 4 ; `LogEventRow` et `TodayLogPreview` vivent désormais dans `TodayLogPreview.swift`) :

```swift
//
//  TodayView.swift
//  HydroBariOS
//
//  L'écran Aujourd'hui dans le monde du site (spec § 4.1, direction A) : le
//  fond d'écran derrière tout, deux boutons ronds en verre et le titre en
//  haut, puis une seule vitre sombre jusqu'en bas. Dans la vitre, l'anneau
//  d'eau et sa légende, puis les blocs dans l'ordre de `TodayLayout`
//  (pastille du défi, plaque de bonus, journal), réglés dans le mode
//  Modifier (spec Personnalisation § 4) ; en bas, à portée du pouce, les
//  touches et « Maintenir pour ajouter ». Réglages et journal complet
//  s'ouvrent en feuilles ; Statistiques fait glisser le pager vers le
//  tableau de bord.
//
//  Le mode Modifier s'ouvre par « Modifier Aujourd'hui » en bas de la vitre,
//  jamais par un appui long (réservé au menu des boissons d'une touche), et
//  se ferme par « Terminé » ou en quittant l'écran.
//

import SwiftUI

struct TodayView: View {
    /// Feuille à ouvrir au premier affichage : sert à l'argument de lancement
    /// Debug `-HBScreen` (captures de recette), `.none` sinon.
    enum InitialSheet { case none, log, settings }

    @ObservedObject var manager: HydrationManager
    let initialSheet: InitialSheet
    /// Vrai quand l'accueil (fullScreenCover de RootView) couvre l'écran :
    /// gyroscope coupé et fête retenue, comme sous une feuille.
    let isCovered: Bool
    /// Bouton Statistiques : fait glisser le pager vers le tableau de bord.
    let onShowDashboard: () -> Void
    @State private var showsSettings = false
    @State private var showsLog = false
    @State private var didOpenInitialSheet = false
    /// Vrai pendant « Maintenir pour ajouter » : des bulles montent dans l'eau.
    @State private var isHolding = false
    @State private var drops: [DropEffect.Drop] = []
    /// Centre de l'anneau dans l'espace "today", là où tombent les gouttes.
    /// Gardé dans une boîte non observée : il change à chaque image de
    /// défilement, et ne se lit qu'au départ d'une goutte ou d'une gerbe.
    @State private var ringCenter = PointBox()
    /// La fête affichée : elle rattrape `celebrator.burstID` quand plus rien
    /// ne couvre l'écran, pour ne pas jouer cachée derrière une feuille.
    @State private var shownBurstID = 0
    @StateObject private var celebrator = GoalCelebrator()
    /// La proposition d'objectif adaptatif (spec Santé § 4.2).
    @ObservedObject private var bonusCenter: GoalBonusCenter
    /// La plaque « Annuler » après un ajout fait ici (spec Personnalisation § 7).
    @StateObject private var addUndo = TodayAddUndo()
    /// Ordre et visibilité des blocs : réglage local à l'iPhone.
    @AppStorage(TodayLayout.key) private var layoutRaw = ""
    /// Le mode Modifier (spec Personnalisation § 4).
    @State private var isEditing = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(manager: HydrationManager, initialSheet: InitialSheet = .none, isCovered: Bool = false,
         onShowDashboard: @escaping () -> Void = {}) {
        self.manager = manager
        self.initialSheet = initialSheet
        self.isCovered = isCovered
        self.onShowDashboard = onShowDashboard
        _bonusCenter = ObservedObject(wrappedValue: GoalBonusCenter.shared)
        #if DEBUG
        // Captures de recette : `-HBToday undo` montre la plaque « Annuler »
        // sur la dernière prise du jour ; `-HBToday edit` ouvre le mode Modifier.
        let debug = UserDefaults.standard.string(forKey: "HBToday")
        if debug == "undo" {
            _addUndo = StateObject(wrappedValue: TodayAddUndo(event: manager.todayEvents.first))
        }
        _isEditing = State(initialValue: debug == "edit")
        #endif
    }

    private var isGoalReached: Bool {
        manager.targetMl > 0 && manager.currentMl >= manager.targetMl
    }

    /// Une feuille, l'accueil ou la page du tableau de bord cache l'écran Aujourd'hui.
    private var isHidden: Bool {
        isCovered || showsSettings || showsLog
    }

    /// La disposition enregistrée, lue de façon tolérante (défaut si illisible).
    private var currentLayout: TodayLayout {
        TodayLayout.decode(layoutRaw)
    }

    var body: some View {
        VStack(spacing: 14) {
            header
            pane
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 4)
        .overlay { DropEffect(drops: drops) }
        .overlay {
            // La gerbe part du centre de l'anneau.
            CelebrationBurst(trigger: shownBurstID)
                .frame(width: 900, height: 900)
                .position(ringCenter.value)
        }
        .sensoryFeedback(.success, trigger: shownBurstID)
        .onChange(of: manager.currentMl) { old, new in
            celebrator.totalChanged(from: old, to: new, goalMl: manager.targetMl, now: .now)
        }
        .onChange(of: celebrator.burstID) { playPendingBurst(after: 0) }
        // Après une feuille, on attend la fin de sa descente.
        .onChange(of: isHidden) {
            playPendingBurst(after: 0.35)
            // Une feuille ou une autre page couvre l'écran : la plaque s'en va.
            if isHidden { addUndo.withdraw() }
        }
        // Quitter l'écran (tableau de bord, accueil) ferme le mode Modifier.
        .onChange(of: isCovered) { if isCovered { isEditing = false } }
        .coordinateSpace(.named("today"))
        .sheet(isPresented: $showsSettings) { SettingsSheet(manager: manager) }
        .sheet(isPresented: $showsLog) { TodayLogSheet(manager: manager) }
        .task { openInitialSheet() }
    }

    // MARK: - En haut

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            if isEditing {
                // Garde le titre au centre : la place du bouton Statistiques.
                Color.clear.frame(width: 44, height: 44).accessibilityHidden(true)
            } else {
                GlassIconButton(systemImage: "chart.bar.fill",
                                label: String(localized: "Statistics", comment: "Title for statistics view")) {
                    onShowDashboard()
                }
            }
            Spacer(minLength: 0)
            VStack(spacing: 1) {
                Group {
                    if isEditing {
                        Text("Edit Today", comment: "Title of Today in edit mode, and the button that opens it")
                    } else {
                        Text("Today", comment: "Title for today's view")
                    }
                }
                .font(BrandFonts.display(22, relativeTo: .title2))
                .foregroundStyle(Brand.labelOnDark)
                .accessibilityAddTraits(.isHeader)
                Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(BrandFonts.text(14, weight: .medium, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark2)
                    .lineLimit(2)
            }
            .multilineTextAlignment(.center)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            // Plafonné : aux plus grandes tailles, l'en-tête mangerait la
            // hauteur de l'anneau et du journal (qui, eux, défilent).
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            Spacer(minLength: 0)
            if isEditing {
                EditDoneButton { setEditing(false) }
            } else {
                GlassIconButton(systemImage: "gearshape.fill",
                                label: String(localized: "Settings", comment: "Title for settings view")) {
                    showsSettings = true
                }
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }

    // MARK: - La vitre

    private var pane: some View {
        VStack(spacing: 0) {
            ScrollViewReader { reader in
                ScrollView {
                    VStack(spacing: 18) {
                        ring
                        caption
                        // Juste sous la légende : « +20 cl · Annuler » après un ajout fait ici.
                        AddUndoPlate(undo: addUndo, manager: manager)
                        GoalBonusMention(manager: manager)
                        if isEditing {
                            TodayEditPanel(manager: manager)
                        } else {
                            let layout = currentLayout
                            ForEach(layout.order, id: \.self) { block in
                                blockView(block, layout: layout)
                            }
                            // Les bannières ponctuelles restent hors de l'édition, en fin de vitre.
                            PresetSuggestionBanner(manager: manager)
                            editButton
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 22)
                    .padding(.bottom, 12)
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize)
                #if DEBUG
                .task { await debugScroll(reader) }
                #endif
            }

            controls
        }
        .frame(maxHeight: .infinity)
        .glassPane(isGoalReached ? .goal : .dark)
        .animation(reduceMotion ? nil : Brand.uiCurve(0.6), value: isGoalReached)
        .environment(\.colorScheme, .dark)
        .task { bonusCenter.update() }
        // « Retirer » (ici ou sur le Mac) ferme les propositions du jour.
        .onChange(of: manager.todayGoalBonusMl) { _, _ in bonusCenter.update() }
    }

    /// Un bloc de la vitre. L'état du jour (type de journée, gourde) suit
    /// toujours le journal, qui garde sa ligne même masqué.
    @ViewBuilder
    private func blockView(_ block: TodayBlock, layout: TodayLayout) -> some View {
        switch block {
        case .challenge:
            if layout.isVisible(.challenge) {
                ChallengeCard(manager: manager)
                    .equatable()
            }
        case .bonus:
            if layout.isVisible(.bonus), let proposal = bonusCenter.proposal {
                GoalBonusPlate(item: proposal, format: manager.displayValue(for:),
                               onAdd: { bonusCenter.accept(proposal) },
                               onDismiss: { bonusCenter.dismiss(proposal) })
            }
        case .log:
            dayState
            TodayLogPreview(manager: manager, showsRows: layout.isVisible(.log)) { showsLog = true }
                .id(Self.logAnchor)
        case .holdButton:
            // Sous les touches, dans `controls`.
            EmptyView()
        }
    }

    /// Type de journée et gourde : hors édition, juste avant le journal.
    @ViewBuilder
    private var dayState: some View {
        if manager.dayPlan.enabled {
            DayKindChip(manager: manager)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(Brand.glassControl))
                .overlay(Capsule().strokeBorder(Brand.keyRim, lineWidth: 1))
        }
        if manager.bottleModeEnabled {
            BottleView(manager: manager)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Brand.inset))
        }
    }

    /// « Modifier Aujourd'hui », en bas de la vitre.
    private var editButton: some View {
        Button { setEditing(true) } label: {
            Label(String(localized: "Edit Today", comment: "Title of Today in edit mode, and the button that opens it"),
                  systemImage: "slider.horizontal.3")
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(Capsule().fill(Brand.glassControl))
                .overlay(Capsule().strokeBorder(Brand.glassControlRim, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
    }

    private var ring: some View {
        LiveWaterRing(manager: manager,
                      isGoalReached: isGoalReached,
                      bubbles: isHolding,
                      isActive: !isHidden)
            .aspectRatio(1, contentMode: .fit)
            // 75 % de la largeur ; un peu moins aux tailles d'accessibilité,
            // pour laisser la légende et le journal remonter.
            .containerRelativeFrame(.horizontal) { width, _ in
                width * (dynamicTypeSize.isAccessibilitySize ? 0.6 : 0.75)
            }
            .onGeometryChange(for: CGPoint.self) { proxy in
                let frame = proxy.frame(in: .named("today"))
                return CGPoint(x: frame.midX, y: frame.midY)
            } action: { ringCenter.value = $0 }
            .overlay {
                GeometryReader { proxy in
                    if isGoalReached {
                        goalBadge.position(Self.badgeCenter(in: proxy.size))
                    }
                }
            }
            .animation(reduceMotion ? nil : Brand.springy, value: isGoalReached)
    }

    /// Le centre de la pastille ✓ : sur la ligne médiane de l'arc, à 45° du
    /// haut vers la droite (vers 1 h 30), d'après la géométrie de
    /// WaterRingView pour un anneau de ce cadre.
    private static func badgeCenter(in size: CGSize) -> CGPoint {
        let radius = WaterRingView.arcRadius(forDiameter: min(size.width, size.height))
        let angle = Double.pi / 4
        return CGPoint(x: size.width / 2 + radius * CGFloat(sin(angle)),
                       y: size.height / 2 - radius * CGFloat(cos(angle)))
    }

    /// La pastille ✓ posée sur l'arc, en haut à droite, à l'objectif atteint.
    private var goalBadge: some View {
        Image(systemName: "checkmark")
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 30, height: 30)
            .background(Circle().fill(Brand.goal))
            .accessibilityHidden(true)
            .transition(.scale.combined(with: .opacity))
    }

    /// Quantité sur objectif et allure, avec les clés et formats de la
    /// légende de ProgressRingView (« %@ / %@ », « On track », « %@ behind »).
    /// Côte à côte, ou l'une sous l'autre si Dynamic Type les élargit.
    private var caption: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                amountCaption
                if manager.expectedProgress != nil {
                    Circle().fill(Brand.labelOnDark2.opacity(0.5)).frame(width: 3, height: 3)
                    paceCaption
                }
            }
            VStack(spacing: 4) {
                amountCaption
                if manager.expectedProgress != nil { paceCaption }
            }
        }
        .font(BrandFonts.text(15, weight: .medium, relativeTo: .subheadline))
        .foregroundStyle(Brand.labelOnDark2)
        .monospacedDigit()
        .multilineTextAlignment(.center)
        .padding(.top, -2)
    }

    private var amountCaption: some View {
        Text("\(manager.displayValue(for: manager.currentMl)) / \(manager.displayValue(for: manager.targetMl))")
            .contentTransition(.numericText(value: manager.currentMl))
            // La quantité défile vraiment ; coupé avec Réduire les animations.
            .animation(reduceMotion ? nil : Brand.uiCurve(0.4), value: manager.currentMl)
    }

    @ViewBuilder
    private var paceCaption: some View {
        if let deficit = manager.paceDeficitMl {
            Text(String(format: String(localized: "%@ behind",
                                       comment: "Pace caption when the user is behind schedule"),
                        manager.displayValue(for: manager.selectedUnit.roundedForPaceDeficit(ml: deficit))))
                .foregroundStyle(Theme.warning)
        } else {
            Text("On track", comment: "Pace caption when the user is on schedule")
        }
    }

    // MARK: - En bas, sous le pouce

    private var controls: some View {
        VStack(spacing: 12) {
            if manager.isLogReadOnly { ReadOnlyNotice() }
            keyRow
            if currentLayout.isVisible(.holdButton) {
                HoldToAddButton(manager: manager,
                                onHoldChange: { isHolding = $0 },
                                onAdded: { addUndo.offer($0, manager: manager) })
                    // En mode Modifier, le bouton se montre sans agir.
                    .allowsHitTesting(!isEditing)
                    .opacity(isEditing ? 0.45 : 1)
                    .accessibilityHidden(isEditing)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 16)
        .overlay(alignment: .top) {
            Rectangle().fill(Brand.hairline).frame(height: 1)
        }
    }

    /// Les touches, sur une rangée. En mode Modifier, elles n'ajoutent rien.
    private var keyRow: some View {
        HStack(spacing: 10) {
            let hasTypedKey = manager.quickPresets.contains { !$0.isWater }
            ForEach(Array(manager.quickPresets.enumerated()), id: \.offset) { _, preset in
                PresetKey(manager: manager, preset: preset, reservesBadgeRow: hasTypedKey,
                          onAdded: { addUndo.offer($0, manager: manager) }) { origin in
                    launchDrop(from: origin)
                }
            }
        }
        // Touches d'eau et touches typées à la même hauteur.
        .fixedSize(horizontal: false, vertical: true)
        .allowsHitTesting(!isEditing)
    }

    // MARK: - Actions

    /// Entre dans le mode Modifier ou en sort ; la plaque « Annuler » s'en va.
    private func setEditing(_ editing: Bool) {
        addUndo.withdraw()
        withAnimation(reduceMotion ? nil : Brand.uiCurve(0.45)) { isEditing = editing }
    }

    /// Une goutte de la touche vers l'anneau, retirée une fois tombée.
    private func launchDrop(from origin: CGPoint) {
        guard ringCenter.value != .zero else { return }
        let drop = DropEffect.Drop(id: UUID(), from: origin, to: ringCenter.value)
        drops.append(drop)
        DispatchQueue.main.asyncAfter(deadline: .now() + DropEffect.lifetime) {
            drops.removeAll { $0.id == drop.id }
        }
    }

    /// Joue une fois la fête en attente, l'écran découvert. Le jour est déjà
    /// marqué par GoalCelebrator : seul l'affichage (et l'haptique) est
    /// différé, et plusieurs fêtes retenues n'en font qu'une.
    private func playPendingBurst(after delay: TimeInterval) {
        guard !isHidden, shownBurstID != celebrator.burstID else { return }
        guard delay > 0 else {
            shownBurstID = celebrator.burstID
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard !isHidden else { return }
            shownBurstID = celebrator.burstID
        }
    }

    /// Identifiant de l'aperçu du journal dans le défilement de la vitre.
    private static let logAnchor = "todayLog"

    #if DEBUG
    /// Debug : `-HBTodayAnchor log` fait défiler la vitre jusqu'à l'aperçu
    /// du journal (captures de recette). La pastille du défi, sous
    /// l'anneau, n'a plus besoin de défilement.
    private func debugScroll(_ reader: ScrollViewProxy) async {
        guard UserDefaults.standard.string(forKey: "HBTodayAnchor") == "log" else { return }
        try? await Task.sleep(for: .seconds(1.5))
        reader.scrollTo(Self.logAnchor, anchor: .bottom)
    }
    #endif

    private func openInitialSheet() {
        guard !didOpenInitialSheet else { return }
        didOpenInitialSheet = true
        switch initialSheet {
        case .none: break
        case .log: showsLog = true
        case .settings: showsSettings = true
        }
    }
}

/// Boîte de référence : la modifier n'invalide pas la vue qui la garde.
private final class PointBox {
    var value: CGPoint = .zero
}
```

- [ ] **Step 4: Chaînes**

Clés réutilisées : `"Hold to Add"`, `"Drink"` (`Label: the drink type of a preset`), `"Done"` (`Onboarding navigation`), `"Today"`, `"Statistics"`, `"Settings"`.

`build/strings-t6.json` :

```json
[
  {"key": "Edit Today", "comment": "Title of Today in edit mode, and the button that opens it",
   "de": "Heute bearbeiten", "es": "Editar Hoy", "fr": "Modifier Aujourd'hui", "it": "Modifica Oggi",
   "ja": "今日を編集", "nl": "Vandaag bewerken", "pt": "Editar Hoje", "zh-Hans": "编辑今天"},
  {"key": "Blocks on Today", "comment": "Edit mode of Today: title of the list of blocks",
   "de": "Blöcke auf Heute", "es": "Bloques de Hoy", "fr": "Blocs affichés", "it": "Blocchi di Oggi",
   "ja": "今日の表示項目", "nl": "Blokken op Vandaag", "pt": "Blocos de Hoje", "zh-Hans": "今天页面的模块"},
  {"key": "Challenge Pill", "comment": "Edit mode of Today: block name",
   "de": "Challenge-Anzeige", "es": "Insignia del reto", "fr": "Pastille du défi", "it": "Badge della sfida",
   "ja": "チャレンジ表示", "nl": "Uitdagingslabel", "pt": "Selo do desafio", "zh-Hans": "挑战标签"},
  {"key": "Goal Bonus Plates", "comment": "Edit mode of Today: block name",
   "de": "Bonus-Vorschläge", "es": "Avisos de bonificación", "fr": "Plaques de bonus", "it": "Avvisi bonus",
   "ja": "ボーナスの提案", "nl": "Bonusvoorstellen", "pt": "Avisos de bônus", "zh-Hans": "目标加量提示"},
  {"key": "Log Preview", "comment": "Edit mode of Today: block name",
   "de": "Protokollvorschau", "es": "Vista previa del registro", "fr": "Aperçu du journal", "it": "Anteprima del registro",
   "ja": "記録のプレビュー", "nl": "Logboekvoorbeeld", "pt": "Prévia do registro", "zh-Hans": "日志预览"},
  {"key": "Move Up: %@", "comment": "Edit mode of Today: VoiceOver label; %@ is a block name",
   "de": "Nach oben: %@", "es": "Subir: %@", "fr": "Monter : %@", "it": "Sposta su: %@",
   "ja": "上へ移動：%@", "nl": "Omhoog: %@", "pt": "Mover para cima: %@", "zh-Hans": "上移：%@"},
  {"key": "Move Down: %@", "comment": "Edit mode of Today: VoiceOver label; %@ is a block name",
   "de": "Nach unten: %@", "es": "Bajar: %@", "fr": "Descendre : %@", "it": "Sposta giù: %@",
   "ja": "下へ移動：%@", "nl": "Omlaag: %@", "pt": "Mover para baixo: %@", "zh-Hans": "下移：%@"},
  {"key": "Restore Default Layout", "comment": "Edit mode of Today: put the blocks back in their default order, all shown",
   "de": "Standardanordnung wiederherstellen", "es": "Restaurar la disposición por defecto",
   "fr": "Rétablir la disposition par défaut", "it": "Ripristina la disposizione predefinita",
   "ja": "標準の配置に戻す", "nl": "Standaardindeling herstellen", "pt": "Restaurar a disposição padrão", "zh-Hans": "恢复默认布局"},
  {"key": "The log row always stays, to open the full log.", "comment": "Edit mode of Today: what hiding the log preview keeps",
   "de": "Die Protokollzeile bleibt immer, um das ganze Protokoll zu öffnen.",
   "es": "La fila del registro siempre se queda, para abrir el registro completo.",
   "fr": "La ligne du journal reste toujours, pour ouvrir le journal complet.",
   "it": "La riga del registro resta sempre, per aprire il registro completo.",
   "ja": "記録の行は常に残り、記録全体を開けます。",
   "nl": "De logboekregel blijft altijd staan, om het hele logboek te openen.",
   "pt": "A linha do registro sempre fica, para abrir o registro completo.",
   "zh-Hans": "日志一行始终保留，用于打开完整日志。"}
]
```

Run: ADD_STRINGS avec `build/strings-t6.json`, STRINGS_FIX, puis STRINGS (aucune sortie).

- [ ] **Step 5: Compiler et capturer**

Run: `wc -l src/HydroBar/HydroBariOS/TodayView.swift src/HydroBar/HydroBariOS/TodayEditPanel.swift` — chacun sous 600 lignes. BUILD iOS — `BUILD SUCCEEDED`. Puis SIM et :

```bash
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo && sleep 5
xcrun simctl io $DEV screenshot build/t6-today.png
xcrun simctl terminate $DEV com.adxcool.HydroBar
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo -HBToday edit && sleep 5
xcrun simctl io $DEV screenshot build/t6-edit.png
xcrun simctl terminate $DEV com.adxcool.HydroBar
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo -HBChallenge wakeGlass:3 \
  -todayLayout '{"hidden":["holdButton","log"],"order":["log","bonus","challenge"]}' && sleep 5
xcrun simctl io $DEV screenshot build/t6-layout.png
```

Lire les images : `t6-today` identique à l'écran d'avant (pastille, journal), plus « Modifier Aujourd'hui » en fin de vitre ; `t6-edit` : titre « Modifier Aujourd'hui », « Terminé » à droite, le panneau (quatre lignes, flèches, menu Boisson, « Rétablir… ») ; `t6-layout` : la ligne « Journal du jour (n) » seule, puis la pastille du défi en dessous, pas de bouton « Maintenir pour ajouter ».

- [ ] **Step 6: Vérifier que tout passe**

Run: TEST puis COUNT — `TEST SUCCEEDED`, **640** tests.
Run: GARDES, LINT, LINT_NEW — aucune erreur, aucun avertissement.

- [ ] **Step 7: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-perso" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBariOS/TodayLogPreview.swift src/HydroBar/HydroBariOS/TodayEditPanel.swift \
  src/HydroBar/HydroBariOS/TodayView.swift src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "$(cat <<'EOF'
Aujourd'hui : mode Modifier, blocs montrés, masqués et réordonnés

« Modifier Aujourd'hui », en bas de la vitre, remplace les blocs par un
panneau : pastille du défi, plaques de bonus, aperçu du journal et
« Maintenir pour ajouter » se montrent ou se masquent, les trois premiers
montent et descendent ; la boisson du maintien s'y choisit. « Terminé »
ferme le mode. L'anneau reste en tête, les touches en bas.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Task 7 : iPhone — touches modifiables sur place

**Files:**
- Create: `src/HydroBar/HydroBariOS/PresetKeyRows.swift`
- Create: `src/HydroBar/HydroBariOS/PresetKeyEditor.swift`
- Modify: `src/HydroBar/HydroBariOS/PresetKey.swift` (réécrit)
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift` (rangées, éditeur)
- Modify: `src/HydroBar/HydroBariOS/TodayEditPanel.swift` (consigne)
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (3 clés)

**Interfaces:**
- Consumes: Task 1 (`QuickPresetLayout.rows`, `phoneMaxPerRow`), Task 3 (`canAddQuickPreset`, `canRemoveQuickPreset`, `appendQuickPreset()`, `removeQuickPreset(at:)`, `addDrink -> IntakeEvent?`), Task 4 (`TodayAddUndo.offer`), Task 6 (`TodayView.keyRow`, `isEditing`, `addUndo`, `launchDrop(from:)`) ; manager : `quickPresets`, `presetTitle(_:)`, `setPresetVolume(_:at:)`, `setPresetDrink(_:at:)`, `presetDrinkID(at:)`, `selectableDrinks`, `visibleDrinks` ; `AmountRow`, `HydrationLimits.single`, `KeyboardDoneToolbar`, `DrinkBadge`.
- Produces:
  - `PresetKey(manager:preset:reservesBadgeRow:isEditing:onEdit:onAdded:onAdd:)`
  - `struct PresetKeyRows: View { manager; isEditing: Bool; onAdded: (IntakeEvent) -> Void; onEdit: (Int) -> Void; onAdd: (CGPoint) -> Void }`
  - `struct EditedKey: Identifiable { let index: Int }`, `struct PresetKeyEditor: View { init(manager: HydrationManager, index: Int) }`
  - Chaînes : `"Edit Key %@"`, `"Keep at least three keys."`, `"Touch a key below to change it, or + to add one."`.

- [ ] **Step 1: `PresetKey` en mode Modifier**

Remplacer tout `src/HydroBar/HydroBariOS/PresetKey.swift` par :

```swift
//
//  PresetKey.swift
//  HydroBariOS
//
//  Touche de preset de l'écran Aujourd'hui (spec § 6, point 2).
//

import SwiftUI

/// Une touche de preset dans le style du site : teinte d'eau à 25 %, filet
/// intérieur blanc à 14 %, chiffres en Instrument Sans gras ; une touche
/// typée porte en plus la pastille de sa boisson au-dessus du volume. Au
/// tap, elle s'allume en bleu action 0,35 s, ajoute la quantité et lance une
/// goutte vers l'anneau. Un appui long ouvre le menu des boissons visibles
/// (celles des pastilles du formulaire, eau comprise) : le même volume, dans
/// la boisson choisie, compté par son coefficient. VoiceOver y accède par
/// des actions personnalisées.
///
/// En mode Modifier (spec Personnalisation § 3.2), la touche porte un
/// crayon : la toucher ouvre son éditeur, sans rien ajouter, sans menu.
///
/// `onAdd` reçoit le centre de la touche dans l'espace de coordonnées nommé
/// `"today"` (posé par TodayView), d'où part la goutte.
struct PresetKey: View {
    @ObservedObject var manager: HydrationManager
    let preset: QuickPreset
    /// Vrai si une touche de la rangée est typée : chaque touche réserve
    /// alors la place de la pastille, pour aligner les volumes. Une rangée
    /// d'eau seule garde les touches d'avant, à l'identique.
    let reservesBadgeRow: Bool
    let isEditing: Bool
    let onEdit: () -> Void
    /// La prise ajoutée (toucher ou menu) : l'écran propose « Annuler ».
    let onAdded: (IntakeEvent) -> Void
    let onAdd: (CGPoint) -> Void
    /// La pastille de la boisson suit la taille du texte (Dynamic Type).
    @ScaledMetric(relativeTo: .headline) private var badgeSize: CGFloat = 18
    /// Vrai pendant 0,35 s après un tap : la touche passe en bleu action.
    @State private var flash = false
    /// Incrémenté à chaque tap : déclenche le retour haptique et relance
    /// le minuteur du flash (un second tap rapide le prolonge).
    @State private var taps = 0
    @State private var center: CGPoint = .zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)

    init(manager: HydrationManager, preset: QuickPreset, reservesBadgeRow: Bool = false,
         isEditing: Bool = false, onEdit: @escaping () -> Void = {},
         onAdded: @escaping (IntakeEvent) -> Void = { _ in },
         onAdd: @escaping (CGPoint) -> Void) {
        self.manager = manager
        self.preset = preset
        self.reservesBadgeRow = reservesBadgeRow
        self.isEditing = isEditing
        self.onEdit = onEdit
        self.onAdded = onAdded
        self.onAdd = onAdd
    }

    var body: some View {
        if isEditing {
            editingKey
        } else {
            liveKey
        }
    }

    // MARK: - Touche

    /// Le dessus de la touche : pastille de la boisson (hors eau) et volume.
    private func face(fill: Color) -> some View {
        VStack(spacing: 2) {
            // L'eau reste sans icône. Une touche typée porte la pastille
            // de sa boisson au-dessus du volume (spec § 3.4), lisible
            // aussi sur le flash bleu.
            if !preset.isWater {
                DrinkBadge(drink: manager.drink(withID: preset.drinkID), diameter: badgeSize)
            } else if reservesBadgeRow {
                Color.clear.frame(width: badgeSize, height: badgeSize)
            }
            Text(verbatim: manager.displayValue(for: preset.ml))
                .font(BrandFonts.text(18, weight: .bold, relativeTo: .headline))
                .monospacedDigit()
                .foregroundStyle(Brand.labelOnDark)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, reservesBadgeRow ? 7 : 0)
        // Même hauteur pour toutes les touches de la rangée (la rangée
        // fige sa hauteur sur la plus haute).
        .frame(maxWidth: .infinity, minHeight: 52, maxHeight: .infinity)
        .background(Self.shape.fill(fill))
        .overlay(Self.shape.strokeBorder(Brand.keyRim, lineWidth: 1))
        .contentShape(Self.shape)
    }

    private var liveKey: some View {
        let amount = manager.displayValue(for: preset.ml)
        return Button {
            add(manager.drink(withID: preset.drinkID))
        } label: {
            face(fill: flash ? Brand.action : Brand.waterTint)
        }
        .buttonStyle(PressableStyle())
        // L'aperçu de l'appui long suit les coins arrondis de la touche.
        .contentShape(.contextMenuPreview, Self.shape)
        .contextMenu {
            Section(amount) {
                ForEach(manager.visibleDrinks) { drink in
                    Button { add(drink) } label: {
                        // DrinkBadge ne se dessine pas dans un menu système :
                        // le symbole de la boisson le remplace.
                        Label(manager.drinkName(drink), systemImage: drink.symbol)
                    }
                }
            }
        }
        .animation(reduceMotion ? nil : Brand.uiCurve(0.2), value: flash)
        .onGeometryChange(for: CGPoint.self) { proxy in
            let frame = proxy.frame(in: .named("today"))
            return CGPoint(x: frame.midX, y: frame.midY)
        } action: { center = $0 }
        .task(id: taps) {
            guard flash else { return }
            // Un nouveau tap annule cette attente : seul le dernier éteint la touche.
            do { try await Task.sleep(for: .milliseconds(350)) } catch { return }
            flash = false
        }
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
        .accessibilityLabel(String(format: String(localized: "Add %@", comment: "Context menu item; %@ is an amount"),
                                   manager.presetTitle(preset)))
        .accessibilityActions {
            ForEach(manager.visibleDrinks) { drink in
                Button(drinkActionTitle(drink, amount: amount)) { add(drink) }
            }
        }
    }

    /// En mode Modifier : le même dessus, un crayon, et l'éditeur au toucher.
    private var editingKey: some View {
        Button(action: onEdit) {
            face(fill: Brand.waterTint)
                .overlay(alignment: .topTrailing) {
                    Image(systemName: "pencil.circle.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, Brand.action)
                        .offset(x: 6, y: -6)
                        .accessibilityHidden(true)
                }
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(String(format: String(localized: "Edit Key %@",
                                                  comment: "Edit mode of Today: VoiceOver label of a key; %@ is the key (amount, drink)"),
                                   manager.presetTitle(preset)))
    }

    // MARK: - Ajout

    /// Le tap (boisson de la touche) et le menu (boisson choisie) passent par
    /// l'ajout typé du manager.
    private func add(_ drink: DrinkKind) {
        if let event = manager.addDrink(amount: preset.ml, drink: drink) { onAdded(event) }
        flash = true
        taps += 1
        onAdd(center)
    }

    /// « Ajouter 20 cl · Café » : les formats de la touche typée.
    private func drinkActionTitle(_ drink: DrinkKind, amount: String) -> String {
        let title = String(format: String(localized: "%1$@ · %2$@", comment: "A key: the amount, then the drink name"),
                           amount, manager.drinkName(drink))
        return String(format: String(localized: "Add %@", comment: "Context menu item; %@ is an amount"), title)
    }
}
```

- [ ] **Step 2: Les rangées de touches et la touche « + »**

Créer `src/HydroBar/HydroBariOS/PresetKeyRows.swift` :

```swift
//
//  PresetKeyRows.swift
//  HydroBariOS
//
//  Les touches de l'écran Aujourd'hui, de 3 à 6 (spec Personnalisation
//  § 3) : une rangée jusqu'à 4, sinon deux rangées équilibrées. En mode
//  Modifier, une touche « + » en pointillés suit les touches tant qu'il y
//  en a moins de 6 ; elle ajoute une touche et ouvre aussitôt son éditeur.
//

import SwiftUI

struct PresetKeyRows: View {
    @ObservedObject var manager: HydrationManager
    let isEditing: Bool
    let onAdded: (IntakeEvent) -> Void
    /// Ouvre l'éditeur de la touche de ce rang.
    let onEdit: (Int) -> Void
    let onAdd: (CGPoint) -> Void

    var body: some View {
        let presets = manager.quickPresets
        let hasTypedKey = presets.contains { !$0.isWater }
        let showsAddKey = isEditing && manager.canAddQuickPreset
        let count = presets.count + (showsAddKey ? 1 : 0)
        VStack(spacing: 10) {
            ForEach(QuickPresetLayout.rows(count: count, maxPerRow: QuickPresetLayout.phoneMaxPerRow),
                    id: \.lowerBound) { row in
                HStack(spacing: 10) {
                    ForEach(row, id: \.self) { index in
                        if index < presets.count {
                            PresetKey(manager: manager, preset: presets[index], reservesBadgeRow: hasTypedKey,
                                      isEditing: isEditing, onEdit: { onEdit(index) },
                                      onAdded: onAdded, onAdd: onAdd)
                        } else {
                            AddKeyButton {
                                if let index = manager.appendQuickPreset() { onEdit(index) }
                            }
                        }
                    }
                }
                // Touches d'eau et touches typées à la même hauteur.
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// La touche « + » du mode Modifier : contour en pointillés, sans fond.
private struct AddKeyButton: View {
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Brand.labelOnDark)
                .frame(maxWidth: .infinity, minHeight: 52, maxHeight: .infinity)
                .overlay(shape.strokeBorder(Brand.keyRim, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])))
                .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(String(localized: "Add a Key", comment: "Button: add a quick key (from 3 to 6)"))
    }
}
```

- [ ] **Step 3: L'éditeur d'une touche**

Créer `src/HydroBar/HydroBariOS/PresetKeyEditor.swift` :

```swift
//
//  PresetKeyEditor.swift
//  HydroBariOS
//
//  L'éditeur d'une touche, ouvert depuis le mode Modifier d'Aujourd'hui
//  (spec Personnalisation § 3.2) : quantité, boisson (toutes, masquées
//  comprises, comme les Réglages) et « Retirer cette touche », désactivé à
//  trois touches. Chaque changement s'écrit aussitôt dans le réglage
//  synchronisé `quickPresets`.
//

import SwiftUI

/// La touche en cours d'édition, pour `.sheet(item:)`.
struct EditedKey: Identifiable {
    let index: Int
    var id: Int { index }
}

struct PresetKeyEditor: View {
    @ObservedObject var manager: HydrationManager
    let index: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                // La synchro a pu retirer la touche pendant l'édition.
                if manager.quickPresets.indices.contains(index) {
                    Section {
                        AmountRow(manager: manager, title: Text("Amount", comment: "Past drink form: amount"),
                                  valueMl: manager.quickPresets[index].ml, rangeMl: HydrationLimits.single) {
                            manager.setPresetVolume($0, at: index)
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
                    Section {
                        Button(role: .destructive) {
                            manager.removeQuickPreset(at: index)
                            dismiss()
                        } label: {
                            Text("Remove This Key", comment: "Button: remove a quick key (at least 3 stay)")
                        }
                        .disabled(!manager.canRemoveQuickPreset)
                    } footer: {
                        if !manager.canRemoveQuickPreset {
                            Text("Keep at least three keys.", comment: "Key editor: why the key cannot be removed")
                        }
                    }
                }
            }
            .modifier(KeyboardDoneToolbar())
            .navigationTitle(Text(String(format: String(localized: "Preset %lld", comment: "Preset label with index"),
                                         index + 1)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: {
                        Text("Done", comment: "Onboarding navigation")
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
```

- [ ] **Step 4: Brancher les rangées et l'éditeur dans `TodayView`**

Dans `src/HydroBar/HydroBariOS/TodayView.swift` :

Remplacer :

```swift
    /// Le mode Modifier (spec Personnalisation § 4).
    @State private var isEditing = false
```

par :

```swift
    /// Le mode Modifier (spec Personnalisation § 4).
    @State private var isEditing = false
    /// La touche dont l'éditeur est ouvert (mode Modifier).
    @State private var editedKey: EditedKey?
```

Remplacer :

```swift
        .sheet(isPresented: $showsLog) { TodayLogSheet(manager: manager) }
```

par :

```swift
        .sheet(isPresented: $showsLog) { TodayLogSheet(manager: manager) }
        .sheet(item: $editedKey) { PresetKeyEditor(manager: manager, index: $0.index) }
```

Remplacer toute la propriété `keyRow` (du commentaire `/// Les touches, sur une rangée. En mode Modifier, elles n'ajoutent rien.` jusqu'à son accolade fermante) par :

```swift
    /// Les touches, sur une ou deux rangées. En mode Modifier, toucher une
    /// touche ouvre son éditeur ; « + » en ajoute une.
    private var keyRow: some View {
        PresetKeyRows(manager: manager, isEditing: isEditing,
                      onAdded: { addUndo.offer($0, manager: manager) },
                      onEdit: { editedKey = EditedKey(index: $0) },
                      onAdd: { launchDrop(from: $0) })
    }
```

- [ ] **Step 5: La consigne dans le panneau**

Dans `src/HydroBar/HydroBariOS/TodayEditPanel.swift`, remplacer :

```swift
            holdDrinkPicker
            Button { layoutRaw = "" } label: {
```

par :

```swift
            holdDrinkPicker
            Text("Touch a key below to change it, or + to add one.",
                 comment: "Edit mode of Today: how to edit the quick keys")
                .font(BrandFonts.text(13, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
            Button { layoutRaw = "" } label: {
```

- [ ] **Step 6: Chaînes**

Clés réutilisées : `"Add a Key"`, `"Remove This Key"` (Task 3), `"Amount"` (`Past drink form: amount`), `"Drink"`, `"Preset %lld"` (`Preset label with index`), `"Done"`, `"Add %@"`, `"%1$@ · %2$@"`.

`build/strings-t7.json` :

```json
[
  {"key": "Edit Key %@", "comment": "Edit mode of Today: VoiceOver label of a key; %@ is the key (amount, drink)",
   "de": "Taste %@ bearbeiten", "es": "Editar el botón %@", "fr": "Modifier la touche %@", "it": "Modifica il tasto %@",
   "ja": "ボタン %@ を編集", "nl": "Knop %@ bewerken", "pt": "Editar o botão %@", "zh-Hans": "编辑按钮 %@"},
  {"key": "Keep at least three keys.", "comment": "Key editor: why the key cannot be removed",
   "de": "Behalte mindestens drei Tasten.", "es": "Mantén al menos tres botones.", "fr": "Gardez au moins trois touches.",
   "it": "Tieni almeno tre tasti.", "ja": "ボタンは3つ以上必要です。", "nl": "Houd minstens drie knoppen.",
   "pt": "Mantenha pelo menos três botões.", "zh-Hans": "至少保留三个按钮。"},
  {"key": "Touch a key below to change it, or + to add one.", "comment": "Edit mode of Today: how to edit the quick keys",
   "de": "Tippe unten auf eine Taste, um sie zu ändern, oder auf +, um eine hinzuzufügen.",
   "es": "Toca un botón abajo para cambiarlo, o + para añadir uno.",
   "fr": "Touchez une touche en bas pour la modifier, ou + pour en ajouter une.",
   "it": "Tocca un tasto in basso per modificarlo, o + per aggiungerne uno.",
   "ja": "下のボタンをタップして変更、+ で追加します。",
   "nl": "Tik onderaan op een knop om hem te wijzigen, of op + om er een toe te voegen.",
   "pt": "Toque em um botão abaixo para alterá-lo, ou em + para adicionar um.",
   "zh-Hans": "轻点下方按钮进行修改，轻点 + 添加按钮。"}
]
```

Run: ADD_STRINGS avec `build/strings-t7.json`, STRINGS_FIX, puis STRINGS (aucune sortie).

- [ ] **Step 7: Compiler et capturer**

Run: BUILD iOS — `BUILD SUCCEEDED`. Puis SIM et :

```bash
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo -HBToday edit && sleep 5
xcrun simctl io $DEV screenshot build/t7-edit-keys.png
xcrun simctl terminate $DEV com.adxcool.HydroBar
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo \
  -quickPresets '[{"drinkID":"water","ml":200},{"drinkID":"coffee","ml":250},{"drinkID":"water","ml":330},{"drinkID":"water","ml":500},{"drinkID":"tea","ml":300},{"drinkID":"water","ml":750}]' && sleep 5
xcrun simctl io $DEV screenshot build/t7-six-keys.png
```

Lire les images : en mode Modifier, chaque touche porte un crayon et une touche « + » en pointillés suit ; avec six touches, deux rangées de trois, volumes lisibles, « Maintenir pour ajouter » dessous.

- [ ] **Step 8: Vérifier que tout passe**

Run: TEST puis COUNT — `TEST SUCCEEDED`, **640** tests.
Run: GARDES, LINT, LINT_NEW — aucune erreur, aucun avertissement.

- [ ] **Step 9: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-perso" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBariOS/PresetKeyRows.swift src/HydroBar/HydroBariOS/PresetKeyEditor.swift \
  src/HydroBar/HydroBariOS/PresetKey.swift src/HydroBar/HydroBariOS/TodayView.swift \
  src/HydroBar/HydroBariOS/TodayEditPanel.swift src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "$(cat <<'EOF'
Aujourd'hui : touches modifiables sur place, de 3 à 6

En mode Modifier, toucher une touche ouvre son éditeur (quantité,
boisson, retrait) et « + » en ajoute une. Au-delà de 4, les touches
passent sur deux rangées. L'appui long garde son menu des boissons hors
du mode Modifier.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Task 8 : Widget iPhone configurable

**Files:**
- Modify: `src/HydroBar/HydroBarCore/AppGroupStore.swift` (`widgetPresets(limit:)`, `WidgetKeyChoice`, `WidgetKeys`)
- Create: `src/HydroBar/HydroBarWidget/WidgetKeysConfiguration.swift`
- Modify: `src/HydroBar/HydroBarWidget/HydroBarWidget.swift`
- Modify: `src/HydroBar/HydroBarWidget/Localizable.xcstrings` (12 clés)
- Test: `src/HydroBar/HydroBarTests/WidgetKeysTests.swift`

**Interfaces:**
- Consumes: `HydrationSnapshot` (`presets`, `presetsMl`, `drinks`, `defaultPresetsMl`, `widgetPresetsMl`), `SnapshotPreset`, `SnapshotDrink.lookup(_:in:)`, `AppUnit` (`toMl`, `format(ml:)`), `AppGroupStore.read()`, `DrinkEntity`, `AddWaterIntent(preset:)`, `WidgetPresetButton`, `WidgetGlass`, `WidgetRing`, `WallpaperView`.
- Produces:
  - `extension HydrationSnapshot { var widgetPresets: [SnapshotPreset] /* = widgetPresets(limit: 3) */; func widgetPresets(limit: Int) -> [SnapshotPreset] }`
  - `struct WidgetKeyChoice: Equatable { var ml: Double?; var drinkID: String? }`
  - `enum WidgetKeys { static let smallCount = 2; static let mediumCount = 4; static func resolve(_: [WidgetKeyChoice], snapshot: HydrationSnapshot, count: Int) -> [SnapshotPreset]; static func amountChoicesMl(unit: AppUnit, appKeys: [Double]) -> [Double] }`
  - `HydrationEntry.keys: [SnapshotPreset]?` ; `WidgetKeysIntent`, `WidgetAmountEntity`, `WidgetAmountQuery`, `HydroBarKeysProvider` (iPhone).

- [ ] **Step 1: Écrire les tests qui échouent**

`src/HydroBar/HydroBarTests/WidgetKeysTests.swift` :

```swift
//
//  WidgetKeysTests.swift
//  HydroBarTests
//
//  Boutons du widget configurable (spec Personnalisation § 6.2) : touches
//  de l'app par défaut, champs repris un par un, rangs vides sautés,
//  quantités proposées selon l'unité.
//

import Testing
import Foundation
@testable import HydroBar

private let coffee = SnapshotDrink(id: "coffee", name: "Café", symbol: "mug.fill", tintHex: 0x8b5a2b, factor: 0.8)

private func key(_ ml: Double, coffee isCoffee: Bool = false) -> SnapshotPreset {
    isCoffee
        ? SnapshotPreset(ml: ml, drinkID: "coffee", name: "Café", symbol: "mug.fill", tintHex: 0x8b5a2b, factor: 0.8)
        : SnapshotPreset.water(ml)
}

private func snapshot(keys: [SnapshotPreset]?, presetsMl: [Double]? = nil) -> HydrationSnapshot {
    HydrationSnapshot(currentMl: 0, targetMl: 2_000, unit: "cl", lastUpdated: .now, weekHistory: [],
                      presetsMl: presetsMl, presets: keys, drinks: [coffee])
}

private let six = [key(200), key(250, coffee: true), key(330), key(500), key(750), key(1_000)]

@Test func widgetKeysWithoutChoicesTakeTheAppKeys() {
    let appKeys = snapshot(keys: six)
    #expect(WidgetKeys.resolve([], snapshot: appKeys, count: WidgetKeys.smallCount) == Array(six.prefix(2)))
    #expect(WidgetKeys.resolve([], snapshot: appKeys, count: WidgetKeys.mediumCount) == Array(six.prefix(4)))
}

@Test func widgetKeysFieldsFallBackOneByOne() {
    let keys = WidgetKeys.resolve([WidgetKeyChoice(ml: 330, drinkID: nil),
                                   WidgetKeyChoice(ml: nil, drinkID: "water"),
                                   WidgetKeyChoice(ml: 150, drinkID: "coffee")],
                                  snapshot: snapshot(keys: six), count: 4)
    #expect(keys.count == 4)
    #expect(keys[0] == SnapshotPreset.water(330))   // boisson de la touche 1 : l'eau
    #expect(keys[1] == SnapshotPreset.water(250))   // quantité de la touche 2, boisson choisie
    #expect(keys[2] == key(150, coffee: true))      // boisson lue dans l'instantané
    #expect(keys[3] == six[3])                      // aucun choix : la touche 4
}

@Test func widgetKeysKeepAnUnknownDrinkForTheApp() {
    let keys = WidgetKeys.resolve([WidgetKeyChoice(ml: 250, drinkID: "gone")], snapshot: snapshot(keys: six), count: 2)
    #expect(keys.first?.drinkID == "gone")
    #expect(keys.first?.ml == 250)
    #expect(keys.first?.factor == 1)
}

@Test func widgetKeysSkipSlotsWithoutAmount() {
    let three = Array(six.prefix(3))
    #expect(WidgetKeys.resolve([], snapshot: snapshot(keys: three), count: 4).count == 3)
    let chosen = WidgetKeys.resolve([WidgetKeyChoice(), WidgetKeyChoice(), WidgetKeyChoice(),
                                     WidgetKeyChoice(ml: 400, drinkID: nil)],
                                    snapshot: snapshot(keys: three), count: 4)
    #expect(chosen.map(\.ml) == [200, 250, 330, 400])
    #expect(chosen.last == SnapshotPreset.water(400))
}

@Test func widgetKeysLimitKeepsTheThreeKeyDefault() {
    let appKeys = snapshot(keys: six)
    #expect(appKeys.widgetPresets == Array(six.prefix(3)))
    #expect(appKeys.widgetPresets(limit: 4) == Array(six.prefix(4)))
    #expect(snapshot(keys: nil, presetsMl: [150, 330, 1_000, 2_000]).widgetPresets(limit: 4).map(\.ml) == [150, 330, 1_000, 2_000])
    #expect(snapshot(keys: nil).widgetPresets(limit: 2).map(\.ml) == [200, 500])
}

@Test func widgetKeysAmountChoicesFollowTheUnit() {
    #expect(WidgetKeys.amountChoicesMl(unit: .cl, appKeys: [275, 250])
            == [100, 150, 200, 250, 275, 330, 400, 500, 750, 1_000])
    #expect(WidgetKeys.amountChoicesMl(unit: .liter, appKeys: []) == WidgetKeys.amountChoicesMl(unit: .ml, appKeys: []))
    let ounces = WidgetKeys.amountChoicesMl(unit: .oz, appKeys: [])
    #expect(ounces.count == 9)
    #expect(abs(ounces[0] - 118.294) < 0.01)   // 4 oz
}
```

Run: TEST avec `-only-testing:'HydroBarTests/widgetKeysWithoutChoicesTakeTheAppKeys()'` — échec de compilation attendu.

- [ ] **Step 2: La résolution dans `AppGroupStore.swift`**

Ce fichier est compilé seul dans les widgets : n'y utiliser que ses propres symboles.

Remplacer :

```swift
    /// Les trois touches du widget, avec leur boisson.
    var widgetPresets: [SnapshotPreset] {
        let typed = (presets ?? []).filter { $0.ml > 0 }
        return typed.isEmpty ? widgetPresetsMl.map(SnapshotPreset.water) : Array(typed.prefix(3))
    }
```

par :

```swift
    /// Les trois touches du widget Mac et du Centre de contrôle, avec leur boisson.
    var widgetPresets: [SnapshotPreset] { widgetPresets(limit: 3) }

    /// Les `limit` premières touches de l'app (spec Personnalisation § 6) :
    /// les touches typées, sinon les anciens volumes, sinon les valeurs par défaut.
    func widgetPresets(limit: Int) -> [SnapshotPreset] {
        let typed = (presets ?? []).filter { $0.ml > 0 }
        let volumes = (presetsMl ?? []).filter { $0 > 0 }
        let keys = typed.isEmpty ? (volumes.isEmpty ? Self.defaultPresetsMl : volumes).map(SnapshotPreset.water) : typed
        return Array(keys.prefix(max(limit, 0)))
    }
```

Puis ajouter, juste avant la ligne `// MARK: - App Group Store` :

```swift
// MARK: - Boutons du widget configurable (spec Personnalisation § 6)

/// Le réglage d'un bouton dans « Modifier le widget » (iPhone). Un champ
/// vide reprend celui de la touche de l'app au même rang.
struct WidgetKeyChoice: Equatable {
    var ml: Double?
    var drinkID: String?
}

enum WidgetKeys {
    /// Boutons par taille : une seule rangée, la place du libellé de série
    /// (branche gamification) reste libre.
    static let smallCount = 2
    static let mediumCount = 4

    /// Les boutons du widget, rang par rang. Un rang sans quantité choisie
    /// ni touche de l'app n'a pas de bouton. Une boisson inconnue du widget
    /// garde son identifiant : l'app la résout (inconnue : l'eau).
    static func resolve(_ choices: [WidgetKeyChoice], snapshot: HydrationSnapshot, count: Int) -> [SnapshotPreset] {
        let appKeys = snapshot.widgetPresets(limit: count)
        return (0..<max(count, 0)).compactMap { index in
            let choice = choices.indices.contains(index) ? choices[index] : WidgetKeyChoice()
            let appKey = appKeys.indices.contains(index) ? appKeys[index] : nil
            let chosenMl = choice.ml.flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
            guard let ml = chosenMl ?? appKey?.ml else { return nil }
            guard let drinkID = choice.drinkID else {
                guard let appKey else { return .water(ml) }
                return SnapshotPreset(ml: ml, drinkID: appKey.drinkID, name: appKey.name, symbol: appKey.symbol,
                                      tintHex: appKey.tintHex, factor: appKey.factor)
            }
            guard drinkID != SnapshotPreset.waterID,
                  let drink = SnapshotDrink.lookup([drinkID], in: snapshot.drinks).first else { return .water(ml) }
            return SnapshotPreset(ml: ml, drinkID: drink.id, name: drink.name, symbol: drink.symbol,
                                  tintHex: drink.tintHex, factor: drink.factor)
        }
    }

    /// Quantités proposées : 10 cl à 1 L (ml, cl, L) ou 4 à 32 oz, plus les
    /// volumes des touches de l'app (gardés exacts), triés, sans doublon au
    /// millilitre près.
    static func amountChoicesMl(unit: AppUnit, appKeys: [Double]) -> [Double] {
        let base: [Double] = unit == .oz || unit == .ozUK
            ? [4, 6, 8, 10, 12, 16, 20, 24, 32].map(unit.toMl)
            : [100, 150, 200, 250, 330, 400, 500, 750, 1_000]
        var seen = Set<Int>()
        var result: [Double] = []
        for ml in appKeys + base where ml.isFinite && ml > 0 && seen.insert(Int(ml.rounded())).inserted {
            result.append(ml)
        }
        return result.sorted()
    }
}

```

Run: TEST puis COUNT — `TEST SUCCEEDED`, **646** tests (640 + 6).

- [ ] **Step 3: L'intention de configuration et son fournisseur**

Créer `src/HydroBar/HydroBarWidget/WidgetKeysConfiguration.swift` :

```swift
// WidgetKeysConfiguration.swift
// Target Membership: les deux widgets (dossier HydroBarWidget) ; iPhone seulement
//
// « Modifier le widget » (spec Personnalisation § 6) : l'interrupteur
// « Touches de l'app », puis une quantité et une boisson par bouton, 2 en
// petit format, 4 en moyen. Rien sur l'écran verrouillé. Les boutons
// restent des AddWaterIntent : la file du widget transporte déjà la boisson.

#if os(iOS)
import AppIntents
import WidgetKit

// MARK: - Quantité

/// Une quantité proposée, affichée dans l'unité de l'app. Son identifiant
/// est le volume en ml : stable quand l'unité change.
struct WidgetAmountEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Amount"
    static var defaultQuery = WidgetAmountQuery()

    let id: String
    let ml: Double
    let title: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(title)")
    }

    init(ml: Double, unit: AppUnit) {
        self.id = String(ml)
        self.ml = ml
        self.title = unit.format(ml: ml)
    }
}

struct WidgetAmountQuery: EntityQuery {
    func entities(for identifiers: [WidgetAmountEntity.ID]) async throws -> [WidgetAmountEntity] {
        let unit = Self.unit()
        return identifiers.compactMap(Double.init).filter { $0 > 0 }.map { WidgetAmountEntity(ml: $0, unit: unit) }
    }

    func suggestedEntities() async throws -> [WidgetAmountEntity] {
        let snapshot = AppGroupStore.read()
        let unit = Self.unit(snapshot)
        let appKeys = snapshot.widgetPresets(limit: WidgetKeys.mediumCount).map(\.ml)
        return WidgetKeys.amountChoicesMl(unit: unit, appKeys: appKeys).map { WidgetAmountEntity(ml: $0, unit: unit) }
    }

    private static func unit(_ snapshot: HydrationSnapshot = AppGroupStore.read()) -> AppUnit {
        AppUnit(rawValue: snapshot.unit) ?? .cl
    }
}

// MARK: - Configuration

struct WidgetKeysIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Widget Buttons"
    static var description = IntentDescription("Choose this widget's buttons. An empty field uses the app's key.")

    @Parameter(title: "App's Keys", default: true)
    var usesAppKeys: Bool

    @Parameter(title: "Amount 1") var amount1: WidgetAmountEntity?
    @Parameter(title: "Drink 1") var drink1: DrinkEntity?
    @Parameter(title: "Amount 2") var amount2: WidgetAmountEntity?
    @Parameter(title: "Drink 2") var drink2: DrinkEntity?
    @Parameter(title: "Amount 3") var amount3: WidgetAmountEntity?
    @Parameter(title: "Drink 3") var drink3: DrinkEntity?
    @Parameter(title: "Amount 4") var amount4: WidgetAmountEntity?
    @Parameter(title: "Drink 4") var drink4: DrinkEntity?

    static var parameterSummary: some ParameterSummary {
        Switch(.widgetFamily) {
            Case(.systemSmall) {
                When(\.$usesAppKeys, .equalTo, false) {
                    Summary {
                        \.$usesAppKeys
                        \.$amount1
                        \.$drink1
                        \.$amount2
                        \.$drink2
                    }
                } otherwise: {
                    Summary {
                        \.$usesAppKeys
                    }
                }
            }
            Case(.systemMedium) {
                When(\.$usesAppKeys, .equalTo, false) {
                    Summary {
                        \.$usesAppKeys
                        \.$amount1
                        \.$drink1
                        \.$amount2
                        \.$drink2
                        \.$amount3
                        \.$drink3
                        \.$amount4
                        \.$drink4
                    }
                } otherwise: {
                    Summary {
                        \.$usesAppKeys
                    }
                }
            }
            // Écran verrouillé : rien à régler.
            DefaultCase {
                Summary("HydroBar")
            }
        }
    }

    /// Les choix, rang par rang ; vide quand le widget suit les touches de l'app.
    var choices: [WidgetKeyChoice] {
        guard !usesAppKeys else { return [] }
        let amounts = [amount1, amount2, amount3, amount4]
        let drinks = [drink1, drink2, drink3, drink4]
        return zip(amounts, drinks).map { WidgetKeyChoice(ml: $0?.ml, drinkID: $1?.id) }
    }

    /// Nombre de boutons d'une taille ; 0 sur l'écran verrouillé.
    static func keyCount(for family: WidgetFamily) -> Int {
        switch family {
        case .systemSmall: WidgetKeys.smallCount
        case .systemMedium: WidgetKeys.mediumCount
        default: 0
        }
    }
}

// MARK: - Chronologie

/// Comme `HydroBarTimelineProvider` (maintenant, puis minuit), avec les
/// boutons résolus pour la taille et la configuration du widget.
struct HydroBarKeysProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> HydrationEntry {
        HydrationEntry(date: Date(), snapshot: .placeholder)
    }

    func snapshot(for configuration: WidgetKeysIntent, in context: Context) async -> HydrationEntry {
        let now = Date()
        return entry(at: now, snapshot: AppGroupStore.read().asOf(now), configuration, family: context.family)
    }

    func timeline(for configuration: WidgetKeysIntent, in context: Context) async -> Timeline<HydrationEntry> {
        let now = Date()
        let snapshot = AppGroupStore.read()
        var entries = [entry(at: now, snapshot: snapshot.asOf(now), configuration, family: context.family)]
        let calendar = Calendar.current
        guard let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) else {
            return Timeline(entries: entries, policy: .never)
        }
        entries.append(entry(at: midnight, snapshot: snapshot.asOf(midnight), configuration, family: context.family))
        return Timeline(entries: entries, policy: .after(midnight))
    }

    private func entry(at date: Date, snapshot: HydrationSnapshot, _ configuration: WidgetKeysIntent,
                       family: WidgetFamily) -> HydrationEntry {
        let count = WidgetKeysIntent.keyCount(for: family)
        let keys = count > 0 ? WidgetKeys.resolve(configuration.choices, snapshot: snapshot, count: count) : nil
        return HydrationEntry(date: date, snapshot: snapshot, keys: keys)
    }
}
#endif
```

- [ ] **Step 4: Le widget suit sa configuration**

Dans `src/HydroBar/HydroBarWidget/HydroBarWidget.swift` :

Remplacer :

```swift
struct HydrationEntry: TimelineEntry {
    let date: Date
    let snapshot: HydrationSnapshot
}
```

par :

```swift
struct HydrationEntry: TimelineEntry {
    let date: Date
    let snapshot: HydrationSnapshot
    /// Boutons résolus par la configuration du widget (iPhone) ; `nil` :
    /// les premières touches de l'app.
    var keys: [SnapshotPreset]?
}
```

Remplacer :

```swift
            // Une seule touche : la première. Medium et Centre de contrôle donnent le reste.
            if let preset = snapshot.widgetPresets.first {
                WidgetPresetButton(preset: preset, unit: snapshot.unit, fontSize: 12, height: 32)
            }
```

par :

```swift
            // Deux boutons sur une rangée (spec Personnalisation § 6.3).
            WidgetKeyRow(keys: entry.keys ?? snapshot.widgetPresets(limit: WidgetKeys.smallCount),
                         unit: snapshot.unit, fontSize: 12, height: 32)
```

Dans `MediumWidgetView.iosBody`, remplacer :

```swift
                weekStrip
                HStack(spacing: 6) {
                    ForEach(Array(snapshot.widgetPresets.enumerated()), id: \.offset) { _, preset in
                        WidgetPresetButton(preset: preset, unit: snapshot.unit, fontSize: 12, height: 28)
                    }
                }
```

par :

```swift
                weekStrip
                // Jusqu'à quatre boutons, sur une seule rangée.
                WidgetKeyRow(keys: entry.keys ?? snapshot.widgetPresets(limit: WidgetKeys.mediumCount),
                             unit: snapshot.unit, fontSize: 11, height: 28)
```

Ajouter, juste après la fin de `private struct WidgetPresetButton` (avant `extension SmallWidgetView {`) :

```swift
/// La rangée de boutons du widget : une seule ligne, quelle que soit la
/// configuration (le libellé de série de la gamification garde sa place).
private struct WidgetKeyRow: View {
    let keys: [SnapshotPreset]
    let unit: String
    let fontSize: CGFloat
    let height: CGFloat

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Array(keys.enumerated()), id: \.offset) { _, preset in
                WidgetPresetButton(preset: preset, unit: unit, fontSize: fontSize, height: height)
            }
        }
    }
}
```

Remplacer le corps de `HydroBarWidget` :

```swift
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HydroBarTimelineProvider()) { entry in
            HydroBarWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("HydroBar")
        .description("Track your daily hydration.")
        #if os(iOS)
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
        #else
        .supportedFamilies([.systemSmall, .systemMedium])
        #endif
    }
```

par :

```swift
    /// iPhone : configurable (« Modifier le widget »), même `kind` pour
    /// garder les widgets déjà posés. Mac : inchangé.
    var body: some WidgetConfiguration {
        #if os(iOS)
        AppIntentConfiguration(kind: kind, intent: WidgetKeysIntent.self, provider: HydroBarKeysProvider()) { entry in
            HydroBarWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("HydroBar")
        .description("Track your daily hydration.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
        #else
        StaticConfiguration(kind: kind, provider: HydroBarTimelineProvider()) { entry in
            HydroBarWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("HydroBar")
        .description("Track your daily hydration.")
        .supportedFamilies([.systemSmall, .systemMedium])
        #endif
    }
```

Si la compilation refuse un `When` à l'intérieur d'un `Case` (point non vérifié), remplacer `parameterSummary` par un seul `When(\.$usesAppKeys, .equalTo, false) { Summary { …les 9 paramètres… } } otherwise: { Summary { \.$usesAppKeys } }` : le petit widget n'utilise alors que les deux premiers boutons, et la description le dit déjà par « An empty field uses the app's key. » ; le noter dans le rapport de tâche.

- [ ] **Step 5: Chaînes du widget**

`build/strings-t8.json` :

```json
[
  {"key": "Widget Buttons", "comment": "Widget configuration title",
   "de": "Widget-Tasten", "es": "Botones del widget", "fr": "Boutons du widget", "it": "Pulsanti del widget",
   "ja": "ウィジェットのボタン", "nl": "Widgetknoppen", "pt": "Botões do widget", "zh-Hans": "小组件按钮"},
  {"key": "Choose this widget's buttons. An empty field uses the app's key.", "comment": "Widget configuration description",
   "de": "Wähle die Tasten dieses Widgets. Ein leeres Feld nutzt die Taste der App.",
   "es": "Elige los botones de este widget. Un campo vacío usa el botón de la app.",
   "fr": "Choisissez les boutons de ce widget. Un champ vide reprend la touche de l'app.",
   "it": "Scegli i pulsanti di questo widget. Un campo vuoto usa il tasto dell'app.",
   "ja": "このウィジェットのボタンを選びます。空欄の項目はアプリのボタンを使います。",
   "nl": "Kies de knoppen van deze widget. Een leeg veld gebruikt de knop van de app.",
   "pt": "Escolha os botões deste widget. Um campo vazio usa o botão do app.",
   "zh-Hans": "选择此小组件的按钮。留空的项使用 App 中的按钮。"},
  {"key": "App's Keys", "comment": "Widget configuration: the widget follows the app's quick keys",
   "de": "Tasten der App", "es": "Botones de la app", "fr": "Touches de l'app", "it": "Tasti dell'app",
   "ja": "アプリのボタン", "nl": "Knoppen van de app", "pt": "Botões do app", "zh-Hans": "App 中的按钮"},
  {"key": "Amount", "comment": "Widget configuration: type of the amount parameter",
   "de": "Menge", "es": "Cantidad", "fr": "Quantité", "it": "Quantità", "ja": "量", "nl": "Hoeveelheid",
   "pt": "Quantidade", "zh-Hans": "数量"},
  {"key": "Amount 1", "comment": "Widget configuration: amount of button 1",
   "de": "Menge 1", "es": "Cantidad 1", "fr": "Quantité 1", "it": "Quantità 1", "ja": "量 1", "nl": "Hoeveelheid 1",
   "pt": "Quantidade 1", "zh-Hans": "数量 1"},
  {"key": "Amount 2", "comment": "Widget configuration: amount of button 2",
   "de": "Menge 2", "es": "Cantidad 2", "fr": "Quantité 2", "it": "Quantità 2", "ja": "量 2", "nl": "Hoeveelheid 2",
   "pt": "Quantidade 2", "zh-Hans": "数量 2"},
  {"key": "Amount 3", "comment": "Widget configuration: amount of button 3",
   "de": "Menge 3", "es": "Cantidad 3", "fr": "Quantité 3", "it": "Quantità 3", "ja": "量 3", "nl": "Hoeveelheid 3",
   "pt": "Quantidade 3", "zh-Hans": "数量 3"},
  {"key": "Amount 4", "comment": "Widget configuration: amount of button 4",
   "de": "Menge 4", "es": "Cantidad 4", "fr": "Quantité 4", "it": "Quantità 4", "ja": "量 4", "nl": "Hoeveelheid 4",
   "pt": "Quantidade 4", "zh-Hans": "数量 4"},
  {"key": "Drink 1", "comment": "Widget configuration: drink of button 1",
   "de": "Getränk 1", "es": "Bebida 1", "fr": "Boisson 1", "it": "Bevanda 1", "ja": "飲み物 1", "nl": "Drankje 1",
   "pt": "Bebida 1", "zh-Hans": "饮品 1"},
  {"key": "Drink 2", "comment": "Widget configuration: drink of button 2",
   "de": "Getränk 2", "es": "Bebida 2", "fr": "Boisson 2", "it": "Bevanda 2", "ja": "飲み物 2", "nl": "Drankje 2",
   "pt": "Bebida 2", "zh-Hans": "饮品 2"},
  {"key": "Drink 3", "comment": "Widget configuration: drink of button 3",
   "de": "Getränk 3", "es": "Bebida 3", "fr": "Boisson 3", "it": "Bevanda 3", "ja": "飲み物 3", "nl": "Drankje 3",
   "pt": "Bebida 3", "zh-Hans": "饮品 3"},
  {"key": "Drink 4", "comment": "Widget configuration: drink of button 4",
   "de": "Getränk 4", "es": "Bebida 4", "fr": "Boisson 4", "it": "Bevanda 4", "ja": "飲み物 4", "nl": "Drankje 4",
   "pt": "Bebida 4", "zh-Hans": "饮品 4"}
]
```

Run :

```bash
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarWidget/Localizable.xcstrings < build/strings-t8.json
git diff --stat -- src/HydroBar/HydroBarWidget/Localizable.xcstrings
```

Le diff ne montre que des ajouts ; le fichier n'avait pas de saut de ligne final et n'en reçoit pas. Puis STRINGS (aucune sortie).

- [ ] **Step 6: Compiler et vérifier**

Run: BUILD iOS et BUILD App Store Mac — `BUILD SUCCEEDED` (le Mac compile le widget avec `StaticConfiguration`, sans le fichier de configuration).
Les widgets ne se capturent pas au simulateur depuis la ligne de commande : ouvrir les aperçus `#Preview("iPhone petit")` et `#Preview("iPhone moyen")` n'est pas exigé ; l'affichage va dans la liste de recette (Task 9).

- [ ] **Step 7: Vérifier que tout passe**

Run: TEST puis COUNT — `TEST SUCCEEDED`, **646** tests.
Run: GARDES (le Core seul compile encore, `AppGroupStore.swift` compris), LINT, LINT_NEW — aucune erreur, aucun avertissement.

- [ ] **Step 8: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-perso" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/AppGroupStore.swift src/HydroBar/HydroBarTests/WidgetKeysTests.swift \
  src/HydroBar/HydroBarWidget/WidgetKeysConfiguration.swift src/HydroBar/HydroBarWidget/HydroBarWidget.swift \
  src/HydroBar/HydroBarWidget/Localizable.xcstrings
git commit -m "$(cat <<'EOF'
Widget : boutons configurables sur iPhone

« Modifier le widget » propose « Touches de l'app » ; éteint, une
quantité et une boisson par bouton, 2 en petit format et 4 en moyen,
chaque champ vide reprenant la touche de l'app au même rang. Les widgets
d'écran verrouillé et le widget Mac ne changent pas.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Task 9 : Recette, documentation, vérifications finales

**Files:**
- Modify: `docs/TESTFLIGHT_IOS.md`

**Interfaces:**
- Consumes: Tasks 1 à 8.
- Produces: § 9 de `docs/TESTFLIGHT_IOS.md` (liste de recette iPhone, Mac et widget) ; arguments de debug documentés.

- [ ] **Step 1: Recette sur appareil**

Dans `docs/TESTFLIGHT_IOS.md`, insérer juste avant la ligne `## Arguments de lancement de débogage` :

```markdown
## 9. Personnalisation et retour arrière (sous-projet 5)

Spec : `docs/superpowers/specs/2026-12-15-personnalisation-design.md`. Aucune étape
manuelle côté Apple. À contrôler sur l'iPhone et le Mac :

- **Annuler un ajout** : toucher une touche, puis « Annuler » sous l'anneau dans les
  5 s : la prise disparaît du journal, du Mac (synchro) et de Santé. Idem après un
  choix dans le menu d'appui long et après « Maintenir pour ajouter ». VoiceOver
  annonce « Ajouté : … » et laisse 10 s. Aucune plaque après un ajout par le widget,
  une notification ou Raccourcis.
- **Réinitialiser ma journée** : en bas du Journal du jour, confirmation avec
  « Annuler » ; « Réinitialiser » vide la journée sur l'iPhone et le Mac et retire les
  échantillons de Santé ; « Annuler » sur la plaque rend tout, partout.
- **Mode Modifier** : « Modifier Aujourd'hui » en bas de la vitre ; masquer, montrer,
  monter et descendre chaque bloc ; journal masqué : la ligne « Journal du jour »
  reste ; « Rétablir la disposition par défaut » ; « Terminé », ou glisser vers le
  tableau de bord, ferme le mode. L'appui long sur une touche n'ouvre aucun menu en
  mode Modifier, et ouvre toujours le menu des boissons en dehors.
- **Touches** : en mode Modifier, modifier une touche (quantité, boisson), en ajouter
  jusqu'à 6 (deux rangées de 3), en retirer jusqu'à 3. Le Mac reçoit les touches :
  popover sur deux rangées, Réglages › Hydratation avec « − » et « Ajouter une
  touche ». Les notifications ne proposent que les 3 premières touches.
- **Boisson du maintien** : choisir Café ; le bouton dit « Maintenir pour ajouter ·
  Café », l'anneau monte de la part comptée, la prise est un café.
- **Widget** : petit (2 boutons) et moyen (4 boutons, ou 3 avec 3 touches) suivent
  les touches de l'app ; un widget déjà posé avant la mise à jour reste en place ;
  « Modifier le widget » : « Touches de l'app » éteint, quantités et boissons par
  bouton ; un champ vide reprend la touche de l'app ; aucun champ sur l'écran
  verrouillé ; l'ajout par un bouton configuré arrive dans l'app avec sa boisson.
- **Dynamic Type** (tailles d'accessibilité) : panneau du mode Modifier, éditeur de
  touche, deux rangées de touches, plaque « Annuler ».

```

- [ ] **Step 2: Arguments de debug**

Dans la liste de la section `## Arguments de lancement de débogage`, remplacer :

```markdown
- `-HBLog form|undo` : dans le journal, ouvre le formulaire de boisson oubliée ou
  montre la plaque d'annulation ;
```

par :

```markdown
- `-HBLog form|undo|reset` : dans le journal, ouvre le formulaire de boisson oubliée,
  montre la plaque d'annulation ou la confirmation de « Réinitialiser ma journée » ;
- `-HBToday undo|edit` : sur Aujourd'hui, montre la plaque « Annuler » sur la dernière
  prise du jour, ou ouvre le mode Modifier ;
- `-todayLayout '<json>'` (par exemple
  `'{"hidden":["holdButton"],"order":["log","bonus","challenge"]}'`) et
  `-holdDrinkID coffee` : imposent la disposition et la boisson du maintien pendant
  ce lancement (domaine des arguments : une modification à l'écran ne l'emporte pas) ;
```

- [ ] **Step 3: Vérifications finales**

Run, dans l'ordre : STRINGS (aucune sortie), GARDES, LINT (vide), LINT_NEW (aucun avertissement nouveau), BUILD App Store Mac et BUILD iOS (`BUILD SUCCEEDED`), TEST puis COUNT — **646** tests, 0 échec.

Vérifier les tailles :

```bash
wc -l src/HydroBar/HydroBarShared/HydrationManager.swift src/HydroBar/HydroBariOS/TodayView.swift \
  src/HydroBar/HydroBarWidget/HydroBarWidget.swift src/HydroBar/HydroBarCore/AppGroupStore.swift
```

`HydrationManager.swift` sous 1 400 lignes ; les autres sous 600.

Captures de recette groupées (SIM d'abord) :

```bash
for args in "-HBToday undo" "-HBToday edit" "-HBScreen log -HBLog reset"; do
  name=$(echo "$args" | tr -cd 'a-zA-Z')
  xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
  xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo $args && sleep 6
  xcrun simctl io $DEV screenshot build/t9-$name.png
done
```

Relire les trois images : aucun chevauchement, aucun texte coupé.

- [ ] **Step 4: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-perso" || { echo "✗ Mauvaise branche"; exit 1; }
git add docs/TESTFLIGHT_IOS.md
git commit -m "$(cat <<'EOF'
Personnalisation : recette sur appareil et arguments de debug

Liste de recette du sous-projet 5 (annuler un ajout, réinitialiser la
journée, mode Modifier, touches de 3 à 6, boisson du maintien, widget
configurable) et nouveaux arguments -HBToday, -HBLog reset,
-todayLayout et -holdDrinkID.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Décisions prises pendant la rédaction du plan

1. **Prise rendue.** `addDrink`, `addWater`, `add(_ preset:)` et `endHoldSession` deviennent `@discardableResult … -> IntakeEvent?` : la plaque connaît l'identifiant exact de la prise. Les appels existants ignorent le résultat sans changement.
2. **Annuler un ajout** passe par `removeEvent(id:)`. La pile d'annulation garde alors `.added` puis `.removed` pour cette prise ; sur l'iPhone, seules les plaques du journal la dépilent, aussitôt après leur propre geste : rien ne se mélange.
3. **Maintien typé.** `holdDrink` est une propriété privée du manager, remise à l'eau à la fin de chaque appui ; `currentMl` multiplie l'appui en cours par le coefficient de la boisson.
4. **Disposition lue à chaque rendu** (`TodayLayout.decode(layoutRaw)`) : la chaîne est courte, et `@AppStorage` redessine l'écran à chaque modification du panneau. La disposition par défaut s'écrit `""`, ce qui laisse la clé à sa valeur initiale.
5. **`normalized` prend `defaultOrder` en paramètre** : la fusion de la gamification n'aura qu'à ajouter `.streak` en tête de `movableDefaultOrder` ; le test de lecture tolérante couvre déjà un bloc inconnu et un bloc manquant.
6. **`TodayLogPreview` sort de `TodayView.swift`** (avec `LogEventRow`) pour garder `TodayView` loin des 600 lignes ; `PresetKeyRows` et `PresetKeyEditor` ont leur propre fichier pour la même raison.
7. **Touche en mode Modifier** : une vue à part (`editingKey`), sans `contextMenu` ni `onGeometryChange`, plutôt qu'un menu vidé : aucun appui long possible, et VoiceOver lit « Modifier la touche 20 cl ».
8. **Éditeur de touche** : `setPresetVolume` et `setPresetDrink` existants, appliqués à chaque changement (pas de bouton Enregistrer) ; feuille `.medium`/`.large`.
9. **Popover Mac** : les rangées de longueur différente ont des touches de largeur différente (3 + 2) ; c'est voulu, chaque rangée remplit la largeur.
10. **Widget** : la logique pure vit dans `AppGroupStore.swift`, seul fichier du Core compilé dans les widgets ; `WidgetAmountEntity` a pour identifiant le volume en ml (stable si l'unité change) ; les quantités sont dédoublonnées au millilitre, les volumes des touches de l'app gardés exacts.
11. **Petit widget à deux boutons** : `fontSize` 12 et hauteur 32 inchangés ; moyen à quatre boutons : `fontSize` 11, hauteur 28, une seule rangée.
12. **Chaînes** : un seul pluriel nouveau (message de confirmation) ; les numéros de « Quantité 1 » … « Boisson 4 » sont des étiquettes, pas des comptes ; « Gardez au moins trois touches » écrit le nombre en toutes lettres.
13. **Arguments de debug** : `-HBToday undo|edit`, `-HBLog reset` ; `-quickPresets '<json>'` sert aux captures à six touches (domaine des arguments, rien n'est écrit dans les réglages synchronisés tant qu'on ne touche à rien).

## Points non vérifiés

- `When` imbriqué dans `Case` d'un `Switch(.widgetFamily)` et `DefaultCase { Summary("HydroBar") }` dans `parameterSummary` (repli décrit en Task 8, Step 4).
- Passage de `StaticConfiguration` à `AppIntentConfiguration` avec le même `kind` : les widgets déjà posés gardent leur place (comportement documenté par Apple, à confirmer sur appareil).
- Affichage de « Modifier le widget » sur l'écran verrouillé quand le résumé ne montre aucun paramètre.
- `Picker` en style `.menu` dans `LabeledContent` hors `Form`, sur la vitre sombre.
- `confirmationDialog` posé sur une feuille qui contient une `List`, ouvert d'emblée par `-HBLog reset`.
- Fermeture d'une seule expression dont le résultat `@discardableResult` est ignoré là où `() -> Void` est attendu (`Button(action: { manager.add(preset) })`) : accepté par Swift, à confirmer à la compilation (sinon écrire `_ = …`).
- Annonce VoiceOver de la plaque en même temps que le retour haptique de la touche.

## Auto-revue

**Couverture de la spec.**
- § 2 et 2.2 : entrée et sortie du mode Modifier (Task 6), appui long préservé hors du mode (Task 7).
- § 3 Touches : règles (Task 1), manager, popover, réglages Mac et iPhone, notifications (Task 3), sur place (Task 7).
- § 4 Blocs : disposition et stockage tolérant (Task 2), vitre en blocs, panneau, journal masqué, état du jour (Task 6) ; boisson du maintien (Tasks 2, 3, 4, 6).
- § 5 Réinitialiser (Task 5). § 6 Widget (Task 8). § 7 Plaque après un ajout (Task 4).
- § 9 Tests Core (Tasks 1, 2, 4, 8), captures (Tasks 4 à 7, 9), non-régression (chaque tâche).
- § 12 Notes de fusion : `TodayBlock` à valeur brute, `normalized` tolérant et testé (Task 2), `switch` exhaustif dans `blockView` (Task 6), `WidgetKeyRow` sur une rangée (Task 8).

**Placeholders.** Aucun marqueur à remplir ; chaque étape de code donne le code complet ou le remplacement exact.

**Cohérence des types.** `TodayLayout.key/holdDrinkKey`, `TodayBlock.movableDefaultOrder`, `QuickPresetLayout.phoneMaxPerRow/macMaxPerRow`, `appendQuickPreset() -> Int?`, `holdDrink(raw:)`, `addedText(for:)`, `TodayAddUndo.offer(_:manager:)`, `EditedKey(index:)`, `WidgetKeys.smallCount/mediumCount`, `HydrationEntry.keys` gardent les mêmes noms d'une tâche à l'autre. Comptes : 623 → 630 → 639 → 639 → 640 → 640 → 640 → 640 → 646 → 646.

**Langue des tests.** Le Mac hôte des tests peut être en français : aucun test ne compare une phrase traduite.
