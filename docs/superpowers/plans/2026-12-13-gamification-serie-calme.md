# La série calme (gamification, tranche 1) : plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Remplacer la série « objectif atteint chaque jour » par une série de jours réguliers (≥ 50 % de l'objectif), protégée par des jours de grâce et une pause, avec des jalons informatifs, un plafond de sécurité, et un affichage sur iPhone, les widgets iPhone et le popover Mac.

**Architecture:**
- **Core.** Tout l'état se dérive du journal par un moteur pur (`StreakEngine`), testé sur Mac. Les pauses, les jalons et la note de sécurité sont aussi de petits types purs.
- **Manager.** `HydrationManager` publie `streakStatus` à chaque recalcul. Il possède un `MilestoneTracker` et écrit la série dans l'instantané du widget.
- **Vues.** Elles lisent ces deux sources : les vues iPhone dans `HydroBariOS/`, les morceaux partagés dans `HydroBarUI/`, la ligne Mac dans `HydroBar/`.

**Tech Stack:** Swift 5, SwiftUI (iOS 18, macOS 15.1), Combine, WidgetKit, Swift Testing, SwiftLint.

**Spec:** `docs/superpowers/specs/2026-12-13-gamification-serie-calme-design.md`, à lire en entier avant toute tâche. Recherche : `docs/research/reports/Gamification app hydratation.md`.

## Global Constraints

- **Dépôt.** Le worktree est `/Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification`, sur la branche `aedhx/ios-gamification`. Ne jamais écrire dans `/Users/antoinedx/orca/workspaces/HydroBar/damselfish` : une autre session y travaille.
- **Mac.** Il change seulement pour :
  - la règle de série partagée ;
  - le Last Call ;
  - les KPI de série des statistiques ;
  - la ligne de série, le bandeau jalon et la ligne de sécurité du popover ;
  - l'interrupteur `showStreak` et la note médicale dans `HydrationSettingsPage`.

  Rien d'autre côté Mac. Les widgets Mac ne changent pas.
- **Core pur.** `HydroBarCore/*.swift` n'importe que `Foundation`, `Combine`, `UserNotifications` et `os`. Pas de `Date()` ni de `UserDefaults.standard` en dur dans la logique : on les injecte. Les nouveaux fichiers Core doivent compiler seuls (`check-core-standalone.sh`).
- **Ajout de fichiers.** Les dossiers sont synchronisés (`PBXFileSystemSynchronizedRootGroup`) : un nouveau fichier est compilé par les cibles de son dossier. `HydroBarWidget/` est compilé par les deux widgets. `HydroBarBrand` (`Brand`, `BrandFonts`, `glassPane`, `WallpaperView`, `PressableStyle`) n'existe que sur iOS : dans `HydroBarUI/` ou `HydroBarWidget/`, tout appel à ces types passe sous `#if os(iOS)`.
- **`HydrationManager.swift`.** Il fait 1 330 lignes, et la limite `file_length` de SwiftLint est une erreur à 1 400. Il ne reçoit que les propriétés stockées et les appels listés au Task 6. Le reste va dans `HydrationManager+Streak.swift`.
- **Couleurs.** Bleu d'eau pour la série. Le vert reste réservé à l'objectif atteint. Pas de texte blanc sur `#0a84ff`. Un jour manqué n'est jamais rouge.
- **Polices iPhone.** Bricolage (`BrandFonts.display`) pour les titres et les grands chiffres, Instrument Sans (`BrandFonts.text`) pour le texte, toujours avec `relativeTo:`. Chiffres tabulaires (`.monospacedDigit()`).
- **Mouvement.**
  - Courbe d'interface : `Brand.uiCurve(d)`.
  - Avec « Réduire les animations », pas de gerbe ni d'échelle : un fondu ou rien. Les haptiques restent.
- **Accessibilité.**
  - Chaque bouton à icône seule a un libellé VoiceOver.
  - La puce de série forme un seul élément.
  - Le médaillon s'annonce par `AccessibilityNotification.Announcement`.
- **Chaînes.**
  - La source est en anglais, avec `String(localized:comment:)` ou `Text("…", comment:)`. Les nombres variables passent par l'interpolation `String(localized: "\(n) regular days", comment:)`, ce qui permet les variantes de pluriel.
  - L'app vouvoie en français.
  - Réutiliser une clé existante si elle a le même sens.
  - Traductions en de, es, fr, it, ja, nl, pt et zh-Hans au Task 12. Le catalogue ne perd aucune entrée.
- **Swift.** `SWIFT_VERSION = 5.0`. Commentaires et documentation en français.
- **Tests.**
  - Swift Testing (`import Testing`, `@Test`, `#expect`) avec `@testable import HydroBar`, et un calendrier injecté.
  - Les tests existants restent verts à chaque commit. Seuls deux changent, et ce plan les nomme : les tests de `HydrationStats.streak`, supprimés au Task 6, et une assertion de `ReminderContentTests`, au Task 4.
- **Commits.** Message en français, suivi d'une ligne vide et de `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Chaque commande git est une commande simple, lancée depuis la racine du worktree, sans `cd … &&`.
- **Confidentialité.** Ne jamais afficher la valeur de `DEVELOPMENT_TEAM`.

## Commandes de référence

Elles se lancent depuis `/Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification`, avec la signature désactivée.

```bash
# TEST — tous les tests Mac (≈ 2 min)
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd \
  -skip-testing:HydroBarUITests CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|TEST (SUCCEEDED|FAILED)"

# TEST_ONE — une suite
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd \
  -only-testing:HydroBarTests/<Suite> CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|✔|TEST (SUCCEEDED|FAILED)"

# GUARDS
bash src/scripts/check-core-imports.sh && bash src/scripts/check-core-standalone.sh

# BUILD_APPSTORE — variante App Store Mac
xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Release -destination 'platform=macOS' -derivedDataPath build/dd-appstore \
  CODE_SIGNING_ALLOWED=NO SWIFT_ACTIVE_COMPILATION_CONDITIONS=APP_STORE \
  ENABLE_OUTGOING_NETWORK_CONNECTIONS=NO 2>&1 | grep -E "error:|BUILD (SUCCEEDED|FAILED)"

# BUILD_IOS — app iPhone et son widget, pour le simulateur
xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBariOS \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/dd-ios CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|warning: .*deprecated|BUILD (SUCCEEDED|FAILED)"

# LINT
swiftlint lint --config src/HydroBar/.swiftlint.yml --quiet | grep ": error:" ; echo "lint exit: done"

# SIM — simulateur iPhone 18 Pro Max (iOS 27.0), propre à cette branche
DEV=0F6CB3BD-C3FA-448E-8335-DA52F0F680CE  # iPhone 18 Pro Max : le 18 Pro sert à la session damselfish
xcrun simctl boot $DEV 2>/dev/null; xcrun simctl bootstatus $DEV -b >/dev/null
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl install $DEV build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app

# SEED_STREAK — 12 jours d'historique à 1,2 L (60 % de 2 L), jour J-5 vide (grâce),
# puis quatre prises aujourd'hui. Les prises passent par la file du widget, qui
# les date à leur instant.
D=$(xcrun simctl get_app_container $DEV com.adxcool.HydroBar data)
P="$D/Library/Preferences/group.com.adxcool.HydroBar"
xcrun simctl spawn $DEV defaults write com.adxcool.HydroBar hasCompletedOnboarding -bool YES
NOW=$(python3 -I -c "import time;print(time.time()-978307200)")
for AGO in 12 11 10 9 8 7 6 4 3 2 1; do
  T=$(python3 -I -c "print($NOW-$AGO*86400)")
  xcrun simctl spawn $DEV defaults write "$P" "widget_pending_drink.past$AGO" -array -float $T -float 1200; done
for i in 1 2 3 4; do OFF=(0 21600 14400 7200 1800); ML=(0 250 330 500 200)
  T=$(python3 -I -c "print($NOW-${OFF[$i]})")
  xcrun simctl spawn $DEV defaults write "$P" "widget_pending_drink.seed$i" -array -float $T -float ${ML[$i]}; done

# SHOT — lance un écran donné et le capture
xcrun simctl launch $DEV com.adxcool.HydroBar -HBScreen today && sleep 4
xcrun simctl io $DEV screenshot build/shot-today.png
```

Les captures vont dans `build/`, qui n'est pas versionné. On les lit avec l'outil Read.

---

### Task 1: Pauses de série (Core)

**Files:**
- Create: `src/HydroBar/HydroBarCore/StreakPause.swift`
- Test: `src/HydroBar/HydroBarTests/StreakPauseTests.swift`

**Interfaces:**
- Consumes: `IntakeLog.dayKey(for:calendar:) -> String` (`HydroBarCore/IntakeLog.swift`).
- Produces:
  - `struct StreakPause: Codable, Equatable, Identifiable { enum Reason: String, Codable, CaseIterable { case sick, travel, rest }; let id: UUID; var startDay: String; var endDay: String; var reason: Reason; func covers(_ dayKey: String) -> Bool }`
  - `enum StreakPauses { static let maxDays = 90; enum Start: Equatable, Hashable { case today, yesterday }; enum Failure: Error, Equatable { case invalidLength, overlaps }; static func declare(reason:start:days:existing:today:calendar:id:) -> Result<[StreakPause], Failure>; static func active(in:today:calendar:) -> StreakPause?; static func resume(_:today:calendar:) -> [StreakPause]; static func date(fromDayKey:calendar:) -> Date? }`
  - `struct StreakPauseStore { static let key = "streakPauses"; init(defaults: UserDefaults = .standard); func load() -> [StreakPause]; func save(_ pauses: [StreakPause]) }`

- [ ] **Step 1: Tests qui échouent**

`src/HydroBar/HydroBarTests/StreakPauseTests.swift` :

```swift
//
//  StreakPauseTests.swift
//  HydroBarTests
//

import Foundation
import Testing
@testable import HydroBar

struct StreakPauseTests {
    let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    var now: Date { utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 12)) ?? .distantPast }

    /// Clé du jour `ago` jours avant aujourd'hui (négatif : dans le futur).
    func key(_ ago: Int) -> String {
        IntakeLog.dayKey(for: utc.date(byAdding: .day, value: -ago, to: now) ?? now, calendar: utc)
    }

    func declare(_ start: StreakPauses.Start, days: Int, existing: [StreakPause] = [], id: UUID = UUID())
        -> Result<[StreakPause], StreakPauses.Failure> {
        StreakPauses.declare(reason: .sick, start: start, days: days, existing: existing,
                             today: now, calendar: utc, id: id)
    }

    @Test func declareFromToday() {
        let id = UUID()
        #expect(declare(.today, days: 3, id: id)
                == .success([StreakPause(id: id, startDay: key(0), endDay: key(-2), reason: .sick)]))
    }

    @Test func declareFromYesterday() {
        let id = UUID()
        #expect(declare(.yesterday, days: 1, id: id)
                == .success([StreakPause(id: id, startDay: key(1), endDay: key(1), reason: .sick)]))
    }

    @Test(arguments: [0, 91]) func lengthOutOfBounds(days: Int) {
        #expect(declare(.today, days: days) == .failure(.invalidLength))
    }

    @Test func ninetyDaysAllowed() throws {
        let pauses = try declare(.today, days: 90).get()
        #expect(pauses.first?.endDay == key(-89))
    }

    @Test func overlapRefused() {
        let existing = [StreakPause(id: UUID(), startDay: key(1), endDay: key(0), reason: .rest)]
        #expect(declare(.today, days: 2, existing: existing) == .failure(.overlaps))
    }

    @Test func coversIsInclusive() {
        let pause = StreakPause(id: UUID(), startDay: key(2), endDay: key(1), reason: .travel)
        #expect(pause.covers(key(2)) && pause.covers(key(1)))
        #expect(!pause.covers(key(3)) && !pause.covers(key(0)))
    }

    @Test func activeFindsTodaysPause() {
        let pause = StreakPause(id: UUID(), startDay: key(1), endDay: key(-1), reason: .rest)
        #expect(StreakPauses.active(in: [pause], today: now, calendar: utc) == pause)
        #expect(StreakPauses.active(in: [], today: now, calendar: utc) == nil)
    }

    @Test func resumeEndsYesterday() {
        let id = UUID()
        let pause = StreakPause(id: id, startDay: key(3), endDay: key(-3), reason: .rest)
        #expect(StreakPauses.resume([pause], today: now, calendar: utc)
                == [StreakPause(id: id, startDay: key(3), endDay: key(1), reason: .rest)])
    }

    @Test func resumeOnStartDayRemoves() {
        let pause = StreakPause(id: UUID(), startDay: key(0), endDay: key(-3), reason: .rest)
        #expect(StreakPauses.resume([pause], today: now, calendar: utc).isEmpty)
    }

    @Test func resumeLeavesPastPauses() {
        let past = StreakPause(id: UUID(), startDay: key(10), endDay: key(8), reason: .sick)
        #expect(StreakPauses.resume([past], today: now, calendar: utc) == [past])
    }

    @Test func dateFromDayKey() {
        let date = StreakPauses.date(fromDayKey: "2026-09-20", calendar: utc)
        #expect(date.map { IntakeLog.dayKey(for: $0, calendar: utc) } == "2026-09-20")
        #expect(StreakPauses.date(fromDayKey: "nope", calendar: utc) == nil)
    }

    @Test func storeRoundTrip() {
        let defaults = UserDefaults(suiteName: "StreakPauseTests-\(UUID())") ?? .standard
        let store = StreakPauseStore(defaults: defaults)
        #expect(store.load().isEmpty)
        let pause = StreakPause(id: UUID(), startDay: key(1), endDay: key(0), reason: .travel)
        store.save([pause])
        #expect(StreakPauseStore(defaults: defaults).load() == [pause])
    }
}
```

