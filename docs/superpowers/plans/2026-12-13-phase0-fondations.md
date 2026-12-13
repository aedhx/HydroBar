# Phase 0 — Fondations partagées Mac / iPhone : plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** sortir la logique métier de l'app Mac dans un dossier `HydroBarCore` réutilisable par la future app iPhone, extraire de `HydrationManager` un `HydrationStore` testable (horloge et calendrier injectés) et un `ReminderSchedule` pur, rendre `Theme` multiplateforme — sans aucun changement de comportement pour l'utilisateur Mac.

**Architecture:** deux dossiers synchronisés Xcode (`PBXFileSystemSynchronizedRootGroup`) à côté de `HydroBar/` : `HydroBarCore/` (Foundation, Combine, UserNotifications, os — jamais AppKit/UIKit/SwiftUI) et `HydroBarUI/` (SwiftUI). En phase 0 ils n'appartiennent qu'à la cible Mac ; la phase 1 les ajoutera aux cibles iOS. `HydrationManager` garde toute son API publique (les vues ne changent pas) et délègue au `HydrationStore`.

**Tech Stack:** Swift 5, SwiftUI, Swift Testing (`import Testing`, `@Test`, `#expect`), Xcode 27 (projet `objectVersion = 77`), SwiftLint, GitHub Actions.

## Écart assumé par rapport à la spec (§ 2)

La spec prévoyait un **package Swift local** `HydroBarKit`. Le plan utilise à la place des **dossiers synchronisés partagés entre cibles**, pour trois raisons constatées dans le code :

1. Un package impose `public` sur chaque type, propriété et méthode utilisés par l'app (des centaines de déclarations) ;
2. `DeepLink`, `ReminderContent`, `ReminderSnooze` et les intents utilisent `String(localized:)` : dans un package, l'extraction vers `Localizable.xcstrings` (9 langues) ne se fait plus d'elle-même ;
3. les tests restent `@testable import HydroBar`, sans rien réécrire.

La garantie recherchée (Core sans AppKit) est assurée par un script vérifié en CI (Task 2), puis par la compilation iOS dès la phase 1. Les vues partagées (`ProgressRingView`, `TodayLogView`…) dépendent aujourd'hui de `HydrationManager` : elles migreront vers `HydroBarUI` en phase 1, quand la cible iOS dira de quoi elle a besoin. Seul `Theme` y va maintenant. La spec est mise à jour en Task 7.

## Global Constraints

- Mac : `MACOSX_DEPLOYMENT_TARGET = 15.1`, bundle `com.adxcool.HydroBar` — inchangés.
- **Aucun changement visible** pour l'utilisateur Mac : même comportement que 2.0.2.
- `HydroBarCore/*.swift` n'importe que `Foundation`, `Combine`, `UserNotifications`, `os`.
- Les 163 tests existants restent verts à chaque commit ; aucun test existant n'est modifié pour passer (seuls des tests nouveaux sont ajoutés).
- Commentaires et documentation en français, comme le reste du code.
- `Localizable.xcstrings` ne doit perdre aucune chaîne.
- Fin de chaque message de commit : ligne vide puis `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Commandes de référence

Exécutées depuis la racine du dépôt (`/Users/antoinedx/orca/workspaces/HydroBar/damselfish`). La signature est désactivée en local : le compte Xcode n'y est plus connecté, et les tests passent sans (vérifié : 163 tests verts).

```bash
# TEST — tous les tests unitaires (≈ 2 min)
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Debug -destination 'platform=macOS' \
  -derivedDataPath build/dd -skip-testing:HydroBarUITests \
  CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|TEST (SUCCEEDED|FAILED)"

# TEST_ONE — une suite (remplacer <Suite> par le nom du fichier de test sans .swift)
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Debug -destination 'platform=macOS' \
  -derivedDataPath build/dd -only-testing:HydroBarTests/<Suite> \
  CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|✔|TEST (SUCCEEDED|FAILED)"

# COUNT — nombre de tests passés dans le dernier résultat
xcrun xcresulttool get test-results summary \
  --path "$(ls -td build/dd/Logs/Test/*.xcresult | head -1)" | grep -E '"(passed|failed)Tests"'

# BUILD_APPSTORE — variante App Store (comme la CI)
xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Release -destination 'platform=macOS' -derivedDataPath build/dd-appstore \
  CODE_SIGNING_ALLOWED=NO SWIFT_ACTIVE_COMPILATION_CONDITIONS=APP_STORE \
  ENABLE_OUTGOING_NETWORK_CONNECTIONS=NO 2>&1 | grep -E "error:|BUILD (SUCCEEDED|FAILED)"

# LINT
swiftlint lint --config src/HydroBar/.swiftlint.yml --quiet | grep ": error:" ; echo "lint exit: done"
```

`build/` est déjà ignoré par SwiftLint ; vérifier qu'il l'est par git (`git check-ignore build/dd` doit l'afficher), sinon ajouter `build/` au `.gitignore` dans le commit de la Task 1.

## Structure des fichiers

| Fichier | Rôle | Task |
|---|---|---|
| `src/HydroBar/HydroBarCore/` (13 fichiers déplacés) | logique pure existante | 1 |
| `src/HydroBar/HydroBarCore/HistoryEntry.swift` (nouveau) | `HistoryEntry` + `DateFormat`, sortis de `HydrationManager.swift` | 1 |
| `src/HydroBar/HydroBar.xcodeproj/project.pbxproj` | déclare `HydroBarCore` puis `HydroBarUI` | 1, 6 |
| `src/HydroBar/.swiftlint.yml` | inclut les nouveaux dossiers | 1, 6 |
| `src/scripts/check-core-imports.sh` (nouveau) | refuse tout import interdit dans Core | 2 |
| `.github/workflows/ci.yml` | appelle ce script | 2 |
| `src/HydroBar/HydroBarCore/HydrationStore.swift` (nouveau) | journal + annulation + bascule de jour | 3 |
| `src/HydroBar/HydroBarTests/HydrationStoreTests.swift` (nouveau) | tests du store | 3 |
| `src/HydroBar/HydroBar/HydrationManager.swift` | délègue au store | 4 |
| `src/HydroBar/HydroBarCore/ReminderSchedule.swift` (nouveau) | rappels à programmer, calcul pur | 5 |
| `src/HydroBar/HydroBarTests/ReminderScheduleTests.swift` (nouveau) | tests | 5 |
| `src/HydroBar/HydroBar/HydrationManager+Notifications.swift` | utilise `ReminderSchedule` | 5 |
| `src/HydroBar/HydroBarUI/Theme.swift` (déplacé) | jetons multiplateformes | 6 |
| `docs/…` | fin de « iOS hors périmètre », P3-1, spec § 2 | 7 |

---

### Task 1: Dossier `HydroBarCore` et déplacement de la logique pure

**Files:**
- Create: `src/HydroBar/HydroBarCore/HistoryEntry.swift`
- Move (git mv) de `src/HydroBar/HydroBar/` vers `src/HydroBar/HydroBarCore/` : `Bottle.swift`, `DataPortability.swift`, `DayPlan.swift`, `DeepLink.swift`, `GoalPlanning.swift`, `GoalSuggestion.swift`, `HydrationPace.swift`, `HydrationStats.swift`, `IntakeLog.swift`, `IntakeLogStore.swift`, `ReminderContent.swift`, `ReminderPlanner.swift`, `ReminderSnooze.swift`
- Modify: `src/HydroBar/HydroBar/HydrationManager.swift:9-32` (retire `DateFormat` et `HistoryEntry`)
- Modify: `src/HydroBar/HydroBar.xcodeproj/project.pbxproj`
- Modify: `src/HydroBar/.swiftlint.yml`

**Interfaces:**
- Consumes: rien.
- Produces: le dossier `src/HydroBar/HydroBarCore/`, compilé dans la cible `HydroBar`. Les types gardent leurs noms (`IntakeLog`, `HistoryEntry`, `DateFormat`, `ReminderPlanner`, `ReminderContent`…).

C'est un déplacement : le filet est la suite existante, pas un nouveau test.

- [ ] **Step 1: Vérifier la base**

Run: TEST puis COUNT
Expected: `TEST SUCCEEDED`, `"passedTests" : 163`, `"failedTests" : 0`.

- [ ] **Step 2: Créer `HistoryEntry.swift` avec le code sorti de `HydrationManager.swift`**

Créer `src/HydroBar/HydroBarCore/HistoryEntry.swift` :

```swift
//
//  HistoryEntry.swift
//  HydroBar
//
//  Une journée résumée (total et objectif), dérivée du journal pour les
//  statistiques. Sortie de HydrationManager.swift pour être partagée avec
//  l'app iPhone.
//

