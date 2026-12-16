# HydroBar : sensations (eau vivante, haptique, verre « Cul sec ! ») — plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Sur iPhone, rendre l'eau de l'anneau plus vive (inclinaison et secousses), donner à l'app une signature haptique Core Haptics (eau dans la main, versement, moments forts, gestes), avec deux interrupteurs dans les Réglages, et ajouter le verre caché « Cul sec ! » que l'on vide en penchant l'iPhone.

**Architecture:**
- **`HydroBarCore/` (pur, testé).** `SloshPhysics.swift` : nouvelles valeurs, `advance` (impulsion, choc, borne), `WaveEnergy`, `waveRate`. `HapticPattern.swift` : modèle de motif. `HapticPatterns.swift` : catalogue de motifs paramétrés. `WaterHaptics.swift` : décisions de la texture et des chocs de l'eau. `HapticSettings.swift` : les deux interrupteurs, propres à l'appareil. `DrinkingGlass.swift` : modèle du verre. `Challenge.swift` : `isTodayDone`.
- **`HydroBariOS/`.** `HapticsService.swift` (moteur Core Haptics, lecteurs continus, journal de debug), `HapticPattern+CoreHaptics.swift` (traduction), `HapticsSettingsSection.swift`, `MotionTilt.swift` (60 Hz, secousses, gravité), `LiveWaterRing.swift` (énergie, chocs, haptique de l'eau), `GlassCanvas.swift` et `DrinkingGlassView.swift` (le verre), branchements dans `TodayView`, `HoldToAddButton`, `PresetKey`, `AddUndoPlate`, `DrinkSheetParts`, `TodayLogSheet`, `TodayEditPanel`, `SettingsSheet`, `HydroBariOSApp`.
- **`HydroBarUI/`.** `GatedSensoryFeedback.swift` (iOS seulement) ; `PastDrinkForm` gagne un rappel `onAdded` ; tics de sélection du tableau de bord sous `#if os(iOS)`.
- **`HydroBarBrand/`.** `WaterRingState.waveAmplitudeScale`.

**Tech Stack:** Swift 5 (`SWIFT_VERSION = 5.0`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`), SwiftUI, CoreMotion, Core Haptics, Swift Testing, SwiftLint.

**Spec:** `docs/superpowers/specs/2026-12-16-sensations-design.md`. La lire en entier avant la Task 1. Les choix propres au plan sont listés à la fin (« Décisions prises pendant la rédaction du plan »).

## Global Constraints

- **Branche.** Tout se fait sur `aedhx/ios-sensations` (partie de `aedhx/ios-perso` à `c439e0a`), dans le worktree `/Users/antoinedx/orca/workspaces/HydroBar/damselfish`. Ne jamais faire `cd` vers un autre checkout. Avant **chaque** commit, `git branch --show-current` doit afficher `aedhx/ios-sensations`. Sinon, s'arrêter et le signaler.
- **Git.** Ne jamais committer `.superpowers/` ni `build/`. Ne jamais pousser. Ne jamais utiliser `git stash` nu ; pour mettre du travail de côté : un commit WIP temporaire.
- **Cibles de déploiement.** iOS 18.0 et macOS 15.1, Xcode 27. Toute API, tout symbole SF doit exister sur ces versions.
- **Périmètre.** iPhone seulement. Le Mac et le widget ne changent pas de comportement ; aucun son ; ne pas toucher `HydrationManager.swift`.
- **Core pur.** `HydroBarCore/*.swift` n'importe que `Foundation`, `Combine`, `UserNotifications` et `os` (ni CoreHaptics, ni CoreMotion, ni SwiftUI). Toute logique pure va dans le Core, avec ses tests. GARDES doit passer.
- **Widgets.** Les cibles de widget ne compilent du Core que `AppGroupStore.swift` et `RingFill.swift`. `WaterRingState` (HydroBarBrand) est compilé dans le widget iPhone : tout champ ajouté a une valeur par défaut.
- **Projet Xcode.** Dossiers synchronisés : un fichier créé dans un dossier existant entre dans ses cibles sans modifier le projet. Ne pas éditer `project.pbxproj`. Membres : `HydroBarCore`, `HydroBarUI`, `HydroBarShared` → app Mac et app iPhone ; `HydroBariOS` → app iPhone ; `HydroBarBrand` → iPhone et widget iPhone, **jamais le Mac** (dans `HydroBarUI`, tout code iPhone est sous `#if os(iOS)`).
- **Tests.** Swift Testing (`import Testing`, `@Test func …` libres, sans suite). Les tests tournent dans l'app Mac hôte (`@testable import HydroBar`), dont le domaine UserDefaults est **le vrai domaine de réglages d'Antoine** : aucun test n'écrit dans `UserDefaults.standard` ; les réglages se testent avec `UserDefaults(suiteName:)`, suite supprimée à la fin. Les noms de fonctions de test sont globaux au module : préfixes uniques par fichier (`slosh…`/`waveEnergy…`/`tiltFilter…`, `haptic…`, `glass…`, `challengeToday…`). Lancer un seul fichier de tests exécute 0 test dans cet Xcode : utiliser TEST, ou UN TEST.
- **Compte de tests.** Départ : **646** tests verts. Chaque tâche indique le compte attendu.
- **Lint.** Aucune erreur SwiftLint, aucun nouvel avertissement. `file_length` avertit à 600 lignes ; `line_length` à 160 ; `large_tuple` à 3 éléments ; `nesting` : 2 niveaux de types ; `function_body_length` avertit à 80 ; `cyclomatic_complexity` par défaut.
- **Chaînes.** Toute chaîne visible ou lue par VoiceOver entre, **dans la tâche qui la crée**, dans `src/HydroBar/HydroBarShared/Localizable.xcstrings` avec ses 8 traductions (de, es, fr, it, ja, nl, pt, zh-Hans), par ADD_STRINGS puis STRINGS_FIX. Français : **vouvoiement**, espace fine insécable U+202F avant `;` `:` `?` `!` `%`. Allemand, espagnol, italien, néerlandais, portugais (du Brésil) : **tutoiement**. Réutiliser une clé existante quand le sens est le même : `"Add"` (commentaire « Past drink form: confirm »), `"Close"` (« Button: close the challenge summary »), `"Undo"`, `"Today"`.
- **Apparence iPhone.** Identité du site : vitres, `BrandFonts` avec `relativeTo:` (Dynamic Type), `Brand.*`, `PressableStyle`, `GlassIconButton`. « Réduire les animations » respecté partout.
- **Réglages locaux.** `hapticsEnabled` et `waterHapticsEnabled` restent sur l'iPhone : jamais dans `SyncedSettings`, ni dans `DeviceOnlyKeys` (dont le test de comptage `DeviceOnlyKeys.all.count == 11` ne change pas).
- **App Mac réelle.** Ne **jamais** lancer l'app Mac Debug : elle partage les vraies données d'Antoine.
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

# COUNT — compte du dernier lancement (646 au départ)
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
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo <arguments> && sleep 5
xcrun simctl io $DEV screenshot build/t<N>-<nom>.png

# CONSOLE — lance l'app et garde sa sortie standard 8 s (journal `-HBHaptics log`)
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
( xcrun simctl launch --console-pty $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo -HBHaptics log <arguments> > build/t<N>-console.txt 2>&1 & ) ; sleep 8
grep "\[haptics\]" build/t<N>-console.txt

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

- **STRINGS_FIX.** Juste après chaque ADD_STRINGS (bug connu du script : il réécrit `"" : {}` sur trois lignes et retire le saut de ligne final) :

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

- **Lanceurs Debug existants :** `-HBScreen today|log|stats|settings|onboarding`, `-HBLog form|undo|reset`, `-HBDrinks demo|year`, `-HBSync off`, `-HBToday undo|edit|editkey`, `-HBTodayAnchor log|end`, `-HBTilt <radians>`, `-HBHeat <°C>`. Ce plan ajoute `-HBHaptics log` (Task 4), `-HBWaveEnergy <0…1>` (Task 5), `-HBGlass on` et `-HBGlassTilt <degrés>` (Task 7). Les arguments `-HBx valeur` passent par le domaine des arguments de UserDefaults (`UserDefaults.standard.string(forKey: "HBx")`).

## File Structure

| Fichier | Rôle | Tâche |
|---|---|---|
| `src/HydroBar/HydroBarCore/SloshPhysics.swift` (modifié) | Nouvelles valeurs ; `SloshStep`, `advance(_:target:impulse:dt:limit:)`, `isSettled`, `waveRate`, `WaveEnergy` | 1 |
| `src/HydroBar/HydroBarTests/SloshPhysicsTests.swift` (modifié) | Tests existants recalés sur les nouvelles valeurs | 1 |
| `src/HydroBar/HydroBarTests/WaveEnergyTests.swift` | Impulsion, chocs, borne, énergie, filtre plus vif | 1 |
| `src/HydroBar/HydroBarCore/HapticPattern.swift` | `HapticEvent`, `HapticCurvePoint`, `HapticPattern` | 2 |
| `src/HydroBar/HydroBarCore/HapticPatterns.swift` | Catalogue des motifs | 2 |
| `src/HydroBar/HydroBarCore/WaterHaptics.swift` | Texture (hystérésis, cadence) et chocs (espacement) | 2 |
| `src/HydroBar/HydroBarCore/HapticSettings.swift` | Clés et lecture des deux interrupteurs | 2 |
| `src/HydroBar/HydroBarTests/HapticPatternTests.swift` | Tests des trois fichiers ci-dessus | 2 |
| `src/HydroBar/HydroBarCore/DrinkingGlass.swift` | Modèle du verre : bascule, débit, gorgée, surface | 3 |
| `src/HydroBar/HydroBarTests/DrinkingGlassTests.swift` | Tests du verre | 3 |
| `src/HydroBar/HydroBariOS/HapticsService.swift` | Moteur Core Haptics, lecteurs, réglages, journal | 4 |
| `src/HydroBar/HydroBariOS/HapticPattern+CoreHaptics.swift` | `HapticPattern` → `CHHapticPattern` | 4 |
| `src/HydroBar/HydroBariOS/HapticsSettingsSection.swift` | Section « Vibrations » des Réglages | 4 |
| `src/HydroBar/HydroBarUI/GatedSensoryFeedback.swift` | `gatedSensoryFeedback` (iOS) | 4 |
| `src/HydroBar/HydroBariOS/SettingsSheet.swift` (modifié) | Section Vibrations (T4), ligne « Cul sec ! » (T7) | 4, 7 |
| `src/HydroBar/HydroBarUI/OnboardingView+iOS.swift`, `src/HydroBar/HydroBariOS/HoldToAddButton.swift`, `src/HydroBar/HydroBariOS/HydroBariOSApp.swift` (modifiés) | Tics existants gardés par « Vibrations » ; arrêt des continus hors premier plan | 4 |
| `src/HydroBar/HydroBarBrand/WaterRingView.swift` (modifié) | `waveAmplitudeScale` | 5 |
| `src/HydroBar/HydroBariOS/MotionTilt.swift` (modifié) | 60 Hz, secousses, gravité, `isLive` | 5 |
| `src/HydroBar/HydroBariOS/LiveWaterRing.swift` (modifié) | Énergie, impulsions, chocs, haptique de l'eau | 5 |
| `src/HydroBar/HydroBarCore/Challenge.swift` (modifié) | `Challenge.isTodayDone` | 6 |
| `src/HydroBar/HydroBarTests/ChallengeTodayTests.swift` | Tests de `isTodayDone` | 6 |
| `TodayView`, `PresetKey`, `HoldToAddButton`, `AddUndoPlate`, `DrinkSheetParts`, `TodayLogSheet`, `TodayEditPanel`, `HydroBariOSApp` (iOS), `PastDrinkForm`, `DashboardQueryBar`, `DashboardVolumeChart` (UI) (modifiés) | Branchement des motifs et des tics | 6 |
| `src/HydroBar/HydroBariOS/GlassCanvas.swift` | Dessin du verre et de l'eau | 7 |
| `src/HydroBar/HydroBariOS/DrinkingGlassView.swift` | Écran « Cul sec ! » | 7 |
| `src/HydroBar/HydroBariOS/TodayView.swift` (modifié) | Appui long sur l'anneau, `-HBGlass` | 7 |
| `docs/TESTFLIGHT_IOS.md` (modifié) | § 10 et arguments de debug | 7 |

---

### Task 1: Physique de l'eau plus vive (Core)

**Files:**
- Modify: `src/HydroBar/HydroBarCore/SloshPhysics.swift`
- Modify: `src/HydroBar/HydroBarTests/SloshPhysicsTests.swift`
- Create: `src/HydroBar/HydroBarTests/WaveEnergyTests.swift`

**Interfaces:**
- Consumes: rien.
- Produces :
  - `struct SloshStep: Equatable { var state: SloshState; var impact: Double? }`
  - `SloshPhysics.advance(_ state: SloshState, target: Double, impulse: Double = 0, dt: Double, limit: Double = SloshPhysics.maxAngle) -> SloshStep`
  - `SloshPhysics.step(_:target:dt:) -> SloshState` (inchangé de signature, délègue à `advance`)
  - `SloshPhysics.isAtRest(_ state: SloshState, target: Double, limit: Double = maxAngle) -> Bool`
  - `SloshPhysics.isSettled(_ state: SloshState, target: Double, energy: WaveEnergy) -> Bool`
  - `SloshPhysics.waveRate(velocity: Double, energy: Double) -> Double`, constantes `idleWaveRate = 0.4`, `activeWaveRate = 1.2`, `energyWaveRate = 0.8`, `calmVelocity = 0.3`
  - `struct WaveEnergy: Equatable` : `value`, `add(_:)`, `decay(dt:)`, `isCalm`, `amplitudeScale`, `static func energy(accelerationX:accelerationY:) -> Double`, `static func impulse(accelerationX:) -> Double`

- [ ] **Step 1: Recaler les tests existants sur les nouvelles valeurs**

Dans `SloshPhysicsTests.swift` :
- `theWaterSettlesOnTheTilt` : `run(target: 0.3, seconds: 3)` devient `run(target: 0.3, seconds: 4)` (amortissement 4 : l'eau rebondit plus longtemps).
- `theWaterComesToRestSoonAfterAWake` : remplacer `#expect(frames < 60)` par `#expect(frames < 120)` et le commentaire par « Les seuils de repos du ressort sont bien plus fins que le seuil de réveil : une petite correction se pose en moins de deux secondes, rebonds compris. »
- Le helper `feed` passe à 60 Hz, la cadence du capteur : `Int(seconds * 30)` → `Int(seconds * 60)`, `Double(index) / 30` → `Double(index) / 60`, et son commentaire « à 30 Hz (la cadence du gyroscope) » → « à 60 Hz (la cadence du capteur) ».
- `theWaterLiesExactlyFlatOnceThePhoneIsLaidDown` : dans le commentaire, « (environ 1°) » → « (environ 0,4°) ».

- [ ] **Step 2: Écrire les nouveaux tests**

Créer `src/HydroBar/HydroBarTests/WaveEnergyTests.swift` :

```swift
//
//  WaveEnergyTests.swift
//  HydroBarTests
//
//  L'eau plus vive (spec Sensations § 3) : impulsion des secousses, chocs
//  contre le bord, borne réglable pour le verre, énergie des vagues qui
//  retombe, filtre d'inclinaison qui se réveille dès 0,4°.
//

import Foundation
import Testing
@testable import HydroBar

@Test func sloshAnImpulseSetsTheWaterMoving() {
    let step = SloshPhysics.advance(.rest, target: 0, impulse: 1, dt: 1.0 / 60)
    #expect(step.state.angle > 0)
    #expect(step.state.velocity > 0)
    #expect(step.impact == nil)
}

@Test func sloshHittingTheWallReportsAnImpact() {
    let step = SloshPhysics.advance(SloshState(angle: 0.59, velocity: 2), target: 0.6, dt: 1.0 / 60)
    #expect(step.state.angle == SloshPhysics.maxAngle)
    #expect(step.state.velocity == 0)
    #expect((step.impact ?? 0) > 0.5 && (step.impact ?? 0) <= 1)
}

@Test func sloshASlowArrivalAtTheWallIsNoImpact() {
    let step = SloshPhysics.advance(SloshState(angle: 0.598, velocity: 0.4), target: 0.6, dt: 1.0 / 60)
    #expect(step.state.angle == SloshPhysics.maxAngle)
    #expect(step.impact == nil)
}

@Test func sloshAKickWakesWaterAtRest() {
    #expect(SloshPhysics.advance(.rest, target: 0, impulse: 0.5, dt: 1.0 / 60).state != .rest)
    #expect(SloshPhysics.advance(.rest, target: 0, dt: 1.0 / 60).state == .rest)
}

@Test func sloshACustomLimitLetsTheGlassWaterLeanFurther() {
    let start = SloshState(angle: 1.2, velocity: 0)
    let glass = SloshPhysics.advance(start, target: 1.4, dt: 1.0 / 60, limit: .pi / 2)
    #expect(glass.state.angle > 1.2)
    let ring = SloshPhysics.advance(start, target: 1.4, dt: 1.0 / 60)
    #expect(ring.state.angle == SloshPhysics.maxAngle)
}

@Test func sloshSettlingNeedsCalmWaves() {
    var energy = WaveEnergy()
    #expect(SloshPhysics.isSettled(.rest, target: 0, energy: energy))
    energy.add(0.5)
    #expect(!SloshPhysics.isSettled(.rest, target: 0, energy: energy))
}

@Test func sloshTheWaveRateGrowsWithMotionAndEnergy() {
    #expect(SloshPhysics.waveRate(velocity: 0, energy: 0) == 0.4)
    #expect(abs(SloshPhysics.waveRate(velocity: 0.3, energy: 0) - 1.2) < 1e-9)
    #expect(abs(SloshPhysics.waveRate(velocity: 0, energy: 1) - 1.2) < 1e-9)
    #expect(abs(SloshPhysics.waveRate(velocity: -5, energy: 1) - 2.0) < 1e-9)
}

@Test func waveEnergyIgnoresSensorNoise() {
    #expect(WaveEnergy.energy(accelerationX: 0.03, accelerationY: 0.03) == 0)
    #expect(WaveEnergy.impulse(accelerationX: 0.04) == 0)
    #expect(WaveEnergy.energy(accelerationX: .nan, accelerationY: 0) == 0)
    #expect(WaveEnergy.impulse(accelerationX: .infinity) == 0)
}

@Test func waveEnergyGrowsWithTheShake() {
    #expect(abs(WaveEnergy.energy(accelerationX: 0.55, accelerationY: 0) - 0.4) < 1e-9)
    // L'eau part à l'opposé du geste.
    #expect(abs(WaveEnergy.impulse(accelerationX: 0.5) + 0.6) < 1e-9)
    #expect(abs(WaveEnergy.impulse(accelerationX: -0.5) - 0.6) < 1e-9)
}

@Test func waveEnergyStaysBetweenZeroAndOne() {
    var energy = WaveEnergy()
    energy.add(5)
    #expect(energy.value == 1)
    energy.add(-3)
    #expect(energy.value == 0)
    energy.add(.nan)
    #expect(energy.value == 0)
}

@Test func waveEnergyHalvesEveryHalfLife() {
    var energy = WaveEnergy()
    energy.add(0.8)
    energy.decay(dt: WaveEnergy.halfLife)
    #expect(abs(energy.value - 0.4) < 1e-9)
    #expect(!energy.isCalm)
    for _ in 0..<600 { energy.decay(dt: 1.0 / 60) }
    #expect(energy.isCalm)
    #expect(abs(energy.amplitudeScale - 1) < 0.02)
}

@Test func waveEnergyWavesReachTwoAndAHalfTimes() {
    var energy = WaveEnergy()
    #expect(energy.amplitudeScale == 1)
    energy.add(1)
    #expect(energy.amplitudeScale == 2.5)
}

@Test func tiltFilterWakesOnHalfADegree() {
    // 0,009 rad (0,5°) : l'ancien seuil (1°) ne se réveillait pas avant la
    // fin du lissage ; le nouveau publie dès les premières mesures.
    var filter = TiltFilter()
    _ = filter.feed(0)
    var published = false
    for _ in 0..<6 where filter.feed(0.009) != nil { published = true }
    #expect(published)
}
```

- [ ] **Step 3: Lancer les tests pour les voir échouer**

Run: TEST. Expected: échec de compilation (`advance`, `WaveEnergy`, `isSettled`, `waveRate` inconnus).

- [ ] **Step 4: Écrire l'implémentation**

Dans `src/HydroBar/HydroBarCore/SloshPhysics.swift` :

1. Après `struct SloshState { … }`, ajouter :

```swift
/// Un pas du ressort : le nouvel état, et le choc contre le bord s'il y en
/// a un (force 0…1), pour l'haptique.
struct SloshStep: Equatable {
    var state: SloshState
    var impact: Double?
}
```

2. Remplacer les constantes et `step` de `SloshPhysics` par :

```swift
enum SloshPhysics {
    /// Inclinaison maximale de la surface dans l'anneau, en radians (environ 34°).
    static let maxAngle = 0.6
    static let stiffness = 40.0
    /// Amortissement réduit (rapport ≈ 0,32) : l'eau rebondit deux ou trois
    /// fois avant de se poser (spec Sensations § 3.2).
    static let damping = 4.0
    /// Au-delà, une image est traitée comme 1/30 s : après une pause, l'eau
    /// reprend où elle était au lieu de sauter.
    static let maxStep = 1.0 / 30
    /// Seuils de repos : bien en deçà du seuil de réveil de `TiltFilter`
    /// (0,007 rad), et invisibles (0,03° et 0,6°/s).
    static let restAngle = 0.000_5
    static let restVelocity = 0.01
    /// Vitesse minimale (rad/s) d'une arrivée en butée pour compter comme un
    /// choc contre le bord, et vitesse d'un choc de force 1.
    static let impactVelocity = 0.6
    static let fullImpactVelocity = 3.0

    static func step(_ state: SloshState, target: Double, dt: Double) -> SloshState {
        advance(state, target: target, dt: dt).state
    }

    /// Avance le ressort d'un pas. `impulse` (rad/s) s'ajoute d'abord à la
    /// vitesse : une secousse. `limit` borne l'angle (l'anneau : `maxAngle` ;
    /// le verre penche jusqu'à π/2). Une butée rapide renvoie un choc.
    static func advance(_ state: SloshState, target: Double, impulse: Double = 0,
                        dt: Double, limit: Double = maxAngle) -> SloshStep {
        let goal = clamp(target.isFinite ? target : 0, limit: limit)
        let kick = impulse.isFinite ? impulse : 0
        if kick == 0, isAtRest(state, target: goal, limit: limit) {
            return SloshStep(state: SloshState(angle: goal, velocity: 0), impact: nil)
        }
        let dt = min(max(dt, 0), maxStep)
        let startVelocity = state.velocity + kick
        let acceleration = stiffness * (goal - state.angle) - damping * startVelocity
        let velocity = startVelocity + acceleration * dt
        let free = state.angle + velocity * dt
        let angle = clamp(free, limit: limit)
        guard angle != free else {
            return SloshStep(state: SloshState(angle: angle, velocity: velocity), impact: nil)
        }
        let speed = abs(velocity)
        let impact = speed >= impactVelocity ? min(speed / fullImpactVelocity, 1) : nil
        return SloshStep(state: SloshState(angle: angle, velocity: 0), impact: impact)
    }
```

3. Remplacer `isAtRest` et `clamp` par :

```swift
    static func isAtRest(_ state: SloshState, target: Double, limit: Double = maxAngle) -> Bool {
        abs(state.angle - clamp(target, limit: limit)) < restAngle && abs(state.velocity) < restVelocity
    }

    /// Le ressort au repos et les vagues calmes : l'animation peut s'arrêter.
    static func isSettled(_ state: SloshState, target: Double, energy: WaveEnergy) -> Bool {
        isAtRest(state, target: target) && energy.isCalm
    }

    /// Vitesse de l'ondulation, en rad/s : 0,4 au calme, jusqu'à 1,2 quand
    /// l'eau bouge (vitesse ≥ `calmVelocity`), plus 0,8 × l'énergie des vagues.
    static let idleWaveRate = 0.4
    static let activeWaveRate = 1.2
    static let energyWaveRate = 0.8
    static let calmVelocity = 0.3

    static func waveRate(velocity: Double, energy: Double) -> Double {
        let agitation = velocity.isFinite ? min(abs(velocity) / calmVelocity, 1) : 0
        let boost = energy.isFinite ? min(max(energy, 0), 1) : 0
        return idleWaveRate + (activeWaveRate - idleWaveRate) * agitation + energyWaveRate * boost
    }

    private static func clamp(_ angle: Double, limit: Double = maxAngle) -> Double {
        min(max(angle, -limit), limit)
    }
```

   (`tiltTarget` garde son code : il appelle `clamp(_:)`, borné à `maxAngle` par défaut.)

4. Dans `TiltFilter`, remplacer `wakeThreshold` et `smoothing` et leurs commentaires :

```swift
    /// Écart minimal entre la mesure lissée et la cible publiée pour la
    /// changer, en radians (environ 0,4°, spec Sensations § 3.2).
    static let wakeThreshold = 0.007
    /// Poids de la nouvelle mesure dans le lissage exponentiel (mesures à 60 Hz).
    static let smoothing = 0.35
```

   et, dans le commentaire du type, « (environ 1°) » → « (environ 0,4°) ». Mettre à jour le commentaire de `stillness` (« Le lissage n'avance plus que de 35 % de l'écart ») et celui de `settleTolerance` (il reste sous le seuil de réveil).

5. À la fin du fichier, ajouter :

```swift
/// L'énergie des vagues soulevée par les secousses, 0…1 (spec Sensations
/// § 3.3). Chaque mesure d'accélération au-delà du bruit en ajoute ; elle
/// retombe de moitié toutes les `halfLife` secondes. Elle agrandit les
/// vagues (`amplitudeScale`) et accélère l'ondulation.
struct WaveEnergy: Equatable {
    /// Bruit du capteur, en g : en dessous, rien.
    static let noise = 0.05
    static let gain = 0.8
    static let halfLife = 1.2
    /// Sous ce niveau, les vagues sont calmes : l'animation peut s'arrêter.
    static let restLevel = 0.01
    /// Vitesse angulaire (rad/s) donnée par g d'accélération latérale.
    static let impulsePerG = 1.2

    private(set) var value = 0.0

    var isCalm: Bool { value < Self.restLevel }
    /// Hauteur des vagues : 1 au calme, jusqu'à 2,5.
    var amplitudeScale: Double { 1 + 1.5 * value }

    /// L'énergie apportée par une mesure (accélération utilisateur, en g,
    /// dans le plan de l'écran).
    static func energy(accelerationX x: Double, accelerationY y: Double) -> Double {
        guard x.isFinite, y.isFinite else { return 0 }
        return gain * max(0, hypot(x, y) - noise)
    }

    /// La poussée sur l'eau (rad/s) : elle part à l'opposé du geste.
    static func impulse(accelerationX x: Double) -> Double {
        guard x.isFinite, abs(x) > noise else { return 0 }
        return -impulsePerG * x
    }

    mutating func add(_ amount: Double) {
        guard amount.isFinite else { return }
        value = min(max(value + amount, 0), 1)
    }

    mutating func decay(dt: Double) {
        guard dt.isFinite, dt > 0 else { return }
        value *= pow(0.5, dt / Self.halfLife)
        if value < Self.restLevel / 100 { value = 0 }
    }
}
```

- [ ] **Step 5: Lancer les tests**

Run: TEST puis COUNT. Expected: TEST SUCCEEDED, **659** passed, 0 failed.

Si `aSteadyHandDoesNotWakeTheWater` ou `aShakyHandSettlesOnTheTiltThenStaysQuiet` échouent (le tremblement de la main réveille l'eau), baisser `TiltFilter.smoothing` par pas de 0,05 jusqu'à 0,2 au plus bas, sans jamais relever `wakeThreshold`, et relancer. Noter la valeur retenue dans le commentaire de `smoothing` et dans le rapport. Si 0,2 ne suffit pas, s'arrêter et le signaler (BLOCKED).

- [ ] **Step 6: GARDES, BUILD iOS, LINT, LINT_NEW**

Expected : gardes OK, BUILD SUCCEEDED, aucune sortie de lint. (`LiveWaterRing.swift` utilise encore `SloshPhysics.step` et `isAtRest` : il compile sans changement.)

- [ ] **Step 7: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/SloshPhysics.swift src/HydroBar/HydroBarTests/SloshPhysicsTests.swift src/HydroBar/HydroBarTests/WaveEnergyTests.swift
git commit -m "Eau : inclinaison plus vive, secousses, chocs contre le bord

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Motifs haptiques et réglages (Core)

**Files:**
- Create: `src/HydroBar/HydroBarCore/HapticPattern.swift`
- Create: `src/HydroBar/HydroBarCore/HapticPatterns.swift`
- Create: `src/HydroBar/HydroBarCore/WaterHaptics.swift`
- Create: `src/HydroBar/HydroBarCore/HapticSettings.swift`
- Create: `src/HydroBar/HydroBarTests/HapticPatternTests.swift`

**Interfaces:**
- Consumes: `HoldToAdd.fullFillMl` (750, existant), `SyncedSettings.keys` (existant).
- Produces :
  - `struct HapticEvent: Equatable` (`kind: Kind` = `.transient`/`.continuous`, `time`, `duration`, `intensity`, `sharpness` ; fabriques `.transient(at:intensity:sharpness:)`, `.continuous(at:duration:intensity:sharpness:)`)
  - `struct HapticCurvePoint: Equatable { var time: Double; var value: Double }`
  - `struct HapticPattern: Equatable { let name: String; var events: [HapticEvent]; var intensityCurve: [HapticCurvePoint]; var duration: Double }`
  - `enum HapticPatterns` : `pour(volumeMl:)`, `pourDuration(volumeMl:)`, `goalReached`, `challengeDay`, `undo`, `reset`, `glassGulp(flow:)`, `gulpInterval(flow:)`, `glassEmpty`, `ringLongPress`, `waterKnock(strength:)`, `holdIntensity(holdTotalMl:)`, `all` (catalogue pour les tests)
  - `struct WaterHaptics: Equatable` : `enum Texture { case none, start(intensity: Double, sharpness: Double), update(intensity: Double, sharpness: Double), stop }`, `struct Output { var texture: Texture; var knock: HapticPattern? }`, `mutating func update(energy:impact:now:) -> Output`, `mutating func reset() -> Bool`, `isPlaying`, `static func textureIntensity(energy:)`, `static func textureSharpness(energy:)`
  - `enum HapticSettings` : `enabledKey = "hapticsEnabled"`, `waterKey = "waterHapticsEnabled"`, `keys`, `isEnabled(_:)`, `isWaterEnabled(_:)`

- [ ] **Step 1: Écrire les tests**

Créer `src/HydroBar/HydroBarTests/HapticPatternTests.swift` :

```swift
//
//  HapticPatternTests.swift
//  HydroBarTests
//
//  Les motifs haptiques sont des données (spec Sensations § 2 et § 5) : on
//  vérifie leur forme, ce que l'iPhone ne peut pas faire au simulateur.
//

import Foundation
import Testing
@testable import HydroBar

private func continuous(_ pattern: HapticPattern) -> HapticEvent? {
    pattern.events.first { $0.kind == .continuous }
}

@Test func hapticPourGrowsWithTheVolume() {
    let small = HapticPatterns.pour(volumeMl: 150)
    let medium = HapticPatterns.pour(volumeMl: 500)
    let large = HapticPatterns.pour(volumeMl: 1_000)
    #expect(abs(small.duration - 0.4) < 1e-9)
    #expect(abs(large.duration - 1.2) < 1e-9)
    #expect(medium.duration > small.duration && medium.duration < large.duration)
    #expect(abs((continuous(small)?.intensity ?? 0) - 0.25) < 1e-9)
    #expect(abs((continuous(large)?.intensity ?? 0) - 0.45) < 1e-9)
}

@Test func hapticPourIsBoundedOutsideItsRange() {
    #expect(HapticPatterns.pour(volumeMl: 50) == HapticPatterns.pour(volumeMl: 150))
    #expect(HapticPatterns.pour(volumeMl: 3_000) == HapticPatterns.pour(volumeMl: 1_000))
    #expect(HapticPatterns.pour(volumeMl: .nan) == HapticPatterns.pour(volumeMl: 150))
    #expect(abs(HapticPatterns.pourDuration(volumeMl: 1_000) - 1.2) < 1e-9)
}

@Test func hapticPourHasGlugsAndEndsWithATap() {
    let pattern = HapticPatterns.pour(volumeMl: 150)
    let transients = pattern.events.filter { $0.kind == .transient }
    #expect(transients.count >= 2)
    let last = pattern.events.last
    #expect(last?.kind == .transient)
    #expect(abs((last?.time ?? 0) - pattern.duration) < 1e-9)
}

@Test func hapticEveryPatternIsWellFormed() {
    for pattern in HapticPatterns.all {
        #expect(!pattern.events.isEmpty, "\(pattern.name)")
        #expect(pattern.events.map(\.time) == pattern.events.map(\.time).sorted(), "\(pattern.name)")
        for event in pattern.events {
            #expect((0...1).contains(event.intensity), "\(pattern.name)")
            #expect((0...1).contains(event.sharpness), "\(pattern.name)")
            #expect(event.time >= 0 && event.duration >= 0, "\(pattern.name)")
            if event.kind == .transient { #expect(event.duration == 0, "\(pattern.name)") }
        }
        #expect(pattern.intensityCurve.map(\.time) == pattern.intensityCurve.map(\.time).sorted(), "\(pattern.name)")
        #expect(pattern.intensityCurve.allSatisfy { (0...1).contains($0.value) }, "\(pattern.name)")
    }
}

@Test func hapticGoalReachedSwellsThenTapsThreeTimes() {
    let pattern = HapticPatterns.goalReached
    #expect(pattern.intensityCurve.first?.value == 0)
    #expect(pattern.intensityCurve.last?.value == 1)
    let taps = pattern.events.filter { $0.kind == .transient }
    #expect(taps.map(\.time) == [0.6, 0.75, 0.9])
    #expect(taps.map(\.intensity) == [0.8, 0.9, 1])
}

@Test func hapticUndoStepsDown() {
    let intensities = HapticPatterns.undo.events.map(\.intensity)
    #expect(intensities == [0.6, 0.45, 0.3])
}

@Test func hapticGulpsQuickenWithTheFlow() {
    #expect(HapticPatterns.gulpInterval(flow: 0) == 0.45)
    #expect(abs(HapticPatterns.gulpInterval(flow: 1) - 0.18) < 1e-9)
    #expect(abs(HapticPatterns.gulpInterval(flow: 5) - 0.18) < 1e-9)
    #expect(HapticPatterns.glassGulp(flow: 0).events.first?.intensity == 0.4)
    #expect(abs((HapticPatterns.glassGulp(flow: 1).events.first?.intensity ?? 0) - 0.7) < 1e-9)
}

@Test func hapticHoldRampRisesWithTheAmount() {
    #expect(HapticPatterns.holdIntensity(holdTotalMl: 0) == 0.1)
    #expect(abs(HapticPatterns.holdIntensity(holdTotalMl: HoldToAdd.fullFillMl) - 0.6) < 1e-9)
    #expect(abs(HapticPatterns.holdIntensity(holdTotalMl: 5_000) - 0.6) < 1e-9)
}

@Test func hapticWaterTextureStartsAboveItsThreshold() {
    var water = WaterHaptics()
    #expect(water.update(energy: 0.05, impact: nil, now: 0).texture == .none)
    guard case let .start(intensity, sharpness) = water.update(energy: 0.1, impact: nil, now: 0.1).texture else {
        Issue.record("la texture devait démarrer")
        return
    }
    #expect(abs(intensity - 0.035) < 1e-9)
    #expect(abs(sharpness - 0.12) < 1e-9)
    #expect(water.isPlaying)
}

@Test func hapticWaterTextureStopsWithHysteresis() {
    var water = WaterHaptics()
    _ = water.update(energy: 0.5, impact: nil, now: 0)
    // Entre les deux seuils : la texture continue (mise à jour), sans s'arrêter.
    guard case let .update(intensity, _) = water.update(energy: 0.05, impact: nil, now: 1).texture else {
        Issue.record("une mise à jour était attendue entre les deux seuils")
        return
    }
    #expect(abs(intensity - 0.0175) < 1e-9)
    #expect(water.update(energy: 0.02, impact: nil, now: 2).texture == .stop)
    #expect(!water.isPlaying)
}

@Test func hapticWaterTextureIsCapped() {
    #expect(WaterHaptics.textureIntensity(energy: 1) == 0.35)
    #expect(WaterHaptics.textureIntensity(energy: 7) == 0.35)
    #expect(abs(WaterHaptics.textureSharpness(energy: 1) - 0.3) < 1e-9)
}

@Test func hapticWaterUpdatesAtMostThirtyTimesASecond() {
    var water = WaterHaptics()
    _ = water.update(energy: 0.5, impact: nil, now: 10)
    #expect(water.update(energy: 0.5, impact: nil, now: 10.01).texture == .none)
    if case .update = water.update(energy: 0.5, impact: nil, now: 10.04).texture {} else {
        Issue.record("une mise à jour était attendue après 1/30 s")
    }
}

@Test func hapticWaterKnocksAreSpacedOut() {
    var water = WaterHaptics()
    let first = water.update(energy: 0, impact: 0.5, now: 0).knock
    #expect(first == HapticPatterns.waterKnock(strength: 0.5))
    #expect(abs((first?.events.first?.intensity ?? 0) - 0.4) < 1e-9)
    #expect(water.update(energy: 0, impact: 1, now: 0.05).knock == nil)
    #expect(water.update(energy: 0, impact: 1, now: 0.13).knock != nil)
}

@Test func hapticWaterResetStopsTheTexture() {
    var water = WaterHaptics()
    #expect(!water.reset())
    _ = water.update(energy: 0.5, impact: nil, now: 0)
    #expect(water.reset())
    if case .start = water.update(energy: 0.5, impact: nil, now: 0.01).texture {} else {
        Issue.record("la texture devait repartir après reset")
    }
}

@Test func hapticSettingsDefaultToOn() throws {
    let name = "hapticSettingsTests-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }
    #expect(HapticSettings.isEnabled(defaults))
    #expect(HapticSettings.isWaterEnabled(defaults))
    defaults.set(false, forKey: HapticSettings.waterKey)
    #expect(HapticSettings.isEnabled(defaults))
    #expect(!HapticSettings.isWaterEnabled(defaults))
    defaults.set(true, forKey: HapticSettings.waterKey)
    defaults.set(false, forKey: HapticSettings.enabledKey)
    #expect(!HapticSettings.isEnabled(defaults))
    #expect(!HapticSettings.isWaterEnabled(defaults))
}

@Test func hapticSettingsStayOnTheDevice() {
    #expect(SyncedSettings.keys.isDisjoint(with: HapticSettings.keys))
    #expect(DeviceOnlyKeys.all.isDisjoint(with: HapticSettings.keys))
}
```

- [ ] **Step 2: Lancer les tests pour les voir échouer**

Run: TEST. Expected: échec de compilation (types inconnus).

- [ ] **Step 3: Écrire `HapticPattern.swift`**

```swift
//
//  HapticPattern.swift
//  HydroBar
//
//  Un motif haptique décrit comme des données (spec Sensations § 2) :
//  l'iPhone le traduit en CHHapticPattern, les tests vérifient sa forme.
//

import Foundation

/// Un événement d'un motif : un tap (transitoire) ou une vibration tenue
/// (continu). Force et netteté dans 0…1, temps en secondes.
struct HapticEvent: Equatable {
    enum Kind: Equatable { case transient, continuous }

    var kind: Kind
    var time: Double
    /// 0 pour un transitoire.
    var duration: Double
    var intensity: Double
    var sharpness: Double

    static func transient(at time: Double, intensity: Double, sharpness: Double) -> HapticEvent {
        HapticEvent(kind: .transient, time: max(time, 0), duration: 0,
                    intensity: unit(intensity), sharpness: unit(sharpness))
    }

    static func continuous(at time: Double, duration: Double, intensity: Double, sharpness: Double) -> HapticEvent {
        HapticEvent(kind: .continuous, time: max(time, 0), duration: max(duration, 0),
                    intensity: unit(intensity), sharpness: unit(sharpness))
    }

    private static func unit(_ value: Double) -> Double {
        value.isFinite ? min(max(value, 0), 1) : 0
    }
}

/// Un point de la courbe de force : un multiplicateur 0…1 appliqué aux
/// continus du motif à partir de `time`.
struct HapticCurvePoint: Equatable {
    var time: Double
    var value: Double
}

struct HapticPattern: Equatable {
    /// Nom lisible, pour le journal de debug (`-HBHaptics log`).
    let name: String
    /// Triés par temps.
    var events: [HapticEvent]
    var intensityCurve: [HapticCurvePoint] = []

    /// Fin du dernier événement, en secondes.
    var duration: Double {
        events.map { $0.time + $0.duration }.max() ?? 0
    }
}
```

- [ ] **Step 4: Écrire `HapticPatterns.swift`**

```swift
//
//  HapticPatterns.swift
//  HydroBar
//
//  Le catalogue des motifs de l'iPhone (spec Sensations § 5). Valeurs de
//  départ, à affiner lors de la recette sur appareil.
//

import Foundation

enum HapticPatterns {
    // MARK: Versement

    /// En deçà et au-delà, le versement ne change plus.
    static let pourMinMl = 150.0
    static let pourMaxMl = 1_000.0
    /// Cadence des « glou » du versement.
    static let glugInterval = 0.18

    /// 0 pour un petit verre (≤ 150 ml), 1 pour un litre ou plus.
    private static func pourFraction(_ volumeMl: Double) -> Double {
        guard volumeMl.isFinite else { return 0 }
        return min(max((volumeMl - pourMinMl) / (pourMaxMl - pourMinMl), 0), 1)
    }

    /// Durée du versement : 0,4 s à 1,2 s selon le volume.
    static func pourDuration(volumeMl: Double) -> Double {
        0.4 + 0.8 * pourFraction(volumeMl)
    }

    /// L'eau qui coule : un continu doux, des « glou », un tap final.
    static func pour(volumeMl: Double) -> HapticPattern {
        let fraction = pourFraction(volumeMl)
        let duration = pourDuration(volumeMl: volumeMl)
        var events = [HapticEvent.continuous(at: 0, duration: duration, intensity: 0.25 + 0.2 * fraction, sharpness: 0.2)]
        var time = glugInterval / 2
        while time < duration - 0.05 {
            events.append(.transient(at: time, intensity: 0.35 + 0.25 * fraction, sharpness: 0.35))
            time += glugInterval
        }
        events.append(.transient(at: duration, intensity: 0.6, sharpness: 0.5))
        return HapticPattern(name: "pour", events: events)
    }

    /// Force du continu de « Maintenir pour ajouter » : de 0,1 à 0,6 quand
    /// la quantité tenue va de 0 au remplissage complet du bouton.
    static func holdIntensity(holdTotalMl: Double) -> Double {
        guard holdTotalMl.isFinite else { return 0.1 }
        return 0.1 + 0.5 * min(max(holdTotalMl / HoldToAdd.fullFillMl, 0), 1)
    }

    // MARK: Moments forts

    /// Objectif atteint : une montée, puis trois tapes claires.
    static let goalReached = HapticPattern(
        name: "goalReached",
        events: [
            .continuous(at: 0, duration: 0.5, intensity: 0.7, sharpness: 0.4),
            .transient(at: 0.6, intensity: 0.8, sharpness: 0.8),
            .transient(at: 0.75, intensity: 0.9, sharpness: 0.8),
            .transient(at: 0.9, intensity: 1, sharpness: 0.8),
        ],
        intensityCurve: [HapticCurvePoint(time: 0, value: 0), HapticCurvePoint(time: 0.5, value: 1)])

    /// Condition du jour d'un défi remplie : une double tape.
    static let challengeDay = HapticPattern(
        name: "challengeDay",
        events: [.transient(at: 0, intensity: 0.7, sharpness: 0.6),
                 .transient(at: 0.12, intensity: 0.7, sharpness: 0.6)])

    /// « Annuler » : trois taps qui descendent.
    static let undo = HapticPattern(
        name: "undo",
        events: [.transient(at: 0, intensity: 0.6, sharpness: 0.5),
                 .transient(at: 0.07, intensity: 0.45, sharpness: 0.4),
                 .transient(at: 0.14, intensity: 0.3, sharpness: 0.3)])

    /// « Réinitialiser ma journée » : un coup, puis la vidange qui s'éteint.
    static let reset = HapticPattern(
        name: "reset",
        events: [.transient(at: 0, intensity: 0.8, sharpness: 0.4),
                 .continuous(at: 0.05, duration: 0.6, intensity: 0.7, sharpness: 0.15)],
        intensityCurve: [HapticCurvePoint(time: 0.05, value: 1), HapticCurvePoint(time: 0.65, value: 0)])

    // MARK: Le verre

    /// Une gorgée, plus forte quand ça coule vite (`flow` 0…1 et au-delà).
    static func glassGulp(flow: Double) -> HapticPattern {
        let strength = flow.isFinite ? min(max(flow, 0), 1) : 0
        return HapticPattern(name: "glassGulp",
                             events: [.transient(at: 0, intensity: 0.4 + 0.3 * strength, sharpness: 0.3)])
    }

    /// Intervalle entre deux gorgées : 0,45 s à débit faible, 0,18 s au maximum.
    static func gulpInterval(flow: Double) -> Double {
        let strength = flow.isFinite ? min(max(flow, 0), 1) : 0
        return 0.45 - 0.27 * strength
    }

    /// Verre vide : l'objectif atteint en plus court.
    static let glassEmpty = HapticPattern(
        name: "glassEmpty",
        events: [.continuous(at: 0, duration: 0.3, intensity: 0.7, sharpness: 0.4),
                 .transient(at: 0.4, intensity: 0.9, sharpness: 0.8),
                 .transient(at: 0.55, intensity: 1, sharpness: 0.8)],
        intensityCurve: [HapticCurvePoint(time: 0, value: 0), HapticCurvePoint(time: 0.3, value: 1)])

    /// Ouverture du verre par l'appui long sur l'anneau.
    static let ringLongPress = HapticPattern(
        name: "ringLongPress", events: [.transient(at: 0, intensity: 0.6, sharpness: 0.6)])

    // MARK: L'eau dans la main

    /// Un « toc » sourd quand la vague frappe le bord (`strength` 0…1).
    static func waterKnock(strength: Double) -> HapticPattern {
        let value = strength.isFinite ? min(max(strength, 0), 1) : 0
        return HapticPattern(name: "waterKnock",
                             events: [.transient(at: 0, intensity: 0.2 + 0.4 * value, sharpness: 0.25)])
    }

    /// Tous les motifs, avec des paramètres représentatifs (tests).
    static var all: [HapticPattern] {
        [pour(volumeMl: 150), pour(volumeMl: 500), pour(volumeMl: 1_000), goalReached, challengeDay, undo,
         reset, glassGulp(flow: 0), glassGulp(flow: 1), glassEmpty, ringLongPress,
         waterKnock(strength: 0), waterKnock(strength: 1)]
    }
}
```

- [ ] **Step 5: Écrire `WaterHaptics.swift`**

```swift
//
//  WaterHaptics.swift
//  HydroBar
//
//  L'eau de l'anneau sous la main (spec Sensations § 5.1) : quand la
//  texture continue démarre, se met à jour ou s'arrête, et quand un choc
//  contre le bord se fait sentir. Pur : l'iPhone applique la sortie.
//

import Foundation

struct WaterHaptics: Equatable {
    /// Hystérésis : la texture démarre au-dessus de `startEnergy` et ne
    /// s'arrête que sous `stopEnergy`.
    static let startEnergy = 0.08
    static let stopEnergy = 0.03
    static let maxIntensity = 0.35
    /// Au plus 30 mises à jour par seconde.
    static let updateInterval = 1.0 / 30
    /// Au plus un choc toutes les 120 ms.
    static let knockInterval = 0.12

    enum Texture: Equatable {
        case none
        case start(intensity: Double, sharpness: Double)
        case update(intensity: Double, sharpness: Double)
        case stop
    }

    struct Output: Equatable {
        var texture: Texture
        var knock: HapticPattern?
    }

    private(set) var isPlaying = false
    private var lastUpdate = -Double.infinity
    private var lastKnock = -Double.infinity

    static func textureIntensity(energy: Double) -> Double {
        maxIntensity * unit(energy)
    }

    static func textureSharpness(energy: Double) -> Double {
        0.1 + 0.2 * unit(energy)
    }

    /// Une image de l'eau : `energy` (0…1), le choc du pas s'il y en a un,
    /// `now` en secondes (horloge monotone de l'appelant).
    mutating func update(energy: Double, impact: Double?, now: Double) -> Output {
        let level = Self.unit(energy)
        let intensity = Self.textureIntensity(energy: level)
        let sharpness = Self.textureSharpness(energy: level)
        var texture = Texture.none
        if !isPlaying, level > Self.startEnergy {
            isPlaying = true
            lastUpdate = now
            texture = .start(intensity: intensity, sharpness: sharpness)
        } else if isPlaying, level < Self.stopEnergy {
            isPlaying = false
            texture = .stop
        } else if isPlaying, now - lastUpdate >= Self.updateInterval {
            lastUpdate = now
            texture = .update(intensity: intensity, sharpness: sharpness)
        }
        var knock: HapticPattern?
        if let impact, now - lastKnock >= Self.knockInterval {
            lastKnock = now
            knock = HapticPatterns.waterKnock(strength: impact)
        }
        return Output(texture: texture, knock: knock)
    }

    /// L'eau s'arrête (pause, écran couvert) : renvoie vrai si la texture
    /// jouait et doit être coupée.
    mutating func reset() -> Bool {
        defer {
            isPlaying = false
            lastUpdate = -.infinity
        }
        return isPlaying
    }

    private static func unit(_ value: Double) -> Double {
        value.isFinite ? min(max(value, 0), 1) : 0
    }
}
```

   Note : dans `hapticWaterTextureStopsWithHysteresis`, l'énergie 0,05 (entre les deux seuils) donne une mise à jour, pas un arrêt.

- [ ] **Step 6: Écrire `HapticSettings.swift`**

```swift
//
//  HapticSettings.swift
//  HydroBar
//
//  Les deux interrupteurs de vibrations de l'iPhone (spec Sensations § 7) :
//  propres à l'appareil, jamais synchronisés, activés par défaut.
//

import Foundation

enum HapticSettings {
    /// « Vibrations » : coupe tout.
    static let enabledKey = "hapticsEnabled"
    /// « Sentir l'eau » : coupe la texture et les chocs de l'eau.
    static let waterKey = "waterHapticsEnabled"
    static let keys: Set<String> = [enabledKey, waterKey]

    /// Absent : vrai.
    static func isEnabled(_ defaults: UserDefaults) -> Bool {
        defaults.object(forKey: enabledKey) as? Bool ?? true
    }

    /// Faux dès que « Vibrations » est coupé.
    static func isWaterEnabled(_ defaults: UserDefaults) -> Bool {
        isEnabled(defaults) && (defaults.object(forKey: waterKey) as? Bool ?? true)
    }
}
```

- [ ] **Step 7: Lancer les tests**

Run: TEST puis COUNT. Expected: TEST SUCCEEDED, **675** passed, 0 failed.

- [ ] **Step 8: GARDES, BUILD iOS, LINT, LINT_NEW (et les nouveaux fichiers)**

Expected : aucune sortie d'erreur ni d'avertissement.

- [ ] **Step 9: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/HapticPattern.swift src/HydroBar/HydroBarCore/HapticPatterns.swift src/HydroBar/HydroBarCore/WaterHaptics.swift src/HydroBar/HydroBarCore/HapticSettings.swift src/HydroBar/HydroBarTests/HapticPatternTests.swift
git commit -m "Haptique : motifs, eau sous la main et réglages (Core)

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: Modèle du verre « Cul sec ! » (Core)

**Files:**
- Create: `src/HydroBar/HydroBarCore/DrinkingGlass.swift`
- Create: `src/HydroBar/HydroBarTests/DrinkingGlassTests.swift`

**Interfaces:**
- Consumes: `SloshPhysics.flatGravity`, `SloshPhysics.fullGravity` (existants).
- Produces : `struct DrinkingGlass: Equatable` : `volumeMl = 250`, `pourAngle`, `fullFlowSpan`, `maxFlow = 1.5`, `drainPerSecond = 0.25`, `sipFraction = 0.25`, `surfaceLimit = .pi / 2`, `screenUpGravity = -0.7`, `level`, `isEmpty`, `static func lean(gravityY:gravityZ:) -> Double?`, `static func flow(lean:) -> Double`, `static func surfaceTarget(gravityX:gravityY:) -> Double`, `mutating func drink(lean:dt:) -> Bool`, `mutating func sip() -> Bool`, `mutating func refill()`.

- [ ] **Step 1: Écrire les tests**

Créer `src/HydroBar/HydroBarTests/DrinkingGlassTests.swift` :

```swift
//
//  DrinkingGlassTests.swift
//  HydroBarTests
//
//  Le verre « Cul sec ! » (spec Sensations § 6.3) : on boit en penchant
//  l'iPhone au-delà de 60°, plus vite en penchant plus, un verre plein se
//  vide en 4 s à 90°.
//

import Foundation
import Testing
@testable import HydroBar

private func degrees(_ value: Double) -> Double { value * .pi / 180 }

@Test func glassNothingFlowsBelowSixtyDegrees() {
    #expect(DrinkingGlass.flow(lean: degrees(30)) == 0)
    #expect(DrinkingGlass.flow(lean: degrees(59)) == 0)
    #expect(DrinkingGlass.flow(lean: degrees(60)) == 0)
}

@Test func glassFlowGrowsThenCaps() {
    #expect(abs(DrinkingGlass.flow(lean: degrees(75)) - 0.5) < 1e-9)
    #expect(abs(DrinkingGlass.flow(lean: degrees(90)) - 1) < 1e-9)
    #expect(DrinkingGlass.flow(lean: degrees(180)) == 1.5)
    #expect(DrinkingGlass.flow(lean: .nan) == 0)
}

@Test func glassEmptiesInFourSecondsAtNinetyDegrees() {
    var glass = DrinkingGlass()
    var emptiedAt: Int?
    for frame in 1...300 where glass.drink(lean: degrees(90), dt: 1.0 / 60) {
        emptiedAt = frame
    }
    #expect(emptiedAt.map { abs($0 - 240) <= 1 } == true)
    #expect(glass.isEmpty)
}

@Test func glassLeanComesFromGravity() {
    #expect(abs((DrinkingGlass.lean(gravityY: -1, gravityZ: 0) ?? 1)) < 1e-9)
    #expect(abs((DrinkingGlass.lean(gravityY: 0, gravityZ: 0.3) ?? 0) - .pi / 2) < 1e-9)
    // Écran vers le ciel (téléphone posé sur une table) : on ne boit pas.
    #expect(DrinkingGlass.lean(gravityY: 0, gravityZ: -1) == nil)
    #expect(DrinkingGlass.lean(gravityY: .nan, gravityZ: 0) == nil)
}

@Test func glassFourSipsEmptyIt() {
    var glass = DrinkingGlass()
    #expect(!glass.sip())
    #expect(!glass.sip())
    #expect(!glass.sip())
    #expect(glass.sip())
    #expect(glass.isEmpty)
}

@Test func glassRefillFillsItBack() {
    var glass = DrinkingGlass()
    _ = glass.drink(lean: degrees(90), dt: 1)
    glass.refill()
    #expect(glass.level == 1)
}

@Test func glassAnEmptyGlassStaysEmpty() {
    var glass = DrinkingGlass()
    for _ in 0..<4 { _ = glass.sip() }
    #expect(!glass.drink(lean: degrees(120), dt: 1))
    #expect(!glass.sip())
    #expect(glass.level == 0)
}

@Test func glassBadTimeStepsDoNothing() {
    var glass = DrinkingGlass()
    #expect(!glass.drink(lean: degrees(90), dt: .nan))
    #expect(!glass.drink(lean: degrees(90), dt: -1))
    #expect(glass.level == 1)
}

@Test func glassSurfaceStaysLevelPastTheRingLimit() {
    // Téléphone tourné de 80° dans le plan de l'écran : l'eau du verre
    // reste horizontale (l'anneau, lui, s'arrête à 34°).
    let target = DrinkingGlass.surfaceTarget(gravityX: sin(degrees(80)), gravityY: -cos(degrees(80)))
    #expect(abs(target - degrees(80)) < 1e-9)
    #expect(DrinkingGlass.surfaceTarget(gravityX: 1, gravityY: 0.5) == DrinkingGlass.surfaceLimit)
    #expect(DrinkingGlass.surfaceTarget(gravityX: 0.01, gravityY: 0.02) == 0)
}
```

- [ ] **Step 2: Lancer les tests pour les voir échouer**

Run: TEST. Expected: échec de compilation (`DrinkingGlass` inconnu).

- [ ] **Step 3: Écrire `DrinkingGlass.swift`**

```swift
//
//  DrinkingGlass.swift
//  HydroBar
//
//  Le verre caché « Cul sec ! » (spec Sensations § 6) : un clin d'œil aux
//  premières apps où l'on « buvait » en penchant le téléphone. Notre verre,
//  de l'eau. Pur : l'écran lui donne la gravité et le temps.
//

import Foundation

struct DrinkingGlass: Equatable {
    /// Ce que « Ajouter » compte dans la journée : un verre d'eau de 25 cl.
    static let volumeMl = 250.0
    /// Sous cette bascule, rien ne coule.
    static let pourAngle = 60.0 * .pi / 180
    /// Au-delà de `pourAngle`, ces 30° mènent au débit 1.
    static let fullFlowSpan = 30.0 * .pi / 180
    static let maxFlow = 1.5
    /// Part du verre bue par seconde au débit 1 : un verre plein en 4 s.
    static let drainPerSecond = 0.25
    /// Une gorgée (VoiceOver, ou un tap sans capteur).
    static let sipFraction = 0.25
    /// La surface du verre peut pencher jusqu'à l'horizontale du téléphone.
    static let surfaceLimit = Double.pi / 2
    /// Gravité z sous laquelle l'écran regarde le ciel : on ne boit pas.
    static let screenUpGravity = -0.7

    /// 1 plein, 0 vide.
    private(set) var level = 1.0

    var isEmpty: Bool { level <= 0 }

    /// La bascule : angle entre l'axe long du téléphone et la verticale
    /// (0 debout, π/2 couché), dans toutes les directions. nil quand l'écran
    /// regarde le ciel : un téléphone posé sur la table ne boit pas.
    static func lean(gravityY: Double, gravityZ: Double) -> Double? {
        guard gravityY.isFinite, gravityZ.isFinite, gravityZ >= screenUpGravity else { return nil }
        return acos(min(max(-gravityY, -1), 1))
    }

    /// Le débit pour une bascule : 0 sous 60°, puis croissant, plafonné à 1,5.
    static func flow(lean: Double) -> Double {
        guard lean.isFinite, lean > pourAngle else { return 0 }
        return min((lean - pourAngle) / fullFlowSpan, maxFlow)
    }

    /// L'angle de la surface dans le plan de l'écran : l'eau reste
    /// horizontale, jusqu'à π/2. Même pondération à plat que
    /// `SloshPhysics.tiltTarget`.
    static func surfaceTarget(gravityX: Double, gravityY: Double) -> Double {
        guard gravityX.isFinite, gravityY.isFinite else { return 0 }
        let length = hypot(gravityX, gravityY)
        guard length >= SloshPhysics.flatGravity else { return 0 }
        let weight = min((length - SloshPhysics.flatGravity) / (SloshPhysics.fullGravity - SloshPhysics.flatGravity), 1)
        let angle = min(max(atan2(gravityX, -gravityY), -surfaceLimit), surfaceLimit)
        return angle * weight
    }

    /// Boit pendant `dt` à cette bascule ; vrai quand ce pas vide le verre.
    mutating func drink(lean: Double, dt: Double) -> Bool {
        guard !isEmpty, dt.isFinite, dt > 0 else { return false }
        let flow = Self.flow(lean: lean)
        guard flow > 0 else { return false }
        level = max(0, level - Self.drainPerSecond * flow * dt)
        return isEmpty
    }

    /// Une gorgée ; vrai quand elle vide le verre.
    mutating func sip() -> Bool {
        guard !isEmpty else { return false }
        level = max(0, level - Self.sipFraction)
        if level < 1e-9 { level = 0 }
        return isEmpty
    }

    mutating func refill() {
        level = 1
    }
}
```

- [ ] **Step 4: Lancer les tests**

Run: TEST puis COUNT. Expected: TEST SUCCEEDED, **684** passed, 0 failed.

- [ ] **Step 5: GARDES, LINT, LINT_NEW (et les nouveaux fichiers)**

- [ ] **Step 6: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/DrinkingGlass.swift src/HydroBar/HydroBarTests/DrinkingGlassTests.swift
git commit -m "Verre « Cul sec ! » : modèle de la bascule et du débit (Core)

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: Service haptique iPhone et réglages « Vibrations »

**Files:**
- Create: `src/HydroBar/HydroBariOS/HapticsService.swift`
- Create: `src/HydroBar/HydroBariOS/HapticPattern+CoreHaptics.swift`
- Create: `src/HydroBar/HydroBariOS/HapticsSettingsSection.swift`
- Create: `src/HydroBar/HydroBarUI/GatedSensoryFeedback.swift`
- Modify: `src/HydroBar/HydroBariOS/SettingsSheet.swift` (section après celle de Santé, avant « Version »)
- Modify: `src/HydroBar/HydroBariOS/HoldToAddButton.swift:100` (`.sensoryFeedback(.increase, …)`)
- Modify: `src/HydroBar/HydroBarUI/OnboardingView+iOS.swift:119-120,193`
- Modify: `src/HydroBar/HydroBariOS/HydroBariOSApp.swift` (arrêt des continus hors premier plan)
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings`

**Interfaces:**
- Consumes: `HapticPattern`, `HapticEvent`, `HapticCurvePoint`, `WaterHaptics.Output`, `HapticSettings` (Task 2).
- Produces (`@MainActor final class HapticsService`, `HapticsService.shared`) :
  - `play(_ pattern: HapticPattern)` — si « Vibrations »
  - `playWater(_ pattern: HapticPattern)` — si « Sentir l'eau »
  - `apply(_ output: WaterHaptics.Output)`
  - `stopWater()`
  - `startHold(intensity: Double)`, `updateHold(intensity: Double)`, `stopHold()`
  - `stopContinuous()`
  - `extension View { func gatedSensoryFeedback<T: Equatable>(_ feedback: SensoryFeedback, trigger: T, condition: ((T, T) -> Bool)? = nil) -> some View }` (iOS)

- [ ] **Step 1: Écrire `HapticPattern+CoreHaptics.swift`**

```swift
//
//  HapticPattern+CoreHaptics.swift
//  HydroBariOS
//
//  Traduit un motif du Core en CHHapticPattern.
//

import CoreHaptics

extension HapticPattern {
    func coreHapticsPattern() throws -> CHHapticPattern {
        let hapticEvents = events.map { event -> CHHapticEvent in
            let parameters = [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(event.intensity)),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: Float(event.sharpness)),
            ]
            switch event.kind {
            case .transient:
                return CHHapticEvent(eventType: .hapticTransient, parameters: parameters, relativeTime: event.time)
            case .continuous:
                return CHHapticEvent(eventType: .hapticContinuous, parameters: parameters,
                                     relativeTime: event.time, duration: event.duration)
            }
        }
        var curves: [CHHapticParameterCurve] = []
        if !intensityCurve.isEmpty {
            let points = intensityCurve.map {
                CHHapticParameterCurve.ControlPoint(relativeTime: $0.time, value: Float($0.value))
            }
            curves.append(CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: points, relativeTime: 0))
        }
        return try CHHapticPattern(events: hapticEvents, parameterCurves: curves)
    }
}
```

- [ ] **Step 2: Écrire `HapticsService.swift`**

```swift
//
//  HapticsService.swift
//  HydroBariOS
//
//  Le moteur Core Haptics de l'app (spec Sensations § 4) : un seul, créé à
//  la première vibration, arrêté par le système après deux minutes sans
//  rien jouer. Il lit les deux interrupteurs à chaque demande. Sans moteur
//  haptique (simulateur), il ne fait rien ; `-HBHaptics log` écrit quand
//  même chaque motif dans la console (Debug).
//

import CoreHaptics
import Foundation
import os

@MainActor
final class HapticsService {
    static let shared = HapticsService()

    private let defaults: UserDefaults
    private let supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
    private var engine: CHHapticEngine?
    private var isEngineRunning = false
    /// La texture de l'eau et le continu de « Maintenir » : des lecteurs en
    /// boucle dont on règle la force en direct.
    private var waterPlayer: CHHapticAdvancedPatternPlayer?
    private var holdPlayer: CHHapticAdvancedPatternPlayer?
    private let logger = Logger(subsystem: "com.adxcool.HydroBar", category: "haptics")
    #if DEBUG
    private let logsPatterns = UserDefaults.standard.string(forKey: "HBHaptics") == "log"
    #endif

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    // MARK: - Motifs

    /// Un motif, si « Vibrations » est activé.
    func play(_ pattern: HapticPattern) {
        guard HapticSettings.isEnabled(defaults) else { return }
        start(pattern)
    }

    /// Un motif de l'eau (choc), si « Sentir l'eau » est activé.
    func playWater(_ pattern: HapticPattern) {
        guard HapticSettings.isWaterEnabled(defaults) else { return }
        start(pattern)
    }

    private func start(_ pattern: HapticPattern) {
        log(pattern.name, String(format: "%.2f s", pattern.duration))
        guard let engine = startedEngine() else { return }
        do {
            let player = try engine.makePlayer(with: pattern.coreHapticsPattern())
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            logger.error("Motif \(pattern.name, privacy: .public) non joué : \(error.localizedDescription, privacy: .public)")
        }
    }

    // MARK: - L'eau dans la main

    func apply(_ output: WaterHaptics.Output) {
        if let knock = output.knock { playWater(knock) }
        switch output.texture {
        case .none:
            break
        case let .start(intensity, sharpness):
            guard HapticSettings.isWaterEnabled(defaults) else { return }
            log("waterTexture", "start \(intensity)")
            waterPlayer = startLoop(waterPlayer)
            send(waterPlayer, intensity: intensity, sharpness: sharpness)
        case let .update(intensity, sharpness):
            guard HapticSettings.isWaterEnabled(defaults) else { return stopWater() }
            send(waterPlayer, intensity: intensity, sharpness: sharpness)
        case .stop:
            stopWater()
        }
    }

    func stopWater() {
        guard waterPlayer != nil else { return }
        log("waterTexture", "stop")
        try? waterPlayer?.stop(atTime: CHHapticTimeImmediate)
    }

    // MARK: - « Maintenir pour ajouter »

    func startHold(intensity: Double) {
        guard HapticSettings.isEnabled(defaults) else { return }
        log("hold", "start")
        holdPlayer = startLoop(holdPlayer)
        send(holdPlayer, intensity: intensity, sharpness: 0.3)
    }

    func updateHold(intensity: Double) {
        send(holdPlayer, intensity: intensity, sharpness: 0.3)
    }

    func stopHold() {
        guard holdPlayer != nil else { return }
        log("hold", "stop")
        try? holdPlayer?.stop(atTime: CHHapticTimeImmediate)
    }

    /// L'app quitte le premier plan, ou un interrupteur se coupe.
    func stopContinuous() {
        stopWater()
        stopHold()
    }

    // MARK: - Moteur

    /// Un continu d'une seconde en boucle, force et netteté pleines : les
    /// paramètres dynamiques le règlent ensuite.
    private func startLoop(_ existing: CHHapticAdvancedPatternPlayer?) -> CHHapticAdvancedPatternPlayer? {
        guard let engine = startedEngine() else { return nil }
        do {
            let player = try existing ?? makeLoopPlayer(engine)
            try player.start(atTime: CHHapticTimeImmediate)
            return player
        } catch {
            logger.error("Continu non démarré : \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    private func makeLoopPlayer(_ engine: CHHapticEngine) throws -> CHHapticAdvancedPatternPlayer {
        let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [
            CHHapticEventParameter(parameterID: .hapticIntensity, value: 1),
            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5),
        ], relativeTime: 0, duration: 1)
        let player = try engine.makeAdvancedPlayer(with: CHHapticPattern(events: [event], parameters: []))
        player.loopEnabled = true
        return player
    }

    /// Force (multiplicateur 0…1) et netteté (décalage autour de 0,5).
    private func send(_ player: CHHapticAdvancedPatternPlayer?, intensity: Double, sharpness: Double) {
        guard let player else { return }
        try? player.sendParameters([
            CHHapticDynamicParameter(parameterID: .hapticIntensityControl, value: Float(min(max(intensity, 0), 1)), relativeTime: 0),
            CHHapticDynamicParameter(parameterID: .hapticSharpnessControl, value: Float(min(max(sharpness, 0), 1) - 0.5), relativeTime: 0),
        ], atTime: 0)
    }

    private func startedEngine() -> CHHapticEngine? {
        guard supportsHaptics else { return nil }
        if let engine, isEngineRunning { return engine }
        do {
            let engine = try self.engine ?? makeEngine()
            try engine.start()
            self.engine = engine
            isEngineRunning = true
            return engine
        } catch {
            logger.error("Moteur haptique indisponible : \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    private func makeEngine() throws -> CHHapticEngine {
        let engine = try CHHapticEngine()
        engine.playsHapticsOnly = true
        engine.isAutoShutdownEnabled = true
        // Les deux rappels arrivent hors du fil principal.
        engine.resetHandler = { [weak self] in
            Task { @MainActor in self?.engineDidStop() }
        }
        engine.stoppedHandler = { [weak self] _ in
            Task { @MainActor in self?.engineDidStop() }
        }
        return engine
    }

    /// Arrêt (inactivité, appel, erreur du serveur) : les lecteurs sont à
    /// recréer, le moteur redémarre à la prochaine demande.
    private func engineDidStop() {
        isEngineRunning = false
        waterPlayer = nil
        holdPlayer = nil
    }

    private func log(_ name: String, _ detail: String) {
        #if DEBUG
        if logsPatterns { print("[haptics] \(name) \(detail)") }
        #endif
    }
}
```

- [ ] **Step 3: Écrire `GatedSensoryFeedback.swift`**

```swift
//
//  GatedSensoryFeedback.swift
//  HydroBarUI
//
//  `sensoryFeedback` qui se tait quand « Vibrations » est coupé dans les
//  Réglages de l'iPhone (spec Sensations § 5.5).
//

#if os(iOS)
import SwiftUI

extension View {
    func gatedSensoryFeedback<T: Equatable>(_ feedback: SensoryFeedback, trigger: T,
                                            condition: ((T, T) -> Bool)? = nil) -> some View {
        sensoryFeedback(feedback, trigger: trigger) { old, new in
            HapticSettings.isEnabled(.standard) && (condition?(old, new) ?? true)
        }
    }
}
#endif
```

- [ ] **Step 4: Garder les tics existants**

- `HoldToAddButton.swift` : `.sensoryFeedback(.increase, trigger: steps)` → `.gatedSensoryFeedback(.increase, trigger: steps)`.
- `OnboardingView+iOS.swift` : `.sensoryFeedback(.selection, trigger: step)` → `.gatedSensoryFeedback(.selection, trigger: step)` ; `.sensoryFeedback(.success, trigger: isFinishing) { _, finishing in finishing }` → `.gatedSensoryFeedback(.success, trigger: isFinishing) { _, finishing in finishing }` ; `.sensoryFeedback(.selection, trigger: manager.selectedUnit)` → `.gatedSensoryFeedback(.selection, trigger: manager.selectedUnit)`.
- `TodayView` (`.success`) et `PresetKey` (`.impact`) sont remplacés par des motifs en Task 6 : ne pas les toucher ici.

- [ ] **Step 5: Arrêter les continus hors premier plan**

Dans `HydroBariOSApp.swift`, sur la vue racine qui porte le `TabView` (celle qui a `@State private var page`), ajouter (et `@Environment(\.scenePhase) private var scenePhase` si la vue ne l'a pas déjà) :

```swift
            // Hors premier plan, plus aucune vibration tenue (spec Sensations § 4).
            .onChange(of: scenePhase) { _, phase in
                if phase != .active { HapticsService.shared.stopContinuous() }
            }
```

- [ ] **Step 6: Écrire `HapticsSettingsSection.swift`**

```swift
//
//  HapticsSettingsSection.swift
//  HydroBariOS
//
//  « Vibrations » et « Sentir l'eau » (spec Sensations § 7) : réglages de
//  cet iPhone, jamais synchronisés.
//

import SwiftUI

struct HapticsSettingsSection: View {
    @AppStorage(HapticSettings.enabledKey) private var isEnabled = true
    @AppStorage(HapticSettings.waterKey) private var feelsWater = true

    var body: some View {
        Section {
            Toggle(isOn: $isEnabled) {
                Label { Text("Haptics", comment: "Settings: toggle for custom vibrations on iPhone") }
                    icon: { Image(systemName: "iphone.radiowaves.left.and.right") }
            }
            Toggle(isOn: $feelsWater) {
                Label { Text("Feel the Water", comment: "Settings: toggle to feel the water move in your hand on Today (iPhone)") }
                    icon: { Image(systemName: "water.waves") }
            }
            .disabled(!isEnabled)
        } footer: {
            Text("Vibrations accompany adding a drink, reaching your goal and undoing. Feel the Water lets you feel the water move in your hand on Today.",
                 comment: "Settings: footer of the haptics section (iPhone)")
        }
        .onChange(of: isEnabled) { if !isEnabled { HapticsService.shared.stopContinuous() } }
        .onChange(of: feelsWater) { if !feelsWater { HapticsService.shared.stopWater() } }
    }
}
```

Dans `SettingsSheet.swift`, insérer `HapticsSettingsSection()` entre la section `ForEach(SantePage.allCases)` et la section « Version ».

- [ ] **Step 7: Chaînes**

Écrire `build/strings-t4.json` puis ADD_STRINGS, STRINGS_FIX, STRINGS (aucune sortie). Pour « Today » dans la note de bas de section, reprendre dans chaque langue la traduction existante de la clé `"Today"` du catalogue (vérifier et ajuster le JSON avant ADD_STRINGS) :

```json
[
  {"key": "Haptics", "comment": "Settings: toggle for custom vibrations on iPhone",
   "de": "Vibration", "es": "Vibración", "fr": "Vibrations", "it": "Vibrazione",
   "ja": "触覚フィードバック", "nl": "Trillingen", "pt": "Vibração", "zh-Hans": "触感反馈"},
  {"key": "Feel the Water", "comment": "Settings: toggle to feel the water move in your hand on Today (iPhone)",
   "de": "Wasser spüren", "es": "Sentir el agua", "fr": "Sentir l'eau", "it": "Senti l'acqua",
   "ja": "水を感じる", "nl": "Het water voelen", "pt": "Sentir a água", "zh-Hans": "感受水流"},
  {"key": "Vibrations accompany adding a drink, reaching your goal and undoing. Feel the Water lets you feel the water move in your hand on Today.",
   "comment": "Settings: footer of the haptics section (iPhone)",
   "de": "Vibrationen begleiten das Hinzufügen eines Getränks, das erreichte Ziel und das Widerrufen. Mit „Wasser spüren“ fühlst du auf „Heute“, wie sich das Wasser in deiner Hand bewegt.",
   "es": "Las vibraciones acompañan al añadir una bebida, al alcanzar tu objetivo y al deshacer. Con Sentir el agua, notas cómo se mueve el agua en tu mano en Hoy.",
   "fr": "Des vibrations accompagnent l'ajout d'une boisson, l'objectif atteint et l'annulation. Avec Sentir l'eau, vous sentez l'eau bouger dans votre main sur Aujourd'hui.",
   "it": "Le vibrazioni accompagnano l'aggiunta di una bevanda, l'obiettivo raggiunto e l'annullamento. Con Senti l'acqua, senti l'acqua muoversi nella tua mano in Oggi.",
   "ja": "飲み物の追加、目標達成、取り消しのときに振動します。「水を感じる」をオンにすると、「今日」画面で手の中の水の動きを感じられます。",
   "nl": "Trillingen begeleiden het toevoegen van een drankje, het behalen van je doel en het ongedaan maken. Met Het water voelen voel je op Vandaag het water in je hand bewegen.",
   "pt": "As vibrações acompanham a adição de uma bebida, a meta atingida e o desfazer. Com Sentir a água, você sente a água se mover na sua mão em Hoje.",
   "zh-Hans": "添加饮品、达成目标和撤销时会振动。开启“感受水流”后，可在“今天”页面感受手中水的晃动。"}
]
```

- [ ] **Step 8: Vérifier**

Run: TEST + COUNT (**684**, inchangé), GARDES, BUILD iOS, BUILD App Store Mac, LINT, LINT_NEW.
Puis SIM et SHOT avec `-HBScreen settings` → `build/t4-settings.png` ; faire défiler si besoin n'est pas possible : la section doit apparaître sous Santé (si elle est sous le pli, capturer aussi avec `-AppleLanguages '(fr)'` et vérifier le texte français à l'œil sur une seconde capture après `xcrun simctl ui $DEV appearance dark`). Relire l'image : deux interrupteurs, la note de bas de section, rien de tronqué.

- [ ] **Step 9: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBariOS/HapticsService.swift src/HydroBar/HydroBariOS/HapticPattern+CoreHaptics.swift src/HydroBar/HydroBariOS/HapticsSettingsSection.swift src/HydroBar/HydroBarUI/GatedSensoryFeedback.swift src/HydroBar/HydroBariOS/SettingsSheet.swift src/HydroBar/HydroBariOS/HoldToAddButton.swift src/HydroBar/HydroBarUI/OnboardingView+iOS.swift src/HydroBar/HydroBariOS/HydroBariOSApp.swift src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "Haptique : moteur Core Haptics et réglages « Vibrations »

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: L'eau de l'anneau vivante sous la main

**Files:**
- Modify: `src/HydroBar/HydroBarBrand/WaterRingView.swift` (`WaterRingState`, `WaterSurface`)
- Modify: `src/HydroBar/HydroBariOS/MotionTilt.swift`
- Modify: `src/HydroBar/HydroBariOS/LiveWaterRing.swift`

**Interfaces:**
- Consumes: `SloshPhysics.advance`, `SloshPhysics.isSettled`, `SloshPhysics.waveRate`, `WaveEnergy` (Task 1) ; `WaterHaptics` (Task 2) ; `HapticsService.apply`, `stopWater` (Task 4).
- Produces :
  - `WaterRingState.waveAmplitudeScale: Double = 1`
  - `MotionTilt` : `@Published private(set) var hasPendingShake: Bool`, `@Published private(set) var isLive: Bool`, `private(set) var gravity: MotionTilt.Gravity` (`struct Gravity: Equatable { var x, y, z: Double }`, non publiée), `func consumeShake() -> (impulse: Double, energy: Double)`

- [ ] **Step 1: Hauteur des vagues**

Dans `WaterRingState`, après `var bubbles: Bool` :

```swift
    /// Hauteur des vagues : 1 au calme, jusqu'à 2,5 après une secousse
    /// (spec Sensations § 3.3). 1 par défaut : widget et onboarding plats.
    var waveAmplitudeScale: Double = 1
```

Dans `WaterSurface.body`, `let amplitude = diameter * 0.03` devient :

```swift
            let amplitude = diameter * 0.03 * CGFloat(max(state.waveAmplitudeScale, 1))
```

- [ ] **Step 2: Le capteur à 60 Hz, les secousses et la gravité**

Dans `MotionTilt.swift` :
- Mettre à jour le commentaire du type : 60 Hz, secousses (accélération utilisateur), gravité gardée pour le verre.
- Ajouter, sous `@Published private(set) var target` :

```swift
    /// Une secousse attend d'être lue par la boucle d'animation : réveille
    /// l'eau au repos. Ne passe à vrai qu'une fois jusqu'à la lecture.
    @Published private(set) var hasPendingShake = false
    /// Des mesures arrivent (ou la cible de debug) : le verre se boit en penchant.
    @Published private(set) var isLive = false
    /// Dernière gravité mesurée (g, repère de l'appareil). Non publiée : elle
    /// change 60 fois par seconde et se lit à chaque image.
    private(set) var gravity = Gravity(x: 0, y: -1, z: 0)
    private var pendingImpulse = 0.0
    private var pendingEnergy = 0.0

    struct Gravity: Equatable {
        var x: Double
        var y: Double
        var z: Double
    }

    /// Les secousses accumulées depuis la dernière image, remises à zéro.
    func consumeShake() -> (impulse: Double, energy: Double) {
        let shake = (impulse: pendingImpulse, energy: pendingEnergy)
        pendingImpulse = 0
        pendingEnergy = 0
        if hasPendingShake { hasPendingShake = false }
        return shake
    }
```

- Dans `resume()`, la branche Debug `-HBTilt` met aussi `isLive = true` ; remplacer l'intervalle et le gestionnaire :

```swift
        // 60 Hz : les secousses sont brèves ; le ressort lisse entre deux mesures.
        motion.deviceMotionUpdateInterval = 1.0 / 60
        isLive = true
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let self, let data else { return }
            let gravity = data.gravity
            self.gravity = Gravity(x: gravity.x, y: gravity.y, z: gravity.z)
            // À plat, la cible est 0 (voir SloshPhysics.tiltTarget).
            let angle = SloshPhysics.tiltTarget(gravityX: gravity.x, gravityY: gravity.y)
            if let next = self.filter.feed(angle) { self.target = next }
            let acceleration = data.userAcceleration
            let energy = WaveEnergy.energy(accelerationX: acceleration.x, accelerationY: acceleration.y)
            let impulse = WaveEnergy.impulse(accelerationX: acceleration.x)
            guard energy > 0 || impulse != 0 else { return }
            self.pendingEnergy += energy
            self.pendingImpulse += impulse
            if !self.hasPendingShake { self.hasPendingShake = true }
        }
```

- Dans `halt()`, ajouter `pendingImpulse = 0`, `pendingEnergy = 0`, `if hasPendingShake { hasPendingShake = false }`, `if isLive { isLive = false }`, `gravity = Gravity(x: 0, y: -1, z: 0)`.

- [ ] **Step 3: L'anneau lit l'énergie, les secousses et les chocs**

Dans `LiveWaterRing.swift` :
- Mettre à jour le commentaire du type (secousses, chocs, haptique de l'eau).
- Ajouter les états :

```swift
    /// Vagues soulevées par les secousses (spec Sensations § 3.3).
    @State private var energy = LiveWaterRing.initialEnergy
    /// Décisions de la texture et des chocs sous la main.
    @State private var waterHaptics = WaterHaptics()
```

- `isPaused` devient :

```swift
    private var isPaused: Bool {
        reduceMotion || scenePhase != .active || !isActive
            || (SloshPhysics.isSettled(slosh, target: tilt.target, energy: energy)
                && !tilt.hasPendingShake && !showsBubbles)
    }
```

- Dans `state`, ajouter `waveAmplitudeScale: reduceMotion ? 1 : energy.amplitudeScale` à l'initialiseur `WaterRingState(…)` (dernier argument).
- `advance(to:)` devient :

```swift
    private func advance(to date: Date) {
        guard !isPaused else { return }
        let dt = lastTick.map { min(max(date.timeIntervalSince($0), 0), SloshPhysics.maxStep) } ?? 0
        lastTick = date
        guard dt > 0 else { return }
        let shake = tilt.consumeShake()
        energy.add(shake.energy)
        energy.decay(dt: dt)
        let step = SloshPhysics.advance(slosh, target: tilt.target, impulse: shake.impulse, dt: dt)
        slosh = step.state
        phase += dt * waveRate
        HapticsService.shared.apply(waterHaptics.update(energy: energy.value, impact: step.impact,
                                                        now: date.timeIntervalSinceReferenceDate))
    }
```

- `waveRate` devient (et supprimer `activeWaveRate`, `idleWaveRate`, `calmVelocity` de la vue, désormais dans `SloshPhysics`) :

```swift
    /// Vitesse de l'ondulation, en rad/s (spec Sensations § 3.3) : celle
    /// du Core, ou l'allure active pendant les bulles, plus l'énergie.
    private var waveRate: Double {
        if showsBubbles { return SloshPhysics.activeWaveRate + SloshPhysics.energyWaveRate * energy.value }
        return SloshPhysics.waveRate(velocity: slosh.velocity, energy: energy.value)
    }
```

- La texture s'arrête quand l'eau s'arrête : remplacer `.onChange(of: isPaused) { if isPaused { lastTick = nil } }` par :

```swift
        // Après une pause, la première image repart d'un pas nul ; la
        // vibration de l'eau se tait.
        .onChange(of: isPaused) {
            guard isPaused else { return }
            lastTick = nil
            if waterHaptics.reset() { HapticsService.shared.stopWater() }
        }
```

  et dans `.onDisappear`, après `tilt.stop()`, ajouter `if waterHaptics.reset() { HapticsService.shared.stopWater() }`. Dans `.onChange(of: reduceMotion)`, à `if reduceMotion { slosh = .rest }` ajouter `energy = WaveEnergy()`.

- Debug, en bas du type :

```swift
    /// `-HBWaveEnergy <0…1>` : l'eau démarre agitée (captures de recette).
    private static var initialEnergy: WaveEnergy {
        var energy = WaveEnergy()
        #if DEBUG
        if UserDefaults.standard.object(forKey: "HBWaveEnergy") != nil {
            energy.add(UserDefaults.standard.double(forKey: "HBWaveEnergy"))
        }
        #endif
        return energy
    }
```

- [ ] **Step 4: Vérifier**

Run: TEST + COUNT (**684**), GARDES, BUILD iOS, BUILD App Store Mac, LINT, LINT_NEW.
SIM puis SHOT `-HBWaveEnergy 1` (capture **tout de suite** : `sleep 1` au lieu de 5) → `build/t5-waves.png` : vagues nettement plus hautes que sur une capture sans l'argument (`build/t5-calm.png`). Relire les deux images.
CONSOLE avec `-HBWaveEnergy 1` : au simulateur, pas de moteur haptique, mais le journal doit montrer `[haptics] waterTexture start …` puis `[haptics] waterTexture stop`.

- [ ] **Step 5: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarBrand/WaterRingView.swift src/HydroBar/HydroBariOS/MotionTilt.swift src/HydroBar/HydroBariOS/LiveWaterRing.swift
git commit -m "Anneau : l'eau réagit aux secousses et se sent dans la main

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 6: Motifs sur les ajouts, les moments forts et les gestes

**Files:**
- Modify: `src/HydroBar/HydroBarCore/Challenge.swift` ; Create: `src/HydroBar/HydroBarTests/ChallengeTodayTests.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift`, `PresetKey.swift`, `HoldToAddButton.swift`, `AddUndoPlate.swift`, `DrinkSheetParts.swift`, `TodayLogSheet.swift`, `TodayEditPanel.swift`, `HydroBariOSApp.swift`
- Modify: `src/HydroBar/HydroBarUI/PastDrinkForm.swift`, `DashboardQueryBar.swift`, `DashboardVolumeChart.swift`

**Interfaces:**
- Consumes: `HapticPatterns` (Task 2), `HapticsService` et `gatedSensoryFeedback` (Task 4).
- Produces : `Challenge.isTodayDone(_ progress: ChallengeProgress?) -> Bool` ; `PastDrinkForm.init(manager:day:onAdded:onDone:)` (`onAdded: @escaping (Double) -> Void = { _ in }`).

- [ ] **Step 1: Test de `isTodayDone`**

Créer `src/HydroBar/HydroBarTests/ChallengeTodayTests.swift`. Lire d'abord `ChallengeProgress` et `ChallengePhase` dans `HydroBarCore/Challenge.swift` (le cas `.running(Int)` porte l'index du jour en cours ; `ChallengeDayState` a `.done`, `.missed`, `.open`, `.future`) et la façon dont `ChallengeStateTests.swift` construit un `ChallengeProgress` (initialiseur membre par membre `ChallengeProgress(id:start:days:phase:)`), puis :

```swift
//
//  ChallengeTodayTests.swift
//  HydroBarTests
//
//  La double tape du défi (spec Sensations § 5.3) se joue quand le jour en
//  cours d'un défi passe à « réussi ».
//

import Foundation
import Testing
@testable import HydroBar

private func progress(_ days: [ChallengeDayState], phase: ChallengePhase) -> ChallengeProgress {
    ChallengeProgress(id: .wakeGlass, start: Date(timeIntervalSince1970: 0), days: days, phase: phase)
}

@Test func challengeTodayDoneReadsTheCurrentDay() {
    let days: [ChallengeDayState] = [.done, .open, .future, .future, .future, .future, .future]
    #expect(!Challenge.isTodayDone(progress(days, phase: .running(1))))
    #expect(Challenge.isTodayDone(progress(days, phase: .running(0))))
}

@Test func challengeTodayDoneIsFalseOutsideTheWeek() {
    let days: [ChallengeDayState] = Array(repeating: .done, count: 7)
    #expect(!Challenge.isTodayDone(nil))
    #expect(!Challenge.isTodayDone(progress(days, phase: .summary)))
    #expect(!Challenge.isTodayDone(progress(days, phase: .running(9))))
}
```

(Si `ChallengeID.wakeGlass` ou les noms de cas diffèrent, prendre ceux du fichier ; ne pas changer le sens des tests.)

- [ ] **Step 2: Implémenter `isTodayDone`**

Dans `extension`/`enum Challenge` (`HydroBarCore/Challenge.swift`), près de `progress(of:…)` :

```swift
    /// Le jour en cours du défi est réussi (double tape haptique).
    static func isTodayDone(_ progress: ChallengeProgress?) -> Bool {
        guard let progress, case .running(let index) = progress.phase,
              progress.days.indices.contains(index) else { return false }
        return progress.days[index] == .done
    }
```

Run: TEST + COUNT. Expected: **686** passed.

- [ ] **Step 3: Versement sur les ajouts d'Aujourd'hui**

Dans `TodayView.swift` :
- Ajouter :

```swift
    /// Un ajout fait ici : la plaque « Annuler » et le versement haptique.
    private func didAdd(_ event: IntakeEvent) {
        addUndo.offer(event, manager: manager)
        HapticsService.shared.play(HapticPatterns.pour(volumeMl: event.amountMl))
    }
```

- Dans `controls` et `keyRow`, `onAdded: { addUndo.offer($0, manager: manager) }` devient `onAdded: { didAdd($0) }`.

Dans `PresetKey.swift`, supprimer `.sensoryFeedback(.impact(weight: .light), trigger: taps)` (le versement le remplace ; `taps` sert encore à éteindre la touche).

- [ ] **Step 4: Le continu de « Maintenir pour ajouter »**

Dans `HoldToAddButton.swift` :
- `start()` : après `manager.beginHoldSession(drink: drink)`, ajouter `HapticsService.shared.startHold(intensity: HapticPatterns.holdIntensity(holdTotalMl: 0))`.
- Dans le minuteur, après `lastTotal = total`, ajouter `HapticsService.shared.updateHold(intensity: HapticPatterns.holdIntensity(holdTotalMl: total))`.
- `stop()` : après `timer = nil`, ajouter `HapticsService.shared.stopHold()` (le versement de la quantité finale part de `onAdded` → `didAdd`).
- Mettre à jour le commentaire d'en-tête (« un continu qui monte pendant l'appui, des tics à chaque palier, le versement à la fin »).

- [ ] **Step 5: Objectif atteint et défi**

Dans `TodayView.swift` :
- Remplacer `.sensoryFeedback(.success, trigger: shownBurstID)` par :

```swift
        // La fête se sent : montée puis trois tapes (spec Sensations § 5.3).
        .onChange(of: shownBurstID) { HapticsService.shared.play(HapticPatterns.goalReached) }
```

- Ajouter l'état `@State private var challengeDoneToday = false` (commentaire : « Le jour du défi était déjà réussi : la double tape ne se joue qu'au passage. ») ; dans `.onChange(of: manager.currentMl) { old, new in … }`, après l'appel à `celebrator.totalChanged`, ajouter `noteChallengeDay()` ; ajouter `.task { challengeDoneToday = Challenge.isTodayDone(manager.challengeProgress()) }` à côté du `.task { openInitialSheet() }` ; et la fonction :

```swift
    /// Le jour du défi vient d'être réussi pendant que l'écran est visible :
    /// la double tape, après le versement.
    private func noteChallengeDay() {
        let done = Challenge.isTodayDone(manager.challengeProgress())
        defer { challengeDoneToday = done }
        guard done, !challengeDoneToday, !isHidden else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            HapticsService.shared.play(HapticPatterns.challengeDay)
        }
    }
```

- [ ] **Step 6: « Annuler » et « Réinitialiser ma journée »**

- `AddUndoPlate.swift` : le bouton `Button { undo.undo(manager) }` devient `Button { undo.undo(manager); HapticsService.shared.play(HapticPatterns.undo) }`.
- `DrinkSheetParts.swift` : trouver le bouton « Undo » de la plaque `drinkUndoPlate` (il appelle `undo.undo(manager)`) et ajouter de même `HapticsService.shared.play(HapticPatterns.undo)` après l'appel.
- `TodayLogSheet.swift` : dans l'alerte, `undo.resetDay(manager)` devient `undo.resetDay(manager); HapticsService.shared.play(HapticPatterns.reset)`.

- [ ] **Step 7: Versement du formulaire « Ajouter une boisson oubliée »**

Dans `HydroBarUI/PastDrinkForm.swift` :
- Ajouter la propriété `let onAdded: (Double) -> Void` avec le commentaire « La quantité ajoutée (ml), avant `onDone` : l'iPhone joue le versement. »
- L'initialiseur devient `init(manager: HydrationManager, day: Date? = nil, onAdded: @escaping (Double) -> Void = { _ in }, onDone: @escaping () -> Void)` et affecte `self.onAdded = onAdded`.
- Après `manager.addPastDrink(…)`, ajouter `onAdded(ml)` avant `onDone()`.
Les appels Mac (`DayDetailView`, `TodayLogView`) ne changent pas (fermeture finale = `onDone`).

Dans `HydroBariOS/DrinkSheetParts.swift`, `PastDrinkForm(manager: manager, day: day) { isAdding = false }` devient :

```swift
            PastDrinkForm(manager: manager, day: day,
                          onAdded: { HapticsService.shared.play(HapticPatterns.pour(volumeMl: $0)) }) { isAdding = false }
```

- [ ] **Step 8: Tics de sélection (gestes)**

- `HydroBariOSApp.swift` : sur le `TabView(selection: $page)`, ajouter `.gatedSensoryFeedback(.selection, trigger: page)` (`Page` doit être `Equatable` : c'est une énumération à valeur brute, elle l'est).
- `HydroBarUI/DashboardQueryBar.swift` : sur le `Picker(selection: $query.period)`, ajouter sous `#if os(iOS)` … `#endif` : `.gatedSensoryFeedback(.selection, trigger: query.period)` (si `query` n'est pas un `Binding` nommé ainsi, utiliser l'expression du `Picker`).
- `HydroBarUI/DashboardVolumeChart.swift` : sur la vue qui porte `.chartOverlay`, sous `#if os(iOS)` : `.gatedSensoryFeedback(.selection, trigger: selected)` (si `DashboardBucket` n'est pas `Equatable`, utiliser `trigger: selected?.id` ou la date du seau).
- `HydroBariOS/TodayEditPanel.swift` : sur le conteneur de la liste des blocs, `.gatedSensoryFeedback(.selection, trigger: TodayLayout.decode(layoutRaw).order)` ; sur `holdDrinkPicker`, `.gatedSensoryFeedback(.selection, trigger: holdDrinkRaw)`. (Lire les noms exacts des `@AppStorage` du fichier.)

- [ ] **Step 9: Vérifier**

Run: TEST + COUNT (**686**), GARDES, BUILD iOS, BUILD App Store Mac, LINT, LINT_NEW.
SIM puis CONSOLE avec `-HBLog form` : remplir le formulaire n'est pas automatisable ; à la place, CONSOLE sans argument puis vérifier par lecture du code que chaque site appelle le bon motif (liste dans le rapport : fichier:ligne → motif). Lancer aussi CONSOLE avec `-HBToday undo` : aucun motif ne doit partir au lancement (la plaque est affichée, pas touchée).

- [ ] **Step 10: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add -A src/HydroBar/HydroBarCore/Challenge.swift src/HydroBar/HydroBarTests/ChallengeTodayTests.swift src/HydroBar/HydroBariOS src/HydroBar/HydroBarUI
git status --short
git commit -m "Haptique : versement, objectif, défi, annulation et gestes

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 7: Le verre « Cul sec ! » et la recette

**Files:**
- Create: `src/HydroBar/HydroBariOS/GlassCanvas.swift`
- Create: `src/HydroBar/HydroBariOS/DrinkingGlassView.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift` (appui long, `fullScreenCover`, `-HBGlass`)
- Modify: `src/HydroBar/HydroBariOS/SettingsSheet.swift` (section « Cul sec ! »)
- Modify: `src/HydroBar/HydroBariOS/MotionTilt.swift` (seulement si `isLive` manque de cas : non prévu)
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings`
- Modify: `docs/TESTFLIGHT_IOS.md` (§ 10 et arguments de debug)

**Interfaces:**
- Consumes: `DrinkingGlass` (Task 3), `SloshPhysics.advance`, `WaveEnergy`, `SloshPhysics.waveRate` (Task 1), `HapticPatterns` (Task 2), `HapticsService` (Task 4), `MotionTilt.gravity`, `isLive`, `consumeShake()` (Task 5), `UndoPlateTiming.duration(voiceOverRunning:)`, `GlassIconButton`, `WallpaperView`, `manager.addDrink(amount:drink:) -> IntakeEvent?`, `manager.removeEvent(id:)`, `manager.displayValue(for:)`, `manager.isLogReadOnly`, `DrinkCatalog.water` (existants).
- Produces : `DrinkingGlassView(manager:)`.

- [ ] **Step 1: Écrire `GlassCanvas.swift`**

```swift
//
//  GlassCanvas.swift
//  HydroBariOS
//
//  Le verre de « Cul sec ! » (spec Sensations § 6.2) : un verre droit
//  légèrement évasé, dessiné par nous, et l'eau dont la surface reste
//  horizontale et ondule. Vue d'affichage : l'écran anime ses entrées.
//

import SwiftUI

struct GlassCanvas: View, Animatable {
    /// 1 plein, 0 vide ; s'anime au remplissage.
    var level: Double
    /// Angle de la surface dans le plan de l'écran, en radians.
    let tilt: Double
    let phase: Double
    let amplitudeScale: Double
    let bubbles: Bool

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    /// Épaisseur de la paroi.
    static let wall: CGFloat = 7

    var body: some View {
        Canvas { context, size in
            let outline = Self.glassPath(in: size, inset: 0)
            let inside = Self.glassPath(in: size, inset: Self.wall)
            context.fill(inside, with: .color(.white.opacity(0.06)))
            if level > 0 { drawWater(in: &context, inside: inside, size: size) }
            context.stroke(outline, with: .color(.white.opacity(0.55)), lineWidth: 3)
            context.stroke(Self.shine(in: inside.boundingRect), with: .color(.white.opacity(0.22)),
                           style: StrokeStyle(lineWidth: 6, lineCap: .round))
        }
    }

    private func drawWater(in context: inout GraphicsContext, inside: Path, size: CGSize) {
        var water = context
        water.clip(to: inside)
        let bounds = inside.boundingRect
        let surfaceY = bounds.maxY - CGFloat(min(max(level, 0), 1)) * bounds.height
        water.translateBy(x: bounds.midX, y: surfaceY)
        water.rotate(by: .radians(tilt))
        let amplitude = bounds.width * 0.018 * CGFloat(max(amplitudeScale, 1))
        let wavelength = bounds.width * 0.7
        let span = max(size.width, size.height) * 1.5
        var edge = Path()
        var x = -span
        while x <= span {
            let y = amplitude * CGFloat(sin(Double(x / wavelength) * 2 * .pi + phase))
            if x == -span { edge.move(to: CGPoint(x: x, y: y)) } else { edge.addLine(to: CGPoint(x: x, y: y)) }
            x += 3
        }
        var body = edge
        body.addLine(to: CGPoint(x: span, y: span * 2))
        body.addLine(to: CGPoint(x: -span, y: span * 2))
        body.closeSubpath()
        water.fill(body, with: .linearGradient(
            Gradient(colors: [Brand.waterLight.opacity(0.92), Brand.water.opacity(0.95)]),
            startPoint: CGPoint(x: 0, y: -amplitude), endPoint: CGPoint(x: 0, y: bounds.height)))
        water.stroke(edge, with: .color(.white.opacity(0.6)), lineWidth: 2)
        guard bubbles else { return }
        let depth = bounds.height * CGFloat(level)
        for index in 0..<10 {
            let seed = Double(index)
            let rise = (phase * 0.25 + seed * 0.31).truncatingRemainder(dividingBy: 1)
            let y = depth * CGFloat(1 - rise) + amplitude
            let x = bounds.width * CGFloat(-0.4 + 0.09 * seed) + CGFloat(sin(phase + seed)) * 4
            let radius = CGFloat(2 + index % 3)
            water.fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)),
                       with: .color(.white.opacity(0.35)))
        }
    }

    /// Verre droit légèrement évasé : le haut 12 % plus large que le fond,
    /// fond arrondi ; centré, proportions 0,62.
    static func glassPath(in size: CGSize, inset: CGFloat) -> Path {
        let height = min(size.height, size.width / 0.62)
        let top = height * 0.62
        let bottom = top * 0.88
        let originX = (size.width - top) / 2
        let originY = (size.height - height) / 2
        let radius: CGFloat = 22
        let left = CGPoint(x: originX + inset, y: originY + inset)
        let right = CGPoint(x: originX + top - inset, y: originY + inset)
        let bottomLeft = CGPoint(x: originX + (top - bottom) / 2 + inset, y: originY + height - inset)
        let bottomRight = CGPoint(x: originX + (top + bottom) / 2 - inset, y: originY + height - inset)
        var path = Path()
        path.move(to: left)
        path.addLine(to: CGPoint(x: bottomLeft.x, y: bottomLeft.y - radius))
        path.addQuadCurve(to: CGPoint(x: bottomLeft.x + radius, y: bottomLeft.y), control: bottomLeft)
        path.addLine(to: CGPoint(x: bottomRight.x - radius, y: bottomRight.y))
        path.addQuadCurve(to: CGPoint(x: bottomRight.x, y: bottomRight.y - radius), control: bottomRight)
        path.addLine(to: right)
        return path
    }

    /// Un reflet vertical le long de la paroi gauche.
    static func shine(in bounds: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: bounds.minX + bounds.width * 0.12, y: bounds.minY + bounds.height * 0.12))
        path.addLine(to: CGPoint(x: bounds.minX + bounds.width * 0.15, y: bounds.minY + bounds.height * 0.7))
        return path
    }
}
```

- [ ] **Step 2: Écrire `DrinkingGlassView.swift`**

```swift
//
//  DrinkingGlassView.swift
//  HydroBariOS
//
//  « Cul sec ! » (spec Sensations § 6) : un verre d'eau plein écran que
//  l'on vide en penchant l'iPhone, clin d'œil aux premières apps de l'App
//  Store. S'ouvre par un appui long sur l'anneau ou depuis les Réglages.
//  Le verre bu ne compte que si l'on touche « Ajouter ».
//

import SwiftUI
import UIKit

struct DrinkingGlassView: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var motion = MotionTilt()
    @State private var glass = DrinkingGlass()
    @State private var slosh = SloshState.rest
    @State private var energy = WaveEnergy()
    @State private var phase = 0.0
    @State private var lastTick: Date?
    @State private var nextGulp = Date.distantPast
    @State private var plate = Plate.offer
    @State private var plateToken = 0

    /// La plaque du verre vide : la proposition, puis « Annuler » un moment.
    private enum Plate: Equatable {
        case offer
        case added(IntakeEvent)
        case done
    }

    var body: some View {
        VStack(spacing: 24) {
            header
            TimelineView(.animation(paused: scenePhase != .active)) { context in
                GlassCanvas(level: glass.level,
                            tilt: reduceMotion ? 0 : slosh.angle,
                            phase: phase,
                            amplitudeScale: reduceMotion ? 1 : energy.amplitudeScale,
                            bubbles: !reduceMotion && !glass.isEmpty)
                    .onChange(of: context.date) { _, date in advance(to: date) }
            }
            .aspectRatio(0.62, contentMode: .fit)
            .padding(.horizontal, 36)
            .contentShape(Rectangle())
            .onTapGesture { if !canTilt { sip() } }
            .accessibilityElement()
            .accessibilityLabel(String(format: String(localized: "Glass of water, %@ full",
                                                      comment: "Bottoms Up glass: VoiceOver label; %@ is a percentage"),
                                       glass.level.formatted(.percent.precision(.fractionLength(0)))))
            .accessibilityAction(named: Text("Take a Sip", comment: "Bottoms Up glass: VoiceOver action that drinks a quarter of the glass")) {
                sip()
            }
            footer
                .frame(minHeight: 120, alignment: .top)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { WallpaperView().ignoresSafeArea() }
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 30).onEnded { value in
            if value.translation.height > 120 { dismiss() }
        })
        .onAppear { updateMotion() }
        .onDisappear { motion.stop() }
        .onChange(of: scenePhase) { updateMotion() }
        .preferredColorScheme(.dark)
    }

    // MARK: - Haut et bas

    private var header: some View {
        HStack {
            Color.clear.frame(width: 44, height: 44).accessibilityHidden(true)
            Spacer(minLength: 0)
            Text("Bottoms Up!", comment: "Hidden glass easter egg (iPhone): Settings row and screen title; drink it all in one go")
                .font(BrandFonts.display(26, relativeTo: .title))
                .foregroundStyle(Brand.labelOnDark)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            GlassIconButton(systemImage: "xmark",
                            label: String(localized: "Close", comment: "Button: close the challenge summary")) {
                dismiss()
            }
        }
    }

    @ViewBuilder
    private var footer: some View {
        if glass.isEmpty {
            VStack(spacing: 12) {
                plateView
                Button(action: refill) {
                    Text("Refill", comment: "Bottoms Up glass: button that fills the glass again")
                        .font(BrandFonts.text(17, weight: .bold, relativeTo: .headline))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Brand.action))
                }
                .buttonStyle(PressableStyle())
            }
        } else {
            Text(canTilt
                 ? String(localized: "Tilt your iPhone to drink", comment: "Bottoms Up glass: hint")
                 : String(localized: "Tap the glass to take a sip", comment: "Bottoms Up glass: hint without motion sensor"))
                .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark2)
                .multilineTextAlignment(.center)
        }
    }

    @ViewBuilder
    private var plateView: some View {
        switch plate {
        case .offer where !manager.isLogReadOnly:
            capsule(text: String(format: String(localized: "Add %@ to your day?",
                                                comment: "Bottoms Up glass: offer to log the glass; %@ is an amount"),
                                 manager.displayValue(for: DrinkingGlass.volumeMl)),
                    button: String(localized: "Add", comment: "Past drink form: confirm"), action: add)
        case .added(let event):
            capsule(text: String(format: String(localized: "%@ added",
                                                comment: "Bottoms Up glass: plate after logging the glass; %@ is an amount"),
                                 manager.displayValue(for: event.amountMl)),
                    button: String(localized: "Undo"), action: { undo(event) })
        default:
            EmptyView()
        }
    }

    /// La capsule de verre d'`AddUndoPlate` : un texte, un bouton.
    private func capsule(text: String, button: String, action: @escaping () -> Void) -> some View {
        HStack(spacing: 6) {
            Text(verbatim: text)
                .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Button(action: action) {
                Text(verbatim: button)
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
    }

    // MARK: - Boire

    /// Le capteur mesure (ou la bascule de debug) : on boit en penchant ;
    /// sinon, un tap boit une gorgée.
    private var canTilt: Bool {
        #if DEBUG
        if Self.debugLean != nil { return true }
        #endif
        return motion.isLive
    }

    private func updateMotion() {
        if scenePhase == .active { motion.start() } else { motion.stop() }
    }

    private func advance(to date: Date) {
        let dt = lastTick.map { min(max(date.timeIntervalSince($0), 0), SloshPhysics.maxStep) } ?? 0
        lastTick = date
        guard dt > 0 else { return }
        let shake = motion.consumeShake()
        let gravity = motion.gravity
        if !reduceMotion {
            energy.add(shake.energy)
            energy.decay(dt: dt)
            let target = DrinkingGlass.surfaceTarget(gravityX: gravity.x, gravityY: gravity.y)
            slosh = SloshPhysics.advance(slosh, target: target, impulse: shake.impulse, dt: dt,
                                         limit: DrinkingGlass.surfaceLimit).state
            phase += dt * (SloshPhysics.waveRate(velocity: slosh.velocity, energy: energy.value) + (glass.isEmpty ? 0 : 0.6))
        }
        drink(lean: currentLean(gravity), dt: dt, now: date)
    }

    private func currentLean(_ gravity: MotionTilt.Gravity) -> Double {
        #if DEBUG
        if let lean = Self.debugLean { return lean }
        #endif
        guard motion.isLive else { return 0 }
        return DrinkingGlass.lean(gravityY: gravity.y, gravityZ: gravity.z) ?? 0
    }

    private func drink(lean: Double, dt: Double, now: Date) {
        let flow = DrinkingGlass.flow(lean: lean)
        guard flow > 0, !glass.isEmpty else { return }
        if glass.drink(lean: lean, dt: dt) { return finish() }
        guard now >= nextGulp else { return }
        HapticsService.shared.play(HapticPatterns.glassGulp(flow: flow))
        nextGulp = now.addingTimeInterval(HapticPatterns.gulpInterval(flow: flow))
    }

    private func sip() {
        guard !glass.isEmpty else { return }
        HapticsService.shared.play(HapticPatterns.glassGulp(flow: 1))
        if glass.sip() { finish() }
    }

    private func finish() {
        HapticsService.shared.play(HapticPatterns.glassEmpty)
        plate = .offer
        UIAccessibility.post(notification: .layoutChanged, argument: nil)
    }

    private func refill() {
        HapticsService.shared.play(HapticPatterns.pour(volumeMl: DrinkingGlass.volumeMl))
        plateToken += 1
        plate = .offer
        withAnimation(reduceMotion ? nil : Brand.uiCurve(0.8)) { glass.refill() }
    }

    // MARK: - Compter le verre

    private func add() {
        guard let event = manager.addDrink(amount: DrinkingGlass.volumeMl, drink: DrinkCatalog.water) else { return }
        HapticsService.shared.play(HapticPatterns.pour(volumeMl: event.amountMl))
        plate = .added(event)
        plateToken += 1
        let token = plateToken
        let delay = UndoPlateTiming.duration(voiceOverRunning: UIAccessibility.isVoiceOverRunning)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            if token == plateToken, case .added = plate { plate = .done }
        }
    }

    private func undo(_ event: IntakeEvent) {
        plateToken += 1
        manager.removeEvent(id: event.id)
        HapticsService.shared.play(HapticPatterns.undo)
        plate = .offer
    }

    #if DEBUG
    /// `-HBGlassTilt <degrés>` : une bascule fixe, pour boire au simulateur.
    private static var debugLean: Double? {
        guard UserDefaults.standard.object(forKey: "HBGlassTilt") != nil else { return nil }
        return UserDefaults.standard.double(forKey: "HBGlassTilt") * .pi / 180
    }
    #endif
}
```

Note : `DrinkCatalog.water` existe (`HydrationManager.addPastDrink` l'emploie comme valeur par défaut). Si `"Undo"` est la clé existante sans commentaire, `String(localized: "Undo")` la reprend telle quelle.

- [ ] **Step 3: Accès par l'appui long sur l'anneau, et `-HBGlass`**

Dans `TodayView.swift` :
- Ajouter `@State private var showsGlass = false` (commentaire : « Le verre « Cul sec ! » (spec Sensations § 6.1). »).
- `isHidden` devient `isCovered || showsSettings || showsLog || showsGlass`.
- Dans `init`, bloc `#if DEBUG`, ajouter : `_showsGlass = State(initialValue: UserDefaults.standard.string(forKey: "HBGlass") == "on")` et compléter le commentaire Debug.
- Sur `ring`, après `.animation(reduceMotion ? nil : Brand.springy, value: isGoalReached)` :

```swift
            // Caché : un appui long ouvre le verre « Cul sec ! ». Jamais en
            // mode Modifier (spec Sensations § 6.1).
            .onLongPressGesture(minimumDuration: 0.6) {
                guard !isEditing else { return }
                HapticsService.shared.play(HapticPatterns.ringLongPress)
                showsGlass = true
            }
```

- À côté des `.sheet(…)` : `.fullScreenCover(isPresented: $showsGlass) { DrinkingGlassView(manager: manager) }`.
- Mettre à jour le commentaire d'en-tête du fichier : l'appui long sur l'anneau ouvre le verre caché.

- [ ] **Step 4: Accès par les Réglages**

Dans `SettingsSheet.swift`, ajouter `@State private var showsGlass = false`, et, après `HapticsSettingsSection()` et avant la section « Version » :

```swift
                // Le verre caché, trouvable ici (spec Sensations § 6.1).
                Section {
                    Button { showsGlass = true } label: {
                        Label { Text("Bottoms Up!", comment: "Hidden glass easter egg (iPhone): Settings row and screen title; drink it all in one go") }
                            icon: { Image(systemName: "waterbottle.fill") }
                    }
                }
```

et, sur le `NavigationStack` (à côté des autres modificateurs) : `.fullScreenCover(isPresented: $showsGlass) { DrinkingGlassView(manager: manager) }`.

- [ ] **Step 5: Chaînes**

`build/strings-t7.json` puis ADD_STRINGS, STRINGS_FIX, STRINGS (aucune sortie). `"Add"`, `"Close"` et `"Undo"` existent déjà.

```json
[
  {"key": "Bottoms Up!", "comment": "Hidden glass easter egg (iPhone): Settings row and screen title; drink it all in one go",
   "de": "Ex!", "es": "¡Hasta el fondo!", "fr": "Cul sec !", "it": "Tutto d'un fiato!",
   "ja": "ぐいっと！", "nl": "In één teug!", "pt": "De um gole só!", "zh-Hans": "一饮而尽！"},
  {"key": "Tilt your iPhone to drink", "comment": "Bottoms Up glass: hint",
   "de": "Neige dein iPhone, um zu trinken", "es": "Inclina tu iPhone para beber", "fr": "Penchez l'iPhone pour boire",
   "it": "Inclina l'iPhone per bere", "ja": "iPhoneを傾けて飲もう", "nl": "Kantel je iPhone om te drinken",
   "pt": "Incline o iPhone para beber", "zh-Hans": "倾斜 iPhone 来喝水"},
  {"key": "Tap the glass to take a sip", "comment": "Bottoms Up glass: hint without motion sensor",
   "de": "Tippe auf das Glas, um einen Schluck zu trinken", "es": "Toca el vaso para dar un sorbo",
   "fr": "Touchez le verre pour boire une gorgée", "it": "Tocca il bicchiere per bere un sorso",
   "ja": "グラスをタップしてひと口飲もう", "nl": "Tik op het glas om een slok te nemen",
   "pt": "Toque no copo para dar um gole", "zh-Hans": "轻点杯子喝一口"},
  {"key": "Refill", "comment": "Bottoms Up glass: button that fills the glass again",
   "de": "Nachfüllen", "es": "Rellenar", "fr": "Remplir", "it": "Riempi",
   "ja": "おかわり", "nl": "Bijvullen", "pt": "Encher de novo", "zh-Hans": "续杯"},
  {"key": "Add %@ to your day?", "comment": "Bottoms Up glass: offer to log the glass; %@ is an amount",
   "de": "%@ zu deinem Tag hinzufügen?", "es": "¿Añadir %@ a tu día?", "fr": "Ajouter %@ à ma journée ?",
   "it": "Aggiungere %@ alla tua giornata?", "ja": "%@を今日の記録に追加しますか？", "nl": "%@ aan je dag toevoegen?",
   "pt": "Adicionar %@ ao seu dia?", "zh-Hans": "将 %@ 添加到今天？"},
  {"key": "%@ added", "comment": "Bottoms Up glass: plate after logging the glass; %@ is an amount",
   "de": "%@ hinzugefügt", "es": "%@ añadidos", "fr": "%@ ajoutés", "it": "%@ aggiunti",
   "ja": "%@を追加しました", "nl": "%@ toegevoegd", "pt": "%@ adicionados", "zh-Hans": "已添加 %@"},
  {"key": "Take a Sip", "comment": "Bottoms Up glass: VoiceOver action that drinks a quarter of the glass",
   "de": "Einen Schluck trinken", "es": "Dar un sorbo", "fr": "Boire une gorgée", "it": "Bevi un sorso",
   "ja": "ひと口飲む", "nl": "Een slok nemen", "pt": "Dar um gole", "zh-Hans": "喝一口"},
  {"key": "Glass of water, %@ full", "comment": "Bottoms Up glass: VoiceOver label; %@ is a percentage",
   "de": "Glas Wasser, zu %@ voll", "es": "Vaso de agua, lleno al %@", "fr": "Verre d'eau, rempli à %@",
   "it": "Bicchiere d'acqua, pieno al %@", "ja": "水の入ったグラス、残り%@", "nl": "Glas water, %@ vol",
   "pt": "Copo de água, %@ cheio", "zh-Hans": "一杯水，剩余 %@"}
]
```

Le « ! » et le « ? » français sont précédés de U+202F (« Cul sec ! », « journée ? ») : les écrire avec ce caractère dans le JSON.

- [ ] **Step 6: Recette sur appareil et arguments de debug**

Dans `docs/TESTFLIGHT_IOS.md`, avant « ## Arguments de lancement de débogage », ajouter :

```markdown
## 10. Sensations : eau vivante, haptique, « Cul sec ! » (spec 2026-12-16)

Tout se vérifie sur un vrai iPhone (le simulateur n'a ni capteur ni moteur
haptique ; `-HBHaptics log` y écrit seulement les motifs joués).

- **Eau** : inclinaisons fines suivies dès environ 0,4°, 2 ou 3 rebonds avant
  de se poser, jusqu'à environ 34° ; une secousse fait partir l'eau **à
  l'opposé** du geste (signe à confirmer) et grandit les vagues, qui se
  calment en quelques secondes ; téléphone posé, l'animation s'arrête
  (aucune chaleur après 5 min sur Aujourd'hui, batterie normale).
- **Sentir l'eau** : vibration douce quand l'eau bouge, rien au repos, un
  « toc » quand la vague frappe le bord, jamais en rafale.
- **Versement** : une touche de 15 cl et une de 1 L ne vibrent pas pareil ;
  le menu d'une touche aussi ; « Maintenir pour ajouter » monte en force
  pendant l'appui, avec ses tics, puis verse ; « Ajouter une boisson
  oubliée » verse aussi. Une prise reçue du Mac ou ajoutée par le widget ne
  vibre pas.
- **Moments forts** : objectif atteint (montée puis trois tapes), jour d'un
  défi réussi (double tape, après le versement), « Annuler » sur la plaque
  d'ajout et dans le journal (trois taps qui descendent), « Réinitialiser ma
  journée » confirmé (vidange).
- **Gestes** : tic de sélection en changeant de page, de période et de barre
  dans le tableau de bord, en déplaçant un bloc ou en changeant la boisson
  de « Maintenir » en mode Modifier.
- **Réglages › Vibrations** : « Vibrations » coupé, plus rien ne vibre (tics
  compris) ; « Sentir l'eau » coupé, l'eau ne vibre plus mais le reste oui,
  et il est grisé quand « Vibrations » est coupé. Noter l'effet du réglage
  iOS Sons et vibrations › Vibrations système coupé sur les motifs.
- **« Cul sec ! »** : appui long sur l'anneau (pas en mode Modifier) et ligne
  des Réglages ouvrent le verre ; penché au-delà d'environ 60°, il se vide
  avec des « glou-glou » qui s'accélèrent ; redresser arrête ; posé écran
  vers le ciel, rien ne coule ; à vide : vibration, « Ajouter 25 cl à ma
  journée ? », « Ajouter » compte 25 cl (synchro Mac, Santé) puis « Annuler »
  le retire ; « Remplir » recommence ; ✕ et glissement vers le bas ferment.
  VoiceOver : « Boire une gorgée ». Réduire les animations : eau plate, mais
  pencher boit toujours. Mode économie d'énergie : l'invite devient
  « Touchez le verre pour boire une gorgée ».
```

Dans « ## Arguments de lancement de débogage », ajouter dans la liste :

```markdown
- `-HBHaptics log` : écrit chaque motif haptique joué dans la console (`[haptics] …`), simulateur compris ;
- `-HBWaveEnergy <0…1>` : l'eau de l'anneau démarre agitée (vagues hautes) ;
- `-HBGlass on` : ouvre le verre « Cul sec ! » au lancement ;
- `-HBGlassTilt <degrés>` : impose une bascule au verre (par exemple 90 : il se vide en 4 s).
```

- [ ] **Step 7: Vérifier**

Run: TEST + COUNT (**686**), GARDES, BUILD iOS, BUILD App Store Mac, LINT, LINT_NEW (et les nouveaux fichiers), STRINGS.
SIM puis :
- SHOT `-HBGlass on` → `build/t7-glass-full.png` : verre plein, titre « Cul sec ! » (lancer aussi avec `-AppleLanguages '(fr)'`), invite « Touchez le verre pour boire une gorgée » (pas de capteur au simulateur).
- SHOT `-HBGlass on -HBGlassTilt 75` avec `sleep 4` → `build/t7-glass-half.png` : verre à moitié vide environ.
- SHOT `-HBGlass on -HBGlassTilt 120` avec `sleep 6` → `build/t7-glass-empty.png` : verre vide, plaque « Ajouter 25 cl à ma journée ? », bouton « Remplir ».
- CONSOLE `-HBGlass on -HBGlassTilt 90` : le journal montre des `[haptics] glassGulp`, puis `[haptics] glassEmpty`.
- SHOT `-HBScreen settings` (et en français) : la ligne « Cul sec ! » sous la section Vibrations.
Relire chaque image ; aucune chaîne tronquée, rien qui déborde.

- [ ] **Step 8: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sensations" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBariOS/GlassCanvas.swift src/HydroBar/HydroBariOS/DrinkingGlassView.swift src/HydroBar/HydroBariOS/TodayView.swift src/HydroBar/HydroBariOS/SettingsSheet.swift src/HydroBar/HydroBarShared/Localizable.xcstrings docs/TESTFLIGHT_IOS.md
git commit -m "« Cul sec ! » : le verre caché que l'on vide en penchant l'iPhone

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

## Décisions prises pendant la rédaction du plan

- **Repos de l'eau** : `restAngle` passe de 0,001 à 0,0005 rad pour rester dix fois sous le nouveau seuil de réveil (0,007) ; deux tests existants sont recalés (4 s pour se poser, 2 s après un réveil) parce que l'eau rebondit volontairement plus.
- **Filtre** : `smoothing` 0,35 est la valeur de la spec ; si les tests du tremblement de la main échouent, la Task 1 la baisse jusqu'à 0,2 sans toucher au seuil de réveil (l'eau ne doit toujours pas tourner en continu dans une main immobile, pour la batterie).
- **Le verre ne boit pas écran vers le ciel** (gravité z < −0,7) : sans cette règle, un iPhone posé à plat sur une table (bascule de 90°) viderait le verre. Ajout à la spec § 6.3.
- **Surface du verre** : sa propre cible (`DrinkingGlass.surfaceTarget`, jusqu'à π/2) et `SloshPhysics.advance(limit:)` ; l'anneau garde 34°.
- **Défi** : la double tape se joue au passage « jour réussi » pendant que l'écran Aujourd'hui est visible, quelle que soit l'origine de la prise (une prise synchronisée arrivée écran ouvert la déclenche aussi) ; décalée de 1,1 s pour ne pas se mêler au versement ni à l'objectif.
- **Plaque du verre** : après « Annuler », la proposition revient ; après l'expiration de « Annuler », plus de plaque jusqu'à « Remplir » (pas de double ajout par erreur). Journal en lecture seule : pas de proposition.
- **Symbole des Réglages** : `waterbottle.fill` (pas de verre à pied, qui évoque l'alcool).
- **Gestes** : le tic de sélection se joue aussi en masquant ou montrant un bloc (même déclencheur que l'ordre des blocs dans `TodayEditPanel` si l'implémentation le lit depuis `layoutRaw`) — acceptable.
- **Points d'API non vérifiés au simulateur** : comportement de Core Haptics quand « Vibrations système » est coupé ; signe de l'impulsion des secousses ; ressenti des valeurs. Tous en recette § 10.
