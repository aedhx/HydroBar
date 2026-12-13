# HydroBar iPhone dans le monde du site : plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Habiller l'app iPhone de l'identité du site (fond d'écran, vitres sombres, Bricolage et Instrument Sans, anneau d'eau sensible au gyroscope) et lui donner des micro-interactions natives, sans rien changer au Mac.

**Architecture:**
- **`HydroBarBrand/`.** Un nouveau dossier synchronisé, compilé uniquement dans l'app iPhone et le widget iPhone. Il contient les polices, la palette, le fond d'écran, la vitre et l'anneau d'eau.
- **`HydroBarCore`.** La logique pure (remplissage de l'anneau, physique de l'eau, célébration quotidienne) va dans Core et y est testée sur Mac.
- **Écrans iPhone.** Ils se recomposent avec ces pièces.
- **Vues partagées avec le Mac.** Elles ne changent que sous `#if os(iOS)`.

**Tech Stack:** Swift 5, SwiftUI (iOS 18, macOS 15.1), Canvas et TimelineView, CoreMotion, CoreText (enregistrement des polices), WidgetKit, Swift Testing, SwiftLint.

**Spec:** `docs/superpowers/specs/2026-12-13-ios-identite-site-design.md`. La lire en entier avant toute tâche visuelle. Les valeurs y sont exactes.

## Global Constraints

- **Mac inchangé.**
  - Aucun fichier compilé pour le Mac ne change de comportement ni d'apparence.
  - Toute modification d'un fichier partagé (`HydroBarUI/`, `HydroBarShared/`, `HydroBarWidget/`, `HydroBarIntents/`) passe par `#if os(iOS)`, et la branche Mac reste celle d'avant, à l'octet près.
  - Les nouveaux fichiers de `HydroBarCore/` sont du code pur, qui n'est appelé par aucune vue Mac.
- **Core pur.** `HydroBarCore/*.swift` n'importe que `Foundation`, `Combine`, `UserNotifications` et `os` (scripts `check-core-imports.sh` et `check-core-standalone.sh`).
- **`HydroBarBrand/`.** Il est membre de `HydroBariOS` (`7E2A00000000000000000001`) et de `HydroBariOSWidgetExtension` (`7E2B00000000000000000001`), et d'aucune autre cible.
- **Tests.** Les 223 tests existants restent verts à chaque commit, et aucun test existant n'est modifié.
- **Couleurs** (valeurs exactes du § 3 de la spec) :
  - `water` = `#0a84ff`, `waterLight` = `#64d2ff`, `goal` = `#30d158`, `goalLight` = `#66d4cf` ;
  - `action` = `#0068d6`, `actionPressed` = `#005ec2` ;
  - `labelOnDark2` = `#c9d6ee`.
  - Pas de texte blanc sur `#0a84ff`. Le vert n'apparaît qu'à l'objectif atteint.
- **Polices.** Bricolage Grotesque pour les titres et les chiffres, Instrument Sans pour le texte. Toujours avec `relativeTo:` (Dynamic Type), et des chiffres tabulaires pour les nombres qui changent.
- **Mouvement.**
  - La courbe d'interface est `cubic-bezier(.16, 1, .3, 1)`, soit `Animation.timingCurve(0.16, 1, 0.3, 1, duration:)`. Le ressort est réservé à l'eau, à la pastille ✓ et aux touches pressées.
  - Avec « Réduire les animations », tout devient instantané et l'eau reste à plat. Les retours haptiques restent.
- **Thème.** Vitre sombre partout (`.preferredColorScheme(.dark)`), sauf la feuille Réglages, qui suit le système.
- **Accessibilité.**
  - Pas de taille fixe sans `relativeTo:`.
  - Un libellé VoiceOver sur chaque bouton à icône seule.
  - L'anneau forme un seul élément VoiceOver, dont le libellé est `manager.progressAccessibilitySummary`.
- **Chaînes.** Avant d'écrire une chaîne, réutiliser une clé existante de `HydroBarShared/Localizable.xcstrings` si elle a le même sens. Les nouvelles clés sont traduites en de, es, fr, it, ja, nl, pt et zh-Hans à la Task 10. Le catalogue ne perd rien.
- **Swift.** `SWIFT_VERSION = 5.0`.
- **Langue.** Commentaires et documentation en français.
- **Commits.** Chaque message de commit se termine par une ligne vide puis `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- **Confidentialité.** Ne jamais afficher la valeur de `DEVELOPMENT_TEAM`.

## Commandes de référence

Elles s'exécutent depuis `/Users/antoinedx/orca/workspaces/HydroBar/damselfish`, avec la signature désactivée (`CODE_SIGNING_ALLOWED=NO`).

```bash
# TEST — tous les tests Mac (≈ 2 min)
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd \
  -skip-testing:HydroBarUITests CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|TEST (SUCCEEDED|FAILED)"

# TEST_ONE — une suite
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

# SEED — données de démonstration : accueil terminé, quatre prises aujourd'hui
# (application au lancement via la file des prises du widget)
D=$(xcrun simctl get_app_container $DEV com.adxcool.HydroBar data)
xcrun simctl spawn $DEV defaults write com.adxcool.HydroBar hasCompletedOnboarding -bool YES
NOW=$(python3 -I -c "import time;print(time.time()-978307200)")
for i in 1 2 3 4; do OFF=(21600 14400 7200 1800); ML=(250 330 500 200)
  T=$(python3 -I -c "print($NOW-${OFF[$i]})")
  xcrun simctl spawn $DEV defaults write "$D/Library/Preferences/group.com.adxcool.HydroBar" \
    "widget_pending_drink.seed$i" -array -float $T -float ${ML[$i]}; done

# SHOT — lance un écran donné (build Debug, Task 4) et le capture
xcrun simctl launch $DEV com.adxcool.HydroBar -HBScreen today && sleep 4
xcrun simctl io $DEV screenshot build/shot-today.png
```

Les captures restent dans `build/`, qui n'est pas versionné. On les lit avec l'outil Read pour vérifier le rendu.

---

### Task 1: Logique pure de l'anneau, de l'eau et de la célébration (Core)

**Files:**
- Create: `src/HydroBar/HydroBarCore/RingFill.swift`
- Create: `src/HydroBar/HydroBarCore/SloshPhysics.swift`
- Create: `src/HydroBar/HydroBarCore/DailyCelebration.swift`
- Test: `src/HydroBar/HydroBarTests/RingFillTests.swift`, `SloshPhysicsTests.swift`, `DailyCelebrationTests.swift`

**Interfaces:**
- Consumes: `GoalCelebration.justReached(previousTotalMl:newTotalMl:goalMl:) -> Bool` (dans `HydroBarCore/GoalCelebration.swift`).
- Produces:
  - `enum RingFill { static func arcFractions(progress: Double) -> (first: Double, second: Double); static func waterLevel(progress: Double) -> Double }`
  - `struct SloshState: Equatable { var angle: Double; var velocity: Double; static let rest: SloshState }` et `enum SloshPhysics { static let maxAngle: Double; static func step(_ state: SloshState, target: Double, dt: Double) -> SloshState; static func isAtRest(_ state: SloshState, target: Double) -> Bool }`
  - `enum DailyCelebration { static func dayKey(for date: Date, calendar: Calendar) -> String; static func shouldCelebrate(previousTotalMl: Double, newTotalMl: Double, goalMl: Double, lastCelebratedDay: String?, today: String) -> Bool }`

- [ ] **Step 1: Tests qui échouent**

`src/HydroBar/HydroBarTests/RingFillTests.swift` :

```swift
//
//  RingFillTests.swift
//  HydroBarTests
//
//  Ce que l'anneau d'eau dessine pour une progression donnée : l'arc (deux
//  tours au plus) et la hauteur de l'eau dans le trou.
//

import Testing
@testable import HydroBar

@Test func belowTheGoalTheArcFollowsTheProgress() {
    let arcs = RingFill.arcFractions(progress: 0.4)
    #expect(arcs.first == 0.4)
    #expect(arcs.second == 0)
}

@Test func pastTheGoalASecondLapStarts() {
    let arcs = RingFill.arcFractions(progress: 1.3)
    #expect(arcs.first == 1)
    #expect(abs(arcs.second - 0.3) < 0.000_1)
}

@Test func theSecondLapStopsAtTwiceTheGoal() {
    let arcs = RingFill.arcFractions(progress: 3.5)
    #expect(arcs.first == 1)
    #expect(arcs.second == 1)
}