- [ ] **Step 2: Lancer et voir l'échec**

Run: TEST_ONE avec `<Suite>` = `StreakPauseTests`
Expected: erreur de compilation, `StreakPause` introuvable.

- [ ] **Step 3: Implémentation**

`src/HydroBar/HydroBarCore/StreakPause.swift` :

```swift
//
//  StreakPause.swift
//  HydroBar
//
//  Pause déclarée de la série (malade, en voyage, repos). Pendant une pause,
//  un jour non régulier est neutre : la série ne bouge pas et aucun jour de
//  grâce n'est consommé. Un jour régulier y compte quand même.
//
//  Pur : les jours sont des clés `yyyy-MM-dd`, la date et le calendrier sont
//  passés en paramètres.
//

import Foundation

struct StreakPause: Codable, Equatable, Identifiable {
    enum Reason: String, Codable, CaseIterable {
        case sick, travel, rest
    }

    let id: UUID
    /// Premier et dernier jour couverts, inclus.
    var startDay: String
    var endDay: String
    var reason: Reason

    /// Les clés `yyyy-MM-dd` se comparent comme des dates.
    func covers(_ dayKey: String) -> Bool {
        startDay <= dayKey && dayKey <= endDay
    }
}

enum StreakPauses {
    static let maxDays = 90

    enum Start: Equatable, Hashable {
        case today, yesterday
    }

    enum Failure: Error, Equatable {
        case invalidLength, overlaps
    }

    /// Ajoute une pause de `days` jours à partir d'aujourd'hui ou d'hier.
    /// Déclarer hier rattrape un jour manqué.
    static func declare(reason: StreakPause.Reason,
                        start: Start,
                        days: Int,
                        existing: [StreakPause],
                        today: Date,
                        calendar: Calendar,
                        id: UUID = UUID()) -> Result<[StreakPause], Failure> {
        guard (1...maxDays).contains(days) else { return .failure(.invalidLength) }
        let todayStart = calendar.startOfDay(for: today)
        guard let startDate = calendar.date(byAdding: .day, value: start == .yesterday ? -1 : 0, to: todayStart),
              let endDate = calendar.date(byAdding: .day, value: days - 1, to: startDate)
        else { return .failure(.invalidLength) }
        let startKey = IntakeLog.dayKey(for: startDate, calendar: calendar)
        let endKey = IntakeLog.dayKey(for: endDate, calendar: calendar)
        if existing.contains(where: { $0.startDay <= endKey && startKey <= $0.endDay }) {
            return .failure(.overlaps)
        }
        return .success(existing + [StreakPause(id: id, startDay: startKey, endDay: endKey, reason: reason)])
    }

    /// La pause qui couvre aujourd'hui, s'il y en a une.
    static func active(in pauses: [StreakPause], today: Date, calendar: Calendar) -> StreakPause? {
        let key = IntakeLog.dayKey(for: today, calendar: calendar)
        return pauses.first { $0.covers(key) }
    }

    /// « Reprendre maintenant » : la pause en cours s'arrête hier, ou disparaît
    /// si elle commençait aujourd'hui. Les autres pauses ne bougent pas.
    static func resume(_ pauses: [StreakPause], today: Date, calendar: Calendar) -> [StreakPause] {
        let todayKey = IntakeLog.dayKey(for: today, calendar: calendar)
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: today))
        else { return pauses }
        let yesterdayKey = IntakeLog.dayKey(for: yesterday, calendar: calendar)
        return pauses.compactMap { pause in
            guard pause.covers(todayKey) else { return pause }
            guard pause.startDay != todayKey else { return nil }
            var ended = pause
            ended.endDay = yesterdayKey
            return ended
        }
    }

    /// Date (début de journée) d'une clé `yyyy-MM-dd`, `nil` si illisible.
    static func date(fromDayKey key: String, calendar: Calendar) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }
}

/// Persistance des pauses, en JSON dans les préférences. Locale à l'appareil
/// jusqu'à la synchronisation (sous-projet 2).
struct StreakPauseStore {
    static let key = "streakPauses"
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> [StreakPause] {
        guard let data = defaults.data(forKey: Self.key),
              let pauses = try? JSONDecoder().decode([StreakPause].self, from: data)
        else { return [] }
        return pauses
    }

    func save(_ pauses: [StreakPause]) {
        guard let data = try? JSONEncoder().encode(pauses) else { return }
        defaults.set(data, forKey: Self.key)
    }
}
```

- [ ] **Step 4: Lancer les tests**

Run: TEST_ONE `StreakPauseTests`, puis GUARDS.
Expected: tout passe.

- [ ] **Step 5: Commit**

```bash
git add src/HydroBar/HydroBarCore/StreakPause.swift src/HydroBar/HydroBarTests/StreakPauseTests.swift
git commit -m "Core : pauses de série déclarées"
```

---

### Task 2: Moteur de série (Core)

**Files:**
- Create: `src/HydroBar/HydroBarCore/StreakEngine.swift`
- Test: `src/HydroBar/HydroBarTests/StreakEngineTests.swift`

**Interfaces:**
- Consumes: `HistoryEntry(date:amountMl:targetMl:)` (`HydroBarCore/HistoryEntry.swift`), `IntakeLog.dayKey`, `StreakPause.covers` (Task 1).
- Produces:
  - `enum DayMark: String, Equatable { case regular, grace, paused, missed, inProgress, beforeStart }`
  - `enum TodayStreakState: Equatable { case regular, inProgress, paused }`
  - `struct StreakDay: Equatable { let dayKey: String; let date: Date; let mark: DayMark }`
  - `struct StreakStatus: Equatable { var current: Int; var best: Int; var totalRegularDays: Int; var graceBank: Int; var today: TodayStreakState; var activePause: StreakPause?; var recentDays: [StreakDay]; static let empty: StreakStatus }`
  - `enum StreakEngine { static let regularFraction = 0.5; static let maxGrace = 2; static let regularDaysPerGrace = 7; static let recentDayCount = 7; static func isRegular(amountMl:goalMl:) -> Bool; static func status(entries:pauses:leave:today:todayAmountMl:todayGoalMl:calendar:) -> StreakStatus }`

- [ ] **Step 1: Tests qui échouent**

`src/HydroBar/HydroBarTests/StreakEngineTests.swift` :

```swift
//
//  StreakEngineTests.swift
//  HydroBarTests
//
//  Index de `recentDays` : [0] = J-6 … [5] = J-1, [6] = aujourd'hui.
//

import Foundation
import Testing
@testable import HydroBar

struct StreakEngineTests {
    let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    var now: Date { utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 12)) ?? .distantPast }

    func day(_ ago: Int) -> Date { utc.date(byAdding: .day, value: -ago, to: now) ?? now }
    func key(_ ago: Int) -> String { IntakeLog.dayKey(for: day(ago), calendar: utc) }
    func entry(_ ago: Int, _ amount: Double, goal: Double = 2000) -> HistoryEntry {
        HistoryEntry(date: day(ago), amountMl: amount, targetMl: goal)
    }
    func pause(_ from: Int, _ to: Int) -> StreakPause {
        StreakPause(id: UUID(), startDay: key(from), endDay: key(to), reason: .rest)
    }
    func status(_ entries: [HistoryEntry], today amount: Double = 0, goal: Double = 2000,
                pauses: [StreakPause] = [], leave: ClosedRange<String>? = nil) -> StreakStatus {
        StreakEngine.status(entries: entries, pauses: pauses, leave: leave, today: now,
                            todayAmountMl: amount, todayGoalMl: goal, calendar: utc)
    }

    @Test func emptyLog() {
        let result = status([])
        #expect(result.current == 0 && result.best == 0 && result.totalRegularDays == 0)
        #expect(result.graceBank == 2)
        #expect(result.today == .inProgress)
        #expect(result.recentDays.map(\.mark) == Array(repeating: .beforeStart, count: 6) + [.inProgress])
    }

    @Test func halfGoalIsRegular() {
        #expect(status([entry(1, 1000)]).current == 1)
        #expect(status([entry(1, 999)]).current == 0)
    }

    @Test func zeroGoalNeverRegular() {
        #expect(status([entry(1, 500, goal: 0)]).current == 0)
    }

    @Test func regularTodayCounts() {
        let result = status([entry(1, 1000)], today: 1000)
        #expect(result.current == 2)
        #expect(result.today == .regular)
        #expect(result.totalRegularDays == 2)
    }

    @Test func unfinishedTodayBreaksNothing() {
        let result = status([entry(2, 2000), entry(1, 1500)], today: 0)
        #expect(result.current == 2)
        #expect(result.today == .inProgress)
        #expect(result.graceBank == 2)
    }

    @Test func graceCoversOneMissedDay() {
        let result = status([entry(3, 2000), entry(1, 2000)])
        #expect(result.current == 2)
        #expect(result.graceBank == 1)
        #expect(result.recentDays[3].mark == .regular)
        #expect(result.recentDays[4].mark == .grace)
    }

    @Test func thirdMissedDayBreaksAndRefillsBank() {
        let result = status([entry(5, 2000), entry(1, 2000)])
        #expect(result.recentDays.map(\.mark)
                == [.beforeStart, .regular, .grace, .grace, .missed, .regular, .inProgress])
        #expect(result.current == 1)
        #expect(result.best == 1)
        #expect(result.graceBank == 2)
    }

    @Test func noGraceWithoutStreak() {
        let result = status([entry(3, 100), entry(1, 2000)])
        #expect(result.recentDays[3].mark == .missed)
        #expect(result.recentDays[4].mark == .missed)
        #expect(result.current == 1)
        #expect(result.graceBank == 2)
    }

    @Test func sevenRegularDaysEarnGrace() {
        // J-10 régulier, J-9 vide (grâce : réserve 1), J-8…J-1 réguliers.
        let entries = [entry(10, 2000)] + (1...8).map { entry($0, 2000) }
        let result = status(entries)
        #expect(result.current == 9)
        #expect(result.graceBank == 2)
    }

    @Test func graceBankCapsAtTwo() {
        let result = status((1...14).map { entry($0, 2000) })
        #expect(result.graceBank == 2)
        #expect(result.current == 14)
    }

    @Test func bestKeepsTheRecord() {
        // J-12…J-8 : 5 jours ; J-7, J-6 grâce ; J-5 rupture ; J-4, J-3 ; J-2, J-1 grâce.
        let entries = (8...12).map { entry($0, 2000) } + [entry(4, 2000), entry(3, 2000)]
        let result = status(entries)
        #expect(result.best == 5)
        #expect(result.current == 2)
    }

    @Test func pauseCoversMissedDays() {
        let result = status([entry(3, 2000)], pauses: [pause(2, 1)])
        #expect(result.current == 1)
        #expect(result.graceBank == 2)
        #expect(result.recentDays[4].mark == .paused)
        #expect(result.recentDays[5].mark == .paused)
    }

    @Test func regularDayDuringPauseCounts() {
        let result = status([entry(3, 2000), entry(2, 2000)], pauses: [pause(2, 1)])
        #expect(result.current == 2)
    }

    @Test func leaveDaysActAsPause() {
        let result = status([entry(4, 2000)], leave: key(3)...key(1))
        #expect(result.current == 1)
        #expect(result.graceBank == 2)
    }

    @Test func pausedToday() {
        let active = pause(0, -2)
        let result = status([entry(1, 2000)], pauses: [active])
        #expect(result.today == .paused)
        #expect(result.activePause == active)
        #expect(result.recentDays.last?.mark == .paused)
    }

    @Test func regularTodayDuringPauseIsRegular() {
        let result = status([], today: 1200, pauses: [pause(0, 0)])
        #expect(result.today == .regular)
        #expect(result.current == 1)
    }

    @Test func backfillRepairsADay() {
        #expect(status([entry(5, 2000), entry(1, 2000)]).current == 1)
        #expect(status([entry(5, 2000), entry(2, 1000), entry(1, 2000)]).current == 3)
    }

    @Test(arguments: [(3, 30), (10, 26)])
    func daylightSavingDays(month: Int, dayOfMonth: Int) {
        var paris = Calendar(identifier: .gregorian)
        paris.timeZone = TimeZone(identifier: "Europe/Paris") ?? .current
        let parisNow = paris.date(from: DateComponents(year: 2026, month: month, day: dayOfMonth, hour: 12))
            ?? .distantPast
        let entries = (1...3).map { ago in
            HistoryEntry(date: paris.date(byAdding: .day, value: -ago, to: parisNow) ?? parisNow,
                         amountMl: 2000, targetMl: 2000)
        }
        let result = StreakEngine.status(entries: entries, pauses: [], leave: nil, today: parisNow,
                                         todayAmountMl: 0, todayGoalMl: 2000, calendar: paris)
        #expect(result.current == 3)
        #expect(result.graceBank == 2)
    }

    @Test func threeYearsIsFast() {
        let entries = (1...1095).map { entry($0, 2000) }
        let clock = ContinuousClock()
        var result = StreakStatus.empty
        let elapsed = clock.measure { result = status(entries) }
        #expect(result.current == 1095)
        #expect(elapsed < .milliseconds(50))
    }
}
```

- [ ] **Step 2: Lancer et voir l'échec**

Run: TEST_ONE `StreakEngineTests`
Expected: erreur de compilation, `StreakEngine` introuvable.

- [ ] **Step 3: Implémentation**

`src/HydroBar/HydroBarCore/StreakEngine.swift` :

