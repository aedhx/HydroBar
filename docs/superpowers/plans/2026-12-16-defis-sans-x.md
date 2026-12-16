# HydroBar : défis « sans X » et traits des boissons — plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Donner aux boissons des traits (caféine, sucre, alcool), fixes pour les intégrées et choisis dans l'éditeur pour les perso, synchronisés et exportés. Ajouter quatre défis d'une semaine qui les lisent (« Sans soda », « Moins de sucre », « Café plafonné », « Sans alcool ») et faire lire les traits à « Moins de café l'après-midi ». Tout cela sur l'iPhone et sur le Mac, avec des listes de défis en deux groupes.

**Architecture:**
- **`HydroBarCore/` (pur, testé).** `DrinkTraits.swift` (nouveau) : `DrinkTraits`, traits des intégrées, `DrinkCatalog.traits(of:custom:)`. `DrinkKind.swift` : `traits`, codage tolérant, éditeur. `IntakeLog.swift` : départage. `SyncRecord.swift`, `SyncMapper.swift` : champ `traits`. `Challenge.swift` : quatre cas, ordre. `Challenge+Drinks.swift` (nouveau) : les cinq règles sur ce qu'on boit.
- **`HydroBarUI/` (iPhone et Mac).** `DrinkTraitText.swift` (nouveau), `DrinkEditor.swift` (section « Contient »), `ChallengeText.swift` (noms, règles, groupes, indice).
- **`HydroBariOS/`.** `ChallengesSettingsForm.swift` (deux sections, indice), `DrinksSettingsForm.swift` (traits sous le coefficient).
- **`HydroBar/` (Mac).** `ChallengesSettingsCard.swift`, `ChallengeCardMac.swift` (menu en deux sections), `DrinksSettingsPage.swift`.
- `HydrationManager.swift` et `HydrationManager+Challenges.swift` ne sont pas touchés.