import Foundation

// MARK: - Formatage de dates

enum DateFormat {
    static let iso8601 = ISO8601DateFormatter()
}

// MARK: - HistoryEntry

struct HistoryEntry: Codable, Identifiable, Equatable {
    let id: String
    let date: Date
    let amountMl: Double
    let targetMl: Double

    init(date: Date, amountMl: Double, targetMl: Double) {
        self.id = DateFormat.iso8601.string(from: date)
        self.date = date
        self.amountMl = amountMl
        self.targetMl = targetMl
    }
}
```

Avant d'écrire, ouvrir `HydrationManager.swift:9-32` et recopier **exactement** les commentaires de doc existants de `DateFormat` (lignes 9-17) s'il y en a, pour n'en perdre aucun. Puis supprimer de `HydrationManager.swift` le bloc qui va de `// MARK: - Formatage de dates` jusqu'à l'accolade fermante de `struct HistoryEntry` (juste avant `// MARK: - MenuBarIconStyle Enum`).

- [ ] **Step 3: Déplacer les 13 fichiers**

```bash
cd src/HydroBar
mkdir -p HydroBarCore
for f in Bottle DataPortability DayPlan DeepLink GoalPlanning GoalSuggestion HydrationPace \
         HydrationStats IntakeLog IntakeLogStore ReminderContent ReminderPlanner ReminderSnooze; do
  git mv "HydroBar/$f.swift" "HydroBarCore/$f.swift"
done
cd ../..
```

- [ ] **Step 4: Déclarer le dossier dans le projet**

Dans `src/HydroBar/HydroBar.xcodeproj/project.pbxproj`, trois ajouts :

a) dans la section `/* Begin PBXFileSystemSynchronizedRootGroup section */`, juste après la ligne de début :

```
		7E1C00000000000000000001 /* HydroBarCore */ = {
			isa = PBXFileSystemSynchronizedRootGroup;
			path = HydroBarCore;
			sourceTree = "<group>";
		};
```

b) dans le groupe principal `7E79EE342F1683FE00D2D070 = {` → `children = (`, après la ligne `7E79EE3F2F1683FE00D2D070 /* HydroBar */,` :

```
				7E1C00000000000000000001 /* HydroBarCore */,
```

c) dans la cible `HydroBar` (bloc qui contient `name = HydroBar;` et `fileSystemSynchronizedGroups = (` avec `7E79EE3F2F1683FE00D2D070 /* HydroBar */,`), ajouter après cette ligne :

```
				7E1C00000000000000000001 /* HydroBarCore */,
```

Vérifier : `plutil -lint src/HydroBar/HydroBar.xcodeproj/project.pbxproj` → `OK`.

- [ ] **Step 5: Inclure le dossier dans SwiftLint**

Dans `src/HydroBar/.swiftlint.yml`, section `included:`, ajouter `- HydroBarCore` après `- HydroBar`.

- [ ] **Step 6: Compiler et tester**

Run: TEST puis COUNT
Expected: `TEST SUCCEEDED`, 163 passés, 0 échec.
Si la compilation échoue sur un type introuvable, c'est qu'un fichier déplacé dépend d'un type resté dans `HydroBar/` : le signaler plutôt que déplacer d'autres fichiers (le plan les a vérifiés : seuls `HistoryEntry`/`DateFormat` étaient concernés).

- [ ] **Step 7: Vérifier que les traductions n'ont pas bougé**

Run: `git status --short src/HydroBar/HydroBar/Localizable.xcstrings`
Expected: aucune sortie. Si Xcode a modifié le catalogue, `git diff` ne doit montrer **aucune** chaîne supprimée ni passée en `"extractionState" : "stale"` ; sinon arrêter et le signaler.

- [ ] **Step 8: Lint**

Run: LINT
Expected: aucune ligne `: error:`.

- [ ] **Step 9: Commit**

```bash
git add -A src/HydroBar .gitignore
git commit -m "Core : sortir la logique pure dans HydroBarCore

Treize fichiers sans AppKit, plus HistoryEntry et DateFormat sortis de
HydrationManager.swift, vont dans un dossier synchronisé que l'app iPhone
partagera. Aucun changement de comportement : 163 tests verts.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Garde-fou « Core sans AppKit » en CI

**Files:**
- Create: `src/scripts/check-core-imports.sh`
- Modify: `.github/workflows/ci.yml` (job `app`, nouvelle étape avant `SwiftLint`)

**Interfaces:**
- Consumes: `src/HydroBar/HydroBarCore/` (Task 1).
- Produces: `src/scripts/check-core-imports.sh [dossier]` — code de sortie 0 si chaque `import` est dans la liste autorisée, 1 sinon, avec `fichier:ligne: import X` sur la sortie d'erreur.

- [ ] **Step 1: Écrire le script**

`src/scripts/check-core-imports.sh` :

```bash
#!/usr/bin/env bash
# HydroBarCore est partagé entre l'app Mac et l'app iPhone : il ne doit
# dépendre d'aucun framework d'interface. Cette liste est la seule autorisée.
# Usage : check-core-imports.sh [dossier]   (défaut : src/HydroBar/HydroBarCore)
set -euo pipefail

dir="${1:-src/HydroBar/HydroBarCore}"
allowed='^(Foundation|Combine|UserNotifications|os)$'
status=0