```swift
//
//  StreakEngine.swift
//  HydroBar
//
//  La série calme (spec 2026-12-13-gamification-serie-calme-design.md § 3).
//  Un jour est « régulier » dès 50 % de l'objectif qu'il avait. Deux jours de
//  grâce couvrent les absences, une pause ou des congés rendent un jour neutre.
//
//  Tout est dérivé du journal à chaque appel : aucun compteur stocké, donc
//  rien à réparer après une saisie rétroactive ou un doublon de synchro.
//  Pur : ni Date(), ni UserDefaults.
//

import Foundation

enum DayMark: String, Equatable {
    case regular, grace, paused, missed, inProgress
    /// Jour antérieur à la première prise du journal.
    case beforeStart
}

enum TodayStreakState: Equatable {
    case regular, inProgress, paused
}

struct StreakDay: Equatable {
    let dayKey: String
    let date: Date
    let mark: DayMark
}

struct StreakStatus: Equatable {
    /// Jours réguliers de la série en cours, aujourd'hui compris s'il est régulier.
    var current: Int
    var best: Int
    var totalRegularDays: Int
    /// Jours de grâce en réserve, de 0 à `StreakEngine.maxGrace`.
    var graceBank: Int
    var today: TodayStreakState
    /// Pause déclarée qui couvre aujourd'hui (les congés n'en sont pas une).
    var activePause: StreakPause?
    /// Les 7 derniers jours, du plus ancien à aujourd'hui.
    var recentDays: [StreakDay]

    static let empty = StreakStatus(current: 0, best: 0, totalRegularDays: 0,
                                    graceBank: StreakEngine.maxGrace, today: .inProgress,
                                    activePause: nil, recentDays: [])
}

enum StreakEngine {
    static let regularFraction = 0.5
    static let maxGrace = 2
    static let regularDaysPerGrace = 7
    static let recentDayCount = 7

    static func isRegular(amountMl: Double, goalMl: Double) -> Bool {
        goalMl > 0 && amountMl >= goalMl * regularFraction
    }

    /// - Parameters:
    ///   - entries: une entrée par jour ayant au moins une prise (`IntakeLog.dailyEntries`).
    ///   - leave: congés de `DayPlan` (clés incluses), traités comme une pause.
    ///   - todayAmountMl, todayGoalMl: la journée en cours, qui fait foi plutôt
    ///     que son entrée d'historique.
    static func status(entries: [HistoryEntry],
                       pauses: [StreakPause],
                       leave: ClosedRange<String>?,
                       today: Date,
                       todayAmountMl: Double,
                       todayGoalMl: Double,
                       calendar: Calendar) -> StreakStatus {
        let todayStart = calendar.startOfDay(for: today)
        let todayKey = IntakeLog.dayKey(for: today, calendar: calendar)
        var byKey: [String: HistoryEntry] = [:]
        for entry in entries {
            byKey[IntakeLog.dayKey(for: entry.date, calendar: calendar)] = entry
        }
        func isPaused(_ key: String) -> Bool {
            pauses.contains { $0.covers(key) } || (leave?.contains(key) ?? false)
        }
        let recentStart = calendar.date(byAdding: .day, value: -(recentDayCount - 1), to: todayStart) ?? todayStart

        var current = 0
        var best = 0
        var total = 0
        var bank = maxGrace
        var sinceGrant = 0
        var recentMarks: [String: DayMark] = [:]

        func countRegularDay() {
            current += 1
            total += 1
            best = max(best, current)
            sinceGrant += 1
            if sinceGrant == regularDaysPerGrace {
                sinceGrant = 0
                bank = min(maxGrace, bank + 1)
            }
        }

        if var day = entries.map({ calendar.startOfDay(for: $0.date) }).min() {
            while day < todayStart {
                let key = IntakeLog.dayKey(for: day, calendar: calendar)
                let mark: DayMark
                if let entry = byKey[key], isRegular(amountMl: entry.amountMl, goalMl: entry.targetMl) {
                    countRegularDay()
                    mark = .regular
                } else if isPaused(key) {
                    mark = .paused
                } else if current > 0 && bank > 0 {
                    bank -= 1
                    mark = .grace
                } else {
                    // Rupture, ou rien à protéger : nouveau départ, réserve pleine.
                    current = 0
                    bank = maxGrace
                    mark = .missed
                }
                if day >= recentStart { recentMarks[key] = mark }
                guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
                day = next
            }
        }

        let todayState: TodayStreakState
        if isRegular(amountMl: todayAmountMl, goalMl: todayGoalMl) {
            countRegularDay()
            todayState = .regular
        } else if isPaused(todayKey) {
            todayState = .paused
        } else {
            todayState = .inProgress
        }

        var recent: [StreakDay] = []
        for offset in stride(from: recentDayCount - 1, through: 1, by: -1) {
            guard let date = calendar.date(byAdding: .day, value: -offset, to: todayStart) else { continue }
            let key = IntakeLog.dayKey(for: date, calendar: calendar)
            recent.append(StreakDay(dayKey: key, date: date, mark: recentMarks[key] ?? .beforeStart))
        }
        let todayMark: DayMark
        switch todayState {
        case .regular: todayMark = .regular
        case .paused: todayMark = .paused
        case .inProgress: todayMark = .inProgress
        }
        recent.append(StreakDay(dayKey: todayKey, date: todayStart, mark: todayMark))

        return StreakStatus(current: current, best: best, totalRegularDays: total, graceBank: bank,
                            today: todayState,
                            activePause: pauses.first { $0.covers(todayKey) },
                            recentDays: recent)
    }
}
```

- [ ] **Step 4: Lancer les tests**

Run: TEST_ONE `StreakEngineTests`, puis GUARDS.
Expected: tout passe.

- [ ] **Step 5: Commit**

```bash
git add src/HydroBar/HydroBarCore/StreakEngine.swift src/HydroBar/HydroBarTests/StreakEngineTests.swift
git commit -m "Core : moteur de la série calme (jours réguliers, grâce, pause)"
```

---

### Task 3: Jalons (Core)

**Files:**
- Create: `src/HydroBar/HydroBarCore/Milestones.swift`
- Create: `src/HydroBar/HydroBarCore/MilestoneTracker.swift`
- Test: `src/HydroBar/HydroBarTests/MilestonesTests.swift`

**Interfaces:**
- Consumes: `HistoryEntry`.
- Produces:
  - `enum Milestone: String, CaseIterable, Codable, Comparable { case firstRing, days7, days30, days100, days365; var requiredDays: Int? }`
  - `enum Milestones { static func reached(best: Int, hasClosedRing: Bool) -> Set<Milestone>; static func hasClosedRing(entries: [HistoryEntry], todayAmountMl: Double, todayGoalMl: Double) -> Bool }`
  - `final class MilestoneTracker: ObservableObject { static let celebratedKey = "celebratedMilestones"; static let seededKey = "milestonesSeeded"; @Published private(set) var pending: Milestone?; init(defaults: UserDefaults = .standard); var celebrated: Set<Milestone>; func update(reached: Set<Milestone>, hasData: Bool); func markCelebrated(_:); func force(_:) }`

- [ ] **Step 1: Tests qui échouent**

`src/HydroBar/HydroBarTests/MilestonesTests.swift` :

```swift
//
//  MilestonesTests.swift
//  HydroBarTests
//

import Foundation
import Testing
@testable import HydroBar

struct MilestonesTests {
    func freshDefaults() -> UserDefaults {
        UserDefaults(suiteName: "MilestonesTests-\(UUID())") ?? .standard
    }

    @Test func reachedFromBest() {
        #expect(Milestones.reached(best: 6, hasClosedRing: false).isEmpty)
        #expect(Milestones.reached(best: 7, hasClosedRing: false) == [.days7])
        #expect(Milestones.reached(best: 120, hasClosedRing: true) == [.firstRing, .days7, .days30, .days100])
        #expect(Milestones.reached(best: 365, hasClosedRing: true) == Set(Milestone.allCases))
    }

    @Test func closedRing() {
        let entries = [HistoryEntry(date: .now, amountMl: 1999, targetMl: 2000)]
        #expect(!Milestones.hasClosedRing(entries: entries, todayAmountMl: 0, todayGoalMl: 2000))
        #expect(Milestones.hasClosedRing(entries: entries, todayAmountMl: 2000, todayGoalMl: 2000))
        #expect(Milestones.hasClosedRing(entries: [HistoryEntry(date: .now, amountMl: 2000, targetMl: 2000)],
                                         todayAmountMl: 0, todayGoalMl: 2000))
        #expect(!Milestones.hasClosedRing(entries: [], todayAmountMl: 0, todayGoalMl: 0))
    }

    @Test func orderFollowsDeclaration() {
        #expect(Milestone.firstRing < .days7)
        #expect(Milestone.days100 < .days365)
    }

    @Test func firstUpdateSeedsSilently() {
        let tracker = MilestoneTracker(defaults: freshDefaults())
        tracker.update(reached: [.firstRing, .days7, .days30], hasData: true)
        #expect(tracker.pending == nil)
        tracker.update(reached: [.firstRing, .days7, .days30, .days100], hasData: true)
        #expect(tracker.pending == .days100)
    }

    @Test func noSeedBeforeData() {
        let tracker = MilestoneTracker(defaults: freshDefaults())
        tracker.update(reached: [], hasData: false)
        // Le journal arrive : l'amorçage se fait maintenant, en silence.
        tracker.update(reached: [.days7], hasData: true)
        #expect(tracker.pending == nil)
    }

    @Test func newUserGetsFirstRing() {
        let tracker = MilestoneTracker(defaults: freshDefaults())
        tracker.update(reached: [], hasData: true)
        tracker.update(reached: [.firstRing], hasData: true)
        #expect(tracker.pending == .firstRing)
    }

    @Test func smallestPendingFirst() {
        let tracker = MilestoneTracker(defaults: freshDefaults())
        tracker.update(reached: [], hasData: true)
        tracker.update(reached: [.firstRing, .days7], hasData: true)
        #expect(tracker.pending == .firstRing)
        tracker.markCelebrated(.firstRing)
        #expect(tracker.pending == .days7)
        tracker.markCelebrated(.days7)
        #expect(tracker.pending == nil)
    }

    @Test func celebratedPersists() {
        let defaults = freshDefaults()
        let first = MilestoneTracker(defaults: defaults)
        first.update(reached: [], hasData: true)
        first.update(reached: [.days7], hasData: true)
        first.markCelebrated(.days7)
        let second = MilestoneTracker(defaults: defaults)
        second.update(reached: [.days7], hasData: true)
        #expect(second.pending == nil)
        #expect(second.celebrated == [.days7])
    }
}
```

- [ ] **Step 2: Lancer et voir l'échec**

Run: TEST_ONE `MilestonesTests`
Expected: erreur de compilation, `Milestone` introuvable.

- [ ] **Step 3: Implémentation**

`src/HydroBar/HydroBarCore/Milestones.swift` :

```swift
//
//  Milestones.swift
//  HydroBar
//
//  Jalons informatifs : le premier anneau fermé, puis 7, 30, 100 et 365 jours
//  réguliers (mesurés sur le record). Acquis pour toujours, jamais vendus,
//  jamais à collectionner. Pur.
//

import Foundation

enum Milestone: String, CaseIterable, Codable, Comparable {
    case firstRing, days7, days30, days100, days365

    /// Jours réguliers requis, `nil` pour le premier anneau.
    var requiredDays: Int? {
        switch self {
        case .firstRing: return nil
        case .days7: return 7
        case .days30: return 30
        case .days100: return 100
        case .days365: return 365
        }
    }

    static func < (lhs: Milestone, rhs: Milestone) -> Bool {
        (allCases.firstIndex(of: lhs) ?? 0) < (allCases.firstIndex(of: rhs) ?? 0)
    }
}

enum Milestones {
    static func reached(best: Int, hasClosedRing: Bool) -> Set<Milestone> {
        Set(Milestone.allCases.filter { milestone in
            if let days = milestone.requiredDays { return best >= days }
            return hasClosedRing
        })
    }

    /// Vrai si un jour du journal, ou aujourd'hui, a fermé l'anneau.
    static func hasClosedRing(entries: [HistoryEntry], todayAmountMl: Double, todayGoalMl: Double) -> Bool {
        (todayGoalMl > 0 && todayAmountMl >= todayGoalMl)
            || entries.contains { $0.targetMl > 0 && $0.amountMl >= $0.targetMl }
    }
}
```

`src/HydroBar/HydroBarCore/MilestoneTracker.swift` :

```swift
//
//  MilestoneTracker.swift
//  HydroBar
//
//  Quel jalon reste à célébrer sur cet appareil. « Célébré » est local et ne
//  se synchronise pas : le médaillon ne rejoue pas sur chaque appareil.
//
//  Au premier calcul avec des données, tout ce qui est déjà acquis est marqué
//  célébré sans rien jouer : un utilisateur ancien ne reçoit pas cinq
//  médaillons d'un coup en installant cette version.
//

import Combine
import Foundation

final class MilestoneTracker: ObservableObject {
    static let celebratedKey = "celebratedMilestones"
    static let seededKey = "milestonesSeeded"

    /// Le plus petit jalon acquis mais pas encore célébré.
    @Published private(set) var pending: Milestone?

    private let defaults: UserDefaults
    private var reached: Set<Milestone> = []

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var celebrated: Set<Milestone> {
        Set((defaults.stringArray(forKey: Self.celebratedKey) ?? []).compactMap(Milestone.init(rawValue:)))
    }

    /// - Parameter hasData: faux tant que le journal est vide ou pas encore
    ///   chargé ; l'amorçage silencieux attend d'avoir des données.
    func update(reached: Set<Milestone>, hasData: Bool) {
        self.reached = reached
        if !defaults.bool(forKey: Self.seededKey) {
            guard hasData else { return }
            save(reached)
            defaults.set(true, forKey: Self.seededKey)
        }
        refreshPending()
    }

    func markCelebrated(_ milestone: Milestone) {
        save(celebrated.union([milestone]))
        refreshPending()
    }

    /// Débogage et captures : présente un jalon sans condition.
    func force(_ milestone: Milestone) {
        pending = milestone
    }

    private func refreshPending() {
        let next = reached.subtracting(celebrated).min()
        if next != pending { pending = next }
    }

    private func save(_ milestones: Set<Milestone>) {
        defaults.set(milestones.map(\.rawValue).sorted(), forKey: Self.celebratedKey)
    }
}
```