@Test func anInvalidProgressDrawsAnEmptyRing() {
    #expect(RingFill.arcFractions(progress: -0.2).first == 0)
    #expect(RingFill.arcFractions(progress: .nan).first == 0)
    #expect(RingFill.waterLevel(progress: .nan) == 0)
    #expect(RingFill.waterLevel(progress: -1) == 0)
}

@Test func theWaterLevelIsCappedAtFull() {
    #expect(RingFill.waterLevel(progress: 0.79) == 0.79)
    #expect(RingFill.waterLevel(progress: 1.6) == 1)
}
```

`src/HydroBar/HydroBarTests/SloshPhysicsTests.swift` :

```swift
//
//  SloshPhysicsTests.swift
//  HydroBarTests
//
//  L'eau de l'anneau suit l'inclinaison du téléphone avec un ressort amorti :
//  elle rejoint la cible sans dériver, reste dans ses bornes, ne saute pas
//  après une pause et finit par s'arrêter (pour couper l'animation).
//

import Testing
@testable import HydroBar

/// Simule `seconds` secondes à 60 images par seconde.
private func run(from state: SloshState = .rest, target: Double, seconds: Double) -> SloshState {
    var state = state
    for _ in 0..<Int(seconds * 60) {
        state = SloshPhysics.step(state, target: target, dt: 1.0 / 60)
    }
    return state
}

@Test func theWaterSettlesOnTheTilt() {
    let state = run(target: 0.3, seconds: 3)
    #expect(abs(state.angle - 0.3) < 0.001)
    #expect(SloshPhysics.isAtRest(state, target: 0.3))
}

@Test func theWaterNeverLeansPastItsLimit() {
    var state = SloshState.rest
    var largest = 0.0
    for _ in 0..<180 {
        state = SloshPhysics.step(state, target: 5, dt: 1.0 / 60)
        largest = max(largest, abs(state.angle))
    }
    #expect(largest <= SloshPhysics.maxAngle + 0.000_1)
}

@Test func aLongPauseDoesNotMakeTheWaterJump() {
    let state = SloshPhysics.step(.rest, target: 0.3, dt: 2)
    let oneFrame = SloshPhysics.step(.rest, target: 0.3, dt: 1.0 / 30)
    #expect(state == oneFrame)
}

@Test func waterAtRestOnAFlatPhoneStaysAtRest() {
    #expect(SloshPhysics.isAtRest(.rest, target: 0))
    #expect(SloshPhysics.step(.rest, target: 0, dt: 1.0 / 60) == .rest)
}

@Test func movingWaterIsNotAtRest() {
    let state = SloshPhysics.step(.rest, target: 0.3, dt: 1.0 / 60)
    #expect(!SloshPhysics.isAtRest(state, target: 0.3))
}
```

`src/HydroBar/HydroBarTests/DailyCelebrationTests.swift` :

```swift
//
//  DailyCelebrationTests.swift
//  HydroBarTests
//
//  La célébration de l'objectif sur iPhone se joue une fois par jour, au
//  moment où une prise franchit l'objectif.
//

import Testing
import Foundation
@testable import HydroBar

@Test func crossingTheGoalCelebratesOnce() {
    #expect(DailyCelebration.shouldCelebrate(previousTotalMl: 1_800, newTotalMl: 2_000, goalMl: 2_000,
                                             lastCelebratedDay: nil, today: "2026-12-13"))
}

@Test func aSecondCrossingTheSameDayIsNotCelebrated() {
    // Une prise supprimée puis remise refranchit l'objectif : pas de seconde fête.
    #expect(!DailyCelebration.shouldCelebrate(previousTotalMl: 1_800, newTotalMl: 2_000, goalMl: 2_000,
                                              lastCelebratedDay: "2026-12-13", today: "2026-12-13"))
}

@Test func yesterdaysCelebrationDoesNotBlockToday() {
    #expect(DailyCelebration.shouldCelebrate(previousTotalMl: 1_800, newTotalMl: 2_000, goalMl: 2_000,
                                             lastCelebratedDay: "2026-12-12", today: "2026-12-13"))
}

@Test func aDrinkBelowTheGoalIsNotCelebrated() {
    #expect(!DailyCelebration.shouldCelebrate(previousTotalMl: 1_000, newTotalMl: 1_200, goalMl: 2_000,
                                              lastCelebratedDay: nil, today: "2026-12-13"))
}

@Test func theDayKeyFollowsTheCalendarDay() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    let lateEvening = DateComponents(calendar: calendar, year: 2026, month: 12, day: 13, hour: 23, minute: 59).date!
    let nextMorning = DateComponents(calendar: calendar, year: 2026, month: 12, day: 14, hour: 0, minute: 1).date!
    #expect(DailyCelebration.dayKey(for: lateEvening, calendar: calendar) == "2026-12-13")
    #expect(DailyCelebration.dayKey(for: nextMorning, calendar: calendar) == "2026-12-14")
}
```

- [ ] **Step 2: Vérifier l'échec**

Run: TEST_ONE avec `RingFillTests`, puis `SloshPhysicsTests`, puis `DailyCelebrationTests` (on peut passer plusieurs `-only-testing:`).
Expected: échec de compilation, `cannot find 'RingFill' in scope` (idem pour les deux autres).

- [ ] **Step 3: Implémentation**

`src/HydroBar/HydroBarCore/RingFill.swift` :

```swift
//
//  RingFill.swift
//  HydroBar
//
//  Ce que l'anneau d'eau de l'iPhone dessine pour une progression donnée
//  (total du jour / objectif) : l'arc, sur deux tours au plus comme sur le
//  site, et la hauteur de l'eau dans le trou, plafonnée à plein.
//

import Foundation

enum RingFill {
    /// Fractions des deux tours de l'arc, chacune dans [0, 1].
    static func arcFractions(progress: Double) -> (first: Double, second: Double) {
        let value = sanitized(progress)
        return (min(value, 1), min(max(value - 1, 0), 1))
    }

    /// Hauteur de l'eau dans le trou de l'anneau : 0 vide, 1 plein.
    static func waterLevel(progress: Double) -> Double {
        min(sanitized(progress), 1)
    }

    private static func sanitized(_ progress: Double) -> Double {
        progress.isFinite ? max(progress, 0) : 0
    }
}
```

`src/HydroBar/HydroBarCore/SloshPhysics.swift` :

```swift
//
//  SloshPhysics.swift
//  HydroBar
//
//  L'eau de l'anneau penche avec le téléphone. L'angle de sa surface suit
//  l'inclinaison mesurée par un ressort amorti, avancé à chaque image : la
//  vue reste simple (elle lit un angle) et le comportement se teste ici.
//

import Foundation

struct SloshState: Equatable {
    var angle: Double
    var velocity: Double

    static let rest = SloshState(angle: 0, velocity: 0)
}

enum SloshPhysics {
    /// Inclinaison maximale de la surface, en radians (environ 26°).
    static let maxAngle = 0.45
    static let stiffness = 40.0
    static let damping = 9.0
    /// Au-delà, une image est traitée comme 1/30 s : après une pause, l'eau
    /// reprend où elle était au lieu de sauter.
    static let maxStep = 1.0 / 30
    private static let restAngle = 0.000_5
    private static let restVelocity = 0.005

    static func step(_ state: SloshState, target: Double, dt: Double) -> SloshState {
        let goal = clamp(target.isFinite ? target : 0)
        if isAtRest(state, target: goal) { return SloshState(angle: goal, velocity: 0) }
        let dt = min(max(dt, 0), maxStep)
        let acceleration = stiffness * (goal - state.angle) - damping * state.velocity
        let velocity = state.velocity + acceleration * dt
        let angle = clamp(state.angle + velocity * dt)
        return SloshState(angle: angle, velocity: angle == state.angle + velocity * dt ? velocity : 0)
    }

    static func isAtRest(_ state: SloshState, target: Double) -> Bool {
        abs(state.angle - clamp(target)) < restAngle && abs(state.velocity) < restVelocity
    }

    private static func clamp(_ angle: Double) -> Double {
        min(max(angle, -maxAngle), maxAngle)
    }
}
```

`src/HydroBar/HydroBarCore/DailyCelebration.swift` :

```swift
//
//  DailyCelebration.swift
//  HydroBar
//
//  La fête de l'objectif sur iPhone (gerbe de gouttelettes, retour haptique)
//  se joue une fois par jour, quand une prise franchit l'objectif. Le jour
//  déjà célébré est mémorisé sous forme de clé « aaaa-mm-jj ».
//