while IFS= read -r match; do
  file="${match%%:*}"
  rest="${match#*:}"
  line="${rest%%:*}"
  module="$(sed -E 's/^[[:space:]]*(@[A-Za-z_]+[[:space:]]+)*import[[:space:]]+(class |struct |enum |func |protocol )?([A-Za-z_][A-Za-z0-9_]*).*/\3/' <<<"${rest#*:}")"
  if ! [[ "$module" =~ $allowed ]]; then
    echo "$file:$line: import $module interdit dans HydroBarCore" >&2
    status=1
  fi
done < <(grep -rnE '^[[:space:]]*(@[A-Za-z_]+[[:space:]]+)*import[[:space:]]' "$dir" --include='*.swift' || true)

exit $status
```

Puis `chmod +x src/scripts/check-core-imports.sh`.

- [ ] **Step 2: Vérifier qu'il refuse un import interdit**

```bash
tmp="$(mktemp -d)"
printf 'import Foundation\nimport AppKit\n' > "$tmp/Bad.swift"
src/scripts/check-core-imports.sh "$tmp"; echo "exit=$?"
printf '@preconcurrency import SwiftUI\n' > "$tmp/Bad.swift"
src/scripts/check-core-imports.sh "$tmp"; echo "exit=$?"
rm -r "$tmp"
```

Expected : `Bad.swift:2: import AppKit interdit…` puis `exit=1` ; `Bad.swift:1: import SwiftUI interdit…` puis `exit=1`.

- [ ] **Step 3: Vérifier qu'il accepte le vrai dossier**

Run: `src/scripts/check-core-imports.sh; echo "exit=$?"`
Expected: `exit=0`, aucune autre sortie.

- [ ] **Step 4: L'appeler en CI**

Dans `.github/workflows/ci.yml`, job `app`, insérer avant l'étape `- name: SwiftLint` :

```yaml
      # HydroBarCore est partagé avec l'app iPhone : aucun framework
      # d'interface n'y entre (cf. docs/superpowers/plans/2026-12-13-phase0-fondations.md).
      - name: Core has no UI imports
        run: src/scripts/check-core-imports.sh
```

- [ ] **Step 5: Commit**

```bash
git add src/scripts/check-core-imports.sh .github/workflows/ci.yml
git commit -m "CI : refuser tout import d'interface dans HydroBarCore

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: `HydrationStore` — journal, annulation et bascule de jour testables

**Files:**
- Create: `src/HydroBar/HydroBarCore/HydrationStore.swift`
- Test: `src/HydroBar/HydroBarTests/HydrationStoreTests.swift`

**Interfaces:**
- Consumes: `IntakeLog`, `IntakeEvent`, `IntakeLogStore` (Task 1).
- Produces (utilisé par la Task 4, puis par la synchro en phase 2) :

```swift
final class HydrationStore {
    enum Change: Equatable {
        case added(IntakeEvent)
        case removed([IntakeEvent])
        case restored([IntakeEvent])
        case merged(count: Int)
        case goalChanged(dayKey: String, goalMl: Double)
    }
    static let maxUndoDepth: Int                      // 50
    private(set) var log: IntakeLog
    let calendar: Calendar
    let changes: PassthroughSubject<Change, Never>
    var onSaveError: ((Error) -> Void)?
    init(log: IntakeLog = IntakeLog(), persistence: IntakeLogStore? = nil,
         calendar: Calendar = .current, now: @escaping () -> Date = Date.init)
    var canUndo: Bool { get }
    var todayTotal: Double { get }
    var todayEvents: [IntakeEvent] { get }             // plus récente d'abord
    @discardableResult func rollOverIfNewDay() -> Bool
    @discardableResult func add(amountMl: Double, bottle: Int? = nil, goalMl: Double) -> IntakeEvent?
    @discardableResult func addPast(amountMl: Double, at date: Date, goalMl: Double) -> IntakeEvent?
    @discardableResult func remove(id: UUID) -> IntakeEvent?
    @discardableResult func resetToday() -> [IntakeEvent]
    @discardableResult func undo() -> Bool
    @discardableResult func importBackup(_ backup: IntakeLog) -> Int
    func setTodayGoal(_ goalMl: Double)
    func replaceLog(_ newLog: IntakeLog, persist: Bool)
    func save()
}
```

- [ ] **Step 1: Écrire les tests (qui échouent)**

`src/HydroBar/HydroBarTests/HydrationStoreTests.swift` :

```swift
//
//  HydrationStoreTests.swift
//  HydroBarTests
//
//  Journal, annulation et bascule de jour, avec une horloge et un calendrier
//  injectés (AUDIT § P3-1) : ce qui vivait dans HydrationManager devient
//  testable sans UserDefaults ni minuteur.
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

private func at(day: Int = 15, _ hour: Int, _ minute: Int = 0) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour, minute: minute))!
}

/// Horloge réglable à la main.
private final class Clock {
    var now: Date
    init(_ now: Date) { self.now = now }
}

private func makeStore(at date: Date, log: IntakeLog = IntakeLog(),
                       persistence: IntakeLogStore? = nil) -> (HydrationStore, Clock) {
    let clock = Clock(date)
    let store = HydrationStore(log: log, persistence: persistence, calendar: utc, now: { clock.now })
    return (store, clock)
}

private func temporaryStore() -> IntakeLogStore {
    IntakeLogStore(directory: FileManager.default.temporaryDirectory
        .appendingPathComponent("HydrationStoreTests-\(UUID().uuidString)", isDirectory: true))
}

// MARK: - Ajout

@Test func addRecordsTheDrinkAtNowWithTheDayGoal() throws {
    let (store, _) = makeStore(at: at(10))
    let event = try #require(store.add(amountMl: 250, goalMl: 2000))
    #expect(event.date == at(10))
    #expect(store.todayTotal == 250)
    #expect(store.log.goal(on: at(10), calendar: utc) == 2000)
    #expect(store.canUndo)
}

@Test func addIgnoresInvalidAmounts() {
    let (store, _) = makeStore(at: at(10))
    #expect(store.add(amountMl: 0, goalMl: 2000) == nil)
    #expect(store.add(amountMl: -5, goalMl: 2000) == nil)
    #expect(store.add(amountMl: .nan, goalMl: 2000) == nil)
    #expect(store.add(amountMl: .infinity, goalMl: 2000) == nil)
    #expect(store.log.events.isEmpty)
    #expect(!store.canUndo)
}

@Test func aDrinkAfterMidnightCountsOnTheNewDay() {
    // Régression R3-5, au niveau du store : l'horloge passe minuit sans minuteur.
    let (store, clock) = makeStore(at: at(day: 14, 23, 50))
    store.add(amountMl: 300, goalMl: 2000)
    clock.now = at(day: 15, 0, 5)
    store.add(amountMl: 200, goalMl: 2000)
    #expect(store.todayTotal == 200)
    #expect(store.log.total(on: at(day: 14, 12), calendar: utc) == 300)
}

// MARK: - Prise oubliée

@Test func addPastRejectsTheFuture() {
    let (store, _) = makeStore(at: at(10))
    #expect(store.addPast(amountMl: 250, at: at(11), goalMl: 2000) == nil)
    #expect(store.log.events.isEmpty)
}

@Test func addPastKeepsAnExistingDayGoal() {
    var log = IntakeLog()
    log.setGoal(1500, on: at(day: 14, 12), calendar: utc)
    let (store, _) = makeStore(at: at(10), log: log)
    store.addPast(amountMl: 250, at: at(day: 14, 9), goalMl: 2000)
    #expect(store.log.goal(on: at(day: 14, 12), calendar: utc) == 1500)
}

@Test func addPastGivesAGoallessDayTheCurrentGoal() {
    let (store, _) = makeStore(at: at(10))
    store.addPast(amountMl: 250, at: at(day: 13, 9), goalMl: 2000)
    #expect(store.log.goal(on: at(day: 13, 12), calendar: utc) == 2000)
    #expect(store.canUndo)
}

// MARK: - Suppression, reset, annulation

@Test func undoRemovesTheLastAddedDrink() {
    let (store, _) = makeStore(at: at(10))
    store.add(amountMl: 250, goalMl: 2000)
    store.add(amountMl: 500, goalMl: 2000)
    #expect(store.undo())
    #expect(store.todayTotal == 250)
}

@Test func undoRestoresARemovedDrink() throws {
    let (store, _) = makeStore(at: at(10))
    let event = try #require(store.add(amountMl: 250, goalMl: 2000))
    #expect(store.remove(id: event.id) == event)
    #expect(store.todayTotal == 0)
    #expect(store.undo())
    #expect(store.todayTotal == 250)
}

@Test func removingAnUnknownDrinkChangesNothing() {
    let (store, _) = makeStore(at: at(10))
    #expect(store.remove(id: UUID()) == nil)
    #expect(!store.canUndo)
}

@Test func resetTodayKeepsYesterdayAndIsUndoable() {
    let log = IntakeLog(events: [IntakeEvent(date: at(day: 14, 9), amountMl: 400),
                                 IntakeEvent(date: at(9), amountMl: 250),
                                 IntakeEvent(date: at(9, 30), amountMl: 250)])
    let (store, _) = makeStore(at: at(10), log: log)
    #expect(store.resetToday().count == 2)
    #expect(store.todayTotal == 0)
    #expect(store.log.total(on: at(day: 14, 12), calendar: utc) == 400)
    #expect(store.undo())
    #expect(store.todayTotal == 500)
}

@Test func resetOfAnEmptyDayIsNotUndoable() {
    let (store, _) = makeStore(at: at(10))
    #expect(store.resetToday().isEmpty)
    #expect(!store.canUndo)
}

@Test func undoDoesNotCrossMidnight() {
    // On ne retire pas d'une journée neuve un verre bu la veille.
    let (store, clock) = makeStore(at: at(day: 14, 23, 50))
    store.add(amountMl: 300, goalMl: 2000)
    clock.now = at(day: 15, 0, 5)
    #expect(!store.undo())
    #expect(store.log.total(on: at(day: 14, 12), calendar: utc) == 300)
}

@Test func rollOverReportsOnlyARealDayChange() {
    let (store, clock) = makeStore(at: at(day: 14, 23))
    #expect(!store.rollOverIfNewDay())
    clock.now = at(day: 15, 0, 1)
    #expect(store.rollOverIfNewDay())
    #expect(!store.rollOverIfNewDay())
}

@Test func undoHistoryIsBounded() {
    let (store, _) = makeStore(at: at(10))
    for _ in 0..<(HydrationStore.maxUndoDepth + 5) { store.add(amountMl: 10, goalMl: 2000) }
    var undone = 0
    while store.undo() { undone += 1 }
    #expect(undone == HydrationStore.maxUndoDepth)
}

// MARK: - Import

@Test func importingTheSameBackupTwiceAddsOnce() {
    let backup = IntakeLog(events: [IntakeEvent(date: at(day: 10, 9), amountMl: 300)])
    let (store, _) = makeStore(at: at(10))
    #expect(store.importBackup(backup) == 1)
    #expect(store.importBackup(backup) == 0)
    #expect(store.log.events.count == 1)
}

// MARK: - Objectif du jour

@Test func setTodayGoalRecordsTheGoalForToday() {
    let (store, _) = makeStore(at: at(10))
    store.setTodayGoal(2500)
    #expect(store.log.goal(on: at(10), calendar: utc) == 2500)
}

// MARK: - Événements

@Test func changesAreEmittedInOrder() throws {
    let (store, _) = makeStore(at: at(10))
    var received: [HydrationStore.Change] = []
    let subscription = store.changes.sink { received.append($0) }
    let event = try #require(store.add(amountMl: 250, goalMl: 2000))
    store.remove(id: event.id)
    store.undo()
    store.setTodayGoal(2500)
    subscription.cancel()
    #expect(received == [.added(event), .removed([event]), .restored([event]),
                         .goalChanged(dayKey: "2026-09-15", goalMl: 2500)])
}

// MARK: - Persistance

@Test func everyChangeIsWrittenToDisk() throws {
    let persistence = temporaryStore()
    let (store, _) = makeStore(at: at(10), persistence: persistence)
    store.add(amountMl: 250, goalMl: 2000)
    guard case .loaded(let reloaded) = persistence.load() else {
        Issue.record("Le journal n'a pas été écrit")
        return
    }
    #expect(reloaded == store.log)
}

@Test func aWriteFailureIsReportedAndTheLogStaysInMemory() throws {
    // Le dossier du journal est un fichier : la création du dossier échoue.
    let blocker = FileManager.default.temporaryDirectory
        .appendingPathComponent("HydrationStoreTests-blocker-\(UUID().uuidString)")
    try Data("x".utf8).write(to: blocker)
    let (store, _) = makeStore(at: at(10), persistence: IntakeLogStore(directory: blocker))
    var failures = 0
    store.onSaveError = { _ in failures += 1 }
    store.add(amountMl: 250, goalMl: 2000)
    #expect(failures == 1)
    #expect(store.todayTotal == 250)
}

@Test func replaceLogClearsUndoAndEmitsNothing() {
    let (store, _) = makeStore(at: at(10))
    store.add(amountMl: 250, goalMl: 2000)
    var received: [HydrationStore.Change] = []
    let subscription = store.changes.sink { received.append($0) }
    store.replaceLog(IntakeLog(), persist: false)
    subscription.cancel()
    #expect(store.log.events.isEmpty)
    #expect(!store.canUndo)
    #expect(received.isEmpty)
}
```

- [ ] **Step 2: Vérifier qu'ils échouent**

Run: TEST_ONE avec `<Suite>` = `HydrationStoreTests`
Expected: échec de compilation, `cannot find 'HydrationStore' in scope`.

- [ ] **Step 3: Écrire `HydrationStore`**

`src/HydroBar/HydroBarCore/HydrationStore.swift` :

```swift
//
//  HydrationStore.swift
//  HydroBar
//
//  Journal des prises, pile d'annulation et bascule de jour, sortis de
//  HydrationManager (AUDIT § P3-1). Ni interface, ni notifications, ni
//  UserDefaults : l'horloge et le calendrier sont injectés, ce qui rend tout
//  ceci testable et partageable avec l'app iPhone. `changes` sera branché
//  sur la synchronisation iCloud (phase 2).
//

import Foundation
import Combine

final class HydrationStore {

    /// Chaque modification réussie du journal, dans l'ordre où elle a lieu.
    enum Change: Equatable {
        case added(IntakeEvent)
        case removed([IntakeEvent])
        case restored([IntakeEvent])
        case merged(count: Int)
        case goalChanged(dayKey: String, goalMl: Double)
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
         calendar: Calendar = .current, now: @escaping () -> Date = Date.init) {
        self.log = log
        self.persistence = persistence
        self.calendar = calendar
        self.now = now
        self.currentDay = calendar.startOfDay(for: now())
    }

    // MARK: - Lecture

    var canUndo: Bool { !undoStack.isEmpty }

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

    /// Ajoute une prise maintenant et note l'objectif du jour.
    @discardableResult
    func add(amountMl: Double, bottle: Int? = nil, goalMl: Double) -> IntakeEvent? {
        rollOverIfNewDay()
        guard amountMl > 0, amountMl.isFinite else { return nil }
        let date = now()
        let event = IntakeEvent(date: date, amountMl: amountMl, bottle: bottle)
        log.add(event)
        log.setGoal(goalMl, on: date, calendar: calendar)
        pushUndo(.added(event.id))
        save()
        changes.send(.added(event))
        return event
    }

    /// Ajoute une prise oubliée, à une date passée. Une journée sans objectif
    /// noté prend `goalMl`.
    @discardableResult
    func addPast(amountMl: Double, at date: Date, goalMl: Double) -> IntakeEvent? {
        rollOverIfNewDay()
        guard amountMl > 0, amountMl.isFinite, date <= now() else { return nil }
        let event = IntakeEvent(date: date, amountMl: amountMl)
        log.add(event)
        if log.goal(on: date, calendar: calendar) == nil {
            log.setGoal(goalMl, on: date, calendar: calendar)
        }
        pushUndo(.added(event.id))
        save()
        changes.send(.added(event))
        return event
    }

    @discardableResult
    func remove(id: UUID) -> IntakeEvent? {
        rollOverIfNewDay()
        guard let removed = log.remove(id: id) else { return nil }
        pushUndo(.removed([removed]))
        save()
        changes.send(.removed([removed]))
        return removed
    }

    /// Retire les prises du jour. Annulable : l'annulation les remet toutes.
    @discardableResult
    func resetToday() -> [IntakeEvent] {
        rollOverIfNewDay()
        let removed = log.removeEvents(on: now(), calendar: calendar)
        guard !removed.isEmpty else { return [] }
        pushUndo(.removed(removed))
        save()
        changes.send(.removed(removed))
        return removed
    }

    /// Annule la dernière action du jour.
    /// - Returns: `false` si la pile est vide.
    @discardableResult
    func undo() -> Bool {
        rollOverIfNewDay()
        guard let action = undoStack.popLast() else { return false }
        switch action {
        case .added(let id):
            if let removed = log.remove(id: id) {
                changes.send(.removed([removed]))
            }
        case .removed(let events):
            log.restore(events)
            changes.send(.restored(events))
        }
        save()
        return true
    }

    /// Fusionne une sauvegarde : seules les prises absentes sont ajoutées.
    /// - Returns: le nombre de prises ajoutées.
    @discardableResult
    func importBackup(_ backup: IntakeLog) -> Int {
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
        let date = now()
        log.setGoal(goalMl, on: date, calendar: calendar)
        save()
        changes.send(.goalChanged(dayKey: IntakeLog.dayKey(for: date, calendar: calendar), goalMl: goalMl))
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
        guard let persistence else { return }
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

Note de comportement : l'ancien `resetDay()` écrivait le journal même quand la journée était vide. `resetToday()` ne réécrit rien dans ce cas : le fichier serait identique. C'est le seul écart, sans effet visible.

- [ ] **Step 4: Vérifier que les tests passent**

Run: TEST_ONE avec `<Suite>` = `HydrationStoreTests`
Expected: `TEST SUCCEEDED`, 20 tests ✔.

- [ ] **Step 5: Toute la suite + script Core**

Run: TEST puis COUNT, puis `src/scripts/check-core-imports.sh; echo "exit=$?"`
Expected: 183 passés (163 + 20), 0 échec ; `exit=0`.

- [ ] **Step 6: Commit**

```bash
git add src/HydroBar/HydroBarCore/HydrationStore.swift src/HydroBar/HydroBarTests/HydrationStoreTests.swift
git commit -m "Core : HydrationStore, journal et annulation avec horloge injectée

Ajout, prise oubliée, suppression, reset, annulation, import et bascule de
jour, testés sans UserDefaults ni minuteur (AUDIT § P3-1). Le flux
\`changes\` servira à la synchronisation iCloud.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: `HydrationManager` délègue au `HydrationStore`

**Files:**
- Modify: `src/HydroBar/HydroBar/HydrationManager.swift` (sections « Journal des prises », « Undo Stack », « Initialization », « Chargement du journal », « Changement de jour », « Public Methods », « Persistance du journal », « Objectif par jour de la semaine » → `goalDidChange`, « Debug Functions » → `generateFakeHistoryData`)

**Interfaces:**
- Consumes: `HydrationStore` (Task 3), exactement l'API listée en Task 3.
- Produces: l'API publique de `HydrationManager` est **inchangée** (`log`, `currentMl`, `todayEvents`, `addWater(amount:bottle:)`, `addPastDrink(amount:at:)`, `removeEvent(id:)`, `importBackup(_:)`, `undo()`, `canUndo`, `resetDay()`, `goalDidChange()`, `intakeAdded`…). Nouvelle propriété interne `let journal: HydrationStore` (lecture seule pour les autres fichiers de l'app).

Refactor sans changement de comportement : le filet, ce sont les 183 tests et le test manuel du Step 8.

- [ ] **Step 1: Remplacer la pile d'annulation et le `store` par le journal**

Dans `HydrationManager.swift` :

a) Remplacer `private let store: IntakeLogStore` (section « Journal des prises ») par :

```swift
    /// Journal, annulation et bascule de jour : la logique testable vit dans
    /// HydroBarCore. Le manager publie son état et déclenche les effets
    /// (rappels, widget, célébration).
    let journal: HydrationStore
```

b) Supprimer entièrement la section `// MARK: - Undo Stack` (l'enum `UndoAction`, `undoStack`, `maxUndoStackSize`, `pushUndo`).

c) Ajouter, juste après `refreshDerivedState()` :

