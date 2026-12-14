# HydroBar : tableau de bord — plan d'implémentation (sous-projet 3)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Remplacer la liste figée des statistiques par un tableau de bord commun à l'iPhone et au Mac : période de 7 jours à 1 an avec comparaison, filtres par boisson et par jour de la semaine, calendrier de régularité, et détail d'un jour où l'on ajoute ou supprime une prise.

**Architecture:**
- **`HydroBarCore/` (pur, testé).** `DashboardQuery` (requête mémorisée sur l'appareil), `Dashboard.snapshot(…) -> DashboardSnapshot` (un seul passage sur les prises, rangées par jour), `DayDetail` (prises d'un jour, plage du formulaire), `DashboardDebug` (arguments de lancement). `HydrationStats` et `DrinkBreakdown` exposent leur logique pour la réutiliser.
- **`HydroBarUI/` (partagé).** Textes et mise en page calculés sans SwiftUI (`DashboardText`, `DashboardCalendarLayout`, testés), puis les cartes : barre de requête, chiffres clés, volume (Swift Charts), calendrier. `StatisticsView` devient le tableau de bord ; elle calcule l'instantané dans un `@State`, hors du `body`. Sur Mac, `StatisticsScrollView` affiche `DayDetailView` à la place des statistiques, dans le popover.
- **`HydroBariOS/`.** `RootView` devient un pager (`TabView` en `.page`) : Aujourd'hui, puis `DashboardPage`. Le fond d'écran est derrière le pager. Le détail d'un jour s'ouvre en feuille (`DayDetailSheet`). `StatisticsSheet` disparaît.
- **Aucun changement** à la synchro, au format du journal ni à `ViewType`. Corriger un jour passé réutilise `HydrationStore.addPast`, `remove` et `undo`.

**Tech Stack:** Swift 5 (`SWIFT_VERSION = 5.0`), SwiftUI, Swift Charts (iOS 18, macOS 15.1), Swift Testing, SwiftLint.

**Spec:** `docs/superpowers/specs/2026-12-14-tableau-de-bord-design.md`. La lire en entier avant la Task 1. Ce plan la suit ; les choix faits là où elle laissait une marge sont listés en fin de document (« Décisions prises pendant la rédaction du plan »).

## Global Constraints

- **Branche.** Tout se fait sur `aedhx/ios-dashboard` (partie de `aedhx/ios-sync-boissons` à `33adb05`). Avant **chaque** commit, `git branch --show-current` doit afficher `aedhx/ios-dashboard`. Sinon, s'arrêter et le signaler.
- **Git.**
  - Ne jamais committer `.superpowers/`.
  - Ne jamais utiliser `git stash` nu. Pour mettre du travail de côté : un commit WIP temporaire.