import Foundation

enum DailyCelebration {
    static let storageKey = "lastCelebratedDay"

    static func dayKey(for date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static func shouldCelebrate(previousTotalMl: Double, newTotalMl: Double, goalMl: Double,
                                lastCelebratedDay: String?, today: String) -> Bool {
        lastCelebratedDay != today
            && GoalCelebration.justReached(previousTotalMl: previousTotalMl, newTotalMl: newTotalMl, goalMl: goalMl)
    }
}
```

Si `theWaterNeverLeansPastItsLimit` ou `theWaterSettlesOnTheTilt` échoue, corriger l'implémentation, pas le test. Un angle borné annule la vitesse, ce qui est voulu.

- [ ] **Step 4: Vérifier le succès**

Run: les trois TEST_ONE, puis TEST, COUNT et GUARDS.
Expected: les trois suites passent, 238 tests (223 + 15), GUARDS sans erreur.

- [ ] **Step 5: Commit**

```bash
git add src/HydroBar/HydroBarCore/RingFill.swift src/HydroBar/HydroBarCore/SloshPhysics.swift \
  src/HydroBar/HydroBarCore/DailyCelebration.swift src/HydroBar/HydroBarTests/RingFillTests.swift \
  src/HydroBar/HydroBarTests/SloshPhysicsTests.swift src/HydroBar/HydroBarTests/DailyCelebrationTests.swift
git commit -m "Core : remplissage de l'anneau, physique de l'eau, fête quotidienne"
```

---

### Task 2: Les fondations de la marque (`HydroBarBrand/`)

**Files:**
- Create: `src/HydroBar/HydroBarBrand/BrandFonts.swift`, `BrandPalette.swift`, `Wallpaper.swift`, `Glass.swift`
- Create: `src/HydroBar/HydroBarBrand/Fonts/BricolageGrotesque.ttf`, `InstrumentSans.ttf`, `OFL-Bricolage.txt`, `OFL-Instrument.txt`
- Modify: `src/HydroBar/HydroBar.xcodeproj/project.pbxproj`
- Modify: `src/HydroBar/HydroBariOS/HydroBariOSApp.swift` (enregistrement des polices)

**Interfaces:**
- Consumes: rien.
- Produces :
  - `enum BrandFonts { static func register(); static func display(_ size: CGFloat, weight: BrandWeight = .heavy, relativeTo: Font.TextStyle) -> Font; static func text(_ size: CGFloat, weight: BrandWeight = .regular, relativeTo: Font.TextStyle) -> Font }`, avec `enum BrandWeight { case regular, medium, semibold, bold, heavy }`. Pour Bricolage : `heavy` ≈ 760 (titres) et `bold` = 700 (chiffres). Pour Instrument : `regular` 400, `semibold` 600, `bold` 650 à 700 (boutons).
  - `enum Brand` : les couleurs `water`, `waterLight`, `goal`, `goalLight`, `action`, `actionPressed`, `waterTint`, `waterTintStrong`, `track`, `matDark`, `matDeep`, `matGoal`, `plate`, `glassControl`, `labelOnDark`, `labelOnDark2`, `recapDeep`, `recapBright`, `fill` (toutes de type `Color`) ; les dégradés `waterGradient` et `goalGradient` (`LinearGradient`, en diagonale) ; `static func uiCurve(_ duration: Double) -> Animation` (courbe du site) ; `static let springy: Animation` (`.spring(response: 0.45, dampingFraction: 0.72)`).
  - `struct WallpaperView: View` (sans paramètre).
  - `enum GlassStyle { case dark, deep, goal, plate }`, `extension View { func glassPane(_ style: GlassStyle = .dark, cornerRadius: CGFloat = 30) -> some View }`, `struct GlassIconButton: View { init(systemImage: String, label: String, action: @escaping () -> Void) }`, `struct PressableStyle: ButtonStyle` (échelle 0,97 et liseré éclairci à l'appui).

- [ ] **Step 1: Polices**

Télécharger les TTF variables du dépôt `google/fonts`. Vérifier les URL : si un nom a changé, lister le dossier sur GitHub.

```bash
mkdir -p src/HydroBar/HydroBarBrand/Fonts
curl -fL -o src/HydroBar/HydroBarBrand/Fonts/BricolageGrotesque.ttf \
  "https://github.com/google/fonts/raw/main/ofl/bricolagegrotesque/BricolageGrotesque%5Bopsz,wdth,wght%5D.ttf"
curl -fL -o src/HydroBar/HydroBarBrand/Fonts/InstrumentSans.ttf \
  "https://github.com/google/fonts/raw/main/ofl/instrumentsans/InstrumentSans%5Bwdth,wght%5D.ttf"
cp src/website/assets/fonts/OFL-Bricolage.txt src/website/assets/fonts/OFL-Instrument.txt src/HydroBar/HydroBarBrand/Fonts/
file src/HydroBar/HydroBarBrand/Fonts/*.ttf   # Expected: TrueType Font data
```

- [ ] **Step 2: Groupe synchronisé dans le projet**

Dans `project.pbxproj`, ajouter en suivant le modèle de `7E1C00000000000000000004 /* HydroBarIntents */` :

```
		7E1C00000000000000000005 /* HydroBarBrand */ = {
			isa = PBXFileSystemSynchronizedRootGroup;
			path = HydroBarBrand;
			sourceTree = "<group>";
		};
```

Puis :
- l'ajouter aux `children` du groupe principal, à côté des autres dossiers synchronisés ;
- l'ajouter aux `fileSystemSynchronizedGroups` de `7E2A00000000000000000001 /* HydroBariOS */` et de `7E2B00000000000000000001 /* HydroBariOSWidgetExtension */`, **et d'aucune autre cible**.

Les `.ttf` et `.txt` deviennent des ressources de ces deux cibles.

Le widget iPhone compile aussi `HydroBarCore/RingFill.swift`, dont `WaterRingView` a besoin à la Task 3. Ajouter une référence de fichier et une entrée de build pour lui, sur le modèle de l'entrée `7E2B00000000000000000020 /* AppGroupStore.swift in Sources */` de la phase de compilation `7E2B00000000000000000003`. Pour cela, chercher comment `AppGroupStore.swift` est référencé (`fileRef`), puis faire de même :
- `7E1A000200000002` : référence de fichier `RingFill.swift`, chemin `HydroBarCore/RingFill.swift` ;
- `7E2B00000000000000000021` : `RingFill.swift in Sources`.

Si la référence d'`AppGroupStore` est construite autrement, reproduire exactement son schéma.

- [ ] **Step 3: `BrandFonts.swift`**

```swift
//
//  BrandFonts.swift
//  HydroBarBrand
//
//  Les polices du site : Bricolage Grotesque pour les titres et les
//  chiffres, Instrument Sans pour le texte. Ce sont des polices variables
//  (OFL) embarquées dans l'app et le widget iPhone, enregistrées au lancement
//  par CoreText : aucun Info.plist à toucher, et le widget les enregistre
//  lui-même.
//

import SwiftUI
import CoreText

enum BrandWeight { case regular, medium, semibold, bold, heavy }

enum BrandFonts {
    private static var registered = false