```swift
    /// Recopie le journal du store dans la propriété publiée, ce qui
    /// rafraîchit le total et l'historique (didSet de `log`).
    private func publishJournal() {
        log = journal.log
    }
```

- [ ] **Step 2: Initialisation et chargement**

a) Remplacer la signature et la première ligne de l'init :

```swift
    private init(store: IntakeLogStore = .applicationSupport()) {
        self.journal = HydrationStore(persistence: store)
```

et, juste après la ligne `Self.migrateFocusOwnedDoNotDisturb()`, ajouter :

```swift
        journal.onSaveError = { [weak self] error in
            Self.logger.error("Échec d'écriture du journal: \(error.localizedDescription, privacy: .public)")
            self?.report(issue: String(format: String(localized: "Could not save %@.",
                                                      comment: "Data issue: write failure, %@ is a file name"),
                                       IntakeLogStore.fileName))
        }
```

b) Dans l'init, remplacer le bloc :

```swift
        if lastResetDateString.isEmpty || DateFormat.iso8601.date(from: lastResetDateString) == nil {
            updateLastResetDate()
        } else {
            rollOverIfNewDay()
        }
```

par :

```swift
        // La bascule de jour vit désormais dans le store, qui démarre sur la
        // journée en cours. La date persistée ne sert plus qu'à la migration
        // de l'ancien format, lue juste au-dessus par loadLog().
        updateLastResetDate()
```