- **Cibles de déploiement.** iOS 18.0 et macOS 15.1, inchangées. Toute API, tout symbole SF doit exister sur ces versions.
- **Core pur.** `HydroBarCore/*.swift` n'importe que `Foundation`, `Combine`, `UserNotifications` et `os`. Les scripts `check-core-imports.sh` et `check-core-standalone.sh` doivent passer. CloudKit n'apparaît que dans `HydroBarSync/` (ce plan n'y touche pas).
- **Projet Xcode.** Le pbxproj utilise des dossiers synchronisés (objectVersion 77) : un fichier créé dans un dossier existant entre dans ses cibles sans modifier le projet. Ne pas éditer `project.pbxproj`. Membres : `HydroBarCore`, `HydroBarUI`, `HydroBarShared` → app Mac et app iPhone ; `HydroBariOS` → app iPhone seulement ; `HydroBar` → app Mac seulement ; `HydroBarBrand` (`Brand`, `BrandFonts`, `glassPane`, `WallpaperView`) → iPhone et widgets, **jamais le Mac** : dans `HydroBarUI`, tout usage de `Brand`, `BrandFonts`, `StatsFont`, `DrinkBadge` ou `statCardBackground` est sous `#if os(iOS)`.
- **Tests.** Swift Testing (`import Testing`, `@Test func …` libres, sans suite). Les tests tournent dans l'app Mac hôte (`@testable import HydroBar`) : seul le code compilé pour le Mac est testable (`HydroBarCore`, `HydroBarUI`, `HydroBarShared`). Les noms de fonctions de test sont globaux au module : préfixe `dashboard…` ou `dayDetail…`. Lancer un seul fichier de tests exécute 0 test dans cet Xcode : utiliser TEST, ou `-only-testing:HydroBarTests/<fonction>()` sans nom de suite (TEST_ONE).
- **Compte de tests.** Départ : **460** tests verts. Chaque tâche indique le compte attendu. Un test existant ne change pas.
- **Garde des sommes.** `HydratedSumsTests.noCodeSumsTheVolumeOutsideIntakeLog` interdit `+= … amountMl` et les `reduce` sur `amountMl` hors d'`IntakeLog.swift` : additionner les prises par `totalHydratedMl` / `totalVolumeMl`.
- **Lint.** Aucune erreur SwiftLint. `file_length` avertit à 600 et bloque à 1400 ; `large_tuple` avertit à 3 éléments ; `nesting` : 2 niveaux de types au plus. `HydrationManager.swift` (1341 lignes) n'est pas modifié : le code du manager va dans ses extensions.
- **Chaînes.** Toute chaîne visible ou lue par VoiceOver entre dans `src/HydroBar/HydroBarShared/Localizable.xcstrings` avec ses 8 traductions (de, es, fr, it, ja, nl, pt, zh-Hans), **dans la tâche qui la crée**, par `src/scripts/add-strings.py`. Le français vouvoie ; l'allemand, l'espagnol, l'italien, le néerlandais et le portugais (du Brésil) tutoient, comme le reste du catalogue. Réutiliser une clé existante quand le sens est le même (listées dans chaque tâche).
- **Apparence.** Le Mac reste natif (polices `Theme.Font`, couleurs `Theme`, contrôles AppKit). L'iPhone suit l'identité du site : `WallpaperView` derrière tout, cartes sur `statCardBackground()` (vitre), `BrandFonts` avec `relativeTo:` (Dynamic Type), chiffres en Bricolage (`BrandFonts.display`). Pas de texte blanc sur `#0a84ff`. Dans les cartes, le vert reste celui de l'objectif ; seule exception voulue par la spec : la comparaison en hausse.
- **Langue.** Commentaires, documentation et messages de commit en français.
- **Commits.** Un commit par tâche, message en français qui se termine par une ligne vide puis `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- **Confidentialité.** Ne jamais afficher la valeur de `DEVELOPMENT_TEAM` (ni dans une commande, ni dans un rapport, ni dans un document).
- **Simulateur.** iPhone 18 Pro, UDID `51015D1B-BDC8-4FD9-9B92-CD63B9A5E9E0`. Les captures vont dans `build/t<N>-*.png` (dossier non versionné) et se lisent avec l'outil Read.
- **App Mac réelle.** Ne pas lancer l'app Mac Debug sur cette machine : elle partage le conteneur et l'App Group de la HydroBar installée d'Antoine. Les captures Mac du popover ne sont pas prises (voir la liste de recette, Task 7).

## Commandes de référence

Elles s'exécutent depuis `/Users/antoinedx/orca/workspaces/HydroBar/damselfish`, avec la signature désactivée (`CODE_SIGNING_ALLOWED=NO`).

```bash
# TEST — tous les tests Mac (≈ 2 min)
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd \
  -skip-testing:HydroBarUITests CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|TEST (SUCCEEDED|FAILED)"

# TEST_ONE — une ou plusieurs fonctions de test, sans nom de suite (répéter -only-testing)
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd \
  -only-testing:'HydroBarTests/dashboardQueryRoundTripsThroughJSON()' \
  CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|✔|TEST (SUCCEEDED|FAILED)"

# COUNT — compte du dernier lancement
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

# SIM — simulateur iPhone 18 Pro, app installée
DEV=51015D1B-BDC8-4FD9-9B92-CD63B9A5E9E0
xcrun simctl boot $DEV 2>/dev/null; xcrun simctl bootstatus $DEV -b >/dev/null
xcrun simctl ui $DEV appearance dark
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl install $DEV build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app

# SHOT — lance l'app avec des arguments (build Debug) et capture l'écran
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks year -HBPage dashboard && sleep 5
xcrun simctl io $DEV screenshot build/t6-exemple.png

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

- **ADD_STRINGS.** Chaque tâche qui crée des chaînes donne un tableau JSON à passer ainsi (le script garde ce qui existe et refuse une entrée incomplète) :

```bash
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings < build/strings-tN.json
```

- **Commit.** Chaque bloc « Commit » d'une tâche commence par la vérification de branche :

```bash
test "$(git branch --show-current)" = "aedhx/ios-dashboard" || { echo "✗ Mauvaise branche"; exit 1; }
```

- **Lanceurs Debug existants :** `-HBScreen today|log|stats|settings|onboarding`, `-HBLog form|undo`, `-HBDrinks demo`, `-HBSync off`, `-HBSyncState <état>`, `-HBTodayAnchor log`. Ce plan ajoute `-HBPage dashboard`, `-HBDashboard "<requête>"`, `-HBDayDetail -N`, `-HBStatsAnchor calendar|always` (Task 6) et `-HBDrinks year` (Task 6). `-HBScreen stats` ouvre désormais la page du tableau de bord.

## File Structure

| Fichier | Rôle | Tâche |
|---|---|---|
| `HydroBarCore/DashboardQuery.swift` | `DashboardPeriod`, `DashboardQuery` (filtres, Codable, UserDefaults), boissons filtrables | 1 |
| `HydroBarCore/Dashboard.swift` | `DashboardDay`, `DashboardBucket`, `DashboardTotals`, `DashboardComparison`, `DashboardSnapshot`, `Dashboard.snapshot` | 1 |
| `HydroBarCore/HydrationStats.swift` | `HourlyPattern`, `HourlyAccumulator` (logique horaire partagée) | 1 |
| `HydroBarCore/DrinkBreakdown.swift` | `slices(of:)` sur des prises déjà choisies ; `DrinkDemo.yearLog` (Task 6) | 1, 6 |
| `HydroBarCore/DayDetail.swift` | `DayDetail`, plage du formulaire, « Boisson inconnue » | 2 |
| `HydroBarUI/DashboardText.swift` | Libellés de période, pastilles de filtre, comparaison, valeurs VoiceOver | 3 |
| `HydroBarUI/DashboardQueryBar.swift` | Contrôle segmenté, menu Filtres, pastilles actives | 3 |
| `HydroBarUI/DashboardFigures.swift` | Chiffres clés (moyenne et comparaison, total, objectif) | 3 |
| `HydroBarUI/StatsComponents.swift` | `KPICardView` avec ligne de détail ; anciennes cartes retirées (Task 5) | 3, 5 |
| `HydroBarUI/DashboardCalendarLayout.swift` | Remplissage des cases, semaines, mois, taille des cases | 4 |
| `HydroBarUI/DashboardVolumeChart.swift` | Carte Volume (Swift Charts) | 4 |
| `HydroBarUI/DashboardCalendarView.swift` | Carte Calendrier (rangée, grille, colonnes de semaines) | 4 |
| `HydroBarUI/StatisticsView.swift` | Le tableau de bord ; `StatisticsScrollView` (Mac) et sa navigation | 5, 6 |
| `HydroBarUI/DayDetailView.swift` | Détail d'un jour dans le popover Mac | 5 |
| `HydroBarUI/HourlyPatternView.swift`, `DrinkBreakdownView.swift`, `PastDrinkForm.swift`, `YearAndMonthViews.swift`, `StatsComponents+iOS.swift` | Cartes existantes sur la période ; formulaire limité au jour ; vues remplacées retirées | 5 |
| `HydroBar/MainView.swift` | Appel de `StatisticsScrollView` | 5 |
| `HydroBarCore/DashboardDebug.swift` | `-HBPage`, `-HBDashboard`, `-HBDayDetail` | 6 |
| `HydroBariOS/DashboardPage.swift` | Page 2 du pager, `PageDots` | 6 |
| `HydroBariOS/DayDetailSheet.swift` | Feuille du détail d'un jour | 6 |
| `HydroBariOS/HydroBariOSApp.swift` | `RootView` en pager | 6 |
| `HydroBariOS/TodayView.swift`, `TodayLogSheet.swift` | Bouton Statistiques vers la page 2 ; `rowStyle` partagé | 6 |
| `HydroBariOS/StatisticsSheet.swift` | Supprimé | 6 |
| `HydroBarShared/HydrationManager+Drinks.swift` | `-HBDrinks year` | 6 |
| `HydroBarShared/Localizable.xcstrings` | Chaînes nouvelles, en 9 langues, ajoutées par la tâche qui les crée | 2 à 6 |
| `README.md`, `docs/README.md`, `docs/ROADMAP_FONCTIONNALITES.md`, `docs/BACKLOG.md`, `docs/TESTFLIGHT_IOS.md` | Documentation et liste de recette | 7 |

Les chemins `HydroBarCore/…`, `HydroBarUI/…` etc. sont relatifs à `src/HydroBar/`. Les tests vont dans `src/HydroBar/HydroBarTests/`.

---

### Task 1: Requête et instantané du tableau de bord (Core)

**Files:**
- Create: `src/HydroBar/HydroBarCore/DashboardQuery.swift`
- Create: `src/HydroBar/HydroBarCore/Dashboard.swift`
- Modify: `src/HydroBar/HydroBarCore/HydrationStats.swift` (section « Par heure »)
- Modify: `src/HydroBar/HydroBarCore/DrinkBreakdown.swift` (`slices`)
- Test: `src/HydroBar/HydroBarTests/DashboardQueryTests.swift`, `src/HydroBar/HydroBarTests/DashboardSnapshotTests.swift`

**Interfaces:**
- Consumes (existant) : `IntakeLog.events` (triées par date), `IntakeLog.goal(on:calendar:) -> Double?`, `IntakeLog.customDrinks`, `IntakeEvent.hydratedMl`, `Sequence<IntakeEvent>.totalHydratedMl` / `.totalVolumeMl`, `DrinkCatalog.waterID`, `DrinkBreakdown.Slice`, `SyncedSettings.keys`.
- Produces :
  - `enum DashboardPeriod: String, Codable, CaseIterable, Identifiable { case week, month, quarter, half, year; var dayCount: Int; var granularity: Granularity }` et `enum DashboardPeriod.Granularity { case day, week, month; var component: Calendar.Component }`
  - `struct DashboardQuery: Codable, Equatable` : `var period`, `private(set) var drinkIDs: Set<String>`, `private(set) var weekdays: Set<Int>` ; `init(period: = .month, drinkIDs: = [], weekdays: = [])` ; `static let storageKey = "dashboardQuery"`, `allWeekdays`, `workdays` (2…6), `weekend` (1, 7) ; `hasDrinkFilter`, `hasWeekdayFilter`, `isFiltered`, `includesDrink(_:)`, `includesWeekday(_:)`, `withoutFilters`, `withAllDrinks()`, `withWeekdays(_:)`, `togglingDrink(_:)`, `togglingWeekday(_:)`, `static load(from: UserDefaults)`, `save(to: UserDefaults)`, `static filterableDrinkIDs(selectable: [DrinkKind], present: Set<String>, selected: Set<String>) -> [String]`
  - `struct DashboardDay: Equatable, Identifiable { date, hydratedMl, volumeMl, goalMl: Double; intakeCount: Int; isIncluded: Bool; var reachedGoal: Bool }`
  - `struct DashboardBucket: Equatable, Identifiable { start: Date; averageMl, goalMl: Double; dayCount: Int; isPartial: Bool }`
  - `struct DashboardTotals: Equatable { averageDailyMl, totalMl: Double; trackedDays, goalDays, eligibleDays: Int; averageGoalMl: Double }`
  - `struct DashboardComparison: Equatable { previousAverageDailyMl: Double; averageDailyDeltaPercent: Int? }`
  - `struct DashboardSnapshot: Equatable { query, periodStart, today, allDays, days, buckets, totals, comparison, hourly: HydrationStats.HourlyPattern, drinks: [DrinkBreakdown.Slice], presentDrinkIDs: Set<String>; var goalMetricsAvailable: Bool; var isEmpty: Bool; func bucket(at: Date, calendar: Calendar) -> DashboardBucket? }`
  - `enum Dashboard { static func snapshot(log:query:now:calendar:defaultGoalMl:) -> DashboardSnapshot; static func firstIndex(in: [IntakeEvent], notBefore: Date) -> Int }`
  - `HydrationStats.HourlyPattern { averages: [Double]; dayCount: Int; static let empty }`, `HydrationStats.HourlyAccumulator { mutating func add(_:dayStart:calendar:); var pattern }` ; `hourlyAverages(events:days:today:calendar:)` renvoie désormais un `HourlyPattern` (mêmes membres `averages` et `dayCount`).
  - `DrinkBreakdown.slices(of: [IntakeEvent]) -> [Slice]`

**Comment le calcul fonctionne (spec § 3.2, § 3.3)** : on calcule les débuts de `2 × dayCount` jours (période précédente puis courante) et celui de demain, avec `calendar.date(byAdding: .day…)` (un jour de changement d'heure dure 23 ou 25 h). Les prises sont triées : une recherche dichotomique trouve la première, puis un seul passage les range par jour. Une prise après `now` arrête le passage. Les jours exclus par le filtre restent dans `allDays` (`isIncluded == false`) pour que le calendrier les estompe. Un jour « compte » dans les moyennes s'il est passé, ou s'il est aujourd'hui avec au moins une prise. La moyenne par heure ne prend que les jours complets (avant aujourd'hui), comme l'ancienne carte.

- [ ] **Step 1: Tests de la requête (qui échouent)**

`src/HydroBar/HydroBarTests/DashboardQueryTests.swift` :

```swift
//
//  DashboardQueryTests.swift
//  HydroBarTests
//
//  Requête du tableau de bord (spec § 3.1) : codage, repli sur 30 jours,
//  mémoire sur l'appareil seulement, filtres normalisés.
//

import Testing
import Foundation
@testable import HydroBar

@Test func dashboardQueryRoundTripsThroughJSON() throws {
    let query = DashboardQuery(period: .quarter, drinkIDs: ["coffee", "tea"], weekdays: DashboardQuery.workdays)
    let decoded = try JSONDecoder().decode(DashboardQuery.self, from: JSONEncoder().encode(query))
    #expect(decoded == query)
}

@Test func dashboardQueryFallsBackToThirtyDays() throws {
    let json = Data(#"{"period":"decade","drinkIDs":["coffee"],"weekdays":[0,3,9]}"#.utf8)
    let decoded = try JSONDecoder().decode(DashboardQuery.self, from: json)
    #expect(decoded.period == .month)
    #expect(decoded.drinkIDs == ["coffee"])
    #expect(decoded.weekdays == [3])
    let empty = try JSONDecoder().decode(DashboardQuery.self, from: Data("{}".utf8))
    #expect(empty == DashboardQuery())
}

@Test func dashboardQueryIsStoredOnTheDeviceOnly() throws {
    let defaults = try #require(UserDefaults(suiteName: "DashboardQueryTests-\(UUID().uuidString)"))
    #expect(DashboardQuery.load(from: defaults) == DashboardQuery())
    let query = DashboardQuery(period: .year, weekdays: DashboardQuery.weekend)
    query.save(to: defaults)
    #expect(DashboardQuery.load(from: defaults) == query)
    defaults.set(Data("abîmé".utf8), forKey: DashboardQuery.storageKey)
    #expect(DashboardQuery.load(from: defaults) == DashboardQuery())
    // Préférence d'affichage : jamais synchronisée.
    #expect(!SyncedSettings.keys.contains(DashboardQuery.storageKey))
}

@Test func dashboardQueryTogglesNormalize() {
    let all = DashboardQuery()
    #expect(all.togglingWeekday(1).weekdays == [2, 3, 4, 5, 6, 7])
    // Le dernier jour coché reste coché.
    #expect(DashboardQuery(weekdays: [3]).togglingWeekday(3).weekdays == [3])
    // Les sept jours cochés : plus de filtre.
    #expect(!DashboardQuery(weekdays: [1, 2, 3, 4, 5, 6]).togglingWeekday(7).hasWeekdayFilter)
    #expect(all.togglingDrink("tea").drinkIDs == ["tea"])
    #expect(!all.togglingDrink("tea").togglingDrink("tea").hasDrinkFilter)
    #expect(DashboardQuery(period: .year, drinkIDs: ["tea"], weekdays: [1]).withoutFilters == DashboardQuery(period: .year))
    #expect(DashboardQuery(drinkIDs: ["tea"], weekdays: [1]).withAllDrinks() == DashboardQuery(weekdays: [1]))
}

@Test func dashboardArchivedDrinksStayFilterableWhilePresent() {
    let ids = DashboardQuery.filterableDrinkIDs(selectable: DrinkCatalog.builtIns,
                                                present: ["water", "old-custom"], selected: ["gone"])
    #expect(ids == DrinkCatalog.builtIns.map(\.id) + ["gone", "old-custom"])
}
```

- [ ] **Step 2: Tests de l'instantané (qui échouent)**

`src/HydroBar/HydroBarTests/DashboardSnapshotTests.swift` :

```swift
//
//  DashboardSnapshotTests.swift
//  HydroBarTests
//
//  Instantané du tableau de bord (spec § 3.2, § 3.3, § 8) : bornes des
//  périodes, groupes, moyenne, comparaison, filtres, objectif de l'époque,
//  heures, boissons, changements d'heure et temps de calcul.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

/// Mardi 15 septembre 2026, 18 h, en UTC.
private let now = utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 18))!

/// Début du jour, `back` jours avant aujourd'hui.
private func day(_ back: Int) -> Date {
    utc.date(byAdding: .day, value: -back, to: utc.startOfDay(for: now))!
}

private func at(_ back: Int, hour: Int = 10) -> Date {
    utc.date(byAdding: .hour, value: hour, to: day(back))!
}

private func drink(_ back: Int, _ ml: Double, _ drinkID: String? = nil, factor: Double? = nil,
                   hour: Int = 10) -> IntakeEvent {
    IntakeEvent(date: at(back, hour: hour), amountMl: ml, drinkID: drinkID, factor: factor)
}

private func date(_ year: Int, _ month: Int, _ dayOfMonth: Int) -> Date {
    utc.date(from: DateComponents(year: year, month: month, day: dayOfMonth))!
}

private func snapshot(_ events: [IntakeEvent], _ query: DashboardQuery = DashboardQuery(),
                      goals: [Int: Double] = [:], calendar: Calendar = utc) -> DashboardSnapshot {
    var log = IntakeLog(events: events)
    for (back, goal) in goals {
        log.setGoal(goal, on: day(back), calendar: calendar, setAt: DayGoal.unknownDate)
    }
    return Dashboard.snapshot(log: log, query: query, now: now, calendar: calendar, defaultGoalMl: 2000)
}

// MARK: - Périodes et groupes

@Test func dashboardPeriodsCoverTheirDaysUpToToday() {
    #expect(utc.component(.weekday, from: now) == 3)   // mardi
    for period in DashboardPeriod.allCases {
        let result = snapshot([], DashboardQuery(period: period))
        #expect(result.allDays.count == period.dayCount)
        #expect(result.periodStart == day(period.dayCount - 1))
        #expect(result.allDays.last?.date == day(0))
        #expect(result.today == day(0))
    }
}

@Test func dashboardPeriodBoundsAreMidnightAndNow() {
    let justBefore = IntakeEvent(date: day(6).addingTimeInterval(-1), amountMl: 300)
    let firstSecond = IntakeEvent(date: day(6), amountMl: 200)
    let future = IntakeEvent(date: now.addingTimeInterval(60), amountMl: 900)
    let result = snapshot([justBefore, firstSecond, future], DashboardQuery(period: .week))
    #expect(result.totals.totalMl == 200)
    #expect(result.allDays.first?.hydratedMl == 200)
}

@Test func dashboardDailyBucketsForWeekAndMonth() {
    let week = snapshot([drink(0, 500), drink(3, 1000)], DashboardQuery(period: .week))
    #expect(week.buckets.count == 7)
    #expect(week.buckets.map(\.start) == (0..<7).reversed().map(day))
    #expect(week.buckets[3].averageMl == 1000)
    #expect(week.buckets.last?.isPartial == true)
    let pastAreWhole = week.buckets.dropLast().allSatisfy { !$0.isPartial }
    #expect(pastAreWhole)
    #expect(snapshot([], DashboardQuery(period: .month)).buckets.count == 30)
}

@Test func dashboardWeeklyBucketsFollowTheFirstWeekday() {
    var monday = utc
    monday.firstWeekday = 2
    var sunday = utc
    sunday.firstWeekday = 1
    let query = DashboardQuery(period: .quarter)
    let mondayFirst = Dashboard.snapshot(log: IntakeLog(), query: query, now: now, calendar: monday, defaultGoalMl: 2000)
    // 90 jours : du jeudi 18 juin au mardi 15 septembre 2026.
    #expect(mondayFirst.periodStart == date(2026, 6, 18))
    #expect(mondayFirst.buckets.count == 14)
    #expect(mondayFirst.buckets.first?.start == date(2026, 6, 15))
    #expect(mondayFirst.buckets.last?.start == date(2026, 9, 14))
    let partial = mondayFirst.buckets.map(\.isPartial)
    #expect(partial.first == true)
    #expect(partial.last == true)
    let middleIsWhole = partial.dropFirst().dropLast().allSatisfy { !$0 }
    #expect(middleIsWhole)

    let sundayFirst = Dashboard.snapshot(log: IntakeLog(), query: query, now: now, calendar: sunday, defaultGoalMl: 2000)
    #expect(sundayFirst.buckets.count == 14)
    #expect(sundayFirst.buckets.first?.start == date(2026, 6, 14))
    #expect(sundayFirst.buckets.last?.start == date(2026, 9, 13))
}

@Test func dashboardMonthlyBucketsForTheYear() throws {
    // Le 27 février 2026 (200 jours avant) et aujourd'hui.
    let year = snapshot([drink(0, 600), drink(200, 1200)], DashboardQuery(period: .year))
    #expect(year.periodStart == date(2025, 9, 16))
    #expect(year.buckets.count == 13)
    #expect(year.buckets.first?.start == date(2025, 9, 1))
    #expect(year.buckets.first?.isPartial == true)
    #expect(year.buckets.last?.isPartial == true)
    #expect(year.buckets[6].isPartial == false)
    let february = try #require(year.buckets.first { utc.component(.month, from: $0.start) == 2 })
    #expect(february.dayCount == 28)
    #expect(abs(february.averageMl - 1200.0 / 28) < 0.001)
    // Septembre 2026 : 15 jours écoulés, aujourd'hui compris (il a une prise).
    #expect(year.buckets.last?.dayCount == 15)
    #expect(year.buckets.last?.averageMl == 40)
}

// MARK: - Chiffres clés

@Test func dashboardAverageLeavesAnEmptyTodayOut() {
    let past = (1...6).map { drink($0, 1400) }
    let emptyToday = snapshot(past, DashboardQuery(period: .week))
    #expect(emptyToday.totals.averageDailyMl == 1400)
    #expect(emptyToday.totals.eligibleDays == 6)
    #expect(emptyToday.totals.trackedDays == 6)
    let withToday = snapshot(past + [drink(0, 700)], DashboardQuery(period: .week))
    #expect(withToday.totals.averageDailyMl == 1300)
    #expect(withToday.totals.totalMl == 9100)
    #expect(withToday.totals.eligibleDays == 7)
}

@Test func dashboardComparisonAgainstThePreviousPeriod() {
    let previous = (7...13).map { drink($0, 1000) }
    let rising = snapshot(previous + (0...6).map { drink($0, 1080) }, DashboardQuery(period: .week))
    #expect(rising.comparison.previousAverageDailyMl == 1000)
    #expect(rising.comparison.averageDailyDeltaPercent == 8)
    let falling = snapshot(previous + (0...6).map { drink($0, 950) }, DashboardQuery(period: .week))
    #expect(falling.comparison.averageDailyDeltaPercent == -5)
}

@Test func dashboardComparisonIsNilWithoutPreviousIntake() {
    #expect(snapshot([drink(0, 500)], DashboardQuery(period: .week)).comparison.averageDailyDeltaPercent == nil)
}

@Test func dashboardGoalOfTheDayBeatsTheDefault() {
    let result = snapshot([drink(1, 1600), drink(2, 1600)], DashboardQuery(period: .week), goals: [1: 1500])
    let byDate = Dictionary(uniqueKeysWithValues: result.days.map { ($0.date, $0) })
    #expect(byDate[day(1)]?.goalMl == 1500)
    #expect(byDate[day(1)]?.reachedGoal == true)
    #expect(byDate[day(2)]?.goalMl == 2000)
    #expect(byDate[day(2)]?.reachedGoal == false)
    #expect(result.totals.goalDays == 1)
    #expect(result.goalMetricsAvailable)
}

@Test func dashboardIgnoresDeletedIntakes() {
    var log = IntakeLog(events: [drink(1, 500, hour: 9), drink(1, 300, hour: 11)])
    log.remove(id: log.events[0].id, at: now)
    let result = Dashboard.snapshot(log: log, query: DashboardQuery(period: .week), now: now,
                                    calendar: utc, defaultGoalMl: 2000)
    #expect(result.totals.totalMl == 300)
}

// MARK: - Filtres

@Test func dashboardDrinkFilterKeepsOnlyThoseDrinks() {
    let events = [drink(1, 500), drink(1, 250, "coffee", factor: 0.8), drink(2, 300, "tea", factor: 0.9)]
    let coffee = snapshot(events, DashboardQuery(period: .week, drinkIDs: ["coffee"]))
    #expect(coffee.totals.totalMl == 200)
    let yesterday = coffee.days.first { $0.date == day(1) }
    #expect(yesterday?.volumeMl == 250)
    #expect(!coffee.goalMetricsAvailable)
    #expect(coffee.presentDrinkIDs == ["water", "coffee", "tea"])
    let water = snapshot(events, DashboardQuery(period: .week, drinkIDs: ["water"]))
    #expect(water.totals.totalMl == 500)
    #expect(water.drinks.isEmpty)
}

@Test func dashboardWeekdayFilterKeepsThoseDays() {
    let events = (0...13).map { drink($0, 1000) }
    let weekend = snapshot(events, DashboardQuery(period: .month, weekdays: DashboardQuery.weekend))
    let weekdays = Set(weekend.days.map { utc.component(.weekday, from: $0.date) })
    #expect(weekdays.isSubset(of: [1, 7]))
    #expect(weekend.allDays.count == 30)
    #expect(weekend.days.count == weekend.allDays.filter(\.isIncluded).count)
    #expect(weekend.buckets.count == weekend.days.count)
    // Du 2 au 15 septembre 2026 : deux week-ends, donc 4 jours à 1 000.
    #expect(weekend.totals.totalMl == 4000)
}

@Test func dashboardFiltersCombine() {
    let events = (0...13).flatMap { [drink($0, 1000), drink($0, 250, "coffee", factor: 0.8)] }
    let result = snapshot(events, DashboardQuery(period: .week, drinkIDs: ["coffee"], weekdays: DashboardQuery.workdays))
    // Du 9 au 15 septembre : 5 jours ouvrés (9, 10, 11, 14, 15).
    #expect(result.days.count == 5)
    #expect(result.totals.totalMl == 1000)
    #expect(result.comparison.averageDailyDeltaPercent == 0)
}

@Test func dashboardFindsTheBarOfADate() {
    let result = snapshot([], DashboardQuery(period: .week, weekdays: DashboardQuery.workdays))
    #expect(result.bucket(at: at(1, hour: 15), calendar: utc)?.start == day(1))   // lundi 14
    #expect(result.bucket(at: at(2), calendar: utc) == nil)                       // dimanche 13, exclu
}

// MARK: - Heures et boissons

@Test func dashboardHourlyUsesTheRetainedCompleteDays() {
    let events = [drink(1, 400, hour: 9), drink(2, 200, hour: 9),
                  drink(2, 300, "coffee", factor: 1, hour: 15), drink(0, 900, hour: 8)]
    let all = snapshot(events, DashboardQuery(period: .week))
    #expect(all.hourly.dayCount == 2)
    #expect(all.hourly.averages[9] == 300)
    #expect(all.hourly.averages[8] == 0)   // aujourd'hui n'est pas un jour complet
    let coffee = snapshot(events, DashboardQuery(period: .week, drinkIDs: ["coffee"]))
    #expect(coffee.hourly.dayCount == 1)
    #expect(coffee.hourly.averages[15] == 300)
}

@Test func dashboardDrinksFollowThePeriodAndFilters() {
    let events = [drink(1, 500), drink(2, 250, "coffee", factor: 0.8), drink(40, 330, "juice", factor: 0.8)]
    #expect(snapshot(events, DashboardQuery(period: .month)).drinks.map(\.drinkID) == ["water", "coffee"])
    #expect(snapshot(events, DashboardQuery(period: .quarter)).drinks.map(\.drinkID) == ["water", "juice", "coffee"])
}

// MARK: - Changements d'heure (Europe/Paris)

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    calendar.firstWeekday = 2
    return calendar
}()

private func parisDate(_ month: Int, _ dayOfMonth: Int, _ hour: Int, _ minute: Int = 0) -> Date {
    paris.date(from: DateComponents(year: 2026, month: month, day: dayOfMonth, hour: hour, minute: minute))!
}

@Test func dashboardDaysSurviveTheSpringDSTChange() {
    // Heure d'été le dimanche 29 mars 2026 : une journée de 23 heures.
    let log = IntakeLog(events: [IntakeEvent(date: parisDate(3, 29, 23, 30), amountMl: 400),
                                 IntakeEvent(date: parisDate(3, 30, 0, 15), amountMl: 300)])
    let result = Dashboard.snapshot(log: log, query: DashboardQuery(period: .week), now: parisDate(3, 31, 12),
                                    calendar: paris, defaultGoalMl: 2000)
    #expect(result.allDays.map { paris.component(.day, from: $0.date) } == [25, 26, 27, 28, 29, 30, 31])
    let allMidnight = result.allDays.allSatisfy { paris.component(.hour, from: $0.date) == 0 }
    #expect(allMidnight)
    #expect(result.allDays[4].hydratedMl == 400)
    #expect(result.allDays[5].hydratedMl == 300)
}

@Test func dashboardDaysSurviveTheAutumnDSTChange() {
    // Heure d'hiver le dimanche 25 octobre 2026 : une journée de 25 heures.
    let log = IntakeLog(events: [IntakeEvent(date: parisDate(10, 25, 23, 30), amountMl: 400),
                                 IntakeEvent(date: parisDate(10, 26, 0, 15), amountMl: 300)])
    let result = Dashboard.snapshot(log: log, query: DashboardQuery(period: .week), now: parisDate(10, 27, 12),
                                    calendar: paris, defaultGoalMl: 2000)
    #expect(result.allDays.map { paris.component(.day, from: $0.date) } == [21, 22, 23, 24, 25, 26, 27])
    #expect(result.allDays[4].hydratedMl == 400)
    #expect(result.allDays[5].hydratedMl == 300)
}

// MARK: - Temps de calcul

@Test func dashboardComputesAYearQuickly() {
    let drinks: [String?] = [nil, "coffee", "tea", nil, "juice", nil, "sparkling", nil]
    var events: [IntakeEvent] = []
    for back in 0..<365 {
        // Aujourd'hui, seulement les prises avant 18 h.
        for slot in 0..<8 where back > 0 || slot < 5 {
            events.append(drink(back, 250, drinks[slot], factor: drinks[slot] == nil ? nil : 0.9, hour: 8 + slot * 2))
        }
    }
    var log = IntakeLog(events: events)
    for back in 0..<365 {
        log.setGoal(2000, on: day(back), calendar: utc, setAt: DayGoal.unknownDate)
    }
    #expect(log.events.count > 2_900)
    var result: DashboardSnapshot?
    let elapsed = ContinuousClock().measure {
        result = Dashboard.snapshot(log: log, query: DashboardQuery(period: .year), now: now,
                                    calendar: utc, defaultGoalMl: 2000)
    }
    #expect(result?.days.count == 365)
    // 50 ms visés sur le simulateur ; budget large ici (Debug, machine de CI partagée).
    #expect(elapsed < .milliseconds(500))
}
```

- [ ] **Step 3: Vérifier qu'ils échouent**

Run: TEST_ONE avec `-only-testing:'HydroBarTests/dashboardQueryRoundTripsThroughJSON()'`
Expected: échec de compilation, `cannot find 'DashboardQuery' in scope`.

- [ ] **Step 4: Logique horaire réutilisable (`HydrationStats.swift`)**

Remplacer la fonction `hourlyAverages` entière (de `/// Quantité moyenne bue à chaque heure (24 valeurs)` jusqu'à son `}` final, juste avant `/// Plus longue suite d'heures creuses`) par :

```swift
    /// Moyenne par heure (24 valeurs) et nombre de jours qui l'ont nourrie.
    struct HourlyPattern: Equatable {
        let averages: [Double]
        let dayCount: Int

        static let empty = HourlyPattern(averages: Array(repeating: 0, count: 24), dayCount: 0)
    }

    /// Accumule les prises heure par heure. La moyenne se fait sur les jours
    /// où au moins une prise réelle a été notée : un jour sans l'app
    /// (vacances, Mac éteint) ne doit pas faire croire que l'on boit moins à
    /// toutes les heures. Les totaux repris de la v1, sans heure réelle, sont
    /// ignorés. Partagé par `hourlyAverages` et le tableau de bord.
    struct HourlyAccumulator {
        private var sums = Array(repeating: 0.0, count: 24)
        private var activeDays = Set<Date>()

        mutating func add(_ event: IntakeEvent, dayStart: Date, calendar: Calendar) {
            guard !event.isAggregate else { return }
            sums[calendar.component(.hour, from: event.date)] += event.hydratedMl
            activeDays.insert(dayStart)
        }

        var pattern: HourlyPattern {
            guard !activeDays.isEmpty else { return HourlyPattern(averages: sums, dayCount: 0) }
            let count = Double(activeDays.count)
            return HourlyPattern(averages: sums.map { $0 / count }, dayCount: activeDays.count)
        }
    }

    /// Quantité moyenne bue à chaque heure, sur les `days` jours complets qui
    /// précèdent `today`.
    static func hourlyAverages(events: [IntakeEvent],
                               days: Int,
                               today: Date,
                               calendar: Calendar = .current) -> HourlyPattern {
        let todayStart = calendar.startOfDay(for: today)
        guard days > 0, let windowStart = calendar.date(byAdding: .day, value: -days, to: todayStart) else {
            return .empty
        }
        var accumulator = HourlyAccumulator()
        for event in events where event.date >= windowStart && event.date < todayStart {
            accumulator.add(event, dayStart: calendar.startOfDay(for: event.date), calendar: calendar)
        }
        return accumulator.pattern
    }
```

Les tests existants (`averagesEachHourOverTheDaysWithData`, `leavesTodayAndImportedTotalsOut`, `hourlyAveragesUseTheHydratedPart`) lisent `result.averages` et `result.dayCount` : ils compilent sans changement. `HourlyPatternView`, elle, type sa propriété en tuple : voir la note ci-dessous.

**Note de compilation :** `HourlyPatternView.swift` déclare `private var pattern: (averages: [Double], dayCount: Int)` et renvoie `HydrationStats.hourlyAverages(…)`. Remplacer seulement le type de cette propriété par `HydrationStats.HourlyPattern` :

```swift
    private var pattern: HydrationStats.HourlyPattern {
```

(La Task 5 remplacera la propriété elle-même.)

- [ ] **Step 5: Répartition sur des prises déjà choisies (`DrinkBreakdown.swift`)**

Remplacer la fonction `slices(events:days:now:calendar:)` par :

```swift
    /// Part comptée par boisson sur les `days` derniers jours, aujourd'hui
    /// compris, de la plus grande à la plus petite. Vide si aucune boisson
    /// autre que l'eau n'a été bue : la carte ne s'affiche pas.
    static func slices(events: [IntakeEvent], days: Int = windowDays, now: Date, calendar: Calendar) -> [Slice] {
        guard let start = calendar.date(byAdding: .day, value: -(days - 1), to: calendar.startOfDay(for: now))
        else { return [] }
        return slices(of: events.filter { $0.date >= start && $0.date <= now })
    }

    /// Répartition de prises déjà choisies (période et filtres du tableau de
    /// bord). Vide si seule l'eau apparaît.
    static func slices(of window: [IntakeEvent]) -> [Slice] {
        guard window.contains(where: { $0.drinkID != nil }) else { return [] }
        let byDrink = Dictionary(grouping: window) { $0.drinkID ?? DrinkCatalog.waterID }.mapValues(\.totalHydratedMl)
        let total = byDrink.values.reduce(0, +)
        guard total > 0 else { return [] }
        return byDrink
            .map { Slice(drinkID: $0.key, hydratedMl: $0.value, share: $0.value / total) }
            .sorted { ($0.hydratedMl, $1.drinkID) > ($1.hydratedMl, $0.drinkID) }
    }
```

- [ ] **Step 6: La requête**

`src/HydroBar/HydroBarCore/DashboardQuery.swift` :

```swift
//
//  DashboardQuery.swift
//  HydroBar
//
//  La requête du tableau de bord (sous-projet 3, spec § 3.1) : une période
//  glissante qui finit aujourd'hui, un filtre de boissons et un filtre de
//  jours de la semaine. Préférence d'affichage : gardée sur l'appareil, sous
//  `dashboardQuery`, jamais synchronisée. Pur.
//

import Foundation

enum DashboardPeriod: String, Codable, CaseIterable, Identifiable {
    case week, month, quarter, half, year

    /// Pas du graphique Volume.
    enum Granularity {
        case day, week, month

        /// Unité de calendrier d'un groupe ; la semaine suit `firstWeekday`.
        var component: Calendar.Component {
            switch self {
            case .day: return .day
            case .week: return .weekOfYear
            case .month: return .month
            }
        }
    }

    var id: String { rawValue }

    /// Nombre de jours de la période, aujourd'hui compris.
    var dayCount: Int {
        switch self {
        case .week: return 7
        case .month: return 30
        case .quarter: return 90
        case .half: return 180
        case .year: return 365
        }
    }

    var granularity: Granularity {
        switch self {
        case .week, .month: return .day
        case .quarter, .half: return .week
        case .year: return .month
        }
    }
}

struct DashboardQuery: Codable, Equatable {
    var period: DashboardPeriod
    /// Boissons retenues (`water` pour l'eau). Vide : toutes.
    private(set) var drinkIDs: Set<String>
    /// Jours retenus (`Calendar.weekday`, 1 = dimanche). Vide : tous.
    private(set) var weekdays: Set<Int>

    static let storageKey = "dashboardQuery"
    static let allWeekdays: Set<Int> = Set(1...7)
    /// Du lundi au vendredi, quel que soit le premier jour de la semaine.
    static let workdays: Set<Int> = [2, 3, 4, 5, 6]
    static let weekend: Set<Int> = [1, 7]

    init(period: DashboardPeriod = .month, drinkIDs: Set<String> = [], weekdays: Set<Int> = []) {
        self.period = period
        self.drinkIDs = drinkIDs
        self.weekdays = Self.normalized(weekdays)
    }

    // MARK: Lecture

    var hasDrinkFilter: Bool { !drinkIDs.isEmpty }
    var hasWeekdayFilter: Bool { !weekdays.isEmpty }
    var isFiltered: Bool { hasDrinkFilter || hasWeekdayFilter }

    func includesDrink(_ drinkID: String) -> Bool {
        drinkIDs.isEmpty || drinkIDs.contains(drinkID)
    }

    func includesWeekday(_ weekday: Int) -> Bool {
        weekdays.isEmpty || weekdays.contains(weekday)
    }

    // MARK: Modifications

    /// « Tout afficher » : la période reste, les filtres partent.
    var withoutFilters: DashboardQuery { DashboardQuery(period: period) }

    func withAllDrinks() -> DashboardQuery {
        DashboardQuery(period: period, weekdays: weekdays)
    }

    func withWeekdays(_ days: Set<Int>) -> DashboardQuery {
        DashboardQuery(period: period, drinkIDs: drinkIDs, weekdays: days)
    }

    /// Coche ou décoche une boisson. Tout décocher revient à « toutes ».
    func togglingDrink(_ drinkID: String) -> DashboardQuery {
        var ids = drinkIDs
        if ids.contains(drinkID) {
            ids.remove(drinkID)
        } else {
            ids.insert(drinkID)
        }
        return DashboardQuery(period: period, drinkIDs: ids, weekdays: weekdays)
    }

    /// Coche ou décoche un jour (tous sont cochés sans filtre). Le dernier
    /// jour coché ne se décoche pas : une requête sans aucun jour ne
    /// montrerait rien.
    func togglingWeekday(_ weekday: Int) -> DashboardQuery {
        var days = weekdays.isEmpty ? Self.allWeekdays : weekdays
        if days.contains(weekday) {
            guard days.count > 1 else { return self }
            days.remove(weekday)
        } else {
            days.insert(weekday)
        }
        return withWeekdays(days)
    }

    /// Hors de 1…7 : ignoré. Les sept jours : pas de filtre.
    private static func normalized(_ days: Set<Int>) -> Set<Int> {
        let valid = days.intersection(allWeekdays)
        return valid == allWeekdays ? [] : valid
    }

    // MARK: Codage

    private enum CodingKeys: String, CodingKey { case period, drinkIDs, weekdays }

    /// Une période inconnue (version plus récente, valeur abîmée) retombe sur
    /// 30 jours ; un champ illisible, sur sa valeur par défaut.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawPeriod = try? container.decodeIfPresent(String.self, forKey: .period)
        self.init(period: rawPeriod.flatMap { DashboardPeriod(rawValue: $0) } ?? .month,
                  drinkIDs: (try? container.decodeIfPresent(Set<String>.self, forKey: .drinkIDs)) ?? [],
                  weekdays: (try? container.decodeIfPresent(Set<Int>.self, forKey: .weekdays)) ?? [])
    }

    // MARK: Mémoire de l'appareil

    static func load(from defaults: UserDefaults) -> DashboardQuery {
        guard let data = defaults.data(forKey: storageKey),
              let query = try? JSONDecoder().decode(DashboardQuery.self, from: data)
        else { return DashboardQuery() }
        return query
    }

    func save(to defaults: UserDefaults) {
        guard let data = try? JSONEncoder().encode(self) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    // MARK: Menu Filtres

    /// Boissons du menu Filtres : celles qu'on peut choisir aujourd'hui, puis
    /// celles qui n'y sont plus (archivées, inconnues) mais qui ont des prises
    /// dans la période ou sont déjà cochées. Sans doublon, ordre stable.
    static func filterableDrinkIDs(selectable: [DrinkKind], present: Set<String>,
                                   selected: Set<String>) -> [String] {
        let base = selectable.map(\.id)
        return base + present.union(selected).subtracting(base).sorted()
    }
}
```

- [ ] **Step 7: L'instantané**

`src/HydroBar/HydroBarCore/Dashboard.swift` :

```swift
//
//  Dashboard.swift
//  HydroBar
//
//  Le calcul du tableau de bord (sous-projet 3, spec § 3.2 et § 3.3), le même
//  sur iPhone et sur Mac. Les prises sont parcourues une seule fois, rangées
//  par jour, et tout le reste en découle. Toutes les sommes sont en part
//  comptée. Pur : le journal, la requête, l'heure et le calendrier sont des
//  paramètres.
//

import Foundation

/// Un jour de la période.
struct DashboardDay: Equatable, Identifiable {
    /// Début de la journée.
    let date: Date
    /// Part comptée des prises retenues par le filtre de boissons.
    let hydratedMl: Double
    /// Volume bu de ces mêmes prises.
    let volumeMl: Double
    /// Objectif de l'époque (`IntakeLog.goal(on:)`), sinon l'objectif par défaut.
    let goalMl: Double
    let intakeCount: Int
    /// Retenu par le filtre de jours. Un jour exclu reste dans `allDays` :
    /// le calendrier l'estompe au lieu de le retirer.
    let isIncluded: Bool

    var reachedGoal: Bool { goalMl > 0 && hydratedMl >= goalMl }
    var id: Date { date }
}

/// Une barre du graphique Volume : un jour, une semaine ou un mois.
struct DashboardBucket: Equatable, Identifiable {
    /// Début du jour, de la semaine (selon `firstWeekday`) ou du mois.
    let start: Date
    /// Moyenne quotidienne comptée sur les jours retenus et écoulés du groupe.
    let averageMl: Double
    /// Objectif moyen de ces jours.
    let goalMl: Double
    /// Jours retenus et écoulés (un aujourd'hui vide n'en fait pas partie).
    let dayCount: Int
    /// Groupe coupé par le début de la période, ou groupe en cours.
    let isPartial: Bool

    var id: Date { start }
}

struct DashboardTotals: Equatable {
    /// Moyenne sur les jours retenus écoulés. Aujourd'hui n'y entre qu'avec
    /// au moins une prise : une matinée vide ne fait pas baisser la moyenne.
    let averageDailyMl: Double
    let totalMl: Double
    /// Jours retenus avec au moins une prise.
    let trackedDays: Int
    /// Jours où l'objectif est atteint, parmi `eligibleDays`.
    let goalDays: Int
    /// Jours qui comptent dans la moyenne.
    let eligibleDays: Int
    /// Objectif moyen de ces jours : la ligne pointillée du graphique.
    let averageGoalMl: Double
}

struct DashboardComparison: Equatable {
    let previousAverageDailyMl: Double
    /// Écart de la moyenne quotidienne avec la période précédente (même
    /// longueur, mêmes filtres), en pour cent arrondi ; `nil` si celle-ci
    /// n'a aucune prise retenue.
    let averageDailyDeltaPercent: Int?
}

struct DashboardSnapshot: Equatable {
    let query: DashboardQuery
    /// Début du premier jour de la période.
    let periodStart: Date
    /// Début d'aujourd'hui, dernier jour de la période.
    let today: Date
    /// Tous les jours de la période, exclus compris, du plus ancien au plus récent.
    let allDays: [DashboardDay]
    /// Les jours retenus par le filtre de jours.
    let days: [DashboardDay]
    let buckets: [DashboardBucket]
    let totals: DashboardTotals
    let comparison: DashboardComparison
    let hourly: HydrationStats.HourlyPattern
    let drinks: [DrinkBreakdown.Slice]
    /// Boissons bues dans la période, filtres ignorés (`water` pour l'eau) :
    /// une boisson archivée reste filtrable tant qu'elle y apparaît.
    let presentDrinkIDs: Set<String>

    /// Faux dès qu'un filtre de boisson est actif : « seulement le café »
    /// n'a pas d'objectif à atteindre.
    var goalMetricsAvailable: Bool { !query.hasDrinkFilter }

    /// Rien de retenu sur la période : les cartes laissent place à l'état vide.
    var isEmpty: Bool { totals.trackedDays == 0 }

    /// La barre qui contient `date`, s'il y en a une (un jour exclu n'en a pas).
    func bucket(at date: Date, calendar: Calendar) -> DashboardBucket? {
        guard let start = calendar.dateInterval(of: query.period.granularity.component, for: date)?.start
        else { return nil }
        return buckets.first { $0.start == start }
    }
}

enum Dashboard {

    static func snapshot(log: IntakeLog, query: DashboardQuery, now: Date, calendar: Calendar,
                         defaultGoalMl: Double) -> DashboardSnapshot {
        let length = query.period.dayCount
        let today = calendar.startOfDay(for: now)
        // Débuts des 2 × length jours (période précédente, puis période
        // courante), puis celui de demain. Le calendrier fait les additions :
        // un jour de changement d'heure dure 23 ou 25 heures.
        let starts = (-(2 * length - 1)...1).map { offset in
            calendar.date(byAdding: .day, value: offset, to: today) ?? today
        }
        let included = starts.dropLast().map { query.includesWeekday(calendar.component(.weekday, from: $0)) }

        // Un seul passage sur les prises, triées par date.
        var perDay = Array(repeating: [IntakeEvent](), count: 2 * length)
        var present = Set<String>()
        var hourly = HydrationStats.HourlyAccumulator()
        let events = log.events
        var index = firstIndex(in: events, notBefore: starts[0])
        var position = 0
        while index < events.count, events[index].date <= now, events[index].date < starts[2 * length] {
            let event = events[index]
            index += 1
            while event.date >= starts[position + 1] { position += 1 }
            let drinkID = event.drinkID ?? DrinkCatalog.waterID
            let isCurrent = position >= length
            if isCurrent { present.insert(drinkID) }
            guard included[position], query.includesDrink(drinkID) else { continue }
            perDay[position].append(event)
            // L'heure se moyenne sur les jours complets, comme avant.
            if isCurrent, starts[position] < today {
                hourly.add(event, dayStart: starts[position], calendar: calendar)
            }
        }

        let allDays = (length..<2 * length).map { offset in
            DashboardDay(date: starts[offset],
                         hydratedMl: perDay[offset].totalHydratedMl,
                         volumeMl: perDay[offset].totalVolumeMl,
                         goalMl: log.goal(on: starts[offset], calendar: calendar) ?? defaultGoalMl,
                         intakeCount: perDay[offset].count,
                         isIncluded: included[offset])
        }
        let days = allDays.filter(\.isIncluded)
        let totals = makeTotals(of: days, today: today, defaultGoalMl: defaultGoalMl)

        // Période précédente : tous ses jours sont écoulés.
        let previous = (0..<length).filter { included[$0] }
        let previousAverage = previous.isEmpty ? 0
            : previous.map { perDay[$0].totalHydratedMl }.reduce(0, +) / Double(previous.count)
        let previousHasIntake = previous.contains { !perDay[$0].isEmpty }
        let delta = previousHasIntake && previousAverage > 0
            ? Int(((totals.averageDailyMl - previousAverage) / previousAverage * 100).rounded())
            : nil

        return DashboardSnapshot(
            query: query,
            periodStart: starts[length],
            today: today,
            allDays: allDays,
            days: days,
            buckets: makeBuckets(of: days, granularity: query.period.granularity,
                                 periodStart: starts[length], today: today, calendar: calendar),
            totals: totals,
            comparison: DashboardComparison(previousAverageDailyMl: previousAverage,
                                            averageDailyDeltaPercent: delta),
            hourly: hourly.pattern,
            drinks: DrinkBreakdown.slices(of: (length..<2 * length).flatMap { perDay[$0] }),
            presentDrinkIDs: present)
    }

    /// Première prise datée de `date` ou après. Les prises sont triées :
    /// recherche dichotomique.
    static func firstIndex(in events: [IntakeEvent], notBefore date: Date) -> Int {
        var low = 0
        var high = events.count
        while low < high {
            let middle = (low + high) / 2
            if events[middle].date < date {
                low = middle + 1
            } else {
                high = middle
            }
        }
        return low
    }

    // MARK: - Détails

    /// Jours qui comptent dans les moyennes : écoulés, et aujourd'hui
    /// seulement s'il a au moins une prise.
    private static func countedDays(_ days: [DashboardDay], today: Date) -> [DashboardDay] {
        days.filter { $0.date < today || $0.intakeCount > 0 }
    }

    private static func meanGoal(_ days: [DashboardDay]) -> Double? {
        days.isEmpty ? nil : days.map(\.goalMl).reduce(0, +) / Double(days.count)
    }

    private static func makeTotals(of days: [DashboardDay], today: Date, defaultGoalMl: Double) -> DashboardTotals {
        let counted = countedDays(days, today: today)
        let countedTotal = counted.map(\.hydratedMl).reduce(0, +)
        return DashboardTotals(
            averageDailyMl: counted.isEmpty ? 0 : countedTotal / Double(counted.count),
            totalMl: days.map(\.hydratedMl).reduce(0, +),
            trackedDays: days.filter { $0.intakeCount > 0 }.count,
            goalDays: counted.filter(\.reachedGoal).count,
            eligibleDays: counted.count,
            averageGoalMl: meanGoal(counted) ?? meanGoal(days) ?? defaultGoalMl)
    }

    private static func makeBuckets(of days: [DashboardDay], granularity: DashboardPeriod.Granularity,
                                    periodStart: Date, today: Date, calendar: Calendar) -> [DashboardBucket] {
        if granularity == .day {
            return days.map { day in
                DashboardBucket(start: day.date, averageMl: day.hydratedMl, goalMl: day.goalMl,
                                dayCount: countedDays([day], today: today).count, isPartial: day.date == today)
            }
        }
        var result: [DashboardBucket] = []
        var group: [DashboardDay] = []
        var interval: DateInterval?
        func flush() {
            guard let interval, !group.isEmpty else { return }
            let counted = countedDays(group, today: today)
            result.append(DashboardBucket(
                start: interval.start,
                averageMl: counted.isEmpty ? 0 : counted.map(\.hydratedMl).reduce(0, +) / Double(counted.count),
                goalMl: meanGoal(counted) ?? meanGoal(group) ?? 0,
                dayCount: counted.count,
                isPartial: interval.start < periodStart || interval.end > today))
        }
        for day in days {
            if let current = interval, day.date < current.end {
                group.append(day)
                continue
            }
            flush()
            interval = calendar.dateInterval(of: granularity.component, for: day.date)
            group = [day]
        }
        flush()
        return result
    }
}
```

- [ ] **Step 8: Vérifier que les tests passent**

Run: TEST
Expected: `TEST SUCCEEDED`. COUNT : `"passedTests" : 484`, `"failedTests" : 0` (460 + 24).

Si `dashboardComputesAYearQuickly` dépasse 500 ms, ne pas relever le budget : mesurer d'abord (`print(elapsed)` provisoire) et chercher un calcul de calendrier fait par prise au lieu de par jour.

- [ ] **Step 9: Gardes et lint**

Run: GUARDS, puis LINT.
Expected: les deux scripts sortent sans message d'erreur ; LINT n'affiche aucune ligne `: error:`.

- [ ] **Step 10: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-dashboard" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/DashboardQuery.swift src/HydroBar/HydroBarCore/Dashboard.swift \
  src/HydroBar/HydroBarCore/HydrationStats.swift src/HydroBar/HydroBarCore/DrinkBreakdown.swift \
  src/HydroBar/HydroBarUI/HourlyPatternView.swift \
  src/HydroBar/HydroBarTests/DashboardQueryTests.swift src/HydroBar/HydroBarTests/DashboardSnapshotTests.swift
git commit -m "$(cat <<'MSG'
Tableau de bord : requête et instantané (Core)

DashboardQuery (période glissante, filtres de boissons et de jours, mémoire
sur l'appareil) et Dashboard.snapshot : un passage sur les prises, jours,
groupes par jour, semaine ou mois, moyenne sans un aujourd'hui vide,
comparaison, heures et boissons sur la période. La logique horaire et la
répartition des boissons sont partagées avec les anciennes cartes.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
)"
```

---

### Task 2: Détail d'un jour (Core)

**Files:**
- Create: `src/HydroBar/HydroBarCore/DayDetail.swift`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (par ADD_STRINGS)
- Test: `src/HydroBar/HydroBarTests/DayDetailTests.swift`

**Interfaces:**
- Consumes : `Dashboard.firstIndex(in:notBefore:)` (Task 1) ; `IntakeLog.goal(on:calendar:)`, `IntakeLog.customDrinks` ; `HydrationStore.addPast(amountMl:at:drink:goalMl:)`, `remove(id:)`, `undo()`, `changes`, `isReadOnly` ; `DrinkCatalog.builtIn(_:)`, `water`, `displayName(_:)`.
- Produces :
  - `struct DayDetail: Equatable { day: Date; entries: [Entry]; hydratedMl, volumeMl, goalMl: Double; hasRecordedGoal: Bool; var reachedGoal: Bool; var progress: Double }`, `struct DayDetail.Entry: Equatable, Identifiable { event: IntakeEvent; drink: DrinkKind; var id: UUID }`
  - `static func DayDetail.make(log: IntakeLog, day: Date, calendar: Calendar, defaultGoalMl: Double) -> DayDetail`
  - `static func DayDetail.allowedDates(for day: Date, now: Date, calendar: Calendar) -> ClosedRange<Date>?` (nil pour un jour futur)
  - `static func DayDetail.defaultEntryDate(for day: Date, now: Date, calendar: Calendar) -> Date`
  - `DrinkCatalog.unknownSymbol`, `DrinkCatalog.unknown(id:) -> DrinkKind`, `DrinkCatalog.resolveShowingUnknown(_ drinkID: String?, custom: [DrinkKind]) -> DrinkKind`, `DrinkCatalog.isUnknown(_ drink: DrinkKind, custom: [DrinkKind]) -> Bool`

**Pourquoi un second repli.** `DrinkCatalog.resolve` affiche une boisson inconnue (venue d'une version plus récente) comme de l'eau : c'est voulu pour le formulaire, les presets et le widget, et ce plan n'y touche pas. Le détail d'un jour et les cartes du tableau de bord montrent l'historique : ils disent « Boisson inconnue » (spec § 3.4) au lieu de faire passer un café pour de l'eau.

- [ ] **Step 1: Tests (qui échouent)**

`src/HydroBar/HydroBarTests/DayDetailTests.swift` :

```swift
//
//  DayDetailTests.swift
//  HydroBarTests
//
//  Détail d'un jour (spec § 3.4) : prises triées, boissons résolues jusqu'à
//  « Boisson inconnue », objectif de l'époque, formulaire limité au jour,
//  ajout, suppression et annulation par HydrationStore, lecture seule.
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

/// Mardi 15 septembre 2026, 18 h, en UTC.
private let now = utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 18))!

private func day(_ back: Int) -> Date {
    utc.date(byAdding: .day, value: -back, to: utc.startOfDay(for: now))!
}

private func at(_ back: Int, _ hour: Int) -> Date {
    utc.date(byAdding: .hour, value: hour, to: day(back))!
}

@Test func dayDetailListsTheDayInTimeOrder() {
    let kombucha = DrinkKind(id: "K", name: "Kombucha", symbol: "leaf.fill", tint: DrinkPalette.violet,
                             factor: 0.9, archived: true, modifiedAt: .distantPast)
    var log = IntakeLog(events: [
        IntakeEvent(date: at(2, 15), amountMl: 300, drinkID: "coffee", factor: 0.8),
        IntakeEvent(date: at(2, 9), amountMl: 500),
        IntakeEvent(date: at(2, 20), amountMl: 250, drinkID: "from-the-future", factor: 1),
        IntakeEvent(date: at(2, 12), amountMl: 330, drinkID: "K", factor: 0.9),
        IntakeEvent(date: at(1, 9), amountMl: 999),
        IntakeEvent(date: day(2).addingTimeInterval(-1), amountMl: 999),
    ], customDrinks: [kombucha])
    let removed = IntakeEvent(date: at(2, 10), amountMl: 777)
    log.add(removed)
    log.remove(id: removed.id, at: now)

    let detail = DayDetail.make(log: log, day: at(2, 17), calendar: utc, defaultGoalMl: 2000)
    #expect(detail.day == day(2))
    #expect(detail.entries.map(\.event.amountMl) == [500, 330, 300, 250])
    #expect(detail.entries.map(\.drink.id) == ["water", "K", "coffee", "from-the-future"])
    // Une boisson perso archivée garde son nom dans l'historique.
    #expect(detail.entries[1].drink.name == "Kombucha")
    #expect(DrinkCatalog.isUnknown(detail.entries[3].drink, custom: log.customDrinks))
    #expect(detail.volumeMl == 1380)
    #expect(abs(detail.hydratedMl - (500 + 297 + 240 + 250)) < 0.001)
}

@Test func dayDetailFallsBackToAnUnknownDrink() {
    let unknown = DrinkCatalog.resolveShowingUnknown("from-the-future", custom: [])
    #expect(unknown.id == "from-the-future")
    #expect(unknown.symbol == DrinkCatalog.unknownSymbol)
    #expect(unknown.archived)
    #expect(!unknown.name.isEmpty)
    #expect(DrinkCatalog.displayName(unknown) == unknown.name)
    #expect(DrinkCatalog.isUnknown(unknown, custom: []))
    #expect(DrinkCatalog.resolveShowingUnknown(nil, custom: []) == DrinkCatalog.water)
    #expect(DrinkCatalog.resolveShowingUnknown("tea", custom: []).id == "tea")
    #expect(!DrinkCatalog.isUnknown(DrinkCatalog.water, custom: []))
    // Le repli historique ne change pas : formulaire, presets et widget gardent l'eau.
    #expect(DrinkCatalog.resolve("from-the-future", custom: []) == DrinkCatalog.water)
}

@Test func dayDetailKeepsTheGoalOfThatDay() {
    var log = IntakeLog(events: [IntakeEvent(date: at(3, 10), amountMl: 1600)])
    log.setGoal(1500, on: day(3), calendar: utc, setAt: DayGoal.unknownDate)
    let noted = DayDetail.make(log: log, day: day(3), calendar: utc, defaultGoalMl: 2500)
    #expect(noted.goalMl == 1500)
    #expect(noted.hasRecordedGoal)
    #expect(noted.reachedGoal)
    let unnoted = DayDetail.make(log: log, day: day(4), calendar: utc, defaultGoalMl: 2500)
    #expect(unnoted.goalMl == 2500)
    #expect(!unnoted.hasRecordedGoal)
    #expect(unnoted.entries.isEmpty)
    #expect(unnoted.progress == 0)
}

@Test func dayDetailFormStaysWithinTheDay() throws {
    let past = try #require(DayDetail.allowedDates(for: at(3, 15), now: now, calendar: utc))
    #expect(past.lowerBound == day(3))
    #expect(past.upperBound == day(2).addingTimeInterval(-1))
    #expect(DayDetail.defaultEntryDate(for: day(3), now: now, calendar: utc) == at(3, 12))
    // Aujourd'hui : jusqu'à maintenant, une heure plus tôt par défaut.
    let today = try #require(DayDetail.allowedDates(for: now, now: now, calendar: utc))
    #expect(today == day(0)...now)
    #expect(DayDetail.defaultEntryDate(for: day(0), now: now, calendar: utc) == at(0, 17))
    let justAfterMidnight = day(0).addingTimeInterval(20 * 60)
    #expect(DayDetail.defaultEntryDate(for: day(0), now: justAfterMidnight, calendar: utc) == day(0))
    // Demain : rien à ajouter.
    #expect(DayDetail.allowedDates(for: day(-1), now: now, calendar: utc) == nil)
}

@Test func dayDetailAddsToAPastDayWithItsOwnGoal() throws {
    var log = IntakeLog()
    log.setGoal(1500, on: day(3), calendar: utc, setAt: DayGoal.unknownDate)
    let store = HydrationStore(log: log, calendar: utc, now: { now })
    let range = try #require(DayDetail.allowedDates(for: day(3), now: now, calendar: utc))
    #expect(store.addPast(amountMl: 400, at: range.upperBound, goalMl: 2500) != nil)
    #expect(store.addPast(amountMl: 300, at: at(4, 12), goalMl: 2500) != nil)
    let detail = DayDetail.make(log: store.log, day: day(3), calendar: utc, defaultGoalMl: 2500)
    #expect(detail.entries.map(\.event.amountMl) == [400])
    // L'objectif de l'époque reste ; un jour sans objectif noté prend celui donné.
    #expect(detail.goalMl == 1500)
    #expect(store.log.goal(on: day(4), calendar: utc) == 2500)
    #expect(store.addPast(amountMl: 300, at: now.addingTimeInterval(60), goalMl: 2500) == nil)
}

@Test func dayDetailRemovesAPastDrinkAndUndoes() {
    let old = IntakeEvent(date: at(5, 9), amountMl: 500)
    let store = HydrationStore(log: IntakeLog(events: [old]), calendar: utc, now: { now })
    var received: [HydrationStore.Change] = []
    let subscription = store.changes.sink { received.append($0) }
    defer { subscription.cancel() }

    #expect(store.remove(id: old.id) != nil)
    // `.removed` est ce que la synchro envoie déjà.
    #expect(received == [.removed([old], deletedAt: now)])
    #expect(DayDetail.make(log: store.log, day: day(5), calendar: utc, defaultGoalMl: 2000).entries.isEmpty)
    #expect(store.undo())
    let restored = DayDetail.make(log: store.log, day: day(5), calendar: utc, defaultGoalMl: 2000)
    #expect(restored.entries.map(\.event.id) == [old.id])
}

@Test func dayDetailRefusesChangesOnANewerLog() {
    let store = HydrationStore(log: .placeholder(forNewerVersion: IntakeLog.currentVersion + 1),
                               calendar: utc, now: { now })
    #expect(store.isReadOnly)
    #expect(store.addPast(amountMl: 300, at: at(2, 12), goalMl: 2000) == nil)
    #expect(store.remove(id: UUID()) == nil)
    #expect(store.log.events.isEmpty)
}
```

- [ ] **Step 2: Vérifier qu'ils échouent**

Run: TEST_ONE avec `-only-testing:'HydroBarTests/dayDetailListsTheDayInTimeOrder()'`
Expected: échec de compilation, `cannot find 'DayDetail' in scope`.

- [ ] **Step 3: Le détail**

`src/HydroBar/HydroBarCore/DayDetail.swift` :

```swift
//
//  DayDetail.swift
//  HydroBar
//
//  Le détail d'un jour du tableau de bord (sous-projet 3, spec § 3.4) : ses
//  prises, triées par heure, avec leur boisson ; ses totaux ; l'objectif de
//  l'époque. Corriger un jour passé réutilise HydrationStore (addPast,
//  remove, undo) : aucun nouveau type d'enregistrement. Pur.
//

import Foundation

struct DayDetail: Equatable {
    struct Entry: Equatable, Identifiable {
        let event: IntakeEvent
        /// Boisson résolue pour l'historique : « Boisson inconnue » plutôt
        /// que de l'eau pour un identifiant que cette version ignore.
        let drink: DrinkKind

        var id: UUID { event.id }
    }

    /// Début du jour.
    let day: Date
    /// Prises non supprimées du jour, de la plus ancienne à la plus récente.
    let entries: [Entry]
    let hydratedMl: Double
    let volumeMl: Double
    /// Objectif noté pour ce jour, sinon l'objectif par défaut.
    let goalMl: Double
    let hasRecordedGoal: Bool

    var reachedGoal: Bool { goalMl > 0 && hydratedMl >= goalMl }
    var progress: Double { goalMl > 0 ? hydratedMl / goalMl : 0 }

    static func make(log: IntakeLog, day: Date, calendar: Calendar, defaultGoalMl: Double) -> DayDetail {
        let start = calendar.startOfDay(for: day)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start
        let events = log.events
        var index = Dashboard.firstIndex(in: events, notBefore: start)
        var dayEvents: [IntakeEvent] = []
        while index < events.count, events[index].date < end {
            dayEvents.append(events[index])
            index += 1
        }
        let recorded = log.goal(on: start, calendar: calendar)
        return DayDetail(
            day: start,
            entries: dayEvents.map { event in
                Entry(event: event,
                      drink: DrinkCatalog.resolveShowingUnknown(event.drinkID, custom: log.customDrinks))
            },
            hydratedMl: dayEvents.totalHydratedMl,
            volumeMl: dayEvents.totalVolumeMl,
            goalMl: recorded ?? defaultGoalMl,
            hasRecordedGoal: recorded != nil)
    }

    // MARK: Formulaire d'ajout

    /// Heures permises pour une prise ajoutée à ce jour : de minuit à la
    /// dernière seconde du jour, sans dépasser maintenant. `nil` pour un jour
    /// à venir.
    static func allowedDates(for day: Date, now: Date, calendar: Calendar) -> ClosedRange<Date>? {
        let start = calendar.startOfDay(for: day)
        guard start <= now, let next = calendar.date(byAdding: .day, value: 1, to: start) else { return nil }
        return start...min(next.addingTimeInterval(-1), now)
    }

    /// Heure proposée : midi pour un jour passé ; pour aujourd'hui, une heure
    /// plus tôt (comme le formulaire du journal), pas avant minuit.
    static func defaultEntryDate(for day: Date, now: Date, calendar: Calendar) -> Date {
        guard let range = allowedDates(for: day, now: now, calendar: calendar) else { return now }
        if calendar.isDate(range.lowerBound, inSameDayAs: now) {
            return max(range.lowerBound, now.addingTimeInterval(-3600))
        }
        // `bySettingHour` et non « + 12 h » : un jour de changement d'heure.
        let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: range.lowerBound) ?? range.lowerBound
        return min(max(noon, range.lowerBound), range.upperBound)
    }
}

// MARK: - Boisson inconnue

extension DrinkCatalog {
    static let unknownSymbol = "questionmark.circle.fill"

    /// Une boisson qu'aucun catalogue ne connaît (créée par une version plus
    /// récente, ou une perso jamais reçue). Archivée : elle n'entre dans
    /// aucun sélecteur. Son nom est déjà traduit : `displayName` le rend tel quel.
    static func unknown(id: String) -> DrinkKind {
        DrinkKind(id: id,
                  name: String(localized: "Unknown Drink",
                               comment: "Name shown for a drink this version of HydroBar does not know"),
                  symbol: unknownSymbol, tint: DrinkPalette.waterLight, factor: 1,
                  archived: true, modifiedAt: Date(timeIntervalSince1970: 0))
    }

    /// Comme `resolve`, mais pour l'historique : un identifiant inconnu donne
    /// « Boisson inconnue » et non de l'eau.
    static func resolveShowingUnknown(_ drinkID: String?, custom: [DrinkKind]) -> DrinkKind {
        guard let drinkID else { return water }
        return builtIn(drinkID) ?? custom.first { $0.id == drinkID } ?? unknown(id: drinkID)
    }

    static func isUnknown(_ drink: DrinkKind, custom: [DrinkKind]) -> Bool {
        builtIn(drink.id) == nil && !custom.contains { $0.id == drink.id }
    }
}
```

- [ ] **Step 4: La chaîne**

`build/strings-t2.json` :

```json
[
  {"key": "Unknown Drink", "comment": "Name shown for a drink this version of HydroBar does not know",
   "de": "Unbekanntes Getränk", "es": "Bebida desconocida", "fr": "Boisson inconnue", "it": "Bevanda sconosciuta",
   "ja": "不明な飲み物", "nl": "Onbekend drankje", "pt": "Bebida desconhecida", "zh-Hans": "未知饮品"}
]
```

Run: ADD_STRINGS avec `build/strings-t2.json`, puis STRINGS.
Expected: `✓ 1 clé(s) dans …` ; STRINGS n'affiche rien.

- [ ] **Step 5: Vérifier que les tests passent**

Run: TEST, puis COUNT.
Expected: `TEST SUCCEEDED` ; `"passedTests" : 491`, `"failedTests" : 0`.

- [ ] **Step 6: Gardes, lint, commit**

Run: GUARDS, LINT (aucune erreur), puis :

```bash
test "$(git branch --show-current)" = "aedhx/ios-dashboard" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/DayDetail.swift src/HydroBar/HydroBarTests/DayDetailTests.swift \
  src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "$(cat <<'MSG'
Tableau de bord : détail d'un jour (Core)

DayDetail : prises du jour triées par heure, boissons résolues avec un
repli « Boisson inconnue » propre à l'historique, totaux et objectif de
l'époque, plage d'heures du formulaire limitée au jour. Ajout, suppression
et annulation passent par HydrationStore, testés avec l'émission de
.removed et la lecture seule.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
)"
```

---

### Task 3: Barre de requête et chiffres clés (UI)

**Files:**
- Create: `src/HydroBar/HydroBarUI/DashboardText.swift`
- Create: `src/HydroBar/HydroBarUI/DashboardQueryBar.swift`
- Create: `src/HydroBar/HydroBarUI/DashboardFigures.swift`
- Modify: `src/HydroBar/HydroBarUI/StatsComponents.swift` (`KPICardView` seulement)
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (par ADD_STRINGS)
- Test: `src/HydroBar/HydroBarTests/DashboardTextTests.swift`

**Interfaces:**
- Consumes : `DashboardPeriod`, `DashboardQuery` (Task 1), `DashboardSnapshot.totals`, `.comparison`, `.goalMetricsAvailable` (Task 1) ; `manager.selectedUnit.formattedNumber(ml:)`, `.symbol`.
- Produces :
  - `enum DashboardText` : `shortLabel(_:) -> String`, `longLabel(_:) -> String`, `workdaysLabel`, `weekendLabel`, `samePeriodLabel` (`static var … : String`), `orderedWeekdays(_ calendar: Calendar) -> [Int]`, `drinkSummary(names: [String]) -> String?`, `weekdaySummary(_ weekdays: Set<Int>, calendar: Calendar) -> String?`, `comparison(deltaPercent: Int?, locale: Locale = .current) -> String?`, `dayValue(hydrated: String, goal: String?) -> String`
  - `struct DashboardQueryBar: View` : `init(query: Binding<DashboardQuery>, drinks: [DrinkKind], drinkName: @escaping (DrinkKind) -> String)`
  - `struct DashboardFigures: View` : `init(manager: HydrationManager, snapshot: DashboardSnapshot)`
  - `KPICardView(title:value:unit:icon:detail:detailIsRise:)` — `detail: String? = nil`, `detailIsRise: Bool = false` ; la carte remplit la hauteur proposée (cartes voisines de même hauteur).

**Ce que voit l'utilisateur (spec § 4.1, § 4.2).** Un contrôle segmenté « 7 j · 30 j · 3 m · 6 m · 1 an » (libellés VoiceOver longs : « 7 derniers jours »…) et un bouton Filtres en icône, plein quand un filtre est actif. Le menu Filtres a deux sections : Boissons (« Toutes les boissons », puis chaque boisson à cocher) et Jours de la semaine (« Tous les jours », « Jours ouvrés », « Week-end », puis les 7 jours dans l'ordre du calendrier de l'utilisateur). Le menu reste ouvert entre deux coches (`menuActionDismissBehavior(.disabled)`). Sous la barre, des pastilles résument les filtres actifs, suivies de « Tout afficher ». En dessous : la carte Moyenne, pleine largeur, avec la comparaison (verte seulement si elle monte) ; puis Total et, si `goalMetricsAvailable`, Objectif atteint (« 18 / 30 »), de même hauteur.

- [ ] **Step 1: Tests des textes (qui échouent)**

Les tests ne comparent pas de phrases anglaises : l'app hôte des tests suit la langue de la machine. Ils vérifient les branches, les nombres et l'ordre des jours (calendrier en `en_US`, dont les noms de jours ne dépendent pas de l'app).

`src/HydroBar/HydroBarTests/DashboardTextTests.swift` :

```swift
//
//  DashboardTextTests.swift
//  HydroBarTests
//
//  Textes du tableau de bord (spec § 8, « Interface ») : libellés de période,
//  pastilles de filtre, comparaison, valeur lue par VoiceOver.
//

import Testing
import Foundation
@testable import HydroBar

@Test func dashboardPeriodLabelsAreDistinct() {
    let short = DashboardPeriod.allCases.map(DashboardText.shortLabel)
    let long = DashboardPeriod.allCases.map(DashboardText.longLabel)
    #expect(Set(short).count == DashboardPeriod.allCases.count)
    #expect(Set(long).count == DashboardPeriod.allCases.count)
    let noneEmpty = (short + long).allSatisfy { !$0.isEmpty }
    #expect(noneEmpty)
}

@Test func dashboardDrinkChipSummary() {
    #expect(DashboardText.drinkSummary(names: []) == nil)
    #expect(DashboardText.drinkSummary(names: ["Coffee", "Tea"]) == "Coffee, Tea")
    #expect(DashboardText.drinkSummary(names: ["A", "B", "C"]) == "A, B, C")
    #expect(DashboardText.drinkSummary(names: ["A", "B", "C", "D", "E"]) == "A, B +3")
}

@Test func dashboardWeekdayChipSummary() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.locale = Locale(identifier: "en_US")
    calendar.firstWeekday = 2
    #expect(DashboardText.weekdaySummary([], calendar: calendar) == nil)
    #expect(DashboardText.weekdaySummary(DashboardQuery.workdays, calendar: calendar) == DashboardText.workdaysLabel)
    #expect(DashboardText.weekdaySummary(DashboardQuery.weekend, calendar: calendar) == DashboardText.weekendLabel)
    #expect(DashboardText.weekdaySummary([4, 2], calendar: calendar) == "Mon, Wed")
    #expect(DashboardText.weekdaySummary([1, 2], calendar: calendar) == "Mon, Sun")
    #expect(DashboardText.orderedWeekdays(calendar) == [2, 3, 4, 5, 6, 7, 1])
    calendar.firstWeekday = 1
    #expect(DashboardText.weekdaySummary([1, 2], calendar: calendar) == "Sun, Mon")
}

@Test func dashboardComparisonText() throws {
    let english = Locale(identifier: "en_US")
    #expect(DashboardText.comparison(deltaPercent: nil, locale: english) == nil)
    let rise = try #require(DashboardText.comparison(deltaPercent: 8, locale: english))
    #expect(rise.contains("+8%"))
    let fall = try #require(DashboardText.comparison(deltaPercent: -5, locale: english))
    #expect(fall.contains("5%"))
    #expect(!fall.contains("+"))
    #expect(DashboardText.comparison(deltaPercent: 0, locale: english) == DashboardText.samePeriodLabel)
}

@Test func dashboardDayValueForVoiceOver() {
    #expect(DashboardText.dayValue(hydrated: "1.2 L", goal: nil) == "1.2 L")
    let both = DashboardText.dayValue(hydrated: "1.2 L", goal: "2 L")
    #expect(both.contains("1.2 L"))
    #expect(both.contains("2 L"))
    #expect(both != "1.2 L")
}
```

- [ ] **Step 2: Vérifier qu'ils échouent**

Run: TEST_ONE avec `-only-testing:'HydroBarTests/dashboardComparisonText()'`
Expected: échec de compilation, `cannot find 'DashboardText' in scope`.

- [ ] **Step 3: Les textes**

`src/HydroBar/HydroBarUI/DashboardText.swift` :

```swift
//
//  DashboardText.swift
//  HydroBar
//
//  Les textes du tableau de bord, calculés hors des vues pour être testés :
//  libellés de période, pastilles de filtre, comparaison, valeur d'une barre
//  ou d'une case pour VoiceOver.
//

import Foundation

enum DashboardText {

    // MARK: Période

    /// Segment du contrôle de période.
    static func shortLabel(_ period: DashboardPeriod) -> String {
        switch period {
        case .week: return String(localized: "7 d", comment: "Dashboard period control: 7 days (keep it very short)")
        case .month: return String(localized: "30 d", comment: "Dashboard period control: 30 days (keep it very short)")
        case .quarter: return String(localized: "3 mo", comment: "Dashboard period control: 3 months (keep it very short)")
        case .half: return String(localized: "6 mo", comment: "Dashboard period control: 6 months (keep it very short)")
        case .year: return String(localized: "1 yr", comment: "Dashboard period control: 1 year (keep it very short)")
        }
    }

    /// Libellé VoiceOver du segment.
    static func longLabel(_ period: DashboardPeriod) -> String {
        switch period {
        case .week: return String(localized: "Last 7 days", comment: "Dashboard period, read by VoiceOver")
        case .month: return String(localized: "Last 30 days", comment: "Dashboard period, read by VoiceOver")
        case .quarter: return String(localized: "Last 3 months", comment: "Dashboard period, read by VoiceOver")
        case .half: return String(localized: "Last 6 months", comment: "Dashboard period, read by VoiceOver")
        case .year: return String(localized: "Last 12 months", comment: "Dashboard period, read by VoiceOver")
        }
    }

    // MARK: Filtres

    static var workdaysLabel: String {
        String(localized: "Weekdays", comment: "Dashboard filter: Monday to Friday")
    }

    static var weekendLabel: String {
        String(localized: "Weekend", comment: "Dashboard filter: Saturday and Sunday")
    }

    /// Les jours (`Calendar.weekday`) à partir du premier jour de la semaine
    /// de l'utilisateur.
    static func orderedWeekdays(_ calendar: Calendar) -> [Int] {
        (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }
    }

    /// Pastille des boissons : jusqu'à trois noms, sinon deux et « +N ».
    static func drinkSummary(names: [String]) -> String? {
        guard !names.isEmpty else { return nil }
        guard names.count > 3 else { return names.joined(separator: ", ") }
        return names.prefix(2).joined(separator: ", ") + " +\(names.count - 2)"
    }

    /// Pastille des jours : « Jours ouvrés », « Week-end », ou les jours
    /// choisis en abrégé, dans l'ordre de la semaine de l'utilisateur.
    static func weekdaySummary(_ weekdays: Set<Int>, calendar: Calendar) -> String? {
        guard !weekdays.isEmpty else { return nil }
        if weekdays == DashboardQuery.workdays { return workdaysLabel }
        if weekdays == DashboardQuery.weekend { return weekendLabel }
        let symbols = calendar.shortWeekdaySymbols
        return orderedWeekdays(calendar)
            .filter(weekdays.contains)
            .map { symbols[$0 - 1] }
            .joined(separator: ", ")
    }

    // MARK: Chiffres

    static var samePeriodLabel: String {
        String(localized: "Same as previous period", comment: "Dashboard: the daily average did not change")
    }

    /// « +8 % vs période précédente ». Le signe est toujours écrit ; aucune
    /// couleur ni aucun mot de jugement ici (la vue met le vert à la hausse).
    static func comparison(deltaPercent: Int?, locale: Locale = .current) -> String? {
        guard let delta = deltaPercent else { return nil }
        guard delta != 0 else { return samePeriodLabel }
        let percent = (Double(delta) / 100)
            .formatted(.percent.sign(strategy: .always()).locale(locale))
        return String(format: String(localized: "%@ vs previous period",
                                     comment: "Dashboard comparison; %@ is a signed percentage like +8 %"),
                      percent)
    }

    /// Valeur d'une barre ou d'une case : « 1,2 L, objectif 2 L », ou le
    /// volume seul quand l'objectif n'a pas de sens (filtre de boisson).
    static func dayValue(hydrated: String, goal: String?) -> String {
        guard let goal else { return hydrated }
        return String(format: String(localized: "%1$@, goal %2$@",
                                     comment: "Dashboard bar or day value: amount counted, then the goal"),
                      hydrated, goal)
    }
}
```

- [ ] **Step 4: Carte de chiffre avec ligne de détail (`StatsComponents.swift`)**

Remplacer la structure `KPICardView` entière (de `// MARK: - KPICardView` jusqu'à la ligne `// MARK: - StatsSection` exclue) par :

```swift
// MARK: - KPICardView
struct KPICardView: View {
    let title: String
    let value: String
    let unit: String
    let icon: String
    /// Ligne sous la valeur (la comparaison du tableau de bord).
    var detail: String?
    /// Vert pour une hausse ; neutre sinon, jamais de rouge (spec § 4.2).
    var detailIsRise = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Icône et Titre en haut
            HStack(spacing: 6) {
                Image(systemName: icon)
                    #if os(iOS)
                    .font(StatsFont.caption)
                    #else
                    .font(Theme.Font.caption)
                    #endif
                    .foregroundColor(.secondary)

                Text(title)
                    #if os(iOS)
                    .font(StatsFont.captionMedium)
                    #else
                    .font(Theme.Font.captionMedium)
                    #endif
                    .foregroundColor(.secondary)
            }

            Spacer(minLength: 0)

            // Valeur en grand et gras
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    #if os(iOS)
                    .font(BrandFonts.display(26, weight: .bold, relativeTo: .title))
                    .monospacedDigit()
                    #else
                    .font(Theme.Font.kpiValue)
                    #endif
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    // 280 pt de large sur Mac, grandes tailles de texte sur iPhone.
                    .minimumScaleFactor(0.6)

                if !unit.isEmpty {
                    Text(unit)
                        #if os(iOS)
                        .font(StatsFont.controlMedium)
                        #else
                        .font(Theme.Font.controlMedium)
                        #endif
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            if let detail {
                Text(verbatim: detail)
                    #if os(iOS)
                    .font(StatsFont.footnoteEmphasis)
                    .foregroundStyle(detailIsRise ? Brand.goal : Brand.labelOnDark2)
                    #else
                    .font(Theme.Font.footnoteEmphasis)
                    .foregroundStyle(detailIsRise ? Theme.goal : Color.secondary)
                    #endif
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        // Toute la hauteur proposée : deux cartes côte à côte, sous
        // `fixedSize(vertical:)`, ont la même hauteur.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(16)
        #if os(iOS)
        .statCardBackground()
        #else
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(
            // strokeBorder : le trait reste dans la tuile, sur la marge commune.
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
        )
        #endif
        .accessibilityElement(children: .combine)
    }
}

```

- [ ] **Step 5: Les chiffres clés**

`src/HydroBar/HydroBarUI/DashboardFigures.swift` :

```swift
//
//  DashboardFigures.swift
//  HydroBar
//
//  Chiffres clés du tableau de bord (spec § 4.2) : la moyenne par jour et sa
//  comparaison, le total, et les jours où l'objectif est atteint quand
//  l'objectif a un sens (aucun filtre de boisson).
//

import SwiftUI

struct DashboardFigures: View {
    @ObservedObject var manager: HydrationManager
    let snapshot: DashboardSnapshot

    var body: some View {
        let totals = snapshot.totals
        let delta = snapshot.comparison.averageDailyDeltaPercent
        VStack(spacing: Theme.Spacing.tile) {
            KPICardView(title: String(localized: "Average", comment: "KPI card title for daily average"),
                        value: number(totals.averageDailyMl),
                        unit: manager.selectedUnit.symbol,
                        icon: "chart.line.uptrend.xyaxis",
                        detail: DashboardText.comparison(deltaPercent: delta),
                        detailIsRise: (delta ?? 0) > 0)

            HStack(spacing: Theme.Spacing.tile) {
                KPICardView(title: String(localized: "Total", comment: "Dashboard KPI: total counted over the period"),
                            value: number(totals.totalMl),
                            unit: manager.selectedUnit.symbol,
                            icon: "drop.fill")
                if snapshot.goalMetricsAvailable {
                    KPICardView(title: String(localized: "Goal Reached",
                                              comment: "Dashboard KPI: days the goal was reached"),
                                value: String(format: String(localized: "%@ / %@"),
                                              totals.goalDays.formatted(), totals.eligibleDays.formatted()),
                                unit: "",
                                icon: "checkmark.seal.fill")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func number(_ ml: Double) -> String {
        manager.selectedUnit.formattedNumber(ml: ml)
    }
}
```

- [ ] **Step 6: La barre de requête**

`src/HydroBar/HydroBarUI/DashboardQueryBar.swift` :

```swift
//
//  DashboardQueryBar.swift
//  HydroBar
//
//  La barre de requête du tableau de bord (spec § 4.1) : contrôle segmenté
//  de période, menu Filtres (boissons, jours de la semaine), pastilles des
//  filtres actifs et « Tout afficher ». Un contrôle segmenté, pas un geste :
//  sur iPhone, le glissement horizontal reste au pager.
//

import SwiftUI

struct DashboardQueryBar: View {
    @Binding var query: DashboardQuery
    /// Boissons du menu, déjà résolues (archivées et inconnues comprises).
    let drinks: [DrinkKind]
    let drinkName: (DrinkKind) -> String

    private let calendar = Calendar.current

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.title) {
            HStack(spacing: Theme.Spacing.title) {
                periodPicker
                filtersMenu
            }
            if query.isFiltered {
                activeFilters
            }
        }
    }

    // MARK: Période

    private var periodPicker: some View {
        Picker(selection: $query.period) {
            ForEach(DashboardPeriod.allCases) { period in
                Text(verbatim: DashboardText.shortLabel(period))
                    .accessibilityLabel(Text(verbatim: DashboardText.longLabel(period)))
                    .tag(period)
            }
        } label: {
            Text("Period", comment: "VoiceOver label of the dashboard period control")
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        #if os(macOS)
        .controlSize(.small)
        #endif
    }

    // MARK: Filtres

    private var filtersMenu: some View {
        Menu {
            Section(String(localized: "Drinks", comment: "Settings section and statistics card: drink types")) {
                Toggle(isOn: Binding(get: { !query.hasDrinkFilter },
                                     set: { _ in query = query.withAllDrinks() })) {
                    Text("All Drinks", comment: "Dashboard filter: no drink filter")
                }
                ForEach(drinks) { drink in
                    Toggle(isOn: Binding(get: { query.drinkIDs.contains(drink.id) },
                                         set: { _ in query = query.togglingDrink(drink.id) })) {
                        // DrinkBadge ne se dessine pas dans un menu système :
                        // le symbole de la boisson le remplace.
                        Label(drinkName(drink), systemImage: drink.symbol)
                    }
                }
            }
            Section(String(localized: "Days of the Week", comment: "Dashboard filter section: days of the week")) {
                weekdayPreset(String(localized: "All Days", comment: "Dashboard filter: no day filter"), days: [])
                weekdayPreset(DashboardText.workdaysLabel, days: DashboardQuery.workdays)
                weekdayPreset(DashboardText.weekendLabel, days: DashboardQuery.weekend)
                Divider()
                ForEach(DashboardText.orderedWeekdays(calendar), id: \.self) { weekday in
                    Toggle(calendar.weekdaySymbols[weekday - 1],
                           isOn: Binding(get: { query.includesWeekday(weekday) },
                                         set: { _ in query = query.togglingWeekday(weekday) }))
                }
            }
        } label: {
            Label(String(localized: "Filters", comment: "Dashboard filter menu button"),
                  systemImage: query.isFiltered
                      ? "line.3.horizontal.decrease.circle.fill"
                      : "line.3.horizontal.decrease.circle")
                .labelStyle(.iconOnly)
                #if os(iOS)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(query.isFiltered ? Brand.waterLight : Brand.labelOnDark)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Brand.glassControl))
                .overlay(Circle().strokeBorder(Brand.glassControlRim, lineWidth: 1))
                .contentShape(Circle())
                #else
                .font(Theme.Font.control)
                .foregroundStyle(query.isFiltered ? Theme.water : Color.secondary)
                #endif
        }
        // Plusieurs coches d'affilée sans rouvrir le menu.
        .menuActionDismissBehavior(.disabled)
        #if os(macOS)
        // Comme le sélecteur de boisson (DrinkChipRow) : le libellé seul.
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        #endif
        .accessibilityValue(Text(verbatim: chips.joined(separator: ", ")))
    }

    private func weekdayPreset(_ title: String, days: Set<Int>) -> some View {
        Toggle(title, isOn: Binding(get: { query.weekdays == days },
                                    set: { _ in query = query.withWeekdays(days) }))
    }

    // MARK: Pastilles

    private var chips: [String] {
        let names = drinks.filter { query.drinkIDs.contains($0.id) }.map(drinkName)
        return [DashboardText.drinkSummary(names: names),
                DashboardText.weekdaySummary(query.weekdays, calendar: calendar)].compactMap { $0 }
    }

    private var activeFilters: some View {
        HStack(spacing: 6) {
            ForEach(chips, id: \.self) { chip in
                Text(verbatim: chip)
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    #if os(iOS)
                    .font(StatsFont.footnoteEmphasis)
                    .foregroundStyle(Brand.labelOnDark)
                    .background(Capsule().fill(Brand.pillFill))
                    #else
                    .font(Theme.Font.footnoteEmphasis)
                    .background(Capsule().fill(Color.primary.opacity(0.08)))
                    #endif
            }
            Spacer(minLength: 4)
            Button(String(localized: "Show All", comment: "Dashboard: remove every filter")) {
                query = query.withoutFilters
            }
            .buttonStyle(.borderless)
            #if os(iOS)
            .font(StatsFont.footnoteEmphasis)
            .tint(Brand.waterLight)
            .frame(minHeight: 44)
            #else
            .font(Theme.Font.footnoteEmphasis)
            #endif
        }
    }
}
```

- [ ] **Step 7: Les chaînes**

`build/strings-t3.json` :

```json
[
  {"key": "7 d", "comment": "Dashboard period control: 7 days (keep it very short)",
   "de": "7 T", "es": "7 d", "fr": "7 j", "it": "7 g", "ja": "7日", "nl": "7 d", "pt": "7 d", "zh-Hans": "7天"},
  {"key": "30 d", "comment": "Dashboard period control: 30 days (keep it very short)",
   "de": "30 T", "es": "30 d", "fr": "30 j", "it": "30 g", "ja": "30日", "nl": "30 d", "pt": "30 d", "zh-Hans": "30天"},
  {"key": "3 mo", "comment": "Dashboard period control: 3 months (keep it very short)",
   "de": "3 M", "es": "3 m", "fr": "3 m", "it": "3 m", "ja": "3か月", "nl": "3 mnd", "pt": "3 m", "zh-Hans": "3个月"},
  {"key": "6 mo", "comment": "Dashboard period control: 6 months (keep it very short)",
   "de": "6 M", "es": "6 m", "fr": "6 m", "it": "6 m", "ja": "6か月", "nl": "6 mnd", "pt": "6 m", "zh-Hans": "6个月"},
  {"key": "1 yr", "comment": "Dashboard period control: 1 year (keep it very short)",
   "de": "1 J", "es": "1 a", "fr": "1 an", "it": "1 a", "ja": "1年", "nl": "1 jr", "pt": "1 a", "zh-Hans": "1年"},
  {"key": "Last 7 days", "comment": "Dashboard period, read by VoiceOver",
   "de": "Letzte 7 Tage", "es": "Últimos 7 días", "fr": "7 derniers jours", "it": "Ultimi 7 giorni",
   "ja": "過去7日間", "nl": "Afgelopen 7 dagen", "pt": "Últimos 7 dias", "zh-Hans": "最近7天"},
  {"key": "Last 30 days", "comment": "Dashboard period, read by VoiceOver",
   "de": "Letzte 30 Tage", "es": "Últimos 30 días", "fr": "30 derniers jours", "it": "Ultimi 30 giorni",
   "ja": "過去30日間", "nl": "Afgelopen 30 dagen", "pt": "Últimos 30 dias", "zh-Hans": "最近30天"},
  {"key": "Last 3 months", "comment": "Dashboard period, read by VoiceOver",
   "de": "Letzte 3 Monate", "es": "Últimos 3 meses", "fr": "3 derniers mois", "it": "Ultimi 3 mesi",
   "ja": "過去3か月", "nl": "Afgelopen 3 maanden", "pt": "Últimos 3 meses", "zh-Hans": "最近3个月"},
  {"key": "Last 6 months", "comment": "Dashboard period, read by VoiceOver",
   "de": "Letzte 6 Monate", "es": "Últimos 6 meses", "fr": "6 derniers mois", "it": "Ultimi 6 mesi",
   "ja": "過去6か月", "nl": "Afgelopen 6 maanden", "pt": "Últimos 6 meses", "zh-Hans": "最近6个月"},
  {"key": "Last 12 months", "comment": "Dashboard period, read by VoiceOver",
   "de": "Letzte 12 Monate", "es": "Últimos 12 meses", "fr": "12 derniers mois", "it": "Ultimi 12 mesi",
   "ja": "過去12か月", "nl": "Afgelopen 12 maanden", "pt": "Últimos 12 meses", "zh-Hans": "最近12个月"},
  {"key": "Period", "comment": "VoiceOver label of the dashboard period control",
   "de": "Zeitraum", "es": "Periodo", "fr": "Période", "it": "Periodo", "ja": "期間", "nl": "Periode",
   "pt": "Período", "zh-Hans": "时间段"},
  {"key": "Filters", "comment": "Dashboard filter menu button",
   "de": "Filter", "es": "Filtros", "fr": "Filtres", "it": "Filtri", "ja": "フィルタ", "nl": "Filters",
   "pt": "Filtros", "zh-Hans": "筛选"},
  {"key": "All Drinks", "comment": "Dashboard filter: no drink filter",
   "de": "Alle Getränke", "es": "Todas las bebidas", "fr": "Toutes les boissons", "it": "Tutte le bevande",
   "ja": "すべての飲み物", "nl": "Alle drankjes", "pt": "Todas as bebidas", "zh-Hans": "所有饮品"},
  {"key": "Days of the Week", "comment": "Dashboard filter section: days of the week",
   "de": "Wochentage", "es": "Días de la semana", "fr": "Jours de la semaine", "it": "Giorni della settimana",
   "ja": "曜日", "nl": "Dagen van de week", "pt": "Dias da semana", "zh-Hans": "星期"},
  {"key": "All Days", "comment": "Dashboard filter: no day filter",
   "de": "Alle Tage", "es": "Todos los días", "fr": "Tous les jours", "it": "Tutti i giorni",
   "ja": "すべての日", "nl": "Alle dagen", "pt": "Todos os dias", "zh-Hans": "每天"},
  {"key": "Weekdays", "comment": "Dashboard filter: Monday to Friday",
   "de": "Werktage", "es": "Entre semana", "fr": "Jours ouvrés", "it": "Giorni feriali", "ja": "平日",
   "nl": "Werkdagen", "pt": "Dias úteis", "zh-Hans": "工作日"},
  {"key": "Weekend", "comment": "Dashboard filter: Saturday and Sunday",
   "de": "Wochenende", "es": "Fin de semana", "fr": "Week-end", "it": "Weekend", "ja": "週末",
   "nl": "Weekend", "pt": "Fim de semana", "zh-Hans": "周末"},
  {"key": "Show All", "comment": "Dashboard: remove every filter",
   "de": "Alle anzeigen", "es": "Mostrar todo", "fr": "Tout afficher", "it": "Mostra tutto",
   "ja": "すべて表示", "nl": "Alles tonen", "pt": "Mostrar tudo", "zh-Hans": "显示全部"},
  {"key": "Total", "comment": "Dashboard KPI: total counted over the period",
   "de": "Gesamt", "es": "Total", "fr": "Total", "it": "Totale", "ja": "合計", "nl": "Totaal",
   "pt": "Total", "zh-Hans": "总计"},
  {"key": "Goal Reached", "comment": "Dashboard KPI: days the goal was reached",
   "de": "Ziel erreicht", "es": "Objetivo alcanzado", "fr": "Objectif atteint", "it": "Obiettivo raggiunto",
   "ja": "目標達成", "nl": "Doel bereikt", "pt": "Objetivo atingido", "zh-Hans": "达成目标"},
  {"key": "Same as previous period", "comment": "Dashboard: the daily average did not change",
   "de": "Wie im vorherigen Zeitraum", "es": "Igual que el periodo anterior", "fr": "Comme la période précédente",
   "it": "Come il periodo precedente", "ja": "前の期間と同じ", "nl": "Gelijk aan vorige periode",
   "pt": "Igual ao período anterior", "zh-Hans": "与上一时段持平"},
  {"key": "%@ vs previous period", "comment": "Dashboard comparison; %@ is a signed percentage like +8 %",
   "de": "%@ ggü. vorherigem Zeitraum", "es": "%@ frente al periodo anterior", "fr": "%@ vs période précédente",
   "it": "%@ rispetto al periodo precedente", "ja": "前の期間比 %@", "nl": "%@ t.o.v. vorige periode",
   "pt": "%@ vs. período anterior", "zh-Hans": "较上一时段 %@"},
  {"key": "%1$@, goal %2$@", "comment": "Dashboard bar or day value: amount counted, then the goal",
   "de": "%1$@, Ziel %2$@", "es": "%1$@, objetivo %2$@", "fr": "%1$@, objectif %2$@", "it": "%1$@, obiettivo %2$@",
   "ja": "%1$@、目標 %2$@", "nl": "%1$@, doel %2$@", "pt": "%1$@, objetivo %2$@", "zh-Hans": "%1$@，目标 %2$@"}
]
```

Run: ADD_STRINGS avec `build/strings-t3.json`, puis STRINGS.
Expected: `✓ 23 clé(s) dans …` ; STRINGS n'affiche rien.

Clés existantes réutilisées telles quelles : `Average`, `Drinks`, `%@ / %@`.

- [ ] **Step 8: Tests, compilations, lint**

Run: TEST, COUNT, BUILD_IOS, LINT.
Expected: `TEST SUCCEEDED` ; `"passedTests" : 496`, `"failedTests" : 0` ; `BUILD SUCCEEDED` pour l'iPhone ; aucune erreur SwiftLint. Les nouvelles vues ne sont pas encore affichées : c'est la Task 5.

- [ ] **Step 9: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-dashboard" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarUI/DashboardText.swift src/HydroBar/HydroBarUI/DashboardQueryBar.swift \
  src/HydroBar/HydroBarUI/DashboardFigures.swift src/HydroBar/HydroBarUI/StatsComponents.swift \
  src/HydroBar/HydroBarTests/DashboardTextTests.swift src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "$(cat <<'MSG'
Tableau de bord : barre de requête et chiffres clés

Contrôle segmenté de période, menu Filtres (boissons, jours de la semaine)
qui reste ouvert entre deux coches, pastilles des filtres actifs et « Tout
afficher ». Chiffres clés : moyenne et comparaison (verte à la hausse,
neutre sinon), total, jours à l'objectif. Textes extraits et testés ;
KPICardView gagne une ligne de détail et des hauteurs égales.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
)"
```

---

### Task 4: Cartes Volume et Calendrier (UI)

**Files:**
- Create: `src/HydroBar/HydroBarUI/DashboardCalendarLayout.swift`
- Create: `src/HydroBar/HydroBarUI/DashboardVolumeChart.swift`
- Create: `src/HydroBar/HydroBarUI/DashboardCalendarView.swift`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (par ADD_STRINGS)
- Test: `src/HydroBar/HydroBarTests/DashboardCalendarLayoutTests.swift`

**Interfaces:**
- Consumes : `DashboardSnapshot` (`allDays`, `buckets`, `totals.averageGoalMl`, `goalMetricsAvailable`, `today`, `query.period`, `bucket(at:calendar:)`), `DashboardDay`, `DashboardBucket`, `DashboardPeriod.Granularity.component` (Task 1) ; `DashboardText.dayValue(hydrated:goal:)`, `DashboardText.orderedWeekdays(_:)` (Task 3) ; `.statsTooltip()`, `manager.displayValue(for:)`, `manager.selectedUnit.fromMl(_:)`.
- Produces :
  - `enum DashboardCellFill: Equatable { case excluded, empty, partial(Double), goal, beyond }`
  - `struct DashboardMonthLabel: Equatable { column: Int; month: Date }`
  - `enum DashboardCalendarLayout` : `fill(for: DashboardDay, goalMetricsAvailable: Bool, maxMl: Double) -> DashboardCellFill`, `weeks(of: [DashboardDay], calendar: Calendar) -> [[DashboardDay?]]`, `monthLabels(for: [[DashboardDay?]], calendar: Calendar, minimumGap: Int) -> [DashboardMonthLabel]`, `cellSide(width: CGFloat, columns: Int, spacing: CGFloat, maximum: CGFloat) -> CGFloat`
  - `struct DashboardVolumeChart: View` : `init(manager: HydrationManager, snapshot: DashboardSnapshot, onOpenDay: @escaping (Date) -> Void)`
  - `struct DashboardCalendarView: View` : `init(manager: HydrationManager, snapshot: DashboardSnapshot, onOpenDay: @escaping (Date) -> Void)`

**Comportement (spec § 4.3, § 4.4).**
- **Volume.** Barres de la moyenne quotidienne de chaque groupe ; groupes partiels à 45 % d'opacité ; ligne pointillée de l'objectif moyen si `goalMetricsAvailable`. Barre verte quand sa moyenne atteint l'objectif, couleur de l'eau sinon. En série par jour, toucher (iPhone) ou cliquer (Mac) une barre ouvre le jour. En série par semaine ou par mois, toucher une barre affiche sa bulle (« Semaine du 15 juin · 1,8 L, objectif 2 L »), sans navigation ; sur Mac, le survol l'affiche aussi.
- **Calendrier.** 7 jours : une rangée de 7 cases, le jour de la semaine dessous. 30 jours : la grille de l'ancienne carte Régularité (7 colonnes, cases hors période en pointillés). 3, 6 et 12 mois : colonnes de semaines (une ligne par jour de la semaine), noms des mois au-dessus. Couleur : la rampe de l'eau jusqu'à l'objectif, vert à l'objectif, vert clair à 150 % ; sans objectif (filtre de boisson), la rampe de l'eau rapportée au plus gros jour, jamais de vert. Jour exclu par le filtre : estompé. La case d'aujourd'hui est cerclée. Chaque case est un bouton qui ouvre le jour ; VoiceOver lit la date puis « 1,2 L, objectif 2 L », « Rien de noté » ou « Hors du filtre ».
- **Mac.** La rampe verte de l'ancienne heatmap devient celle de l'iPhone (eau, puis vert à l'objectif) : avec un filtre de boisson, du vert dirait « objectif » là où il n'y en a pas (voir « Décisions »).

- [ ] **Step 1: Tests de mise en page (qui échouent)**

`src/HydroBar/HydroBarTests/DashboardCalendarLayoutTests.swift` :

```swift
//
//  DashboardCalendarLayoutTests.swift
//  HydroBarTests
//
//  Mise en page du calendrier (spec § 4.4) : remplissage des cases,
//  semaines selon le premier jour de la semaine, noms des mois, taille.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func date(_ month: Int, _ dayOfMonth: Int) -> Date {
    utc.date(from: DateComponents(year: 2026, month: month, day: dayOfMonth))!
}

private func cell(_ ml: Double, goal: Double = 2000, included: Bool = true, on day: Date = date(9, 1)) -> DashboardDay {
    DashboardDay(date: day, hydratedMl: ml, volumeMl: ml, goalMl: goal, intakeCount: ml > 0 ? 1 : 0, isIncluded: included)
}

private func days(from start: Date, count: Int) -> [DashboardDay] {
    (0..<count).map { cell(0, on: utc.date(byAdding: .day, value: $0, to: start)!) }
}

@Test func dashboardCellFillFollowsTheGoal() {
    func fill(_ day: DashboardDay) -> DashboardCellFill {
        DashboardCalendarLayout.fill(for: day, goalMetricsAvailable: true, maxMl: 3200)
    }
    #expect(fill(cell(0)) == .empty)
    #expect(fill(cell(1000)) == .partial(0.5))
    #expect(fill(cell(2000)) == .goal)
    #expect(fill(cell(3200)) == .beyond)
    #expect(fill(cell(3200, included: false)) == .excluded)
}

@Test func dashboardCellFillWithoutGoalFollowsTheLargestDay() {
    func fill(_ day: DashboardDay) -> DashboardCellFill {
        DashboardCalendarLayout.fill(for: day, goalMetricsAvailable: false, maxMl: 1000)
    }
    #expect(fill(cell(500)) == .partial(0.5))
    // Jamais de vert sans objectif.
    #expect(fill(cell(3200)) == .partial(1))
    #expect(fill(cell(0)) == .empty)
}

@Test func dashboardCalendarWeeksFollowTheFirstWeekday() {
    // Du mercredi 9 au mardi 15 septembre 2026.
    let week = days(from: date(9, 9), count: 7)
    var monday = utc
    monday.firstWeekday = 2
    let mondayFirst = DashboardCalendarLayout.weeks(of: week, calendar: monday)
    #expect(mondayFirst.count == 2)
    #expect(mondayFirst[0][0] == nil)
    #expect(mondayFirst[0][1] == nil)
    #expect(mondayFirst[0][2]?.date == date(9, 9))
    #expect(mondayFirst[1][1]?.date == date(9, 15))
    #expect(mondayFirst[1][2] == nil)

    var sunday = utc
    sunday.firstWeekday = 1
    let sundayFirst = DashboardCalendarLayout.weeks(of: week, calendar: sunday)
    #expect(sundayFirst.count == 2)
    #expect(sundayFirst[0][3]?.date == date(9, 9))
    #expect(sundayFirst[1][0]?.date == date(9, 13))
}

@Test func dashboardCalendarMonthLabelsAndCellSide() {
    // 90 jours, du jeudi 18 juin au mardi 15 septembre 2026, semaines au lundi.
    var monday = utc
    monday.firstWeekday = 2
    let weeks = DashboardCalendarLayout.weeks(of: days(from: date(6, 18), count: 90), calendar: monday)
    #expect(weeks.count == 14)
    let labels = DashboardCalendarLayout.monthLabels(for: weeks, calendar: monday, minimumGap: 3)
    // Juin (colonne 0) est trop près de juillet (colonne 2) : il cède sa place.
    #expect(labels.map(\.column) == [2, 6, 11])
    #expect(labels.map(\.month) == [date(7, 1), date(8, 1), date(9, 1)])

    #expect(DashboardCalendarLayout.cellSide(width: 280, columns: 7, spacing: 7, maximum: 44) == 34)
    #expect(DashboardCalendarLayout.cellSide(width: 280, columns: 13, spacing: 3, maximum: 14) == 14)
    #expect(DashboardCalendarLayout.cellSide(width: 0, columns: 53, spacing: 2, maximum: 14) == 0)
}
```

- [ ] **Step 2: Vérifier qu'ils échouent**

Run: TEST_ONE avec `-only-testing:'HydroBarTests/dashboardCellFillFollowsTheGoal()'`
Expected: échec de compilation, `cannot find 'DashboardCalendarLayout' in scope`.

- [ ] **Step 3: La mise en page**

`src/HydroBar/HydroBarUI/DashboardCalendarLayout.swift` :

```swift
//
//  DashboardCalendarLayout.swift
//  HydroBar
//
//  La géométrie du calendrier, sans SwiftUI, pour la tester : remplissage
//  de chaque case, semaines rangées selon le premier jour de la semaine de
//  l'utilisateur, noms des mois des grilles longues, taille des cases.
//

import Foundation

/// Remplissage d'une case ; chaque plateforme en tire sa couleur.
enum DashboardCellFill: Equatable {
    /// Jour retiré par le filtre de jours : estompé.
    case excluded
    /// Aucune prise.
    case empty
    /// Part de l'objectif (ou du plus gros jour, sans objectif), entre 0 et 1.
    case partial(Double)
    /// Objectif atteint.
    case goal
    /// 150 % de l'objectif ou plus.
    case beyond
}

/// Nom de mois au-dessus d'une colonne de semaines.
struct DashboardMonthLabel: Equatable {
    let column: Int
    /// Premier jour du mois.
    let month: Date
}

enum DashboardCalendarLayout {

    static func fill(for day: DashboardDay, goalMetricsAvailable: Bool, maxMl: Double) -> DashboardCellFill {
        guard day.isIncluded else { return .excluded }
        guard day.hydratedMl > 0 else { return .empty }
        guard goalMetricsAvailable else {
            return .partial(maxMl > 0 ? min(day.hydratedMl / maxMl, 1) : 0)
        }
        let ratio = day.goalMl > 0 ? day.hydratedMl / day.goalMl : 0
        if ratio >= 1.5 { return .beyond }
        if ratio >= 1 { return .goal }
        return .partial(ratio)
    }

    /// Les jours (consécutifs) rangés en semaines de 7 cases, la première
    /// étant `calendar.firstWeekday`. `nil` : hors période.
    static func weeks(of days: [DashboardDay], calendar: Calendar) -> [[DashboardDay?]] {
        guard let first = days.first else { return [] }
        let leading = (calendar.component(.weekday, from: first.date) - calendar.firstWeekday + 7) % 7
        var slots: [DashboardDay?] = Array(repeating: nil, count: leading)
        slots.append(contentsOf: days.map { Optional($0) })
        slots.append(contentsOf: Array(repeating: nil, count: (7 - slots.count % 7) % 7))
        return stride(from: 0, to: slots.count, by: 7).map { Array(slots[$0..<$0 + 7]) }
    }

    /// Un nom de mois sur la colonne qui contient son premier jour ; la
    /// première colonne porte son mois. Deux noms trop proches (moins de
    /// `minimumGap` colonnes) : le plus ancien s'efface.
    static func monthLabels(for weeks: [[DashboardDay?]], calendar: Calendar,
                            minimumGap: Int) -> [DashboardMonthLabel] {
        var labels: [DashboardMonthLabel] = []
        for (column, week) in weeks.enumerated() {
            let days = week.compactMap { $0 }
            let firstOfMonth = days.first { calendar.component(.day, from: $0.date) == 1 }
            guard let anchor = firstOfMonth ?? (column == 0 ? days.first : nil),
                  let month = calendar.dateInterval(of: .month, for: anchor.date)?.start
            else { continue }
            if let last = labels.last, column - last.column < minimumGap {
                labels.removeLast()
            }
            labels.append(DashboardMonthLabel(column: column, month: month))
        }
        return labels
    }

    /// Côté d'une case pour `columns` colonnes dans `width`, sans dépasser
    /// `maximum`.
    static func cellSide(width: CGFloat, columns: Int, spacing: CGFloat, maximum: CGFloat) -> CGFloat {
        guard columns > 0, width > 0 else { return 0 }
        let side = (width - spacing * CGFloat(columns - 1)) / CGFloat(columns)
        return max(0, min(maximum, side))
    }
}
```

- [ ] **Step 4: La carte Volume**

`src/HydroBar/HydroBarUI/DashboardVolumeChart.swift` :

```swift
//
//  DashboardVolumeChart.swift
//  HydroBar
//
//  Carte Volume du tableau de bord (spec § 4.3) : moyenne quotidienne par
//  jour, semaine ou mois. Elle remplace « Cette semaine » (7 jours) et
//  « Votre année » (1 an).
//

import SwiftUI
import Charts

struct DashboardVolumeChart: View {
    @ObservedObject var manager: HydrationManager
    let snapshot: DashboardSnapshot
    let onOpenDay: (Date) -> Void

    /// Barre dont la bulle est affichée (séries par semaine ou par mois, et
    /// survol sur Mac).
    @State private var selected: DashboardBucket?

    private let calendar = Calendar.current
    // Libellés internes des axes : des String, pas des clés à traduire.
    private static let xLabel = "start"
    private static let yLabel = "average"
    private static let goalLabel = "goal"

    private var granularity: DashboardPeriod.Granularity { snapshot.query.period.granularity }

    var body: some View {
        chart
            .frame(height: 150)
            .overlay(alignment: .topLeading) {
                if let selected {
                    bubble(for: selected)
                        .allowsHitTesting(false)
                }
            }
            .onChange(of: snapshot.query) { selected = nil }
    }

    private var chart: some View {
        Chart {
            ForEach(snapshot.buckets) { bucket in
                BarMark(x: .value(Self.xLabel, bucket.start, unit: granularity.component),
                        y: .value(Self.yLabel, manager.selectedUnit.fromMl(bucket.averageMl)))
                    .foregroundStyle(barColor(bucket))
                    .opacity(bucket.isPartial ? 0.45 : 1)
                    .cornerRadius(snapshot.buckets.count > 14 ? 2 : 4)
                    .accessibilityLabel(Text(verbatim: label(of: bucket)))
                    .accessibilityValue(Text(verbatim: value(of: bucket)))
            }
            if snapshot.goalMetricsAvailable, snapshot.totals.averageGoalMl > 0 {
                RuleMark(y: .value(Self.goalLabel, manager.selectedUnit.fromMl(snapshot.totals.averageGoalMl)))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .foregroundStyle(goalColor.opacity(0.8))
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: axisStride.component, count: axisStride.count)) { _ in
                AxisValueLabel(format: axisFormat)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in
                AxisGridLine().foregroundStyle(Color.secondary.opacity(0.2))
                AxisValueLabel()
            }
        }
        .chartOverlay { proxy in
            GeometryReader { geometry in
                Rectangle()
                    .fill(Color.clear)
                    .contentShape(Rectangle())
                    .onTapGesture { location in
                        tap(bucket(at: location, proxy: proxy, geometry: geometry))
                    }
                    #if os(macOS)
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let location):
                            selected = bucket(at: location, proxy: proxy, geometry: geometry)
                        case .ended:
                            selected = nil
                        }
                    }
                    #endif
            }
        }
    }

    // MARK: Sélection

    private func bucket(at location: CGPoint, proxy: ChartProxy, geometry: GeometryProxy) -> DashboardBucket? {
        guard let plotFrame = proxy.plotFrame else { return nil }
        let x = location.x - geometry[plotFrame].origin.x
        guard let date: Date = proxy.value(atX: x) else { return nil }
        return snapshot.bucket(at: date, calendar: calendar)
    }

    /// Série par jour : ouvre le jour. Par semaine ou par mois : affiche ou
    /// retire la bulle, sans navigation.
    private func tap(_ bucket: DashboardBucket?) {
        guard let bucket else {
            selected = nil
            return
        }
        if granularity == .day {
            onOpenDay(bucket.start)
        } else {
            selected = selected == bucket ? nil : bucket
        }
    }

    private func bubble(for bucket: DashboardBucket) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: value(of: bucket))
                #if os(iOS)
                .font(StatsFont.calloutEmphasis)
                #else
                .font(Theme.Font.calloutEmphasis)
                #endif
            Text(verbatim: label(of: bucket))
                #if os(iOS)
                .font(StatsFont.footnote)
                #else
                .font(Theme.Font.footnote)
                #endif
                .foregroundColor(.secondary)
        }
        .statsTooltip()
    }

    // MARK: Textes

    private func label(of bucket: DashboardBucket) -> String {
        switch granularity {
        case .day:
            return bucket.start.formatted(.dateTime.weekday(.wide).day().month(.wide))
        case .week:
            return String(format: String(localized: "Week of %@",
                                         comment: "Dashboard volume bar for a week; %@ is its first day"),
                          bucket.start.formatted(.dateTime.day().month(.abbreviated)))
        case .month:
            return bucket.start.formatted(.dateTime.month(.wide).year())
        }
    }

    private func value(of bucket: DashboardBucket) -> String {
        guard bucket.averageMl > 0 else {
            return String(localized: "Nothing logged", comment: "Dashboard bar or day without any intake")
        }
        return DashboardText.dayValue(
            hydrated: manager.displayValue(for: bucket.averageMl),
            goal: snapshot.goalMetricsAvailable ? manager.displayValue(for: bucket.goalMl) : nil)
    }

    // MARK: Axes et couleurs

    private var axisStride: (component: Calendar.Component, count: Int) {
        switch snapshot.query.period {
        case .week: return (.day, 1)
        case .month: return (.day, 7)
        case .quarter, .half: return (.month, 1)
        case .year: return (.month, 2)
        }
    }

    private var axisFormat: Date.FormatStyle {
        switch snapshot.query.period {
        case .week: return .dateTime.weekday(.narrow)
        case .month: return .dateTime.day().month(.abbreviated)
        case .quarter, .half, .year: return .dateTime.month(.abbreviated)
        }
    }

    private func barColor(_ bucket: DashboardBucket) -> Color {
        let reached = snapshot.goalMetricsAvailable && bucket.goalMl > 0 && bucket.averageMl >= bucket.goalMl
        #if os(iOS)
        return reached ? Brand.goal : Brand.waterLight
        #else
        return reached ? Theme.goal : Theme.water
        #endif
    }

    private var goalColor: Color {
        #if os(iOS)
        Brand.goal
        #else
        Theme.goal
        #endif
    }
}
```

`axisStride` renvoie un tuple de 2 éléments : sous le seuil `large_tuple` (3).

- [ ] **Step 5: La carte Calendrier**

`src/HydroBar/HydroBarUI/DashboardCalendarView.swift` :

```swift
//
//  DashboardCalendarView.swift
//  HydroBar
//
//  Carte Calendrier du tableau de bord (spec § 4.4) : une case par jour de
//  la période, pour voir la régularité. Elle généralise l'ancienne carte
//  Régularité (30 jours). Toucher une case ouvre le jour.
//