- [ ] **Step 4: Lancer les tests**

Run: TEST_ONE `MilestonesTests`, puis GUARDS.
Expected: tout passe.

- [ ] **Step 5: Commit**

```bash
git add src/HydroBar/HydroBarCore/Milestones.swift src/HydroBar/HydroBarCore/MilestoneTracker.swift src/HydroBar/HydroBarTests/MilestonesTests.swift
git commit -m "Core : jalons de la série et suivi des célébrations"
```

---

### Task 4: Plafond de sécurité et Last Call sans chiffre (Core)

**Files:**
- Create: `src/HydroBar/HydroBarCore/IntakeSafety.swift`
- Modify: `src/HydroBar/HydroBarCore/ReminderContent.swift:87-91` (`lastCallBody`)
- Modify: `src/HydroBar/HydroBarTests/ReminderContentTests.swift:66` (assertion du Last Call, seul test existant modifié ici)
- Test: `src/HydroBar/HydroBarTests/IntakeSafetyTests.swift`

**Interfaces:**
- Consumes: `IntakeEvent` (`HydroBarCore/IntakeLog.swift`).
- Produces:
  - `enum SafetyNote: String, Equatable { case fastIntake, wellAboveGoal }`
  - `enum IntakeSafety { static let window: TimeInterval = 3_600; static let fastThresholdMl = 1_000.0; static let aboveGoalFactor = 1.5; static func note(todayEvents: [IntakeEvent], totalMl: Double, goalMl: Double, now: Date) -> SafetyNote? }`
  - `ReminderContent.lastCallBody(day:format:) -> String` : même signature, texte sans montant.

- [ ] **Step 1: Tests qui échouent**

`src/HydroBar/HydroBarTests/IntakeSafetyTests.swift` :

```swift
//
//  IntakeSafetyTests.swift
//  HydroBarTests
//

import Foundation
import Testing
@testable import HydroBar

struct IntakeSafetyTests {
    let now = Date(timeIntervalSinceReferenceDate: 800_000_000)

    func drink(_ minutesAgo: Double, _ amount: Double) -> IntakeEvent {
        IntakeEvent(date: now.addingTimeInterval(-minutesAgo * 60), amountMl: amount)
    }

    func note(_ events: [IntakeEvent], total: Double? = nil, goal: Double = 2000) -> SafetyNote? {
        IntakeSafety.note(todayEvents: events, totalMl: total ?? events.reduce(0) { $0 + $1.amountMl },
                          goalMl: goal, now: now)
    }

    @Test func exactlyOneLitreInAnHourIsFine() {
        #expect(note([drink(50, 500), drink(10, 500)]) == nil)
    }

    @Test func moreThanOneLitreInAnHour() {
        #expect(note([drink(50, 500), drink(10, 501)]) == .fastIntake)
    }

    @Test func windowSlides() {
        #expect(note([drink(61, 800), drink(5, 300)]) == nil)
    }

    @Test func wellAboveGoal() {
        #expect(note([], total: 3001) == .wellAboveGoal)
        #expect(note([], total: 3000) == nil)
    }

    @Test func fastWinsOverAboveGoal() {
        #expect(note([drink(5, 1100)], total: 3100) == .fastIntake)
    }

    @Test func aggregatesAreIgnored() {
        let aggregate = IntakeEvent(date: now.addingTimeInterval(-60), amountMl: 1500, isAggregate: true)
        #expect(note([aggregate]) == nil)
    }

    @Test func zeroGoalNeverAboveGoal() {
        #expect(note([], total: 5000, goal: 0) == nil)
    }
}
```

Dans `src/HydroBar/HydroBarTests/ReminderContentTests.swift`, remplacer la ligne 66 :

```swift
    #expect(ReminderContent.lastCallBody(day: day(current: 1500), format: ml).contains("500 ml"))
```

par :

```swift
    // Le Last Call ne chiffre plus le retard : il ne pousse pas au rattrapage du soir.
    #expect(!ReminderContent.lastCallBody(day: day(current: 1500), format: ml).contains("500"))
```

- [ ] **Step 2: Lancer et voir l'échec**

Run: TEST_ONE `IntakeSafetyTests`, puis TEST_ONE `ReminderContentTests`
Expected : une erreur de compilation (`IntakeSafety` introuvable), puis l'échec de l'assertion du Last Call.

- [ ] **Step 3: Implémentation**

`src/HydroBar/HydroBarCore/IntakeSafety.swift` :

```swift
//
//  IntakeSafety.swift
//  HydroBar
//
//  Le plafond de sécurité (spec § 6). Boire trop vite ou bien au-delà de
//  l'objectif n'est jamais célébré : une note calme rappelle de boire selon
//  sa soif. Les seuils sont des valeurs de départ, à faire valider par un
//  clinicien. Pur.
//

import Foundation

enum SafetyNote: String, Equatable {
    /// Plus d'un litre sur les 60 dernières minutes.
    case fastIntake
    /// Plus de 150 % de l'objectif du jour.
    case wellAboveGoal
}

enum IntakeSafety {
    static let window: TimeInterval = 3_600
    static let fastThresholdMl = 1_000.0
    static let aboveGoalFactor = 1.5

    static func note(todayEvents: [IntakeEvent], totalMl: Double, goalMl: Double, now: Date) -> SafetyNote? {
        let recent = todayEvents
            .filter { !$0.isAggregate && $0.date > now.addingTimeInterval(-window) && $0.date <= now }
            .reduce(0) { $0 + $1.amountMl }
        if recent > fastThresholdMl { return .fastIntake }
        if goalMl > 0 && totalMl > goalMl * aboveGoalFactor { return .wellAboveGoal }
        return nil
    }
}
```

Dans `src/HydroBar/HydroBarCore/ReminderContent.swift`, remplacer `lastCallBody` :

```swift
    /// Le dernier appel ne chiffre plus ce qui reste : à une heure de la fin
    /// de journée, un montant pousserait à boire d'un trait (spec § 6).
    /// La signature reste pour les appelants existants.
    static func lastCallBody(day: Day, format: (Double) -> String) -> String {
        String(localized: "A glass before the day ends? Let thirst guide you.",
               comment: "Last call notification body, deliberately without an amount")
    }
```

- [ ] **Step 4: Lancer les tests**

Run: TEST_ONE `IntakeSafetyTests`, TEST_ONE `ReminderContentTests`, TEST_ONE `ReminderScheduleTests`, puis GUARDS et LINT.
Expected : tout passe. Si SwiftLint signale des paramètres inutilisés, les renommer en `_ day: Day` est interdit, car cela changerait l'appel : ajouter à la place `_ = (day, format)` en première ligne.

- [ ] **Step 5: Commit**

```bash
git add src/HydroBar/HydroBarCore/IntakeSafety.swift src/HydroBar/HydroBarCore/ReminderContent.swift src/HydroBar/HydroBarTests/IntakeSafetyTests.swift src/HydroBar/HydroBarTests/ReminderContentTests.swift
git commit -m "Core : note de sécurité et Last Call sans montant"
```

---

### Task 5: La série dans l'instantané du widget

**Files:**
- Modify: `src/HydroBar/HydroBarCore/AppGroupStore.swift:109-155` (`HydrationSnapshot`)
- Test: `src/HydroBar/HydroBarTests/UpdateAndWidgetTests.swift` (ajout en fin de fichier)