c) Le store écrit le journal mais ne le lit pas : la lecture (avec migration et mise en quarantaine) reste dans le manager, qui garde donc une référence au fichier. Ajouter à côté de `journal` :

```swift
    /// Fichier du journal, lu une fois au lancement (le store, lui, y écrit).
    private let logFile: IntakeLogStore
```

L'initialiser dans l'init par `self.logFile = store`, **avant** `self.journal = …` ; la ligne `journal.onSaveError = …` vient après ces deux affectations (sinon `self` serait capturé avant d'être entièrement initialisé). Puis, dans `loadLog()` et `migratedLegacyLog()`, remplacer `store.` par `logFile.`. Dans `loadLog()`, remplacer chaque `log = <valeur>` suivi de `persistLog()` par `journal.replaceLog(<valeur>, persist: true)`, et `log = loaded` par `journal.replaceLog(loaded, persist: false)` ; ajouter `publishJournal()` comme dernière ligne de `loadLog()`.

Résultat attendu de `loadLog()` :

```swift
    private func loadLog() {
        switch logFile.load() {
        case .loaded(let loaded):
            journal.replaceLog(loaded, persist: false)
        case .missing:
            journal.replaceLog(migratedLegacyLog(), persist: true)
            // Le total en cours est désormais dans le journal. Laissé en place, il
            // serait repris une seconde fois par une migration de secours.
            storedCurrentMl = 0
        case .corrupt(let backupName):
            Self.logger.error("Journal illisible, mis de côté sous \(backupName ?? "—", privacy: .public)")
            if let backupName {
                report(issue: String(format: String(localized: "%@ was unreadable and has been set aside as %@.",
                                                    comment: "Data issue: corrupt file quarantined; %@ are file names"),
                                     IntakeLogStore.fileName, backupName))
            } else {
                report(issue: String(format: String(localized: "%@ is unreadable.",
                                                    comment: "Data issue: unreadable file"),
                                     IntakeLogStore.fileName))
            }
            // L'ancien historique, s'il existe, vaut mieux qu'un journal vide.
            journal.replaceLog(migratedLegacyLog(), persist: true)
        }
        publishJournal()
    }
```

- [ ] **Step 3: Bascule de jour**

Remplacer le corps de `rollOverIfNewDay()` par :

```swift
    @discardableResult
    private func rollOverIfNewDay() -> Bool {
        guard journal.rollOverIfNewDay() else { return false }
        updateLastResetDate()
        refreshDerivedState()
        syncToAppGroup()
        return true
    }
```

(Garder son commentaire de doc tel quel.)

- [ ] **Step 4: Méthodes publiques**

Remplacer les corps suivants (garder signatures et commentaires de doc) :

```swift
    func addWater(amount: Double, bottle: Int? = nil) {
        // Un verre bu après minuit appartient à la nouvelle journée.
        rollOverIfNewDay()
        let previousTotal = currentMl
        guard journal.add(amountMl: amount, bottle: bottle, goalMl: targetMl) != nil else { return }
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

    func addPastDrink(amount: Double, at date: Date) {
        rollOverIfNewDay()
        guard journal.addPast(amountMl: amount, at: date, goalMl: targetMl) != nil else { return }
        publishJournal()
        if let last = getLastWaterAddedDate(), date > last {
            lastWaterAddedDateString = DateFormat.iso8601.string(from: date)
        }
        scheduleNotifications()
        syncToAppGroup()
    }

    func removeEvent(id: UUID) {
        rollOverIfNewDay()
        guard journal.remove(id: id) != nil else { return }
        publishJournal()
        scheduleNotifications()
        syncToAppGroup()
    }

    @discardableResult
    func importBackup(_ backup: IntakeLog) -> Int {
        let added = journal.importBackup(backup)
        publishJournal()
        syncToAppGroup()
        return added
    }

    @discardableResult
    func undo() -> Bool {
        // Pas d'annulation par-dessus minuit : la bascule vide la pile.
        rollOverIfNewDay()
        guard journal.undo() else { return false }
        publishJournal()
        scheduleNotifications()
        syncToAppGroup()
        return true
    }

    var canUndo: Bool {
        journal.canUndo
    }

    func resetDay() {
        rollOverIfNewDay()
        journal.resetToday()
        publishJournal()
        scheduleNotifications()
        syncToAppGroup()
    }
```

Attention : l'ancien `addWater` lisait `previousTotal` **après** le `guard` sur le montant ; le lire avant ne change rien (le guard ne modifie pas `currentMl`).

- [ ] **Step 5: Objectif du jour, persistance et debug**

a) `goalDidChange()` devient :

```swift
    func goalDidChange() {
        // Le jour se juge contre l'objectif qu'il avait : on le note.
        journal.setTodayGoal(targetMl)
        publishJournal()
        scheduleNotifications()
        syncToAppGroup()
    }
```

b) Supprimer `private func persistLog()` (section « Persistance du journal ») : plus aucun appelant. Garder `report(issue:)`.

c) Dans `generateFakeHistoryData()` (section « Debug Functions »), remplacer :

```swift
        undoStack.removeAll()
        log = fake
        persistLog()
```

par :

```swift
        journal.replaceLog(fake, persist: true)
        publishJournal()
```

d) `todayEvents` devient `journal.todayEvents` :

```swift
    var todayEvents: [IntakeEvent] {
        journal.todayEvents
    }
```

- [ ] **Step 6: Plus aucune trace de l'ancienne logique**

Run: `grep -nE "undoStack|pushUndo|persistLog|log\.(add|remove|restore|setGoal|removeEvents)\(|log = " src/HydroBar/HydroBar/HydrationManager*.swift`
Expected: une seule ligne, `log = journal.log` dans `publishJournal()`.

- [ ] **Step 7: Compiler, tester, linter**

Run: TEST puis COUNT, puis LINT
Expected: 183 passés, 0 échec, aucune erreur de lint.

- [ ] **Step 8: Test manuel (à faire par Antoine, dans Xcode, schéma HydroBar)**