    /// À appeler une fois au lancement de l'app et du widget.
    static func register() {
        guard !registered else { return }
        registered = true
        for name in ["BricolageGrotesque", "InstrumentSans"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    static func display(_ size: CGFloat, weight: BrandWeight = .heavy, relativeTo style: Font.TextStyle) -> Font {
        Font.custom(displayName(weight), size: size, relativeTo: style)
    }

    static func text(_ size: CGFloat, weight: BrandWeight = .regular, relativeTo style: Font.TextStyle) -> Font {
        Font.custom(textName(weight), size: size, relativeTo: style)
    }
}
```

`displayName(_:)` et `textName(_:)` renvoient les **noms PostScript des instances nommées** de chaque police variable. Pour les trouver, ajouter un test temporaire, ou un `print` en Debug à retirer avant le commit, qui liste les descripteurs :

```swift
let descriptors = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor] ?? []
descriptors.forEach { print(CTFontDescriptorCopyAttribute($0, kCTFontNameAttribute) ?? "") }
```

Un `Text` rendu avec chaque nom doit s'afficher dans la bonne police, à vérifier sur capture. Si aucune instance nommée n'existe pour une graisse, prendre la plus proche, par exemple ExtraBold pour 760. Noter les noms retenus dans un commentaire.

- [ ] **Step 4: `BrandPalette.swift`**

Une `enum Brand` avec les valeurs exactes du § 3 de la spec. Les teintes rgba sont construites avec `Color(red:green:blue:opacity:)` en divisant par 255. Exemple :

```swift
enum Brand {
    static let water = Color(red: 10 / 255, green: 132 / 255, blue: 1)                     // #0a84ff
    static let waterLight = Color(red: 100 / 255, green: 210 / 255, blue: 1)               // #64d2ff
    static let goal = Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255)               // #30d158
    static let goalLight = Color(red: 102 / 255, green: 212 / 255, blue: 207 / 255)        // #66d4cf
    static let action = Color(red: 0, green: 104 / 255, blue: 214 / 255)                   // #0068d6
    static let actionPressed = Color(red: 0, green: 94 / 255, blue: 194 / 255)             // #005ec2
    static let waterTint = water.opacity(0.25)
    static let waterTintStrong = water.opacity(0.4)
    static let track = Color(red: 142 / 255, green: 142 / 255, blue: 147 / 255).opacity(0.3)
    static let matDark = Color(red: 24 / 255, green: 26 / 255, blue: 33 / 255).opacity(0.62)
    static let matDeep = Color(red: 14 / 255, green: 16 / 255, blue: 22 / 255).opacity(0.72)
    static let matGoal = Color(red: 14 / 255, green: 40 / 255, blue: 30 / 255).opacity(0.66)
    static let plate = Color(red: 48 / 255, green: 50 / 255, blue: 60 / 255).opacity(0.66)
    static let glassControl = Color.white.opacity(0.14)
    static let labelOnDark = Color.white
    static let labelOnDark2 = Color(red: 201 / 255, green: 214 / 255, blue: 238 / 255)     // #c9d6ee
    static let recapDeep = Color(red: 0, green: 88 / 255, blue: 196 / 255)                 // #0058c4
    static let recapBright = Color(red: 10 / 255, green: 108 / 255, blue: 214 / 255)       // #0a6cd6
    static let fill = Color(red: 120 / 255, green: 120 / 255, blue: 128 / 255).opacity(0.32)