import SwiftUI

struct DashboardCalendarView: View {
    @ObservedObject var manager: HydrationManager
    let snapshot: DashboardSnapshot
    let onOpenDay: (Date) -> Void

    @Environment(\.colorScheme) private var colorScheme
    /// Largeur mesurée de la carte : 280 pt dans le popover Mac.
    @State private var width: CGFloat = 0

    private let calendar = Calendar.current

    var body: some View {
        let maxMl = snapshot.allDays.map(\.hydratedMl).max() ?? 0
        VStack(alignment: .leading, spacing: Theme.Spacing.title) {
            switch snapshot.query.period {
            case .week:
                weekRow(maxMl: maxMl)
            case .month:
                monthGrid(maxMl: maxMl)
            case .quarter, .half, .year:
                compactGrid(maxMl: maxMl)
            }
            legend
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { width = $0 }
    }

    // MARK: 7 jours

    private func weekRow(maxMl: Double) -> some View {
        HStack(spacing: Theme.Spacing.cell) {
            ForEach(snapshot.allDays) { day in
                VStack(spacing: 4) {
                    cell(day, maxMl: maxMl)
                    weekdayText(day.date.formatted(.dateTime.weekday(.narrow)))
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: 30 jours

    private func monthGrid(maxMl: Double) -> some View {
        let weeks = DashboardCalendarLayout.weeks(of: snapshot.allDays, calendar: calendar)
        let symbols = calendar.veryShortWeekdaySymbols
        return VStack(spacing: Theme.Spacing.cell) {
            HStack(spacing: Theme.Spacing.cell) {
                ForEach(DashboardText.orderedWeekdays(calendar), id: \.self) { weekday in
                    weekdayText(symbols[weekday - 1])
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)
            ForEach(weeks.indices, id: \.self) { row in
                HStack(spacing: Theme.Spacing.cell) {
                    ForEach(0..<7, id: \.self) { column in
                        if let day = weeks[row][column] {
                            cell(day, maxMl: maxMl)
                        } else {
                            placeholderCell
                        }
                    }
                }
            }
        }
    }

    // MARK: 3, 6 et 12 mois

    private func compactGrid(maxMl: Double) -> some View {
        let weeks = DashboardCalendarLayout.weeks(of: snapshot.allDays, calendar: calendar)
        let spacing: CGFloat = weeks.count > 30 ? 2 : 3
        let side = DashboardCalendarLayout.cellSide(width: width, columns: weeks.count,
                                                    spacing: spacing, maximum: 16)
        let labels = DashboardCalendarLayout.monthLabels(for: weeks, calendar: calendar, minimumGap: 3)
        return VStack(alignment: .leading, spacing: 4) {
            ZStack(alignment: .topLeading) {
                ForEach(labels, id: \.column) { label in
                    weekdayText(label.month.formatted(.dateTime.month(.abbreviated)))
                        .fixedSize()
                        .offset(x: CGFloat(label.column) * (side + spacing))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityHidden(true)
            HStack(alignment: .top, spacing: spacing) {
                ForEach(weeks.indices, id: \.self) { column in
                    VStack(spacing: spacing) {
                        ForEach(0..<7, id: \.self) { row in
                            if let day = weeks[column][row] {
                                cell(day, maxMl: maxMl, side: side)
                            } else {
                                Color.clear.frame(width: side, height: side)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: Cases

    private func cell(_ day: DashboardDay, maxMl: Double, side: CGFloat? = nil) -> some View {
        let fill = DashboardCalendarLayout.fill(for: day, goalMetricsAvailable: snapshot.goalMetricsAvailable,
                                                maxMl: maxMl)
        let radius: CGFloat = side.map { min(Theme.Radius.row, $0 / 4) } ?? Theme.Radius.row
        return Button { onOpenDay(day.date) } label: {
            RoundedRectangle(cornerRadius: radius)
                .fill(color(fill))
                .aspectRatio(1, contentMode: .fit)
                .frame(width: side, height: side)
                .frame(maxWidth: side == nil ? .infinity : nil)
                .shadow(color: fill == .beyond ? goalGlow : .clear, radius: 2)
                .overlay {
                    if day.date == snapshot.today {
                        RoundedRectangle(cornerRadius: radius)
                            .strokeBorder(Color.primary.opacity(0.7), lineWidth: side.map { $0 < 8 ? 0.75 : 1.5 } ?? 1.5)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(Text(day.date, format: .dateTime.day().month(.abbreviated).year()) + Text(verbatim: " · ")
              + Text(verbatim: value(of: day)))
        .accessibilityLabel(Text(day.date, format: .dateTime.weekday(.wide).day().month(.wide)))
        .accessibilityValue(Text(verbatim: value(of: day)))
    }

    private func value(of day: DashboardDay) -> String {
        guard day.isIncluded else {
            return String(localized: "Not in the filter", comment: "Dashboard calendar: day left out by the day filter")
        }
        guard day.intakeCount > 0 else {
            return String(localized: "Nothing logged", comment: "Dashboard bar or day without any intake")
        }
        return DashboardText.dayValue(
            hydrated: manager.displayValue(for: day.hydratedMl),
            goal: snapshot.goalMetricsAvailable ? manager.displayValue(for: day.goalMl) : nil)
    }

    /// Case hors période (grille de 30 jours) : contour en pointillés.
    private var placeholderCell: some View {
        RoundedRectangle(cornerRadius: Theme.Radius.row)
            .strokeBorder(Color.secondary.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }

    private func weekdayText(_ text: String) -> some View {
        Text(verbatim: text)
            #if os(iOS)
            .font(StatsFont.footnote)
            #else
            .font(Theme.Font.footnote)
            #endif
            .foregroundColor(.secondary)
    }

    // MARK: Légende

    private var legend: some View {
        let samples: [DashboardCellFill] = snapshot.goalMetricsAvailable
            ? [.empty, .partial(0.25), .partial(0.75), .goal, .beyond]
            : [.empty, .partial(0.25), .partial(0.6), .partial(1)]
        return HStack(spacing: Theme.Spacing.title) {
            weekdayText(String(localized: "Less", comment: "Legend label for less activity"))
            HStack(spacing: 4) {
                ForEach(samples.indices, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(color(samples[index]))
                        .frame(width: 12, height: 12)
                }
            }
            weekdayText(String(localized: "More", comment: "Legend label for more activity"))
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .accessibilityHidden(true)
    }

    // MARK: Couleurs

    private var goalGlow: Color {
        #if os(iOS)
        Brand.goal.opacity(0.5)
        #else
        Theme.goal.opacity(0.5)
        #endif
    }

    /// iPhone : la rampe du site (ancienne `MonthlyHeatmapView.siteColor`).
    /// Mac : la même logique en couleurs système.
    private func color(_ fill: DashboardCellFill) -> Color {
        #if os(iOS)
        switch fill {
        case .excluded: return Brand.emptyCell.opacity(0.35)
        case .empty: return Brand.emptyCell
        case .partial(let share): return Brand.waterLight.opacity(0.25 + 0.6 * share)
        case .goal: return Brand.goal
        case .beyond: return Brand.goalLight
        }
        #else
        switch fill {
        case .excluded: return Color.primary.opacity(0.03)
        case .empty: return colorScheme == .dark ? Color(white: 0.1) : Color(white: 0.85)
        case .partial(let share): return Theme.water.opacity(0.25 + 0.6 * share)
        case .goal, .beyond: return Theme.goal
        }
        #endif
    }
}
```

- [ ] **Step 6: Les chaînes**

`build/strings-t4.json` :

```json
[
  {"key": "Volume", "comment": "Dashboard card title: amount counted per day, week or month",
   "de": "Volumen", "es": "Volumen", "fr": "Volume", "it": "Volume", "ja": "量", "nl": "Volume",
   "pt": "Volume", "zh-Hans": "饮水量"},
  {"key": "Week of %@", "comment": "Dashboard volume bar for a week; %@ is its first day",
   "de": "Woche vom %@", "es": "Semana del %@", "fr": "Semaine du %@", "it": "Settimana del %@",
   "ja": "%@ の週", "nl": "Week van %@", "pt": "Semana de %@", "zh-Hans": "%@ 当周"},
  {"key": "Nothing logged", "comment": "Dashboard bar or day without any intake",
   "de": "Nichts eingetragen", "es": "Nada registrado", "fr": "Rien de noté", "it": "Niente registrato",
   "ja": "記録なし", "nl": "Niets geregistreerd", "pt": "Nada registrado", "zh-Hans": "无记录"},
  {"key": "Not in the filter", "comment": "Dashboard calendar: day left out by the day filter",
   "de": "Nicht im Filter", "es": "Fuera del filtro", "fr": "Hors du filtre", "it": "Escluso dal filtro",
   "ja": "フィルタ対象外", "nl": "Buiten het filter", "pt": "Fora do filtro", "zh-Hans": "不在筛选范围内"}
]
```

« Volume » (titre de la carte, posé en Task 5) est ajouté ici avec les autres chaînes des cartes. Clés existantes réutilisées : `Less`, `More`.

Run: ADD_STRINGS avec `build/strings-t4.json`, puis STRINGS.
Expected: `✓ 4 clé(s) dans …` ; STRINGS n'affiche rien.

- [ ] **Step 7: Tests, compilations, lint**

Run: TEST, COUNT, BUILD_IOS, LINT.
Expected: `TEST SUCCEEDED` ; `"passedTests" : 500`, `"failedTests" : 0` ; `BUILD SUCCEEDED` ; aucune erreur SwiftLint.

Si `.help(Text + Text)` ne compile pas sur iOS 18 (concaténation de `Text` dans `help`), passer une `String` : `"\(day.date.formatted(.dateTime.day().month(.abbreviated).year())) · \(value(of: day))"`.

- [ ] **Step 8: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-dashboard" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarUI/DashboardCalendarLayout.swift src/HydroBar/HydroBarUI/DashboardVolumeChart.swift \
  src/HydroBar/HydroBarUI/DashboardCalendarView.swift src/HydroBar/HydroBarTests/DashboardCalendarLayoutTests.swift \
  src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "$(cat <<'MSG'
Tableau de bord : cartes Volume et Calendrier

Volume : barres par jour, semaine ou mois, groupes partiels estompés,
objectif moyen en pointillés ; une barre de jour ouvre le jour, une barre
de semaine ou de mois affiche sa bulle. Calendrier : rangée, grille de
30 jours ou colonnes de semaines avec les mois, jours exclus estompés,
rampe de l'eau jusqu'à l'objectif. Mise en page extraite et testée.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
)"
```

---

### Task 5: Le tableau de bord dans les statistiques, détail d'un jour sur Mac

**Files:**
- Modify (réécrit) : `src/HydroBar/HydroBarUI/StatisticsView.swift`
- Create: `src/HydroBar/HydroBarUI/DayDetailView.swift` (Mac)
- Modify: `src/HydroBar/HydroBarUI/HourlyPatternView.swift`, `DrinkBreakdownView.swift`, `PastDrinkForm.swift`
- Modify: `src/HydroBar/HydroBarUI/StatsComponents.swift`, `StatsComponents+iOS.swift`, `YearAndMonthViews.swift` (vues remplacées retirées)
- Modify: `src/HydroBar/HydroBar/MainView.swift` (appel de `StatisticsScrollView`)
- Modify: `src/HydroBar/HydroBariOS/StatisticsSheet.swift` (appel provisoire, la feuille disparaît en Task 6)
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (par ADD_STRINGS)

**Interfaces:**
- Consumes : tout ce que produisent les Tasks 1 à 4 ; `manager.$log`, `manager.log`, `manager.customDrinks`, `manager.selectableDrinks`, `manager.defaultTargetMl`, `manager.drinkName(_:)`, `manager.logAmountText(for:)`, `manager.removeEvent(id:)`, `manager.addPastDrink(amount:at:drink:)`, `manager.isLogReadOnly`, `manager.monthlySummaries`, `manager.currentStreak` ; `MonthlyRecapView`, `ReadOnlyNotice`, `DrinkIcon`, `StatsSection`, `StatsEmptyState`.
- Produces :
  - `StatisticsView(manager: HydrationManager, onOpenDay: @escaping (Date) -> Void)` ; `StatisticsView.calendarAnchor` (`"calendar"`) et `StatisticsView.alwaysAnchor` (`"always"`), identifiants de défilement.
  - `StatisticsScrollView(manager: HydrationManager)` — Mac seulement (`#if os(macOS)`), avec sa navigation interne vers `DayDetailView`.
  - `DayDetailView(manager: HydrationManager, day: Date, onBack: @escaping () -> Void)` — Mac seulement.
  - `HourlyPatternView(manager: HydrationManager, pattern: HydrationStats.HourlyPattern)`
  - `PastDrinkForm(manager: HydrationManager, day: Date? = nil, onDone: @escaping () -> Void)` : avec `day`, l'heure seule se choisit, dans `DayDetail.allowedDates`.

**Calcul hors du `body` (spec § 3.3).** `StatisticsView` garde la requête et l'instantané dans des `@State`. L'instantané est recalculé à l'apparition, quand la requête change (requête sauvegardée, transition animée sauf « Réduire les animations »), quand le journal change et au changement de jour (`.NSCalendarDayChanged`). Le journal est suivi par `manager.$log` et non par `journal.changes` : une réception de la synchro (`HydrationStore.applyRemote`) n'émet aucun `Change`, et le tableau de bord ne se mettrait pas à jour. `$log` publie avant l'affectation : on calcule avec la valeur reçue, pas avec `manager.log`.

- [ ] **Step 1: `HourlyPatternView` reçoit sa moyenne**

Dans `src/HydroBar/HydroBarUI/HourlyPatternView.swift`, remplacer :

```swift
    /// En dessous, la moyenne ne dit encore rien.
    private static let minimumDays = 3
    private static let windowDays = 30

    private var pattern: HydrationStats.HourlyPattern {
        HydrationStats.hourlyAverages(events: manager.log.events,
                                      days: Self.windowDays,
                                      today: Date())
    }
```

par :

```swift
    /// Moyenne par heure sur la période et les filtres du tableau de bord.
    let pattern: HydrationStats.HourlyPattern

    /// En dessous, la moyenne ne dit encore rien.
    private static let minimumDays = 3
```

Déplacer `let pattern` juste sous `@ObservedObject var manager: HydrationManager` (avant `@State private var hoveredHour`), pour que l'initialiseur soit `HourlyPatternView(manager:pattern:)`. Dans l'en-tête du fichier, remplacer « moyenne par heure sur 30 jours » par « moyenne par heure sur la période du tableau de bord ».

- [ ] **Step 2: `DrinkBreakdownView` dit « Boisson inconnue »**

Dans `src/HydroBar/HydroBarUI/DrinkBreakdownView.swift` :
- remplacer `let drink = manager.drink(withID: slice.drinkID)` par `let drink = drink(of: slice)` ;
- remplacer `Color(drinkTint: DrinkPalette.tint(at: manager.drink(withID: slice.drinkID).tint))` par `Color(drinkTint: DrinkPalette.tint(at: drink(of: slice).tint))` ;
- ajouter, avant `private func color(of:)` :

```swift
    /// Historique : un identifiant inconnu n'est pas compté comme de l'eau.
    private func drink(of slice: DrinkBreakdown.Slice) -> DrinkKind {
        DrinkCatalog.resolveShowingUnknown(slice.drinkID, custom: manager.customDrinks)
    }
```

- dans l'en-tête, remplacer `Carte « Boissons (30 jours) »` par `Carte « Boissons » (période du tableau de bord)`.

- [ ] **Step 3: `PastDrinkForm` limité à un jour**

Dans `src/HydroBar/HydroBarUI/PastDrinkForm.swift` :

1. Remplacer :

```swift
    @ObservedObject var manager: HydrationManager
    let onDone: () -> Void

    @State private var date = Date().addingTimeInterval(-3600)
```

par :

```swift
    @ObservedObject var manager: HydrationManager
    /// Jour du détail d'un jour (spec § 3.4) : seule l'heure se choisit, dans
    /// ce jour et pas après maintenant. `nil` : journal du jour, un an en arrière.
    let day: Date?
    let onDone: () -> Void

    @State private var date: Date
```

2. Juste après `@State private var drinkID = DrinkCatalog.waterID`, ajouter :

```swift

    init(manager: HydrationManager, day: Date? = nil, onDone: @escaping () -> Void) {
        self.manager = manager
        self.day = day
        self.onDone = onDone
        let now = Date()
        _date = State(initialValue: day.map { DayDetail.defaultEntryDate(for: $0, now: now, calendar: .current) }
                      ?? now.addingTimeInterval(-3600))
    }
```

3. Remplacer la propriété `allowedDates` par :

```swift
    /// Un an en arrière suffit : au-delà, c'est une restauration (F4). Pour
    /// un jour donné : ce jour, sans dépasser maintenant.
    private var allowedDates: ClosedRange<Date> {
        let now = Date()
        if let day, let range = DayDetail.allowedDates(for: day, now: now, calendar: .current) {
            return range
        }
        return now.addingTimeInterval(-365 * 86_400)...now
    }

    private var dateComponents: DatePickerComponents {
        day == nil ? [.date, .hourAndMinute] : [.hourAndMinute]
    }
```

4. Dans le corps iPhone, remplacer `DatePicker(selection: $date, in: allowedDates) {` par `DatePicker(selection: $date, in: allowedDates, displayedComponents: dateComponents) {`.

5. Dans le corps Mac, remplacer :

```swift
            DatePicker(String(localized: "When", comment: "Past drink form: date and time"),
                       selection: $date, in: allowedDates)
```

par :

```swift
            DatePicker(String(localized: "When", comment: "Past drink form: date and time"),
                       selection: $date, in: allowedDates, displayedComponents: dateComponents)
```

`add()` ne change pas : il passe déjà `min(date, Date())`. Les appels existants (`PastDrinkForm(manager: manager) { … }`) compilent sans changement.

- [ ] **Step 4: Le détail d'un jour sur Mac**

`src/HydroBar/HydroBarUI/DayDetailView.swift` :

```swift
//
//  DayDetailView.swift
//  HydroBar
//
//  Détail d'un jour dans le popover Mac (spec § 6) : il prend la place des
//  statistiques, avec un retour. Prises du jour, suppression au survol ou
//  par le menu contextuel (⌘Z annule, comme dans le journal du jour), prise
//  oubliée en ligne, limitée à ce jour.
//

#if os(macOS)
import SwiftUI

struct DayDetailView: View {
    @ObservedObject var manager: HydrationManager
    let day: Date
    let onBack: () -> Void

    @State private var isAddingPastDrink = false
    @State private var hoveredID: UUID?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Un jour : recherche dichotomique puis quelques prises, sans coût.
        let detail = DayDetail.make(log: manager.log, day: day, calendar: .current,
                                    defaultGoalMl: manager.defaultTargetMl)
        VStack(alignment: .leading, spacing: 12) {
            Button(action: onBack) {
                Label(String(localized: "Statistics", comment: "Title for statistics view"),
                      systemImage: "chevron.left")
                    .font(Theme.Font.calloutMedium)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundColor(.secondary)

            summary(detail)

            if manager.isLogReadOnly {
                ReadOnlyNotice()
            }

            if detail.entries.isEmpty {
                Text("Nothing logged on this day", comment: "Day detail empty state")
                    .font(Theme.Font.callout)
                    .foregroundColor(.secondary)
            } else {
                VStack(spacing: 2) {
                    ForEach(detail.entries) { entry in
                        row(entry)
                            .transition(.opacity)
                    }
                }
                .animation(Theme.motion(Theme.Motion.snappy, reduceMotion: reduceMotion),
                           value: detail.entries.map(\.id))
            }

            if !manager.isLogReadOnly {
                if isAddingPastDrink {
                    PastDrinkForm(manager: manager, day: day) { isAddingPastDrink = false }
                } else {
                    Button { isAddingPastDrink = true } label: {
                        Label(String(localized: "Add an Earlier Drink…",
                                     comment: "Button to log a drink at a past date or time"),
                              systemImage: "clock.arrow.circlepath")
                            .font(Theme.Font.caption)
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: En-tête

    private func summary(_ detail: DayDetail) -> some View {
        let hydrated = manager.displayValue(for: detail.hydratedMl)
        let goal = manager.displayValue(for: detail.goalMl)
        return VStack(alignment: .leading, spacing: 6) {
            Text(day, format: .dateTime.weekday(.wide).day().month(.wide).year())
                .font(Theme.Font.bodyEmphasis)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: String(format: String(localized: "%@ / %@"), hydrated, goal))
                .font(Theme.Font.controlMedium)
                .monospacedDigit()
                .accessibilityLabel(Text(verbatim: DashboardText.dayValue(hydrated: hydrated, goal: goal)))
            // L'objectif de l'époque, pas celui d'aujourd'hui.
            ProgressView(value: min(detail.progress, 1))
                .tint(detail.reachedGoal ? Theme.goal : Theme.water)
                .accessibilityHidden(true)
        }
    }

    // MARK: Lignes

    private func row(_ entry: DayDetail.Entry) -> some View {
        let event = entry.event
        return HStack(spacing: 10) {
            Group {
                if event.isAggregate {
                    Text("Earlier", comment: "Time label for a total imported from the previous version")
                } else {
                    Text(event.date.formatted(date: .omitted, time: .shortened))
                }
            }
            .font(Theme.Font.mono)
            .foregroundColor(.secondary)
            .frame(width: 64, alignment: .leading)

            HStack(spacing: 5) {
                DrinkIcon(drink: entry.drink, textStyle: .callout, label: manager.drinkName(entry.drink))
                    .frame(minWidth: 16)
                Text(verbatim: manager.logAmountText(for: event))
                    .font(Theme.Font.bodyMedium)
                    .lineLimit(1)
            }

            Spacer()

            if !manager.isLogReadOnly {
                Button { manager.removeEvent(id: event.id) } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(Theme.Font.body)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                // Au survol de la ligne (spec § 6) ; VoiceOver passe par l'action de la ligne.
                .opacity(hoveredID == event.id ? 1 : 0)
                .help(String(localized: "Remove this entry (⌘Z to undo)",
                             comment: "Tooltip of the delete button in today's log"))
                .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.primary.opacity(0.04))
        .cornerRadius(6)
        .contentShape(Rectangle())
        .onHover { inside in
            if inside {
                hoveredID = event.id
            } else if hoveredID == event.id {
                hoveredID = nil
            }
        }
        .contextMenu {
            if !manager.isLogReadOnly {
                Button(role: .destructive) { manager.removeEvent(id: event.id) } label: {
                    Text("Remove entry", comment: "VoiceOver label of the delete button in today's log")
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: Text("Remove entry", comment: "VoiceOver label of the delete button in today's log")) {
            manager.removeEvent(id: event.id)
        }
    }
}
#endif
```

- [ ] **Step 5: `StatisticsView` devient le tableau de bord**

Remplacer tout le contenu de `src/HydroBar/HydroBarUI/StatisticsView.swift` par :

```swift
//
//  StatisticsView.swift
//  HydroBar
//
//  Created by Antoine DX on 13/01/2026.
//
//  Le tableau de bord (sous-projet 3) : barre de requête, chiffres clés,
//  Volume, Calendrier, heures et boissons sur la période ; puis, sous
//  « Toujours », le bilan du mois et la série, hors période et hors filtres.
//

import SwiftUI
import Combine
#if os(macOS)
import AppKit
#endif

#if os(macOS)
// MARK: - StatisticsScrollView (Mac)

/// Les statistiques dans leur zone défilante, avec la marge du popover.
///
/// Quand les barres de défilement sont toujours visibles (réglage système, ou
/// souris branchée), la barre prend une quinzaine de points à droite du contenu
/// au lieu de flotter par-dessus : la marge de droite faisait 35 pt, celle de
/// gauche 20. La marge de droite est donc réduite de ce que la barre occupe.
/// La barre vit dans la marge, jamais sur le contenu, et les blocs restent à
/// égale distance des deux bords du popover dans les deux cas.
///
/// Le détail d'un jour s'ouvre ici, à la place des statistiques (spec § 6) :
/// la navigation est interne, `ViewType` ne change pas.
struct StatisticsScrollView: View {
    @ObservedObject var manager: HydrationManager

    @State private var openedDay: Date?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Largeur de la zone défilante, et largeur qu'elle laisse à son contenu.
    @State private var viewportWidth: CGFloat = 0
    @State private var contentWidth: CGFloat = 0

    /// Ce que la barre de défilement retire au contenu : 0 quand elle flotte.
    private var scrollerGutter: CGFloat {
        guard viewportWidth > 0, contentWidth > 0 else {
            // Avant la première mesure, ce qu'AppKit annonce : la marge est
            // juste dès la première image.
            return NSScroller.preferredScrollerStyle == .legacy
                ? NSScroller.scrollerWidth(for: .regular, scrollerStyle: .legacy)
                : 0
        }
        return max(viewportWidth - contentWidth, 0)
    }

    var body: some View {
        ScrollView {
            Group {
                if let day = openedDay {
                    DayDetailView(manager: manager, day: day) { open(nil) }
                } else {
                    StatisticsView(manager: manager) { open($0) }
                }
            }
            .padding(.leading, Theme.Spacing.inset)
            .padding(.trailing, max(Theme.Spacing.inset - scrollerGutter, 0))
            .padding(.vertical, Theme.Spacing.inset)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { contentWidth = $0 }
        }
        // Changer de page repart du haut.
        .id(openedDay)
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { viewportWidth = $0 }
    }

    private func open(_ day: Date?) {
        withAnimation(Theme.motion(Theme.Motion.snappy, reduceMotion: reduceMotion)) {
            openedDay = day
        }
    }
}
#endif

// MARK: - StatisticsView

/// Le contenu du tableau de bord, sans marge : c'est le conteneur (popover
/// Mac, page iPhone) qui la pose, une fois, pour tous les blocs.
struct StatisticsView: View {
    @ObservedObject var manager: HydrationManager
    /// Ouvre le détail d'un jour : page du popover sur Mac, feuille sur iPhone.
    let onOpenDay: (Date) -> Void

    @State private var query = StatisticsView.initialQuery
    /// Calculé hors du `body` (spec § 3.3) ; `nil` avant la première apparition.
    @State private var snapshot: DashboardSnapshot?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Identifiants de défilement (captures de recette, Task 6).
    static let calendarAnchor = "calendar"
    static let alwaysAnchor = "always"

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.section) {
            DashboardQueryBar(query: $query, drinks: filterDrinks, drinkName: DrinkCatalog.displayName)

            if let snapshot {
                if snapshot.isEmpty {
                    emptyState
                } else {
                    cards(snapshot)
                }
            }

            always
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear { recompute(with: manager.log) }
        .onChange(of: query) {
            query.save(to: .standard)
            withAnimation(Theme.motion(Theme.Motion.snappy, reduceMotion: reduceMotion)) {
                recompute(with: manager.log)
            }
        }
        // `$log` publie avant l'affectation : la valeur reçue est la nouvelle.
        // Pas `journal.changes` : une réception de la synchro n'y passe pas.
        .onReceive(manager.$log.dropFirst()) { recompute(with: $0) }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
            .receive(on: RunLoop.main)) { _ in
            recompute(with: manager.log)
        }
    }

    // MARK: Calcul

    private static var initialQuery: DashboardQuery {
        DashboardQuery.load(from: .standard)
    }

    private func recompute(with log: IntakeLog) {
        snapshot = Dashboard.snapshot(log: log, query: query, now: Date(), calendar: .current,
                                      defaultGoalMl: manager.defaultTargetMl)
    }

    /// Boissons du menu Filtres : celles qu'on peut choisir, puis les
    /// archivées ou inconnues présentes dans la période ou déjà cochées.
    private var filterDrinks: [DrinkKind] {
        let custom = manager.customDrinks
        return DashboardQuery.filterableDrinkIDs(selectable: manager.selectableDrinks,
                                                 present: snapshot?.presentDrinkIDs ?? [],
                                                 selected: query.drinkIDs)
            .map { DrinkCatalog.resolveShowingUnknown($0, custom: custom) }
    }

    // MARK: Cartes de la période

    @ViewBuilder
    private func cards(_ snapshot: DashboardSnapshot) -> some View {
        DashboardFigures(manager: manager, snapshot: snapshot)

        StatsSection(Text("Volume", comment: "Dashboard card title: amount counted per day, week or month")) {
            DashboardVolumeChart(manager: manager, snapshot: snapshot, onOpenDay: onOpenDay)
        }

        StatsSection(Text("Calendar", comment: "Dashboard card title: one square per day of the period")) {
            DashboardCalendarView(manager: manager, snapshot: snapshot, onOpenDay: onOpenDay)
        }
        .id(Self.calendarAnchor)

        StatsSection(Text("When You Drink", comment: "Dashboard card title: average intake by hour")) {
            HourlyPatternView(manager: manager, pattern: snapshot.hourly)
        }

        // Seulement si une autre boisson que l'eau apparaît.
        if !snapshot.drinks.isEmpty {
            StatsSection(Text("Drinks", comment: "Settings section and statistics card: drink types")) {
                DrinkBreakdownView(manager: manager, slices: snapshot.drinks)
            }
        }
    }

    /// Période sans prise, ou filtre qui ne retient rien (spec § 4).
    private var emptyState: some View {
        VStack(spacing: Theme.Spacing.title) {
            StatsEmptyState(systemImage: "calendar",
                            message: Text("Nothing logged for this period", comment: "Dashboard empty state"))
            if query.isFiltered {
                Button(String(localized: "Show All", comment: "Dashboard: remove every filter")) {
                    query = query.withoutFilters
                }
                .buttonStyle(.borderless)
                #if os(iOS)
                .font(StatsFont.calloutEmphasis)
                .tint(Brand.waterLight)
                .frame(minHeight: 44)
                #else
                .font(Theme.Font.calloutEmphasis)
                #endif
            }
        }
    }

    // MARK: Toujours

    /// Le bilan n'existe qu'à partir du premier jour noté du mois. Sans lui,
    /// la section se réduisait à son titre, collé à la section suivante.
    private var hasMonthlyRecap: Bool {
        (manager.monthlySummaries.last?.trackedDays ?? 0) > 0
    }

    /// Hors période et hors filtres, sous un intertitre discret : l'utilisateur
    /// comprend qu'ils ne suivent pas le sélecteur.
    @ViewBuilder
    private var always: some View {
        Text("Always", comment: "Dashboard: heading of the cards that ignore the period and filters")
            #if os(iOS)
            .font(StatsFont.footnoteEmphasis)
            .foregroundStyle(Brand.labelOnDark2)
            #else
            .font(Theme.Font.sectionTitle)
            .foregroundColor(.secondary)
            #endif
            .textCase(.uppercase)
            .accessibilityAddTraits(.isHeader)
            .id(Self.alwaysAnchor)

        if hasMonthlyRecap {
            #if os(iOS)
            StatsSection(Text("This Month", comment: "Title for the monthly recap section")) {
                MonthlyRecapView(manager: manager)
            }
            .plain()
            #else
            StatsSection(Text("This Month", comment: "Title for the monthly recap section")) {
                MonthlyRecapView(manager: manager)
            }
            #endif
        }

        StreakCard(streak: manager.currentStreak)
    }
}

// MARK: - Série

/// La carte de la série, inchangée (spec § 7 : à la fusion, la version de
/// `ios-gamification` la remplace, au même endroit).
private struct StreakCard: View {
    let streak: Int

    var body: some View {
        VStack(spacing: 4) {
            Text(String(localized: "Current streak: \(streak) days 🔥", comment: "Current streak display with number of days"))
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(.primary)

            if streak > 3 {
                Text("You're unstoppable!", comment: "Motivational message for long streaks")
                    #if os(iOS)
                    .font(StatsFont.captionMedium)
                    #else
                    .font(Theme.Font.captionMedium)
                    #endif
                    .foregroundColor(Theme.goal)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .padding(.horizontal, Theme.Spacing.tile)
        #if os(iOS)
        .statCardBackground()
        #else
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .fill(
                    LinearGradient(
                        colors: [
                            Theme.goal.opacity(0.1),
                            Theme.water.opacity(0.05)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
        )
        .overlay(
            // strokeBorder : le trait reste à l'intérieur du bloc, sur la
            // même ligne que les autres (stroke débordait de 0,75 pt).
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .strokeBorder(
                    streak > 3 ? Theme.goal.opacity(0.3) : Theme.water.opacity(0.2),
                    lineWidth: 1.5
                )
        )
        #endif
    }
}

#if os(macOS)
#Preview {
    StatisticsScrollView(manager: HydrationManager.shared)
        .frame(width: 320, height: 620)
        .background(Color.black)
}
#endif
```

Le texte de la série (`Current streak: \(streak) days 🔥`) garde exactement sa clé : ne pas le reformuler.

- [ ] **Step 6: Retirer les vues remplacées**

`StatsHeaderView`, `WeeklyChartView`, `MonthlyHeatmapView` (avec la `#Preview` de fin de fichier), `YearChartView` et `MonthlyHeatmapView.siteColor` ne servent plus (spec § 4 : Volume remplace « Cette semaine » et « Votre année », les chiffres clés remplacent `StatsHeaderView`, le Calendrier remplace la Régularité ; la rampe iPhone vit dans `DashboardCalendarView`) :

```bash
python3 -I - <<'EOF'
from pathlib import Path
root = Path("src/HydroBar/HydroBarUI")

p = root / "StatsComponents.swift"
s = p.read_text()
p.write_text(s[:s.index("// MARK: - StatsHeaderView")].rstrip() + "\n")

p = root / "YearAndMonthViews.swift"
s = p.read_text()
s = s[:s.index("// MARK: - Année")] + s[s.index("// MARK: - Bilan du mois"):]
s = s.replace("//  Vue sur l'année (moyenne quotidienne de chaque mois) et bilan du mois,\n"
              "//  partageable en image. Possibles depuis que l'historique n'est plus tronqué\n"
              "//  à 30 jours.\n",
              "//  Bilan du mois, partageable en image. La vue sur l'année est devenue la\n"
              "//  carte Volume du tableau de bord, sur 1 an.\n")
p.write_text(s)

p = root / "StatsComponents+iOS.swift"
s = p.read_text()
start = s.index("extension MonthlyHeatmapView {")
s = s[:start].rstrip() + "\n" + s[s.index("#endif", start):]
s = s.replace("//  Ce que les statistiques n'emploient que sur iPhone : les polices du site,\n"
              "//  la vitre des cartes et la rampe de couleurs de la heatmap.\n",
              "//  Ce que les statistiques n'emploient que sur iPhone : les polices du site\n"
              "//  et la vitre des cartes.\n")
p.write_text(s)
EOF
grep -rn "StatsHeaderView\|WeeklyChartView\|MonthlyHeatmapView\|YearChartView\|siteColor" src/HydroBar --include=*.swift
```

Expected : le `grep` final n'affiche rien. Vérifier à la lecture que `YearAndMonthViews.swift` commence bien par son en-tête modifié, ses imports, puis `// MARK: - Bilan du mois`. Les fonctions du manager qui nourrissaient ces vues (`getLast30DaysData`, `dailyAverage`, `weeklyTotal`…) restent : des tests les couvrent, et `HydrationManager.swift` ne change pas dans ce plan.

Les anciennes clés (« This Week », « Your Year », « Consistency (30 days) », « When You Drink (30 days) », « Drinks (30 days) », « Weekly Total ») ne sont pas supprimées à la main : Xcode les marque `stale` à la compilation, et STRINGS les ignore.

- [ ] **Step 7: Appels**

`src/HydroBar/HydroBar/MainView.swift` : remplacer

```swift
                    StatisticsScrollView(manager: manager, currentView: $currentView)
```

par

```swift
                    StatisticsScrollView(manager: manager)
```

`src/HydroBar/HydroBariOS/StatisticsSheet.swift` (provisoire, supprimée en Task 6) : retirer les quatre lignes

```swift
    /// `StatisticsView` ne s'en sert pas pour naviguer (le retour du Mac vit
    /// dans MainView) : une valeur fixe suffit, la feuille se ferme par « Done ».
    @State private var currentView: ViewType = .statistics
```

(le commentaire et la propriété), et remplacer `StatisticsView(manager: manager, currentView: $currentView)` par `StatisticsView(manager: manager) { _ in }`.

- [ ] **Step 8: Les chaînes**

`build/strings-t5.json` :

```json
[
  {"key": "Calendar", "comment": "Dashboard card title: one square per day of the period",
   "de": "Kalender", "es": "Calendario", "fr": "Calendrier", "it": "Calendario", "ja": "カレンダー",
   "nl": "Kalender", "pt": "Calendário", "zh-Hans": "日历"},
  {"key": "When You Drink", "comment": "Dashboard card title: average intake by hour",
   "de": "Wann du trinkst", "es": "Cuándo bebes", "fr": "Quand vous buvez", "it": "Quando bevi",
   "ja": "飲む時間帯", "nl": "Wanneer je drinkt", "pt": "Quando você bebe", "zh-Hans": "饮水时段"},
  {"key": "Always", "comment": "Dashboard: heading of the cards that ignore the period and filters",
   "de": "Immer", "es": "Siempre", "fr": "Toujours", "it": "Sempre", "ja": "常に表示", "nl": "Altijd",
   "pt": "Sempre", "zh-Hans": "始终显示"},
  {"key": "Nothing logged for this period", "comment": "Dashboard empty state",
   "de": "In diesem Zeitraum nichts eingetragen", "es": "Nada registrado en este periodo",
   "fr": "Rien de noté sur cette période", "it": "Niente registrato in questo periodo",
   "ja": "この期間の記録はありません", "nl": "Niets geregistreerd in deze periode",
   "pt": "Nada registrado neste período", "zh-Hans": "此时段内无记录"},
  {"key": "Nothing logged on this day", "comment": "Day detail empty state",
   "de": "An diesem Tag nichts eingetragen", "es": "Nada registrado este día", "fr": "Rien de noté ce jour-là",
   "it": "Niente registrato in questo giorno", "ja": "この日の記録はありません",
   "nl": "Niets geregistreerd op deze dag", "pt": "Nada registrado neste dia", "zh-Hans": "这一天无记录"}
]
```

Clés existantes réutilisées : `Volume` (Task 4), `Drinks`, `This Month`, `Statistics`, `Earlier`, `Remove entry`, `Remove this entry (⌘Z to undo)`, `Add an Earlier Drink…`, `%@ / %@`.

Run: ADD_STRINGS avec `build/strings-t5.json`, puis STRINGS.
Expected: `✓ 5 clé(s) dans …` ; STRINGS n'affiche rien.

- [ ] **Step 9: Tests et compilations**

Run: TEST, COUNT, BUILD_APPSTORE, BUILD_IOS, GUARDS, LINT.
Expected: `TEST SUCCEEDED` ; `"passedTests" : 500`, `"failedTests" : 0` (aucun test ajouté) ; `BUILD SUCCEEDED` deux fois ; gardes muettes ; aucune erreur SwiftLint (`StatsComponents.swift` passe sous les 200 lignes).

- [ ] **Step 10: Coup d'œil iPhone (par l'ancienne feuille)**

```bash
DEV=51015D1B-BDC8-4FD9-9B92-CD63B9A5E9E0
xcrun simctl boot $DEV 2>/dev/null; xcrun simctl bootstatus $DEV -b >/dev/null
xcrun simctl ui $DEV appearance dark
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl install $DEV build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo -HBScreen stats && sleep 5
xcrun simctl io $DEV screenshot build/t5-stats.png
```

Lire `build/t5-stats.png` avec Read. Attendu : la barre de période (30 j sélectionné), les chiffres clés (Moyenne avec sa comparaison, Total, Objectif atteint), le début de la carte Volume. Rien ne déborde à droite. Si la carte est vide (« Rien de noté sur cette période »), vérifier que `-HBDrinks demo` est bien passé.

- [ ] **Step 11: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-dashboard" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarUI/StatisticsView.swift src/HydroBar/HydroBarUI/DayDetailView.swift \
  src/HydroBar/HydroBarUI/HourlyPatternView.swift src/HydroBar/HydroBarUI/DrinkBreakdownView.swift \
  src/HydroBar/HydroBarUI/PastDrinkForm.swift src/HydroBar/HydroBarUI/StatsComponents.swift \
  "src/HydroBar/HydroBarUI/StatsComponents+iOS.swift" src/HydroBar/HydroBarUI/YearAndMonthViews.swift \
  src/HydroBar/HydroBar/MainView.swift src/HydroBar/HydroBariOS/StatisticsSheet.swift \
  src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "$(cat <<'MSG'
Tableau de bord : les statistiques deviennent le tableau de bord

StatisticsView calcule l'instantané dans un @State (apparition, requête,
journal par $log, changement de jour) et enchaîne barre de requête,
chiffres clés, Volume, Calendrier, heures et boissons, puis « Toujours » :
bilan du mois et série. Sur Mac, le détail d'un jour s'ouvre dans le
popover (suppression au survol ou au menu contextuel, ⌘Z, prise oubliée
limitée au jour). Cette semaine, Votre année, la heatmap et l'en-tête
d'indicateurs sont retirés.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
)"
```

---

### Task 6: Pager iPhone, page Tableau de bord et détail d'un jour en feuille

**Files:**
- Create: `src/HydroBar/HydroBarCore/DashboardDebug.swift`
- Create: `src/HydroBar/HydroBariOS/DashboardPage.swift`
- Create: `src/HydroBar/HydroBariOS/DayDetailSheet.swift`
- Modify: `src/HydroBar/HydroBariOS/HydroBariOSApp.swift` (`RootView`)
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift`, `TodayLogSheet.swift`
- Delete: `src/HydroBar/HydroBariOS/StatisticsSheet.swift`
- Modify: `src/HydroBar/HydroBarUI/StatisticsView.swift` (requête de debug)
- Modify: `src/HydroBar/HydroBarCore/DrinkBreakdown.swift` (`DrinkDemo.yearLog`), `src/HydroBar/HydroBarShared/HydrationManager+Drinks.swift` (`-HBDrinks year`)
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (par ADD_STRINGS)
- Test: `src/HydroBar/HydroBarTests/DashboardDebugTests.swift`

**Interfaces:**
- Consumes : `StatisticsView(manager:onOpenDay:)`, `StatisticsView.calendarAnchor`, `.alwaysAnchor` (Task 5) ; `DayDetail` (Task 2) ; `PastDrinkForm(manager:day:onDone:)` (Task 5) ; `DashboardText.dayValue` (Task 3) ; `DashboardQuery`, `DashboardPeriod` (Task 1) ; `NotificationPlate`, `KeyboardDoneToolbar`, `DrinkBadge`, `glassPane`, `WallpaperView`, `PressableStyle`, `GlassIconButton`.
- Produces :
  - `enum DashboardDebug` : `value(after: String, in: [String]) -> String?`, `opensDashboard(arguments:) -> Bool`, `dayOffset(arguments:) -> Int?`, `query(arguments:) -> DashboardQuery?`, `query(parsing: String) -> DashboardQuery?`
  - `DrinkDemo.yearLog(now: Date, calendar: Calendar) -> IntakeLog`
  - `struct OpenedDay: Identifiable { let date: Date }`, `struct DashboardPage: View` (`init(manager:)`), `struct PageDots: View` (`init(count: Int, selection: Binding<Int>)`)
  - `struct DayDetailSheet: View` (`init(manager: HydrationManager, day: Date)`)
  - `RootView.Page: Int, CaseIterable, Hashable { case today, dashboard }`
  - `TodayView(manager:initialSheet:isCovered:onShowDashboard:)` ; `TodayView.InitialSheet` perd `.statistics`
  - `extension View { func rowStyle(separator: Bool = true) -> some View }` devient interne (partagée par `DayDetailSheet`).

**Ce que voit l'utilisateur (spec § 5).** L'app s'ouvre toujours sur Aujourd'hui. Un glissement horizontal mène au Tableau de bord ; deux points, en bas, au-dessus du bord de la vitre, disent la page. Le fond d'écran reste immobile pendant le geste : il est derrière le pager. Le bouton Statistiques d'Aujourd'hui fait glisser vers la page 2. La page a un titre en Bricolage, puis le tableau de bord ; elle défile verticalement. Toucher une barre de jour ou une case ouvre le jour en feuille (moyenne ou grande) : date, petit anneau avec le total et l'objectif de l'époque, prises en lignes fines (balayer pour supprimer, plaque « Annuler » du journal), « Ajouter une boisson oubliée… » limité au jour.

- [ ] **Step 1: Tests des arguments de debug (qui échouent)**

`src/HydroBar/HydroBarTests/DashboardDebugTests.swift` :

```swift
//
//  DashboardDebugTests.swift
//  HydroBarTests
//
//  Arguments de lancement des captures (spec § 5) : `-HBPage`, `-HBScreen
//  stats`, `-HBDayDetail -N` et `-HBDashboard "<requête>"`.
//

import Testing
import Foundation
@testable import HydroBar

@Test func dashboardDebugReadsFlagsFromTheRawArguments() {
    let arguments = ["HydroBar", "-HBSync", "off", "-HBDayDetail", "-3", "-HBPage", "dashboard"]
    #expect(DashboardDebug.value(after: "-HBSync", in: arguments) == "off")
    #expect(DashboardDebug.value(after: "-HBPage", in: ["-HBPage"]) == nil)
    #expect(DashboardDebug.dayOffset(arguments: arguments) == -3)
    #expect(DashboardDebug.dayOffset(arguments: ["-HBDayDetail", "2"]) == -2)
    #expect(DashboardDebug.dayOffset(arguments: ["-HBDayDetail", "hier"]) == nil)
    #expect(DashboardDebug.opensDashboard(arguments: arguments))
    #expect(DashboardDebug.opensDashboard(arguments: ["-HBScreen", "stats"]))
    #expect(!DashboardDebug.opensDashboard(arguments: ["-HBScreen", "log"]))
}

@Test func dashboardDebugParsesAQuery() {
    let query = DashboardDebug.query(parsing: "period=quarter;drinks=coffee,tea;days=weekdays")
    #expect(query == DashboardQuery(period: .quarter, drinkIDs: ["coffee", "tea"], weekdays: DashboardQuery.workdays))
    #expect(DashboardDebug.query(parsing: "days=1,7") == DashboardQuery(weekdays: [1, 7]))
    #expect(DashboardDebug.query(parsing: " period = half ") == DashboardQuery(period: .half))
    #expect(DashboardDebug.query(arguments: ["-HBDashboard", "period=year"]) == DashboardQuery(period: .year))
}

@Test func dashboardDebugIgnoresJunk() {
    #expect(DashboardDebug.query(parsing: "") == nil)
    #expect(DashboardDebug.query(parsing: "colour=blue") == nil)
    // Période inconnue ignorée, le reste compte.
    #expect(DashboardDebug.query(parsing: "period=decade;days=weekend")
            == DashboardQuery(weekdays: DashboardQuery.weekend))
    #expect(DashboardDebug.query(arguments: ["-HBSync", "off"]) == nil)
}
```

- [ ] **Step 2: Vérifier qu'ils échouent**

Run: TEST_ONE avec `-only-testing:'HydroBarTests/dashboardDebugParsesAQuery()'`
Expected: échec de compilation, `cannot find 'DashboardDebug' in scope`.

- [ ] **Step 3: Les arguments de debug**

`src/HydroBar/HydroBarCore/DashboardDebug.swift` :

```swift
//
//  DashboardDebug.swift
//  HydroBar
//
//  Arguments de lancement des captures de recette du tableau de bord
//  (spec § 5). Lus dans `ProcessInfo.arguments` et non dans UserDefaults :
//  le domaine des arguments prendrait le « -3 » de `-HBDayDetail -3` pour
//  un nouveau drapeau. Les appels sont sous `#if DEBUG` ; l'analyse, pure,
//  est testée.
//

import Foundation

enum DashboardDebug {

    /// La valeur qui suit `flag`, s'il y en a une.
    static func value(after flag: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }

    /// `-HBPage dashboard`, ou `-HBScreen stats` (qui ouvrait la feuille
    /// Statistiques, disparue).
    static func opensDashboard(arguments: [String]) -> Bool {
        value(after: "-HBPage", in: arguments) == "dashboard"
            || value(after: "-HBScreen", in: arguments) == "stats"
    }

    /// `-HBDayDetail -3` : le jour d'il y a 3 jours (0 : aujourd'hui). Un
    /// nombre sans signe compte aussi en arrière.
    static func dayOffset(arguments: [String]) -> Int? {
        value(after: "-HBDayDetail", in: arguments).flatMap { Int($0) }.map { -abs($0) }
    }

    static func query(arguments: [String]) -> DashboardQuery? {
        value(after: "-HBDashboard", in: arguments).flatMap(query(parsing:))
    }

    /// `period=quarter;drinks=coffee,tea;days=weekdays`. `days` accepte
    /// `all`, `weekdays`, `weekend` ou des numéros (`1,7`, 1 = dimanche).
    /// Une clé ou une période inconnue est ignorée ; sans aucune clé
    /// comprise, `nil`.
    static func query(parsing text: String) -> DashboardQuery? {
        var period = DashboardPeriod.month
        var drinks = Set<String>()
        var days = Set<Int>()
        var understood = false
        for pair in text.split(separator: ";") {
            let parts = pair.split(separator: "=", maxSplits: 1)
                .map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 2 else { continue }
            switch parts[0] {
            case "period":
                guard let value = DashboardPeriod(rawValue: parts[1]) else { continue }
                period = value
            case "drinks":
                drinks = Set(parts[1].split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) })
            case "days":
                switch parts[1] {
                case "all": days = []
                case "weekdays": days = DashboardQuery.workdays
                case "weekend": days = DashboardQuery.weekend
                default: days = Set(parts[1].split(separator: ",").compactMap { Int($0) })
                }
            default:
                continue
            }
            understood = true
        }
        return understood ? DashboardQuery(period: period, drinkIDs: drinks, weekdays: days) : nil
    }
}
```

- [ ] **Step 4: Vérifier que les tests passent**

Run: TEST, puis COUNT.
Expected: `TEST SUCCEEDED` ; `"passedTests" : 503`, `"failedTests" : 0`.

- [ ] **Step 5: Un an de démonstration (`-HBDrinks year`)**

Dans `src/HydroBar/HydroBarCore/DrinkBreakdown.swift`, ajouter à la fin de `enum DrinkDemo` (avant son `}` final) :

```swift

    /// Un an de prises (`-HBDrinks year`), pour les captures des longues
    /// périodes : 4 à 8 prises par jour, boissons variées, un jour sur onze
    /// sans prise, objectif 2 L (1,8 L il y a plus de quatre mois).
    static func yearLog(now: Date, calendar: Calendar) -> IntakeLog {
        let drinks: [String: DrinkKind] = Dictionary(uniqueKeysWithValues:
            DrinkCatalog.builtIns.map { ($0.id, $0) } + [(kombucha.id, kombucha)])
        let rotation = ["water", "coffee", "water", "tea", "sparkling", "water", "juice", kombucha.id]
        let amounts: [Double] = [250, 330, 500]
        var log = IntakeLog(customDrinks: [kombucha])
        let today = calendar.startOfDay(for: now)
        for back in 0..<365 {
            guard let day = calendar.date(byAdding: .day, value: -back, to: today) else { continue }
            log.setGoal(back > 120 ? 1800 : 2000, on: day, calendar: calendar, setAt: DayGoal.unknownDate)
            guard back % 11 != 5 else { continue }
            let count = 4 + (back * 7 + back / 30) % 5
            for slot in 0..<count {
                guard let date = calendar.date(byAdding: .hour, value: 7 + slot * 2, to: day), date <= now,
                      let drink = drinks[rotation[(back + slot) % rotation.count]]
                else { continue }
                log.add(HydrationStore.makeEvent(amountMl: amounts[(back * 3 + slot) % amounts.count],
                                                 date: date, drink: drink))
            }
        }
        return log
    }
```

Dans `src/HydroBar/HydroBarShared/HydrationManager+Drinks.swift`, remplacer la fonction `applyDrinkDemoIfRequested()` et son commentaire par :

```swift
    /// `-HBDrinks demo|year` : journal de démonstration pour les captures
    /// (deux semaines, ou un an pour le tableau de bord). Il n'est pas écrit
    /// tout de suite, mais la prochaine prise l'écrira : simulateur seulement.
    func applyDrinkDemoIfRequested() {
        let demo: IntakeLog
        switch UserDefaults.standard.string(forKey: "HBDrinks") {
        case "demo": demo = DrinkDemo.log(now: Date(), calendar: .current)
        case "year": demo = DrinkDemo.yearLog(now: Date(), calendar: .current)
        default: return
        }
        journal.replaceLog(demo, persist: false)
        publishJournal()
    }
```

(Le `#if DEBUG` / `#endif` qui l'entourent restent.)

- [ ] **Step 6: Requête de debug dans `StatisticsView`**

Dans `src/HydroBar/HydroBarUI/StatisticsView.swift`, remplacer :

```swift
    private static var initialQuery: DashboardQuery {
        DashboardQuery.load(from: .standard)
    }
```

par :

```swift
    private static var initialQuery: DashboardQuery {
        #if DEBUG
        // Captures : `-HBDashboard "period=quarter;drinks=coffee,tea;days=weekdays"`.
        if let query = DashboardDebug.query(arguments: ProcessInfo.processInfo.arguments) {
            return query
        }
        #endif
        return DashboardQuery.load(from: .standard)
    }
```

- [ ] **Step 7: `rowStyle` partagé**

Dans `src/HydroBar/HydroBariOS/TodayLogSheet.swift`, remplacer :

```swift
private extension View {
    /// Ligne de liste transparente, filet blanc à 12 %.
```

par :

```swift
extension View {
    /// Ligne de liste transparente, filet blanc à 12 %. Partagée par le
    /// journal du jour et le détail d'un jour.
```

- [ ] **Step 8: La feuille du détail d'un jour**

`src/HydroBar/HydroBariOS/DayDetailSheet.swift` :

```swift
//
//  DayDetailSheet.swift
//  HydroBariOS
//
//  Détail d'un jour du tableau de bord (spec § 5) : date, petit anneau avec
//  le total et l'objectif de l'époque, prises en lignes fines (balayer pour
//  supprimer, plaque « Annuler » du journal), prise oubliée limitée au jour.
//  Fond d'écran du site, vitre profonde, comme le journal du jour.
//

import SwiftUI
import UIKit

struct DayDetailSheet: View {
    @ObservedObject var manager: HydrationManager
    let day: Date

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsUndo = false
    @State private var undoToken = 0
    @State private var addsPastDrink = false
    @State private var removedAmountMl: Double?

    var body: some View {
        let detail = DayDetail.make(log: manager.log, day: day, calendar: .current,
                                    defaultGoalMl: manager.defaultTargetMl)
        VStack(spacing: 14) {
            header(detail)
            List {
                if manager.isLogReadOnly {
                    ReadOnlyNotice()
                        .rowStyle(separator: false)
                }
                if detail.entries.isEmpty {
                    Text("Nothing logged on this day", comment: "Day detail empty state")
                        .font(BrandFonts.text(15, relativeTo: .subheadline))
                        .foregroundStyle(Brand.labelOnDark2)
                        .rowStyle()
                }
                ForEach(detail.entries) { entry in
                    DayEntryRow(manager: manager, entry: entry)
                        .rowStyle()
                        .swipeActions {
                            if !manager.isLogReadOnly {
                                Button(role: .destructive) { remove(entry.event) } label: {
                                    Label(String(localized: "Remove entry",
                                                 comment: "VoiceOver label of the delete button in today's log"),
                                          systemImage: "trash")
                                }
                            }
                        }
                }
                if !manager.isLogReadOnly {
                    pastDrinkSection
                        .rowStyle(separator: false)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            // Le pavé décimal du formulaire n'a pas de touche Entrée.
            .modifier(KeyboardDoneToolbar())
            .glassPane(.deep, cornerRadius: 26)
        }
        .padding(.horizontal, 16)
        .padding(.top, 20)
        .padding(.bottom, 12)
        .overlay(alignment: .bottom) {
            if showsUndo {
                NotificationPlate(title: "HydroBar",
                                  message: undoMessage,
                                  actionTitle: String(localized: "Undo", comment: "Undo menu item")) {
                    _ = manager.undo()
                    showsUndo = false
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 28)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? nil : Brand.uiCurve(0.45), value: showsUndo)
        // `undo()` annule la dernière action : après un ajout, « Annuler »
        // retirerait la prise ajoutée au lieu de rendre celle supprimée.
        .onChange(of: addsPastDrink) { if addsPastDrink { withdrawUndo() } }
        .onChange(of: manager.log.events.count) { old, new in if new > old { withdrawUndo() } }
        .presentationDetents([.medium, .large])
        .presentationBackground { WallpaperView() }
        .preferredColorScheme(.dark)
    }

    // MARK: En-tête

    private func header(_ detail: DayDetail) -> some View {
        let hydrated = manager.displayValue(for: detail.hydratedMl)
        let goal = manager.displayValue(for: detail.goalMl)
        return HStack(spacing: 12) {
            DayRing(progress: detail.progress, reachedGoal: detail.reachedGoal)
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(day, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(BrandFonts.display(20, relativeTo: .title3))
                    .foregroundStyle(Brand.labelOnDark)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: String(format: String(localized: "%@ / %@"), hydrated, goal))
                    .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                    .monospacedDigit()
                    .foregroundStyle(Brand.labelOnDark2)
                    .accessibilityLabel(Text(verbatim: DashboardText.dayValue(hydrated: hydrated, goal: goal)))
            }
            Spacer(minLength: 8)
            Button { dismiss() } label: {
                Text("Done", comment: "Onboarding navigation")
                    .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                    .padding(.horizontal, 18)
                    .frame(minHeight: 44)
                    .background(Capsule().fill(Brand.glassControl))
                    .overlay(Capsule().strokeBorder(Brand.glassControlRim, lineWidth: 1))
                    .contentShape(Capsule())
            }
            .buttonStyle(PressableStyle())
        }
        .padding(.horizontal, 4)
    }

    // MARK: Prise oubliée

    @ViewBuilder private var pastDrinkSection: some View {
        if addsPastDrink {
            // Boutons sans bordure : chacun ne répond qu'à son propre tap.
            PastDrinkForm(manager: manager, day: day) { addsPastDrink = false }
                .buttonStyle(.borderless)
                .tint(Brand.waterLight)
                .padding(4)
                .glassPane(.dark, cornerRadius: 18)
        } else {
            Button { addsPastDrink = true } label: {
                Label(String(localized: "Add an Earlier Drink…",
                             comment: "Button to log a drink at a past date or time"),
                      systemImage: "clock.arrow.circlepath")
                    .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Capsule().fill(Brand.glassControl))
                    .overlay(Capsule().strokeBorder(Brand.glassControlRim, lineWidth: 1))
                    .contentShape(Capsule())
            }
            .buttonStyle(PressableStyle())
        }
    }

    // MARK: Suppression et annulation (comme TodayLogSheet)

    private func remove(_ event: IntakeEvent) {
        removedAmountMl = event.amountMl
        manager.removeEvent(id: event.id)
        offerUndo()
    }

    /// « Boisson supprimée · 20 cl ».
    private var undoMessage: String {
        let base = String(localized: "Drink deleted",
                          comment: "Undo plate message after deleting a drink in today's log")
        guard let ml = removedAmountMl else { return base }
        return base + " · " + manager.displayValue(for: ml)
    }

    /// Cinq secondes (dix avec VoiceOver) ; une nouvelle suppression relance.
    private func offerUndo() {
        showsUndo = true
        AccessibilityNotification.Announcement(undoMessage).post()
        undoToken += 1
        let token = undoToken
        let delay: TimeInterval = UIAccessibility.isVoiceOverRunning ? 10 : 5
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            if token == undoToken { showsUndo = false }
        }
    }

    private func withdrawUndo() {
        undoToken += 1
        showsUndo = false
    }
}

/// Une prise du jour : heure (ou « Plus tôt »), pastille de la boisson,
/// « +25 cl · compte 20 cl ».
private struct DayEntryRow: View {
    @ObservedObject var manager: HydrationManager
    let entry: DayDetail.Entry
    @ScaledMetric(relativeTo: .subheadline) private var badgeSize: CGFloat = 26

    var body: some View {
        HStack(spacing: 10) {
            Group {
                if entry.event.isAggregate {
                    Text("Earlier", comment: "Time label for a total imported from the previous version")
                } else {
                    Text(entry.event.date, style: .time)
                }
            }
            .foregroundStyle(Brand.labelOnDark2)
            Spacer()
            DrinkBadge(drink: entry.drink, diameter: badgeSize)
                .accessibilityLabel(Text(verbatim: manager.drinkName(entry.drink)))
            Text(verbatim: manager.logAmountText(for: entry.event))
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
        }
        .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
        .monospacedDigit()
        .accessibilityElement(children: .combine)
    }
}

/// Petit anneau : la part de l'objectif de l'époque, vert une fois atteint.
private struct DayRing: View {
    let progress: Double
    let reachedGoal: Bool

    var body: some View {
        ZStack {
            Circle()
                .stroke(Brand.track, lineWidth: 5)
            Circle()
                .trim(from: 0, to: min(progress, 1))
                .stroke(reachedGoal ? Brand.goalGradient : Brand.waterGradient,
                        style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .accessibilityHidden(true)
    }
}
```

- [ ] **Step 9: La page Tableau de bord et ses points**

`src/HydroBar/HydroBariOS/DashboardPage.swift` :

```swift
//
//  DashboardPage.swift
//  HydroBariOS
//
//  Page 2 du pager (spec § 5) : titre en Bricolage puis le tableau de bord,
//  sur le fond d'écran posé derrière le pager. Défilement vertical ; le
//  geste horizontal reste au pager. Le détail d'un jour s'ouvre en feuille.
//

import SwiftUI

/// Jour ouvert en feuille : `sheet(item:)` veut un `Identifiable`.
struct OpenedDay: Identifiable {
    let date: Date
    var id: Date { date }
}

struct DashboardPage: View {
    @ObservedObject var manager: HydrationManager
    @State private var openedDay: OpenedDay?

    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Dashboard", comment: "Title of the iPhone dashboard page")
                        .font(BrandFonts.display(28, relativeTo: .largeTitle))
                        .foregroundStyle(Brand.labelOnDark)
                        .accessibilityAddTraits(.isHeader)
                    StatisticsView(manager: manager) { openedDay = OpenedDay(date: $0) }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            #if DEBUG
            .task { await applyDebugArguments(reader) }
            #endif
        }
        .sheet(item: $openedDay) { opened in
            DayDetailSheet(manager: manager, day: opened.date)
        }
    }

    #if DEBUG
    /// Captures : `-HBStatsAnchor calendar|always` fait défiler la page ;
    /// `-HBDayDetail -N` ouvre le jour d'il y a N jours.
    private func applyDebugArguments(_ reader: ScrollViewProxy) async {
        let arguments = ProcessInfo.processInfo.arguments
        try? await Task.sleep(for: .seconds(1))
        switch DashboardDebug.value(after: "-HBStatsAnchor", in: arguments) {
        case "calendar": reader.scrollTo(StatisticsView.calendarAnchor, anchor: .top)
        case "always": reader.scrollTo(StatisticsView.alwaysAnchor, anchor: .top)
        default: break
        }
        let calendar = Calendar.current
        if let offset = DashboardDebug.dayOffset(arguments: arguments),
           let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: Date())) {
            openedDay = OpenedDay(date: day)
        }
    }
    #endif
}

/// Indicateur de page discret, en bas, au-dessus du bord de la vitre.
/// VoiceOver : « Page 1 sur 2 », réglable par balayage vertical.
struct PageDots: View {
    let count: Int
    @Binding var selection: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<count, id: \.self) { index in
                Circle()
                    .fill(Brand.labelOnDark.opacity(index == selection ? 0.95 : 0.35))
                    .frame(width: 7, height: 7)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: String(format: String(localized: "Page %lld of %lld",
                                                                 comment: "VoiceOver: page indicator of the iPhone pager"),
                                                  selection + 1, count)))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: selection = min(selection + 1, count - 1)
            case .decrement: selection = max(selection - 1, 0)
            @unknown default: break
            }
        }
    }
}
```

- [ ] **Step 10: `TodayView` ouvre la page au lieu de la feuille**

Dans `src/HydroBar/HydroBariOS/TodayView.swift` :

1. En-tête du fichier : remplacer `//  pouce, les presets et « Maintenir pour ajouter ». Statistiques, réglages` et `//  et journal complet s'ouvrent en feuilles.` par :

```swift
//  pouce, les presets et « Maintenir pour ajouter ». Réglages et journal
//  complet s'ouvrent en feuilles ; Statistiques fait glisser le pager vers
//  le tableau de bord.
```

2. Remplacer `enum InitialSheet { case none, log, statistics, settings }` par `enum InitialSheet { case none, log, settings }`.

3. Supprimer la ligne `@State private var showsStatistics = false`.

4. Remplacer :

```swift
    let isCovered: Bool
```

par :

```swift
    let isCovered: Bool
    /// Bouton Statistiques : fait glisser le pager vers le tableau de bord.
    let onShowDashboard: () -> Void
```

5. Remplacer l'initialiseur par :

```swift
    init(manager: HydrationManager, initialSheet: InitialSheet = .none, isCovered: Bool = false,
         onShowDashboard: @escaping () -> Void = {}) {
        self.manager = manager
        self.initialSheet = initialSheet
        self.isCovered = isCovered
        self.onShowDashboard = onShowDashboard
    }
```

6. Dans `isHidden`, remplacer `isCovered || showsStatistics || showsSettings || showsLog` par `isCovered || showsSettings || showsLog`, et son commentaire `/// Une feuille ou l'accueil cache l'écran Aujourd'hui.` par `/// Une feuille, l'accueil ou la page du tableau de bord cache l'écran Aujourd'hui.`

7. Supprimer la ligne `.background { WallpaperView().ignoresSafeArea() }` (le fond est derrière le pager) et la ligne `.sheet(isPresented: $showsStatistics) { StatisticsSheet(manager: manager) }`.

8. Dans `header`, remplacer l'action `showsStatistics = true` du bouton `chart.bar.fill` par `onShowDashboard()`.

9. Dans `openInitialSheet()`, supprimer la ligne `case .statistics: showsStatistics = true`.

- [ ] **Step 11: `RootView` devient un pager**

Dans `src/HydroBar/HydroBariOS/HydroBariOSApp.swift` :

1. Remplacer le commentaire de `RootView` (`/// Écran Aujourd'hui, accueil au premier lancement, rattrapage au retour au` / `/// premier plan et écriture sur disque au départ en arrière-plan.`) par :

```swift
/// Pager Aujourd'hui / Tableau de bord, accueil au premier lancement,
/// rattrapage au retour au premier plan et écriture sur disque au départ
/// en arrière-plan.
```

2. Juste après `struct RootView: View {`, ajouter :

```swift
    /// Les deux pages côte à côte (spec § 5). Non mémorisée : l'app s'ouvre
    /// toujours sur Aujourd'hui.
    enum Page: Int, CaseIterable, Hashable {
        case today, dashboard
    }

    @State private var page: Page = RootView.initialPage
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
```

3. Remplacer :

```swift
        // Vitre sombre partout (spec § 2), quel que soit le réglage du système.
        TodayView(manager: manager, initialSheet: Self.debugInitialSheet, isCovered: showsOnboarding)
            .preferredColorScheme(.dark)
```

par :

```swift
        // Le fond d'écran est derrière le pager, pas dans chaque page : il
        // reste continu pendant le geste.
        TabView(selection: $page) {
            TodayView(manager: manager, initialSheet: Self.debugInitialSheet,
                      isCovered: showsOnboarding || page != .today) {
                withAnimation(reduceMotion ? nil : Brand.uiCurve(0.45)) { page = .dashboard }
            }
            .tag(Page.today)
            DashboardPage(manager: manager)
                .tag(Page.dashboard)
        }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .safeAreaInset(edge: .bottom, spacing: 0) {
                PageDots(count: Page.allCases.count,
                         selection: Binding(get: { page.rawValue },
                                            set: { page = Page(rawValue: $0) ?? .today }))
            }
            .background { WallpaperView().ignoresSafeArea() }
            // Vitre sombre partout (spec § 2), quel que soit le réglage du système.
            .preferredColorScheme(.dark)
```

Les modificateurs gardent l'indentation de 12 espaces du code existant.

(Les modificateurs suivants, `.modifier(LaunchVeil…)`, `.fullScreenCover`, `.alert`, `.onReceive`, `.onAppear`, `.onChange(of: scenePhase)`, ne changent pas.)

4. Dans le commentaire de `debugScreen`, remplacer la ligne `/// (domaine des arguments de UserDefaults) ouvre directement un écran,` par `/// (domaine des arguments de UserDefaults) ouvre directement un écran (stats : la page du tableau de bord),`.

5. Remplacer `debugInitialSheet` par :

```swift
    private static var debugInitialSheet: TodayView.InitialSheet {
        switch debugScreen {
        case "log": .log
        case "settings": .settings
        default: .none
        }
    }

    /// `-HBPage dashboard` (ou `-HBScreen stats`) ouvre la page 2, pour les
    /// captures. Toujours Aujourd'hui en Release.
    private static var initialPage: Page {
        #if DEBUG
        if DashboardDebug.opensDashboard(arguments: ProcessInfo.processInfo.arguments) { return .dashboard }
        #endif
        return .today
    }
```

- [ ] **Step 12: Supprimer la feuille Statistiques**

```bash
git rm src/HydroBar/HydroBariOS/StatisticsSheet.swift
grep -rn "StatisticsSheet\|showsStatistics\|\.statistics:" src/HydroBar/HydroBariOS
```

Expected : le `grep` n'affiche rien.

- [ ] **Step 13: Les chaînes**

`build/strings-t6.json` :

```json
[
  {"key": "Dashboard", "comment": "Title of the iPhone dashboard page",
   "de": "Übersicht", "es": "Panel", "fr": "Tableau de bord", "it": "Pannello", "ja": "ダッシュボード",
   "nl": "Dashboard", "pt": "Painel", "zh-Hans": "仪表板"},
  {"key": "Page %lld of %lld", "comment": "VoiceOver: page indicator of the iPhone pager",
   "de": "Seite %1$lld von %2$lld", "es": "Página %1$lld de %2$lld", "fr": "Page %1$lld sur %2$lld",
   "it": "Pagina %1$lld di %2$lld", "ja": "%2$lldページ中%1$lldページ目", "nl": "Pagina %1$lld van %2$lld",
   "pt": "Página %1$lld de %2$lld", "zh-Hans": "第 %1$lld 页，共 %2$lld 页"}
]
```

Clés existantes réutilisées : `Nothing logged on this day` (Task 5), `Remove entry`, `Undo`, `Drink deleted`, `Done`, `Earlier`, `Add an Earlier Drink…`, `%@ / %@`.

Run: ADD_STRINGS avec `build/strings-t6.json`, puis STRINGS.
Expected: `✓ 2 clé(s) dans …` ; STRINGS n'affiche rien.

- [ ] **Step 14: Compilations, tests, lint**

Run: BUILD_IOS, TEST, COUNT, BUILD_APPSTORE, GUARDS, LINT.
Expected: `BUILD SUCCEEDED` (iPhone et App Store) ; `TEST SUCCEEDED`, `"passedTests" : 503`, `"failedTests" : 0` ; aucune erreur.

- [ ] **Step 15: Captures du pager**

SIM, puis :

```bash
DEV=51015D1B-BDC8-4FD9-9B92-CD63B9A5E9E0
shot() { name=$1; shift
  xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
  xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks year "$@" >/dev/null && sleep 5
  xcrun simctl io $DEV screenshot "build/t6-$name.png"; }
shot today
shot dashboard -HBPage dashboard
shot day -HBPage dashboard -HBDayDetail -3
```

Lire les trois images avec Read. Attendu :
- `t6-today.png` : l'écran Aujourd'hui inchangé, deux points en bas (le premier plein), le fond d'écran derrière.
- `t6-dashboard.png` : titre « Dashboard », barre de période, chiffres clés, début de Volume ; deux points, le second plein ; même fond d'écran.
- `t6-day.png` : la feuille du jour d'il y a 3 jours, à mi-hauteur : date, anneau, « x L / 2 L », lignes de prises avec pastilles.

Si le fond d'écran n'apparaît pas derrière les pages (noir), vérifier qu'aucune page ne pose de fond opaque et que `.background { WallpaperView()… }` est bien sur le `TabView`.

- [ ] **Step 16: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-dashboard" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/DashboardDebug.swift src/HydroBar/HydroBarCore/DrinkBreakdown.swift \
  src/HydroBar/HydroBariOS/DashboardPage.swift src/HydroBar/HydroBariOS/DayDetailSheet.swift \
  src/HydroBar/HydroBariOS/HydroBariOSApp.swift src/HydroBar/HydroBariOS/TodayView.swift \
  src/HydroBar/HydroBariOS/TodayLogSheet.swift src/HydroBar/HydroBarUI/StatisticsView.swift \
  src/HydroBar/HydroBarShared/HydrationManager+Drinks.swift src/HydroBar/HydroBarShared/Localizable.xcstrings \
  src/HydroBar/HydroBarTests/DashboardDebugTests.swift
git status --short   # StatisticsSheet.swift apparaît en « D » (git rm du Step 12)
git commit -m "$(cat <<'MSG'
Tableau de bord : pager iPhone et détail d'un jour en feuille

RootView devient un pager Aujourd'hui / Tableau de bord, fond d'écran
derrière les pages, points de page en bas (VoiceOver réglable). Le bouton
Statistiques fait glisser vers la page 2 ; la feuille Statistiques
disparaît. Le détail d'un jour s'ouvre en feuille moyenne ou grande :
anneau de l'objectif de l'époque, balayage pour supprimer, plaque
Annuler, prise oubliée limitée au jour. Arguments de capture -HBPage,
-HBDashboard, -HBDayDetail, -HBStatsAnchor et -HBDrinks year.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
)"
```

---

### Task 7: Recette visuelle, vérifications finales et documentation

**Files:**
- Modify: `README.md`, `docs/README.md`, `docs/ROADMAP_FONCTIONNALITES.md`, `docs/BACKLOG.md`, `docs/TESTFLIGHT_IOS.md`
- Captures : `build/t7-*.png` (non versionnées)
- Code : seulement les corrections que les captures ou les vérifications imposent (chacune dans le même commit, décrite dans le message).

**Interfaces:**
- Consumes : tout le sous-projet ; lanceurs `-HBSync off`, `-HBDrinks year`, `-HBPage dashboard`, `-HBDashboard`, `-HBDayDetail`, `-HBStatsAnchor`.
- Produces : la liste de recette sur appareil (TESTFLIGHT § 7), la documentation à jour. Aucune nouvelle API.

- [ ] **Step 1: Vérifications complètes**

Run, dans l'ordre : STRINGS, GUARDS, LINT, BUILD_APPSTORE, BUILD_IOS, TEST, COUNT.
Expected :
- STRINGS : aucune sortie ;
- GUARDS : aucune erreur ;
- LINT : aucune ligne `: error:` ;
- `BUILD SUCCEEDED` deux fois, sans avertissement `deprecated` sur l'iPhone ;
- `TEST SUCCEEDED`, `"passedTests" : 503`, `"failedTests" : 0`.

Puis, relecture ciblée :

```bash
# Aucune vue retirée ne reste référencée, aucune feuille Statistiques.
grep -rn "StatsHeaderView\|WeeklyChartView\|MonthlyHeatmapView\|YearChartView\|StatisticsSheet\|showsStatistics" src/HydroBar
# Aucun usage de l'identité du site hors #if os(iOS) dans HydroBarUI (relire chaque résultat).
grep -n "Brand\.\|BrandFonts\|StatsFont\|statCardBackground\|DrinkBadge" src/HydroBar/HydroBarUI/Dashboard*.swift src/HydroBar/HydroBarUI/StatisticsView.swift src/HydroBar/HydroBarUI/DayDetailView.swift
# CloudKit nulle part hors HydroBarSync.
grep -rln "import CloudKit" src/HydroBar | grep -v HydroBarSync/
```

Expected : les premier et troisième `grep` n'affichent rien ; chaque ligne du deuxième est dans un bloc `#if os(iOS)` (`DayDetailView.swift` n'en a aucune).

- [ ] **Step 2: Captures iPhone (sombre)**

BUILD_IOS si nécessaire, SIM, puis :

```bash
DEV=51015D1B-BDC8-4FD9-9B92-CD63B9A5E9E0
shot() { name=$1; shift
  xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
  xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks year -HBPage dashboard "$@" >/dev/null && sleep 5
  xcrun simctl io $DEV screenshot "build/t7-$name.png"; }
shot week -HBDashboard "period=week"
shot month -HBDashboard "period=month"
shot quarter -HBDashboard "period=quarter"
shot year -HBDashboard "period=year"
shot year-calendar -HBDashboard "period=year" -HBStatsAnchor calendar
shot quarter-calendar -HBDashboard "period=quarter" -HBStatsAnchor calendar
shot filters -HBDashboard "period=month;drinks=coffee,tea;days=weekdays"
shot filters-calendar -HBDashboard "period=month;drinks=coffee,tea;days=weekdays" -HBStatsAnchor calendar
shot empty -HBDashboard "period=week;drinks=soup"
shot always -HBDashboard "period=month" -HBStatsAnchor always
shot day -HBDashboard "period=month" -HBDayDetail -3
xcrun simctl ui $DEV content_size accessibility-extra-large
shot dynamic-type -HBDashboard "period=month"
shot dynamic-type-day -HBDashboard "period=month" -HBDayDetail -1
xcrun simctl ui $DEV content_size large
```

Lire chaque image avec Read et vérifier :

| Capture | Attendu |
|---|---|
| `t7-week` | « 7 j » sélectionné ; Moyenne avec « ±N % vs période précédente » (vert seulement en hausse) ; Total ; Objectif atteint « n / 7 » ou « n / 6 » ; 7 barres, la dernière estompée ; ligne d'objectif pointillée. |
| `t7-month` | 30 barres fines ; axe des dates lisible, sans chevauchement. |
| `t7-quarter` | 13 ou 14 barres de semaines, la première et la dernière estompées ; axe en mois. |
| `t7-year` | 13 barres de mois, la première et la dernière estompées. |
| `t7-year-calendar`, `t7-quarter-calendar` | Colonnes de semaines, noms des mois au-dessus sans se chevaucher, jours sans prise visibles (un sur onze), case d'aujourd'hui cerclée ; rien ne déborde à droite. |
| `t7-filters` | Bouton Filtres plein ; pastilles « Café, Thé » et « Jours ouvrés », puis « Tout afficher » ; pas de carte Objectif atteint, pas de ligne d'objectif, pas de vert. |
| `t7-filters-calendar` | Samedis et dimanches estompés ; rampe bleue seulement. |
| `t7-empty` | « Rien de noté sur cette période » (dans la langue du simulateur) et « Tout afficher » ; puis « Toujours », le bilan du mois et la série. |
| `t7-always` | Intertitre « TOUJOURS », bilan du mois, carte de la série. |
| `t7-day` | Feuille à mi-hauteur sur le fond d'écran : date d'il y a 3 jours, anneau, « x L / 2 L », lignes avec pastilles et « +25 cl · compte 20 cl », bouton « Ajouter une boisson oubliée… ». |
| `t7-dynamic-type`, `t7-dynamic-type-day` | Texte agrandi sans troncature gênante ; chiffres clés réduits (`minimumScaleFactor`) plutôt que coupés ; segments de période lisibles. |

Toute anomalie se corrige dans le fichier de la carte concernée, puis on refait BUILD_IOS, la capture et TEST. Les captures restent dans `build/` (non versionné).

- [ ] **Step 3: README (anglais, à la racine)**

Dans `README.md`, section « See your progress », remplacer les six puces :

```markdown
- Daily average, weekly total and your **streak**.
- A **monthly recap card** to share or copy as an image.
- **Your year**: your daily average for each of the last 12 months.
- **When you drink** during the day, and your longest dry spell.
- A **30-day heatmap** and a weekly chart.
- A different **goal for each day of the week**.
```

par :

```markdown
- A **dashboard** on Mac and iPhone: 7 days, 30 days, 3 or 6 months or a year, compared with the period before.
- **Filters** by drink and by day of the week (weekdays, weekend, or the days you pick).
- A **volume chart** by day, week or month, and a **calendar** that shows your regular days.
- Open **any past day** to add a drink you forgot or remove one, with Undo.
- **When you drink** during the day, and your longest dry spell.
- A **monthly recap card** to share or copy as an image, and your **streak**.
- A different **goal for each day of the week**.
```

L'image `Resources/v2/stats.jpg` n'est pas refaite ici (capture Mac du popover, voir « Points non vérifiés »).

- [ ] **Step 4: `docs/README.md`**

Remplacer :

```markdown
   - **Finitions de ce lot faites** : jetons, plaque unique, fichiers allégés,
     finitions de l'anneau et du mouvement, de l'accueil, des réglages et des widgets,
     pluriels.
```

par :

```markdown
   - **Finitions de ce lot faites** : jetons, plaque unique, fichiers allégés,
     finitions de l'anneau et du mouvement, de l'accueil, des réglages et des widgets,
     pluriels.
   - **Sous-projet 3 (tableau de bord) livré en local** sur la branche
     `aedhx/ios-dashboard` : deuxième page de l'app iPhone et vue Statistiques du
     popover Mac. Périodes de 7 jours à 1 an avec comparaison, filtres par boisson et
     par jour de la semaine, calendrier, détail d'un jour où l'on ajoute ou supprime
     une prise. La fenêtre Mac dédiée (F16 / B-31) est abandonnée au profit du
     popover. Voir `superpowers/specs/2026-12-14-tableau-de-bord-design.md`.
```

et `     2. tableau de bord ;` par `     2. ~~tableau de bord~~ (livré en local, sous-projet 3) ;`.

- [ ] **Step 5: `docs/ROADMAP_FONCTIONNALITES.md`**

1. Ligne du tableau : remplacer `| **F16** | Fenêtre tableau de bord | ⭐⭐ | 2 j | — |` par `| **F16** | **Tableau de bord** ✅ livré en local, dans le popover (sans fenêtre) | ⭐⭐ | — | — |`.
2. Juste sous le titre `## F16 — Fenêtre tableau de bord ⭐⭐` (et sa ligne vide), avant le bloc « Avancement (v2.0) », ajouter :

```markdown
> **Livré en local (sous-projet 3, 14 décembre 2026), sans fenêtre.** Voir `docs/superpowers/specs/2026-12-14-tableau-de-bord-design.md`. La vue Statistiques du popover devient un tableau de bord : périodes de 7 jours à 1 an avec comparaison à la période précédente, filtres par boisson et par jour de la semaine, carte Volume, calendrier de régularité, détail d'un jour où l'on ajoute ou supprime une prise (avec Annuler). Antoine a écarté la fenêtre dédiée : elle dégraderait l'expérience. Le même tableau de bord est la deuxième page de l'app iPhone.

```

3. Remplacer `    2. *tableau de bord ;*` par `    2. *tableau de bord — livré en local le 14 décembre 2026 (sous-projet 3) : popover Mac et deuxième page iPhone, sans fenêtre Mac ;*`.

- [ ] **Step 6: `docs/BACKLOG.md`**

Remplacer la ligne B-31 :

```markdown
| **B-31** | **Fenêtre tableau de bord** (F16) : graphiques sur 3, 6 et 12 mois, filtres | Le popover fait 320 pt ; les statistiques y sont à l'étroit | L | ★★★ |
```

par :

```markdown
| **B-31** | **Fenêtre tableau de bord** (F16) : graphiques sur 3, 6 et 12 mois, filtres | ✅ livré en local sans fenêtre (sous-projet 3) : périodes, filtres et détail d'un jour vivent dans le popover, en cartes compactes ; la fenêtre est abandonnée | L | ★★★ |
```

- [ ] **Step 7: `docs/TESTFLIGHT_IOS.md`**

1. Dans la puce **Boissons** du § 7, remplacer `la carte « Boissons (30 jours) » apparaît dans les statistiques.` par `la carte « Boissons » apparaît dans le tableau de bord.`

2. Juste avant la puce `- **Synchro iCloud, avec deux appareils réels sur le même compte**`, ajouter :

```markdown
- **Tableau de bord (page 2)** : glisser d'Aujourd'hui vers le tableau de bord et
  revenir ; le fond d'écran ne bouge pas pendant le geste ; le bouton Statistiques
  fait glisser vers la page 2 ; toucher le contrôle de période ne change pas de page ;
  l'app relancée s'ouvre sur Aujourd'hui ; VoiceOver lit « Page 2 sur 2 » sur les
  points et chaque segment en entier (« 30 derniers jours »).
- **Période et filtres** : la période et les filtres choisis sont retrouvés après
  relance, mais pas sur l'autre appareil ; un filtre « Café » retire l'objectif
  (carte, ligne, vert) ; un filtre qui ne retient rien affiche « Tout afficher » ;
  avec Réduire les animations, changer de période ne s'anime pas ; un an de vraies
  données change de période sans saccade.
- **Détail d'un jour** : toucher une barre (7 j, 30 j) ou une case du calendrier
  ouvre le jour ; une barre de semaine ou de mois affiche sa bulle sans ouvrir de
  feuille ; ajouter une prise oubliée (heure seulement, jamais après maintenant), la
  supprimer au balayage puis « Annuler » ; l'anneau garde l'objectif de ce jour-là ;
  la prise ajoutée ou supprimée apparaît sur le Mac. Un journal d'une version plus
  récente : ajout et suppression absents, message de lecture seule.
- **Mac, vue Statistiques du popover** (pas de capture au simulateur : l'app Debug
  partage les données de la HydroBar installée) :
  - période (contrôle segmenté petit) et menu Filtres tiennent dans les 320 pt, le
    menu reste ouvert entre deux coches ;
  - cartes Volume et Calendrier lisibles sur 7 j, 30 j, 3 m, 6 m et 1 an ; noms des
    mois sans chevauchement ; survol d'une barre : bulle ;
  - clic sur une barre de jour ou une case : le détail du jour remplace les
    statistiques, « Statistiques » ramène en haut des statistiques ;
  - dans le détail : bouton de suppression au survol, menu contextuel « Supprimer
    l'entrée », ⌘Z rétablit ; prise oubliée limitée au jour ;
  - la hauteur du popover suit le contenu (statistiques, détail court, détail
    long) ; avec une barre de défilement toujours visible, les marges restent égales ;
  - apparence claire et sombre.
```

3. Dans « Arguments de lancement de débogage », remplacer :

```markdown
- `-HBScreen today|log|stats|settings|onboarding` : ouvre directement un écran ;
```

par :

```markdown
- `-HBScreen today|log|stats|settings|onboarding` : ouvre directement un écran
  (`stats` : la page du tableau de bord) ;
- `-HBPage dashboard` : ouvre l'app sur la page du tableau de bord ;
- `-HBDashboard "period=quarter;drinks=coffee,tea;days=weekdays"` : impose la
  requête du tableau de bord (`period` : `week|month|quarter|half|year` ; `days` :
  `all|weekdays|weekend` ou des numéros, 1 = dimanche) ;
- `-HBDayDetail -N` : ouvre le détail du jour d'il y a N jours ;
```

remplacer `- \`-HBStatsAnchor recap|heatmap\` : fait défiler les statistiques jusqu'à cette section ;` par `- \`-HBStatsAnchor calendar|always\` : fait défiler le tableau de bord jusqu'au calendrier ou à « Toujours » ;`, et la puce `-HBDrinks demo` par :

```markdown
- `-HBDrinks demo|year` : remplit le journal de deux semaines (ou d'un an) de
  boissons variées (non enregistré tant qu'aucune prise n'est ajoutée : simulateur
  seulement) ;
```

- [ ] **Step 8: Contrôle final et commit**

```bash
git status --short
```

Expected : seulement les cinq documents (et les fichiers de code corrigés au Step 2, s'il y en a). Ni `.superpowers/`, ni `build/`.

```bash
test "$(git branch --show-current)" = "aedhx/ios-dashboard" || { echo "✗ Mauvaise branche"; exit 1; }
git add README.md docs/README.md docs/ROADMAP_FONCTIONNALITES.md docs/BACKLOG.md docs/TESTFLIGHT_IOS.md
git commit -m "$(cat <<'MSG'
Tableau de bord : recette visuelle et documentation

Captures iPhone sur 7 j, 30 j, 3 m et 1 an, filtres, état vide, détail
d'un jour et Dynamic Type agrandi. README, roadmap (F16), backlog (B-31) :
le sous-projet 3 est livré en local et la fenêtre Mac est abandonnée au
profit du popover. TESTFLIGHT_IOS : liste de recette sur appareil (dont
le popover Mac) et nouveaux arguments de lancement.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
)"
```

Si le Step 2 a imposé des corrections de code, les ajouter au `git add` et les décrire dans le message (une ligne par correction).

---

## Décisions prises pendant la rédaction du plan

Là où la spec laissait une marge, ou ne collait pas au code :

1. **Le journal est suivi par `manager.$log`, pas par `journal.changes`** (spec § 3.3). `HydrationStore.applyRemote` (réception de la synchro) n'émet aucun `Change` : le tableau de bord ne verrait pas les prises de l'autre appareil. `$log` publie avant l'affectation : la vue calcule avec la valeur reçue.
2. **Heures sur les jours complets.** « Quand je bois » prend les jours retenus de la période **avant aujourd'hui**, comme l'ancienne carte (un aujourd'hui entamé fausserait la moyenne des heures du soir).
3. **`days` et `allDays`.** `days` ne contient que les jours retenus (spec § 3.2) ; `allDays` garde aussi les jours exclus, pour que le calendrier les estompe au lieu de les retirer (spec § 4.4).
4. **Comparaison** : moyenne quotidienne de la période courante (sans un aujourd'hui vide) contre celle des jours retenus de la période précédente, tous écoulés. `nil` si la période précédente n'a aucune prise retenue (ou une moyenne nulle).
5. **Groupes partiels** : un groupe est partiel s'il commence avant la période ou s'il contient aujourd'hui (groupe en cours). En série par jour, seul aujourd'hui l'est.
6. **Objectif atteint « n / m »** : `m` compte les jours qui entrent dans la moyenne (écoulés, plus aujourd'hui s'il a une prise).
7. **Largeur du calendrier mesurée** (`onGeometryChange`), 280 pt de contenu dans le popover Mac, et non les 288 pt de la spec § 6 : le popover fait 320 pt avec 20 pt de marge de chaque côté.
8. **Rampe du calendrier sur Mac** : eau jusqu'à l'objectif, vert à l'objectif, comme sur iPhone. L'ancienne heatmap Mac était toute verte ; avec un filtre de boisson (pas d'objectif), du vert aurait dit « objectif atteint » à tort.
9. **Menu Filtres** : `DrinkBadge` ne se dessine pas dans un menu système ; chaque boisson y montre son symbole SF. Le menu reste ouvert entre deux coches (`menuActionDismissBehavior(.disabled)`).
10. **Touchers du graphique** par `chartOverlay` (`ChartProxy.value(atX:)`), et non `chartXSelection` : même comportement au doigt et au clic, et le survol Mac affiche la bulle.
11. **Boisson inconnue** : un second résolveur, `DrinkCatalog.resolveShowingUnknown`, pour l'historique (détail d'un jour, carte Boissons, menu Filtres). `DrinkCatalog.resolve` reste inchangé (l'eau en repli pour le formulaire, les presets et le widget).
12. **Pas de lien profond sur iPhone** : l'app iPhone ne gère aucune URL (ni `onOpenURL`, ni schéma dans son `Info.plist`). La spec ne le demandait que « s'il est déjà géré ». `-HBPage dashboard` sert aux captures.
13. **Annulation sur Mac** : le popover n'a pas de plaque « Annuler » ; l'annulation passe par ⌘Z (menu Édition, `HydroBarApp.performUndo`) et l'infobulle « Supprimer cette entrée (⌘Z pour annuler) », comme le journal du jour.
14. **Bouton de suppression Mac** visible au survol seulement ; VoiceOver passe par une action nommée sur la ligne.
15. **Points de page** dans un `safeAreaInset` en bas du pager : la vitre d'Aujourd'hui perd environ 19 pt de hauteur.
16. **Arguments de debug lus dans `ProcessInfo.arguments`** : UserDefaults prendrait le « -3 » de `-HBDayDetail -3` pour un drapeau. `-HBScreen stats` ouvre désormais la page 2 ; `-HBStatsAnchor` passe de `recap|heatmap` à `calendar|always`.
17. **`-HBDrinks year`** ajouté (un an de prises variées) : `-HBDrinks demo` ne couvre que 14 jours, trop peu pour les captures 3 m et 1 an.
18. **Détail d'un jour en ordre chronologique** (spec § 3.4 « triées par heure ») ; le journal du jour, lui, garde son ordre.
19. **Nouvelle clé « Days of the Week »** pour la section du menu : la clé existante « Days » est traduite « 日期 » (dates) en chinois.
20. **Défilement Mac** : passer des statistiques à un jour, et retour, repart du haut (`.id(openedDay)`) ; la requête, elle, est retrouvée (sauvegardée).
21. **Pas de capture Mac** : lancer l'app Mac Debug toucherait les données de la HydroBar installée. La recette du popover est dans TESTFLIGHT_IOS § 7.
22. **Fonctions du manager devenues inutiles** (`getLast30DaysData`, `dailyAverage`, `weeklyTotal`…) laissées en place : des tests les couvrent et `HydrationManager.swift` est au bord de sa limite de lignes. Les anciennes clés de chaîne deviennent `stale` d'elles-mêmes.
23. **Chaînes ajoutées par la tâche qui les crée**, pas en fin de projet : chaque commit compile avec ses traductions.
24. **Objectif d'un jour passé sans objectif noté** : `addPastDrink` passe `targetMl`, comme le journal du jour aujourd'hui ; inchangé (spec § 3.4 « comme aujourd'hui »).
25. **`HydrationStats.hourlyAverages` renvoie une structure** (`HourlyPattern`, mêmes membres `averages` et `dayCount`) au lieu d'un tuple : la logique est partagée avec le tableau de bord par `HourlyAccumulator`.

## Points non vérifiés à l'écriture

À confirmer pendant l'exécution ; chaque tâche dit quoi faire si ça ne tient pas :

- `menuActionDismissBehavior(.disabled)` sur le `Menu` Mac (menu AppKit) : s'il se referme quand même à chaque coche, c'est acceptable.
- `.help(Text + Text)` sur iOS 18 (Task 4 donne le repli en `String`).
- Les segments d'un `Picker` segmenté lisent-ils l'`accessibilityLabel` posé sur leur `Text` (iOS et Mac) ? Sinon, VoiceOver lit « 7 j » : acceptable, à noter dans la recette.
- `TabView` en `.page` : fond transparent (le fond d'écran doit se voir derrière les deux pages) et `safeAreaInset` respecté par les pages (Task 6, Step 15).
- Le glissement horizontal amorcé sur le contrôle segmenté change-t-il de page ? La spec veut un contrôle, pas un geste : vérifier au simulateur et le signaler s'il y a conflit.
- Hauteur du popover Mac avec le détail d'un jour (`fixedSize` + `frame(maxHeight: 620)`) : recette sur Mac.
- Les 50 ms sur simulateur (spec § 3.3) ne sont pas mesurés par le test, qui borne à 500 ms en Debug sur Mac ; ordre de grandeur attendu : quelques millisecondes.
- `xcodebuild` marque-t-il les anciennes clés `stale` comme le fait Xcode ? Sinon elles restent, traduites, sans effet.

## Auto-revue

**Couverture de la spec :**

| Spec | Où |
|---|---|
| § 2 Décisions (deux pages, pas de fenêtre, période, filtres, détail, correction, construction autonome) | Tasks 1 à 7 |
| § 3.1 Requête (périodes, filtres, Codable, UserDefaults `dashboardQuery`, non synchronisée, archivées filtrables) | Task 1 (`DashboardQuery`, tests de codage, de repli, de mémoire, de `SyncedSettings.keys`, `filterableDrinkIDs`) |
| § 3.2 Instantané (jours, groupes, totaux, comparaison, heures, boissons, `goalMetricsAvailable`) | Task 1 (`Dashboard.snapshot`, 19 tests) |
| § 3.3 Performance, calcul hors du `body` | Task 1 (un passage, recherche dichotomique, test d'un an) ; Task 5 (`@State`, recalcul) |
| § 3.4 Détail d'un jour, correction, lecture seule | Task 2 (Core, 7 tests) ; Task 5 (Mac) ; Task 6 (iPhone) |
| § 4.1 Barre de requête, pastilles, « Tout afficher » | Task 3 |
| § 4.2 Chiffres clés, comparaison verte ou neutre | Task 3 |
| § 4.3 Volume (pointillés, partiels, navigation par jour, valeur sinon) | Task 4 |
| § 4.4 Calendrier (rangée, grille, colonnes de semaines, mois, couleur, exclus estompés, toucher) | Task 4 |
| § 4.5-4.6 Quand je bois, Boissons sur la période | Task 1 (calcul) ; Task 5 (cartes) |
| § 4.7 « Toujours », bilan du mois, série ; cartes retirées | Task 5 |
| § 4 États vides, accessibilité, langues | Task 5 (vide) ; Tasks 3, 4, 6 (VoiceOver) ; Task 7 (Dynamic Type) ; chaque tâche (chaînes) |
| § 5 Pager, bouton Statistiques, page, feuille du jour, arguments de debug | Task 6 ; lien profond : Décision 12 |
| § 6 Mac (popover, segmenté petit, menu natif, détail dans le popover, survol, menu contextuel, ⌘Z) | Tasks 3, 4, 5 ; recette Task 7 |
| § 7 Conflits de fusion (carte Série déplacée sous « Toujours ») | Task 5 (`StreakCard`, commentaire) |
| § 8 Tests Core, détail, interface, captures, non-régression | Tasks 1, 2, 3, 4, 6 (tests) ; Tasks 5, 6, 7 (captures, compilations, lint, gardes) |
| § 9 Hors périmètre | Rien n'est construit |

**Comptes de tests** : 460 → 484 (T1 : 5 + 19) → 491 (T2 : 7) → 496 (T3 : 5) → 500 (T4 : 4) → 500 (T5) → 503 (T6 : 3) → 503 (T7).

**Noms croisés vérifiés** : `DashboardQuery` / `DashboardPeriod` / `Dashboard.snapshot` / `Dashboard.firstIndex(in:notBefore:)` (T1, utilisés en T2 à T6) ; `DashboardSnapshot.bucket(at:calendar:)` (T1 → T4) ; `HydrationStats.HourlyPattern` (T1 → T5) ; `DrinkBreakdown.slices(of:)` (T1) ; `DayDetail.make`, `allowedDates(for:now:calendar:)`, `defaultEntryDate(for:now:calendar:)`, `DrinkCatalog.resolveShowingUnknown(_:custom:)` (T2 → T5, T6) ; `DashboardText.dayValue(hydrated:goal:)`, `orderedWeekdays(_:)` (T3 → T4, T5, T6) ; `StatisticsView(manager:onOpenDay:)`, `calendarAnchor`, `alwaysAnchor` (T5 → T6) ; `PastDrinkForm(manager:day:onDone:)` (T5 → T6) ; `DashboardDebug` (T6 → T5 modifié en T6).