Lancer l'app depuis Xcode (signature habituelle) avec un historique existant, puis vérifier :
1. l'anneau affiche le même total qu'avant le lancement ;
2. un preset ajoute un verre, ⌘Z le retire ;
3. supprimer un verre du journal du jour, ⌘Z le remet ;
4. « Hold to Add » ajoute une seule prise à la fin de l'appui ;
5. ajouter une prise oubliée hier : les statistiques d'hier montent ;
6. changer l'objectif dans les réglages : l'anneau suit ;
7. quitter, relancer : tout est conservé.

Expected : comportement identique à 2.0.2. Noter toute différence dans le compte rendu de la tâche.

- [ ] **Step 9: Commit**

```bash
git add src/HydroBar/HydroBar/HydrationManager.swift
git commit -m "HydrationManager délègue journal et annulation à HydrationStore

L'API publique ne change pas ; le manager garde la publication et les
effets (rappels, widget, célébration). La bascule de jour ne dépend plus de
la date stockée dans UserDefaults, gardée pour la seule migration.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: `ReminderSchedule` — quels rappels programmer, calcul pur

**Files:**
- Create: `src/HydroBar/HydroBarCore/ReminderSchedule.swift`
- Test: `src/HydroBar/HydroBarTests/ReminderScheduleTests.swift`
- Modify: `src/HydroBar/HydroBar/HydrationManager+Notifications.swift:17-30` (`NotificationID.lastCall`) et `:118-162` (`scheduleNotifications()`)
- Modify: `src/HydroBar/HydroBar/HydrationManager.swift` (constantes `reminderIdentifierPrefix`, `maxPlannedReminders`)

**Interfaces:**
- Consumes: `ReminderPlanner.Context`, `ReminderPlanner.upcoming(_:limit:)`, `ReminderContent.Day`, `ReminderContent.message(at:now:day:calendar:format:)`, `ReminderContent.lastCallDate(now:day:calendar:)`, `ReminderContent.lastCallBody(day:format:)` (existants).
- Produces :

```swift
struct PlannedReminder: Equatable {
    enum Kind: Equatable { case regular(index: Int), lastCall }
    let kind: Kind
    let date: Date
    let body: String
    let playsSound: Bool
    var identifier: String { get }   // "HYDRATION_REMINDER_<index>" ou "LAST_CALL"
}
enum ReminderSchedule {
    static let identifierPrefix: String      // "HYDRATION_REMINDER"
    static let lastCallIdentifier: String    // "LAST_CALL"
    static let maxPlanned: Int               // 6
    static let lastCallSpacing: TimeInterval // 20 min
    struct Input {
        var context: ReminderPlanner.Context
        var day: ReminderContent.Day
        var lastCallEnabled: Bool
        var remindersEnabledToday: Bool
        var snoozedUntil: Date?
    }
    static func plan(_ input: Input, format: (Double) -> String) -> [PlannedReminder]
}
```

Le tri, la place du dernier appel et l'espacement de 20 min sont ceux de l'actuel `scheduleNotifications()`, à l'identique.

- [ ] **Step 1: Écrire les tests (qui échouent)**

`src/HydroBar/HydroBarTests/ReminderScheduleTests.swift` :

```swift
//
//  ReminderScheduleTests.swift
//  HydroBarTests
//
//  Quels rappels programmer : les rappels réguliers du planificateur, plus le
//  dernier appel du soir, sans doublon à quelques minutes d'écart.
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

private func ml(_ value: Double) -> String { "\(Int(value)) ml" }

private func input(now: Date, lastDrink: Date, currentMl: Double = 500, targetMl: Double = 2000,
                   interval: Int = 60, lastCall: Bool = true, remindersToday: Bool = true,
                   snoozedUntil: Date? = nil) -> ReminderSchedule.Input {
    ReminderSchedule.Input(
        context: ReminderPlanner.Context(now: now, lastDrink: lastDrink, intervalMinutes: interval,
                                         activeStartHour: 8, activeEndHour: 22,
                                         goalReachedToday: currentMl >= targetMl, behindPace: false,
                                         notBefore: snoozedUntil, calendar: utc),
        day: ReminderContent.Day(currentMl: currentMl, targetMl: targetMl, startHour: 8, endHour: 22),
        lastCallEnabled: lastCall,
        remindersEnabledToday: remindersToday,
        snoozedUntil: snoozedUntil)
}

@Test func plansTheRegularRemindersWithIndexedIdentifiers() {
    let planned = ReminderSchedule.plan(input(now: at(10), lastDrink: at(10), lastCall: false), format: ml)
    #expect(planned.count == ReminderSchedule.maxPlanned)
    #expect(planned.first?.date == at(11))
    #expect(planned.map(\.identifier).prefix(2) == ["HYDRATION_REMINDER_0", "HYDRATION_REMINDER_1"])
}

@Test func addsTheLastCallAnHourBeforeTheEndOfTheDay() throws {
    let planned = ReminderSchedule.plan(input(now: at(15), lastDrink: at(15)), format: ml)
    let lastCall = try #require(planned.first { $0.kind == .lastCall })
    #expect(lastCall.date == at(21))
    #expect(lastCall.identifier == "LAST_CALL")
    #expect(lastCall.playsSound)
}

@Test func dropsRegularRemindersTooCloseToTheLastCall() {
    // Rappels horaires de 16 h à 21 h : celui de 21 h tombe sur le dernier appel.
    let planned = ReminderSchedule.plan(input(now: at(15), lastDrink: at(15)), format: ml)
    let regular = planned.filter { $0.kind != .lastCall }
    #expect(!regular.contains { abs($0.date.timeIntervalSince(at(21))) < ReminderSchedule.lastCallSpacing })
}

@Test func noLastCallWhenDisabledOrRemindersOffToday() {
    let disabled = ReminderSchedule.plan(input(now: at(15), lastDrink: at(15), lastCall: false), format: ml)
    let dayOff = ReminderSchedule.plan(input(now: at(15), lastDrink: at(15), remindersToday: false), format: ml)
    #expect(!disabled.contains { $0.kind == .lastCall })
    #expect(!dayOff.contains { $0.kind == .lastCall })
}

@Test func noLastCallBeforeTheEndOfASnooze() {
    let planned = ReminderSchedule.plan(input(now: at(15), lastDrink: at(15), snoozedUntil: at(21, 30)),
                                        format: ml)
    #expect(!planned.contains { $0.kind == .lastCall })
}

@Test func noLastCallOnceTheGoalIsReached() {
    let planned = ReminderSchedule.plan(input(now: at(15), lastDrink: at(15), currentMl: 2000), format: ml)
    #expect(!planned.contains { $0.kind == .lastCall })
}

@Test func bodiesComeFromReminderContent() throws {
    let planned = ReminderSchedule.plan(input(now: at(15), lastDrink: at(15)), format: ml)
    let lastCall = try #require(planned.first { $0.kind == .lastCall })
    #expect(lastCall.body == ReminderContent.lastCallBody(
        day: ReminderContent.Day(currentMl: 500, targetMl: 2000, startHour: 8, endHour: 22), format: ml))
}
```

- [ ] **Step 2: Vérifier qu'ils échouent**

Run: TEST_ONE avec `<Suite>` = `ReminderScheduleTests`
Expected: échec de compilation, `cannot find 'ReminderSchedule' in scope`.

- [ ] **Step 3: Écrire `ReminderSchedule`**

`src/HydroBar/HydroBarCore/ReminderSchedule.swift` :

```swift
//
//  ReminderSchedule.swift
//  HydroBar
//
//  Quels rappels programmer, et avec quel texte. Calcul pur, sorti de
//  HydrationManager.scheduleNotifications() : la programmation elle-même
//  (UNUserNotificationCenter) reste à l'appelant, sur Mac comme sur iPhone.
//

import Foundation

struct PlannedReminder: Equatable {
    enum Kind: Equatable {
        case regular(index: Int)
        case lastCall
    }

    let kind: Kind
    let date: Date
    let body: String
    /// Seulement quand le rappel compte (retard, dernier appel) ; dans les
    /// temps, il s'affiche sans bruit.
    let playsSound: Bool

    var identifier: String {
        switch kind {
        case .regular(let index): return "\(ReminderSchedule.identifierPrefix)_\(index)"
        case .lastCall: return ReminderSchedule.lastCallIdentifier
        }
    }
}

enum ReminderSchedule {