    static let waterGradient = LinearGradient(colors: [water, waterLight], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let goalGradient = LinearGradient(colors: [goal, goalLight], startPoint: .topLeading, endPoint: .bottomTrailing)

    /// Courbe des transitions du site, cubic-bezier(.16, 1, .3, 1).
    static func uiCurve(_ duration: Double) -> Animation { .timingCurve(0.16, 1, 0.3, 1, duration: duration) }
    /// Ressort des objets de l'app : l'eau, la pastille ✓, une touche.
    static let springy = Animation.spring(response: 0.45, dampingFraction: 0.72)
}
```

- [ ] **Step 5: `Wallpaper.swift`**

Une `WallpaperView` dessinée dans un `Canvas` qui remplit son cadre (`.ignoresSafeArea()` côté appelant) :
- **Fond :** un dégradé linéaire à 160° avec les arrêts `#5c9f92` (0), `#3f86a6` (0,30), `#3060c0` (0,65) et `#22389e` (1).
- **Taches de couleur :** deux dégradés radiaux, l'un `#6aa98f` en haut à gauche (rayon 120 % de la largeur, opaque au centre, transparent à 60 %), l'autre `#2a4fb0` en bas à gauche (centre à 20 % et 85 %).
- **Vagues :** trois ou quatre bandes ondulées, blanches à 6 ou 7 %, floutées par `.blur(radius: 12)` appliqué sur une couche du Canvas (`context.drawLayer` puis `context.addFilter(.blur(radius:))`), à 30 %, 55 % et 80 % de la hauteur, avec une légère pente descendante vers la droite.

Le rendu doit rappeler `src/website/assets/wallpaper.jpg`. Comparer une capture de l'app à cette image avec l'outil Read.

- [ ] **Step 6: `Glass.swift`**

```swift
enum GlassStyle { case dark, deep, goal, plate }

private struct GlassPaneModifier: ViewModifier {
    let style: GlassStyle
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background {
                shape.fill(.ultraThinMaterial)
                    .overlay(shape.fill(tint))
            }
            .overlay {
                // Liseré : reflet de 1 pt en haut et filet intérieur de 1 pt.
                shape.strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                shape.strokeBorder(LinearGradient(colors: [Color.white.opacity(0.26), .clear],
                                                  startPoint: .top, endPoint: .center), lineWidth: 1)
            }
            .clipShape(shape)
            .shadow(color: .black.opacity(0.22), radius: 30, y: 24)
    }

    private var tint: Color {
        switch style {
        case .dark: Brand.matDark
        case .deep: Brand.matDeep
        case .goal: Brand.matGoal
        case .plate: Brand.plate
        }
    }
}

extension View {
    func glassPane(_ style: GlassStyle = .dark, cornerRadius: CGFloat = 30) -> some View {
        modifier(GlassPaneModifier(style: style, cornerRadius: cornerRadius))
    }
}
```

Mettre le `.overlay` avant le `.clipShape`, et l'ombre sur une couche qui n'est pas découpée. Ajuster l'ordre pour que l'ombre reste visible, en contrôlant sur capture.

Également dans `Glass.swift` :
- `GlassIconButton` : un cercle de 44 pt en `Brand.glassControl`, avec un filet intérieur blanc à 22 %, une icône SF Symbol en `labelOnDark`, `.accessibilityLabel(label)` et `PressableStyle`.
- `PressableStyle` : `scaleEffect(configuration.isPressed ? 0.97 : 1)`, une luminosité de +0,06 à l'appui, et l'animation `Brand.uiCurve(0.2)`. Si Réduire les animations est actif, `nil`.

- [ ] **Step 7: Enregistrement au lancement**

Dans `HydroBariOSApp.init()`, ou en tête de `body` si l'app n'a pas d'`init`, appeler `BrandFonts.register()`.

- [ ] **Step 8: Vérifier**

1. Lancer BUILD_IOS.
   - Expected : `** BUILD SUCCEEDED **`.
   - `ls build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app/*.ttf` liste les deux polices.
   - `ls build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app/PlugIns/HydroBariOSWidgetExtension.appex/*.ttf` aussi.
2. Lancer BUILD_APPSTORE.
   - Expected : `** BUILD SUCCEEDED **`.
   - `find build/dd-appstore -name "*.ttf"` ne trouve rien : le Mac n'embarque pas les polices.
3. Lancer TEST, COUNT (238), GUARDS et LINT.

- [ ] **Step 9: Commit**

```bash
git add src/HydroBar/HydroBarBrand src/HydroBar/HydroBar.xcodeproj/project.pbxproj src/HydroBar/HydroBariOS/HydroBariOSApp.swift
git commit -m "iPhone : polices, palette, fond d'écran et vitre du site"
```

---

### Task 3: L'anneau d'eau et le gyroscope

**Files:**
- Create: `src/HydroBar/HydroBarBrand/WaterRingView.swift`
- Create: `src/HydroBar/HydroBariOS/MotionTilt.swift`
- Create: `src/HydroBar/HydroBariOS/LiveWaterRing.swift`

**Interfaces:**
- Consumes :
  - `RingFill.arcFractions(progress:)`, `RingFill.waterLevel(progress:)`, `SloshState`, `SloshPhysics.step/isAtRest` (Task 1) ;
  - `Brand.*`, `BrandFonts.display` (Task 2) ;
  - `manager.currentMl`, `manager.targetMl`, `manager.expectedProgress: Double?`, `manager.progressAccessibilitySummary`, `manager.displayValue(for:)`, `manager.paceDeficitMl`.
- Produces :
  - `struct WaterRingState: Equatable { var progress: Double; var paceFraction: Double?; var tiltRadians: Double; var wavePhase: Double; var isGoalReached: Bool; var bubbles: Bool }`
  - `struct WaterRingView: View { init(state: WaterRingState, percentText: String, accessibilityLabel: String) }` : la vue d'affichage, statique, utilisable dans le widget.
  - `final class MotionTilt: ObservableObject { @Published private(set) var target: Double; func start(); func stop() }`
  - `struct LiveWaterRing: View { init(manager: HydrationManager, isGoalReached: Bool, bubbles: Bool) }` : l'anneau vivant de l'écran Aujourd'hui (gyroscope, ressort, ondulation, montée à l'ouverture).

- [ ] **Step 1: `WaterRingView`**

Elle suit le § 5 de la spec. Le dessin se fait dans un `GeometryReader`, le diamètre est `min(width, height)` et l'épaisseur de l'arc 8 % du diamètre.
1. **Piste :** un `Circle().stroke(Brand.track, lineWidth:)`.
2. **Eau :** dans un `Circle()` intérieur de rayon `r - épaisseur × 0,9`, utilisé comme masque, un `Canvas` dessine la surface. C'est une onde sinusoïdale d'amplitude 3 % du diamètre et de longueur d'onde 60 % du diamètre, déphasée de `wavePhase`, autour de la hauteur `level = RingFill.waterLevel(progress:)` : y = rayon intérieur × (1 − 2 × level). Toute la forme tourne de `tiltRadians` autour du centre.
   - Le remplissage est un dégradé vertical `waterLight` → `water`, ou `goalLight` → `goal` si `isGoalReached`.
   - Si `bubbles`, dessiner 6 petits cercles blancs à 35 %, placés de façon déterministe (selon `wavePhase`) sous la surface.
   - Le fond du trou est `Brand.matDeep` à 50 %.
3. **Arc :**
   - Premier tour : `Circle().trim(from: 0, to: first)`, en trait arrondi, avec `waterGradient` ou `goalGradient`, tourné de −90°.
   - Second tour (si `second > 0`) : le même tracé avec `water` assombri (`.brightness(-0.25)`).
4. **Repère d'allure :** si `paceFraction` existe, une capsule blanche à 75 %, de 2,5 % du diamètre de long sur 1 % de large, placée sur la piste à cet angle et orientée vers le centre.
5. **Centre :**
   - `percentText` en `BrandFonts.display(diamètre × 0,2, weight: .bold, relativeTo: .largeTitle)`, avec `.monospacedDigit()` et `.contentTransition(.numericText())`, en `labelOnDark`.
   - Ombre `.shadow(color: Color(red: 0, green: 30 / 255, blue: 80 / 255).opacity(0.45), radius: 12, y: 2)`.
6. **Accessibilité :** `.accessibilityElement(children: .ignore)` et `.accessibilityLabel(accessibilityLabel)`.

`WaterRingView` n'a ni état ni animation propres : c'est l'appelant qui anime ses entrées.

- [ ] **Step 2: `MotionTilt`**

```swift
import CoreMotion
import Foundation

/// L'inclinaison du téléphone vue par l'eau de l'anneau : l'angle de la
/// gravité dans le plan de l'écran, borné. Tourne à 60 Hz seulement quand
/// on le démarre (écran Aujourd'hui visible, app active), jamais en mode
/// économie d'énergie.
final class MotionTilt: ObservableObject {
    @Published private(set) var target: Double = 0
    private let motion = CMMotionManager()

    func start() {
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive,
              !ProcessInfo.processInfo.isLowPowerModeEnabled else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 60
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let gravity = data?.gravity else { return }
            let angle = atan2(gravity.x, -gravity.y)
            self?.target = min(max(angle, -SloshPhysics.maxAngle), SloshPhysics.maxAngle)
        }
    }

    func stop() {
        motion.stopDeviceMotionUpdates()
        target = 0
    }
}
```

Le simulateur n'a pas de gyroscope : `isDeviceMotionAvailable` y est faux, et `target` reste à 0. Le signe de l'angle se vérifie sur appareil lors de la recette. Laisser un commentaire qui le dit.

- [ ] **Step 3: `LiveWaterRing`**

```swift
/// L'anneau vivant de l'écran Aujourd'hui : il anime WaterRingView avec le
/// gyroscope (ressort de SloshPhysics), l'ondulation et la montée à
/// l'ouverture. Avec « Réduire les animations », l'eau est plate et le
/// niveau change sans transition.
struct LiveWaterRing: View {
    @ObservedObject var manager: HydrationManager
    let isGoalReached: Bool
    let bubbles: Bool
    @StateObject private var tilt = MotionTilt()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var slosh = SloshState.rest
    @State private var phase = 0.0
    @State private var lastTick: Date?
    @State private var shownProgress = 0.0
    …
}
```

Comportement :
- **Animation :** une `TimelineView(.animation(paused: isPaused))`. Elle est en pause si `reduceMotion`, si la scène n'est pas active, ou si `SloshPhysics.isAtRest(slosh, target: tilt.target)` et qu'il n'y a pas de bulles. À chaque image : `dt = now - lastTick`, puis `slosh = SloshPhysics.step(slosh, target: tilt.target, dt:)`, puis `phase += dt × (1,2 si l'eau bouge ou s'il y a des bulles, sinon 0,4)`.
  - Mettre à jour l'état depuis la `TimelineView` sans modifier un `@State` pendant le calcul de `body`. Utiliser `.onChange(of: context.date)` sur un élément interne, ou un petit modèle `ObservableObject` qui avance dans un `Task`. Choisir la solution la plus simple qui compile sans avertissement « Modifying state during view update ».
- **Gyroscope :** `tilt.start()` dans `.onAppear` et quand `scenePhase == .active` (si pas `reduceMotion`) ; `tilt.stop()` dans `.onDisappear` et hors de `.active`.
- **Ouverture :** `shownProgress` part de 0 et passe à `progress` au premier `onAppear` avec `Brand.uiCurve(1.0)`. Ensuite, chaque changement de `progress` s'anime avec `Brand.springy`. Avec Réduire les animations, aucune animation.
- **Progression :** `progress = manager.targetMl > 0 ? manager.currentMl / manager.targetMl : 0`. Le texte vaut `"\(Int((shownProgress * 100).rounded()))%"`.
- **État transmis :** `WaterRingState(progress: shownProgress, paceFraction: manager.expectedProgress, tiltRadians: reduceMotion ? 0 : slosh.angle, wavePhase: phase, isGoalReached: isGoalReached, bubbles: bubbles && !reduceMotion)`.

- [ ] **Step 4: Vérifier**

1. Lancer BUILD_IOS (sans avertissement nouveau), puis LINT.
2. Brancher temporairement `LiveWaterRing` en tête de l'actuelle `TodayView`, à la place de `ProgressRingView`. Lancer SIM, SEED et l'app, puis capturer `build/shot-ring.png`.
   - Expected : l'anneau d'environ 79 %, l'eau visible dans le trou, le pourcentage en Bricolage.
3. **Garder ce branchement.** La Task 4 réécrit `TodayView` de toute façon.

- [ ] **Step 5: Commit**

```bash
git add src/HydroBar/HydroBarBrand/WaterRingView.swift src/HydroBar/HydroBariOS/MotionTilt.swift \
  src/HydroBar/HydroBariOS/LiveWaterRing.swift src/HydroBar/HydroBariOS/TodayView.swift
git commit -m "iPhone : l'anneau d'eau, qui penche avec le téléphone"
```

---

### Task 4: L'écran Aujourd'hui

**Files:**
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift` (réécriture)
- Create: `src/HydroBar/HydroBariOS/PresetKey.swift`, `src/HydroBar/HydroBariOS/DropEffect.swift`
- Modify: `src/HydroBar/HydroBariOS/HoldToAddButton.swift` (habillage seulement, la logique ne change pas)
- Modify: `src/HydroBar/HydroBariOS/HydroBariOSApp.swift` (thème sombre, `-HBScreen`)

**Interfaces:**
- Consumes : `LiveWaterRing` (Task 3) ; `glassPane`, `GlassIconButton`, `PressableStyle`, `WallpaperView`, `Brand`, `BrandFonts` (Task 2) ; `DayKindChip`, `BottleView`, `PresetSuggestionBanner`, `LogEventRow`, `StatisticsSheet`, `SettingsSheet`, `TodayLogSheet` (existants).
- Produces :
  - `struct PresetKey: View { init(manager: HydrationManager, amountMl: Double, onAdd: (CGPoint) -> Void) }` : `onAdd` reçoit le centre de la touche, dans l'espace de coordonnées nommé `"today"`.
  - `struct DropEffect: View { init(drops: [DropEffect.Drop]) }` avec `struct Drop: Identifiable { let id: UUID; let from: CGPoint; let to: CGPoint }`.
  - L'argument de lancement Debug `-HBScreen today|log|stats|settings|onboarding`.

- [ ] **Step 1: Composition**

`TodayView` suit le § 4.1 de la spec, de l'arrière vers l'avant :
1. `WallpaperView().ignoresSafeArea()`.
2. Une barre du haut : `GlassIconButton(systemImage: "chart.bar.fill", label: "Statistics")` (clé existante, comme dans l'actuelle `TodayView`) ; au centre, un `VStack` avec « Today » (clé existante `"Today"`, commentaire `"Title for today's view"`) en `BrandFonts.display(22, relativeTo: .title2)` et la date (`Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))`) en `BrandFonts.text(14, weight: .medium, relativeTo: .subheadline)` et `labelOnDark2` ; enfin `GlassIconButton(systemImage: "gearshape.fill", label: "Settings")`. Les deux boutons ouvrent les feuilles existantes.
3. La vitre : `VStack` avec `.glassPane(.dark)` (`.goal` quand l'objectif est atteint, Task 5), et un `.padding(.horizontal, 12)` sur l'écran. Elle contient :
   - un `ScrollView` (indicateurs masqués) avec, de haut en bas :
     - `LiveWaterRing(manager:isGoalReached:bubbles:)`, de largeur 75 % de l'écran (`containerRelativeFrame(.horizontal) { w, _ in w * 0.75 }`) ;
     - la légende : quantité sur objectif et allure, en `BrandFonts.text(15, weight: .medium, relativeTo: .subheadline)`, en `labelOnDark2`. Reprendre les clés et formats de légende de `ProgressRingView`, et non de nouvelles chaînes, en lisant comment `ProgressRingView` construit sa légende ;
     - `DayKindChip` si `manager.dayPlan.enabled` ;
     - `BottleView` si `manager.bottleModeEnabled` ;
     - l'aperçu du journal : les trois dernières prises (`LogEventRow`), séparées par des filets blancs à 12 %, puis « Today's log (n) › » ;
     - `PresetSuggestionBanner` ;
   - sous le `ScrollView`, fixes en bas de la vitre : une rangée de `PresetKey`, puis `HoldToAddButton`.
4. Une couche `DropEffect` par-dessus le tout (`allowsHitTesting(false)`), dans l'espace de coordonnées `"today"`.

Le texte de la vitre est en `labelOnDark` et `labelOnDark2`, et les heures du journal sont en chiffres tabulaires.

- [ ] **Step 2: `PresetKey`**

```swift
/// Une touche de preset dans le style du site : teinte d'eau à 25 %, filet
/// intérieur blanc à 14 %, chiffres en Instrument Sans 650. Au tap, elle
/// s'allume en bleu action 0,35 s, ajoute la quantité et lance une goutte
/// vers l'anneau.
struct PresetKey: View { … }
```

- La hauteur est de 52 pt minimum, avec des coins de 14 pt et `PressableStyle`.
- Au tap :
  - `manager.addWater(amount:)` ;
  - `flash = true`, puis retour à `false` après 0,35 s (`.task(id:)` ou `DispatchQueue.main.asyncAfter`) ;
  - `onAdd(centre)` ;
  - retour haptique `.sensoryFeedback(.impact(weight: .light), trigger: taps)`.
- Le fond vaut `flash ? Brand.action : Brand.waterTint`, animé avec `Brand.uiCurve(0.2)`.
- Le libellé VoiceOver reprend la clé existante `"Add %@"`.

- [ ] **Step 3: `DropEffect`**

Une goutte (`Image(systemName: "drop.fill")` en `Brand.waterLight`, de 18 pt) va de `from` à `to` (le centre de l'anneau, mesuré par une `GeometryReader` ou des `anchorPreference`) en 0,5 s, avec `Brand.uiCurve(0.5)` et une légère courbe (décalage x au milieu).

À l'arrivée, elle laisse place à trois ou quatre gouttelettes qui s'écartent de 14 pt et s'effacent en 0,25 s. Chaque goutte se retire de la liste à la fin de son animation.

Avec Réduire les animations, rien ne s'affiche.

- [ ] **Step 4: `HoldToAddButton` habillé**

La logique (minuteur, session, VoiceOver, arrêt hors scène active) ne change pas. Seule l'apparence change :
- un fond `Brand.action` (`actionPressed` pendant l'appui) ;
- des coins de 14 pt et une hauteur minimale de 56 pt ;
- un libellé en `BrandFonts.text(18, weight: .bold, relativeTo: .headline)` blanc.

Pendant l'appui, l'écran passe `bubbles: true` au `LiveWaterRing`. Pour cela, `HoldToAddButton` reçoit un `Binding<Bool> isHolding`, ou expose son état d'appui par un `onHoldChange: (Bool) -> Void`. Choisir le plus simple et le documenter.

Les tics haptiques existants restent.

- [ ] **Step 5: Thème et `-HBScreen`**

Dans `HydroBariOSApp` / `RootView` :
- appliquer `.preferredColorScheme(.dark)` à `TodayView` et à l'accueil ;
- dans `#if DEBUG`, lire `UserDefaults.standard.string(forKey: "HBScreen")` (les arguments `-HBScreen stats` alimentent ce domaine) :
  - `log`, `stats` ou `settings` ouvre la feuille correspondante au premier affichage ;
  - `onboarding` force l'affichage de l'accueil, sans écrire `hasCompletedOnboarding` ;
  - `today` ne fait rien.

