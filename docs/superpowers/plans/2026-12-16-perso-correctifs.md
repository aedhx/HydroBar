# HydroBar : correctifs de la personnalisation — plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Corriger six points relevés à la recette de la personnalisation sur iPhone : carte « boisson oubliée » en une seule surface et en grille, touches réordonnables (glisser-déposer, boutons, VoiceOver), en-tête « Modifier » lisible à toutes les tailles, une pastille sur chaque touche, plaque « Annuler » qui ne tranche plus le journal, choix visible de la boisson de « Maintenir pour ajouter ».

**Architecture:**
- **`HydroBarCore/` (pur, testé).** `QuickPresetEditing.swift` : `movingKey(from:to:in:)`, `canMoveKey(at:by:count:)`, `QuickPresetDrag`. `PaneScroll.swift` (nouveau) : `offsetKeepingBottom`. `TodayLayout.swift` : `holdDrinkChoices`, `holdDrinkRaw(forChoice:)`.
- **`HydroBarShared/`.** `HydrationManager+TodayEdit.swift` : `canMoveQuickPreset`, `moveQuickPreset`, `holdDrinkChoices(raw:)`. `HydrationManager.swift` n'est pas touché.
- **`HydroBariOS/`.** `PresetKeyRows` (glisser-déposer, actions VoiceOver), `PresetKeyEditor` (boutons de déplacement), `PresetKey` (pastille partout), `TodayView` (titre, défilement compensé, fondu, `-HBToday undolate`), `TodayEditPanel` (lignes sur deux étages, liste partagée), `HoldToAddButton` (segment « Choisir la boisson »), `DrinkSheetParts` (`PastDrinkSection` : une seule surface).
- **`HydroBarUI/`.** `PastDrinkForm` : corps iPhone en grille ; corps Mac inchangé.