    static let identifierPrefix = "HYDRATION_REMINDER"
    static let lastCallIdentifier = "LAST_CALL"
    static let maxPlanned = 6
    /// Pas deux notifications à quelques minutes d'écart.
    static let lastCallSpacing: TimeInterval = 20 * 60

    struct Input {
        var context: ReminderPlanner.Context
        var day: ReminderContent.Day
        var lastCallEnabled: Bool
        /// Les rappels sont-ils actifs aujourd'hui (jour off sans rappels) ?
        var remindersEnabledToday: Bool
        var snoozedUntil: Date?
    }

    /// Rappels réguliers, puis dernier appel s'il y en a un.
    static func plan(_ input: Input, format: (Double) -> String) -> [PlannedReminder] {
        let now = input.context.now
        let calendar = input.context.calendar
        var dates = ReminderPlanner.upcoming(input.context, limit: maxPlanned)

        var lastCall: Date?
        if input.lastCallEnabled, input.remindersEnabledToday,
           let date = ReminderContent.lastCallDate(now: now, day: input.day, calendar: calendar),
           input.snoozedUntil.map({ date > $0 }) ?? true {
            lastCall = date
            dates.removeAll { abs($0.timeIntervalSince(date)) < lastCallSpacing }
        }

        var planned = dates.enumerated().map { index, date in
            let message = ReminderContent.message(at: date, now: now, day: input.day,
                                                  calendar: calendar, format: format)
            return PlannedReminder(kind: .regular(index: index), date: date,
                                   body: message.body, playsSound: message.isBehind)
        }
        if let lastCall {
            planned.append(PlannedReminder(kind: .lastCall, date: lastCall,
                                           body: ReminderContent.lastCallBody(day: input.day, format: format),
                                           playsSound: true))
        }
        return planned
    }
}
```

- [ ] **Step 4: Vérifier que les tests passent**

Run: TEST_ONE avec `<Suite>` = `ReminderScheduleTests`
Expected: `TEST SUCCEEDED`, 7 tests ✔.

- [ ] **Step 5: Brancher `scheduleNotifications()` dessus**

a) `HydrationManager.swift`, section « Rappels intelligents » : remplacer

```swift
    static let reminderIdentifierPrefix = "HYDRATION_REMINDER"
    static let maxPlannedReminders = 6
```

par

```swift
    static let reminderIdentifierPrefix = ReminderSchedule.identifierPrefix
    static let maxPlannedReminders = ReminderSchedule.maxPlanned
```

b) `HydrationManager+Notifications.swift`, dans `enum NotificationID` : `static let lastCall = "LAST_CALL"` devient `static let lastCall = ReminderSchedule.lastCallIdentifier`.

c) Dans `scheduleNotifications()`, remplacer tout ce qui suit `showReminderBadge = false` jusqu'à la fin de la fonction par :

```swift
        let now = Date()
        let rules = todayRules
        let day = ReminderContent.Day(currentMl: log.total(on: now, calendar: .current), targetMl: targetMl,
                                      startHour: rules.startHour, endHour: rules.endHour)
        let planned = ReminderSchedule.plan(
            ReminderSchedule.Input(context: reminderContext(now: now), day: day,
                                   lastCallEnabled: lastCallEnabled,
                                   remindersEnabledToday: rules.remindersEnabled,
                                   snoozedUntil: remindersSnoozedUntil),
            format: displayValue(for:))
        nextPlannedReminder = planned.map(\.date).min()

        for reminder in planned {
            let title = reminder.kind == .lastCall
                ? String(localized: "Last Call", comment: "Last call notification title")
                : nil
            add(reminder: reminder.body, at: reminder.date, now: now, identifier: reminder.identifier,
                sound: reminder.playsSound, title: title)
        }
```

- [ ] **Step 6: Compiler, tester, linter, script Core**

Run: TEST puis COUNT, LINT, `src/scripts/check-core-imports.sh; echo "exit=$?"`
Expected: 190 passés (183 + 7), 0 échec, pas d'erreur de lint, `exit=0`. `git status --short src/HydroBar/HydroBar/Localizable.xcstrings` : la clé `Last Call` doit être conservée (aucune chaîne supprimée).

- [ ] **Step 7: Test manuel (Antoine)**

Réglages › Rappels : intervalle de 15 min, dernier appel actif. Vérifier dans la fenêtre de réglages que « prochain rappel » s'affiche comme avant ; attendre un rappel (ou utiliser « Test notification » en Debug) : texte et actions identiques à 2.0.2.

- [ ] **Step 8: Commit**

```bash
git add src/HydroBar/HydroBarCore/ReminderSchedule.swift src/HydroBar/HydroBarTests/ReminderScheduleTests.swift \
        src/HydroBar/HydroBar/HydrationManager.swift src/HydroBar/HydroBar/HydrationManager+Notifications.swift
git commit -m "Core : ReminderSchedule, le choix des rappels devient un calcul pur

scheduleNotifications() ne fait plus que programmer ce que ReminderSchedule
décide : rappels réguliers, dernier appel et espacement de 20 min, testés.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 6: `Theme` multiplateforme dans `HydroBarUI`

**Files:**
- Move: `src/HydroBar/HydroBar/Theme.swift` → `src/HydroBar/HydroBarUI/Theme.swift`
- Modify: `src/HydroBar/HydroBar.xcodeproj/project.pbxproj`
- Modify: `src/HydroBar/.swiftlint.yml`

**Interfaces:**
- Consumes: rien.
- Produces: `Theme` identique pour le code Mac (`Theme.water`, `Theme.Font.*`, `Theme.Radius.*`, `Theme.Spacing.*`, `Theme.Glass.*`, `Theme.Motion.*`, `Theme.motion(_:reduceMotion:)`) ; `Theme.NS` n'existe que sur macOS (`#if os(macOS)`). Compile aussi pour iOS (vérifié en phase 1).

- [ ] **Step 1: Déplacer et déclarer le dossier**

```bash
mkdir -p src/HydroBar/HydroBarUI
git mv src/HydroBar/HydroBar/Theme.swift src/HydroBar/HydroBarUI/Theme.swift
```

Dans `project.pbxproj`, mêmes trois ajouts qu'en Task 1 Step 4, avec l'identifiant `7E1C00000000000000000002` et `HydroBarUI` à la place de `HydroBarCore` :

```
		7E1C00000000000000000002 /* HydroBarUI */ = {
			isa = PBXFileSystemSynchronizedRootGroup;
			path = HydroBarUI;
			sourceTree = "<group>";
		};
```

+ `7E1C00000000000000000002 /* HydroBarUI */,` dans les `children` du groupe principal et dans `fileSystemSynchronizedGroups` de la cible `HydroBar`. Puis `plutil -lint src/HydroBar/HydroBar.xcodeproj/project.pbxproj` → `OK`. Ajouter `- HydroBarUI` dans `included:` de `.swiftlint.yml`.

- [ ] **Step 2: Rendre les couleurs dynamiques indépendantes d'AppKit**

Dans `src/HydroBar/HydroBarUI/Theme.swift` :

a) Remplacer `import AppKit` par :

```swift
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif
```

b) Entourer `enum NS { … }` de `#if os(macOS)` / `#endif` (elle ne sert qu'à `HydroBarApp.swift` et `MainView.swift`, toutes deux Mac).

c) Dans `enum Glass`, remplacer les appels `dynamic(light: NSColor(white: 1, alpha: 0.5), dark: NSColor(white: 1, alpha: 0.07))` par des composantes neutres. Le bloc devient :

