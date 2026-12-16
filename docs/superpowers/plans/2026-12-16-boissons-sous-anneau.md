# HydroBar : « Boissons du jour » sous l'anneau, une plaque à la fois — plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Sur l'écran Aujourd'hui de l'iPhone, montrer sous l'anneau une ligne « Boissons du jour » (pastille et part comptée de chaque boisson, l'eau d'abord) les jours où une autre boisson que l'eau a été bue, en bloc masquable du mode Modifier ; et n'afficher qu'une seule plaque ponctuelle à la fois (objectif adaptatif avant touche suggérée), les autres attendant leur tour.

**Architecture:**
- **`HydroBarCore/` (pur, testé).** `TodayDrinks.swift` (nouveau) : `TodayDrinks.parts(of:)`. `TodayPlates.swift` (nouveau) : `TodayPlate`, `TodayPlates.shown(current:candidates:)`. `TodayLayout.swift` : bloc `TodayBlock.drinks`, en tête de l'ordre par défaut.
- **`HydroBariOS/`.** `TodayDrinksRow.swift` (nouveau) : la ligne. `TodayView` : bloc `.drinks`, plaque montrée en état, plaques conditionnées. `TodayView+Pane` : candidates et mise à jour de la plaque montrée. `TodayEditPanel` : nom, symbole et note du bloc.
- **`HydroBarShared/`.** `HydrationManager+Features.swift` : `-HBSuggestion on` (Debug). `HydrationManager.swift` n'est pas touché.