**Tech Stack:** Swift 5 (`SWIFT_VERSION = 5.0`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`), SwiftUI (iOS 18, macOS 15.1), Swift Testing, SwiftLint.

**Spec:** `docs/superpowers/specs/2026-12-16-defis-sans-x-design.md` (citée « spec sans X »). La lire en entier avant la Task 1.

## Global Constraints

- **Branche.** Tout se fait sur `aedhx/ios-sensations`, dans le worktree `/Users/antoinedx/orca/workspaces/HydroBar/damselfish`. Ne jamais faire `cd` vers un autre checkout. Avant **chaque** commit, `git branch --show-current` doit afficher `aedhx/ios-sensations`. Sinon, s'arrêter et le signaler.
- **Git.** Ne jamais committer `.superpowers/` ni `build/`. Ne jamais pousser. Ne jamais utiliser `git stash` nu ; pour mettre du travail de côté : un commit WIP temporaire.
- **Cibles de déploiement.** iOS 18.0 et macOS 15.1, Xcode 27. Toute API, tout symbole SF doit exister sur ces versions (`cup.and.heat.waves.fill`, `cube.fill`, `wineglass.fill` : oui, vérifiés par `everySymbolShipsWithIOS18AndMacOS15`).
- **Périmètre.** iPhone **et** Mac (réglages, éditeur, popover). Le widget et les Raccourcis ne changent pas. Ne pas toucher `HydrationManager.swift` ni `HydrationManager+Challenges.swift`.
- **Core pur.** `HydroBarCore/*.swift` n'importe que `Foundation`, `Combine`, `UserNotifications` et `os`. Toute logique pure va dans le Core, avec ses tests. GARDES doit passer.
- **Projet Xcode.** Dossiers synchronisés : un fichier créé dans un dossier existant entre dans ses cibles sans modifier le projet. Ne **jamais** éditer `project.pbxproj`. Membres : `HydroBarCore`, `HydroBarUI`, `HydroBarShared` → app Mac et app iPhone ; `HydroBariOS` → app iPhone ; `HydroBar` → app Mac (et hôte des tests).
- **Tests.** Swift Testing (`import Testing`, `@Test func …` libres, sans suite), dans l'app Mac hôte (`@testable import HydroBar`), dont le domaine UserDefaults est **le vrai domaine d'Antoine** : aucun test n'écrit dans `UserDefaults.standard`. Les noms de fonctions de test sont globaux au module : préfixes `drinkTraits…`, `challenge…`. Lancer un seul fichier de tests exécute 0 test dans cet Xcode : utiliser TEST, ou UN TEST.
- **Compatibilité.** Ne **jamais** monter `SyncRecord.currentSchema` (3) ni `IntakeLog.currentVersion` : les versions précédentes ignoreraient toutes les fiches, ou refuseraient le fichier. Ne jamais changer la valeur brute d'un `ChallengeID` existant.
- **Compte de tests.** Départ : **715** tests verts. Arrivée : **733** (+5 Task 1, +3 Task 2, +8 Task 3, +1 Task 4, +1 Task 5). Chaque tâche indique le compte attendu.
- **Lint.** Aucune erreur SwiftLint, aucun nouvel avertissement. `file_length` avertit à 600 lignes ; `line_length` à 160 ; `function_body_length` à 80 ; `cyclomatic_complexity` à 15 (d'où `Challenge+Drinks.swift`). `IntakeLog.swift` a déjà un avertissement `for_where` (ligne 455) : c'est le seul admis par LINT_NEW.
- **Chaînes.** Toute chaîne visible ou lue par VoiceOver entre, **dans la tâche qui la crée**, dans `src/HydroBar/HydroBarShared/Localizable.xcstrings` avec ses 8 traductions (de, es, fr, it, ja, nl, pt, zh-Hans), par ADD_STRINGS puis STRINGS_FIX. Français : **vouvoiement**, espace fine insécable U+202F avant `;` `:` `?` `!` `%` (écrite ` ` dans le JSON). Guillemets français avec des espaces simples, comme le catalogue (« Déjà utilisé par « %@ ». »). Allemand, espagnol, italien, néerlandais : **tutoiement** ; portugais (brésilien) : « você ». Réutiliser une clé existante quand le sens est le même, **avec son commentaire exact** : `"Counts as %@"` (« Drink factor, e.g. Counts as 80 % »). Une clé utilisée à deux endroits porte le même commentaire aux deux.
- **Apparence.** iPhone : formulaires système (Réglages), Dynamic Type, cibles ≥ 44 pt, aucune information par la seule couleur. Mac : composants natifs, `SettingsCard`, `Theme.Font`.
- **App Mac réelle.** Ne **jamais** lancer l'app Mac Debug : elle partage les vraies données d'Antoine. Le Mac est vérifié par BUILD App Store Mac, TEST (l'app Mac compile en Debug pour les tests) et la recette : **aucune capture Mac**.
- **Langue.** Commentaires, documentation et messages de commit en français.
- **Commits.** Un commit par tâche, message en français qui se termine par une ligne vide puis `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Commandes

Depuis `/Users/antoinedx/orca/workspaces/HydroBar/damselfish`, signature désactivée. Les commandes `xcodebuild` et `xcrun simctl` demandent `dangerouslyDisableSandbox: true` dans l'outil Bash.

```bash
# TEST — tous les tests Mac (≈ 2 min)
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd -skip-testing:HydroBarUITests CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|TEST (SUCCEEDED|FAILED)"

# UN TEST — ajouter à TEST une ou plusieurs fois, sans nom de suite
#   -only-testing:'HydroBarTests/<fonction>()'

# COUNT — compte du dernier lancement (715 au départ)
xcrun xcresulttool get test-results summary --path "$(ls -td build/dd/Logs/Test/*.xcresult | head -1)" | grep -E '"(passed|failed)Tests"'

# GARDES
bash src/scripts/check-core-imports.sh && bash src/scripts/check-core-standalone.sh

# BUILD iOS — app iPhone et son widget, simulateur
xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBariOS -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath build/dd-ios CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|BUILD (SUCCEEDED|FAILED)"

# BUILD App Store Mac
xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar -configuration Release -destination 'platform=macOS' -derivedDataPath build/dd-appstore CODE_SIGNING_ALLOWED=NO SWIFT_ACTIVE_COMPILATION_CONDITIONS=APP_STORE ENABLE_OUTGOING_NETWORK_CONNECTIONS=NO 2>&1 | grep -E "error:|BUILD (SUCCEEDED|FAILED)"

# LINT — doit être vide
swiftlint lint --config src/HydroBar/.swiftlint.yml --quiet | grep ": error:"

# LINT_NEW — avertissements sur les fichiers touchés par la tâche (aucune sortie attendue, hors for_where préexistant d'IntakeLog.swift)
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
xcrun simctl ui $DEV content_size <extra-small|large|extra-extra-large|accessibility-medium>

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

Le diff ne doit montrer que des ajouts de clés (aucune ligne retirée hors de la fin du fichier). Si une compilation marque une clé abandonnée `"extractionState" : "stale"` (l'ancienne règle de « Moins de café l'après-midi », Task 3), garder cette modification dans le commit de la tâche : c'est Xcode qui tient le catalogue.

- **Commit.** Chaque bloc « Commit » commence par la vérification de branche :

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
```

- **Lanceurs Debug existants :** `-HBScreen today|log|stats|settings|onboarding`, `-HBSettings drinks|newDrink|data|health|adaptive|programs|challenges` (avec `-HBScreen settings`), `-HBDrinks demo|year`, `-HBSync off`, `-HBChallenge <id>:<jour>` et `end:<n>`, `-HBBonus workout|heat`, `-HBSuggestion on`, `-HBTodayAnchor log|end`. **Ce plan n'en ajoute aucun** : `-HBChallenge` lit la valeur brute de `ChallengeID`, donc `noAlcohol:3` ou `coffeeCap:0` fonctionnent dès la Task 3. `-HBDrinks demo` affiche une boisson perso, « Kombucha », dans Réglages › Boissons (caféinée à partir de la Task 2).

## File Structure

| Fichier | Rôle | Tâche |
|---|---|---|
| `src/HydroBar/HydroBarCore/DrinkTraits.swift` (nouveau) | `DrinkTraits`, `DrinkCatalog.builtInTraits`, `traits(of:custom:)`, `hasCustomDrink(with:in:)` | 1 |
| `src/HydroBar/HydroBarCore/DrinkKind.swift` (modifié) | `traits`, traits des intégrées, codage tolérant (T1) ; `newCustom`/`applyingEdits` avec traits (T4) | 1, 4 |
| `src/HydroBar/HydroBarCore/IntakeLog.swift` (modifié) | `tieKey` avec les traits | 1 |
| `src/HydroBar/HydroBarTests/DrinkTraitsTests.swift` (nouveau) | 5 tests | 1 |
| `src/HydroBar/HydroBarTests/DrinkCatalogTests.swift` (modifié) | Symboles des traits (T1) ; éditeur avec traits (T4) | 1, 4 |
| `src/HydroBar/HydroBarCore/SyncRecord.swift` (modifié) | `traits` dans `fieldKeys` de `Drink` | 2 |
| `src/HydroBar/HydroBarCore/SyncMapper.swift` (modifié) | Écrit et lit `traits` | 2 |
| `src/HydroBar/HydroBarCore/DrinkBreakdown.swift` (modifié) | `DrinkDemo.kombucha` caféinée | 2 |
| `src/HydroBar/HydroBarTests/DrinkTraitsSyncTests.swift` (nouveau) | 3 tests | 2 |
| `src/HydroBar/HydroBarCore/Challenge.swift` (modifié) | Quatre cas, ordre, `DayContext.customDrinks`, renvois | 3 |
| `src/HydroBar/HydroBarCore/Challenge+Drinks.swift` (nouveau) | Groupes, `caffeineCap`, `offending`, `isWithinDrinkLimit`, `isDrinkRuleMet`, `needsDrinkTagHint` | 3 |
| `src/HydroBar/HydroBarUI/ChallengeText.swift` (modifié) | Noms et règles (T3) ; groupes et indice (T5) | 3, 5 |
| `src/HydroBar/HydroBarTests/ChallengeTests.swift` (modifié) | Retire l'ancien test « boissons perso ignorées » | 3 |
| `src/HydroBar/HydroBarTests/ChallengeDrinkTests.swift` (nouveau) | 9 tests | 3 |
| `src/HydroBar/HydroBarUI/DrinkTraitText.swift` (nouveau) | Noms des traits, pied de section, détail de la liste | 4 |
| `src/HydroBar/HydroBarUI/DrinkEditor.swift` (modifié) | Section « Contient » | 4 |
| `src/HydroBar/HydroBariOS/DrinksSettingsForm.swift` (modifié) | Traits sous le coefficient | 4 |
| `src/HydroBar/HydroBar/DrinksSettingsPage.swift` (modifié) | Traits sous le coefficient, feuille à 680 pt | 4 |
| `src/HydroBar/HydroBarTests/DrinkTraitTextTests.swift` (nouveau) | 1 test | 4 |
| `src/HydroBar/HydroBariOS/ChallengesSettingsForm.swift` (modifié) | Deux sections, indice | 5 |
| `src/HydroBar/HydroBar/ChallengesSettingsCard.swift` (modifié) | Deux groupes, indice | 5 |
| `src/HydroBar/HydroBar/ChallengeCardMac.swift` (modifié) | Menu en deux sections | 5 |
| `src/HydroBar/HydroBarTests/ChallengeTextTests.swift` (modifié) | 1 test | 5 |
| `src/HydroBar/HydroBarShared/Localizable.xcstrings` (modifié) | 9 clés (T3), 5 (T4), 3 (T5) | 3, 4, 5 |
| `docs/TESTFLIGHT_IOS.md` (modifié) | § 13, `-HBChallenge` | 6 |
| `docs/PUBLICATION_MAC_APP_STORE.md` (modifié) | Champ `traits` à déployer | 6 |

---

### Task 1: Traits des boissons (Core), fichier local, export et import

Spec sans X § 2.

**Files:**
- Create: `src/HydroBar/HydroBarCore/DrinkTraits.swift`
- Modify: `src/HydroBar/HydroBarCore/DrinkKind.swift`
- Modify: `src/HydroBar/HydroBarCore/IntakeLog.swift`
- Create: `src/HydroBar/HydroBarTests/DrinkTraitsTests.swift`
- Modify: `src/HydroBar/HydroBarTests/DrinkCatalogTests.swift`

**Interfaces:**
- Consumes: `DrinkCatalog.resolve(_:custom:)`, `IntakeLog.mergeCustomDrink(_:)`, `IntakeLogStore.encoder`/`decoder`, `DataPortability.backupJSON(from:)`/`readBackup(_:calendar:defaultGoal:)`.
- Produces :
  - `struct DrinkTraits: OptionSet, Hashable, Codable { let rawValue: Int }` avec `.caffeinated` (1), `.sugary` (2), `.alcoholic` (4), `static let all: [DrinkTraits]`, `var symbol: String`
  - `var DrinkKind.traits: DrinkTraits = []` (dernier paramètre de l'init membre à membre, par défaut `[]`)
  - `static let DrinkCatalog.builtInTraits: [String: DrinkTraits]`
  - `static func DrinkCatalog.traits(of drinkID: String?, custom: [DrinkKind]) -> DrinkTraits`
  - `static func DrinkCatalog.hasCustomDrink(with trait: DrinkTraits, in custom: [DrinkKind]) -> Bool`

- [ ] **Step 1: Écrire les tests**

Créer `src/HydroBar/HydroBarTests/DrinkTraitsTests.swift` :

```swift
//
//  DrinkTraitsTests.swift
//  HydroBarTests
//
//  Traits des boissons (spec Défis « sans X » § 2) : fixes pour les
//  intégrées, lus par la prise, tolérants à la lecture, gardés par la
//  sauvegarde, départagés de la même façon sur tous les appareils.
//

import Testing
import Foundation
@testable import HydroBar

private let traitsDate = Date(timeIntervalSince1970: 1_790_000_000)

private func traitsCustom(_ id: String, _ traits: DrinkTraits, archived: Bool = false) -> DrinkKind {
    DrinkKind(id: id, name: id.capitalized, symbol: "leaf.fill", tint: DrinkPalette.violet, factor: 1,
              archived: archived, modifiedAt: traitsDate, traits: traits)
}

@Test func drinkTraitsOfBuiltInsAreFixed() {
    let traits = Dictionary(uniqueKeysWithValues: DrinkCatalog.builtIns.map { ($0.id, $0.traits) })
    #expect(traits == ["water": [], "sparkling": [], "tea": .caffeinated, "coffee": .caffeinated,
                       "milk": [], "juice": .sugary, "soda": .sugary, "soup": []])
    // Le soda n'est pas caféiné ; aucune boisson intégrée n'est alcoolisée.
    #expect(!DrinkCatalog.builtIns.contains { $0.traits.contains(.alcoholic) })
    #expect(DrinkTraits.all == [.caffeinated, .sugary, .alcoholic])
}

@Test func drinkTraitsAreReadFromTheIntakeDrink() {
    let beer = traitsCustom("beer", .alcoholic)
    let oldCola = traitsCustom("cola", [.caffeinated, .sugary], archived: true)
    let custom = [beer, oldCola]
    #expect(DrinkCatalog.traits(of: nil, custom: custom) == [])
    #expect(DrinkCatalog.traits(of: "coffee", custom: custom) == .caffeinated)
    #expect(DrinkCatalog.traits(of: "beer", custom: custom) == .alcoholic)
    // Archivée : ses prises passées gardent ses traits.
    #expect(DrinkCatalog.traits(of: "cola", custom: custom) == [.caffeinated, .sugary])
    // Inconnue (version plus récente) : affichée comme de l'eau, sans trait.
    #expect(DrinkCatalog.traits(of: "future", custom: custom) == [])
    #expect(DrinkCatalog.hasCustomDrink(with: .alcoholic, in: custom))
    // Seule la perso archivée est caféinée : elle ne compte pas.
    #expect(!DrinkCatalog.hasCustomDrink(with: .caffeinated, in: custom))
}

@Test func drinkTraitsReadOldFilesAndKeepUnknownBits() throws {
    let decoder = IntakeLogStore.decoder
    let body = #""id":"c1","name":"Kombucha","symbol":"leaf.fill","tint":2,"factor":0.9,"archived":false,"modifiedAt":"2026-09-15T08:00:00Z""#
    // Fichier d'avant les défis « sans X » : pas de champ, aucun trait.
    #expect(try decoder.decode(DrinkKind.self, from: Data("{\(body)}".utf8)).traits == [])
    // Un bit d'une version plus récente (8) est gardé.
    #expect(try decoder.decode(DrinkKind.self, from: Data("{\(body),\"traits\":9}".utf8)).traits
            == DrinkTraits(rawValue: 9))
    // Une valeur illisible ne fait jamais perdre la boisson.
    #expect(try decoder.decode(DrinkKind.self, from: Data("{\(body),\"traits\":\"sucre\"}".utf8)).traits == [])
    #expect(try decoder.decode(DrinkKind.self, from: Data("{\(body),\"traits\":-1}".utf8)).traits == [])
    // Sans trait, rien n'est écrit : le fichier reste celui d'avant.
    let plain = try IntakeLogStore.encoder.encode(traitsCustom("plain", []))
    #expect(!String(decoding: plain, as: UTF8.self).contains("traits"))
    let tagged = traitsCustom("tagged", [.sugary, .alcoholic])
    let encoded = try IntakeLogStore.encoder.encode(tagged)
    #expect(String(decoding: encoded, as: UTF8.self).contains(#""traits":6"#))
    #expect(try decoder.decode(DrinkKind.self, from: encoded) == tagged)
}

@Test func drinkTraitsSurviveABackup() throws {
    let beer = traitsCustom("beer", .alcoholic)
    let log = IntakeLog(events: [IntakeEvent(date: traitsDate, amountMl: 330, drinkID: beer.id, factor: 1)],
                        customDrinks: [beer, traitsCustom("plain", [])])
    let restored = try DataPortability.readBackup(DataPortability.backupJSON(from: log),
                                                  calendar: Calendar(identifier: .gregorian), defaultGoal: 2000)
    #expect(restored.customDrinks == log.customDrinks)
    #expect(restored.customDrinks.first { $0.id == "beer" }?.traits == .alcoholic)
}

@Test func drinkTraitsBreakATieTheSameWayEverywhere() {
    // Même date de modification, seuls les traits diffèrent : les deux
    // appareils gardent la même version, quel que soit l'ordre d'arrivée.
    let plain = traitsCustom("cola", [])
    let tagged = traitsCustom("cola", [.caffeinated, .sugary])
    var first = IntakeLog(customDrinks: [plain])
    first.mergeCustomDrink(tagged)
    var second = IntakeLog(customDrinks: [tagged])
    second.mergeCustomDrink(plain)
    #expect(first.customDrinks == second.customDrinks)
    #expect(first.customDrinks.first?.traits == [.caffeinated, .sugary])
}
```

Dans `src/HydroBar/HydroBarTests/DrinkCatalogTests.swift`, test `everySymbolShipsWithIOS18AndMacOS15`, remplacer :

```swift
    let symbols = Set(DrinkCatalog.builtIns.map(\.symbol) + DrinkCatalog.customSymbols)
```

par :

```swift
    let symbols = Set(DrinkCatalog.builtIns.map(\.symbol) + DrinkCatalog.customSymbols + DrinkTraits.all.map(\.symbol))
```

- [ ] **Step 2: Lancer les tests pour les voir échouer**

Run: TEST. Expected : échec de compilation (`DrinkTraits` inconnu).

- [ ] **Step 3: Écrire l'implémentation**

Créer `src/HydroBar/HydroBarCore/DrinkTraits.swift` :

```swift
//
//  DrinkTraits.swift
//  HydroBar
//
//  Ce que contient une boisson (spec Défis « sans X » § 2) : caféine, sucre,
//  alcool. Fixes pour les boissons intégrées, choisis dans l'éditeur pour
//  une perso. Les défis sur ce qu'on boit les lisent au moment du calcul :
//  ils ne sont jamais figés dans les prises. Pur.
//

import Foundation

/// Masque de bits : un seul entier dans le fichier JSON et dans la fiche
/// `Drink` (champ `traits`), dans un ordre stable. Un bit inconnu, écrit
/// par une version plus récente, est gardé tel quel.
struct DrinkTraits: OptionSet, Hashable, Codable {
    let rawValue: Int

    static let caffeinated = DrinkTraits(rawValue: 1 << 0)
    static let sugary = DrinkTraits(rawValue: 1 << 1)
    static let alcoholic = DrinkTraits(rawValue: 1 << 2)

    /// Les traits de l'éditeur, dans l'ordre d'affichage.
    static let all: [DrinkTraits] = [.caffeinated, .sugary, .alcoholic]

    /// Le symbole de l'interrupteur d'un trait seul, dans l'éditeur.
    var symbol: String {
        switch self {
        case .caffeinated: "cup.and.heat.waves.fill"
        case .sugary: "cube.fill"
        case .alcoholic: "wineglass.fill"
        default: "circle"
        }
    }
}

extension DrinkCatalog {
    /// Traits fixes des boissons intégrées. Le soda n'est pas caféiné :
    /// beaucoup ne le sont pas, et les défis du café parlent de café et de
    /// thé (un cola se crée en boisson perso). Le thé l'est, infusion
    /// comprise, comme avant. Aucune intégrée n'est alcoolisée.
    static let builtInTraits: [String: DrinkTraits] = [
        "tea": .caffeinated, "coffee": .caffeinated, "juice": .sugary, "soda": .sugary,
    ]

    /// Les traits de la boisson d'une prise : `nil` (l'eau) et un
    /// identifiant inconnu n'en ont aucun ; une perso archivée garde les siens.
    static func traits(of drinkID: String?, custom: [DrinkKind]) -> DrinkTraits {
        resolve(drinkID, custom: custom).traits
    }

    /// Une boisson perso encore proposée (non archivée) porte-t-elle ce trait ?
    static func hasCustomDrink(with trait: DrinkTraits, in custom: [DrinkKind]) -> Bool {
        custom.contains { !$0.archived && $0.traits.contains(trait) }
    }
}
```

Dans `src/HydroBar/HydroBarCore/DrinkKind.swift`, remplacer :

```swift
    var archived: Bool
    var modifiedAt: Date

    var isBuiltIn: Bool { DrinkCatalog.builtInIDs.contains(id) }
```

par :

```swift
    var archived: Bool
    var modifiedAt: Date
    /// Caféine, sucre, alcool (`DrinkTraits`) : fixes pour une intégrée,
    /// choisis dans l'éditeur pour une perso. Absents des fichiers et des
    /// fiches d'avant les défis « sans X » : aucun trait.
    var traits: DrinkTraits = []

    var isBuiltIn: Bool { DrinkCatalog.builtInIDs.contains(id) }
```

Remplacer :

```swift
        DrinkKind(id: id, name: name, symbol: symbol, tint: tint, factor: factor,
                  archived: false, modifiedAt: builtInDate)
```

par :

```swift
        DrinkKind(id: id, name: name, symbol: symbol, tint: tint, factor: factor,
                  archived: false, modifiedAt: builtInDate, traits: builtInTraits[id] ?? [])
```

Puis ajouter à la fin du fichier :

```swift

// MARK: - Codage

extension DrinkKind {
    private enum CodingKeys: String, CodingKey {
        case id, name, symbol, tint, factor, archived, modifiedAt, traits
    }

    /// `traits` manque dans les fichiers d'avant les défis « sans X » : aucun
    /// trait. Une valeur illisible (texte, négative) n'en donne aucun non
    /// plus, et ne fait jamais perdre la boisson.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawTraits = (try? container.decodeIfPresent(Int.self, forKey: .traits)) ?? 0
        self.init(id: try container.decode(String.self, forKey: .id),
                  name: try container.decode(String.self, forKey: .name),
                  symbol: try container.decode(String.self, forKey: .symbol),
                  tint: try container.decode(Int.self, forKey: .tint),
                  factor: try container.decode(Double.self, forKey: .factor),
                  archived: try container.decode(Bool.self, forKey: .archived),
                  modifiedAt: try container.decode(Date.self, forKey: .modifiedAt),
                  traits: rawTraits > 0 ? DrinkTraits(rawValue: rawTraits) : [])
    }

    /// Sans trait, rien n'est écrit : le fichier d'une boisson sans trait
    /// reste octet pour octet celui d'avant. Une version précédente ignore
    /// la clé (décodage synthétisé).
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(symbol, forKey: .symbol)
        try container.encode(tint, forKey: .tint)
        try container.encode(factor, forKey: .factor)
        try container.encode(archived, forKey: .archived)
        try container.encode(modifiedAt, forKey: .modifiedAt)
        if !traits.isEmpty { try container.encode(traits.rawValue, forKey: .traits) }
    }
}
```

Dans `src/HydroBar/HydroBarCore/IntakeLog.swift`, remplacer :

```swift
    private static func tieKey(_ drink: DrinkKind) -> String {
        "\(drink.archived)|\(drink.name)|\(drink.symbol)|\(drink.tint)|\(drink.factor)"
    }
```

par :

```swift
    /// Les traits n'y entrent que s'il y en a : la clé d'une boisson sans
    /// trait reste celle des versions précédentes (même départage partout).
    private static func tieKey(_ drink: DrinkKind) -> String {
        let traits = drink.traits.isEmpty ? "" : "|\(drink.traits.rawValue)"
        return "\(drink.archived)|\(drink.name)|\(drink.symbol)|\(drink.tint)|\(drink.factor)" + traits
    }
```

- [ ] **Step 4: Lancer les tests**

Run: TEST puis COUNT. Expected : TEST SUCCEEDED, **720** passed, 0 failed. (`IntakeLogV3Tests` relit déjà un fichier sans `traits` : il doit rester vert.)

- [ ] **Step 5: GARDES, BUILD iOS, LINT, LINT_NEW**

LINT_NEW aussi sur les deux fichiers nouveaux (non suivis). Expected : gardes OK, BUILD SUCCEEDED, lint vide (hors `for_where` d'`IntakeLog.swift`).

- [ ] **Step 6: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/DrinkTraits.swift src/HydroBar/HydroBarCore/DrinkKind.swift src/HydroBar/HydroBarCore/IntakeLog.swift src/HydroBar/HydroBarTests/DrinkTraitsTests.swift src/HydroBar/HydroBarTests/DrinkCatalogTests.swift
git commit -m "Boissons : traits caféine, sucre, alcool, fixes pour les intégrées, gardés par la sauvegarde

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Traits dans la synchro

Spec sans X § 7.

**Files:**
- Modify: `src/HydroBar/HydroBarCore/SyncRecord.swift`
- Modify: `src/HydroBar/HydroBarCore/SyncMapper.swift`
- Modify: `src/HydroBar/HydroBarCore/DrinkBreakdown.swift`
- Create: `src/HydroBar/HydroBarTests/DrinkTraitsSyncTests.swift`

**Interfaces:**
- Consumes: `DrinkTraits` (Task 1), `RecordCodec.encode(_:onto:)`/`decode(_:)`.
- Produces : champ `traits` (`.number`, entier) de la fiche `Drink`, écrit seulement s'il y a des traits ; `SyncRecordKind.drink.fieldKeys` le contient ; `DrinkDemo.kombucha.traits == .caffeinated`.

- [ ] **Step 1: Écrire les tests**

Créer `src/HydroBar/HydroBarTests/DrinkTraitsSyncTests.swift` :

```swift
//
//  DrinkTraitsSyncTests.swift
//  HydroBarTests
//
//  Les traits dans la fiche `Drink` (spec Défis « sans X » § 7) : un champ
//  seulement s'il y a des traits, même version de format, fiches anciennes
//  ou illisibles gardées, champ effacé quand on les retire, champ inconnu
//  ignoré (c'est ainsi qu'une version précédente lit `traits`).
//

import Testing
import Foundation
import CloudKit
@testable import HydroBar

private let syncDate = Date(timeIntervalSince1970: 1_790_000_000)
private let plainCola = DrinkKind(id: "cola", name: "Cola", symbol: "takeoutbag.and.cup.and.straw.fill",
                                  tint: DrinkPalette.red, factor: 0.6, archived: false, modifiedAt: syncDate)
private var taggedCola: DrinkKind {
    var drink = plainCola
    drink.traits = [.caffeinated, .sugary]
    return drink
}

@Test func drinkTraitsTravelInTheDrinkRecord() {
    // Sans trait, la fiche est celle des versions précédentes.
    #expect(SyncMapper.record(for: plainCola).fields["traits"] == nil)
    let record = SyncMapper.record(for: taggedCola)
    #expect(record.fields["traits"] == .number(3))
    // Pas de nouvelle version de format : les versions précédentes liraient
    // sinon toutes les fiches comme « plus récentes » et les ignoreraient.
    #expect(record.schema == 3)
    #expect(SyncRecordKind.drink.fieldKeys.contains("traits"))
    #expect(SyncMapper.decode(record) == .drink(taggedCola))
}

@Test func drinkTraitsMissingOrGarbledKeepTheDrink() {
    var record = SyncMapper.record(for: taggedCola)
    record.fields["traits"] = nil
    #expect(SyncMapper.decode(record) == .drink(plainCola))
    for garbled: SyncValue in [.number(-1), .number(1.5), .string("sucre"), .date(syncDate)] {
        record.fields["traits"] = garbled
        #expect(SyncMapper.decode(record) == .drink(plainCola))
    }
}

@Test func drinkTraitsClearOnTheServerAndUnknownFieldsAreIgnored() {
    let tagged = RecordCodec.encode(SyncMapper.record(for: taggedCola), onto: nil)
    #expect(tagged.object(forKey: "traits") as? Double == 3)
    #expect(RecordCodec.decode(tagged) == SyncMapper.record(for: taggedCola))
    // Retirer tous les traits efface le champ de la fiche connue.
    let cleared = RecordCodec.encode(SyncMapper.record(for: plainCola), onto: tagged)
    #expect(cleared.object(forKey: "traits") == nil)
    // Un champ que cette version ne connaît pas est ignoré, la boisson reste.
    let future = RecordCodec.encode(SyncMapper.record(for: taggedCola), onto: nil)
    future.setObject("x" as NSString, forKey: "futureField")
    #expect(RecordCodec.decode(future) == SyncMapper.record(for: taggedCola))
}
```

- [ ] **Step 2: Lancer les tests pour les voir échouer**

Run: TEST. Expected : TEST FAILED, `drinkTraitsTravelInTheDrinkRecord` et `drinkTraitsClearOnTheServerAndUnknownFieldsAreIgnored` en échec (pas de champ `traits`).

- [ ] **Step 3: Écrire l'implémentation**

Dans `src/HydroBar/HydroBarCore/SyncRecord.swift`, remplacer :

```swift
        case .drink: return ["name", "symbol", "tint", "factor", "archived", "modifiedAt"]
```

par :

```swift
        // `traits` (défis « sans X ») : une version précédente ne le lit pas
        // et ne l'envoie pas, il reste donc sur le serveur.
        case .drink: return ["name", "symbol", "tint", "factor", "archived", "modifiedAt", "traits"]
```

Dans `src/HydroBar/HydroBarCore/SyncMapper.swift`, remplacer :

```swift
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
```

par :

```swift
    static func record(for drink: DrinkKind) -> SyncRecord {
        var fields: [String: SyncValue] = [
            "name": .string(drink.name),
            "symbol": .string(drink.symbol),
            "tint": .number(Double(drink.tint)),
            "factor": .number(drink.factor),
            "archived": .number(drink.archived ? 1 : 0),
            "modifiedAt": .date(drink.modifiedAt),
        ]
        // Sans trait, pas de champ : la fiche reste celle des versions précédentes.
        if !drink.traits.isEmpty { fields["traits"] = .number(Double(drink.traits.rawValue)) }
        return SyncRecord(kind: .drink, name: drink.id, fields: fields)
    }
```

Puis remplacer :

```swift
            let tintIndex = Int(exactly: tint).flatMap { DrinkPalette.tints.indices.contains($0) ? $0 : nil }
            return .drink(DrinkKind(id: record.name, name: name, symbol: symbol,
                                    tint: tintIndex ?? DrinkPalette.water, factor: factor,
                                    archived: archived != 0, modifiedAt: modifiedAt))
```

par :

```swift
            let tintIndex = Int(exactly: tint).flatMap { DrinkPalette.tints.indices.contains($0) ? $0 : nil }
            // Absent (version précédente) ou illisible : aucun trait, la boisson reste.
            let rawTraits = fields["traits"]?.number.flatMap { Int(exactly: $0) } ?? 0
            return .drink(DrinkKind(id: record.name, name: name, symbol: symbol,
                                    tint: tintIndex ?? DrinkPalette.water, factor: factor,
                                    archived: archived != 0, modifiedAt: modifiedAt,
                                    traits: rawTraits > 0 ? DrinkTraits(rawValue: rawTraits) : []))
```

Dans `src/HydroBar/HydroBarCore/DrinkBreakdown.swift`, remplacer :

```swift
    /// Une boisson perso de démonstration, d'identifiant fixe.
    static let kombucha = DrinkKind(id: "6D1F0C2E-0000-4000-8000-000000000001", name: "Kombucha",
                                    symbol: "leaf.fill", tint: DrinkPalette.violet, factor: 0.9,
                                    archived: false, modifiedAt: Date(timeIntervalSince1970: 0))
```

par :

```swift
    /// Une boisson perso de démonstration, d'identifiant fixe. Caféinée (thé
    /// fermenté) : Réglages › Boissons montre un trait sur une perso, et
    /// l'aller-retour `CKRecord` des tests couvre le champ `traits`.
    static let kombucha = DrinkKind(id: "6D1F0C2E-0000-4000-8000-000000000001", name: "Kombucha",
                                    symbol: "leaf.fill", tint: DrinkPalette.violet, factor: 0.9,
                                    archived: false, modifiedAt: Date(timeIntervalSince1970: 0),
                                    traits: .caffeinated)
```

- [ ] **Step 4: Lancer les tests**

Run: TEST puis COUNT. Expected : TEST SUCCEEDED, **723** passed, 0 failed (`everyKindSurvivesACKRecordRoundTrip` et `SyncConvergenceTests` passent avec la Kombucha caféinée).

- [ ] **Step 5: GARDES, BUILD iOS, BUILD App Store Mac, LINT, LINT_NEW**

Expected : gardes OK, deux BUILD SUCCEEDED, lint vide.

- [ ] **Step 6: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/SyncRecord.swift src/HydroBar/HydroBarCore/SyncMapper.swift src/HydroBar/HydroBarCore/DrinkBreakdown.swift src/HydroBar/HydroBarTests/DrinkTraitsSyncTests.swift
git commit -m "Synchro : champ traits de la fiche Drink, sans nouvelle version de format

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: Les défis sur ce qu'on boit (Core) et leurs textes

Spec sans X § 3, § 4 (ordre, textes), § 5. Les textes entrent ici : ajouter des cas à `ChallengeID` rend non exhaustifs les `switch` de `ChallengeText`, qui doivent changer dans le même commit.

**Files:**
- Modify: `src/HydroBar/HydroBarCore/Challenge.swift`
- Create: `src/HydroBar/HydroBarCore/Challenge+Drinks.swift`
- Modify: `src/HydroBar/HydroBarUI/ChallengeText.swift`
- Modify: `src/HydroBar/HydroBarTests/ChallengeTests.swift`
- Create: `src/HydroBar/HydroBarTests/ChallengeDrinkTests.swift`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings`

**Interfaces:**
- Consumes: `DrinkCatalog.traits(of:custom:)`, `DrinkCatalog.hasCustomDrink(with:in:)` (Task 1), `IntakeLog.customDrinks`, `ActiveWindow.wallClock(hour:on:calendar:)`, `SanteDebug.challengeProgress(arguments:now:calendar:)`.
- Produces :
  - `ChallengeID` : cas `coffeeCap`, `noSoda`, `lessSugar`, `noAlcohol` ; ordre `wakeGlass, waterFirst, spread, noEveningCatchUp, regularDays, lessAfternoonCoffee, coffeeCap, noSoda, lessSugar, noAlcohol`
  - `var ChallengeID.isAboutDrinks: Bool`, `static var ChallengeID.rhythm: [ChallengeID]`, `static var ChallengeID.drinks: [ChallengeID]`
  - `var Challenge.DayContext.customDrinks: [DrinkKind] = []`
  - `static let Challenge.caffeineCap = 2`, `static let Challenge.sodaID = "soda"`
  - `static func Challenge.offending(_:events:context:) -> [IntakeEvent]`, `isWithinDrinkLimit(_:events:context:) -> Bool`, `isDrinkRuleMet(_:events:context:) -> Bool`
  - `static func Challenge.needsDrinkTagHint(_ id: ChallengeID, customDrinks: [DrinkKind]) -> Bool`
  - Retire `Challenge.caffeinatedDrinks`.

- [ ] **Step 1: Écrire les tests**

Dans `src/HydroBar/HydroBarTests/ChallengeTests.swift`, supprimer le test entier (il passe, réécrit, dans le nouveau fichier) :

```swift
@Test func challengeLessAfternoonCoffeeIgnoresCustomDrinks() {
    // Une boisson perso n'est pas classée caféinée en v1.
    #expect(firstDay(.lessAfternoonCoffee, [drink(at(9), 200, "coffee"), drink(at(15), 300, "custom-1")]) == .done)
    #expect(firstDay(.lessAfternoonCoffee, [drink(at(9)), drink(at(14, 30), 200, "tea")]) == .missed)
    #expect(firstDay(.lessAfternoonCoffee, []) == .missed)
}
```

et, dans son en-tête, remplacer `//  Les 6 défis jour par jour (spec Santé § 6.1) : règles, jours manqués` / `//  neutres, journée en cours, changement d'heure, boissons perso ignorées.` par :

```swift
//  Les défis du rythme jour par jour (spec Santé § 6.1) : règles, jours
//  manqués neutres, journée en cours, changement d'heure. Les défis sur ce
//  qu'on boit : ChallengeDrinkTests.
```

Créer `src/HydroBar/HydroBarTests/ChallengeDrinkTests.swift` :

```swift
//
//  ChallengeDrinkTests.swift
//  HydroBarTests
//
//  Les défis sur ce qu'on boit (spec Défis « sans X » § 3 à § 5) : règles
//  lues dans les traits, jour sans prise non compté, jugement en fin de
//  journée, départ le lendemain après un écart, ordre des listes, indice
//  de « Sans alcool », valeurs brutes synchronisées.
//

import Testing
import Foundation
@testable import HydroBar

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private func at(_ hour: Int, _ minute: Int = 0, day: Int = 14) -> Date {
    paris.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
}

/// Heures actives 8 h – 22 h, objectif 2 L.
private let workDay = Challenge.Day(startHour: 8, endHour: 22, goalMl: 2_000)
private let epoch = Date(timeIntervalSince1970: 0)
private let beer = DrinkKind(id: "beer", name: "Bière", symbol: "mug.fill", tint: DrinkPalette.amber, factor: 0.9,
                             archived: false, modifiedAt: epoch, traits: .alcoholic)
private let cola = DrinkKind(id: "cola", name: "Cola", symbol: "takeoutbag.and.cup.and.straw.fill", tint: DrinkPalette.red,
                             factor: 0.6, archived: false, modifiedAt: epoch, traits: [.caffeinated, .sugary])
private let infusion = DrinkKind(id: "infusion", name: "Infusion", symbol: "leaf.fill", tint: DrinkPalette.sage,
                                 factor: 1, archived: false, modifiedAt: epoch)
private let customDrinks = [beer, cola, infusion]

private func sip(_ date: Date, _ drinkID: String? = nil) -> IntakeEvent {
    IntakeEvent(date: date, amountMl: 250, drinkID: drinkID)
}

private func week(_ id: ChallengeID, _ events: [IntakeEvent], now: Date) -> [ChallengeDayState] {
    Challenge.evaluate(id, log: IntakeLog(events: events, customDrinks: customDrinks), start: at(0), now: now,
                       activeHours: { _ in workDay }, calendar: paris)
}

/// Le 14 décembre, vu le lendemain matin.
private func judged(_ id: ChallengeID, _ events: [IntakeEvent]) -> ChallengeDayState {
    week(id, events, now: at(9, day: 15))[0]
}

private func firstDay(_ id: ChallengeID, _ events: [IntakeEvent], now: Date) -> Date {
    Challenge.startDay(for: id, log: IntakeLog(events: events, customDrinks: customDrinks), now: now,
                       activeHours: { _ in workDay }, calendar: paris)
}

@Test func challengeLessAfternoonCoffeeCountsCaffeinatedCustomDrinks() {
    // Le café du matin ne compte pas ; une perso sans trait non plus.
    #expect(judged(.lessAfternoonCoffee, [sip(at(9), "coffee"), sip(at(15), "infusion")]) == .done)
    // Changement : une perso marquée « Caféine » compte après 14 h.
    #expect(judged(.lessAfternoonCoffee, [sip(at(9)), sip(at(15), "cola")]) == .missed)
    #expect(judged(.lessAfternoonCoffee, [sip(at(9)), sip(at(14, 30), "tea")]) == .missed)
    #expect(judged(.lessAfternoonCoffee, []) == .missed)
}

@Test func challengeNoSodaOnlyLooksAtTheBuiltInSoda() {
    #expect(judged(.noSoda, [sip(at(9)), sip(at(12), "juice")]) == .done)
    #expect(judged(.noSoda, [sip(at(9)), sip(at(20), "soda")]) == .missed)
    // Un cola perso n'est pas « le soda » : il compte pour « Moins de sucre ».
    #expect(judged(.noSoda, [sip(at(9), "cola")]) == .done)
    // Un jour sans prise ne compte pas : ne pas ouvrir l'app ne « gagne » pas.
    #expect(judged(.noSoda, []) == .missed)
}

@Test func challengeLessSugarRefusesSodaJuiceAndSugaryCustomDrinks() {
    #expect(judged(.lessSugar, [sip(at(9)), sip(at(13), "coffee"), sip(at(16), "milk")]) == .done)
    #expect(judged(.lessSugar, [sip(at(9)), sip(at(10), "juice")]) == .missed)
    #expect(judged(.lessSugar, [sip(at(9), "soda")]) == .missed)
    #expect(judged(.lessSugar, [sip(at(9)), sip(at(19), "cola")]) == .missed)
    #expect(judged(.lessSugar, []) == .missed)
}

@Test func challengeCoffeeCapAllowsTwoCaffeinatedDrinks() {
    #expect(judged(.coffeeCap, [sip(at(8), "coffee"), sip(at(16), "tea")]) == .done)
    // Deux cafés et rien d'autre : il y a bien une prise, la limite tient.
    #expect(judged(.coffeeCap, [sip(at(8), "coffee"), sip(at(10), "coffee")]) == .done)
    #expect(judged(.coffeeCap, [sip(at(8), "coffee"), sip(at(9), "infusion"), sip(at(10), "coffee")]) == .done)
    // La troisième, perso caféinée comprise, dépasse.
    #expect(judged(.coffeeCap, [sip(at(8), "coffee"), sip(at(10), "tea"), sip(at(17), "cola")]) == .missed)
    #expect(judged(.coffeeCap, []) == .missed)
}

@Test func challengeNoAlcoholReadsTheAlcoholTrait() {
    #expect(judged(.noAlcohol, [sip(at(9)), sip(at(19), "cola")]) == .done)
    #expect(judged(.noAlcohol, [sip(at(9)), sip(at(20), "beer")]) == .missed)
    #expect(judged(.noAlcohol, []) == .missed)
}

@Test func challengeDrinkRulesWaitForTheEndOfTheDay() {
    let water = [sip(at(10))]
    for id in ChallengeID.drinks {
        #expect(Challenge.waitsForEndOfDay(id))
        // Une prise plus tardive pourrait encore défaire la journée.
        #expect(week(id, water, now: at(16))[0] == .open)
        #expect(week(id, water, now: at(22, 5))[0] == .done)
    }
    // Un écart ne se signale pas en direct : « en cours » jusqu'à minuit,
    // puis neutre (« missed », affiché gris) le lendemain.
    let excess = water + [sip(at(11), "soda")]
    #expect(week(.noSoda, excess, now: at(16))[0] == .open)
    #expect(week(.noSoda, excess, now: at(22, 5))[0] == .open)
    #expect(week(.noSoda, excess, now: at(9, day: 15))[0] == .missed)
}

@Test func challengeDrinkRulesStartTomorrowAfterAnExcessToday() {
    let today = at(0)
    let tomorrow = at(0, day: 15)
    // Pas d'écart : aujourd'hui, même tard (une prise d'eau suffira).
    #expect(firstDay(.noSoda, [sip(at(9), "juice")], now: at(21)) == today)
    #expect(firstDay(.noSoda, [sip(at(9), "soda")], now: at(21)) == tomorrow)
    #expect(firstDay(.lessSugar, [sip(at(9), "juice")], now: at(10)) == tomorrow)
    #expect(firstDay(.noAlcohol, [sip(at(19), "beer")], now: at(20)) == tomorrow)
    #expect(firstDay(.coffeeCap, [sip(at(8), "coffee"), sip(at(11), "tea")], now: at(12)) == today)
    #expect(firstDay(.coffeeCap, [sip(at(8), "coffee"), sip(at(11), "tea"), sip(at(14), "cola")], now: at(15)) == tomorrow)
    // Une prise datée après maintenant (horloge d'un autre appareil) ne compte pas encore.
    #expect(firstDay(.noSoda, [sip(at(22), "soda")], now: at(21)) == today)
}

@Test func challengeListsShowTheRhythmThenWhatYouDrink() {
    #expect(ChallengeID.rhythm == [.wakeGlass, .waterFirst, .spread, .noEveningCatchUp, .regularDays])
    #expect(ChallengeID.drinks == [.lessAfternoonCoffee, .coffeeCap, .noSoda, .lessSugar, .noAlcohol])
    #expect(ChallengeID.allCases == ChallengeID.rhythm + ChallengeID.drinks)
    // L'indice de « Sans alcool » tant qu'aucune perso proposée n'est alcoolisée.
    var archivedBeer = beer
    archivedBeer.archived = true
    #expect(Challenge.needsDrinkTagHint(.noAlcohol, customDrinks: []))
    #expect(Challenge.needsDrinkTagHint(.noAlcohol, customDrinks: [cola, infusion, archivedBeer]))
    #expect(!Challenge.needsDrinkTagHint(.noAlcohol, customDrinks: customDrinks))
    #expect(!ChallengeID.allCases.contains { $0 != .noAlcohol && Challenge.needsDrinkTagHint($0, customDrinks: []) })
}

@Test func challengeDrinkIDsTravelAndScreenshot() throws {
    // Valeurs brutes synchronisées. Une version précédente qui ne les connaît
    // pas lit `nil` (aucun défi affiché), jamais un plantage.
    #expect(ChallengeID.drinks.map(\.rawValue) == ["lessAfternoonCoffee", "coffeeCap", "noSoda", "lessSugar", "noAlcohol"])
    for id in ChallengeID.drinks {
        let active = ActiveChallenge(id: id, start: at(10), calendar: paris)
        #expect(active.encoded() == #"{"id":"\#(id.rawValue)","start":"2026-12-14"}"#)
        #expect(ActiveChallenge.decode(active.encoded()) == active)
    }
    #expect(ActiveChallenge.decode(#"{"id":"noJuggling","start":"2026-12-14"}"#) == nil)
    // Historique : la réussite d'un défi inconnu reste une chaîne, comptée pour aucun.
    let records = [ChallengeRecord(id: "noAlcohol", end: "2026-12-20", days: 6),
                   ChallengeRecord(id: "noJuggling", end: "2026-12-27", days: 5)]
    #expect(ChallengeHistory.decode(ChallengeHistory.encode(records)) == records)
    #expect(ChallengeHistory.successCount(of: .noAlcohol, in: records) == 1)
    // Captures : `-HBChallenge noAlcohol:3`.
    let progress = try #require(SanteDebug.challengeProgress(arguments: ["app", "-HBChallenge", "noAlcohol:3"],
                                                             now: at(15), calendar: paris))
    #expect(progress.id == .noAlcohol && progress.dayNumber == 3)
}
```

- [ ] **Step 2: Lancer les tests pour les voir échouer**

Run: TEST. Expected : échec de compilation (`noSoda`, `ChallengeID.drinks`, `needsDrinkTagHint` inconnus).

- [ ] **Step 3: Écrire l'implémentation (Core)**

Dans `src/HydroBar/HydroBarCore/Challenge.swift` :

1. En-tête, remplacer :

```swift
//  Défis calmes (spec Santé § 6.1) : six défis d'une semaine, réussis à
//  5 jours sur 7. Pur : la règle d'un jour se juge sur les prises réelles
```

par :

```swift
//  Défis calmes (spec Santé § 6.1) : dix défis d'une semaine, réussis à
//  5 jours sur 7 (les cinq sur ce qu'on boit : Challenge+Drinks.swift).
//  Pur : la règle d'un jour se juge sur les prises réelles
```

2. Remplacer :

```swift
enum ChallengeID: String, CaseIterable, Codable, Identifiable {
    case wakeGlass, waterFirst, spread, noEveningCatchUp, lessAfternoonCoffee, regularDays

    var id: String { rawValue }
}
```

par :

```swift
/// L'ordre des cas est celui des listes : le rythme, puis ce qu'on boit
/// (`isAboutDrinks`). Les valeurs brutes, synchronisées, ne changent jamais.
enum ChallengeID: String, CaseIterable, Codable, Identifiable {
    case wakeGlass, waterFirst, spread, noEveningCatchUp, regularDays
    case lessAfternoonCoffee, coffeeCap, noSoda, lessSugar, noAlcohol

    var id: String { rawValue }
}
```

3. Remplacer :

```swift
    struct DayContext {
        let day: Date
        let window: ActiveWindow
        let goalMl: Double
        let calendar: Calendar
    }
```

par :

```swift
    struct DayContext {
        let day: Date
        let window: ActiveWindow
        let goalMl: Double
        let calendar: Calendar
        /// Les boissons perso du journal, pour leurs traits (défis sur ce qu'on boit).
        var customDrinks: [DrinkKind] = []
    }
```

4. Supprimer :

```swift
    /// Boissons caféinées du catalogue intégré ; les boissons perso ne sont
    /// pas classées en v1.
    static let caffeinatedDrinks: Set<String> = ["coffee", "tea"]
```

5. Dans `evaluate`, remplacer :

```swift
            let context = DayContext(day: day, window: window, goalMl: rules.goalMl, calendar: calendar)
```

par :

```swift
            let context = DayContext(day: day, window: window, goalMl: rules.goalMl, calendar: calendar,
                                     customDrinks: log.customDrinks)
```

6. Remplacer :

```swift
    static func waitsForEndOfDay(_ id: ChallengeID) -> Bool {
        id == .noEveningCatchUp || id == .lessAfternoonCoffee
    }
```

par :

```swift
    static func waitsForEndOfDay(_ id: ChallengeID) -> Bool {
        id == .noEveningCatchUp || id.isAboutDrinks
    }
```

7. Dans `isMet`, remplacer :

```swift
        case .lessAfternoonCoffee:
            guard !events.isEmpty,
                  let afternoon = ActiveWindow.wallClock(hour: afternoonHour, on: day, calendar: calendar)
            else { return false }
            return !events.contains { $0.date >= afternoon && caffeinatedDrinks.contains($0.drinkID ?? "") }
```

par :

```swift
        case .lessAfternoonCoffee, .coffeeCap, .noSoda, .lessSugar, .noAlcohol:
            return isDrinkRuleMet(id, events: events, context: context)
```

8. Dans `startDay`, remplacer :

```swift
        let context = DayContext(day: today, window: window, goalMl: rules.goalMl, calendar: calendar)
```

par :

```swift
        let context = DayContext(day: today, window: window, goalMl: rules.goalMl, calendar: calendar,
                                 customDrinks: log.customDrinks)
```

9. Dans le commentaire de `canStillSucceed`, remplacer :

```swift
    /// - lessAfternoonCoffee : tant qu'aucun café ni thé n'a été bu après
    ///   14 h (une prise d'eau suffit ensuite) ;
```

par :

```swift
    /// - défis sur ce qu'on boit : tant que la limite tient (aucune prise
    ///   interdite, au plus deux caféinées pour « Café plafonné ») ; une
    ///   prise d'eau suffit ensuite ;
```

et dans son `switch`, remplacer :

```swift
        case .lessAfternoonCoffee:
            guard let afternoon = ActiveWindow.wallClock(hour: afternoonHour, on: day, calendar: calendar) else { return true }
            return !events.contains { $0.date >= afternoon && caffeinatedDrinks.contains($0.drinkID ?? "") }
```

par :

```swift
        case .lessAfternoonCoffee, .coffeeCap, .noSoda, .lessSugar, .noAlcohol:
            return isWithinDrinkLimit(id, events: events, context: context)
```

Créer `src/HydroBar/HydroBarCore/Challenge+Drinks.swift` :

```swift
//
//  Challenge+Drinks.swift
//  HydroBar
//
//  Les défis sur ce qu'on boit (spec Défis « sans X » § 3) : « Moins de café
//  l'après-midi », « Café plafonné », « Sans soda », « Moins de sucre »,
//  « Sans alcool ». Ils lisent les traits des boissons (`DrinkTraits`) au
//  moment du calcul, demandent au moins une prise réelle dans la journée
//  (un jour sans prise ne « gagne » pas) et se jugent en fin de journée
//  (`waitsForEndOfDay`). Pur.
//

import Foundation

extension ChallengeID {
    /// Défi sur ce qu'on boit plutôt que sur le rythme : second groupe des listes.
    var isAboutDrinks: Bool {
        switch self {
        case .lessAfternoonCoffee, .coffeeCap, .noSoda, .lessSugar, .noAlcohol: true
        case .wakeGlass, .waterFirst, .spread, .noEveningCatchUp, .regularDays: false
        }
    }

    /// « Votre rythme », dans l'ordre des listes.
    static var rhythm: [ChallengeID] { allCases.filter { !$0.isAboutDrinks } }
    /// « Ce que vous buvez », dans l'ordre des listes.
    static var drinks: [ChallengeID] { allCases.filter(\.isAboutDrinks) }
}

extension Challenge {
    /// « Café plafonné » : au plus deux prises caféinées dans la journée
    /// (en nombre de prises, pas en volume).
    static let caffeineCap = 2
    /// « Sans soda » vise le soda intégré : aucun trait ne dit « soda ».
    static let sodaID = "soda"

    /// La règle d'un défi sur ce qu'on boit : au moins une prise, et la limite tenue.
    static func isDrinkRuleMet(_ id: ChallengeID, events: [IntakeEvent], context: DayContext) -> Bool {
        !events.isEmpty && isWithinDrinkLimit(id, events: events, context: context)
    }

    /// Vrai tant que la limite tient : aucune prise interdite, ou au plus
    /// `caffeineCap` pour « Café plafonné ». Une prise à venir ne peut que la
    /// dépasser : c'est aussi « peut encore réussir » (`canStillSucceed`).
    static func isWithinDrinkLimit(_ id: ChallengeID, events: [IntakeEvent], context: DayContext) -> Bool {
        offending(id, events: events, context: context).count <= (id == .coffeeCap ? caffeineCap : 0)
    }

    /// Les prises du jour qui comptent contre le défi ; aucune pour un défi du rythme.
    static func offending(_ id: ChallengeID, events: [IntakeEvent], context: DayContext) -> [IntakeEvent] {
        func has(_ trait: DrinkTraits, _ event: IntakeEvent) -> Bool {
            DrinkCatalog.traits(of: event.drinkID, custom: context.customDrinks).contains(trait)
        }
        switch id {
        case .lessAfternoonCoffee:
            guard let afternoon = ActiveWindow.wallClock(hour: afternoonHour, on: context.day, calendar: context.calendar)
            else { return [] }
            return events.filter { $0.date >= afternoon && has(.caffeinated, $0) }
        case .coffeeCap: return events.filter { has(.caffeinated, $0) }
        case .noSoda: return events.filter { $0.drinkID == sodaID }
        case .lessSugar: return events.filter { has(.sugary, $0) }
        case .noAlcohol: return events.filter { has(.alcoholic, $0) }
        case .wakeGlass, .waterFirst, .spread, .noEveningCatchUp, .regularDays: return []
        }
    }

    /// « Sans alcool » quand aucune boisson perso proposée n'est marquée
    /// « Alcool » : une ligne sous sa règle renvoie à l'éditeur de boisson.
    static func needsDrinkTagHint(_ id: ChallengeID, customDrinks: [DrinkKind]) -> Bool {
        id == .noAlcohol && !DrinkCatalog.hasCustomDrink(with: .alcoholic, in: customDrinks)
    }
}
```

- [ ] **Step 4: Écrire les textes**

Dans `src/HydroBar/HydroBarUI/ChallengeText.swift`, remplacer le `switch` de `name(_:)` :

```swift
        case .noEveningCatchUp: String(localized: "No Evening Catch-Up", comment: "Challenge name")
        case .lessAfternoonCoffee: String(localized: "Less Afternoon Coffee", comment: "Challenge name")
        case .regularDays: String(localized: "5 Steady Days", comment: "Challenge name")
        }
```

par :

```swift
        case .noEveningCatchUp: String(localized: "No Evening Catch-Up", comment: "Challenge name")
        case .regularDays: String(localized: "5 Steady Days", comment: "Challenge name")
        case .lessAfternoonCoffee: String(localized: "Less Afternoon Coffee", comment: "Challenge name")
        case .coffeeCap: String(localized: "Capped Coffee", comment: "Challenge name")
        case .noSoda: String(localized: "No Soda", comment: "Challenge name")
        case .lessSugar: String(localized: "Less Sugar", comment: "Challenge name")
        case .noAlcohol: String(localized: "No Alcohol", comment: "Challenge name")
        }
```

Et dans `rule(_:)`, remplacer :

```swift
        case .lessAfternoonCoffee:
            String(format: String(localized: "No coffee or tea after %@, with at least one drink during the day.",
                                  comment: "Challenge rule; %@ is an hour (2 PM)"),
                   hourText(Challenge.afternoonHour))
        case .regularDays:
            String(localized: "At least half of the day's goal.", comment: "Challenge rule")
        }
```

par :

```swift
        case .regularDays:
            String(localized: "At least half of the day's goal.", comment: "Challenge rule")
        case .lessAfternoonCoffee:
            String(format: String(localized: "No coffee, tea or other caffeinated drink after %@, with at least one drink during the day.",
                                  comment: "Challenge rule; %@ is an hour (2 PM)"),
                   hourText(Challenge.afternoonHour))
        case .coffeeCap:
            String(localized: "At most \(Challenge.caffeineCap) coffees, teas or other caffeinated drinks, with at least one drink during the day.",
                   comment: "Challenge rule; the number is the daily cap (2)")
        case .noSoda:
            String(localized: "No soda, with at least one drink during the day.", comment: "Challenge rule")
        case .lessSugar:
            String(localized: "No soda, juice or other sugary drink, with at least one drink during the day.", comment: "Challenge rule")
        case .noAlcohol:
            String(localized: "No alcoholic drink, with at least one drink during the day.", comment: "Challenge rule")
        }
```

Écrire `build/strings-t3.json` puis ADD_STRINGS et STRINGS_FIX :

```json
[
  {"key": "Capped Coffee", "comment": "Challenge name",
   "de": "Kaffee in Maßen", "es": "Café con límite", "fr": "Café plafonné", "it": "Caffè con limite",
   "ja": "コーヒーの上限", "nl": "Koffie met mate", "pt": "Café com limite", "zh-Hans": "咖啡限量"},
  {"key": "No Soda", "comment": "Challenge name",
   "de": "Ohne Limonade", "es": "Sin refrescos", "fr": "Sans soda", "it": "Senza bibite gassate",
   "ja": "炭酸飲料なし", "nl": "Geen frisdrank", "pt": "Sem refrigerante", "zh-Hans": "不喝汽水"},
  {"key": "Less Sugar", "comment": "Challenge name",
   "de": "Weniger Zucker", "es": "Menos azúcar", "fr": "Moins de sucre", "it": "Meno zuccheri",
   "ja": "糖分を控える", "nl": "Minder suiker", "pt": "Menos açúcar", "zh-Hans": "少糖"},
  {"key": "No Alcohol", "comment": "Challenge name",
   "de": "Ohne Alkohol", "es": "Sin alcohol", "fr": "Sans alcool", "it": "Senza alcol",
   "ja": "お酒なし", "nl": "Geen alcohol", "pt": "Sem álcool", "zh-Hans": "不喝酒"},
  {"key": "No coffee, tea or other caffeinated drink after %@, with at least one drink during the day.",
   "comment": "Challenge rule; %@ is an hour (2 PM)",
   "de": "Kein Kaffee, Tee oder anderes koffeinhaltiges Getränk nach %@, mit mindestens einem Getränk tagsüber.",
   "es": "Nada de café, té ni otras bebidas con cafeína después de las %@, con al menos una bebida durante el día.",
   "fr": "Ni café, ni thé, ni autre boisson caféinée après %@, avec au moins une prise dans la journée.",
   "it": "Niente caffè, tè o altre bevande con caffeina dopo le %@, con almeno una bevuta durante il giorno.",
   "ja": "%@以降はコーヒー、紅茶などカフェイン入りの飲み物を飲まず、日中に1回以上飲む。",
   "nl": "Geen koffie, thee of ander drankje met cafeïne na %@, met minstens één drankje overdag.",
   "pt": "Nada de café, chá ou outra bebida com cafeína depois das %@, com pelo menos uma bebida durante o dia.",
   "zh-Hans": "%@以后不喝咖啡、茶或其他含咖啡因饮料，且白天至少喝一次。"},
  {"key": "At most %lld coffees, teas or other caffeinated drinks, with at least one drink during the day.",
   "comment": "Challenge rule; the number is the daily cap (2)",
   "de": "Höchstens %lld Kaffees, Tees oder andere koffeinhaltige Getränke, mit mindestens einem Getränk tagsüber.",
   "es": "Como mucho %lld cafés, tés u otras bebidas con cafeína, con al menos una bebida durante el día.",
   "fr": "Au plus %lld cafés, thés ou autres boissons caféinées, avec au moins une prise dans la journée.",
   "it": "Al massimo %lld caffè, tè o altre bevande con caffeina, con almeno una bevuta durante il giorno.",
   "ja": "コーヒー、紅茶などカフェイン入りの飲み物は%lld杯までにして、日中に1回以上飲む。",
   "nl": "Hooguit %lld koffie, thee of andere drankjes met cafeïne, met minstens één drankje overdag.",
   "pt": "No máximo %lld cafés, chás ou outras bebidas com cafeína, com pelo menos uma bebida durante o dia.",
   "zh-Hans": "咖啡、茶或其他含咖啡因饮料最多 %lld 杯，且白天至少喝一次。"},
  {"key": "No soda, with at least one drink during the day.", "comment": "Challenge rule",
   "de": "Keine Limonade, mit mindestens einem Getränk tagsüber.",
   "es": "Nada de refrescos, con al menos una bebida durante el día.",
   "fr": "Aucun soda, avec au moins une prise dans la journée.",
   "it": "Niente bibite gassate, con almeno una bevuta durante il giorno.",
   "ja": "炭酸飲料を飲まず、日中に1回以上飲む。",
   "nl": "Geen frisdrank, met minstens één drankje overdag.",
   "pt": "Nada de refrigerante, com pelo menos uma bebida durante o dia.",
   "zh-Hans": "不喝汽水，且白天至少喝一次。"},
  {"key": "No soda, juice or other sugary drink, with at least one drink during the day.", "comment": "Challenge rule",
   "de": "Keine Limonade, kein Saft und kein anderes süßes Getränk, mit mindestens einem Getränk tagsüber.",
   "es": "Nada de refrescos, zumos ni otras bebidas azucaradas, con al menos una bebida durante el día.",
   "fr": "Ni soda, ni jus, ni autre boisson sucrée, avec au moins une prise dans la journée.",
   "it": "Niente bibite gassate, succhi o altre bevande zuccherate, con almeno una bevuta durante il giorno.",
   "ja": "炭酸飲料、ジュース、その他の甘い飲み物を飲まず、日中に1回以上飲む。",
   "nl": "Geen frisdrank, sap of ander zoet drankje, met minstens één drankje overdag.",
   "pt": "Nada de refrigerante, suco ou outra bebida açucarada, com pelo menos uma bebida durante o dia.",
   "zh-Hans": "不喝汽水、果汁或其他含糖饮料，且白天至少喝一次。"},
  {"key": "No alcoholic drink, with at least one drink during the day.", "comment": "Challenge rule",
   "de": "Kein alkoholisches Getränk, mit mindestens einem Getränk tagsüber.",
   "es": "Ninguna bebida alcohólica, con al menos una bebida durante el día.",
   "fr": "Aucune boisson alcoolisée, avec au moins une prise dans la journée.",
   "it": "Nessuna bevanda alcolica, con almeno una bevuta durante il giorno.",
   "ja": "アルコール飲料を飲まず、日中に1回以上飲む。",
   "nl": "Geen alcoholisch drankje, met minstens één drankje overdag.",
   "pt": "Nenhuma bebida alcoólica, com pelo menos uma bebida durante o dia.",
   "zh-Hans": "不喝含酒精饮料，且白天至少喝一次。"}
]
```

L'ancienne clé `"No coffee or tea after %@, with at least one drink during the day."` reste dans le catalogue ; Xcode la marquera `stale`.

- [ ] **Step 5: Lancer les tests**

Run: TEST puis COUNT. Expected : TEST SUCCEEDED, **731** passed (9 nouveaux, 1 retiré), 0 failed. `ChallengeStartTests` (dont `challengeLessAfternoonCoffeeStartsTomorrowAfterAnAfternoonCoffee`) et `challengeTextNamesEveryChallenge` (dix noms distincts) restent verts.

- [ ] **Step 6: Vérifier**

Run: GARDES, BUILD iOS, BUILD App Store Mac, LINT, LINT_NEW (aussi sur les deux fichiers nouveaux), STRINGS (vide).
SIM puis (relire chaque image) :
- SHOT `-HBScreen today -HBChallenge noAlcohol:3` → `build/t3-today.png` : la pastille « Sans alcool · Jour 3 sur 7 » sous la légende, petit anneau aux deux septièmes.
- SHOT `-HBScreen today -HBChallenge coffeeCap:0` → `build/t3-tomorrow.png` : « Café plafonné · Commence demain ».
- SIZE `accessibility-medium`, SHOT `-HBScreen today -HBChallenge lessSugar:5` → `build/t3-a11y.png` : nom et état sur deux lignes, rien de tronqué. SIZE `large`.

- [ ] **Step 7: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/Challenge.swift src/HydroBar/HydroBarCore/Challenge+Drinks.swift src/HydroBar/HydroBarUI/ChallengeText.swift src/HydroBar/HydroBarTests/ChallengeTests.swift src/HydroBar/HydroBarTests/ChallengeDrinkTests.swift src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "Défis : Sans soda, Moins de sucre, Café plafonné, Sans alcool ; les défis du café lisent les traits

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: Les traits dans l'éditeur et la liste des boissons (iPhone et Mac)

Spec sans X § 6.

**Files:**
- Create: `src/HydroBar/HydroBarUI/DrinkTraitText.swift`
- Modify: `src/HydroBar/HydroBarUI/DrinkEditor.swift`
- Modify: `src/HydroBar/HydroBarCore/DrinkKind.swift`
- Modify: `src/HydroBar/HydroBariOS/DrinksSettingsForm.swift`
- Modify: `src/HydroBar/HydroBar/DrinksSettingsPage.swift`
- Modify: `src/HydroBar/HydroBarTests/DrinkCatalogTests.swift`
- Create: `src/HydroBar/HydroBarTests/DrinkTraitTextTests.swift`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings`

**Interfaces:**
- Consumes: `DrinkTraits` (Task 1), `ChallengeText.name(_:)` (Task 3).
- Produces :
  - `static func DrinkCatalog.newCustom(name:symbol:tint:factor:traits: DrinkTraits = [], now:) -> DrinkKind?`
  - `static func DrinkCatalog.applyingEdits(to:name:symbol:tint:factor:traits: DrinkTraits) -> DrinkKind?` (paramètre obligatoire : l'oublier effacerait les traits)
  - `enum DrinkTraitText { static func name(_:) -> String; static var footer: String; static func detail(of:) -> String }`

- [ ] **Step 1: Écrire les tests**

Créer `src/HydroBar/HydroBarTests/DrinkTraitTextTests.swift` :

```swift
//
//  DrinkTraitTextTests.swift
//  HydroBarTests
//
//  Les traits en mots (spec Défis « sans X » § 6) : trois noms, le détail
//  de la liste des boissons, le pied de section de l'éditeur. Indépendant
//  de la langue du Mac hôte.
//

import Testing
import Foundation
@testable import HydroBar

@Test func drinkTraitTextNamesTheTraitsAndListsThem() throws {
    let names = DrinkTraits.all.map(DrinkTraitText.name)
    #expect(Set(names).count == 3)
    #expect(names.allSatisfy { !$0.isEmpty })
    // Eau : le coefficient seul. Café : le coefficient, puis « Caféine ».
    #expect(!DrinkTraitText.detail(of: DrinkCatalog.water).contains("·"))
    let coffee = try #require(DrinkCatalog.builtIn("coffee"))
    #expect(DrinkTraitText.detail(of: coffee).hasSuffix(" · " + DrinkTraitText.name(.caffeinated)))
    // Plusieurs traits : dans l'ordre de l'éditeur.
    var cola = coffee
    cola.traits = [.sugary, .caffeinated]
    let suffix = " · " + DrinkTraitText.name(.caffeinated) + " · " + DrinkTraitText.name(.sugary)
    #expect(DrinkTraitText.detail(of: cola).hasSuffix(suffix))
    #expect(DrinkTraitText.footer.contains(ChallengeText.name(.lessSugar)))
    #expect(DrinkTraitText.footer.contains(ChallengeText.name(.noAlcohol)))
}
```

Dans `src/HydroBar/HydroBarTests/DrinkCatalogTests.swift`, test `savingAnEditorKeepsWhatChangedElsewhereAndNeverUnarchives`, remplacer :

```swift
    #expect(DrinkCatalog.applyingEdits(to: archived, name: "Kombu", symbol: "leaf.fill",
                                       tint: 0, factor: 1) == nil)
    #expect(DrinkCatalog.applyingEdits(to: nil, name: "Kombu", symbol: "leaf.fill", tint: 0, factor: 1) == nil)

    // Toujours là : seuls les champs de l'éditeur changent.
    let edited = try #require(DrinkCatalog.applyingEdits(to: opened, name: "Kombu", symbol: "mug.fill",
                                                         tint: 2, factor: 0.5))
```

par :

```swift
    #expect(DrinkCatalog.applyingEdits(to: archived, name: "Kombu", symbol: "leaf.fill",
                                       tint: 0, factor: 1, traits: []) == nil)
    #expect(DrinkCatalog.applyingEdits(to: nil, name: "Kombu", symbol: "leaf.fill", tint: 0, factor: 1, traits: []) == nil)

    // Toujours là : seuls les champs de l'éditeur changent.
    let edited = try #require(DrinkCatalog.applyingEdits(to: opened, name: "Kombu", symbol: "mug.fill",
                                                         tint: 2, factor: 0.5, traits: [.caffeinated, .sugary]))
```

et ajouter, après `#expect(edited.tint == 2 && edited.factor == 0.5)` :

```swift
    #expect(edited.traits == [.caffeinated, .sugary])
    let beer = DrinkCatalog.newCustom(name: "Bière", symbol: "mug.fill", tint: 2, factor: 0.9, traits: .alcoholic, now: now)
    #expect(beer?.traits == .alcoholic)
```

- [ ] **Step 2: Lancer les tests pour les voir échouer**

Run: TEST. Expected : échec de compilation (`DrinkTraitText` inconnu, argument `traits:` en trop).

- [ ] **Step 3: Écrire l'implémentation (Core)**

Dans `src/HydroBar/HydroBarCore/DrinkKind.swift`, remplacer :

```swift
    static func applyingEdits(to current: DrinkKind?, name: String, symbol: String,
                              tint: Int, factor: Double) -> DrinkKind? {
        guard var drink = current, !drink.archived else { return nil }
        drink.name = name
        drink.symbol = symbol
        drink.tint = tint
        drink.factor = factor
        return drink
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
```

par :

```swift
    static func applyingEdits(to current: DrinkKind?, name: String, symbol: String,
                              tint: Int, factor: Double, traits: DrinkTraits) -> DrinkKind? {
        guard var drink = current, !drink.archived else { return nil }
        drink.name = name
        drink.symbol = symbol
        drink.tint = tint
        drink.factor = factor
        drink.traits = traits
        return drink
    }

    /// Nouvelle boisson perso ; `nil` si le nom n'est pas valide. Un symbole
    /// hors liste ou une teinte inconnue prennent la première valeur.
    static func newCustom(name: String, symbol: String, tint: Int, factor: Double,
                          traits: DrinkTraits = [], now: Date) -> DrinkKind? {
        guard let name = validatedName(name) else { return nil }
        return DrinkKind(id: UUID().uuidString,
                         name: name,
                         symbol: customSymbols.contains(symbol) ? symbol : customSymbols[0],
                         tint: DrinkPalette.tints.indices.contains(tint) ? tint : DrinkPalette.water,
                         factor: snappedFactor(factor),
                         archived: false,
                         modifiedAt: now,
                         traits: traits)
    }
```

- [ ] **Step 4: Écrire l'implémentation (UI)**

Créer `src/HydroBar/HydroBarUI/DrinkTraitText.swift` :

```swift
//
//  DrinkTraitText.swift
//  HydroBar
//
//  Les traits d'une boisson en mots (spec Défis « sans X » § 6), communs à
//  l'iPhone et au Mac : l'éditeur de boisson et la liste Réglages › Boissons.
//

import Foundation

enum DrinkTraitText {
    static func name(_ trait: DrinkTraits) -> String {
        switch trait {
        case .caffeinated: String(localized: "Caffeine", comment: "Drink trait: the drink contains caffeine (drink editor, drinks list)")
        case .sugary: String(localized: "Sugar", comment: "Drink trait: the drink is sugary (drink editor, drinks list)")
        case .alcoholic: String(localized: "Alcohol", comment: "Drink trait: the drink contains alcohol (drink editor, drinks list)")
        default: ""
        }
    }

    /// Sous la section « Contient » de l'éditeur.
    static var footer: String {
        String(format: String(localized: "Challenges like “%1$@” or “%2$@” take this into account.",
                              comment: "Drink editor: footer under Contains; %1$@ and %2$@ are challenge names (Less Sugar, No Alcohol)"),
               ChallengeText.name(.lessSugar), ChallengeText.name(.noAlcohol))
    }

    /// Sous le nom dans Réglages › Boissons : « Compte pour 80 % », puis les
    /// traits dans l'ordre de l'éditeur (« Compte pour 80 % · Caféine »).
    static func detail(of drink: DrinkKind) -> String {
        let counts = String(format: String(localized: "Counts as %@", comment: "Drink factor, e.g. Counts as 80 %"),
                            drink.factor.formatted(.percent.precision(.fractionLength(0))))
        return ([counts] + DrinkTraits.all.filter { drink.traits.contains($0) }.map(name)).joined(separator: " · ")
    }
}
```

Dans `src/HydroBar/HydroBarUI/DrinkEditor.swift` :

1. En-tête, remplacer :

```swift
//  Création et modification d'une boisson perso (spec § 3.2) : nom (1 à 30
//  caractères), icône (liste fermée), teinte (palette), coefficient (0 à
//  120 %, pas de 5 %). « Supprimer » archive. Feuille aux couleurs du système.
```

par :

```swift
//  Création et modification d'une boisson perso (spec § 3.2) : nom (1 à 30
//  caractères), ce qu'elle contient (caféine, sucre, alcool : spec Défis
//  « sans X » § 6), icône (liste fermée), teinte (palette), coefficient (0 à
//  120 %, pas de 5 %). « Supprimer » archive. Feuille aux couleurs du système.
```

2. Remplacer :

```swift
    @State private var factor: Double
    @State private var confirmsDelete = false
```

par :

```swift
    @State private var factor: Double
    @State private var traits: DrinkTraits
    @State private var confirmsDelete = false
```

3. Remplacer :

```swift
        _factor = State(initialValue: original?.factor ?? 1)
    }
```

par :

```swift
        _factor = State(initialValue: original?.factor ?? 1)
        _traits = State(initialValue: original?.traits ?? [])
    }
```

4. Remplacer :

```swift
                    .onChange(of: name) { _, value in
                        if value.count > DrinkCatalog.maxNameLength { name = String(value.prefix(DrinkCatalog.maxNameLength)) }
                    }
            }

            Section {
                symbolGrid
```

par :

```swift
                    .onChange(of: name) { _, value in
                        if value.count > DrinkCatalog.maxNameLength { name = String(value.prefix(DrinkCatalog.maxNameLength)) }
                    }
            }

            traitsSection

            Section {
                symbolGrid
```

5. Ajouter, avant `/// Six colonnes de symboles ; celui choisi prend la teinte.` :

```swift
    /// Sous le nom : ce qui définit la boisson, et ce que l'indice de « Sans
    /// alcool » demande de cocher dès la création.
    private var traitsSection: some View {
        Section {
            ForEach(DrinkTraits.all, id: \.rawValue) { trait in
                Toggle(isOn: binding(for: trait)) {
                    Label { Text(verbatim: DrinkTraitText.name(trait)) } icon: { Image(systemName: trait.symbol) }
                }
            }
        } header: {
            Text("Contains", comment: "Drink editor: section above Caffeine, Sugar and Alcohol")
        } footer: {
            Text(verbatim: DrinkTraitText.footer)
        }
    }

    /// Un trait de l'éditeur. Les bits inconnus (version plus récente) restent.
    private func binding(for trait: DrinkTraits) -> Binding<Bool> {
        Binding(get: { traits.contains(trait) },
                set: { isOn in
                    if isOn { traits.insert(trait) } else { traits.remove(trait) }
                })
    }

```

6. Dans `save()`, remplacer :

```swift
            if let drink = DrinkCatalog.applyingEdits(to: current, name: name, symbol: symbol,
                                                      tint: tint, factor: factor) {
                manager.saveCustomDrink(drink)
            }
        } else if let drink = DrinkCatalog.newCustom(name: name, symbol: symbol, tint: tint, factor: factor, now: Date()) {
```

par :

```swift
            if let drink = DrinkCatalog.applyingEdits(to: current, name: name, symbol: symbol,
                                                      tint: tint, factor: factor, traits: traits) {
                manager.saveCustomDrink(drink)
            }
        } else if let drink = DrinkCatalog.newCustom(name: name, symbol: symbol, tint: tint, factor: factor,
                                                     traits: traits, now: Date()) {
```

Dans `src/HydroBar/HydroBariOS/DrinksSettingsForm.swift`, fonction `row(_:)`, remplacer :

```swift
                Text(String(format: String(localized: "Counts as %@", comment: "Drink factor, e.g. Counts as 80 %"),
                            drink.factor.formatted(.percent.precision(.fractionLength(0)))))
                    .font(.footnote)
```

par :

```swift
                // « Compte pour 80 % · Caféine » : les traits des intégrées aussi.
                Text(verbatim: DrinkTraitText.detail(of: drink))
                    .font(.footnote)
```

Dans `src/HydroBar/HydroBar/DrinksSettingsPage.swift`, fonction `row(_:)`, remplacer :

```swift
                Text(String(format: String(localized: "Counts as %@", comment: "Drink factor, e.g. Counts as 80 %"),
                            drink.factor.formatted(.percent.precision(.fractionLength(0)))))
                    .font(.subheadline)
```

par :

```swift
                // « Compte pour 80 % · Caféine » : les traits des intégrées aussi.
                Text(verbatim: DrinkTraitText.detail(of: drink))
                    .font(.subheadline)
```

et remplacer `.frame(width: 440, height: 600)` par `.frame(width: 440, height: 680)` (la section « Contient » ajoute trois lignes).

Écrire `build/strings-t4.json` puis ADD_STRINGS et STRINGS_FIX :

```json
[
  {"key": "Contains", "comment": "Drink editor: section above Caffeine, Sugar and Alcohol",
   "de": "Enthält", "es": "Contiene", "fr": "Contient", "it": "Contiene",
   "ja": "含まれるもの", "nl": "Bevat", "pt": "Contém", "zh-Hans": "含有"},
  {"key": "Caffeine", "comment": "Drink trait: the drink contains caffeine (drink editor, drinks list)",
   "de": "Koffein", "es": "Cafeína", "fr": "Caféine", "it": "Caffeina",
   "ja": "カフェイン", "nl": "Cafeïne", "pt": "Cafeína", "zh-Hans": "咖啡因"},
  {"key": "Sugar", "comment": "Drink trait: the drink is sugary (drink editor, drinks list)",
   "de": "Zucker", "es": "Azúcar", "fr": "Sucre", "it": "Zucchero",
   "ja": "糖分", "nl": "Suiker", "pt": "Açúcar", "zh-Hans": "糖"},
  {"key": "Alcohol", "comment": "Drink trait: the drink contains alcohol (drink editor, drinks list)",
   "de": "Alkohol", "es": "Alcohol", "fr": "Alcool", "it": "Alcol",
   "ja": "アルコール", "nl": "Alcohol", "pt": "Álcool", "zh-Hans": "酒精"},
  {"key": "Challenges like “%1$@” or “%2$@” take this into account.",
   "comment": "Drink editor: footer under Contains; %1$@ and %2$@ are challenge names (Less Sugar, No Alcohol)",
   "de": "Challenges wie „%1$@“ oder „%2$@“ berücksichtigen das.",
   "es": "Retos como «%1$@» o «%2$@» lo tienen en cuenta.",
   "fr": "Les défis comme « %1$@ » ou « %2$@ » en tiennent compte.",
   "it": "Sfide come «%1$@» o «%2$@» ne tengono conto.",
   "ja": "「%1$@」や「%2$@」などのチャレンジで使われます。",
   "nl": "Uitdagingen zoals ‘%1$@’ of ‘%2$@’ houden hier rekening mee.",
   "pt": "Desafios como “%1$@” ou “%2$@” levam isso em conta.",
   "zh-Hans": "“%1$@”或“%2$@”等挑战会用到这些信息。"}
]
```

- [ ] **Step 5: Lancer les tests**

Run: TEST puis COUNT. Expected : TEST SUCCEEDED, **732** passed, 0 failed.

- [ ] **Step 6: Vérifier**

Run: GARDES, BUILD iOS, BUILD App Store Mac, LINT, LINT_NEW (aussi sur les deux fichiers nouveaux), STRINGS (vide).
SIM puis (relire chaque image) :
- SHOT `-HBScreen settings -HBSettings drinks` → `build/t4-drinks.png` : Thé / Infusion et Café « Compte pour 90 % · Caféine », « Compte pour 80 % · Caféine » ; Jus et Soda « … · Sucre » ; Eau, Lait sans trait ; dans « Mes boissons », Kombucha « Compte pour 90 % · Caféine ».
- SHOT `-HBScreen settings -HBSettings newDrink` → `build/t4-editor.png` : sous le champ du nom, la section « CONTIENT » avec « Caféine » (tasse fumante), « Sucre » (cube), « Alcool » (verre à vin), interrupteurs éteints ; pied « Les défis comme « Moins de sucre » ou « Sans alcool » en tiennent compte. ».
- SIZE `accessibility-medium`, SHOT `-HBScreen settings -HBSettings newDrink` → `build/t4-editor-a11y.png` : libellés entiers, interrupteurs alignés. SIZE `large`.
- Mac : pas de capture (Global Constraints). L'éditeur est le même fichier ; la liste Mac est couverte par BUILD App Store Mac et la recette.

- [ ] **Step 7: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarUI/DrinkTraitText.swift src/HydroBar/HydroBarUI/DrinkEditor.swift src/HydroBar/HydroBarCore/DrinkKind.swift src/HydroBar/HydroBariOS/DrinksSettingsForm.swift src/HydroBar/HydroBar/DrinksSettingsPage.swift src/HydroBar/HydroBarTests/DrinkCatalogTests.swift src/HydroBar/HydroBarTests/DrinkTraitTextTests.swift src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "Éditeur de boisson : section Contient (caféine, sucre, alcool), traits dans la liste des boissons

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: Listes de défis en deux groupes, indice de « Sans alcool » (iPhone et Mac)

Spec sans X § 4.

**Files:**
- Modify: `src/HydroBar/HydroBarUI/ChallengeText.swift`
- Modify: `src/HydroBar/HydroBariOS/ChallengesSettingsForm.swift`
- Modify: `src/HydroBar/HydroBar/ChallengesSettingsCard.swift`
- Modify: `src/HydroBar/HydroBar/ChallengeCardMac.swift`
- Modify: `src/HydroBar/HydroBarTests/ChallengeTextTests.swift`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings`

**Interfaces:**
- Consumes: `ChallengeID.rhythm`, `ChallengeID.drinks`, `Challenge.needsDrinkTagHint(_:customDrinks:)`, `Challenge.caffeineCap` (Task 3), `DrinkTraitText.name(_:)` (Task 4), `manager.customDrinks`.
- Produces : `static var ChallengeText.rhythmGroup: String`, `static var ChallengeText.drinksGroup: String`, `static var ChallengeText.alcoholTagHint: String`.

- [ ] **Step 1: Écrire le test**

Dans `src/HydroBar/HydroBarTests/ChallengeTextTests.swift`, ajouter à la fin :

```swift
@Test func challengeTextGroupsRulesAndTheAlcoholHint() {
    #expect(Set([ChallengeText.rhythmGroup, ChallengeText.drinksGroup]).count == 2)
    // Cinq règles distinctes pour les défis sur ce qu'on boit ; le plafond est écrit.
    #expect(Set(ChallengeID.drinks.map(ChallengeText.rule)).count == ChallengeID.drinks.count)
    #expect(ChallengeText.rule(.coffeeCap).contains(String(Challenge.caffeineCap)))
    // L'indice nomme l'interrupteur tel que l'éditeur l'affiche, dans toutes les langues.
    #expect(ChallengeText.alcoholTagHint.contains(DrinkTraitText.name(.alcoholic)))
}
```

- [ ] **Step 2: Lancer les tests pour les voir échouer**

Run: TEST. Expected : échec de compilation (`rhythmGroup` inconnu).

- [ ] **Step 3: Écrire l'implémentation**

Dans `src/HydroBar/HydroBarUI/ChallengeText.swift`, ajouter avant `/// Le bilan doux du lendemain du 7e jour.` :

```swift
    /// Titres des deux groupes des listes (`ChallengeID.rhythm`, `.drinks`).
    static var rhythmGroup: String {
        String(localized: "Your Rhythm", comment: "Challenges list: group of the challenges about when you drink")
    }

    static var drinksGroup: String {
        String(localized: "What You Drink", comment: "Challenges list: group of the challenges about what you drink")
    }

    /// Sous « Sans alcool » tant qu'aucune boisson perso proposée n'est
    /// marquée « Alcool » (`Challenge.needsDrinkTagHint`).
    static var alcoholTagHint: String {
        String(localized: "No drink contains alcohol yet: turn on “Alcohol” when you create or edit a drink.",
               comment: "Challenges list: hint under No Alcohol while no custom drink is marked as containing alcohol")
    }

```

Remplacer **tout** `src/HydroBar/HydroBariOS/ChallengesSettingsForm.swift` par :

```swift
//
//  ChallengesSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Défis (spec Santé § 6.2–6.3, spec Défis « sans X » § 4) : les
//  dix défis en deux groupes (votre rythme, ce que vous buvez), leur règle et
//  « Réussi 2 fois » ; un seul défi à la fois. Sous « Sans alcool », un indice
//  tant qu'aucune boisson n'est marquée « Alcool ». Et la suggestion sur
//  Aujourd'hui, éteinte par défaut.
//

import SwiftUI

struct ChallengesSettingsForm: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        let running = manager.isChallengeRunning()
        let current = manager.activeChallenge?.id
        Form {
            Section {
                ForEach(ChallengeID.rhythm) { id in
                    row(id, running: running, isCurrent: running && current == id)
                }
            } header: {
                Text(verbatim: ChallengeText.rhythmGroup)
            }
            Section {
                ForEach(ChallengeID.drinks) { id in
                    row(id, running: running, isCurrent: running && current == id)
                }
            } header: {
                Text(verbatim: ChallengeText.drinksGroup)
            } footer: {
                if running {
                    Text("Give up the current challenge to choose another.",
                         comment: "Challenges footer while a challenge runs")
                } else {
                    Text("One challenge at a time, for a week: 5 days out of 7 and it's done.",
                         comment: "Challenges footer")
                }
            }
            Section {
                Toggle(isOn: Binding(get: { manager.showsChallengeSuggestion },
                                     set: { manager.showsChallengeSuggestion = $0 })) {
                    Text("Show a Challenge Suggestion on Today", comment: "Toggle: show a challenge suggestion card")
                }
            }
        }
        .navigationTitle(Text("Challenges", comment: "Settings section: calm challenges"))
    }

    private func row(_ id: ChallengeID, running: Bool, isCurrent: Bool) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: ChallengeText.name(id))
                    .layoutPriority(1)
                Text(verbatim: ChallengeText.rule(id))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if Challenge.needsDrinkTagHint(id, customDrinks: manager.customDrinks) {
                    Text(verbatim: ChallengeText.alcoholTagHint)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if let count = ChallengeText.successCount(manager.challengeSuccessCount(id)) {
                    Text(verbatim: count)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            if isCurrent {
                Group {
                    if manager.isChallengeScheduled() {
                        Text(verbatim: ChallengeText.startsTomorrow)
                    } else {
                        Text("In progress", comment: "Challenge day state, or the challenge being followed")
                    }
                }
                .foregroundStyle(.secondary)
            } else {
                Button { manager.startChallenge(id) } label: {
                    Text("Start", comment: "Button: start a challenge today")
                        .font(.subheadline)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .controlSize(.small)
                .fixedSize()
                .disabled(running)
            }
        }
    }
}

#Preview {
    NavigationStack { ChallengesSettingsForm(manager: .shared) }
}
```

Remplacer **tout** `src/HydroBar/HydroBar/ChallengesSettingsCard.swift` par :

```swift
//
//  ChallengesSettingsCard.swift
//  HydroBar
//
//  Carte « Défis » de la page Hydratation (Mac, spec Santé § 6.2–6.3, spec
//  Défis « sans X » § 4) : les dix défis en deux groupes (votre rythme, ce que
//  vous buvez), « Commencer » (un seul à la fois), « Réussi 2 fois », l'indice
//  de « Sans alcool », et la suggestion dans le popover. Le défi est
//  synchronisé avec l'iPhone.
//

import SwiftUI

struct ChallengesSettingsCard: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        let running = manager.isChallengeRunning()
        let current = manager.activeChallenge?.id
        SettingsCard(title: Text("Challenges", comment: "Settings section: calm challenges"),
                     footer: running
                         ? Text("Give up the current challenge to choose another.",
                                comment: "Challenges footer while a challenge runs")
                         : Text("One challenge at a time, for a week: 5 days out of 7 and it's done.",
                                comment: "Challenges footer")) {
            groupTitle(ChallengeText.rhythmGroup)
            ForEach(ChallengeID.rhythm) { id in row(id, running: running, current: current) }
            groupTitle(ChallengeText.drinksGroup)
            ForEach(ChallengeID.drinks) { id in row(id, running: running, current: current) }
            Toggle(isOn: Binding(get: { manager.showsChallengeSuggestion },
                                 set: { manager.showsChallengeSuggestion = $0 })) {
                Text("Show a Challenge Suggestion on Today", comment: "Toggle: show a challenge suggestion card")
            }
        }
    }

    /// Titre d'un groupe : une ligne de la carte, sans contrôle.
    private func groupTitle(_ title: String) -> some View {
        Text(verbatim: title)
            .font(Theme.Font.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
    }

    private func row(_ id: ChallengeID, running: Bool, current: ChallengeID?) -> some View {
        LabeledContent {
            if running && current == id {
                Group {
                    if manager.isChallengeScheduled() {
                        Text(verbatim: ChallengeText.startsTomorrow)
                    } else {
                        Text("In progress", comment: "Challenge day state, or the challenge being followed")
                    }
                }
                .foregroundStyle(.secondary)
            } else {
                Button { manager.startChallenge(id) } label: {
                    Text("Start", comment: "Button: start a challenge today")
                }
                .disabled(running)
            }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: ChallengeText.name(id))
                Text(verbatim: [ChallengeText.rule(id), ChallengeText.successCount(manager.challengeSuccessCount(id))]
                    .compactMap { $0 }.joined(separator: " · "))
                    .font(Theme.Font.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if Challenge.needsDrinkTagHint(id, customDrinks: manager.customDrinks) {
                    Text(verbatim: ChallengeText.alcoholTagHint)
                        .font(Theme.Font.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
```

Dans `src/HydroBar/HydroBar/ChallengeCardMac.swift`, remplacer :

```swift
    /// Les six défis en menu : en choisir un le commence aujourd'hui.
    private func chooser<ChooserLabel: View>(@ViewBuilder label: () -> ChooserLabel) -> some View {
        Menu {
            ForEach(ChallengeID.allCases) { id in
                Button { manager.startChallenge(id) } label: { Text(verbatim: ChallengeText.name(id)) }
            }
        } label: {
            label()
        }
    }
```

par :

```swift
    /// Les dix défis en menu, en deux sections : en choisir un le commence
    /// aujourd'hui (ou demain, `Challenge.startDay`).
    private func chooser<ChooserLabel: View>(@ViewBuilder label: () -> ChooserLabel) -> some View {
        Menu {
            Section {
                ForEach(ChallengeID.rhythm) { id in
                    Button { manager.startChallenge(id) } label: { Text(verbatim: ChallengeText.name(id)) }
                }
            } header: {
                Text(verbatim: ChallengeText.rhythmGroup)
            }
            Section {
                ForEach(ChallengeID.drinks) { id in
                    Button { manager.startChallenge(id) } label: { Text(verbatim: ChallengeText.name(id)) }
                }
            } header: {
                Text(verbatim: ChallengeText.drinksGroup)
            }
        } label: {
            label()
        }
    }
```

Écrire `build/strings-t5.json` puis ADD_STRINGS et STRINGS_FIX :

```json
[
  {"key": "Your Rhythm", "comment": "Challenges list: group of the challenges about when you drink",
   "de": "Dein Rhythmus", "es": "Tu ritmo", "fr": "Votre rythme", "it": "Il tuo ritmo",
   "ja": "リズム", "nl": "Je ritme", "pt": "Seu ritmo", "zh-Hans": "你的节奏"},
  {"key": "What You Drink", "comment": "Challenges list: group of the challenges about what you drink",
   "de": "Was du trinkst", "es": "Lo que bebes", "fr": "Ce que vous buvez", "it": "Cosa bevi",
   "ja": "飲むもの", "nl": "Wat je drinkt", "pt": "O que você bebe", "zh-Hans": "你喝什么"},
  {"key": "No drink contains alcohol yet: turn on “Alcohol” when you create or edit a drink.",
   "comment": "Challenges list: hint under No Alcohol while no custom drink is marked as containing alcohol",
   "de": "Noch kein Getränk enthält Alkohol: Schalte „Alkohol“ ein, wenn du ein Getränk erstellst oder bearbeitest.",
   "es": "Ninguna bebida contiene alcohol todavía: activa «Alcohol» al crear o editar una bebida.",
   "fr": "Aucune boisson ne contient encore d'alcool : activez « Alcool » en créant ou en modifiant une boisson.",
   "it": "Nessuna bevanda contiene ancora alcol: attiva «Alcol» quando crei o modifichi una bevanda.",
   "ja": "アルコールを含む飲み物はまだありません。飲み物を作成・編集するときに「アルコール」をオンにしてください。",
   "nl": "Nog geen drankje bevat alcohol: zet ‘Alcohol’ aan als je een drankje maakt of bewerkt.",
   "pt": "Nenhuma bebida contém álcool ainda: ative “Álcool” ao criar ou editar uma bebida.",
   "zh-Hans": "还没有含酒精的饮料：创建或编辑饮料时打开“酒精”。"}
]
```

- [ ] **Step 4: Lancer les tests**

Run: TEST puis COUNT. Expected : TEST SUCCEEDED, **733** passed, 0 failed.

- [ ] **Step 5: Vérifier**

Run: GARDES, BUILD iOS, BUILD App Store Mac, LINT, LINT_NEW, STRINGS (vide).
SIM puis (relire chaque image ; la liste dépasse l'écran, d'où la petite taille) :
- SIZE `extra-small`, SHOT `-HBScreen settings -HBSettings challenges` → `build/t5-challenges.png` : en-tête « VOTRE RYTHME » et ses cinq défis, puis « CE QUE VOUS BUVEZ » (au moins son début). SIZE `large`.
- SHOT `-HBScreen settings -HBSettings challenges` → `build/t5-challenges-large.png` : « 5 jours réguliers » en dernier du premier groupe, boutons « Commencer » sur une ligne.
- La ligne d'indice sous « Sans alcool » (bas de liste) n'est pas atteignable sans défiler : elle est dans la recette (§ 13). Le journal de démonstration n'a aucune boisson alcoolisée : elle doit s'y afficher.
- Mac : pas de capture (Global Constraints) ; carte et menu couverts par BUILD App Store Mac et la recette.

- [ ] **Step 6: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarUI/ChallengeText.swift src/HydroBar/HydroBariOS/ChallengesSettingsForm.swift src/HydroBar/HydroBar/ChallengesSettingsCard.swift src/HydroBar/HydroBar/ChallengeCardMac.swift src/HydroBar/HydroBarTests/ChallengeTextTests.swift src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "Défis : listes en deux groupes sur l'iPhone et le Mac, indice sous Sans alcool

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 6: Recette sur les appareils et vérification finale

**Files:**
- Modify: `docs/TESTFLIGHT_IOS.md`
- Modify: `docs/PUBLICATION_MAC_APP_STORE.md`

**Interfaces:** Consumes : tout ce qui précède. Produces : § 13 de la recette, étape CloudKit.

- [ ] **Step 1: § 13 de la recette**

Dans `docs/TESTFLIGHT_IOS.md`, avant « ## Arguments de lancement de débogage », ajouter :

```markdown
## 13. Défis « sans X » et traits des boissons (spec 2026-12-16)

Spec : `docs/superpowers/specs/2026-12-16-defis-sans-x-design.md`. iPhone **et**
Mac. **Étape Apple avant TestFlight** : dans la console CloudKit (développement),
le type `Drink` doit avoir le champ `traits` (Int64). Il apparaît au premier envoi
d'une boisson marquée depuis un build de développement signé ; sinon, l'ajouter à
la main. Puis **Deploy Schema Changes** vers la production. Sans cela, en
production, l'envoi d'une boisson marquée échoue.

- **Liste des boissons** (iPhone et Mac) : sous chaque boisson, « Compte pour 80 %
  · Caféine » pour le Café, « · Caféine » pour Thé / Infusion, « · Sucre » pour Jus
  et Soda ; rien pour Eau, Eau gazeuse, Lait, Soupe.
- **Éditeur** (iPhone) : « Nouvelle boisson », nom « Bière », section « Contient »
  juste sous le nom, activer « Alcool », enregistrer. La liste affiche « · Alcool ».
  VoiceOver lit « Alcool, interrupteur, activé ». Aux tailles d'accessibilité, les
  libellés restent entiers.
- **Synchro** : la Bière arrive sur le Mac avec « · Alcool » ; l'ouvrir dans
  l'éditeur Mac : « Alcool » est activé, la feuille montre tout sans couper.
  Désactiver « Alcool » sur le Mac : l'iPhone perd « · Alcool ».
- **Listes de défis** (Réglages › Défis sur l'iPhone, carte Défis de Réglages ›
  Hydratation sur le Mac) : deux groupes, « Votre rythme » (cinq défis, « 5 jours
  réguliers » en dernier) puis « Ce que vous buvez » (Moins de café l'après-midi,
  Café plafonné, Sans soda, Moins de sucre, Sans alcool). Popover Mac, « Choisir un
  défi » : deux sections titrées.
- **Indice de « Sans alcool »** : sans boisson alcoolisée, la ligne « Aucune boisson
  ne contient encore d'alcool : activez « Alcool » en créant ou en modifiant une
  boisson. » s'affiche sous la règle (iPhone et Mac) ; elle disparaît dès que la
  Bière est marquée, et revient si on la supprime (archive). Le défi se lance dans
  les deux cas.
- **Un écart, puis le départ** : boire un Soda, puis lancer « Sans soda » : « Commence
  demain » (carte, détail, popover, réglages, sur les deux appareils). Sans soda bu,
  il commence le jour même, même le soir.
- **Café plafonné** : deux cafés dans la journée, le jour reste « En cours » jusqu'à
  la fin des heures actives, puis il est validé. Un troisième (ou un thé) : le
  lendemain, le jour est « Non compté », gris, jamais rouge.
- **Jour sans prise** : un jour où rien n'est noté n'est pas validé, pour aucun des
  cinq défis.
- **Moins de café l'après-midi (changement)** : marquer la Kombucha (ou une perso)
  « Caféine », en boire à 15 h : le jour n'est pas validé. La règle dit « Ni café, ni
  thé, ni autre boisson caféinée après 14 h… ».
- **Sauvegarde** : Réglages › Données › exporter la sauvegarde ; dans le fichier, la
  Bière porte `"traits":4`. Une boisson sans trait n'a pas de champ `traits`.
- **Version précédente** (si un ancien build TestFlight est installé sur un second
  appareil) : lancer « Sans alcool » sur le nouveau ; l'ancien n'affiche aucun défi
  et ne plante pas. Renommer la Bière sur l'ancien : sur le nouveau, elle garde
  « · Alcool ».
```

Dans la liste « Arguments de lancement de débogage », remplacer :

```markdown
- `-HBChallenge <id>:<jour>` (par exemple `wakeGlass:3`) : carte Défi au jour 3, les
```

par :

```markdown
- `-HBChallenge <id>:<jour>` (par exemple `wakeGlass:3`, ou `noAlcohol:3`, `coffeeCap:0`,
  `noSoda`, `lessSugar` : les défis « sans X », § 13) : carte Défi au jour 3, les
```

Dans `docs/PUBLICATION_MAC_APP_STORE.md`, remplacer :

```markdown
   production. Les types `Intake`, `DayGoal`, `Drink` et `Setting` sont créés en
   développement par les premiers envois d'un build de développement.
```

par :

```markdown
   production. Les types `Intake`, `DayGoal`, `Drink` et `Setting` sont créés en
   développement par les premiers envois d'un build de développement. Le champ
   `traits` de `Drink` (défis « sans X ») n'existe qu'après l'envoi d'une boisson
   marquée : en envoyer une (ou l'ajouter à la main, Int64) avant de déployer.
```

- [ ] **Step 2: Vérification finale**

Run: TEST + COUNT (**733** passed, 0 failed), GARDES, BUILD iOS, BUILD App Store Mac, LINT (vide), STRINGS (vide).
`git status --short` : seuls les deux fichiers de documentation sont modifiés ; ni `build/` ni `.superpowers/`.
`git diff --stat a798d6b -- src/HydroBar/HydroBarShared/HydrationManager.swift src/HydroBar/HydroBarShared/HydrationManager+Challenges.swift` : vide.
`git grep -n "caffeinatedDrinks" -- src` : vide.

- [ ] **Step 3: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add docs/TESTFLIGHT_IOS.md docs/PUBLICATION_MAC_APP_STORE.md
git commit -m "Recette § 13 : défis « sans X » et traits des boissons, champ CloudKit à déployer

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

## Décisions prises pendant la rédaction du plan

- **Ordre des tâches** : traits et fichier (T1), puis synchro (T2), séparés pour que chaque commit reste vert et petit. La Kombucha de démonstration devient caféinée en T2, quand l'aller-retour `CKRecord` porte déjà le champ. Les textes des nouveaux défis entrent en T3 avec les cas de `ChallengeID` (`switch` exhaustifs). `newCustom`/`applyingEdits` changent en T4 avec leur seul appelant, l'éditeur.
- **`applyingEdits` sans valeur par défaut pour `traits`** : un appel qui l'oublierait effacerait les traits en silence. `newCustom` en a une (`[]`) : ses appelants de test restent inchangés.
- **`Challenge+Drinks.swift`** plutôt que d'agrandir les `switch` de `Challenge.swift` : `isMet` et `canStillSucceed` restent sous `cyclomatic_complexity` (15), et `canStillSucceed` des défis sur ce qu'on boit est exactement « la limite tient » (`isWithinDrinkLimit`).
- **Légère différence de bord** : si `ActiveWindow.wallClock(14 h)` échouait (jour impossible), « Moins de café l'après-midi » ne compte plus aucune prise contre lui au lieu de refuser le jour. Ce cas n'existe pas avec les fuseaux réels ; `canStillSucceed` faisait déjà ainsi.
- **Ancien test « boissons perso ignorées »** retiré et réécrit dans `ChallengeDrinkTests` avec une perso caféinée : c'est le changement de comportement voulu.
- **Fichier local** : `encode(to:)` n'écrit pas `traits` quand il est vide, donc les fichiers et les tests de sauvegarde existants ne changent pas d'un octet.
- **Captures** : aucune capture Mac (vraies données). L'indice de « Sans alcool » et le second groupe en bas de liste ne sont pas atteignables sans défiler au simulateur : `extra-small` en montre le plus possible, la recette couvre le reste.
- **Compte de tests** : +5 (traits), +3 (synchro), +8 (défis : 9 nouveaux, 1 retiré), +1 (textes des traits), +1 (textes des défis) = 733.