**Interfaces:**
- Produces:
  - `struct StreakSnapshot: Codable, Equatable { let current: Int; let todayRegular: Bool; let paused: Bool }`
  - `HydrationSnapshot.streak: StreakSnapshot?` (var, défaut `nil`, dernier paramètre de l'init memberwise)
  - `asOf(_:)` : passé minuit, garde `current` et `paused`, et remet `todayRegular` à `false`.

- [ ] **Step 1: Tests qui échouent**

Ajouter à la fin de `src/HydroBar/HydroBarTests/UpdateAndWidgetTests.swift`, en réutilisant le calendrier `utc` du fichier :

```swift
@Test func snapshotWithoutStreakStillDecodes() throws {
    let encoded = try JSONEncoder().encode(HydrationSnapshot(currentMl: 500, targetMl: 2000, unit: "ml",
                                                             lastUpdated: Date(timeIntervalSinceReferenceDate: 0),
                                                             weekHistory: []))
    var object = try #require(try JSONSerialization.jsonObject(with: encoded) as? [String: Any])
    object.removeValue(forKey: "streak")
    let legacy = try JSONSerialization.data(withJSONObject: object)
    #expect(try JSONDecoder().decode(HydrationSnapshot.self, from: legacy).streak == nil)
}

@Test func streakCrossesMidnightWithoutTodayFlag() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
    let evening = calendar.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 21)) ?? .distantPast
    let morning = calendar.date(byAdding: .hour, value: 10, to: evening) ?? evening
    let snapshot = HydrationSnapshot(currentMl: 1200, targetMl: 2000, unit: "ml", lastUpdated: evening,
                                     weekHistory: [],
                                     streak: StreakSnapshot(current: 5, todayRegular: true, paused: false))
    #expect(snapshot.asOf(morning, calendar: calendar).streak
            == StreakSnapshot(current: 5, todayRegular: false, paused: false))
    #expect(snapshot.asOf(evening, calendar: calendar).streak?.todayRegular == true)
}
```

Si le fichier déclare déjà un `utc` ou une fonction du même nom au niveau fichier, renommer les fonctions de test et garder les assertions.

- [ ] **Step 2: Lancer et voir l'échec**

Run: TEST_ONE `UpdateAndWidgetTests`
Expected: erreur de compilation, `StreakSnapshot` introuvable.

- [ ] **Step 3: Implémentation**

Dans `src/HydroBar/HydroBarCore/AppGroupStore.swift` :

1. Juste avant `struct HydrationSnapshot`, ajouter :

```swift
/// La série telle que le widget l'affiche. Absente quand l'utilisateur a
/// masqué la série, ou qu'il n'y a rien à montrer.
struct StreakSnapshot: Codable, Equatable {
    let current: Int
    let todayRegular: Bool
    let paused: Bool
}
```

2. Dans `HydrationSnapshot`, sous `var presetsMl: [Double]?`, ajouter :

```swift
    /// Série calme. Optionnelle : les instantanés plus anciens n'en ont pas.
    var streak: StreakSnapshot? = nil
```

3. Dans `asOf(_:calendar:)`, passer la série au nouvel instantané :

```swift
        return HydrationSnapshot(
            currentMl: 0,
            targetMl: targetMl,
            unit: unit,
            lastUpdated: lastUpdated,
            weekHistory: weekHistory,
            presetsMl: presetsMl,
            // Hier régulier reste dans la série ; aujourd'hui recommence en cours.
            streak: streak.map { StreakSnapshot(current: $0.current, todayRegular: false, paused: $0.paused) }
        )
```

- [ ] **Step 4: Lancer les tests et les builds**

Run: TEST_ONE `UpdateAndWidgetTests`, puis BUILD_IOS (les deux widgets compilent `AppGroupStore.swift`).
Expected: tout passe, BUILD SUCCEEDED.

- [ ] **Step 5: Commit**

```bash
git add src/HydroBar/HydroBarCore/AppGroupStore.swift src/HydroBar/HydroBarTests/UpdateAndWidgetTests.swift
git commit -m "Widget : la série dans l'instantané partagé"
```

---

### Task 6: Le manager publie la série

**Files:**
- Create: `src/HydroBar/HydroBarShared/HydrationManager+Streak.swift`
- Modify: `src/HydroBar/HydroBarShared/HydrationManager.swift` (propriétés stockées, `refreshDerivedState`, `goalDidChange`, notifications, `addPastDrink`, `currentStreak`, `writeWidgetSnapshot`, et `syncToAppGroup` passé de `private` à interne)
- Modify: `src/HydroBar/HydroBarCore/HydrationStats.swift:35-60` (supprimer `streak(history:today:calendar:)`)
- Modify: `src/HydroBar/HydroBarTests/HydrationStatsTests.swift:36-76` (supprimer les tests de `HydrationStats.streak`, remplacés par `StreakEngineTests`)

**Interfaces:**
- Consumes: Tasks 1 à 5.
- Produces (sur `HydrationManager`) :
  - `@Published var streakStatus: StreakStatus` ;
  - `let milestones: MilestoneTracker` ;
  - `@AppStorage("showStreak") var showStreak: Bool` (défaut `true`) ;
  - `func setShowStreak(_ visible: Bool)` ;
  - `func refreshStreak(now: Date = Date())` ;
  - `@discardableResult func declarePause(reason: StreakPause.Reason, start: StreakPauses.Start, days: Int) -> Bool` ;
  - `func resumeStreak()` ;
  - `var streakSnapshot: StreakSnapshot?` ;
  - `var safetyNote: SafetyNote?` et `func dismissSafetyNote()` ;
  - `var currentStreak: Int`, qui vaut désormais `streakStatus.current`.

- [ ] **Step 1: Supprimer l'ancienne série**

1. Supprimer `HydrationStats.streak(history:today:calendar:)` et son commentaire de documentation (`HydrationStats.swift`, lignes 35 à 60 environ). Garder `entry(on:in:calendar:)`, que d'autres fonctions utilisent.
2. Supprimer de `HydrationStatsTests.swift` les tests qui appellent `HydrationStats.streak` (lignes 36 à 76 environ), et rien d'autre.

- [ ] **Step 2: Propriétés stockées dans `HydrationManager.swift`**

Juste sous la déclaration de `historyEntries` (`@Published private(set) var historyEntries`), ajouter :

```swift
    /// La série calme, dérivée du journal (cf. HydrationManager+Streak.swift).
    @Published var streakStatus: StreakStatus = .empty

    /// Jalons à célébrer sur cet appareil.
    let milestones = MilestoneTracker()

    /// Masquer la série ne supprime rien : le calcul continue en silence.
    @AppStorage("showStreak") var showStreak: Bool = true {
        willSet { objectWillChange.send() }
    }
```

- [ ] **Step 3: Recalculer**

Dans `refreshDerivedState()`, ajouter en dernière ligne :

```swift
        refreshStreak()
```

À la fin de `goalDidChange()`, ajouter aussi `refreshStreak()`, si `goalDidChange` ne passe pas déjà par `refreshDerivedState()`. Le statut dépend de l'objectif du jour.

Remplacer :

```swift
    /// Jours consécutifs où l'objectif est atteint (cf. `HydrationStats.streak`).
    var currentStreak: Int {
        HydrationStats.streak(history: historyEntries, today: todayForStats)
    }
```

par :

```swift
    /// Jours réguliers d'affilée : la série calme (cf. `StreakEngine`).
    var currentStreak: Int {
        streakStatus.current
    }
```

- [ ] **Step 4: Notifications, saisie rétroactive, widget**

- **`sendWeeklySummaryIfDue` :** `if currentStreak > 1 {` devient `if showStreak && currentStreak > 1 {`.
- **`celebrateIfGoalJustReached` :** `let streak = currentStreak` devient `let streak = showStreak ? currentStreak : 0`.
- **`addPastDrink` :** `journal.addPast(amountMl: amount, at: date, goalMl: targetMl)` devient `journal.addPast(amountMl: amount, at: date, goalMl: plannedGoal(on: date))`. Un jour passé se juge contre l'objectif prévu ce jour-là.
- **`writeWidgetSnapshot` :** ajouter `streak: streakSnapshot` comme dernier argument de `HydrationSnapshot(…)`.
- **`syncToAppGroup` :** passer `private func syncToAppGroup()` à `func syncToAppGroup()`, pour l'extension.

- [ ] **Step 5: L'extension**

`src/HydroBar/HydroBarShared/HydrationManager+Streak.swift` :

```swift
//
//  HydrationManager+Streak.swift
//  HydroBar
//
//  La série calme côté app : recalcul, pauses, jalons, instantané du widget
//  et note de sécurité. La logique vit dans Core (StreakEngine, StreakPauses,
//  Milestones, IntakeSafety) ; ce fichier ne fait que la brancher.
//

import Foundation

extension HydrationManager {
    static let safetyDismissedKey = "safetyNoteDismissedDay"

    var streakPauses: [StreakPause] {
        StreakPauseStore().load()
    }

    /// Recalcule la série et les jalons. Appelée par `refreshDerivedState()`.
    func refreshStreak(now: Date = Date()) {
        let calendar = Calendar.current
        let plan = dayPlan
        var leave: ClosedRange<String>?
        if plan.enabled, let start = plan.leaveStart, let end = plan.leaveEnd, start <= end {
            leave = start...end
        }
        let status = StreakEngine.status(entries: historyEntries, pauses: streakPauses, leave: leave,
                                         today: now, todayAmountMl: currentMl, todayGoalMl: targetMl,
                                         calendar: calendar)
        if status != streakStatus { streakStatus = status }
        let ring = Milestones.hasClosedRing(entries: historyEntries, todayAmountMl: currentMl,
                                            todayGoalMl: targetMl)
        milestones.update(reached: Milestones.reached(best: status.best, hasClosedRing: ring),
                          hasData: !historyEntries.isEmpty || currentMl > 0)
    }

    func setShowStreak(_ visible: Bool) {
        showStreak = visible
        syncToAppGroup()
    }

    @discardableResult
    func declarePause(reason: StreakPause.Reason, start: StreakPauses.Start, days: Int) -> Bool {
        let store = StreakPauseStore()
        switch StreakPauses.declare(reason: reason, start: start, days: days, existing: store.load(),
                                    today: Date(), calendar: .current) {
        case .success(let pauses):
            store.save(pauses)
            refreshStreak()
            syncToAppGroup()
            return true
        case .failure:
            return false
        }
    }

    func resumeStreak() {
        let store = StreakPauseStore()
        store.save(StreakPauses.resume(store.load(), today: Date(), calendar: .current))
        refreshStreak()
        syncToAppGroup()
    }

    /// Ce que le widget affiche ; `nil` si la série est masquée ou vide.
    var streakSnapshot: StreakSnapshot? {
        guard showStreak, streakStatus.current > 0 || streakStatus.today == .paused else { return nil }
        return StreakSnapshot(current: streakStatus.current,
                              todayRegular: streakStatus.today == .regular,
                              paused: streakStatus.today == .paused)
    }

    // MARK: - Plafond de sécurité

    /// Note calme du jour, sauf si l'utilisateur l'a fermée aujourd'hui.
    var safetyNote: SafetyNote? {
        let key = IntakeLog.dayKey(for: Date(), calendar: .current)
        guard UserDefaults.standard.string(forKey: Self.safetyDismissedKey) != key else { return nil }
        return IntakeSafety.note(todayEvents: todayEvents, totalMl: currentMl, goalMl: targetMl, now: Date())
    }

    func dismissSafetyNote() {
        objectWillChange.send()
        UserDefaults.standard.set(IntakeLog.dayKey(for: Date(), calendar: .current),
                                  forKey: Self.safetyDismissedKey)
    }
}
```

Points à vérifier en codant :
- **Chargement du journal.** S'assurer qu'il a lieu avant le premier `refreshDerivedState()` utile, ou que ce premier appel se fait avec `historyEntries` vide. Dans ce dernier cas, `hasData` vaut faux et l'amorçage attend : c'est voulu.
- **Passage de minuit.** Si le manager a un chemin de changement de jour qui ne passe pas par `refreshDerivedState()` (`rollOverIfNewDay`), y appeler `refreshStreak()`.
- **Longueur du fichier.** `HydrationManager.swift` doit rester sous 1 400 lignes. Vérifier avec LINT.

- [ ] **Step 6: Vérifier**

Run: TEST, puis GUARDS, BUILD_IOS, BUILD_APPSTORE et LINT.
Expected : TEST SUCCEEDED, et le nombre de tests baisse seulement des tests `HydrationStats.streak` supprimés (les nouveaux suites des Tasks 1 à 5 compensent). Les builds réussissent, sans erreur de lint.

- [ ] **Step 7: Commit**

```bash
git add src/HydroBar/HydroBarShared src/HydroBar/HydroBarCore/HydrationStats.swift src/HydroBar/HydroBarTests/HydrationStatsTests.swift
git commit -m "Partagé : le manager publie la série calme, les jalons et la note de sécurité"
```

---

### Task 7: Textes partagés, médaillon et statistiques

**Files:**
- Create: `src/HydroBar/HydroBarUI/StreakText.swift`
- Create: `src/HydroBar/HydroBarUI/MilestoneBadge.swift`
- Create: `src/HydroBar/HydroBarUI/StreakKPIs.swift`
- Modify: `src/HydroBar/HydroBarUI/StatisticsView.swift:68-70,113-161` (le bloc « Section Streak » et la propriété `streak`)
- Modify: `src/HydroBar/HydroBarUI/YearAndMonthViews.swift:79` (`streak:` du bilan mensuel)

**Interfaces:**
- Consumes: `StreakStatus`, `Milestone`, `SafetyNote`, `StreakPause.Reason`, `StreakPauses.date(fromDayKey:calendar:)`, `HydrationManager.streakStatus`, `showStreak`, `resumeStreak()`, `KPICardView(title:value:unit:icon:)` et `StatsSection` (`HydroBarUI/StatsComponents.swift`).
- Produces:
  - `enum StreakText { static func summary(_ status: StreakStatus) -> String; static func accessibility(_ status: StreakStatus) -> String; static func pausedUntil(_ pause: StreakPause) -> String }`
  - `extension Milestone { var badgeText: String; var title: String; var subtitle: String }`
  - `extension SafetyNote { var title: String; var message: String }`
  - `extension StreakPause.Reason { var title: String }`
  - `struct MilestoneBadge: View { init(milestone: Milestone, earned: Bool = true, size: CGFloat = 72) }`
  - `struct StreakKPIs: View { init(manager: HydrationManager) }`

- [ ] **Step 1: `StreakText.swift`**

```swift
//
//  StreakText.swift
//  HydroBar
//
//  Les textes de la série calme, partagés par l'iPhone, le Mac et les
//  statistiques. Jamais de « série perdue » : un écart s'efface sans bruit.
//

import Foundation

enum StreakText {
    /// « 12 jours réguliers », « En pause jusqu'au 20 déc. » ou l'invitation du premier jour.
    static func summary(_ status: StreakStatus) -> String {
        if status.today == .paused {
            if let pause = status.activePause { return pausedUntil(pause) }
            return String(localized: "Streak paused", comment: "Streak chip during days off")
        }
        if status.current == 0 {
            return String(localized: "First regular day at 50%",
                          comment: "Streak chip when no streak is running yet")
        }
        return String(localized: "\(status.current) regular days",
                      comment: "Streak length; a regular day reaches half of the goal")
    }

    static func pausedUntil(_ pause: StreakPause) -> String {
        let end = StreakPauses.date(fromDayKey: pause.endDay, calendar: .current) ?? Date()
        return String(localized: "Paused until \(end.formatted(.dateTime.day().month(.abbreviated)))",
                      comment: "Streak chip during a declared pause; the argument is a short date")
    }

    /// Libellé VoiceOver de la puce : la série, puis l'état du jour.
    static func accessibility(_ status: StreakStatus) -> String {
        let today: String
        switch status.today {
        case .regular:
            today = String(localized: "Today is a regular day.", comment: "VoiceOver streak state")
        case .inProgress:
            today = String(localized: "Today is in progress.", comment: "VoiceOver streak state")
        case .paused:
            today = String(localized: "Streak paused.", comment: "VoiceOver streak state")
        }
        return String(localized: "Streak: \(summary(status)). \(today)",
                      comment: "VoiceOver label of the streak chip")
    }
}

extension Milestone {
    var badgeText: String {
        switch self {
        case .firstRing: return "1"
        case .days7: return "7"
        case .days30: return "30"
        case .days100: return "100"
        case .days365: return "365"
        }
    }

    var title: String {
        guard let days = requiredDays else {
            return String(localized: "First closed ring", comment: "Milestone title")
        }
        return String(localized: "\(days) regular days",
                      comment: "Streak length; a regular day reaches half of the goal")
    }

    var subtitle: String {
        switch self {
        case .firstRing:
            return String(localized: "The first time your ring closes.", comment: "Milestone subtitle")
        case .days7:
            return String(localized: "A week of water.", comment: "Milestone subtitle, 7 days")
        case .days30:
            return String(localized: "A month of regularity.", comment: "Milestone subtitle, 30 days")
        case .days100:
            return String(localized: "A hundred days, without forcing it.", comment: "Milestone subtitle, 100 days")
        case .days365:
            return String(localized: "A year of water.", comment: "Milestone subtitle, 365 days")
        }
    }
}

extension SafetyNote {
    var title: String {
        switch self {
        case .fastIntake:
            return String(localized: "Take it easy", comment: "Safety note title after drinking fast")
        case .wellAboveGoal:
            return String(localized: "Goal well passed", comment: "Safety note title above 150% of the goal")
        }
    }

    var message: String {
        switch self {
        case .fastIntake:
            return String(localized: "Over a litre in an hour. No need to rush: drink as thirst guides you, spread over the day.",
                          comment: "Safety note after more than 1 L in 60 minutes")
        case .wellAboveGoal:
            return String(localized: "You're past one and a half times your goal. No need to go further today unless you're thirsty.",
                          comment: "Safety note above 150% of the daily goal")
        }
    }
}

extension StreakPause.Reason {
    var title: String {
        switch self {
        case .sick: return String(localized: "Sick", comment: "Streak pause reason")
        case .travel: return String(localized: "Travelling", comment: "Streak pause reason")
        case .rest: return String(localized: "Rest", comment: "Streak pause reason")
        }
    }
}
```

- [ ] **Step 2: `MilestoneBadge.swift`**

```swift
//
//  MilestoneBadge.swift
//  HydroBar
//
//  Le médaillon d'un jalon : un disque d'eau clair, liseré de verre, chiffre
//  gravé en bleu nuit (pas de texte blanc sur le bleu d'eau). Partagé par
//  l'iPhone et le Mac.
//

import SwiftUI

struct MilestoneBadge: View {
    let milestone: Milestone
    var earned = true
    var size: CGFloat = 72

    /// #9be3ff → #64d2ff, et un chiffre #062042 pour le contraste.
    private static let top = Color(red: 0.61, green: 0.89, blue: 1.0)
    private static let bottom = Color(red: 0.39, green: 0.82, blue: 1.0)
    private static let ink = Color(red: 0.02, green: 0.13, blue: 0.26)

    var body: some View {
        ZStack {
            Circle()
                .fill(earned
                      ? AnyShapeStyle(LinearGradient(colors: [Self.top, Self.bottom], startPoint: .top, endPoint: .bottom))
                      : AnyShapeStyle(Color.white.opacity(0.06)))
            Circle()
                .strokeBorder(Color.white.opacity(earned ? 0.55 : 0.14), lineWidth: max(1, size / 60))
            Circle()
                .inset(by: size * 0.12)
                .strokeBorder((earned ? Self.ink : Color.white).opacity(earned ? 0.14 : 0.06), lineWidth: 1)
            Text(verbatim: milestone.badgeText)
                .font(numeralFont)
                .monospacedDigit()
                .foregroundStyle(earned ? Self.ink : Color.white.opacity(0.4))
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: milestone.title))
        .accessibilityValue(earned
                            ? Text("Earned", comment: "VoiceOver value of an earned milestone")
                            : Text("Not yet", comment: "VoiceOver value of a milestone not reached yet"))
    }

    private var numeralFont: Font {
        let scale: CGFloat = milestone.badgeText.count >= 3 ? 0.3 : 0.4
        #if os(iOS)
        return BrandFonts.display(size * scale, weight: .heavy, relativeTo: .largeTitle)
        #else
        return .system(size: size * scale, weight: .heavy, design: .rounded)
        #endif
    }
}
```

- [ ] **Step 3: `StreakKPIs.swift`**

Avant d'écrire la vue, lire `StatsHeaderView` (dans `StatisticsView.swift` ou `StatsComponents.swift`) pour reprendre exactement l'espacement et la grille de ses `KPICardView`.

```swift
//
//  StreakKPIs.swift
//  HydroBar
//
//  La série dans les statistiques : série, record, total, réserve de grâce,
//  et la pause en cours avec « Reprendre maintenant ». Remplace l'ancien
//  « Current streak 🔥 / You're unstoppable! ».
//

import SwiftUI

struct StreakKPIs: View {
    @ObservedObject var manager: HydrationManager

    private var status: StreakStatus { manager.streakStatus }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                KPICardView(title: String(localized: "Streak", comment: "Statistics KPI: current streak"),
                            value: "\(status.current)",
                            unit: String(localized: "days", comment: "Unit after a day count"),
                            icon: "drop.fill")
                KPICardView(title: String(localized: "Record", comment: "Statistics KPI: best streak"),
                            value: "\(status.best)",
                            unit: String(localized: "days", comment: "Unit after a day count"),
                            icon: "rosette")
                KPICardView(title: String(localized: "Regular days", comment: "Statistics KPI: total regular days"),
                            value: "\(status.totalRegularDays)",
                            unit: String(localized: "total", comment: "Unit after a cumulative count"),
                            icon: "calendar")
            }
            Text(String(localized: "Grace days: \(status.graceBank) of \(StreakEngine.maxGrace)",
                        comment: "Grace days left in reserve"))
                .font(captionFont)
                .foregroundStyle(.secondary)
            if let pause = status.activePause {
                HStack {
                    Text(verbatim: StreakText.pausedUntil(pause))
                        .font(captionFont)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(String(localized: "Resume now", comment: "Ends the streak pause today")) {
                        manager.resumeStreak()
                    }
                    .font(captionFont)
                }
            }
        }
    }

    private var captionFont: Font {
        #if os(iOS)
        StatsFont.caption
        #else
        Theme.Font.caption
        #endif
    }
}
```

Si `Theme.Font.caption` n'existe pas sur Mac, prendre la police de légende que `StatisticsView` utilise déjà dans sa branche `#else` (par exemple `Theme.Font.captionMedium`).

- [ ] **Step 4: Brancher dans les statistiques**

Dans `StatisticsView.swift` :
1. Supprimer la propriété `private var streak: Int { manager.currentStreak }`.
2. Remplacer tout le bloc commençant par `// Section Streak (mise en valeur)` (le `VStack(spacing: 4) { … }` et ses modificateurs `#if os(iOS) … #endif`) par :

```swift
            // Section Série calme (jours réguliers)
            if manager.showStreak {
                StatsSection(Text("Streak", comment: "Statistics section title for the regular-days streak")) {
                    StreakKPIs(manager: manager)
                }
            }
```

Dans `YearAndMonthViews.swift:79`, `streak: manager.currentStreak` devient `streak: manager.showStreak ? manager.currentStreak : 0`.

- [ ] **Step 5: Vérifier**

Run: BUILD_IOS, BUILD_APPSTORE, TEST, LINT.
Expected : les builds réussissent et les tests passent.

- [ ] **Step 6: Commit**

```bash
git add src/HydroBar/HydroBarUI
git commit -m "Partagé : textes de la série, médaillon et KPI des statistiques"
```

---

### Task 8: iPhone, la puce et la feuille Série

**Files:**
- Create: `src/HydroBar/HydroBariOS/StreakChip.swift`
- Create: `src/HydroBar/HydroBariOS/StreakSheet.swift`
- Create: `src/HydroBar/HydroBariOS/PauseForm.swift`
- Create: `src/HydroBar/HydroBariOS/StreakSettingsForm.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift` (puce dans `pane`, feuille)
- Modify: `src/HydroBar/HydroBariOS/HydroBariOSApp.swift` (`-HBScreen streak`)
- Modify: `src/HydroBar/HydroBariOS/SettingsSheet.swift:40-53` (entrée « Streak »)
- Modify: `src/HydroBar/HydroBariOS/HydrationSettingsForm.swift` (note médicale sous l'objectif)

**Interfaces:**
- Consumes: Task 6 (`streakStatus`, `showStreak`, `setShowStreak`, `declarePause`, `resumeStreak`, `milestones`), Task 7 (`StreakText`, `MilestoneBadge`, `Milestone.title`, `StreakPause.Reason.title`). Brand : `Brand.*`, `BrandFonts.display/text`, `.glassPane(_:cornerRadius:)`, `PressableStyle`, `WallpaperView`.
- Produces:
  - `struct StreakChip: View { init(status: StreakStatus, action: @escaping () -> Void) }`
  - `struct StreakSheet: View { init(manager: HydrationManager) }`
  - `struct StreakDayDot: View { let mark: DayMark }`
  - `struct PauseForm: View { init(manager: HydrationManager) }`
  - `struct StreakSettingsForm: View { init(manager: HydrationManager) }`
  - `InitialSheet.streak`

- [ ] **Step 1: `StreakChip.swift`**

```swift
//
//  StreakChip.swift
//  HydroBariOS
//
//  La puce de série sous la légende d'Aujourd'hui (spec § 7.1). Bleu d'eau,
//  jamais de rouge ni de « série perdue ». Le passage à 50 % est un palier
//  discret : la goutte se remplit, le chiffre roule, un tic haptique léger.
//

import SwiftUI

struct StreakChip: View {
    let status: StreakStatus
    let action: () -> Void

    private var isRegular: Bool { status.today == .regular }

    private var symbol: String {
        switch status.today {
        case .regular: return "drop.fill"
        case .inProgress: return "drop"
        case .paused: return "pause.circle"
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isRegular ? Brand.waterLight : Brand.labelOnDark2)
                    .contentTransition(.symbolEffect(.replace))
                Text(verbatim: StreakText.summary(status))
                    .font(BrandFonts.text(14, weight: .medium, relativeTo: .subheadline))
                    .monospacedDigit()
                    .foregroundStyle(Brand.labelOnDark)
                    .contentTransition(.numericText(value: Double(status.current)))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Capsule().fill(Brand.glassControl))
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
        }
        .buttonStyle(PressableStyle())
        .animation(Brand.uiCurve(0.4), value: status.current)
        .sensoryFeedback(.impact(weight: .light), trigger: isRegular) { old, new in !old && new }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: StreakText.accessibility(status)))
        .accessibilityHint(Text("Shows your streak details", comment: "VoiceOver hint of the streak chip"))
        .accessibilityAddTraits(.isButton)
    }
}
```

Note : `.animation(Brand.uiCurve(0.4), value:)` doit être `nil` sous Réduire les animations. Lire `@Environment(\.accessibilityReduceMotion)` et passer `reduceMotion ? nil : Brand.uiCurve(0.4)`.

- [ ] **Step 2: `PauseForm.swift`**

```swift
//
//  PauseForm.swift
//  HydroBariOS
//
//  Mettre la série en pause : malade, en voyage, repos. De 1 à 90 jours, à
//  partir d'aujourd'hui ou d'hier (pour rattraper un jour manqué). Gratuit,
//  illimité.
//

import SwiftUI

struct PauseForm: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) private var dismiss
    @State private var reason: StreakPause.Reason = .rest
    @State private var start: StreakPauses.Start = .today
    @State private var days = 3
    @State private var failed = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(selection: $reason) {
                        ForEach(StreakPause.Reason.allCases, id: \.self) { reason in
                            Text(verbatim: reason.title).tag(reason)
                        }
                    } label: {
                        Text("Reason", comment: "Streak pause form: reason picker")
                    }
                    Picker(selection: $start) {
                        Text("Today", comment: "Streak pause starts today").tag(StreakPauses.Start.today)
                        Text("Yesterday", comment: "Streak pause starts yesterday").tag(StreakPauses.Start.yesterday)
                    } label: {
                        Text("Starting", comment: "Streak pause form: start day")
                    }
                    Stepper(value: $days, in: 1...StreakPauses.maxDays) {
                        Text("\(days) days", comment: "Streak pause length")
                    }
                } footer: {
                    Text("Your streak waits for you. A regular day during the pause still counts.",
                         comment: "Streak pause form explanation")
                }
                if failed {
                    Text("A pause already covers these days.", comment: "Streak pause overlap error")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(Text("Pause streak", comment: "Streak pause form title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel", comment: "Cancel button")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Pause", comment: "Confirms the streak pause")) {
                        if manager.declarePause(reason: reason, start: start, days: days) {
                            dismiss()
                        } else {
                            failed = true
                        }
                    }
                }
            }
        }
    }
}
```

- [ ] **Step 3: `StreakSheet.swift`**

Avant d'écrire, lire `TodayLogSheet.swift` et `StatisticsSheet.swift`. Reprendre exactement leur conteneur : `NavigationStack`, fond `WallpaperView`, bouton Terminé, `.preferredColorScheme(.dark)` et detents. Le contenu ci-dessous va dans ce conteneur.

```swift
//
//  StreakSheet.swift
//  HydroBariOS
//
//  Le détail de la série (spec § 7.2) : le chiffre, les 7 derniers jours,
//  record / total / grâce, l'explication, la pause et les médaillons.
//  Ni barre de progression ni compte à rebours vers le prochain jalon.
//

import SwiftUI

struct StreakSheet: View {
    @ObservedObject var manager: HydrationManager
    @ObservedObject private var milestones: MilestoneTracker
    @State private var showsPauseForm = false

    init(manager: HydrationManager) {
        self.manager = manager
        self.milestones = manager.milestones
    }

    private var status: StreakStatus { manager.streakStatus }

    // Le conteneur (NavigationStack, fond, Terminé) reprend TodayLogSheet.
    var content: some View {
        ScrollView {
            VStack(spacing: 18) {
                hero
                week
                figures
                explanation
                pauseControl
                milestoneGrid
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .sheet(isPresented: $showsPauseForm) { PauseForm(manager: manager) }
    }

    private var hero: some View {
        VStack(spacing: 2) {
            Text(status.current, format: .number)
                .font(BrandFonts.display(64, weight: .heavy, relativeTo: .largeTitle))
                .monospacedDigit()
                .foregroundStyle(Brand.labelOnDark)
                .contentTransition(.numericText(value: Double(status.current)))
            Text("regular days", comment: "Caption under the big streak number")
                .font(BrandFonts.text(17, weight: .medium, relativeTo: .body))
                .foregroundStyle(Brand.labelOnDark2)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var week: some View {
        HStack(spacing: 0) {
            ForEach(status.recentDays, id: \.dayKey) { day in
                VStack(spacing: 6) {
                    StreakDayDot(mark: day.mark)
                    Text(day.date.formatted(.dateTime.weekday(.narrow)))
                        .font(BrandFonts.text(12, weight: .medium, relativeTo: .caption))
                        .foregroundStyle(Brand.labelOnDark2)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 14)
        .glassPane(.dark, cornerRadius: 22)
    }

    private var figures: some View {
        HStack(spacing: 10) {
            figure(String(localized: "Record", comment: "Statistics KPI: best streak"), "\(status.best)")
            figure(String(localized: "Total", comment: "Total regular days"), "\(status.totalRegularDays)")
            figure(String(localized: "Grace", comment: "Grace days in reserve"),
                   "\(status.graceBank)/\(StreakEngine.maxGrace)")
        }
    }

    private func figure(_ title: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(verbatim: value)
                .font(BrandFonts.display(24, weight: .bold, relativeTo: .title2))
                .monospacedDigit()
                .foregroundStyle(Brand.labelOnDark)
            Text(verbatim: title)
                .font(BrandFonts.text(13, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .glassPane(.dark, cornerRadius: 18)
        .accessibilityElement(children: .combine)
    }

    private var explanation: some View {
        Text("A day counts once you reach half of your goal. If you miss one, a grace day covers it, without asking anything of you.",
             comment: "Streak rules, short explanation")
            .font(BrandFonts.text(15, relativeTo: .subheadline))
            .foregroundStyle(Brand.labelOnDark2)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var pauseControl: some View {
        if status.activePause != nil {
            Button(String(localized: "Resume now", comment: "Ends the streak pause today")) {
                manager.resumeStreak()
            }
            .buttonStyle(PressableStyle())
            .font(BrandFonts.text(16, weight: .semibold, relativeTo: .body))
            .foregroundStyle(Brand.labelOnDark)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Capsule().fill(Brand.glassControl))
        } else {
            Button(String(localized: "Pause streak…", comment: "Opens the streak pause form")) {
                showsPauseForm = true
            }
            .buttonStyle(PressableStyle())
            .font(BrandFonts.text(16, weight: .semibold, relativeTo: .body))
            .foregroundStyle(Brand.labelOnDark)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Capsule().fill(Brand.glassControl))
        }
    }

    private var milestoneGrid: some View {
        let earned = milestones.celebrated.union(
            Milestones.reached(best: status.best,
                               hasClosedRing: Milestones.hasClosedRing(entries: manager.historyEntries,
                                                                       todayAmountMl: manager.currentMl,
                                                                       todayGoalMl: manager.targetMl)))
        return VStack(alignment: .leading, spacing: 12) {
            Text("Milestones", comment: "Streak sheet section title")
                .font(BrandFonts.display(20, weight: .bold, relativeTo: .title3))
                .foregroundStyle(Brand.labelOnDark)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 5), spacing: 12) {
                ForEach(Milestone.allCases, id: \.self) { milestone in
                    MilestoneBadge(milestone: milestone, earned: earned.contains(milestone), size: 56)
                }
            }
        }
        .padding(16)
        .glassPane(.dark, cornerRadius: 22)
    }
}

/// Une pastille des 7 derniers jours. Un jour manqué est un cercle gris,
/// jamais rouge.
struct StreakDayDot: View {
    let mark: DayMark

    var body: some View {
        ZStack {
            switch mark {
            case .regular:
                Image(systemName: "drop.fill").foregroundStyle(Brand.waterLight)
            case .grace:
                Image(systemName: "drop.fill").foregroundStyle(Brand.labelOnDark2.opacity(0.7))
            case .paused:
                Capsule().fill(Brand.labelOnDark2.opacity(0.6)).frame(width: 12, height: 3)
            case .missed:
                Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 1.5).frame(width: 14, height: 14)
            case .inProgress:
                Image(systemName: "drop").foregroundStyle(Brand.waterLight)
            case .beforeStart:
                Circle().fill(Color.white.opacity(0.08)).frame(width: 6, height: 6)
            }
        }
        .font(.system(size: 16, weight: .semibold))
        .frame(width: 28, height: 28)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: label))
    }

    private var label: String {
        switch mark {
        case .regular: return String(localized: "Regular day", comment: "VoiceOver day mark")
        case .grace: return String(localized: "Grace day", comment: "VoiceOver day mark")
        case .paused: return String(localized: "Paused", comment: "VoiceOver day mark")
        case .missed: return String(localized: "Missed", comment: "VoiceOver day mark")
        case .inProgress: return String(localized: "Today, in progress", comment: "VoiceOver day mark")
        case .beforeStart: return String(localized: "Not tracked yet", comment: "VoiceOver day mark")
        }
    }
}
```

`StreakSheet.body` enveloppe `content` dans le conteneur de `TodayLogSheet` (son `NavigationStack`, son titre `Text("Streak", comment: "Streak sheet title")` et son bouton Terminé).

- [ ] **Step 4: `StreakSettingsForm.swift`**

```swift
//
//  StreakSettingsForm.swift
//  HydroBariOS
//
//  Réglages de la série : l'afficher ou non (rien n'est perdu), les règles,
//  et la pause en cours.
//

import SwiftUI

struct StreakSettingsForm: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        Form {
            Section {
                Toggle(isOn: Binding(get: { manager.showStreak }, set: { manager.setShowStreak($0) })) {
                    Text("Show streak and milestones", comment: "Settings toggle for the streak")
                }
            } footer: {
                Text("Hidden, nothing is lost: HydroBar keeps counting quietly.",
                     comment: "Footer of the show-streak toggle")
            }
            Section {
                Text("A day counts once you reach half of your goal.", comment: "Streak rule 1")
                Text("If you miss one, a grace day covers it. You keep up to 2 and earn one back every 7 regular days.",
                     comment: "Streak rule 2")
                Text("Nothing is ever celebrated beyond your goal.", comment: "Streak rule 3")
            } header: {
                Text("How it works", comment: "Streak settings section header")
            }
            if let pause = manager.streakStatus.activePause {
                Section {
                    Text(verbatim: StreakText.pausedUntil(pause))
                    Button(String(localized: "Resume now", comment: "Ends the streak pause today")) {
                        manager.resumeStreak()
                    }
                }
            }
        }
        .navigationTitle(Text("Streak", comment: "Streak sheet title"))
    }
}
```

- [ ] **Step 5: Brancher**

- **`TodayView.swift`, dans `pane`, entre `caption` et le bloc `if manager.dayPlan.enabled { DayKindChip … }` :**

```swift
                    if manager.showStreak {
                        StreakChip(status: manager.streakStatus) { showsStreak = true }
                    }
```

  Ajouter aussi `@State private var showsStreak = false` près des autres `@State`, et `.sheet(isPresented: $showsStreak) { StreakSheet(manager: manager) }` à côté des autres `.sheet`.
- **`HydroBariOSApp.swift` :** ajouter le cas `streak` à `InitialSheet`, et `case "streak": .streak` dans la lecture de `HBScreen`. Dans `TodayView.openInitialSheet()`, ajouter `case .streak: showsStreak = true`.
- **`SettingsSheet.swift` :** dans la première `Section`, après le lien Hydration, ajouter :

```swift
                    NavigationLink { StreakSettingsForm(manager: manager) } label: {
                        Label { Text("Streak", comment: "Streak sheet title") } icon: { Image(systemName: "drop.circle") }
                    }
```

- **`HydrationSettingsForm.swift` :** ajouter au pied de la section qui règle l'objectif (`footer:`, ou une `Section` dédiée juste après) :

```swift
Text("If you're on treatment or a fluid restriction, ask your doctor.",
     comment: "Medical note under the daily goal setting")
```

- [ ] **Step 6: Vérifier et capturer**

Run: BUILD_IOS, LINT, puis SIM, SEED_STREAK et SHOT avec `-HBScreen today`, puis `-HBScreen streak` (captures `build/shot-today.png` et `build/shot-streak.png`).
Expected :
- la puce affiche « 12 regular days » environ, avec la goutte pleine (aujourd'hui fait 1,28 L sur 2 L, ≥ 50 %) ;
- dans la feuille, le jour J-5 apparaît en grâce (goutte grise) et les autres en gouttes bleues ;
- aucune couleur rouge.

Lire les deux captures.

- [ ] **Step 7: Commit**

```bash
git add src/HydroBar/HydroBariOS
git commit -m "iPhone : puce et feuille de la série calme, pause et réglages"
```

---

### Task 9: iPhone, médaillon de jalon et note de sécurité

**Files:**
- Create: `src/HydroBar/HydroBariOS/MilestoneOverlay.swift`
- Create: `src/HydroBar/HydroBariOS/MilestoneShareCard.swift`
- Create: `src/HydroBar/HydroBariOS/SafetyPlate.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift` (overlay du jalon, plaque de sécurité, argument `-HBMilestone`)

**Interfaces:**
- Consumes: `manager.milestones` (`pending`, `markCelebrated`, `force`), `manager.showStreak`, `manager.safetyNote`, `manager.dismissSafetyNote()`, `MilestoneBadge`, `Milestone.title/subtitle`, `SafetyNote.title/message`, `CelebrationBurst(trigger:)`, `WallpaperView`, `Brand.*`, `BrandFonts.*`.
- Produces:
  - `struct MilestoneOverlay: View { init(milestone: Milestone, onClose: @escaping () -> Void) }`
  - `enum MilestoneShareCard { @MainActor static func image(for: Milestone) -> Image? }`
  - `struct SafetyPlate: View { init(note: SafetyNote, onClose: @escaping () -> Void) }`

- [ ] **Step 1: `MilestoneShareCard.swift`**

Lire d'abord `HydroBarUI/YearAndMonthViews.swift:120-145` : c'est le rendu de `MonthlyRecapCard` par `ImageRenderer`. Reprendre ses précautions (échelle explicite, environnement, fond opaque).

```swift
//
//  MilestoneShareCard.swift
//  HydroBariOS
//
//  La carte à partager d'un jalon : fond du site, médaillon, titre, « HydroBar ».
//  Rendue une fois par ImageRenderer, à l'échelle 3 explicite.
//

import SwiftUI

enum MilestoneShareCard {
    @MainActor
    static func image(for milestone: Milestone) -> Image? {
        let renderer = ImageRenderer(content: card(milestone))
        renderer.scale = 3
        guard let image = renderer.uiImage else { return nil }
        return Image(uiImage: image)
    }

    @MainActor
    private static func card(_ milestone: Milestone) -> some View {
        VStack(spacing: 18) {
            MilestoneBadge(milestone: milestone, size: 170)
            Text(verbatim: milestone.title)
                .font(BrandFonts.display(30, weight: .bold, relativeTo: .title))
                .foregroundStyle(Brand.labelOnDark)
            Text(verbatim: milestone.subtitle)
                .font(BrandFonts.text(17, relativeTo: .body))
                .foregroundStyle(Brand.labelOnDark2)
            Text(verbatim: "HydroBar")
                .font(BrandFonts.display(15, weight: .semibold, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
                .padding(.top, 8)
        }
        .padding(32)
        .frame(width: 400, height: 400)
        .background(Brand.matDeep)
        .environment(\.colorScheme, .dark)
    }
}
```

Si `WallpaperView` se rend correctement dans `ImageRenderer` (à vérifier dans une capture), le mettre à la place de `Brand.matDeep`. Sinon, garder `matDeep`.

- [ ] **Step 2: `MilestoneOverlay.swift`**

```swift
//
//  MilestoneOverlay.swift
//  HydroBariOS
//
//  Le palier 2 (spec § 7.3) : médaillon en verre, gerbe, Partager, Fermer.
//  Réduire les animations : fondu seul, sans gerbe ni effet d'échelle ;
//  l'haptique reste.
//

import SwiftUI

struct MilestoneOverlay: View {
    let milestone: Milestone
    let onClose: () -> Void
    @State private var appeared = false
    @State private var burst = 0
    @State private var shareImage: Image?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Brand.matDeep.opacity(0.85)
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)
                .accessibilityHidden(true)
            CelebrationBurst(trigger: burst)
                .frame(width: 900, height: 900)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            VStack(spacing: 16) {
                MilestoneBadge(milestone: milestone, size: 180)
                    .scaleEffect(appeared || reduceMotion ? 1 : 0.6)
                Text(verbatim: milestone.title)
                    .font(BrandFonts.display(28, weight: .bold, relativeTo: .title))
                    .foregroundStyle(Brand.labelOnDark)
                    .multilineTextAlignment(.center)
                Text(verbatim: milestone.subtitle)
                    .font(BrandFonts.text(17, relativeTo: .body))
                    .foregroundStyle(Brand.labelOnDark2)
                    .multilineTextAlignment(.center)
                HStack(spacing: 12) {
                    if let shareImage {
                        ShareLink(item: shareImage,
                                  preview: SharePreview(Text(verbatim: milestone.title), image: shareImage)) {
                            Text("Share", comment: "Share a milestone card")
                        }
                        .buttonStyle(PressableStyle())
                        .padding(.horizontal, 20).padding(.vertical, 12)
                        .background(Capsule().fill(Brand.action))
                        .foregroundStyle(.white)
                    }
                    Button(action: onClose) {
                        Text("Close", comment: "Closes the milestone celebration")
                    }
                    .buttonStyle(PressableStyle())
                    .padding(.horizontal, 20).padding(.vertical, 12)
                    .background(Capsule().fill(Brand.glassControl))
                    .foregroundStyle(Brand.labelOnDark)
                }
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .body))
                .padding(.top, 8)
            }
            .padding(32)
            .opacity(appeared ? 1 : 0)
        }
        .sensoryFeedback(.success, trigger: appeared) { _, new in new }
        .onAppear {
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : Brand.uiCurve(0.5)) { appeared = true }
            if !reduceMotion { burst += 1 }
            AccessibilityNotification.Announcement(
                String(localized: "Milestone reached: \(milestone.title)",
                       comment: "VoiceOver announcement of a milestone")
            ).post()
            shareImage = MilestoneShareCard.image(for: milestone)
        }
    }
}
```

- [ ] **Step 3: `SafetyPlate.swift`**

```swift
//
//  SafetyPlate.swift
//  HydroBariOS
//
//  La note de sécurité (spec § 6) : calme, sans alarme, à fermer pour la
//  journée. Vitre `plate`, comme la plaque de notification.
//

import SwiftUI

struct SafetyPlate: View {
    let note: SafetyNote
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "info.circle")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Brand.waterLight)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: note.title)
                    .font(BrandFonts.text(15, weight: .bold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                Text(verbatim: note.message)
                    .font(BrandFonts.text(14, relativeTo: .footnote))
                    .foregroundStyle(Brand.labelOnDark2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Brand.labelOnDark2)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel(Text("Close", comment: "Closes the milestone celebration"))
        }
        .padding(.leading, 14)
        .padding(.vertical, 4)
        .glassPane(.plate, cornerRadius: 18)
        .accessibilityElement(children: .contain)
    }
}
```

- [ ] **Step 4: Brancher dans `TodayView.swift`**

1. Propriétés :

```swift
    @ObservedObject private var milestones: MilestoneTracker
    @State private var presentedMilestone: Milestone?
```

   Dans `init`, ajouter `self.milestones = manager.milestones`.

2. Plaque de sécurité, dans `pane`, juste avant `controls` (sous le `ScrollView`) :

```swift
            if let note = manager.safetyNote {
                SafetyPlate(note: note) { manager.dismissSafetyNote() }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                    .transition(.opacity)
            }
```

3. Overlay du jalon, après l'overlay `CelebrationBurst` existant :

```swift
        .overlay {
            if manager.showStreak, let milestone = presentedMilestone {
                MilestoneOverlay(milestone: milestone) {
                    milestones.markCelebrated(milestone)
                    presentedMilestone = nil
                }
                .transition(.opacity)
            }
        }
        // La gerbe de l'anneau joue d'abord ; le médaillon s'ouvre 1,2 s après.
        .task(id: milestones.pending) {
            guard let pending = milestones.pending else { return }
            try? await Task.sleep(for: .seconds(1.2))
            presentedMilestone = pending
        }
```

4. Débogage : dans `openInitialSheet()` (ou un `.task` séparé), sous `#if DEBUG` :

```swift
        #if DEBUG
        if let raw = UserDefaults.standard.string(forKey: "HBMilestone"), let milestone = Milestone(rawValue: raw) {
            milestones.force(milestone)
        }
        #endif
```

- [ ] **Step 5: Vérifier et capturer**

Run: BUILD_IOS, LINT, puis SIM, SEED_STREAK et `xcrun simctl launch $DEV com.adxcool.HydroBar -HBScreen today -HBMilestone days7 && sleep 5`. Capturer `build/shot-milestone.png`.

Ajouter ensuite une prise de 1 100 ml : dans le simulateur, via la file du widget (`widget_pending_drink.fast` à l'instant présent), puis relancer. Capturer `build/shot-safety.png`. Lire les deux captures.

Recommencer avec Réduire les animations : `xcrun simctl spawn $DEV defaults write com.apple.Accessibility ReduceMotionEnabled -bool YES`, relancer et capturer `build/shot-milestone-rm.png`. Remettre ensuite la valeur à `NO`.

Expected :
- **Médaillon :** centré, chiffre « 7 » lisible en bleu nuit, Partager et Fermer visibles.
- **Plaque :** au-dessus des contrôles.
- **Version Réduire les animations :** sans gerbe.

- [ ] **Step 6: Commit**

```bash
git add src/HydroBar/HydroBariOS
git commit -m "iPhone : médaillon de jalon à partager et note de sécurité"
```

---

### Task 10: Mac, la série dans le popover

**Files:**
- Create: `src/HydroBar/HydroBar/StreakLine.swift`
- Modify: `src/HydroBar/HydroBar/MainView.swift:222-226` (`MainContentView`, après le bloc `DayKindChip`)
- Modify: `src/HydroBar/HydroBar/HydrationSettingsPage.swift` (interrupteur `showStreak` et note médicale)

**Interfaces:**
- Consumes: `manager.showStreak`, `setShowStreak`, `streakStatus`, `milestones`, `safetyNote`, `dismissSafetyNote()`, `StreakText.summary`, `MilestoneBadge`, `Milestone.title/subtitle`, `SafetyNote.title/message`, `Theme.*`.
- Produces: `struct StreakLine: View`, `struct MilestoneBanner: View`, `struct SafetyLine: View`.

- [ ] **Step 1: `StreakLine.swift`**

Avant d'écrire, lire `MainView.swift` : comment `MainContentView` reçoit `manager`, et comment on bascule vers les statistiques (le binding `currentView: ViewType`, avec un cas de statistiques). Reprendre les polices `Theme.Font.*` que ses légendes utilisent déjà.

```swift
//
//  StreakLine.swift
//  HydroBar
//
//  La série dans le popover de la barre des menus : une ligne discrète, un
//  bandeau quand un jalon est atteint, et la note de sécurité. Personne ne
//  gamifie sur Mac ; ici, on informe sans interrompre.
//

import SwiftUI

struct StreakLine: View {
    @ObservedObject var manager: HydrationManager
    let openStatistics: () -> Void

    var body: some View {
        if manager.showStreak {
            Button(action: openStatistics) {
                HStack(spacing: 5) {
                    Image(systemName: manager.streakStatus.today == .regular ? "drop.fill" : "drop")
                        .foregroundStyle(Theme.water)
                    Text(verbatim: StreakText.summary(manager.streakStatus))
                        .monospacedDigit()
                }
                .font(Theme.Font.captionMedium)
                .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: StreakText.accessibility(manager.streakStatus)))
        }
    }
}

struct MilestoneBanner: View {
    @ObservedObject var milestones: MilestoneTracker

    var body: some View {
        if let milestone = milestones.pending {
            HStack(spacing: 10) {
                MilestoneBadge(milestone: milestone, size: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: milestone.title).font(Theme.Font.captionMedium)
                    Text(verbatim: milestone.subtitle)
                        .font(Theme.Font.captionMedium)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Button { milestones.markCelebrated(milestone) } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .accessibilityLabel(Text("Close", comment: "Closes the milestone celebration"))
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(Theme.water.opacity(0.08)))
        }
    }
}

struct SafetyLine: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        if let note = manager.safetyNote {
            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "info.circle").foregroundStyle(Theme.water)
                Text(verbatim: note.message)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Button { manager.dismissSafetyNote() } label: { Image(systemName: "xmark") }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Close", comment: "Closes the milestone celebration"))
            }
            .font(Theme.Font.captionMedium)
            .foregroundStyle(.secondary)
        }
    }
}
```

- [ ] **Step 2: Brancher**

Dans `MainContentView`, juste après le bloc `DayKindChip` :

```swift
            StreakLine(manager: manager) { currentView = .statistics }
            if manager.showStreak {
                MilestoneBanner(milestones: manager.milestones)
            }
            SafetyLine(manager: manager)
```

Adapter `currentView = .statistics` au vrai nom du binding et du cas de `ViewType` lus dans le fichier. Si `MainContentView` n'a pas accès au binding, le passer depuis `MainView`, comme pour les autres actions de navigation.

Dans `HydrationSettingsPage.swift` :
- ajouter un `Toggle` « Show streak and milestones » (même clé et même commentaire qu'au Task 8), lié à `manager.showStreak` par `Binding(get:set:)` et `manager.setShowStreak($0)`, sur le modèle de `RemindersSettingsPage.swift:182` ;
- ajouter la note médicale (même clé qu'au Task 8) en texte secondaire sous le réglage de l'objectif.

- [ ] **Step 3: Vérifier**

Run: BUILD_APPSTORE, TEST, LINT.
Expected : les builds réussissent et les tests passent. Lancer l'app Debug Mac (`open build/dd/Build/Products/Debug/HydroBar.app`) pour vérifier à l'œil que la ligne apparaît sous la puce de jour. La recette finale est faite par Antoine.

- [ ] **Step 4: Commit**

```bash
git add src/HydroBar/HydroBar
git commit -m "Mac : la série calme dans le popover et les réglages"
```

---

### Task 11: Widgets iPhone

**Files:**
- Create: `src/HydroBar/HydroBarWidget/WidgetStreakLabel.swift`
- Modify: `src/HydroBar/HydroBarWidget/HydroBarWidget.swift` (vues iOS petite et moyenne, sous `#if os(iOS)`)
- Modify: `src/HydroBar/HydroBarWidget/AccessoryWidgetViews.swift` (vue rectangulaire)
- Modify: `src/HydroBar/HydroBarWidget/Localizable.xcstrings`

**Interfaces:**
- Consumes: `HydrationSnapshot.streak: StreakSnapshot?` (Task 5).
- Produces: `struct WidgetStreakLabel: View { init(streak: StreakSnapshot) }`

- [ ] **Step 1: `WidgetStreakLabel.swift`**

```swift
//
//  WidgetStreakLabel.swift
//  HydroBarWidget
//
//  La série dans les widgets iPhone : une goutte et un chiffre. L'état « en
//  cours » reste neutre et ne s'intensifie pas à l'approche de minuit.
//  Compilé par les deux widgets, mais affiché seulement sur iOS.
//

import SwiftUI

struct WidgetStreakLabel: View {
    let streak: StreakSnapshot

    private var symbol: String {
        if streak.paused { return "pause.circle" }
        return streak.todayRegular ? "drop.fill" : "drop"
    }

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: symbol)
            Text(streak.current, format: .number)
                .monospacedDigit()
        }
        .font(.caption2.weight(.semibold))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(streak.current) regular days",
                                 comment: "Streak length; a regular day reaches half of the goal"))
    }
}
```

- [ ] **Step 2: Brancher**

Lire d'abord les vues iOS de `HydroBarWidget.swift` (petite vers les lignes 303–320, moyenne vers 357–389) et la vue `accessoryRectangular` d'`AccessoryWidgetViews.swift`.
- **Petite iOS :** sous `WidgetRing`, ajouter `if let streak = entry.snapshot.streak { WidgetStreakLabel(streak: streak).foregroundStyle(Brand.labelOnDark2) }`.
- **Moyenne iOS :** à droite du texte « montant / objectif », dans le même `HStack` ou juste en dessous, ajouter `WidgetStreakLabel` avec le même style.
- **Rectangulaire :** ajouter une ligne `WidgetStreakLabel(streak:)` sous la ligne existante, si `streak` n'est pas `nil`. Pas de couleur, car le rendu est monochrome sur l'écran verrouillé.

Les vues Mac ne changent pas. Tout ajout dans une vue partagée passe sous `#if os(iOS)`.

- [ ] **Step 3: Chaîne du widget**

Ajouter la clé `%lld regular days` au catalogue `HydroBarWidget/Localizable.xcstrings`, avec les 8 traductions et les variantes de pluriel (voir le Task 12 pour le format), en reprenant le commentaire du code.

- [ ] **Step 4: Vérifier et capturer**

Run: BUILD_IOS, BUILD_APPSTORE, LINT. Puis SIM et SEED_STREAK, lancer l'app une fois pour écrire l'instantané, et ajouter le widget moyen sur l'écran d'accueil du simulateur si l'outillage le permet. Sinon, s'appuyer sur un `#Preview` du widget moyen avec un instantané contenant `streak`, et vérifier qu'il compile.
Expected : BUILD SUCCEEDED.

- [ ] **Step 5: Commit**

```bash
git add src/HydroBar/HydroBarWidget
git commit -m "Widgets iPhone : la série à côté de l'anneau"
```

---

### Task 12: Traductions, documentation, vérification finale

**Files:**
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings`
- Modify: `docs/TESTFLIGHT_IOS.md`, `docs/ROADMAP_FONCTIONNALITES.md`

- [ ] **Step 1: Chaînes**

Lancer BUILD_IOS et BUILD_APPSTORE pour que les catalogues extraient les nouvelles clés, puis :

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

- **Clés manquantes.** Ajouter chaque clé de ce plan absente du catalogue à la main, avec :
  - le commentaire identique à celui du code ;
  - `"extractionState" : "manual"` ;
  - les 8 traductions, au vouvoiement en français et dans le ton des entrées voisines.

  Repères français : « %lld jours réguliers », « Premier jour régulier à 50 % », « En pause jusqu'au %@ », « Un verre avant la fin de la journée ? Selon votre soif. », « Doucement », « Objectif largement dépassé », « Malade / En voyage / Repos », « Afficher la série et les jalons », « Reprendre maintenant ».
- **Pluriel.** Les clés avec un nombre (`%lld regular days`, `%lld days`, `Grace days: %lld of %lld`) reçoivent des `variations.plural` (`one` / `other`) en en, de, es, fr, it, nl et pt. En français, `one` couvre 0 et 1 : « %lld jour régulier ».
- **Format.** Écrire avec `json.dump(data, f, ensure_ascii=False, indent=2, separators=(",", " : "))`. Si tout le fichier est réécrit, ne garder que les ajouts.
- **Contrôle.** Relancer le script. Expected : aucune sortie.

- [ ] **Step 2: Documentation**

- **`docs/TESTFLIGHT_IOS.md`** : ajouter les vérifications sur appareil :
  - la puce passe à « régulier » avec un tic haptique au franchissement de 50 % ;
  - le médaillon apparaît après la gerbe de l'anneau, et le partage produit une image nette ;
  - une pause « Hier » couvre un jour manqué ;
  - le widget montre la série et redevient neutre après minuit ;
  - la note de sécurité apparaît après 1,1 L en moins d'une heure et ne revient pas une fois fermée ;
  - le Last Call ne cite plus de montant.
- **`docs/ROADMAP_FONCTIONNALITES.md`** : noter la tranche 1 de gamification livrée en local, et la suite selon la spec § 10.

- [ ] **Step 3: Vérification finale**

1. Lancer GUARDS, TEST, BUILD_APPSTORE, BUILD_IOS et LINT. Tout doit être vert.
2. Lancer SIM et SEED_STREAK, puis SHOT pour `today`, `streak`, `stats` et `settings`, ainsi que le médaillon (`-HBMilestone days30`). Lire chaque capture.
3. Vérifier que `git status` est propre après le commit.

- [ ] **Step 4: Commit**

```bash
git add src/HydroBar/HydroBarShared/Localizable.xcstrings src/HydroBar/HydroBarWidget/Localizable.xcstrings docs
git commit -m "Série calme : traductions et guide de recette"
```