**Tech Stack:** Swift 5 (`SWIFT_VERSION = 5.0`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`), SwiftUI (iOS 18 : `ScrollPosition`, `onScrollGeometryChange`, `Grid`, `draggable` / `dropDestination`), Swift Testing, SwiftLint.

**Spec:** `docs/superpowers/specs/2026-12-16-perso-correctifs-design.md` (citée « spec correctifs »), qui amende `docs/superpowers/specs/2026-12-15-personnalisation-design.md`. La lire en entier avant la Task 1.

## Global Constraints

- **Branche.** Tout se fait sur `aedhx/ios-sensations`, dans le worktree `/Users/antoinedx/orca/workspaces/HydroBar/damselfish`. Ne jamais faire `cd` vers un autre checkout. Avant **chaque** commit, `git branch --show-current` doit afficher `aedhx/ios-sensations`. Sinon, s'arrêter et le signaler.
- **Git.** Ne jamais committer `.superpowers/` ni `build/`. Ne jamais pousser. Ne jamais utiliser `git stash` nu ; pour mettre du travail de côté : un commit WIP temporaire.
- **Cibles de déploiement.** iOS 18.0 et macOS 15.1, Xcode 27. Toute API, tout symbole SF doit exister sur ces versions. Un avertissement de dépréciation du SDK iOS 27 sur une API iOS 18 (par exemple `dropDestination(for:action:isTargeted:)`) est accepté : ne pas passer à une API plus récente que iOS 18.
- **Périmètre.** iPhone. Le Mac ne change pas de comportement (il reçoit l'ordre des touches par la synchro, sans rien à modifier) ; le widget ne change pas ; ne pas toucher `HydrationManager.swift`.
- **Core pur.** `HydroBarCore/*.swift` n'importe que `Foundation`, `Combine`, `UserNotifications` et `os`. Toute logique pure va dans le Core, avec ses tests. GARDES doit passer.
- **Projet Xcode.** Dossiers synchronisés : un fichier créé dans un dossier existant entre dans ses cibles sans modifier le projet. Ne **jamais** éditer `project.pbxproj`. Membres : `HydroBarCore`, `HydroBarUI`, `HydroBarShared` → app Mac et app iPhone ; `HydroBariOS` → app iPhone ; `HydroBarBrand` → iPhone et widget iPhone, jamais le Mac (dans `HydroBarUI`, tout code iPhone est sous `#if os(iOS)`).
- **Tests.** Swift Testing (`import Testing`, `@Test func …` libres, sans suite), dans l'app Mac hôte (`@testable import HydroBar`), dont le domaine UserDefaults est **le vrai domaine d'Antoine** : aucun test n'écrit dans `UserDefaults.standard`. Les noms de fonctions de test sont globaux au module : préfixes `keyEditing…`/`keyDrag…`, `paneScroll…`, `todayLayout…`. Lancer un seul fichier de tests exécute 0 test dans cet Xcode : utiliser TEST, ou UN TEST.
- **Compte de tests.** Départ : **687** tests verts. Arrivée : **699** (+6 Task 1, +4 Task 4, +2 Task 5). Chaque tâche indique le compte attendu.
- **Lint.** Aucune erreur SwiftLint, aucun nouvel avertissement. `file_length` avertit à 600 lignes (`TodayView.swift` en a 515 au départ) ; `line_length` à 160 ; `function_body_length` à 80 ; `nesting` : 2 niveaux de types.
- **Chaînes.** Toute chaîne visible ou lue par VoiceOver entre, **dans la tâche qui la crée**, dans `src/HydroBar/HydroBarShared/Localizable.xcstrings` avec ses 8 traductions (de, es, fr, it, ja, nl, pt, zh-Hans), par ADD_STRINGS puis STRINGS_FIX. Français : **vouvoiement**, espace fine insécable U+202F avant `;` `:` `?` `!` `%`. Allemand, espagnol, italien, néerlandais, portugais : **tutoiement**. Réutiliser une clé existante quand le sens est le même (`"When"`, `"Amount"`, `"Add"`, `"Cancel"`, `"Drink"`).
- **Apparence iPhone.** Identité du site : `BrandFonts` avec `relativeTo:` (Dynamic Type), `Brand.*`, `PressableStyle`. « Réduire les animations » respecté partout. Toute cible tactile ≥ 44 pt.
- **App Mac réelle.** Ne **jamais** lancer l'app Mac Debug : elle partage les vraies données d'Antoine.
- **Langue.** Commentaires, documentation et messages de commit en français.
- **Commits.** Un commit par tâche, message en français qui se termine par une ligne vide puis `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Commandes

Depuis `/Users/antoinedx/orca/workspaces/HydroBar/damselfish`, signature désactivée. Les commandes `xcodebuild` et `xcrun simctl` demandent `dangerouslyDisableSandbox: true` dans l'outil Bash.

```bash
# TEST — tous les tests Mac (≈ 2 min)
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd -skip-testing:HydroBarUITests CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|TEST (SUCCEEDED|FAILED)"

# UN TEST — ajouter à TEST une ou plusieurs fois, sans nom de suite
#   -only-testing:'HydroBarTests/<fonction>()'

# COUNT — compte du dernier lancement (687 au départ)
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
# Pour un fichier nouveau non encore suivi, le lancer aussi : swiftlint lint --config src/HydroBar/.swiftlint.yml --quiet <fichier>

# SIM — simulateur iPhone 18 Pro, app installée (après BUILD iOS)
DEV=51015D1B-BDC8-4FD9-9B92-CD63B9A5E9E0
xcrun simctl boot $DEV 2>/dev/null; xcrun simctl bootstatus $DEV -b >/dev/null
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl install $DEV build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app

# SHOT — lance l'app avec des arguments et capture l'écran (relire l'image avec l'outil Read)
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo <arguments> && sleep 6
xcrun simctl io $DEV screenshot build/t<N>-<nom>.png

# SIZE — taille du texte du simulateur (remettre `large` après chaque capture)
xcrun simctl ui $DEV content_size <large|extra-extra-large|accessibility-medium>

# STRINGS — clés sans leurs 8 traductions (aucune sortie attendue)
python3 -I - src/HydroBar/HydroBarShared/Localizable.xcstrings <<'EOF'
import json, sys
langs = ["de", "es", "fr", "it", "ja", "nl", "pt", "zh-Hans"]
strings = json.load(open(sys.argv[1]))["strings"]
for key, value in sorted(strings.items()):
    if value.get("shouldTranslate") is False or value.get("extractionState") == "stale" or not key.strip():
        continue
    missing = [l for l in langs if l not in value.get("localizations", {})]
    if missing:
        print(repr(key), missing)
EOF
```

- **ADD_STRINGS.** Chaque tâche qui crée des chaînes donne un tableau JSON à écrire dans `build/strings-tN.json` (dossier non versionné), puis :

```bash
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings < build/strings-tN.json
```

- **STRINGS_FIX.** Juste après chaque ADD_STRINGS (le script réécrit `"" : {}` sur trois lignes et retire le saut de ligne final) :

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
git diff --stat -- src/HydroBar/HydroBarShared/Localizable.xcstrings
```

Le diff ne doit montrer que des ajouts de clés (aucune ligne retirée hors de la fin du fichier).

- **Commit.** Chaque bloc « Commit » commence par la vérification de branche :

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
```

- **Lanceurs Debug existants :** `-HBScreen today|log|stats|settings|onboarding`, `-HBLog form|undo|reset`, `-HBDrinks demo|year`, `-HBSync off`, `-HBToday undo|edit|editkey`, `-HBTodayAnchor log|end`. Ce plan ajoute `-HBToday undolate` (Task 4). Les réglages locaux se forcent au simulateur par `xcrun simctl spawn $DEV defaults write com.adxcool.HydroBar <clé> -string '<valeur>'` (par exemple `quickPresets`, `holdDrinkID`), à retirer ensuite par `defaults delete`.

## File Structure

| Fichier | Rôle | Tâche |
|---|---|---|
| `src/HydroBar/HydroBarCore/QuickPresetEditing.swift` (modifié) | `movingKey(from:to:in:)`, `canMoveKey(at:by:count:)`, `QuickPresetDrag` | 1 |
| `src/HydroBar/HydroBarTests/QuickPresetEditingTests.swift` (modifié) | 6 tests de déplacement et de jeton | 1 |
| `src/HydroBar/HydroBarShared/HydrationManager+TodayEdit.swift` (modifié) | `canMoveQuickPreset(at:by:)`, `moveQuickPreset(from:to:)` (T1) ; `holdDrinkChoices(raw:)` (T5) | 1, 5 |
| `src/HydroBar/HydroBariOS/PresetKeyRows.swift` (modifié) | Glisser-déposer, actions VoiceOver (T2) ; plus de `hasTypedKey` (T3) | 2, 3 |
| `src/HydroBar/HydroBariOS/PresetKeyEditor.swift` (modifié) | Rang suivi, « Déplacer à gauche / à droite » | 2 |
| `src/HydroBar/HydroBariOS/PresetKey.swift` (modifié) | Pastille sur chaque touche, sans `reservesBadgeRow` | 3 |
| `src/HydroBar/HydroBariOS/TodayView.swift` (modifié) | Titre « Modifier » (T3) ; défilement compensé, fondu, `-HBToday undolate` (T4) | 3, 4 |
| `src/HydroBar/HydroBariOS/TodayEditPanel.swift` (modifié) | Lignes sur deux étages aux tailles d'accessibilité (T3) ; liste partagée du maintien (T5) | 3, 5 |
| `src/HydroBar/HydroBarCore/PaneScroll.swift` (nouveau) | `PaneScroll.offsetKeepingBottom` | 4 |
| `src/HydroBar/HydroBarTests/PaneScrollTests.swift` (nouveau) | 4 tests | 4 |
| `src/HydroBar/HydroBarCore/TodayLayout.swift` (modifié) | `holdDrinkChoices(visible:current:)`, `holdDrinkRaw(forChoice:)` | 5 |
| `src/HydroBar/HydroBarTests/TodayLayoutTests.swift` (modifié) | 2 tests | 5 |
| `src/HydroBar/HydroBariOS/HoldToAddButton.swift` (modifié) | Segment « Choisir la boisson » | 5 |
| `src/HydroBar/HydroBarUI/PastDrinkForm.swift` (modifié) | Corps iPhone en grille | 6 |
| `src/HydroBar/HydroBariOS/DrinkSheetParts.swift` (modifié) | `PastDrinkSection` : une seule surface | 6 |
| `src/HydroBar/HydroBarShared/Localizable.xcstrings` (modifié) | `Move Left`, `Move Right` (T2), `today.editTitle` (T3), `Choose the Drink` (T5) | 2, 3, 5 |
| `docs/TESTFLIGHT_IOS.md` (modifié) | § 11 et `-HBToday undolate` | 7 |

---

### Task 1: Déplacer une touche (Core et manager)

Spec correctifs § 2 (logique et propagation).

**Files:**
- Modify: `src/HydroBar/HydroBarCore/QuickPresetEditing.swift`
- Modify: `src/HydroBar/HydroBarTests/QuickPresetEditingTests.swift`
- Modify: `src/HydroBar/HydroBarShared/HydrationManager+TodayEdit.swift`

**Interfaces:**
- Consumes: `QuickPresetStorage` (`encode`, `decode`, `defaults`), `HydrationManager.storedQuickPresets`, le setter `HydrationManager.quickPresets` (écrit `quickPresetsRaw`, rafraîchit notifications et widget).
- Produces :
  - `QuickPresetStorage.canMoveKey(at index: Int, by offset: Int, count: Int) -> Bool`
  - `QuickPresetStorage.movingKey(from source: Int, to destination: Int, in presets: [QuickPreset]) -> [QuickPreset]?`
  - `enum QuickPresetDrag { static let prefix: String; static func token(for index: Int) -> String; static func index(from token: String) -> Int? }`
  - `HydrationManager.canMoveQuickPreset(at index: Int, by offset: Int) -> Bool`
  - `@discardableResult HydrationManager.moveQuickPreset(from source: Int, to destination: Int) -> Int?` (le nouveau rang, `nil` si rien n'a bougé)

- [ ] **Step 1: Écrire les tests**

À la fin de `src/HydroBar/HydroBarTests/QuickPresetEditingTests.swift`, ajouter :

```swift
// MARK: - Déplacer une touche (spec Correctifs perso § 2)

@Test func keyEditingMovesAKeyToItsNewPlace() {
    let small = QuickPreset.water(200), medium = QuickPreset.water(500), large = QuickPreset.water(750)
    let coffee = QuickPreset(ml: 330, drinkID: "coffee")
    let keys = [small, medium, coffee, large]
    #expect(QuickPresetStorage.movingKey(from: 2, to: 0, in: keys) == [coffee, small, medium, large])
    #expect(QuickPresetStorage.movingKey(from: 0, to: 3, in: keys) == [medium, coffee, large, small])
    #expect(QuickPresetStorage.movingKey(from: 1, to: 2, in: keys) == [small, coffee, medium, large])
}

@Test func keyEditingClampsMovesAtTheEnds() {
    let small = QuickPreset.water(200), medium = QuickPreset.water(500), large = QuickPreset.water(750)
    let keys = [small, medium, large]
    #expect(QuickPresetStorage.movingKey(from: 1, to: -4, in: keys) == [medium, small, large])
    #expect(QuickPresetStorage.movingKey(from: 1, to: 9, in: keys) == [small, large, medium])
    // Déjà en bout de liste : rien ne bouge.
    #expect(QuickPresetStorage.movingKey(from: 0, to: -1, in: keys) == nil)
    #expect(QuickPresetStorage.movingKey(from: 2, to: 3, in: keys) == nil)
}

@Test func keyEditingRefusesInvalidMoves() {
    let keys = QuickPresetStorage.defaults
    #expect(QuickPresetStorage.movingKey(from: 3, to: 0, in: keys) == nil)
    #expect(QuickPresetStorage.movingKey(from: -1, to: 0, in: keys) == nil)
    #expect(QuickPresetStorage.movingKey(from: 1, to: 1, in: keys) == nil)
    #expect(QuickPresetStorage.movingKey(from: 0, to: 1, in: []) == nil)
}

@Test func keyEditingMoveButtonsStopAtTheEnds() {
    #expect(!QuickPresetStorage.canMoveKey(at: 0, by: -1, count: 4))
    #expect(QuickPresetStorage.canMoveKey(at: 0, by: 1, count: 4))
    #expect(QuickPresetStorage.canMoveKey(at: 3, by: -1, count: 4))
    #expect(!QuickPresetStorage.canMoveKey(at: 3, by: 1, count: 4))
    #expect(!QuickPresetStorage.canMoveKey(at: 1, by: 0, count: 4))
    #expect(!QuickPresetStorage.canMoveKey(at: 4, by: -1, count: 4))
}

@Test func keyEditingMoveKeepsKeysAsWrittenAndInTheSyncedValue() throws {
    // La touche d'une boisson pas encore arrivée par la synchro reste telle
    // quelle ; l'ordre est celui du tableau JSON de `quickPresets`, qui va
    // tel quel au Mac, au widget et aux notifications.
    let unknown = QuickPreset(ml: 330, drinkID: "kombucha-id")
    let moved = try #require(QuickPresetStorage.movingKey(from: 3, to: 0,
                                                          in: QuickPresetStorage.defaults + [unknown]))
    #expect(moved.first == unknown)
    #expect(QuickPresetStorage.decode(QuickPresetStorage.encode(moved)) == moved)
}

@Test func keyDragTokenCarriesTheRankOnly() {
    #expect(QuickPresetDrag.index(from: QuickPresetDrag.token(for: 4)) == 4)
    #expect(QuickPresetDrag.index(from: QuickPresetDrag.token(for: 0)) == 0)
    // Un texte venu d'une autre app, déposé sur une touche, est ignoré.
    #expect(QuickPresetDrag.index(from: "4") == nil)
    #expect(QuickPresetDrag.index(from: QuickPresetDrag.prefix + "-1") == nil)
    #expect(QuickPresetDrag.index(from: QuickPresetDrag.prefix + "abc") == nil)
}
```

- [ ] **Step 2: Lancer les tests pour les voir échouer**

Run: TEST. Expected : échec de compilation (`movingKey`, `canMoveKey`, `QuickPresetDrag` inconnus).

- [ ] **Step 3: Écrire l'implémentation Core**

Dans `src/HydroBar/HydroBarCore/QuickPresetEditing.swift` :

1. Dans l'en-tête, remplacer « ajouter une touche, en retirer une, et les répartir en rangées » par « ajouter une touche, en retirer une, la déplacer (spec Correctifs perso § 2) et les répartir en rangées ».
2. Dans `extension QuickPresetStorage`, après `removingKey(at:from:)`, ajouter :

```swift
    /// Peut-on déplacer la touche de rang `index` de `offset` rangs (−1 : à
    /// gauche, +1 : à droite) ? Non en bout de liste : les boutons et les
    /// actions VoiceOver s'y désactivent.
    static func canMoveKey(at index: Int, by offset: Int, count: Int) -> Bool {
        guard offset != 0, (0..<count).contains(index) else { return false }
        return (0..<count).contains(index + offset)
    }

    /// Les touches, celle de rang `source` placée au rang `destination`
    /// (borné aux extrémités) ; les autres glissent d'un cran et restent
    /// telles qu'écrites. `nil` si `source` est invalide ou si la touche ne
    /// bouge pas.
    static func movingKey(from source: Int, to destination: Int, in presets: [QuickPreset]) -> [QuickPreset]? {
        guard presets.indices.contains(source) else { return nil }
        let target = min(max(destination, 0), presets.count - 1)
        guard target != source else { return nil }
        var result = presets
        let key = result.remove(at: source)
        result.insert(key, at: target)
        return result
    }
```

3. Après l'extension (avant `enum QuickPresetLayout`), ajouter :

```swift
/// Le glisser-déposer des touches en mode Modifier (iPhone) transporte le
/// rang de la touche dans un texte préfixé : un texte venu d'une autre app,
/// déposé sur une touche, ne déplace rien.
enum QuickPresetDrag {
    static let prefix = "hydrobar-key:"

    static func token(for index: Int) -> String {
        prefix + String(index)
    }

    static func index(from token: String) -> Int? {
        guard token.hasPrefix(prefix), let index = Int(token.dropFirst(prefix.count)), index >= 0 else { return nil }
        return index
    }
}
```

- [ ] **Step 4: Écrire le manager**

Dans `src/HydroBar/HydroBarShared/HydrationManager+TodayEdit.swift`, à la fin de la section `// MARK: - Touches de 3 à 6` (après `removeQuickPreset(at:)`), ajouter :

```swift
    /// La flèche ou l'action VoiceOver qui déplace la touche est-elle active ?
    func canMoveQuickPreset(at index: Int, by offset: Int) -> Bool {
        QuickPresetStorage.canMoveKey(at: index, by: offset, count: storedQuickPresets.count)
    }

    /// Place la touche de rang `source` au rang `destination` (spec
    /// Correctifs perso § 2). L'ordre part avec `quickPresets` : synchro,
    /// widget, notifications (les 3 premières).
    /// - Returns: son nouveau rang, pour que l'éditeur la suive ; `nil` si rien n'a bougé.
    @discardableResult
    func moveQuickPreset(from source: Int, to destination: Int) -> Int? {
        let stored = storedQuickPresets
        guard let presets = QuickPresetStorage.movingKey(from: source, to: destination, in: stored) else { return nil }
        quickPresets = presets
        return min(max(destination, 0), stored.count - 1)
    }
```

Et dans l'en-tête du fichier, remplacer « touches de 3 à 6, » par « touches de 3 à 6 et leur ordre (spec Correctifs perso § 2), ».

- [ ] **Step 5: Lancer les tests**

Run: TEST puis COUNT. Expected : TEST SUCCEEDED, **693** passed, 0 failed.

- [ ] **Step 6: GARDES, BUILD iOS, LINT, LINT_NEW**

Expected : gardes OK, BUILD SUCCEEDED, aucune sortie de lint.

- [ ] **Step 7: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/QuickPresetEditing.swift src/HydroBar/HydroBarTests/QuickPresetEditingTests.swift src/HydroBar/HydroBarShared/HydrationManager+TodayEdit.swift
git commit -m "Touches : déplacer une touche, ordre synchronisé

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Réordonner les touches sur l'iPhone

Spec correctifs § 2 (glisser-déposer, boutons, VoiceOver).

**Files:**
- Modify: `src/HydroBar/HydroBariOS/PresetKeyRows.swift`
- Modify: `src/HydroBar/HydroBariOS/PresetKeyEditor.swift`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings`

**Interfaces:**
- Consumes (Task 1) : `manager.canMoveQuickPreset(at:by:)`, `manager.moveQuickPreset(from:to:)`, `QuickPresetDrag.token(for:)`, `QuickPresetDrag.index(from:)`. Existant : `gatedSensoryFeedback(_:trigger:)` (HydroBarUI), `Brand.action`.
- Produces :
  - `PresetKeyEditor.init(manager: HydrationManager, index: Int)` (inchangé pour l'appelant ; le rang devient un `@State` interne)
  - `static func PresetKeyEditor.moveTitle(by offset: Int) -> String` (« Déplacer à gauche » si `offset < 0`, sinon « Déplacer à droite »)
  - `private struct KeyReordering: ViewModifier` dans `PresetKeyRows.swift`

- [ ] **Step 1: L'éditeur suit sa touche et la déplace**

Dans `src/HydroBar/HydroBariOS/PresetKeyEditor.swift` :

1. En-tête : après « quantité, boisson (toutes, masquées comprises, comme les Réglages) », insérer « , « Déplacer à gauche / à droite » (spec Correctifs perso § 2) ».
2. Remplacer `let index: Int` par :

```swift
    /// Le rang de la touche éditée : il suit la touche quand on la déplace.
    @State private var index: Int
```

3. Après `@State private var isRemoving = false`, ajouter :

```swift
    init(manager: HydrationManager, index: Int) {
        self.manager = manager
        _index = State(initialValue: index)
    }

    /// Libellé du bouton de l'éditeur et de l'action VoiceOver de la touche.
    static func moveTitle(by offset: Int) -> String {
        offset < 0
            ? String(localized: "Move Left", comment: "Key editor button and VoiceOver action: move the quick key one place to the left")
            : String(localized: "Move Right", comment: "Key editor button and VoiceOver action: move the quick key one place to the right")
    }
```

4. Entre la première `Section { AmountRow … Picker … }` et la `Section` de « Retirer cette touche », insérer :

```swift
                    Section {
                        moveButton(by: -1)
                        moveButton(by: 1)
                    }
```

5. Après `body`, ajouter :

```swift
    /// La quantité en cours de saisie s'écrit d'abord sur cette touche
    /// (`endEditing`), puis la touche change de rang et l'éditeur la suit.
    private func moveButton(by offset: Int) -> some View {
        Button {
            endEditing {
                if let moved = manager.moveQuickPreset(from: index, to: index + offset) { index = moved }
            }
        } label: {
            Label(Self.moveTitle(by: offset), systemImage: offset < 0 ? "arrow.left" : "arrow.right")
        }
        .disabled(!manager.canMoveQuickPreset(at: index, by: offset))
    }
```

`TodayView` appelle toujours `PresetKeyEditor(manager: manager, index: $0.index)` : rien à y changer. Le titre « Touche n » suit `index`.

- [ ] **Step 2: Glisser-déposer et actions VoiceOver sur les touches**

Remplacer le contenu de `src/HydroBar/HydroBariOS/PresetKeyRows.swift` par :

```swift
//
//  PresetKeyRows.swift
//  HydroBariOS
//
//  Les touches de l'écran Aujourd'hui, de 3 à 6 (spec Personnalisation
//  § 3) : une rangée jusqu'à 4, sinon deux rangées équilibrées. En mode
//  Modifier, une touche « + » en pointillés suit les touches tant qu'il y
//  en a moins de 6 ; elle ajoute une touche et ouvre aussitôt son éditeur.
//  Les touches s'y réordonnent par glisser-déposer et, pour VoiceOver, par
//  « Déplacer à gauche / à droite » (spec Correctifs perso § 2).
//

import SwiftUI

struct PresetKeyRows: View {
    @ObservedObject var manager: HydrationManager
    let isEditing: Bool
    let onAdded: (IntakeEvent) -> Void
    /// Ouvre l'éditeur de la touche de ce rang.
    let onEdit: (Int) -> Void
    let onAdd: (CGPoint) -> Void
    /// La touche survolée pendant un glisser-déposer.
    @State private var dropTarget: Int?
    /// Un tic de sélection par déplacement réussi.
    @State private var moves = 0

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
                                .modifier(KeyReordering(manager: manager, index: index, isEditing: isEditing,
                                                        dropTarget: $dropTarget) { moves += 1 })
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
        .gatedSensoryFeedback(.selection, trigger: moves)
    }
}

/// Mode Modifier : un appui maintenu soulève la touche, la déposer sur une
/// autre la place à ce rang (un seul enregistrement, au dépôt). VoiceOver :
/// « Déplacer à gauche / à droite », absents en bout de liste. Hors mode
/// Modifier, rien : l'appui long reste le menu des boissons.
private struct KeyReordering: ViewModifier {
    @ObservedObject var manager: HydrationManager
    let index: Int
    let isEditing: Bool
    @Binding var dropTarget: Int?
    let onMoved: () -> Void

    func body(content: Content) -> some View {
        if isEditing {
            content
                .draggable(QuickPresetDrag.token(for: index))
                .dropDestination(for: String.self) { items, _ in
                    guard let source = items.first.flatMap(QuickPresetDrag.index(from:)),
                          manager.moveQuickPreset(from: source, to: index) != nil else { return false }
                    onMoved()
                    return true
                } isTargeted: { targeted in
                    if targeted {
                        dropTarget = index
                    } else if dropTarget == index {
                        dropTarget = nil
                    }
                }
                .overlay {
                    if dropTarget == index {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Brand.action, lineWidth: 2)
                            .allowsHitTesting(false)
                    }
                }
                .accessibilityActions {
                    ForEach([-1, 1], id: \.self) { offset in
                        if manager.canMoveQuickPreset(at: index, by: offset) {
                            Button(PresetKeyEditor.moveTitle(by: offset)) {
                                if manager.moveQuickPreset(from: index, to: index + offset) != nil { onMoved() }
                            }
                        }
                    }
                }
        } else {
            content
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

Si le compilateur refuse `ForEach` sur `[-1, 1]` dans `accessibilityActions`, écrire les deux `if` à la suite (même contenu, `offset` remplacé par `-1` puis `1`).

- [ ] **Step 3: Chaînes**

Écrire `build/strings-t2.json` :

```json
[
  {"key": "Move Left", "comment": "Key editor button and VoiceOver action: move the quick key one place to the left",
   "de": "Nach links verschieben", "es": "Mover a la izquierda", "fr": "Déplacer à gauche",
   "it": "Sposta a sinistra", "ja": "左に移動", "nl": "Naar links verplaatsen",
   "pt": "Mover para a esquerda", "zh-Hans": "向左移动"},
  {"key": "Move Right", "comment": "Key editor button and VoiceOver action: move the quick key one place to the right",
   "de": "Nach rechts verschieben", "es": "Mover a la derecha", "fr": "Déplacer à droite",
   "it": "Sposta a destra", "ja": "右に移動", "nl": "Naar rechts verplaatsen",
   "pt": "Mover para a direita", "zh-Hans": "向右移动"}
]
```

Puis ADD_STRINGS et STRINGS_FIX. Expected : « ✓ 2 clé(s) », diff d'ajouts seulement.

- [ ] **Step 4: Vérifier**

Run: TEST + COUNT (**693**), BUILD iOS, LINT, LINT_NEW, STRINGS (aucune sortie).
SIM puis SHOT `-HBToday editkey -AppleLanguages '(fr)'` → `build/t2-editor.png` : l'éditeur de la touche 1 montre « Déplacer à gauche » grisé et « Déplacer à droite » actif, au-dessus de « Retirer cette touche ». Relire l'image.
Le glisser-déposer et VoiceOver se vérifient sur l'appareil (Task 7, § 11).

- [ ] **Step 5: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBariOS/PresetKeyRows.swift src/HydroBar/HydroBariOS/PresetKeyEditor.swift src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "Touches : réordonner par glisser-déposer, boutons et VoiceOver

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: Une pastille sur chaque touche, en-tête et panneau du mode Modifier lisibles

Spec correctifs § 3 et § 4. Les deux points sont visuels et indépendants du reste ; un relecteur peut les juger sur les captures de cette tâche.

**Files:**
- Modify: `src/HydroBar/HydroBariOS/PresetKey.swift`
- Modify: `src/HydroBar/HydroBariOS/PresetKeyRows.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayEditPanel.swift`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings`

**Interfaces:**
- Consumes : `DrinkBadge(drink:diameter:)` (HydroBarUI, iOS), `manager.drink(withID:)`, `TodayLayout`, `TodayBlock.isMovable`.
- Produces :
  - `PresetKey.init(manager:preset:isEditing:onEdit:onAdded:onAdd:)` (le paramètre `reservesBadgeRow` disparaît)
  - clé de chaîne `today.editTitle` (valeur anglaise « Edit »)

- [ ] **Step 1: Pastille sur chaque touche**

Dans `src/HydroBar/HydroBariOS/PresetKey.swift` :

1. Doc de la struct : remplacer « une touche typée porte en plus la pastille de sa boisson au-dessus du volume » par « chaque touche, l'eau comprise, porte la pastille de sa boisson au-dessus du volume (spec Correctifs perso § 4) ».
2. Supprimer la propriété `reservesBadgeRow` et ses 3 lignes de doc, le paramètre `reservesBadgeRow: Bool = false,` de `init` et la ligne `self.reservesBadgeRow = reservesBadgeRow`.
3. Dans `face(fill:)`, remplacer le bloc `// L'eau reste sans icône. … if !preset.isWater { … } else if reservesBadgeRow { … }` par :

```swift
            // Chaque touche porte la pastille de sa boisson, l'eau comprise :
            // la rangée reste homogène, lisible aussi sur le flash bleu.
            DrinkBadge(drink: manager.drink(withID: preset.drinkID), diameter: badgeSize)
```

   et remplacer `.padding(.vertical, reservesBadgeRow ? 7 : 0)` par `.padding(.vertical, 7)`. Le commentaire de `face` devient « Le dessus de la touche : pastille de la boisson et volume. »

Dans `src/HydroBar/HydroBariOS/PresetKeyRows.swift` : supprimer `let hasTypedKey = presets.contains { !$0.isWater }` et, dans l'appel à `PresetKey`, ` reservesBadgeRow: hasTypedKey,` (la ligne devient `PresetKey(manager: manager, preset: presets[index],`).

- [ ] **Step 2: Titre « Modifier » à toutes les tailles**

Dans `src/HydroBar/HydroBariOS/TodayView.swift`, dans `header`, remplacer :

```swift
                    if isEditing {
                        Text("Edit Today", comment: "Title of Today in edit mode, and the button that opens it")
                    } else {
```

par :

```swift
                    if isEditing {
                        // Un seul mot, à toutes les tailles ; la date reste dessous
                        // (spec Correctifs perso § 3). La clé « Edit » existe déjà
                        // pour le menu Mac (« Édition ») : clé propre ici.
                        Text(verbatim: String(localized: "today.editTitle", defaultValue: "Edit",
                                              comment: "Title of Today in edit mode: one short word, the date is shown below"))
                    } else {
```

et, sur la `VStack` du titre, après `.dynamicTypeSize(...DynamicTypeSize.accessibility2)`, ajouter `.layoutPriority(1)` (le titre passe avant les boutons latéraux).

- [ ] **Step 3: Lignes du panneau sur deux étages aux tailles d'accessibilité**

Dans `src/HydroBar/HydroBariOS/TodayEditPanel.swift` :

1. Après `@AppStorage(TodayLayout.holdDrinkKey) private var holdDrinkRaw = ""`, ajouter `@Environment(\.dynamicTypeSize) private var dynamicTypeSize`.
2. Remplacer `private func row(_ block: TodayBlock, layout: TodayLayout) -> some View { … }` par :

```swift
    /// Une ligne de bloc. Aux tailles d'accessibilité, le nom prend toute sa
    /// ligne et les commandes passent dessous (spec Correctifs perso § 3) :
    /// rien n'est écrasé. VoiceOver lit le nom sur l'interrupteur.
    private func row(_ block: TodayBlock, layout: TodayLayout) -> some View {
        let isShown = Binding(get: { layout.isVisible(block) },
                              set: { save(layout.setting(block, visible: $0)) })
        return Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        symbol(block)
                        Text(verbatim: Self.name(block))
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityHidden(true)
                    }
                    HStack(spacing: 8) {
                        Toggle(isOn: isShown) { Text(verbatim: Self.name(block)) }
                            .labelsHidden()
                            .tint(Brand.action)
                        Spacer(minLength: 0)
                        moveButtons(block, layout: layout)
                    }
                }
                .padding(.vertical, 8)
            } else {
                HStack(spacing: 8) {
                    symbol(block)
                    Toggle(isOn: isShown) { Text(verbatim: Self.name(block)) }
                        .tint(Brand.action)
                    moveButtons(block, layout: layout)
                }
            }
        }
        .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
        .foregroundStyle(Brand.labelOnDark)
        .frame(minHeight: 48)
    }

    private func symbol(_ block: TodayBlock) -> some View {
        Image(systemName: Self.symbol(block))
            .frame(width: 24)
            .foregroundStyle(Brand.labelOnDark2)
            .accessibilityHidden(true)
    }

    /// « Monter » et « Descendre », pour les blocs déplaçables seulement.
    @ViewBuilder
    private func moveButtons(_ block: TodayBlock, layout: TodayLayout) -> some View {
        if block.isMovable {
            moveButton(block, by: -1, layout: layout)
            moveButton(block, by: 1, layout: layout)
        }
    }
```

- [ ] **Step 4: Chaîne du titre**

Écrire `build/strings-t3.json` :

```json
[
  {"key": "today.editTitle", "comment": "Title of Today in edit mode: one short word, the date is shown below",
   "de": "Bearbeiten", "es": "Editar", "fr": "Modifier", "it": "Modifica",
   "ja": "編集", "nl": "Bewerken", "pt": "Editar", "zh-Hans": "编辑"}
]
```

Puis ADD_STRINGS. La clé n'étant pas le texte anglais, écrire aussi sa valeur anglaise (le script ne touche pas à `en`) :

```bash
python3 -I - src/HydroBar/HydroBarShared/Localizable.xcstrings <<'EOF'
import json, re, sys
path = sys.argv[1]
catalog = json.load(open(path, encoding="utf-8"))
localizations = catalog["strings"]["today.editTitle"]["localizations"]
localizations.setdefault("en", {"stringUnit": {"state": "translated", "value": "Edit"}})
text = json.dumps(catalog, ensure_ascii=False, indent=2, separators=(",", " : "))
text = re.sub(r"^( *)(\".*\" : )\{\}", r"\1\2{\n\n\1}", text, flags=re.M)
open(path, "w", encoding="utf-8").write(text)
EOF
```

Puis STRINGS_FIX. Expected : diff d'ajouts seulement.

- [ ] **Step 5: Vérifier**

Run: TEST + COUNT (**693**), BUILD iOS, LINT, LINT_NEW, STRINGS.
SIM puis :
- SHOT `-HBScreen today -AppleLanguages '(fr)'` → `build/t3-keys.png` : les trois touches d'eau portent une goutte sur disque bleu sombre, même taille que les pastilles typées ; touches de même hauteur.
- SHOT `-HBToday edit -AppleLanguages '(fr)'` → `build/t3-edit.png` : titre « Modifier », date dessous.
- SIZE `accessibility-medium`, SHOT `-HBToday edit -AppleLanguages '(fr)'` → `build/t3-edit-ax.png` : titre « Modifier » entier (pas de « … ») ; chaque ligne du panneau : nom en entier sur sa ligne, interrupteur et flèches dessous. SIZE `large`.
- SHOT `-HBToday edit -AppleLanguages '(de)'` → `build/t3-edit-de.png` : « Bearbeiten » entier.
Relire chaque image.

- [ ] **Step 6: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBariOS/PresetKey.swift src/HydroBar/HydroBariOS/PresetKeyRows.swift src/HydroBar/HydroBariOS/TodayView.swift src/HydroBar/HydroBariOS/TodayEditPanel.swift src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "Aujourd'hui : pastille sur chaque touche, « Modifier » lisible à toutes les tailles

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: La plaque « Annuler » ne tranche plus le journal

Spec correctifs § 5. Cause établie : la plaque est déjà dans son emplacement (pas de surcouche) ; la zone qui défile rétrécit par le bas sans que le contenu bouge, et l'emplacement s'ouvre sans animation.

**Files:**
- Create: `src/HydroBar/HydroBarCore/PaneScroll.swift`
- Create: `src/HydroBar/HydroBarTests/PaneScrollTests.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift`

**Interfaces:**
- Consumes : `TodayAddUndo.event`, `TodayAddUndo.offer(_:manager:)`, `Brand.uiCurve(_:)`.
- Produces :
  - `enum PaneScroll { static func offsetKeepingBottom(offset: Double, oldViewport: Double, newViewport: Double, contentHeight: Double) -> Double? }`
  - `private struct PaneGeometry: Equatable { var offset: Double; var viewport: Double; var content: Double }` (TodayView.swift)
  - argument Debug `-HBToday undolate`

- [ ] **Step 1: Écrire les tests**

Créer `src/HydroBar/HydroBarTests/PaneScrollTests.swift` :

```swift
//
//  PaneScrollTests.swift
//  HydroBarTests
//
//  La plaque « Annuler » prend sa place sous le contenu qui défile (spec
//  Correctifs perso § 5) : le contenu remonte d'autant, pour que la
//  dernière ligne visible le reste, sans jamais dépasser la fin.
//

import Foundation
import Testing
@testable import HydroBar

@Test func paneScrollKeepsTheBottomWhenThePlateArrives() {
    #expect(PaneScroll.offsetKeepingBottom(offset: 0, oldViewport: 700, newViewport: 640, contentHeight: 1_200) == 60)
    #expect(PaneScroll.offsetKeepingBottom(offset: 100, oldViewport: 700, newViewport: 640, contentHeight: 1_200) == 160)
}

@Test func paneScrollNeverPassesTheEnd() {
    // Au bout du défilement (500 = 1 200 − 700) : la fin reste au bas.
    #expect(PaneScroll.offsetKeepingBottom(offset: 500, oldViewport: 700, newViewport: 640, contentHeight: 1_200) == 560)
    #expect(PaneScroll.offsetKeepingBottom(offset: 0, oldViewport: 700, newViewport: 640, contentHeight: 660) == 20)
}

@Test func paneScrollLeavesShortContentAlone() {
    #expect(PaneScroll.offsetKeepingBottom(offset: 0, oldViewport: 700, newViewport: 640, contentHeight: 600) == nil)
}

@Test func paneScrollIgnoresGrowthNoiseAndBadValues() {
    // La plaque s'en va : la zone grandit, rien ne remonte.
    #expect(PaneScroll.offsetKeepingBottom(offset: 60, oldViewport: 640, newViewport: 700, contentHeight: 1_200) == nil)
    #expect(PaneScroll.offsetKeepingBottom(offset: 0, oldViewport: 700, newViewport: 699.8, contentHeight: 1_200) == nil)
    #expect(PaneScroll.offsetKeepingBottom(offset: .nan, oldViewport: 700, newViewport: 640, contentHeight: 1_200) == nil)
    #expect(PaneScroll.offsetKeepingBottom(offset: 0, oldViewport: .infinity, newViewport: 640, contentHeight: 1_200) == nil)
}
```

- [ ] **Step 2: Lancer les tests pour les voir échouer**

Run: TEST. Expected : échec de compilation (`PaneScroll` inconnu).

- [ ] **Step 3: Écrire le Core**

Créer `src/HydroBar/HydroBarCore/PaneScroll.swift` :

```swift
//
//  PaneScroll.swift
//  HydroBarCore
//
//  La vitre d'Aujourd'hui quand la plaque « Annuler » prend sa place
//  entre le contenu qui défile et les touches (spec Correctifs perso § 5) :
//  la zone qui défile rétrécit par le bas ; sans correction, la ligne du
//  bas est tranchée au ras de la plaque. Le contenu remonte d'autant.
//

import Foundation

enum PaneScroll {
    /// Le décalage qui garde à sa place le bas visible du contenu quand la
    /// zone qui défile rétrécit par le bas, sans dépasser la fin. `nil` si
    /// la zone ne rétrécit pas (d'au moins un demi-point), si rien ne
    /// remonte, ou pour une valeur non finie.
    static func offsetKeepingBottom(offset: Double, oldViewport: Double, newViewport: Double,
                                    contentHeight: Double) -> Double? {
        guard [offset, oldViewport, newViewport, contentHeight].allSatisfy(\.isFinite) else { return nil }
        let shrink = oldViewport - newViewport
        guard shrink > 0.5 else { return nil }
        let maxOffset = max(contentHeight - newViewport, 0)
        let target = min(offset + shrink, maxOffset)
        guard target > offset + 0.5 else { return nil }
        return target
    }
}
```

- [ ] **Step 4: Lancer les tests**

Run: TEST puis COUNT. Expected : TEST SUCCEEDED, **697** passed. Puis GARDES : OK.

- [ ] **Step 5: Brancher dans TodayView**

Dans `src/HydroBar/HydroBariOS/TodayView.swift` :

1. Après `@State private var editedKey: EditedKey?`, ajouter :

```swift
    /// Le défilement de la vitre : garde le bas visible quand la plaque
    /// « Annuler » prend sa place (spec Correctifs perso § 5).
    @State private var paneScroll = ScrollPosition(edge: .top)
```

2. Dans `pane`, après `.scrollBounceBehavior(.basedOnSize)` (et avant le bloc `#if DEBUG … debugScroll`), ajouter :

```swift
                .scrollPosition($paneScroll)
                .onScrollGeometryChange(for: PaneGeometry.self) { geometry in
                    PaneGeometry(offset: geometry.contentOffset.y,
                                 viewport: geometry.containerSize.height,
                                 content: geometry.contentSize.height)
                } action: { old, new in
                    keepBottomVisible(old: old, new: new)
                }
                // Ce qui sort par le bas s'efface sur 14 pt au lieu d'être
                // tranché net au ras de la plaque ou des touches. Les 28 pt de
                // marge basse gardent la fin du contenu hors du fondu.
                .mask {
                    VStack(spacing: 0) {
                        Color.black
                        LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                            .frame(height: 14)
                    }
                }
```

3. Remplacer le commentaire au-dessus de `AddUndoPlate(undo: addUndo, manager: manager)` par :

```swift
            // « +20 cl · Annuler » après un ajout fait ici : la plaque a sa
            // propre place entre le défilement et les touches. La zone qui
            // défile rétrécit d'autant ; le contenu remonte avec elle pour
            // que la dernière ligne visible le reste (`keepBottomVisible`).
```

4. Après `controls` et la fermeture de la `VStack(spacing: 0)` de `pane`, juste avant `.frame(maxHeight: .infinity)`, ajouter :

```swift
        // L'emplacement de la plaque s'ouvre et se referme avec elle, sur la
        // même courbe (instantané avec « Réduire les animations »).
        .animation(reduceMotion ? nil : Self.plateCurve, value: addUndo.event?.id)
```

5. Dans `// MARK: - Actions`, après `setEditing(_:)`, ajouter :

```swift
    /// Courbe commune de la plaque « Annuler », de son emplacement et du
    /// défilement compensé (celle d'`AddUndoPlate`).
    private static var plateCurve: Animation { Brand.uiCurve(0.3) }

    /// La plaque vient de prendre sa place : la zone qui défile a rétréci par
    /// le bas. Le contenu remonte d'autant, pour que la dernière ligne
    /// visible reste entière. Rien quand la plaque s'en va.
    private func keepBottomVisible(old: PaneGeometry, new: PaneGeometry) {
        guard addUndo.event != nil, abs(old.content - new.content) < 0.5,
              let target = PaneScroll.offsetKeepingBottom(offset: old.offset, oldViewport: old.viewport,
                                                          newViewport: new.viewport, contentHeight: new.content)
        else { return }
        withAnimation(reduceMotion ? nil : Self.plateCurve) { paneScroll.scrollTo(y: target) }
    }
```

6. Debug : dans `body`, après `.task { challengeDoneToday = … }`, ajouter :

```swift
        #if DEBUG
        .task { await debugOfferUndoLater() }
        #endif
```

   et dans le bloc `#if DEBUG` existant (après `debugScroll`), ajouter :

```swift
    /// Debug : `-HBToday undolate` propose la plaque 2 s après le lancement,
    /// sur la dernière prise, pour voir le contenu remonter avec elle.
    private func debugOfferUndoLater() async {
        guard UserDefaults.standard.string(forKey: "HBToday") == "undolate",
              let event = manager.todayEvents.first else { return }
        try? await Task.sleep(for: .seconds(2))
        addUndo.offer(event, manager: manager)
    }
```

7. À la fin du fichier, après `PointBox`, ajouter :

```swift
/// Ce que la vitre lit de son défilement (spec Correctifs perso § 5).
private struct PaneGeometry: Equatable {
    var offset: Double
    var viewport: Double
    var content: Double
}
```

8. Dans l'en-tête de `init`, compléter le commentaire Debug : « `-HBToday undolate` la propose 2 s après le lancement ».

Si `ScrollPosition(edge: .top)` ne compile pas dans ce SDK, utiliser `ScrollPosition(idType: Never.self)` (même comportement : défilement initial en haut).

- [ ] **Step 6: Vérifier**

Run: BUILD iOS, LINT, LINT_NEW (aussi sur `PaneScroll.swift` et `PaneScrollTests.swift`). `TodayView.swift` reste sous 600 lignes (`wc -l`).
SIM puis :
- SHOT `-HBScreen today` → `build/t4-before.png` (aucune plaque) : noter la dernière ligne entière du journal.
- SHOT `-HBToday undolate` avec `sleep 5` → `build/t4-after.png` : la plaque est là ; la ligne qui était entière en bas de `t4-before` l'est toujours, juste au-dessus de la plaque ; l'anneau a remonté d'autant.
- SHOT `-HBToday undolate` avec `sleep 9` → `build/t4-gone.png` : plaque partie, aucune bande vide entre le contenu et les touches.
Relire les trois images. Le fondu de 14 pt doit être discret (aucune ligne entière ne s'y trouve dans `t4-after`).

- [ ] **Step 7: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/PaneScroll.swift src/HydroBar/HydroBarTests/PaneScrollTests.swift src/HydroBar/HydroBariOS/TodayView.swift
git commit -m "Plaque « Annuler » : le contenu remonte avec elle, le journal n'est plus tranché

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: Choisir la boisson sur « Maintenir pour ajouter »

Spec correctifs § 6.

**Files:**
- Modify: `src/HydroBar/HydroBarCore/TodayLayout.swift`
- Modify: `src/HydroBar/HydroBarTests/TodayLayoutTests.swift`
- Modify: `src/HydroBar/HydroBarShared/HydrationManager+TodayEdit.swift`
- Modify: `src/HydroBar/HydroBariOS/HoldToAddButton.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayEditPanel.swift`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings`

**Interfaces:**
- Consumes : `manager.holdDrink(raw:)`, `manager.visibleDrinks`, `manager.drinkName(_:)`, `DrinkBadge`, `TodayLayout.holdDrinkKey`.
- Produces :
  - `TodayLayout.holdDrinkChoices(visible: [DrinkKind], current: DrinkKind) -> [DrinkKind]`
  - `TodayLayout.holdDrinkRaw(forChoice id: String) -> String`
  - `HydrationManager.holdDrinkChoices(raw: String?) -> [DrinkKind]`

- [ ] **Step 1: Écrire les tests**

À la fin de `src/HydroBar/HydroBarTests/TodayLayoutTests.swift` :

```swift
@Test func todayLayoutHoldChoicesAddTheHiddenCurrentDrink() throws {
    // La liste du segment « Choisir la boisson » et du mode Modifier (spec
    // Correctifs perso § 6) : les visibles, plus l'actuelle si elle est masquée.
    let water = DrinkCatalog.water
    let coffee = try #require(DrinkCatalog.builtIn("coffee"))
    let tea = try #require(DrinkCatalog.builtIn("tea"))
    #expect(TodayLayout.holdDrinkChoices(visible: [water, coffee], current: coffee).map(\.id) == ["water", "coffee"])
    #expect(TodayLayout.holdDrinkChoices(visible: [water, coffee], current: tea).map(\.id) == ["water", "coffee", "tea"])
}

@Test func todayLayoutHoldChoiceOfWaterIsStoredEmpty() {
    #expect(TodayLayout.holdDrinkRaw(forChoice: DrinkCatalog.waterID) == "")
    #expect(TodayLayout.holdDrinkRaw(forChoice: "coffee") == "coffee")
}
```

- [ ] **Step 2: Lancer les tests pour les voir échouer**

Run: TEST. Expected : échec de compilation (`holdDrinkChoices`, `holdDrinkRaw(forChoice:)` inconnus).

- [ ] **Step 3: Écrire le Core et le manager**

Dans `src/HydroBar/HydroBarCore/TodayLayout.swift`, à la fin de `// MARK: - Boisson du maintien` (après `holdDrinkID`), ajouter :

```swift
    /// Les boissons proposées pour le maintien (mode Modifier et segment du
    /// bouton, spec Correctifs perso § 6) : les visibles, eau comprise, plus
    /// la boisson actuelle à la fin si elle est masquée.
    static func holdDrinkChoices(visible: [DrinkKind], current: DrinkKind) -> [DrinkKind] {
        visible.contains { $0.id == current.id } ? visible : visible + [current]
    }

    /// La valeur à écrire pour la boisson choisie : vide pour l'eau.
    static func holdDrinkRaw(forChoice id: String) -> String {
        id == DrinkCatalog.waterID ? "" : id
    }
```

Dans `src/HydroBar/HydroBarShared/HydrationManager+TodayEdit.swift`, après `holdDrink(raw:)`, ajouter :

```swift
    /// La liste du menu de la boisson du maintien (panneau et bouton).
    func holdDrinkChoices(raw: String?) -> [DrinkKind] {
        TodayLayout.holdDrinkChoices(visible: visibleDrinks, current: holdDrink(raw: raw))
    }
```

Run: TEST puis COUNT. Expected : **699** passed.

- [ ] **Step 4: Le panneau utilise la liste partagée**

Dans `src/HydroBar/HydroBariOS/TodayEditPanel.swift`, dans `holdDrinkPicker`, remplacer :

```swift
        let current = manager.holdDrink(raw: holdDrinkRaw)
        let visible = manager.visibleDrinks
        let choices = visible.contains { $0.id == current.id } ? visible : visible + [current]
```

par :

```swift
        let current = manager.holdDrink(raw: holdDrinkRaw)
        let choices = manager.holdDrinkChoices(raw: holdDrinkRaw)
```

et `set: { holdDrinkRaw = $0 == DrinkCatalog.waterID ? "" : $0 }` par `set: { holdDrinkRaw = TodayLayout.holdDrinkRaw(forChoice: $0) }`.

- [ ] **Step 5: Le segment du bouton**

Dans `src/HydroBar/HydroBariOS/HoldToAddButton.swift` :

1. En-tête : après le paragraphe sur la boisson du geste, ajouter :

```swift
//  Un segment à droite (pastille de la boisson et chevron) ouvre le menu
//  « Choisir la boisson » (spec Correctifs perso § 6) : la même liste que
//  le mode Modifier, le même réglage local. Le geste de maintien ne couvre
//  que la zone du libellé : toucher le segment n'ajoute rien.
```

2. Après `@Environment(\.accessibilityReduceMotion) private var reduceMotion`, ajouter :

```swift
    /// Le segment « Choisir la boisson » et sa pastille suivent Dynamic Type.
    @ScaledMetric(relativeTo: .headline) private var segmentWidth: CGFloat = 58
    @ScaledMetric(relativeTo: .headline) private var badgeSize: CGFloat = 22
```

3. Remplacer tout `var body: some View { … }` par :

```swift
    var body: some View {
        let fill = min(manager.holdTotalMl / HoldToAdd.fullFillMl, 1)
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        HStack(spacing: 0) {
            holdArea
            // Filet entre le maintien et le choix de la boisson.
            Rectangle()
                .fill(Color.white.opacity(0.25))
                .frame(width: 1)
                .padding(.vertical, 12)
                .accessibilityHidden(true)
            drinkMenu
        }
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
        // du site en 0,2 s). L'animation ne porte que sur l'échelle.
        .animation(reduceMotion ? nil : Brand.uiCurve(0.2)) {
            $0.scaleEffect(isHolding ? 0.97 : 1)
        }
        .gatedSensoryFeedback(.increase, trigger: steps)
        .gatedSensoryFeedback(.selection, trigger: holdDrinkRaw)
        .onChange(of: isHolding) { onHoldChange(isHolding) }
        .onDisappear { stop() }
        // En arrière-plan, le geste peut ne jamais se terminer : on referme la prise.
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { stop() }
        }
    }

    /// La zone du maintien : le libellé, le geste et l'action VoiceOver.
    private var holdArea: some View {
        // Le libellé porte la taille : le bouton grandit avec Dynamic Type.
        Text(verbatim: label)
            .font(BrandFonts.text(18, weight: .bold, relativeTo: .headline))
            .foregroundStyle(.white)
            .monospacedDigit()
            .multilineTextAlignment(.center)
            .padding(.vertical, 14)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in if !isHolding { start() } }
                    .onEnded { _ in stop() }
            )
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
    }

    /// Le segment « Choisir la boisson » : pastille de la boisson du maintien
    /// et chevron ; le menu système coche la boisson actuelle.
    private var drinkMenu: some View {
        let current = drink
        return Menu {
            Picker(selection: Binding(get: { current.id },
                                      set: { holdDrinkRaw = TodayLayout.holdDrinkRaw(forChoice: $0) })) {
                ForEach(manager.holdDrinkChoices(raw: holdDrinkRaw)) { choice in
                    // DrinkBadge ne se dessine pas dans un menu système.
                    Label(manager.drinkName(choice), systemImage: choice.symbol).tag(choice.id)
                }
            } label: {
                Text("Choose the Drink", comment: "Hold to Add: the drink menu on the button (title and VoiceOver label)")
            }
        } label: {
            HStack(spacing: 3) {
                DrinkBadge(drink: current, diameter: badgeSize)
                Image(systemName: "chevron.down")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.85))
            }
            .frame(width: segmentWidth)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        // Pendant un maintien, la boisson ne change pas.
        .disabled(isHolding)
        .accessibilityLabel(Text("Choose the Drink", comment: "Hold to Add: the drink menu on the button (title and VoiceOver label)"))
        .accessibilityValue(Text(verbatim: manager.drinkName(current)))
    }
```

`start()`, `stop()` et `label` ne changent pas. `TodayView` ne change pas : `.allowsHitTesting(!isEditing)` et `.opacity` couvrent déjà le segment en mode Modifier.

- [ ] **Step 6: Chaîne**

Écrire `build/strings-t5.json` :

```json
[
  {"key": "Choose the Drink", "comment": "Hold to Add: the drink menu on the button (title and VoiceOver label)",
   "de": "Getränk wählen", "es": "Elegir la bebida", "fr": "Choisir la boisson",
   "it": "Scegli la bevanda", "ja": "飲み物を選ぶ", "nl": "Kies het drankje",
   "pt": "Escolher a bebida", "zh-Hans": "选择饮品"}
]
```

Puis ADD_STRINGS et STRINGS_FIX.

- [ ] **Step 7: Vérifier**

Run: TEST + COUNT (**699**), GARDES, BUILD iOS, LINT, LINT_NEW, STRINGS.
SIM puis :
- SHOT `-HBScreen today -AppleLanguages '(fr)'` → `build/t5-water.png` : « Maintenir pour ajouter » à gauche, filet, goutte sur disque bleu sombre et chevron à droite ; libellé sur une ligne.
- `xcrun simctl spawn $DEV defaults write com.adxcool.HydroBar holdDrinkID -string coffee`, SHOT `-HBScreen today -AppleLanguages '(fr)'` → `build/t5-coffee.png` : « Maintenir pour ajouter · Café », pastille café dans le segment. Puis `xcrun simctl spawn $DEV defaults delete com.adxcool.HydroBar holdDrinkID`.
- SIZE `accessibility-medium`, SHOT `-HBScreen today -AppleLanguages '(fr)'` → `build/t5-ax.png` : le libellé passe sur deux lignes, le segment reste à droite sur toute la hauteur. SIZE `large`.
Relire chaque image. Le menu et l'absence d'ajout au toucher du segment se vérifient sur l'appareil (§ 11).

- [ ] **Step 8: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/TodayLayout.swift src/HydroBar/HydroBarTests/TodayLayoutTests.swift src/HydroBar/HydroBarShared/HydrationManager+TodayEdit.swift src/HydroBar/HydroBariOS/HoldToAddButton.swift src/HydroBar/HydroBariOS/TodayEditPanel.swift src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "« Maintenir pour ajouter » : choisir la boisson depuis le bouton

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 6: La carte « boisson oubliée » en une surface et en grille

Spec correctifs § 1.

**Files:**
- Modify: `src/HydroBar/HydroBarUI/PastDrinkForm.swift` (corps iPhone seulement)
- Modify: `src/HydroBar/HydroBariOS/DrinkSheetParts.swift` (`PastDrinkSection`)

**Interfaces:**
- Consumes : `DrinkChipRow`, `allowedDates`, `dateComponents`, `add()`, `pill(_:fill:)` (existants), `Brand.inset`.
- Produces : rien de nouveau ; la signature de `PastDrinkForm` ne change pas.

- [ ] **Step 1: Une seule surface**

Dans `src/HydroBar/HydroBariOS/DrinkSheetParts.swift`, dans `PastDrinkSection.body`, remplacer :

```swift
                .padding(4)
                .glassPane(.dark, cornerRadius: 18)
```

par :

```swift
                // Une seule surface, sans seconde vitre dans celle du journal
                // (spec Correctifs perso § 1) : le puits plat du panneau du
                // mode Modifier, la même marge de 14 pt sur les quatre côtés.
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Brand.inset))
```

- [ ] **Step 2: La grille du formulaire (iPhone)**

Dans `src/HydroBar/HydroBarUI/PastDrinkForm.swift`, remplacer tout ce qui va de `#if os(iOS)` jusqu'à la fin de `pill(_:fill:)` (exclu le `#else`) par :

```swift
    #if os(iOS)
    @ScaledMetric(relativeTo: .body) private var amountFieldWidth: CGFloat = 84
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// À partir de xxLarge, les pastilles de date et d'heure ne tiennent plus
    /// à côté de leur libellé : chaque libellé passe au-dessus de sa commande.
    private var stacksFields: Bool { dynamicTypeSize >= .xxLarge }

    /// iPhone : l'habillage du site, en grille libellés / commandes (spec
    /// Correctifs perso § 1) ; la surface est posée par `PastDrinkSection`.
    /// Les champs, les liaisons et `add()` sont ceux du Mac.
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            DrinkChipRow(manager: manager, selectedID: $drinkID)

            if stacksFields {
                VStack(alignment: .leading, spacing: 6) {
                    fieldLabel(whenTitle)
                    datePicker
                    fieldLabel(amountTitle)
                        .padding(.top, 6)
                    amountField
                }
            } else {
                // La date et la quantité commencent sur le même bord.
                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 12) {
                    GridRow {
                        fieldLabel(whenTitle)
                        datePicker
                    }
                    GridRow {
                        fieldLabel(amountTitle)
                        amountField
                    }
                }
            }

            if isInvalid {
                Text(String(format: String(localized: "Between %@ and %@",
                                           comment: "Validation hint for a numeric field; %@ are the bounds"),
                            manager.displayValue(for: HydrationLimits.single.lowerBound),
                            manager.displayValue(for: HydrationLimits.single.upperBound)))
                    .font(BrandFonts.text(13, relativeTo: .footnote))
                    .foregroundStyle(Color.orange)
            }

            HStack(spacing: 10) {
                Spacer(minLength: 0)
                Button { onDone() } label: {
                    pill(String(localized: "Cancel", comment: "Cancel button"), fill: Brand.pillFill)
                }
                .buttonStyle(PressableStyle())
                Button(action: add) {
                    pill(String(localized: "Add", comment: "Past drink form: confirm"), fill: Brand.action)
                }
                .buttonStyle(PressableStyle())
                .keyboardShortcut(.defaultAction)
            }
        }
        .onAppear {
            let preset = manager.quickPresets.first?.ml ?? 250
            amountText = NumberInput.fieldText(manager.selectedUnit.fromMl(preset),
                                               fractionDigits: manager.selectedUnit.inputFractionDigits)
        }
    }

    private var whenTitle: Text { Text("When", comment: "Past drink form: date and time") }
    private var amountTitle: Text { Text("Amount", comment: "Past drink form: amount") }

    /// Libellé de la colonne de gauche ; VoiceOver lit celui de la commande.
    private func fieldLabel(_ title: Text) -> some View {
        title
            .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
            .foregroundStyle(Brand.labelOnDark2)
            .accessibilityHidden(true)
    }

    /// Les pastilles de date et d'heure, sans libellé visible (« Quand » pour VoiceOver).
    private var datePicker: some View {
        DatePicker(selection: $date, in: allowedDates, displayedComponents: dateComponents) {
            whenTitle
        }
        .datePickerStyle(.compact)
        .labelsHidden()
        .fixedSize()
    }

    private var amountField: some View {
        HStack(spacing: 10) {
            TextField("", text: $amountText)
                .textFieldStyle(.plain)
                .keyboardType(.decimalPad)
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                .monospacedDigit()
                .foregroundStyle(Brand.labelOnDark)
                .multilineTextAlignment(.trailing)
                .padding(.horizontal, 12)
                .frame(width: amountFieldWidth, height: 44)
                // Puits du champ, à 10 % : seul de son espèce, pas de jeton.
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.white.opacity(0.10)))
                // Le pavé décimal n'a pas de touche Entrée : pas d'onSubmit,
                // le bouton OK du clavier vient de KeyboardDoneToolbar
                // (posé sur la liste du journal).
                .accessibilityLabel(amountTitle)
            Text(verbatim: manager.selectedUnit.symbol)
                .font(BrandFonts.text(16, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark2)
        }
    }

    private func pill(_ title: String, fill: Color) -> some View {
        Text(verbatim: title)
            .font(BrandFonts.text(16, weight: .bold, relativeTo: .subheadline))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 20)
            .frame(minHeight: 44)
            .background(Capsule().fill(fill))
            .contentShape(Capsule())
    }
```

Le corps Mac (`#else … #endif`) et `add()` ne changent pas : vérifier par `git diff` qu'aucune ligne entre `#else` et `#endif` n'a bougé.

- [ ] **Step 3: Vérifier**

Run: TEST + COUNT (**699**), BUILD iOS, BUILD App Store Mac, LINT, LINT_NEW.
SIM puis :
- SHOT `-HBScreen log -HBLog form -AppleLanguages '(fr)'` → `build/t6-form.png` : une seule surface (puits plat, sans liseré ni ombre) ; « Quand » et « Quantité » à gauche ; pastilles de date et champ de quantité sur le même bord ; marges égales à gauche et à droite ; « Ajouter » ne touche pas le bord.
- SIZE `extra-extra-large`, même SHOT → `build/t6-form-xxl.png` : libellés au-dessus des commandes, rien ne déborde. SIZE `large`.
- SHOT `-HBDayDetail -1 -AppleLanguages '(fr)'` → `build/t6-day.png` : la feuille du détail d'un jour s'ouvre, « Ajouter une boisson oubliée… » en bas, sans régression (le formulaire ouvert y est contrôlé sur l'appareil, § 11).
Relire chaque image.

- [ ] **Step 4: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarUI/PastDrinkForm.swift src/HydroBar/HydroBariOS/DrinkSheetParts.swift
git commit -m "Boisson oubliée : une seule surface, libellés et champs en grille

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 7: Recette sur l'appareil et vérification finale

**Files:**
- Modify: `docs/TESTFLIGHT_IOS.md`

**Interfaces:** Consumes : tout ce qui précède. Produces : § 11 de la recette.

- [ ] **Step 1: § 11 de la recette**

Dans `docs/TESTFLIGHT_IOS.md`, avant « ## Arguments de lancement de débogage », ajouter :

```markdown
## 11. Correctifs de la personnalisation (spec 2026-12-16)

Spec : `docs/superpowers/specs/2026-12-16-perso-correctifs-design.md`. Aucune
étape manuelle côté Apple. À contrôler sur l'iPhone (et le Mac pour l'ordre des
touches) :

- **Boisson oubliée** : dans le Journal du jour, « Ajouter une boisson
  oubliée… » ouvre une seule surface (plus de carte dans la carte) ; « Quand »
  et « Quantité » en colonne de gauche, pastilles de date et champ de quantité
  alignés sur le même bord ; marges égales à gauche et à droite ; ni l'heure ni
  « Ajouter » ne touchent le bord. Aux grandes tailles de texte, les libellés
  passent au-dessus des champs. Même contrôle dans le détail d'un jour passé.
  Sur le Mac, le formulaire du journal n'a pas changé.
- **Réordonner les touches** : en mode Modifier, maintenir une touche puis la
  déposer sur une autre : elle prend sa place, les autres glissent ; la touche
  survolée a un liseré bleu ; un tic confirme. Toucher une touche ouvre toujours
  son éditeur. Dans l'éditeur, « Déplacer à gauche » et « Déplacer à droite »
  (grisés en bout de liste) ; le titre « Touche n » suit ; une quantité tapée
  juste avant de déplacer reste sur la bonne touche. Avec 5 ou 6 touches, « à
  droite » de la dernière du haut l'envoie en bas. Hors mode Modifier, l'appui
  long ouvre toujours le menu des boissons.
- **VoiceOver** : en mode Modifier, sur une touche, le rotor Actions propose
  « Déplacer à gauche » / « Déplacer à droite » (pas en bout de liste).
- **L'ordre voyage** : après un déplacement, le Mac (popover, menu de la barre,
  raccourcis ⌃⌥1…) montre le nouvel ordre ; le widget (« Touches de l'app »)
  aussi ; les notifications proposent les 3 premières dans le nouvel ordre.
  Toucher un bouton d'une notification reçue **avant** le déplacement : noter
  quelle quantité est ajoutée.
- **En-tête du mode Modifier** : « Modifier » et la date dessous, sans « … », de
  la plus petite taille de texte à la plus grande (Réglages › Accessibilité ›
  Affichage et taille du texte). Aux tailles d'accessibilité, chaque ligne du
  panneau montre le nom en entier, l'interrupteur et les flèches dessous.
- **Pastilles** : toutes les touches ont une pastille (goutte bleue pour l'eau),
  de la même taille ; touches de même hauteur, flash bleu lisible.
- **Plaque « Annuler »** : faire défiler pour que des lignes du journal soient
  en bas de l'écran, toucher une touche : le contenu remonte avec la plaque, la
  dernière ligne reste entière au-dessus d'elle ; à la disparition, rien ne
  saute. Avec « Réduire les animations » : mêmes positions, sans animation. Le
  bas du défilement s'estompe légèrement au lieu d'être coupé net. Sur l'écran
  vert « objectif atteint » aussi.
- **Choisir la boisson** : le segment à droite de « Maintenir pour ajouter »
  (pastille + chevron) ouvre « Choisir la boisson », la boisson actuelle
  cochée ; choisir Thé : le libellé devient « Maintenir pour ajouter · Thé » et
  le maintien ajoute du thé. Toucher ou glisser sur le segment n'ajoute jamais
  rien. Pendant un maintien, le segment est inactif. Mode Modifier : bouton et
  segment grisés. VoiceOver : « Choisir la boisson, Thé ». Le choix se retrouve
  dans le panneau du mode Modifier (et inversement).
- **Dynamic Type** (tailles d'accessibilité) : segment du maintien, éditeur de
  touche avec les boutons de déplacement, formulaire de boisson oubliée.
```

Et dans la liste « Arguments de lancement de débogage », remplacer l'entrée `-HBToday undo|edit|editkey` par :

```markdown
- `-HBToday undo|undolate|edit|editkey` : sur Aujourd'hui, `undo` montre la plaque « Annuler »
  sur la dernière prise du jour, `undolate` la propose 2 s après le lancement (le
  contenu remonte avec elle), `edit` ouvre le mode Modifier, `editkey` ouvre le
  mode Modifier avec l'éditeur de la première touche ;
```

- [ ] **Step 2: Vérification finale**

Run: TEST + COUNT (**699** passed, 0 failed), GARDES, BUILD iOS, BUILD App Store Mac, LINT (vide), STRINGS (vide).
`git status --short` : seul `docs/TESTFLIGHT_IOS.md` est modifié ; ni `build/` ni `.superpowers/`.

- [ ] **Step 3: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add docs/TESTFLIGHT_IOS.md
git commit -m "Recette : correctifs de la personnalisation (§ 11)

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

## Décisions prises pendant la rédaction du plan

- **Ordre des tâches** : la logique des déplacements (Task 1) précède l'interface (Task 2) ; les pastilles (Task 3) passent après le glisser-déposer, car les deux touchent `PresetKeyRows` (la Task 3 y retire `hasTypedKey`). Les Tasks 4, 5 et 6 sont indépendantes entre elles.
- **Plaque « Annuler »** : la compensation lit `onScrollGeometryChange` et écrit `ScrollPosition.scrollTo(y:)` (iOS 18), gardée par « plaque visible » et « hauteur du contenu inchangée » : l'entrée en mode Modifier (qui retire d'abord la plaque), un journal qui grandit ou Dynamic Type ne déclenchent rien. `defaultScrollAnchor(.bottom, for: .sizeChanges)` a été écarté : il ancrerait aussi en bas les changements de contenu (mode Modifier, nouvelles plaques de bonus).
- **Fondu de 14 pt** au bas du défilement, toujours actif (pas seulement avec la plaque) : le bord reste le même, sans saut à l'apparition de la plaque.
- **`-HBToday undolate`** : nécessaire pour voir la compensation au simulateur (`-HBToday undo` montre la plaque dès le premier affichage, sans changement de taille).
- **Glisser-déposer** : jeton texte (`String` est `Transferable`), dépôt sur la touche cible seulement, un seul enregistrement de `quickPresets` (donc une seule écriture synchronisée) ; pas de réorganisation en direct pendant le survol.
- **Titre « Modifier »** : clé `today.editTitle` avec `defaultValue` et valeur `en` écrite à la main dans le catalogue ; le commentaire de la clé « Edit Today » (« … and the button that opens it ») reste exact pour le bouton.
- **Formulaire** : seuil `.xxLarge` estimé d'après la capture du simulateur (date + heure ≈ 193 pt pour ≈ 224 pt de colonne à la taille par défaut) ; à confirmer en recette.
- **Compte de tests** : +6 (touches), +4 (`PaneScroll`), +2 (boisson du maintien) = 699.