`TodayView` expose pour cela un paramètre `initialSheet` (une petite `enum` privée).

- [ ] **Step 6: Vérifier**

1. Lancer BUILD_IOS et LINT.
2. Lancer SIM, SEED, puis SHOT `today` → `build/shot-today.png`, et lire la capture.
   - Expected : le fond d'écran, la vitre, l'anneau en grand avec de l'eau, la légende, le journal en lignes fines, les presets teintés et le bouton bleu action en bas.
3. Capturer aussi `-HBScreen stats` et `-HBScreen log`, qui ouvrent les feuilles encore non restylées.
4. Lancer TEST, COUNT (238), GUARDS et BUILD_APPSTORE.

- [ ] **Step 7: Commit**

```bash
git add src/HydroBar/HydroBariOS
git commit -m "iPhone : écran Aujourd'hui dans le monde du site"
```

---

### Task 5: Objectif atteint

**Files:**
- Create: `src/HydroBar/HydroBariOS/CelebrationBurst.swift`, `src/HydroBar/HydroBariOS/GoalCelebrator.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift`

**Interfaces:**
- Consumes : `DailyCelebration.dayKey/shouldCelebrate/storageKey` (Task 1) ; `manager.currentMl`, `manager.targetMl`, `manager.holdTotalMl` ; `glassPane(.goal)`, `Brand.springy`, `Brand.goal` (Task 2).
- Produces :
  - `final class GoalCelebrator: ObservableObject { @Published private(set) var burstID: Int; func totalChanged(from old: Double, to new: Double, goalMl: Double, now: Date) }` : il incrémente `burstID` quand `DailyCelebration.shouldCelebrate` vaut vrai, et mémorise la clé du jour dans `UserDefaults.standard` sous `DailyCelebration.storageKey`.
  - `struct CelebrationBurst: View { init(trigger: Int) }`.

- [ ] **Step 1: État atteint**

`isGoalReached = manager.targetMl > 0 && manager.currentMl >= manager.targetMl` est passé à `LiveWaterRing` et choisit `glassPane(.goal)`. Le changement de teinte s'anime avec `Brand.uiCurve(0.6)`.

Une pastille ✓ (un cercle `Brand.goal` de 30 pt avec `checkmark` blanc, en gras) se pose en haut à droite de l'anneau quand l'objectif est atteint. Elle apparaît avec `.transition(.scale.combined(with: .opacity))` et `Brand.springy`.

Une réouverture le même jour montre directement cet état.

- [ ] **Step 2: Déclenchement**

Dans `TodayView`, `.onChange(of: manager.currentMl) { old, new in celebrator.totalChanged(from: old, to: new, goalMl: manager.targetMl, now: .now) }`.

Le total affiché inclut l'appui « Maintenir pour ajouter » en cours. C'est voulu : l'eau franchit l'objectif sous le pouce, et le Mac célèbre aussi au franchissement. La notification « Objectif atteint » reste gérée par le manager.

- [ ] **Step 3: `CelebrationBurst`**

Un `Canvas` dans une `TimelineView(.animation)` active pendant 1,2 s après chaque changement de `trigger` :
- 24 gouttelettes partent du centre de l'anneau, avec des angles répartis et légèrement aléatoires (graine = `trigger`) ;
- vitesse initiale de 280 à 420 pt/s, gravité de 600 pt/s², taille de 4 à 8 pt ;
- couleurs alternées `goal`, `goalLight` et `waterLight` ;
- opacité qui décroît linéairement.