```swift
    enum Glass {
        /// Voile posé sur le matériau : la carte se détache du fond de la
        /// fenêtre, plus claire que lui dans les deux apparences.
        static let veil = dynamic(light: .white(0.5), dark: .white(0.07))
        /// Reflet du bord supérieur.
        static let rimHighlight = dynamic(light: .white(0.9), dark: .white(0.26))
        /// Filet intérieur, tout autour.
        static let rimHairline = dynamic(light: .white(0.55), dark: .white(0.12))
        static let rimWidth: CGFloat = 1
        static let shadow = dynamic(light: .black(0.10), dark: .black(0.22))
        static let shadowRadius: CGFloat = 10
        static let shadowOffset: CGFloat = 4
        /// Filet entre deux lignes d'une carte.
        static let separator = dynamic(light: RGBA(red: 60 / 255, green: 60 / 255, blue: 67 / 255, alpha: 0.16),
                                       dark: .white(0.12))

        /// Composantes d'une couleur, sans dépendre d'AppKit ni d'UIKit.
        struct RGBA {
            var red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat
            static func white(_ alpha: CGFloat) -> RGBA { RGBA(red: 1, green: 1, blue: 1, alpha: alpha) }
            static func black(_ alpha: CGFloat) -> RGBA { RGBA(red: 0, green: 0, blue: 0, alpha: alpha) }
        }

        private static func dynamic(light: RGBA, dark: RGBA) -> Color {
            #if canImport(AppKit)
            Color(nsColor: NSColor(name: nil) { appearance in
                let rgba = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
                return NSColor(srgbRed: rgba.red, green: rgba.green, blue: rgba.blue, alpha: rgba.alpha)
            })
            #else
            Color(uiColor: UIColor { traits in
                let rgba = traits.userInterfaceStyle == .dark ? dark : light
                return UIColor(red: rgba.red, green: rgba.green, blue: rgba.blue, alpha: rgba.alpha)
            })
            #endif
        }
    }
```

Garder le commentaire d'en-tête de la section `// MARK: - Verre` tel quel.

Remarque sur l'exactitude : `NSColor(white:alpha:)` est en niveaux de gris génériques, `NSColor(srgbRed:…)` en sRGB. Pour le blanc et le noir purs la couleur affichée est la même ; pour `separator`, l'ancien code utilisait déjà `NSColor(red:green:blue:alpha:)` (sRGB). Pas de différence visible attendue, à confirmer au Step 4.

- [ ] **Step 3: Compiler, tester, linter**

Run: TEST puis COUNT, LINT
Expected: 190 passés, 0 échec, pas d'erreur de lint.

- [ ] **Step 4: Contrôle visuel (Antoine)**

Ouvrir la fenêtre de réglages en clair puis en sombre (Réglages Système › Apparence) : cartes en verre, liseré, ombres et séparateurs identiques à 2.0.2. Une capture avant / après aide.

- [ ] **Step 5: Commit**

```bash
git add -A src/HydroBar
git commit -m "UI : Theme devient multiplateforme dans HydroBarUI

Les couleurs du verre sont décrites par leurs composantes et rendues par
AppKit ou UIKit selon la plateforme ; Theme.NS reste réservé au Mac.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 7: Documentation — fin de « iOS hors périmètre », P3-1, écart de spec

**Files:**
- Modify: `docs/superpowers/specs/2026-12-13-hydrobar-ios-design.md` (§ 2)
- Modify: `docs/AUDIT_TECHNIQUE.md` (section « Décision de périmètre : pas d'iOS » et le statut de P3-1)
- Modify: `docs/BACKLOG.md:121-122`
- Modify: `docs/ROADMAP_FONCTIONNALITES.md:54-55`, `:149-151`, `:750-752`
- Modify: `docs/README.md:14-22`

**Interfaces:** aucune (documentation).

- [ ] **Step 1: Spec § 2**

Dans la spec, remplacer le bloc d'arborescence et la phrase « package Swift local » par :

```
src/HydroBar/
├── HydroBarCore/      dossier synchronisé partagé — Foundation, Combine, UserNotifications, os
├── HydroBarUI/        dossier synchronisé partagé — SwiftUI
├── HydroBar/          app Mac (coquille Mac)
├── HydroBarWidget/    widget Mac
├── HydroBariOS/       app iPhone (phase 1)
└── HydroBariOSWidget/ widgets iOS + commande Centre de contrôle (phase 1)
```

et ajouter sous ce bloc :

> **Révisé le 13 décembre (plan de phase 0)** : des dossiers synchronisés partagés entre cibles plutôt qu'un package Swift. Un package aurait imposé `public` sur des centaines de déclarations et cassé l'extraction automatique des chaînes vers `Localizable.xcstrings` ; les tests gardent `@testable import HydroBar`. L'absence d'AppKit dans Core est vérifiée par `src/scripts/check-core-imports.sh` en CI, puis par la compilation iOS. Les vues partagées rejoignent `HydroBarUI` en phase 1 ; seul `Theme` y est dès la phase 0. `HydroBarSync` sera un sous-dossier de `HydroBarCore`.

- [ ] **Step 2: AUDIT_TECHNIQUE.md**

a) Sous `### Décision de périmètre : pas d'iOS`, ajouter en tête de section :

> **Révisée le 13 décembre 2026** : une app iPhone est en cours (spec `docs/superpowers/specs/2026-12-13-hydrobar-ios-design.md`), avec Apple Santé et la synchronisation iCloud. Le texte ci-dessous est conservé pour l'historique.

b) Trouver le point P3-1 (`grep -n "P3-1" docs/AUDIT_TECHNIQUE.md`). À l'endroit où son statut indique que l'injection de dépendances de `HydrationManager` reste ouverte, ajouter :

> **Corrigé (phase 0, décembre 2026)** : journal, annulation et bascule de jour vivent dans `HydrationStore` (HydroBarCore), avec horloge et calendrier injectés et 20 tests ; le choix des rappels est un calcul pur, `ReminderSchedule`, testé lui aussi. Commits : voir `git log --grep "HydrationStore\|ReminderSchedule"`.

- [ ] **Step 3: BACKLOG.md, ROADMAP_FONCTIONNALITES.md, docs/README.md**

- `BACKLOG.md` : la puce « **Pas d'app iOS ni Apple Watch** pour l'instant… » devient « **Pas d'Apple Watch** en v1 de l'app iPhone (prévue en v1.1). L'app iPhone est en cours : voir la spec du 13 décembre 2026. »
- `ROADMAP_FONCTIONNALITES.md` : aux trois endroits (`:54-55`, `:149-151` « Health sur iOS », `:750-752` « App iOS compagnon »), ajouter à la fin du passage : « *Révisé le 13 décembre 2026 : l'app iPhone est lancée, Apple Santé inclus — voir `docs/superpowers/specs/2026-12-13-hydrobar-ios-design.md`.* »
- `docs/README.md` : le point 3 « **Périmètre** : macOS uniquement… » devient « **Périmètre** : Mac et, en cours, iPhone (avec Apple Santé et la synchronisation iCloud) — voir `superpowers/specs/2026-12-13-hydrobar-ios-design.md` et les plans dans `superpowers/plans/`. » Ajouter une ligne au tableau des documents pour la spec iPhone.

- [ ] **Step 4: Relire**

Run: `grep -rn "hors périmètre" docs/*.md`
Expected: chaque occurrence restante est suivie, dans le même paragraphe, de la mention « Révisé(e) le 13 décembre 2026 ».

- [ ] **Step 5: Commit**

```bash
git add docs
git commit -m "Docs : l'app iPhone entre dans le périmètre, P3-1 corrigé

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 8: Vérification de fin de phase

**Files:** aucun (sauf correction si un contrôle échoue).

- [ ] **Step 1: Équivalent local de la CI**

Run, dans l'ordre : `src/scripts/check-core-imports.sh`, LINT, TEST + COUNT, BUILD_APPSTORE, puis :

```bash
strings build/dd-appstore/Build/Products/Release/HydroBar.app/Contents/MacOS/HydroBar | grep -c "api.github.com"
test -f build/dd-appstore/Build/Products/Release/HydroBar.app/Contents/Resources/PrivacyInfo.xcprivacy && echo privacy-ok
```

Expected: script `exit 0` ; aucune erreur de lint ; 190 tests passés, 0 échec ; `BUILD SUCCEEDED` ; `0` ; `privacy-ok`.

- [ ] **Step 2: Rien n'a fui dans Core**

Run: `grep -rlE "HydrationManager|NSApp|NSWorkspace|UIApplication" src/HydroBar/HydroBarCore`
Expected: aucune sortie, sauf des mentions dans des **commentaires** (à vérifier à l'œil ; `HydrationStats.swift` en a une).

- [ ] **Step 3: Traductions intactes**

Run: `git diff main --stat -- src/HydroBar/HydroBar/Localizable.xcstrings`
Expected: aucune modification, ou seulement des ajouts.

- [ ] **Step 4: Compte rendu**

Écrire à Antoine : tests (avant 163 → après 190), résultats des tests manuels des Tasks 4, 5 et 6, écarts éventuels, et ce qui reste prêt pour la phase 1 (créer les cibles iOS, y ajouter `HydroBarCore` et `HydroBarUI`). Ne pas pousser la branche sans sa demande.