**Tech Stack:** Swift 5 (`SWIFT_VERSION = 5.0`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`), SwiftUI (iOS 18 : `ViewThatFits`, `Layout`, `onChange(of:initial:)`), Swift Testing, SwiftLint.

**Spec:** `docs/superpowers/specs/2026-12-16-boissons-sous-anneau-design.md` (citée « spec boissons »). La lire en entier avant la Task 1.

## Global Constraints

- **Branche.** Tout se fait sur `aedhx/ios-sensations`, dans le worktree `/Users/antoinedx/orca/workspaces/HydroBar/damselfish`. Ne jamais faire `cd` vers un autre checkout. Avant **chaque** commit, `git branch --show-current` doit afficher `aedhx/ios-sensations`. Sinon, s'arrêter et le signaler.
- **Git.** Ne jamais committer `.superpowers/` ni `build/`. Ne jamais pousser. Ne jamais utiliser `git stash` nu ; pour mettre du travail de côté : un commit WIP temporaire.
- **Cibles de déploiement.** iOS 18.0 et macOS 15.1, Xcode 27. Toute API, tout symbole SF doit exister sur ces versions (`cup.and.saucer.fill`, `ellipsis`, `chevron.right` : oui).
- **Périmètre.** iPhone. Le Mac (popover, fenêtres) et le widget ne changent pas ; l'anneau ne change pas (une seule teinte, `ringColors` non utilisé ici). Ne pas toucher `HydrationManager.swift`.
- **Core pur.** `HydroBarCore/*.swift` n'importe que `Foundation`, `Combine`, `UserNotifications` et `os`. Toute logique pure va dans le Core, avec ses tests. GARDES doit passer.
- **Projet Xcode.** Dossiers synchronisés : un fichier créé dans un dossier existant entre dans ses cibles sans modifier le projet. Ne **jamais** éditer `project.pbxproj`. Membres : `HydroBarCore`, `HydroBarUI`, `HydroBarShared` → app Mac et app iPhone ; `HydroBariOS` → app iPhone ; `HydroBarBrand` → iPhone et widget iPhone, jamais le Mac (dans `HydroBarUI`, tout code iPhone est sous `#if os(iOS)`).
- **Tests.** Swift Testing (`import Testing`, `@Test func …` libres, sans suite), dans l'app Mac hôte (`@testable import HydroBar`), dont le domaine UserDefaults est **le vrai domaine d'Antoine** : aucun test n'écrit dans `UserDefaults.standard`. Les noms de fonctions de test sont globaux au module : préfixes `todayDrinks…`, `todayPlates…`, `todayLayout…`. Lancer un seul fichier de tests exécute 0 test dans cet Xcode : utiliser TEST, ou UN TEST.
- **Somme des prises.** Le test de garde `noCodeSumsTheVolumeOutsideIntakeLog` refuse toute somme de `amountMl` hors d'`IntakeLog.swift` : ne sommer que des `hydratedMl` (ou `totalHydratedMl`).
- **Compte de tests.** Départ : **703** tests verts. Arrivée : **712** (+4 Task 1, +4 Task 2, +1 Task 3). Chaque tâche indique le compte attendu.
- **Lint.** Aucune erreur SwiftLint, aucun nouvel avertissement. `file_length` avertit à 600 lignes (`TodayView.swift` en a 551 au départ, environ 570 à l'arrivée : la logique des plaques va dans `TodayView+Pane.swift`) ; `line_length` à 160 ; `function_body_length` à 80 ; `nesting` : 2 niveaux de types.
- **Chaînes.** Toute chaîne visible ou lue par VoiceOver entre, **dans la tâche qui la crée**, dans `src/HydroBar/HydroBarShared/Localizable.xcstrings` avec ses 8 traductions (de, es, fr, it, ja, nl, pt, zh-Hans), par ADD_STRINGS puis STRINGS_FIX. Français : **vouvoiement**, espace fine insécable U+202F avant `;` `:` `?` `!` `%`. Allemand, espagnol, italien, néerlandais : **tutoiement** ; portugais (brésilien, comme le catalogue) : « você ». Réutiliser une clé existante quand le sens est le même : `"Others"` (« Autres »), **avec son commentaire exact** (« Monthly recap drinks line: the drinks beyond the first three »). Une clé utilisée à deux endroits porte le même commentaire aux deux.
- **Apparence iPhone.** Identité du site : `BrandFonts` avec `relativeTo:` (Dynamic Type), `Brand.*`, `PressableStyle`. « Réduire les animations » respecté partout. Toute cible tactile ≥ 44 pt. Aucune information par la seule couleur.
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

# COUNT — compte du dernier lancement (703 au départ)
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

# SHOT — lance l'app en français avec des arguments et capture l'écran (relire l'image avec l'outil Read)
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo -AppleLanguages "(fr)" -AppleLocale fr_FR <arguments> && sleep 6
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

- **Lanceurs Debug existants :** `-HBScreen today|log|stats|settings|onboarding`, `-HBLog form|undo|reset`, `-HBDrinks demo|year`, `-HBSync off`, `-HBToday undo|undolate|edit|editkey`, `-HBTodayAnchor log|end`, `-HBBonus workout|heat`. Ce plan ajoute `-HBSuggestion on` (Task 4). Les réglages locaux se forcent au simulateur par `xcrun simctl spawn $DEV defaults write com.adxcool.HydroBar <clé> -string '<valeur>'` (par exemple `todayLayout`), à retirer ensuite par `defaults delete`. `-HBDrinks demo` donne aujourd'hui cinq prises : eau (500 + 250 ml), eau gazeuse 330 ml, thé 250 ml, jus 330 ml, soit quatre boissons (les heures dépendent de l'heure de la capture).

## File Structure

| Fichier | Rôle | Tâche |
|---|---|---|
| `src/HydroBar/HydroBarCore/TodayDrinks.swift` (nouveau) | `TodayDrinks.Part`, `TodayDrinks.maxSegments`, `TodayDrinks.parts(of:)` | 1 |
| `src/HydroBar/HydroBarTests/TodayDrinksTests.swift` (nouveau) | 4 tests | 1 |
| `src/HydroBar/HydroBarCore/TodayPlates.swift` (nouveau) | `TodayPlate`, `TodayPlates.shown(current:candidates:)` | 2 |
| `src/HydroBar/HydroBarTests/TodayPlatesTests.swift` (nouveau) | 4 tests | 2 |
| `src/HydroBar/HydroBarCore/TodayLayout.swift` (modifié) | `TodayBlock.drinks`, en tête de l'ordre par défaut | 3 |
| `src/HydroBar/HydroBarTests/TodayLayoutTests.swift` (modifié) | Attentes à 4 blocs, 1 test de plus | 3 |
| `src/HydroBar/HydroBariOS/TodayDrinksRow.swift` (nouveau) | La ligne « Boissons du jour » | 3 |
| `src/HydroBar/HydroBariOS/TodayView.swift` (modifié) | Bloc `.drinks` (T3) ; plaque montrée, plaques conditionnées (T4) | 3, 4 |
| `src/HydroBar/HydroBariOS/TodayEditPanel.swift` (modifié) | Nom, symbole et note du bloc | 3 |
| `src/HydroBar/HydroBariOS/TodayView+Pane.swift` (modifié) | `plateCandidates`, `updateShownPlate(fresh:)` | 4 |
| `src/HydroBar/HydroBarShared/HydrationManager+Features.swift` (modifié) | `-HBSuggestion on` (Debug) | 4 |
| `src/HydroBar/HydroBarShared/Localizable.xcstrings` (modifié) | `Today's Drinks`, l'indice VoiceOver, la note du mode Modifier | 3 |
| `docs/TESTFLIGHT_IOS.md` (modifié) | § 12 et `-HBSuggestion on` | 5 |

---

### Task 1: Parts comptées du jour (Core)

Spec boissons § 2 (logique, ordre, plafond).

**Files:**
- Create: `src/HydroBar/HydroBarCore/TodayDrinks.swift`
- Create: `src/HydroBar/HydroBarTests/TodayDrinksTests.swift`

**Interfaces:**
- Consumes: `IntakeEvent` (`drinkID`, `hydratedMl`), `Sequence<IntakeEvent>.totalHydratedMl`, `DrinkCatalog.waterID`.
- Produces :
  - `enum TodayDrinks { struct Part: Equatable, Identifiable { let drinkID: String?; let hydratedMl: Double; var id: String } }` (`drinkID` vaut `"water"` pour l'eau, `nil` pour « Autres »)
  - `static let TodayDrinks.maxSegments = 4`
  - `static func TodayDrinks.parts(of events: [IntakeEvent]) -> [TodayDrinks.Part]`

- [ ] **Step 1: Écrire les tests**

Créer `src/HydroBar/HydroBarTests/TodayDrinksTests.swift` :

```swift
//
//  TodayDrinksTests.swift
//  HydroBarTests
//
//  La ligne « Boissons du jour » sous l'anneau (spec Boissons sous
//  l'anneau § 2) : apparition, ordre, plafond, somme de la légende.
//

import Testing
import Foundation
@testable import HydroBar

/// Une prise du jour. Coefficients exacts en binaire (0,5, 0,75) : les
/// parts se comparent sans tolérance.
private func todayDrinksEvent(_ ml: Double, _ drinkID: String? = nil, factor: Double? = nil,
                              isAggregate: Bool = false) -> IntakeEvent {
    IntakeEvent(date: Date(timeIntervalSince1970: 1_800_000_000), amountMl: ml, isAggregate: isAggregate,
                drinkID: drinkID, factor: factor)
}

@Test func todayDrinksStaysHiddenOnAWaterOnlyDay() {
    #expect(TodayDrinks.parts(of: []).isEmpty)
    #expect(TodayDrinks.parts(of: [todayDrinksEvent(250), todayDrinksEvent(500)]).isEmpty)
    // Une prise écrite avec l'identifiant de l'eau (fichier importé) reste de l'eau.
    #expect(TodayDrinks.parts(of: [todayDrinksEvent(250, DrinkCatalog.waterID)]).isEmpty)
}

@Test func todayDrinksPutsWaterFirstThenTheCountedParts() {
    let events = [todayDrinksEvent(100), todayDrinksEvent(500, "coffee", factor: 0.75),
                  todayDrinksEvent(300, "tea", factor: 0.5), todayDrinksEvent(200, "sparkling")]
    let parts = TodayDrinks.parts(of: events)
    // L'eau d'abord, même plus petite ; puis les parts comptées (375, 200,
    // 150), pas les volumes bus (500, 300, 200).
    #expect(parts.map(\.drinkID) == ["water", "coffee", "sparkling", "tea"])
    #expect(parts.map(\.hydratedMl) == [100, 375, 200, 150])
}

@Test func todayDrinksGroupsTheRestIntoOthersBeyondFour() {
    let four = [todayDrinksEvent(300), todayDrinksEvent(400, "coffee"), todayDrinksEvent(200, "tea"),
                todayDrinksEvent(200, "juice")]
    // Égalité : par identifiant (« juice » avant « tea »). Quatre boissons :
    // toutes montrées, jamais d'« Autres » pour une seule.
    #expect(TodayDrinks.parts(of: four).map(\.drinkID) == ["water", "coffee", "juice", "tea"])
    let parts = TodayDrinks.parts(of: four + [todayDrinksEvent(100, "soda")])
    #expect(parts.count == TodayDrinks.maxSegments)
    #expect(parts.map(\.drinkID) == ["water", "coffee", "juice", nil])
    #expect(parts.last?.hydratedMl == 300)
}

@Test func todayDrinksSumToTheRingTotal() {
    // La légende de l'anneau additionne les parts comptées de toutes les
    // prises du jour : total repris de la v1 et boisson inconnue compris.
    let events = [todayDrinksEvent(400, isAggregate: true), todayDrinksEvent(250),
                  todayDrinksEvent(500, "coffee", factor: 0.75), todayDrinksEvent(330, "future-drink", factor: 0.5),
                  todayDrinksEvent(250, "tea", factor: 0.5), todayDrinksEvent(330, "juice", factor: 0.75),
                  todayDrinksEvent(200, "soda", factor: 0.5)]
    let parts = TodayDrinks.parts(of: events)
    #expect(parts.count == TodayDrinks.maxSegments)
    #expect(parts.first == TodayDrinks.Part(drinkID: DrinkCatalog.waterID, hydratedMl: 650))
    #expect(parts.map(\.hydratedMl).reduce(0, +) == events.totalHydratedMl)
}
```

- [ ] **Step 2: Lancer les tests pour les voir échouer**

Run: TEST. Expected : échec de compilation (`TodayDrinks` inconnu).

- [ ] **Step 3: Écrire l'implémentation**

Créer `src/HydroBar/HydroBarCore/TodayDrinks.swift` :

```swift
//
//  TodayDrinks.swift
//  HydroBarCore
//
//  La ligne « Boissons du jour » sous l'anneau de l'iPhone (spec Boissons
//  sous l'anneau § 2) : la part comptée de chaque boisson du jour, l'eau
//  d'abord, puis de la plus grande part à la plus petite. Les parts somment
//  au total de l'anneau (`currentMl`, hors maintien en cours) : la ligne
//  explique la légende « 1,8 L / 2 L ». Pur.
//

import Foundation

enum TodayDrinks {
    struct Part: Equatable, Identifiable {
        /// La boisson (`"water"` pour l'eau) ; `nil` : « Autres », la somme
        /// des boissons au-delà des trois premières.
        let drinkID: String?
        /// Part comptée, celle de l'anneau et de sa légende. Jamais le volume bu.
        let hydratedMl: Double

        var id: String { drinkID ?? "" }
    }

    /// Segments affichés au plus : jusqu'à 4 boissons, toutes ; au-delà, les
    /// 3 premières puis « Autres ». Jamais d'« Autres » pour une seule boisson.
    static let maxSegments = 4

    /// Les parts du jour, ordonnées. Vide si seule l'eau a été bue, ou rien :
    /// la ligne ne s'affiche pas (même règle que la carte « Boissons »).
    static func parts(of events: [IntakeEvent]) -> [Part] {
        guard events.contains(where: { $0.drinkID != nil && $0.drinkID != DrinkCatalog.waterID }) else { return [] }
        let ranked = Dictionary(grouping: events) { $0.drinkID ?? DrinkCatalog.waterID }
            .mapValues(\.totalHydratedMl)
            .sorted { lhs, rhs in
                let (leftIsWater, rightIsWater) = (lhs.key == DrinkCatalog.waterID, rhs.key == DrinkCatalog.waterID)
                if leftIsWater != rightIsWater { return leftIsWater }
                // La plus grande part d'abord ; à égalité, par identifiant (ordre stable).
                return (lhs.value, rhs.key) > (rhs.value, lhs.key)
            }
            .map { Part(drinkID: $0.key, hydratedMl: $0.value) }
        guard ranked.count > maxSegments else { return ranked }
        let others = ranked.dropFirst(maxSegments - 1).map(\.hydratedMl).reduce(0, +)
        return Array(ranked.prefix(maxSegments - 1)) + [Part(drinkID: nil, hydratedMl: others)]
    }
}
```

- [ ] **Step 4: Lancer les tests**

Run: TEST puis COUNT. Expected : TEST SUCCEEDED, **707** passed, 0 failed.

- [ ] **Step 5: GARDES, BUILD iOS, LINT, LINT_NEW**

LINT_NEW sur les deux fichiers nouveaux (non suivis). Expected : gardes OK, BUILD SUCCEEDED, aucune sortie de lint.

- [ ] **Step 6: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/TodayDrinks.swift src/HydroBar/HydroBarTests/TodayDrinksTests.swift
git commit -m "Boissons du jour : parts comptées, l'eau d'abord, « Autres » au-delà de quatre

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Une seule plaque à la fois (Core)

Spec boissons § 4 (priorité, stabilité).

**Files:**
- Create: `src/HydroBar/HydroBarCore/TodayPlates.swift`
- Create: `src/HydroBar/HydroBarTests/TodayPlatesTests.swift`

**Interfaces:**
- Consumes: rien.
- Produces :
  - `enum TodayPlate: String, CaseIterable { case goalBonus, presetSuggestion }` (l'ordre des cas est la priorité)
  - `static func TodayPlates.shown(current: TodayPlate?, candidates: Set<TodayPlate>) -> TodayPlate?`

- [ ] **Step 1: Écrire les tests**

Créer `src/HydroBar/HydroBarTests/TodayPlatesTests.swift` :

```swift
//
//  TodayPlatesTests.swift
//  HydroBarTests
//
//  Une seule plaque ponctuelle à la fois sur Aujourd'hui (spec Boissons
//  sous l'anneau § 4) : priorité, stabilité, relais.
//

import Testing
@testable import HydroBar

@Test func todayPlatesPriorityIsTheOrderOfTheCases() {
    // L'objectif adaptatif est lié à l'heure ; la touche suggérée peut attendre.
    // Une plaque nouvelle (rappel du « pourquoi »…) s'insère à son rang ici.
    #expect(TodayPlate.allCases == [.goalBonus, .presetSuggestion])
}

@Test func todayPlatesShowsTheFirstWaitingPlate() {
    #expect(TodayPlates.shown(current: nil, candidates: [.presetSuggestion, .goalBonus]) == .goalBonus)
    #expect(TodayPlates.shown(current: nil, candidates: [.presetSuggestion]) == .presetSuggestion)
    #expect(TodayPlates.shown(current: nil, candidates: []) == nil)
}

@Test func todayPlatesKeepsThePlateOnScreen() {
    // Une proposition de bonus arrive pendant qu'on lit la suggestion : rien
    // ne saute sous le doigt, le bonus attend.
    #expect(TodayPlates.shown(current: .presetSuggestion, candidates: [.goalBonus, .presetSuggestion])
            == .presetSuggestion)
    #expect(TodayPlates.shown(current: .goalBonus, candidates: [.goalBonus, .presetSuggestion]) == .goalBonus)
}

@Test func todayPlatesNextInLineTakesOver() {
    // La plaque montrée est acceptée, refusée ou périmée : la suivante prend sa place.
    #expect(TodayPlates.shown(current: .goalBonus, candidates: [.presetSuggestion]) == .presetSuggestion)
    #expect(TodayPlates.shown(current: .presetSuggestion, candidates: [.goalBonus]) == .goalBonus)
    #expect(TodayPlates.shown(current: .goalBonus, candidates: []) == nil)
}
```

- [ ] **Step 2: Lancer les tests pour les voir échouer**

Run: TEST. Expected : échec de compilation (`TodayPlate`, `TodayPlates` inconnus).

- [ ] **Step 3: Écrire l'implémentation**

Créer `src/HydroBar/HydroBarCore/TodayPlates.swift` :

```swift
//
//  TodayPlates.swift
//  HydroBarCore
//
//  Une seule plaque ponctuelle à la fois sur Aujourd'hui (spec Boissons
//  sous l'anneau § 4). Les autres attendent leur tour sans se perdre :
//  chacune reste candidate tant que sa source la propose. La plaque
//  « Annuler » n'en fait pas partie : elle a son propre emplacement
//  au-dessus des touches et ne dure que quelques secondes. Pur.
//
//  Notes de fusion : le rappel du « pourquoi » (`UsageReasonPrompt`, branche
//  ios-onboarding-why) entre ici entre `goalBonus` et `presetSuggestion` ;
//  une demande d'autorisation des notifications, si elle apparaît, juste
//  après `goalBonus`.
//

import Foundation

/// Les plaques ponctuelles de la vitre, de la plus prioritaire à la moins
/// prioritaire : l'ordre des cas est la priorité.
enum TodayPlate: String, CaseIterable {
    /// Chaleur ou sport, « Ajouter » : liée à l'heure (elle s'éteint deux
    /// heures avant la fin des heures actives), elle passe d'abord.
    case goalBonus
    /// « Vous ajoutez souvent 33 cl : en faire un preset ? » : sans échéance.
    case presetSuggestion
}

enum TodayPlates {
    /// La plaque à montrer parmi les candidates. Celle déjà à l'écran
    /// (`current`) garde sa place tant qu'elle est candidate : rien ne saute
    /// sous le doigt. Sinon, la plus prioritaire ; `nil` s'il n'y en a pas.
    /// L'écran passe `current: nil` à chaque retour (premier plan, feuille
    /// refermée) : la priorité reprend, un bonus ne reste jamais bloqué
    /// derrière une suggestion ignorée.
    static func shown(current: TodayPlate?, candidates: Set<TodayPlate>) -> TodayPlate? {
        if let current, candidates.contains(current) { return current }
        return TodayPlate.allCases.first { candidates.contains($0) }
    }
}
```

- [ ] **Step 4: Lancer les tests**

Run: TEST puis COUNT. Expected : TEST SUCCEEDED, **711** passed, 0 failed.

- [ ] **Step 5: GARDES, BUILD iOS, LINT, LINT_NEW**

LINT_NEW sur les deux fichiers nouveaux. Expected : gardes OK, BUILD SUCCEEDED, aucune sortie de lint.

- [ ] **Step 6: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/TodayPlates.swift src/HydroBar/HydroBarTests/TodayPlatesTests.swift
git commit -m "Plaques d'Aujourd'hui : une seule à la fois, bonus avant suggestion

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: La ligne « Boissons du jour », bloc du mode Modifier

Spec boissons § 2 (apparence, Dynamic Type, VoiceOver, mouvement) et § 3.

**Files:**
- Modify: `src/HydroBar/HydroBarCore/TodayLayout.swift`
- Modify: `src/HydroBar/HydroBarTests/TodayLayoutTests.swift`
- Create: `src/HydroBar/HydroBariOS/TodayDrinksRow.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayEditPanel.swift`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings`

**Interfaces:**
- Consumes (Task 1) : `TodayDrinks.parts(of:)`, `TodayDrinks.Part`. Existant : `manager.todayEvents`, `manager.selectedUnit` (`AppUnit`, `format(ml:)`), `manager.customDrinks`, `DrinkCatalog.resolveShowingUnknown(_:custom:)`, `DrinkCatalog.displayName(_:)`, `DrinkBadge(drink:diameter:)`, `ChipFlowLayout(spacing:)`, `PressableStyle`, `Brand.glassControl`, `Brand.keyRim`, `Brand.pillFill`.
- Produces :
  - `TodayBlock.drinks` (valeur brute `"drinks"`), `TodayBlock.movableDefaultOrder == [.drinks, .challenge, .bonus, .log]`
  - `struct TodayDrinksRow: View, Equatable { init(parts:unit:customDrinks:onOpenLog:) }`

- [ ] **Step 1: Mettre les tests de disposition à quatre blocs, et le nouveau test**

Dans `src/HydroBar/HydroBarTests/TodayLayoutTests.swift`, remplacer les fonctions suivantes par :

```swift
@Test func todayLayoutStandardIsTodaysScreen() {
    let layout = TodayLayout.decode(nil)
    #expect(layout == .standard)
    #expect(layout.order == [.drinks, .challenge, .bonus, .log])
    #expect(TodayBlock.allCases.allSatisfy(layout.isVisible))
    #expect(layout.isStandard)
    #expect(!TodayBlock.holdButton.isMovable)
}

@Test func todayLayoutRoundTripsThroughItsString() {
    let layout = TodayLayout.standard.moving(.log, by: -3).setting(.challenge, visible: false)
    #expect(layout.order == [.log, .drinks, .challenge, .bonus])
    #expect(TodayLayout.decode(layout.encoded()) == layout)
}

@Test func todayLayoutIgnoresUnknownBlocksAndInsertsMissingOnes() {
    // Un bloc d'une autre version (« streak ») est ignoré ; les blocs absents
    // reviennent juste avant le premier bloc qui les suit par défaut :
    // « drinks » avant « challenge », « bonus » avant « log ».
    let raw = #"{"hidden":["streak","log"],"order":["streak","log","challenge"]}"#
    let layout = TodayLayout.decode(raw)
    #expect(layout.order == [.bonus, .log, .drinks, .challenge])
    #expect(layout.hidden == [.log])
    // Des blocs manquants en tête reprennent leur place devant leur suivant.
    #expect(TodayLayout.normalized(["bonus", "log"]) == [.drinks, .challenge, .bonus, .log])
}

@Test func todayLayoutMovesWithinBounds() {
    let standard = TodayLayout.standard
    #expect(standard.moving(.log, by: -1).order == [.drinks, .challenge, .log, .bonus])
    #expect(standard.moving(.challenge, by: 1).order == [.drinks, .bonus, .challenge, .log])
    #expect(!standard.canMove(.drinks, by: -1))
    #expect(!standard.canMove(.log, by: 1))
    #expect(standard.moving(.drinks, by: -1) == standard)
    #expect(standard.moving(.holdButton, by: 1) == standard)
}

@Test func todayLayoutHidesAndShowsBlocks() {
    let hidden = TodayLayout.standard.setting(.holdButton, visible: false).setting(.bonus, visible: false)
    #expect(!hidden.isVisible(.holdButton))
    #expect(hidden.visibleOrder == [.drinks, .challenge, .log])
    #expect(!hidden.isStandard)
    #expect(hidden.setting(.holdButton, visible: true).setting(.bonus, visible: true).isStandard)
}

@Test func todayLayoutStandardEncodesAsEmptyString() {
    #expect(TodayLayout.standard.encoded().isEmpty)
    let layout = TodayLayout.standard.setting(.holdButton, visible: false)
    #expect(layout.encoded() == #"{"hidden":["holdButton"],"order":["drinks","challenge","bonus","log"]}"#)
}
```

Et ajouter à la fin du fichier :

```swift
@Test func todayLayoutDrinksRowJoinsSavedLayoutsUnderTheRing() {
    // Une disposition enregistrée avant la ligne « Boissons du jour » (spec
    // Boissons sous l'anneau § 3) la reçoit en tête, visible, sans perdre ses choix.
    let saved = TodayLayout.decode(#"{"hidden":["bonus"],"order":["challenge","bonus","log"]}"#)
    #expect(saved.order == [.drinks, .challenge, .bonus, .log])
    #expect(saved.isVisible(.drinks))
    #expect(saved.hidden == [.bonus])
    // Masquée puis relue : elle le reste.
    let hidden = saved.setting(.drinks, visible: false)
    #expect(TodayLayout.decode(hidden.encoded()).hidden == [.bonus, .drinks])
}
```

`todayLayoutUnreadableValueFallsBackToStandard` ne change pas (l'ordre `["log","log","holdButton"]` se normalise toujours en l'ordre par défaut).

- [ ] **Step 2: Lancer les tests pour les voir échouer**

Run: TEST. Expected : échec de compilation (`TodayBlock.drinks` inconnu).

- [ ] **Step 3: Le bloc dans le Core**

Dans `src/HydroBar/HydroBarCore/TodayLayout.swift` :

1. En-tête : remplacer « ordre et visibilité des blocs, boisson de « Maintenir pour ajouter ». » par « ordre et visibilité des blocs (dont « Boissons du jour », spec Boissons sous l'anneau § 3), boisson de « Maintenir pour ajouter ». ».
2. Remplacer l'énumération `TodayBlock` jusqu'à `movableDefaultOrder` compris par :

```swift
/// Un bloc de l'écran Aujourd'hui que l'on peut montrer ou masquer.
enum TodayBlock: String, CaseIterable, Codable {
    /// La ligne « Boissons du jour », sous la légende de l'anneau.
    case drinks
    case challenge
    case bonus
    case log
    case holdButton

    /// Les blocs de la vitre qui défile, dans l'ordre par défaut. « Maintenir
    /// pour ajouter » reste sous les touches : on le masque, on ne le
    /// déplace pas. Un bloc nouveau (« Série » de la gamification) s'insère
    /// ici à sa place : les dispositions enregistrées le reçoivent d'elles-mêmes.
    static let movableDefaultOrder: [TodayBlock] = [.drinks, .challenge, .bonus, .log]
```

(`var isMovable` et la suite ne changent pas.)

- [ ] **Step 4: La vue de la ligne**

Créer `src/HydroBar/HydroBariOS/TodayDrinksRow.swift` :

```swift
//
//  TodayDrinksRow.swift
//  HydroBariOS
//
//  « Boissons du jour » sous l'anneau (spec Boissons sous l'anneau § 2) :
//  seulement les jours où une autre boisson que l'eau a été bue. Pastille,
//  nom et part comptée de chaque boisson, l'eau d'abord : la ligne fait la
//  somme de la légende « 1,8 L / 2 L ». Toucher ouvre le Journal du jour.
//  L'anneau, lui, reste à la couleur de l'eau.
//

import SwiftUI

/// Des valeurs, pas le manager : la vitre se redessine 20 fois par seconde
/// pendant « Maintenir pour ajouter », la ligne seulement si ses parts changent.
struct TodayDrinksRow: View, Equatable {
    let parts: [TodayDrinks.Part]
    let unit: AppUnit
    /// Pour retrouver le nom et la pastille d'une boisson perso.
    let customDrinks: [DrinkKind]
    let onOpenLog: () -> Void
    @ScaledMetric(relativeTo: .footnote) private var badgeSize: CGFloat = 18
    @ScaledMetric(relativeTo: .footnote) private var chevronSize: CGFloat = 12

    /// Les données seules.
    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.parts == rhs.parts && lhs.unit == rhs.unit && lhs.customDrinks == rhs.customDrinks
    }

    var body: some View {
        // Coins de 22 pt : une capsule sur une ligne, propre sur deux.
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        Button(action: onOpenLog) {
            HStack(spacing: 8) {
                // Les noms si la ligne tient ; sinon pastilles et quantités ;
                // aux tailles d'accessibilité, à la ligne. Rien n'est tronqué.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { segments(showsNames: true) }
                    HStack(spacing: 8) { segments(showsNames: false) }
                    ChipFlowLayout(spacing: 10) { segments(showsNames: false, dots: false) }
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: chevronSize, weight: .semibold))
                    .foregroundStyle(Brand.labelOnDark2)
                    .accessibilityHidden(true)
            }
            .font(BrandFonts.text(14, weight: .medium, relativeTo: .footnote))
            .monospacedDigit()
            .padding(.leading, 12)
            .padding(.trailing, 14)
            .padding(.vertical, 6)
            .frame(minHeight: 44)
            .background(shape.fill(Brand.glassControl))
            .overlay(shape.strokeBorder(Brand.keyRim, lineWidth: 1))
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        // Un seul élément : le titre, la liste en valeur (noms toujours lus).
        .accessibilityLabel(Text("Today's Drinks",
                                 comment: "Today: the drinks row under the ring, and its block name in edit mode"))
        .accessibilityValue(Text(verbatim: summary))
        .accessibilityHint(Text("Counted toward your goal. Opens today's log.",
                                comment: "VoiceOver hint of the drinks row under the ring on Today"))
    }

    /// Les segments, séparés par le point de la légende de l'anneau (sauf à la ligne).
    @ViewBuilder
    private func segments(showsNames: Bool, dots: Bool = true) -> some View {
        ForEach(Array(parts.enumerated()), id: \.element.id) { index, part in
            if dots && index > 0 {
                Circle().fill(Brand.labelOnDark2.opacity(0.5)).frame(width: 3, height: 3)
            }
            HStack(spacing: 5) {
                badge(part)
                if showsNames {
                    Text(verbatim: name(part))
                        .foregroundStyle(Brand.labelOnDark2)
                }
                Text(verbatim: unit.format(ml: part.hydratedMl))
                    .foregroundStyle(Brand.labelOnDark)
                    .contentTransition(.numericText(value: part.hydratedMl))
            }
            .lineLimit(1)
            .fixedSize()
        }
    }

    /// La pastille de la boisson ; « Autres » : points de suspension sur un disque neutre.
    @ViewBuilder
    private func badge(_ part: TodayDrinks.Part) -> some View {
        if let id = part.drinkID {
            DrinkBadge(drink: DrinkCatalog.resolveShowingUnknown(id, custom: customDrinks), diameter: badgeSize)
        } else {
            Image(systemName: "ellipsis")
                .font(.system(size: badgeSize * 0.52, weight: .bold))
                .foregroundStyle(Brand.labelOnDark)
                .frame(width: badgeSize, height: badgeSize)
                .background(Circle().fill(Brand.pillFill))
                .accessibilityHidden(true)
        }
    }

    private func name(_ part: TodayDrinks.Part) -> String {
        guard let id = part.drinkID else {
            return String(localized: "Others", comment: "Monthly recap drinks line: the drinks beyond the first three")
        }
        return DrinkCatalog.displayName(DrinkCatalog.resolveShowingUnknown(id, custom: customDrinks))
    }

    /// « Eau 1,2 L, Café 0,3 L, Thé 0,2 L » pour VoiceOver.
    private var summary: String {
        parts.map { "\(name($0)) \(unit.format(ml: $0.hydratedMl))" }.joined(separator: ", ")
    }
}
```

Si `ChipFlowLayout` refuse le `ForEach` à deux vues par élément, passer `dots` en paramètre de `ForEach` sans `if` dans le cas « à la ligne » (un `ForEach(parts)` dédié au troisième choix, même contenu sans le point).

- [ ] **Step 5: Le bloc dans la vitre**

Dans `src/HydroBar/HydroBariOS/TodayView.swift` :

1. En-tête, remplacer « (pastille du défi, plaque de bonus, journal) » par « (boissons du jour, pastille du défi, plaque de bonus, journal) ».
2. Dans `blockView(_:layout:)`, ajouter en premier cas du `switch` (avant `case .challenge:`) :

```swift
        case .drinks:
            // Seulement les jours où une autre boisson que l'eau a été bue
            // (spec Boissons sous l'anneau § 2). Après un ajout fait ici, elle
            // apparaît sur la courbe de la plaque « Annuler » (`plateCurve`,
            // posée sur la vitre ; rien avec « Réduire les animations »).
            let parts = TodayDrinks.parts(of: manager.todayEvents)
            if layout.isVisible(.drinks), !parts.isEmpty {
                TodayDrinksRow(parts: parts, unit: manager.selectedUnit, customDrinks: manager.customDrinks) {
                    showsLog = true
                }
                .equatable()
                .transition(.opacity)
            }
```

Vérifier `wc -l src/HydroBar/HydroBariOS/TodayView.swift` : moins de 570 lignes.

- [ ] **Step 6: Le bloc dans le mode Modifier**

Dans `src/HydroBar/HydroBariOS/TodayEditPanel.swift` :

1. Remplacer :

```swift
            Text("The log row always stays, to open the full log.",
                 comment: "Edit mode of Today: what hiding the log preview keeps")
                .font(BrandFonts.text(13, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
```

par :

```swift
            VStack(alignment: .leading, spacing: 6) {
                Text("The log row always stays, to open the full log.",
                     comment: "Edit mode of Today: what hiding the log preview keeps")
                // Sans cette note, l'interrupteur paraîtrait sans effet un jour d'eau seule.
                Text("Today's drinks only show on days with a drink other than water.",
                     comment: "Edit mode of Today: when the drinks row under the ring appears")
            }
            .font(BrandFonts.text(13, relativeTo: .footnote))
            .foregroundStyle(Brand.labelOnDark2)
            .fixedSize(horizontal: false, vertical: true)
```

2. Dans `static func name(_:)`, ajouter en premier cas :

```swift
        case .drinks: String(localized: "Today's Drinks",
                             comment: "Today: the drinks row under the ring, and its block name in edit mode")
```

3. Dans `static func symbol(_:)`, ajouter en premier cas :

```swift
        case .drinks: "cup.and.saucer.fill"
```

- [ ] **Step 7: Chaînes**

Écrire `build/strings-t3.json` :

```json
[
  {"key": "Today's Drinks", "comment": "Today: the drinks row under the ring, and its block name in edit mode",
   "de": "Getränke von heute", "es": "Bebidas de hoy", "fr": "Boissons du jour",
   "it": "Bevande di oggi", "ja": "今日の飲み物", "nl": "Drankjes van vandaag",
   "pt": "Bebidas de hoje", "zh-Hans": "今日饮品"},
  {"key": "Counted toward your goal. Opens today's log.", "comment": "VoiceOver hint of the drinks row under the ring on Today",
   "de": "Was für dein Ziel zählt. Öffnet das heutige Protokoll.",
   "es": "Lo que cuenta para tu objetivo. Abre el registro de hoy.",
   "fr": "Part comptée pour l'objectif. Ouvre le journal du jour.",
   "it": "Quanto conta per il tuo obiettivo. Apre il registro di oggi.",
   "ja": "目標に換算される量です。今日の記録を開きます。",
   "nl": "Wat meetelt voor je doel. Opent het logboek van vandaag.",
   "pt": "O que conta para sua meta. Abre o registro de hoje.",
   "zh-Hans": "计入目标的量。打开今日记录。"},
  {"key": "Today's drinks only show on days with a drink other than water.", "comment": "Edit mode of Today: when the drinks row under the ring appears",
   "de": "Die Getränke von heute erscheinen nur an Tagen, an denen du etwas anderes als Wasser trinkst.",
   "es": "Las bebidas de hoy solo aparecen los días en que bebes algo distinto del agua.",
   "fr": "Les boissons du jour n'apparaissent que les jours où vous buvez autre chose que de l'eau.",
   "it": "Le bevande di oggi compaiono solo nei giorni in cui bevi qualcosa oltre all'acqua.",
   "ja": "水以外の飲み物を記録した日だけ、今日の飲み物が表示されます。",
   "nl": "Drankjes van vandaag verschijnen alleen op dagen dat je iets anders dan water drinkt.",
   "pt": "As bebidas de hoje só aparecem nos dias em que você bebe algo além de água.",
   "zh-Hans": "仅在喝了水以外饮品的日子显示今日饮品。"}
]
```

Puis ADD_STRINGS et STRINGS_FIX. Expected : « ✓ 3 clé(s) », diff d'ajouts seulement. La clé `Others` existe déjà (rien à ajouter).

- [ ] **Step 8: Vérifier**

Run: TEST + COUNT (**712**), GARDES, BUILD iOS, BUILD App Store Mac, LINT, LINT_NEW (avec `TodayDrinksRow.swift`), STRINGS (aucune sortie).
SIM puis (relire chaque image) :
- SHOT `-HBScreen today` → `build/t3-today.png` : sous la légende, la ligne « Eau 0,75 L · Eau gazeuse 0,33 L · Jus 0,26 L · Thé 0,23 L » (ou sa forme sans noms si elle ne tient pas), l'eau d'abord, chevron à droite, capsule de verre ; l'anneau reste bleu ; la somme des quantités égale la légende à un arrondi près. Les blocs suivants (défi s'il y en a un, bonus, journal) sont dessous.
- SIZE `extra-extra-large`, même SHOT → `build/t3-today-xxl.png` : pastilles et quantités, rien de tronqué.
- SIZE `accessibility-medium`, même SHOT → `build/t3-today-ax.png` : les segments passent à la ligne dans une surface aux coins arrondis, rien de coupé. SIZE `large`.
- SHOT `-HBScreen today -HBToday edit` → `build/t3-edit.png` : « Boissons du jour » (tasse) en tête de « Blocs d'Aujourd'hui », flèche du haut grisée ; les deux notes sous la liste.
- `xcrun simctl spawn $DEV defaults write com.adxcool.HydroBar todayLayout -string '{"hidden":["drinks"],"order":["drinks","challenge","bonus","log"]}'`, SHOT `-HBScreen today` → `build/t3-hidden.png` : plus de ligne, aucun vide. Puis `xcrun simctl spawn $DEV defaults delete com.adxcool.HydroBar todayLayout`.

- [ ] **Step 9: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/TodayLayout.swift src/HydroBar/HydroBarTests/TodayLayoutTests.swift src/HydroBar/HydroBariOS/TodayDrinksRow.swift src/HydroBar/HydroBariOS/TodayView.swift src/HydroBar/HydroBariOS/TodayEditPanel.swift src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "Aujourd'hui : ligne « Boissons du jour » sous l'anneau, bloc du mode Modifier

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: Une seule plaque ponctuelle à la fois sur l'iPhone

Spec boissons § 4 et § 5.

**Files:**
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayView+Pane.swift`
- Modify: `src/HydroBar/HydroBarShared/HydrationManager+Features.swift`

**Interfaces:**
- Consumes (Task 2) : `TodayPlate`, `TodayPlates.shown(current:candidates:)`. Existant : `bonusCenter.proposal`, `manager.presetSuggestion`, `manager.quickPresets`, `currentLayout.isVisible(.bonus)`, `Self.plateCurve`, `reduceMotion`.
- Produces :
  - `TodayView.shownPlate: TodayPlate?` (`@State`, interne)
  - `TodayView.plateCandidates: Set<TodayPlate>` et `TodayView.updateShownPlate(fresh: Bool = false)` (dans `TodayView+Pane.swift`)
  - Argument Debug `-HBSuggestion on`

- [ ] **Step 1: La plaque montrée, dans l'extension**

Dans `src/HydroBar/HydroBariOS/TodayView+Pane.swift` :

1. En-tête : remplacer les deux lignes de description par « La plaque « Annuler » et la vitre d'Aujourd'hui (spec Correctifs perso § 5), une seule plaque ponctuelle à la fois (spec Boissons sous l'anneau § 4), à part pour garder `TodayView` sous la limite de longueur du lint. »
2. Dans `extension TodayView`, avant `#if DEBUG`, ajouter :

```swift
    // MARK: - Une plaque à la fois (spec Boissons sous l'anneau § 4)

    /// Les plaques ponctuelles qui attendent leur tour. Un bloc « Plaques de
    /// bonus » masqué ne propose rien : il ne retient pas la suggestion.
    var plateCandidates: Set<TodayPlate> {
        var candidates: Set<TodayPlate> = []
        if currentLayout.isVisible(.bonus), bonusCenter.proposal != nil { candidates.insert(.goalBonus) }
        if let suggestion = manager.presetSuggestion,
           manager.quickPresets.indices.contains(suggestion.replacingIndex) {
            candidates.insert(.presetSuggestion)
        }
        return candidates
    }

    /// Choisit la plaque montrée. Sans `fresh`, celle à l'écran garde sa place
    /// tant qu'elle attend encore ; `fresh` (retour au premier plan, feuille
    /// refermée) réapplique la priorité. Même courbe que la plaque « Annuler »,
    /// rien avec « Réduire les animations ».
    func updateShownPlate(fresh: Bool = false) {
        let next = TodayPlates.shown(current: fresh ? nil : shownPlate, candidates: plateCandidates)
        guard next != shownPlate else { return }
        withAnimation(reduceMotion ? nil : Self.plateCurve) { shownPlate = next }
    }
```

- [ ] **Step 2: Brancher la règle dans la vitre**

Dans `src/HydroBar/HydroBariOS/TodayView.swift` :

1. En-tête : après « (boissons du jour, pastille du défi, plaque de bonus, journal), », insérer « une seule plaque ponctuelle à la fois (spec Boissons sous l'anneau § 4), ».
2. Remplacer `@ObservedObject private var bonusCenter: GoalBonusCenter` par `@ObservedObject var bonusCenter: GoalBonusCenter`, et `private var currentLayout: TodayLayout {` par `var currentLayout: TodayLayout {` (lus par `TodayView+Pane.swift`).
3. Après `@State var paneScroll = ScrollPosition(edge: .top)`, ajouter :

```swift
    /// La plaque ponctuelle montrée : une seule à la fois, les autres
    /// attendent (spec Boissons sous l'anneau § 4).
    @State var shownPlate: TodayPlate?
    @Environment(\.scenePhase) private var scenePhase
```

4. Dans `body`, remplacer :

```swift
            // Une feuille ou une autre page couvre l'écran : la plaque s'en va.
            if isHidden { addUndo.withdraw() }
```

par :

```swift
            // Une feuille ou une autre page couvre l'écran : la plaque s'en va.
            // Au retour, la priorité des plaques ponctuelles reprend.
            if isHidden { addUndo.withdraw() } else { updateShownPlate(fresh: true) }
```

5. Dans `pane`, remplacer :

```swift
                            // Les bannières ponctuelles restent hors de l'édition, en fin de vitre.
                            PresetSuggestionBanner(manager: manager)
```

par :

```swift
                            // Les bannières ponctuelles restent hors de l'édition, en fin de
                            // vitre ; une seule plaque à la fois (spec Boissons sous l'anneau § 4).
                            if shownPlate == .presetSuggestion {
                                PresetSuggestionBanner(manager: manager)
                            }
```

6. Dans `pane`, après `.onChange(of: manager.todayGoalBonusMl) { _, _ in bonusCenter.update() }`, ajouter :

```swift
        // Une seule plaque ponctuelle à la fois ; au retour au premier plan,
        // la priorité reprend (spec Boissons sous l'anneau § 4).
        .onChange(of: plateCandidates, initial: true) { updateShownPlate() }
        .onChange(of: scenePhase) { if scenePhase == .active { updateShownPlate(fresh: true) } }
```

7. Dans `blockView(_:layout:)`, remplacer :

```swift
            if layout.isVisible(.bonus), let proposal = bonusCenter.proposal {
```

par :

```swift
            if layout.isVisible(.bonus), shownPlate == .goalBonus, let proposal = bonusCenter.proposal {
```

Vérifier `wc -l src/HydroBar/HydroBariOS/TodayView.swift` : moins de 580 lignes.

- [ ] **Step 3: `-HBSuggestion on`**

Dans `src/HydroBar/HydroBarShared/HydrationManager+Features.swift`, remplacer `var presetSuggestion` par :

```swift
    var presetSuggestion: (preset: QuickPreset, replacingIndex: Int)? {
        #if DEBUG
        // `-HBSuggestion on` : « 33 cl d'eau » à la place de la dernière
        // touche, tant qu'il n'est pas refusé (captures et recette, spec
        // Boissons sous l'anneau § 5).
        if UserDefaults.standard.string(forKey: "HBSuggestion") == "on",
           !dismissedSuggestions.contains(PresetSuggestion.token(drinkID: DrinkCatalog.waterID, ml: 330)) {
            return (QuickPreset.water(330), max(quickPresets.count - 1, 0))
        }
        #endif
        return PresetSuggestion.suggest(events: log.events, presets: quickPresets, now: Date(),
                                        dismissed: dismissedSuggestions, allowedDrinkIDs: allowedPresetDrinkIDs)
    }
```

« Non merci » enregistre le refus `water:330` comme un vrai refus (`dismissPresetSuggestion`), et la bannière disparaît.

- [ ] **Step 4: Vérifier**

Run: TEST + COUNT (**712**), GARDES, BUILD iOS, BUILD App Store Mac, LINT, LINT_NEW.
SIM puis (relire chaque image ; si la plaque Chaleur manque, un « Non merci » du jour est déjà enregistré au simulateur : le noter et continuer avec `-HBBonus workout`) :
- SHOT `-HBScreen today -HBBonus heat -HBSuggestion on` → `build/t4-bonus.png` : la plaque Chaleur (« Ajouter ») à sa place, sous la ligne des boissons.
- SHOT `-HBScreen today -HBBonus heat -HBSuggestion on -HBTodayAnchor end` → `build/t4-bonus-end.png` : en bas de la vitre, pas de « Vous ajoutez souvent 33 cl… » ; « Modifier Aujourd'hui » suit le journal.
- SHOT `-HBScreen today -HBSuggestion on -HBTodayAnchor end` → `build/t4-suggestion.png` : la bannière de suggestion au-dessus de « Modifier Aujourd'hui » (elle attendait son tour).
- `xcrun simctl spawn $DEV defaults write com.adxcool.HydroBar todayLayout -string '{"hidden":["bonus"],"order":["drinks","challenge","bonus","log"]}'`, SHOT `-HBScreen today -HBBonus heat -HBSuggestion on -HBTodayAnchor end` → `build/t4-hidden-bonus.png` : pas de plaque Chaleur, la suggestion est visible. Puis `xcrun simctl spawn $DEV defaults delete com.adxcool.HydroBar todayLayout`.
- SHOT `-HBScreen today -HBBonus heat -HBToday undo` → `build/t4-undo.png` : la plaque « Annuler » au-dessus des touches **et** la plaque Chaleur à sa place (« Annuler » hors arbitrage).

- [ ] **Step 5: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBariOS/TodayView.swift src/HydroBar/HydroBariOS/TodayView+Pane.swift src/HydroBar/HydroBarShared/HydrationManager+Features.swift
git commit -m "Aujourd'hui : une seule plaque ponctuelle à la fois, -HBSuggestion on

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: Recette sur l'appareil et vérification finale

**Files:**
- Modify: `docs/TESTFLIGHT_IOS.md`

**Interfaces:** Consumes : tout ce qui précède. Produces : § 12 de la recette.

- [ ] **Step 1: § 12 de la recette**

Dans `docs/TESTFLIGHT_IOS.md`, avant « ## Arguments de lancement de débogage », ajouter :

```markdown
## 12. Boissons sous l'anneau, une plaque à la fois (spec 2026-12-16)

Spec : `docs/superpowers/specs/2026-12-16-boissons-sous-anneau-design.md`. Aucune
étape manuelle côté Apple. iPhone seulement : le Mac (popover, suggestion de
touche comprise) et le widget ne changent pas. VoiceOver, le toucher et le relais
après « Non merci » ne se contrôlent que **sur l'appareil**.

- **Jour d'eau seule** : aucune ligne sous l'anneau, aucun vide ; la pastille du
  défi reste juste sous la légende.
- **Première autre boisson** : choisir Café dans le menu d'une touche (appui
  long) : la ligne « Boissons du jour » apparaît sous la légende en fondu, les
  blocs du dessous glissent ; l'eau d'abord, puis les autres de la plus grande
  part à la plus petite. L'anneau reste bleu.
- **La somme** : les quantités de la ligne s'additionnent à la légende
  « 1,8 L / 2 L » (à un arrondi près) ; un café de 25 cl y compte 0,2 L, comme
  dans le journal (« +0,25 L · compte 0,2 L »).
- **Plafond** : quatre boissons dans la journée, toutes affichées ; cinq ou plus,
  trois boissons puis « Autres » (points de suspension), qui fait la somme du reste.
- **Toucher la ligne** : le Journal du jour s'ouvre ; le refermer ramène à
  Aujourd'hui sans saut.
- **Pendant « Maintenir pour ajouter »** : la légende compte, la ligne ne change
  qu'au relâcher ; rien ne saccade.
- **Dynamic Type** : en taille normale, les noms si la ligne tient, sinon
  pastilles et quantités ; aux tailles d'accessibilité, les segments passent à la
  ligne, rien n'est tronqué ni coupé ; la cible fait au moins la hauteur d'un doigt.
- **VoiceOver** : un seul élément « Boissons du jour », bouton, avec la liste
  (« Eau 1,2 L, Café 0,3 L… ») et l'indice « Part comptée pour l'objectif. Ouvre
  le journal du jour. » ; double-touche : le journal s'ouvre.
- **Réduire les animations** : la ligne apparaît sans fondu ni glissement.
- **Mode Modifier** : « Boissons du jour » (tasse) en tête des blocs, avec la
  note « Les boissons du jour n'apparaissent que les jours où vous buvez autre
  chose que de l'eau. » La masquer la retire de l'écran ; la descendre sous
  l'aperçu du journal la déplace ; « Rétablir la disposition par défaut » la
  remet en tête. Une disposition réglée avant cette version garde ses choix et
  reçoit la ligne en tête.
- **Une plaque à la fois** : lancer
  `xcrun devicectl device process launch --device <id> com.adxcool.HydroBar -- -HBBonus heat -HBSuggestion on` :
  seule la plaque Chaleur est visible ; en bas de la vitre, pas de « Vous ajoutez
  souvent 33 cl… ». Toucher « Non merci » sur la plaque Chaleur : la suggestion
  apparaît en bas de la vitre. Toucher « Non merci » : plus rien. (Ces deux refus
  sont de vrais refus du jour ; « Remplacer » remplacerait vraiment la dernière touche.)
- **Bloc masqué** : masquer « Plaques de bonus » dans le mode Modifier puis
  relancer avec les mêmes arguments : la suggestion s'affiche aussitôt.
- **« Annuler »** : avec la plaque Chaleur à l'écran, toucher une touche : la
  plaque « +25 cl · Annuler » apparaît au-dessus des touches, la plaque Chaleur
  reste à sa place.
```

Et dans la liste « Arguments de lancement de débogage », après l'entrée `-HBBonus workout|heat`, ajouter :

```markdown
- `-HBSuggestion on` : propose « 33 cl d'eau » à la place de la dernière touche
  (bannière « En faire un preset ? ») tant qu'il n'est pas refusé ; avec
  `-HBBonus heat`, une seule des deux plaques s'affiche à la fois (§ 12). Le refus
  s'enregistre comme un vrai (clé synchronisée `dismissedPresetSuggestions`) ;
```

- [ ] **Step 2: Vérification finale**

Run: TEST + COUNT (**712** passed, 0 failed), GARDES, BUILD iOS, BUILD App Store Mac, LINT (vide), STRINGS (vide).
`git status --short` : seul `docs/TESTFLIGHT_IOS.md` est modifié ; ni `build/` ni `.superpowers/`.
`git diff --stat 6af960d -- src/HydroBar/HydroBarShared/HydrationManager.swift` : vide.

- [ ] **Step 3: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add docs/TESTFLIGHT_IOS.md
git commit -m "Recette § 12 : boissons sous l'anneau, une plaque à la fois

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

## Décisions prises pendant la rédaction du plan

- **Ordre des tâches** : les deux calculs du Core (Tasks 1 et 2) sont indépendants et précèdent l'interface. Le bloc `TodayBlock.drinks` va dans la Task 3 et non dans la Task 1 : ajouter un cas à l'énumération casse les `switch` exhaustifs de `TodayView` et `TodayEditPanel`, qui doivent changer dans le même commit.
- **Plafond** : `maxSegments = 4` (3 + « Autres » au-delà) plutôt que `DrinkBreakdown.shareLimit` tel quel. La ligne de partage met un « Autres » même pour une seule boisson ; ici, on montre son nom à la place.
- **Apparition animée** sans nouvelle animation : la vitre porte déjà `.animation(plateCurve, value: addUndo.event?.id)`, qui couvre l'ajout fait sur Aujourd'hui. Un ajout venu d'ailleurs (widget, Mac) apparaît sans animation.
- **Plaque montrée en état** (`@State shownPlate`) plutôt que calculée à chaque rendu : c'est ce qui permet la stabilité. Le premier affichage passe par `onChange(of:initial: true)`, donc la plaque arrive en fondu une image après la vitre.
- **Coût** : `plateCandidates` lit `manager.presetSuggestion` (30 jours de prises) à chaque rendu de la vitre, comme la bannière le faisait déjà. Pendant le maintien, c'est deux lectures au lieu d'une. C'est accepté ; à surveiller en recette.
- **`-HBSuggestion on`** dans `HydrationManager+Features.swift` (Debug) : la suggestion du journal de démonstration dépend des touches et des refus déjà enregistrés au simulateur. Sur l'iPhone, il faudrait cinq prises identiques.
- **Compte de tests** : +4 (`TodayDrinks`), +4 (`TodayPlates`), +1 (`TodayLayout`) = 712.