Elle s'accompagne de `.sensoryFeedback(.success, trigger: trigger)`.

Avec Réduire les animations, pas de gerbe, mais le retour haptique reste.

- [ ] **Step 3b: Test unitaire de `GoalCelebrator`**

Le test va dans `HydroBarTests` si `GoalCelebrator` peut vivre dans Core, c'est-à-dire s'il n'importe que Foundation et Combine. Dans ce cas, le placer dans `HydroBarCore/` et non dans `HydroBariOS/`, et lui injecter `UserDefaults`, par exemple `init(defaults: UserDefaults = .standard, calendar: Calendar = .current)`.

Test `GoalCelebratorTests.swift` :

```swift
import Testing
import Foundation
@testable import HydroBar

@Test func crossingTheGoalFiresOneBurstPerDay() {
    let defaults = UserDefaults(suiteName: "GoalCelebratorTests-\(UUID())")!
    let celebrator = GoalCelebrator(defaults: defaults, calendar: Calendar(identifier: .gregorian))
    let now = Date(timeIntervalSince1970: 1_797_000_000)
    celebrator.totalChanged(from: 1_800, to: 2_000, goalMl: 2_000, now: now)
    celebrator.totalChanged(from: 1_700, to: 2_100, goalMl: 2_000, now: now.addingTimeInterval(60))
    #expect(celebrator.burstID == 1)
}
```

Run: TEST_ONE `GoalCelebratorTests`. Il doit échouer d'abord, puis passer.

- [ ] **Step 4: Vérifier**

1. Lancer BUILD_IOS, puis TEST et COUNT (239).
2. Lancer SIM et SEED avec des quantités qui dépassent l'objectif (par exemple 600, 600, 500, 400 pour un objectif de 2000), puis SHOT `today`.
   - Expected : la vitre verte, l'arc et l'eau en vert et menthe, la pastille ✓.
3. Lancer GUARDS, BUILD_APPSTORE et LINT.

- [ ] **Step 5: Commit**

```bash
git add src/HydroBar/HydroBariOS src/HydroBar/HydroBarCore src/HydroBar/HydroBarTests
git commit -m "iPhone : la fête de l'objectif, une fois par jour"
```

---

### Task 6: L'accueil

**Files:**
- Modify: `src/HydroBar/HydroBarUI/OnboardingView.swift`. Uniquement la mise en page iOS, sous `#if os(iOS)`. La branche Mac reste identique, à l'octet près.

**Interfaces:**
- Consumes : `WallpaperView`, `glassPane`, `Brand`, `BrandFonts`, `PressableStyle`, `WaterRingView` (Tasks 2 et 3). Ils ne sont visibles que de la cible iPhone, ce qui est correct puisque tout cet usage est sous `#if os(iOS)`.
- Produces : rien de nouveau. `OnboardingView(manager:onFinish:)` est inchangé.

- [ ] **Step 1: Mise en page iPhone**

La logique des étapes, les liaisons et les clés de chaîne ne changent pas. Seul l'habillage iOS change :

- **Fond :** `WallpaperView` en plein écran. Le contenu de l'étape est dans une vitre `.glassPane(.dark)`, avec une marge de 12 pt.
- **Titres d'étape :** en `BrandFonts.display(30, relativeTo: .largeTitle)`, et les sous-titres en `BrandFonts.text(17, relativeTo: .body)` et `labelOnDark2`.
- **Étape Objectif :**
  - le champ du nombre en `BrandFonts.display(56, weight: .bold, relativeTo: .largeTitle)`, aligné à gauche, avec des chiffres tabulaires ;
  - le choix d'unité en contrôle segmenté maison : un puits `Brand.fill` avec des coins de 14 pt et 5 pt de marge, des segments en `BrandFonts.text(16, weight: .bold, relativeTo: .callout)`, et le segment choisi en `Brand.action` avec un texte blanc et des coins de 10 pt, animé avec `Brand.uiCurve(0.25)`. Un segment est un `Button` avec `.accessibilityAddTraits(.isSelected)` quand il est choisi.
- **Étape Presets :** les champs de preset dans des touches `Brand.waterTint`.
- **Progression :**
  - les points d'étape sont remplacés par un petit `WaterRingView` de 36 pt, avec `progress = (étape + 1) / 3`, sans eau qui bouge et avec le texte `""` au centre ;
  - VoiceOver lit « Step %lld of %lld » : réutiliser la clé existante si elle existe, sinon la créer.
- **Boutons :**
  - « Next » / « Done » en `Brand.action`, 56 pt de haut, coins de 14 pt, avec `PressableStyle` ;
  - « Back » en verre `Brand.glassControl`.
- **Fin :** à « Done », le petit anneau grandit (`scaleEffect` de 1 à 4) en s'effaçant en 0,6 s avec `Brand.uiCurve(0.6)`, puis `onFinish()` est appelé. Avec Réduire les animations, `onFinish()` est appelé directement.

C'est un écart assumé par rapport au § 4.2 de la spec. L'accueil est une `fullScreenCover` : un `matchedGeometryEffect` ne peut pas relier ses vues à celles de l'écran Aujourd'hui.

- [ ] **Step 2: Vérifier**

1. Lancer BUILD_IOS, puis SIM sans SEED, puis SHOT `onboarding` → `build/shot-onboarding.png`.
   - Expected : le fond d'écran, la vitre, le titre en Bricolage, le nombre géant, le contrôle segmenté du site.
2. Lancer BUILD_APPSTORE.
3. Faire un contrôle Mac : `git diff --stat` sur `OnboardingView.swift`. Retirer les lignes sous `#if os(iOS)` de l'ancienne version et de la nouvelle doit donner le même texte. Une vérification rapide avec `diff` sur les deux versions passées par `sed` suffit.
4. Lancer TEST, GUARDS et LINT.

- [ ] **Step 3: Commit**

```bash
git add src/HydroBar/HydroBarUI/OnboardingView.swift
git commit -m "iPhone : accueil dans le monde du site"
```

---

### Task 7: Le journal du jour

**Files:**
- Modify: `src/HydroBar/HydroBariOS/TodayLogSheet.swift`
- Create: `src/HydroBar/HydroBariOS/NotificationPlate.swift`

**Interfaces:**
- Consumes : `WallpaperView`, `glassPane(.deep / .plate)`, `Brand`, `BrandFonts` ; `LogEventRow` ; `PastDrinkForm` (avec `.buttonStyle(.borderless)` déjà en place).
- Produces : `struct NotificationPlate: View { init(title: String, message: String, actionTitle: String, action: @escaping () -> Void) }`.

- [ ] **Step 1: Feuille**

- **Fond :** `.presentationBackground { WallpaperView() }`. Le contenu repose sur une vitre `.deep`, et `.preferredColorScheme(.dark)` s'applique.
- **Liste :** la `List` existante garde le balayage pour supprimer. Ajouter `.scrollContentBackground(.hidden)`, des lignes `.listRowBackground(Color.clear)` et des séparateurs blancs à 12 %. Les heures sont en chiffres tabulaires.
- **Titre :** en `BrandFonts.display(22, relativeTo: .title2)`.
- **« Add an Earlier Drink… » :** un bouton en verre. Son formulaire s'affiche dans une vitre `.dark`.

- [ ] **Step 2: Plaque Annuler**

Le bandeau Annuler de 5 s devient une `NotificationPlate`, dans le style du § 4.3 de la spec :
- **Plaque :** une vitre `.plate` de rayon 18, avec l'ombre `0 18 40` à 26 % de noir.
- **Contenu :**
  - une icône d'app de 38 pt (`Image("AppIcon")` n'est pas accessible : utiliser une goutte `drop.fill` blanche dans un carré arrondi `Brand.action` de 38 pt) ;
  - le titre en gras à 15 pt `relativeTo: .subheadline` ;
  - le message à 15 pt ;
  - à droite, un bouton « Undo » (clé existante du bandeau actuel) en pastille blanche à 12 %, avec des coins de 8 pt.
- **Animation :** elle entre en glissant depuis le bas avec `Brand.uiCurve(0.45)`.

Les textes reprennent ceux du bandeau actuel.

- [ ] **Step 3: Vérifier**

1. Lancer BUILD_IOS, puis SIM, SEED et SHOT `log` → `build/shot-log.png`.
   - Expected : le fond d'écran, la vitre profonde, les lignes fines.
2. Lancer LINT, TEST, GUARDS et BUILD_APPSTORE.

- [ ] **Step 4: Commit**

```bash
git add src/HydroBar/HydroBariOS
git commit -m "iPhone : journal du jour en verre, plaque Annuler"
```

---

### Task 8: Statistiques et Réglages

**Files:**
- Modify: `src/HydroBar/HydroBariOS/StatisticsSheet.swift`, `src/HydroBar/HydroBariOS/SettingsSheet.swift`
- Modify (sous `#if os(iOS)` seulement) : `src/HydroBar/HydroBarUI/StatisticsView.swift`, `StatsComponents.swift`, `YearAndMonthViews.swift`

**Interfaces:**
- Consumes : `WallpaperView`, `glassPane`, `Brand`, `BrandFonts`.
- Produces : rien.

- [ ] **Step 1: Statistiques**

- **Feuille :** `.presentationBackground { WallpaperView() }` et `.preferredColorScheme(.dark)`. Le titre est en Bricolage.
- **Blocs :** dans les vues partagées, sous `#if os(iOS)` :
  - chaque carte ou tuile (le fond actuel des cartes, voir `StatsComponents`) est remplacée par `.glassPane(.dark, cornerRadius: 22)` ;
  - les grands chiffres (`Theme.Font.kpiValue` et équivalents) passent en `BrandFonts.display(26, weight: .bold, relativeTo: .title)` avec des chiffres tabulaires ;
  - la carte du récap mensuel prend le dégradé `LinearGradient(colors: [Brand.recapDeep, Brand.recapBright], startPoint: .topLeading, endPoint: .bottomTrailing)`, des coins de 22 pt et l'ombre `0 24 50` à 14 % de noir.
- **Mac :** chaque modification est une branche `#if os(iOS) … #else <code d'avant> #endif`. Quand un même habillage revient plusieurs fois, créer un petit modificateur `statCardBackground()` défini sous `#if os(iOS)` et `#else` dans `StatsComponents.swift`, dont la branche Mac rend exactement le fond d'avant.

- [ ] **Step 2: Réglages**

`SettingsSheet` reste une `Form` iOS qui suit le thème du système (pas de `preferredColorScheme`), avec :
- `.tint(Brand.action)` ;
- un titre dans `ToolbarItem(placement: .principal)` en `BrandFonts.display(18, relativeTo: .headline)`, en gardant la clé existante.

- [ ] **Step 3: Vérifier**

1. Lancer BUILD_IOS, puis SIM, SEED et SHOT `stats` → `build/shot-stats.png`, puis SHOT `settings` → `build/shot-settings.png`.
   - Expected : les statistiques en vitres sur le fond d'écran, avec une carte de récap bleue ; les réglages en liste iOS avec des interrupteurs bleu action.
2. Lancer BUILD_APPSTORE, TEST, GUARDS et LINT.
3. Faire le contrôle Mac des fichiers partagés comme à la Task 6.

- [ ] **Step 4: Commit**

```bash
git add src/HydroBar/HydroBariOS src/HydroBar/HydroBarUI
git commit -m "iPhone : statistiques et réglages aux couleurs du site"
```

---

### Task 9: Widgets iPhone petit et moyen

**Files:**
- Modify: `src/HydroBar/HydroBarWidget/HydroBarWidget.swift` (sous `#if os(iOS)` seulement)

**Interfaces:**
- Consumes : `WaterRingView`, `WaterRingState`, `WallpaperView`, `glassPane`, `Brand`, `BrandFonts`, `RingFill` (Tasks 1 à 3, compilés dans le widget iPhone par la Task 2) ; `HydrationSnapshot` (`currentMl`, `targetMl`, `unit`, `progress`, `rawProgress`), `AddWaterIntent`, `AppUnit.format(ml:)`.
- Produces : rien.

- [ ] **Step 1: Habillage iOS**

Dans les vues petite et moyenne, sous `#if os(iOS)` :
- **Fond :** `.containerBackground(for: .widget) { WallpaperView() }`.
- **Contenu :** il repose sur une vitre `.glassPane(.dark, cornerRadius: 18)`. Les marges du widget sont respectées : pas de vitre plein bord, avec `contentMargins` par défaut.
- **Petit :** un `WaterRingView` statique, avec `WaterRingState(progress: snapshot.rawProgress, paceFraction: nil, tiltRadians: 0, wavePhase: 0, isGoalReached: snapshot.rawProgress >= 1, bubbles: false)`, `percentText` au pourcentage, et la quantité sur l'objectif en dessous, en `BrandFonts.text(12, weight: .medium, relativeTo: .caption)`.
- **Moyen :** l'anneau à gauche ; à droite, la quantité en `BrandFonts.display(28, weight: .bold, relativeTo: .title)` et les presets interactifs existants (`Button(intent: AddWaterIntent(...))`) en touches `Brand.waterTint`, avec des coins de 12 pt.
- **Polices :** `BrandFonts.register()` est appelé dans `init()` du `HydroBarWidgetBundle` ou du widget, sous `#if os(iOS)`.
- **Inchangés :** les widgets d'écran verrouillé (`AccessoryWidgetViews`), le widget Mac et la commande du Centre de contrôle.

- [ ] **Step 2: Vérifier**

1. Lancer BUILD_IOS. Expected : succès, et l'appex contient les polices.
2. Lancer BUILD_APPSTORE.
3. Faire le contrôle Mac de `HydroBarWidget.swift` comme à la Task 6.
4. Lancer TEST, GUARDS et LINT.

Pour un aperçu, si c'est possible en ligne de commande, ajouter un `#Preview` du widget sous `#if os(iOS)`. Sinon, noter que le rendu se vérifie à la recette.

- [ ] **Step 3: Commit**

```bash
git add src/HydroBar/HydroBarWidget/HydroBarWidget.swift
git commit -m "iPhone : widgets d'accueil aux couleurs du site"
```

---

### Task 10: Chaînes, documentation, captures finales

**Files:**
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings`
- Modify: `src/design/DESIGN.md` (nouvelle section « iPhone app »)
- Modify: `docs/README.md`, `docs/ROADMAP_FONCTIONNALITES.md`, `docs/TESTFLIGHT_IOS.md`

- [ ] **Step 1: Chaînes**

Lancer BUILD_IOS, puis le script de repérage des traductions manquantes :

```bash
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

- **Clés manquantes :** chaque nouvelle clé de ce sous-projet manquante du catalogue s'ajoute à la main (commentaire identique au code, `"extractionState" : "manual"`), avec ses 8 traductions dans le ton des entrées voisines.
- **Format :** écrire avec `json.dump(data, f, ensure_ascii=False, indent=2, separators=(",", " : "))`. Si tout le fichier est réécrit, ne garder que les ajouts.
- **Contrôle :** relancer le script. Expected : aucune sortie.

- [ ] **Step 2: Documentation**

- **`src/design/DESIGN.md` :** ajouter une section « iPhone app ». Elle explique comment l'app iPhone transpose le site (fond d'écran natif, vitre, anneau d'eau, gyroscope, micro-interactions, Réduire les animations) et où vivent les jetons (`HydroBarBrand/`). La frontmatter et les sections existantes ne changent pas.
- **`docs/TESTFLIGHT_IOS.md` :** ajouter à l'étape 7 les vérifications sur appareil :
  - l'eau penche dans le bon sens quand on incline le téléphone ;
  - elle se calme au repos et ne bouge plus avec Réduire les animations ;
  - les tics haptiques de « Maintenir » ;
  - la goutte d'un preset ;
  - la fête de l'objectif une seule fois par jour ;
  - le rendu des widgets ;
  - Dynamic Type au maximum sur Aujourd'hui.
- **`docs/README.md` et `docs/ROADMAP_FONCTIONNALITES.md` :** mettre à jour l'état (sous-projet 1 livré en local) et la liste des sous-projets à venir.

- [ ] **Step 3: Vérification finale**

1. Lancer GUARDS, TEST, COUNT (239), BUILD_APPSTORE, BUILD_IOS et LINT.
2. Lancer SIM et SEED, puis SHOT pour chacun de `today`, `log`, `stats`, `settings` et `onboarding` (l'accueil sans SEED). Lire chaque capture.

- [ ] **Step 4: Commit**

```bash
git add src/HydroBar/HydroBarShared/Localizable.xcstrings src/design/DESIGN.md docs
git commit -m "iPhone : traductions et documentation du monde du site"
```
