# HydroBar : Santé, objectif adaptatif, programmes et défis calmes — plan d'implémentation (sous-projet 4)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Relier l'iPhone à Apple Santé (écriture de l'eau, lecture des entraînements), proposer d'un geste un objectif du jour plus haut après le sport ou par forte chaleur, ajouter trois programmes de rappels (« Au réveil », « Avant de dormir », « Après le sport ») et des défis calmes d'une semaine, sur iPhone et Mac.

**Architecture:**
- **`HydroBarCore/` (pur, testé).** `ActiveWindow` (plage active en dates, heure murale), `GoalBonus` (calcul, plafond, garde de fin de journée, textes), `GoalBonusState` et `GoalBonusDecisions` (codage du réglage `goalBonus` et des choix locaux du jour), `UsageReasonGate`, `HeatCache`, `ServiceGate`, `DeviceOnlyKeys`, `Challenge` et `ChallengeState` (catalogue, évaluation, codage, historique), `HealthReconciler` (voulu contre écrit), `ReminderPrograms` et `ReminderPlanner+Programs` (dates des programmes, intégrées à `ReminderSchedule.plan`), `WorkoutReminder` (texte et bonus de la notification après le sport), `SanteDebug` (arguments de lancement).
- **`HydroBarShared/`.** Six réglages synchronisés de plus (`goalBonus`, `programWake`, `programBedtime`, `programBedtimeLeadMinutes`, `challengeActive`, `challengeHistory`), lus et écrits directement dans `UserDefaults.standard` par des extensions du manager (`HydrationManager+GoalBonus`, `+Programs`, `+Challenges`). `plannedGoal(on:)` ajoute le bonus accepté du jour. `HydrationManager.swift` n'est pas modifié.
- **`HydroBariOS/` (seul endroit qui importe HealthKit, WeatherKit et CoreLocation).** `HealthAccess`, `HealthWriter` (réconciliation par lots), `WorkoutObserver` (séances du jour, observateur et livraison en arrière-plan), `HeatService` (WeatherKit, position approximative jamais stockée), `GoalBonusCenter` (proposition du moment), `SanteRefresh` (point d'entrée unique), la plaque de bonus, les réglages Santé, Objectif adaptatif, Programmes et Défis, la carte Défi et son détail.
- **`HydroBarUI/` et `HydroBar/` (Mac).** `GoalBonusMention`, `ChallengeText`, `ChallengeDots` (partagés) ; carte Programmes dans la page Rappels, carte Défis dans la page Hydratation, carte Défi compacte sous l'anneau du popover.

**Tech Stack:** Swift 5 (`SWIFT_VERSION = 5.0`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`), SwiftUI, HealthKit, WeatherKit, CoreLocation (iPhone seulement), Swift Testing, SwiftLint.

**Spec:** `docs/superpowers/specs/2026-12-14-sante-programmes-defis-design.md`. La lire en entier avant la Task 1. Ce plan la suit ; les choix faits là où elle laissait une marge sont listés en fin de document (« Décisions prises pendant la rédaction du plan »), avec les points d'API qui n'ont pas pu être vérifiés sans appareil (« Points non vérifiés »).

## Global Constraints

- **Branche.** Tout se fait sur `aedhx/ios-sante` (partie de `aedhx/ios-dashboard` à `2912b86`, spec committée en `1e082d6`). Avant **chaque** commit, `git branch --show-current` doit afficher `aedhx/ios-sante`. Sinon, s'arrêter et le signaler.
- **Git.**
  - Ne jamais committer `.superpowers/`.
  - Ne jamais utiliser `git stash` nu. Pour mettre du travail de côté : un commit WIP temporaire.
- **Cibles de déploiement.** iOS 18.0 et macOS 15.1, inchangées. Toute API, tout symbole SF doit exister sur ces versions.
- **Core pur.** `HydroBarCore/*.swift` n'importe que `Foundation`, `Combine`, `UserNotifications` et `os`. HealthKit, WeatherKit et CoreLocation ne sont importés que dans `HydroBariOS/` ; `check-core-imports.sh` le vérifie (Task 1). Les scripts `check-core-imports.sh` et `check-core-standalone.sh` doivent passer. CloudKit n'apparaît que dans `HydroBarSync/` (ce plan n'y touche pas).
- **Projet Xcode.** Le pbxproj utilise des dossiers synchronisés (objectVersion 77) : un fichier créé dans un dossier existant entre dans ses cibles sans modifier le projet. Ne pas éditer `project.pbxproj`. Les entitlements (`HydroBariOS/HydroBariOS.entitlements`) et l'Info.plist (`HydroBariOS/Info.plist`) s'éditent directement. Membres : `HydroBarCore`, `HydroBarUI`, `HydroBarShared` → app Mac et app iPhone ; `HydroBariOS` → app iPhone seulement ; `HydroBar` → app Mac seulement ; `HydroBarBrand` (`Brand`, `BrandFonts`, `glassPane`, `WallpaperView`) → iPhone et widgets, **jamais le Mac** : dans `HydroBarUI`, tout usage de `Brand`, `BrandFonts`, `StatsFont`, `DrinkBadge` ou `statCardBackground` est sous `#if os(iOS)`.
- **Tests.** Swift Testing (`import Testing`, `@Test func …` libres, sans suite). Les tests tournent dans l'app Mac hôte (`@testable import HydroBar`) : seul le code compilé pour le Mac est testable (`HydroBarCore`, `HydroBarUI`, `HydroBarShared`). Les noms de fonctions de test sont globaux au module : préfixes uniques par fichier (`goalBonus…`, `activeWindow…`, `usageReason…`, `heatCache…`, `serviceGate…`, `deviceOnly…`, `challenge…`, `healthReconciler…`, `program…`, `santeSync…`, `workoutReminder…`, `santeDebug…`, `challengeText…`). Lancer un seul fichier de tests exécute 0 test dans cet Xcode : utiliser TEST, ou `-only-testing:'HydroBarTests/<fonction>()'` sans nom de suite (TEST_ONE). Aucun test ne lit ni n'écrit `UserDefaults.standard` : chaque test qui en a besoin prend sa propre suite (`UserDefaults(suiteName:)`).
- **Compte de tests.** Départ : **510** tests verts. Chaque tâche indique le compte attendu. Un test existant ne change pas, sauf les deux qui comptent le registre synchronisé (Task 4, dit explicitement).
- **Garde des sommes.** `HydratedSumsTests.noCodeSumsTheVolumeOutsideIntakeLog` interdit `+= … amountMl` et les `reduce` sur `amountMl` hors d'`IntakeLog.swift` : additionner les prises par `totalHydratedMl` / `totalVolumeMl`.
- **Lint.** Aucune erreur SwiftLint, aucun nouvel avertissement. `file_length` avertit à 600 et bloque à 1400 ; `large_tuple` avertit à 3 éléments ; `nesting` : 2 niveaux de types au plus ; `identifier_name` : 3 caractères au moins ; `line_length` avertit à 160. `HydrationManager.swift` (1341 lignes) n'est pas modifié : le code du manager va dans ses extensions.
- **Chaînes.** Toute chaîne visible ou lue par VoiceOver entre dans `src/HydroBar/HydroBarShared/Localizable.xcstrings` avec ses 8 traductions (de, es, fr, it, ja, nl, pt, zh-Hans), **dans la tâche qui la crée**, par `src/scripts/add-strings.py`. Les textes de l'Info.plist iPhone vont dans `src/HydroBar/HydroBariOS/InfoPlist.xcstrings` (créé en Task 5), par le même script. Le français vouvoie ; l'allemand, l'espagnol, l'italien, le néerlandais et le portugais (du Brésil) tutoient, comme le reste du catalogue. Réutiliser une clé existante quand le sens est le même (listées dans chaque tâche). Pas de variations de pluriel (le script ne sait pas les écrire) : les phrases sont tournées pour s'en passer.
- **Apparence.** Le Mac reste natif (polices `Theme.Font`, couleurs `Theme`, contrôles AppKit, `SettingsCard`). L'iPhone suit l'identité du site : vitres `glassPane`, `BrandFonts` avec `relativeTo:` (Dynamic Type), réglages en `Form` iOS. Aucun rouge pour un défi : les jours non validés sont neutres.
- **Santé et synchro.** Aucune donnée venue de Santé ou de la météo dans les réglages synchronisés ni dans CloudKit. Seuls `goalBonus`, `programWake`, `programBedtime`, `programBedtimeLeadMinutes`, `challengeActive` et `challengeHistory` entrent dans `SyncedSettings`. Un test vérifie qu'aucune clé de Santé ou de météo n'est dans `SyncedSettings.keys` (Task 4). L'état Santé, la date d'activation, le registre `healthWritten`, l'ancre des entraînements, les séances vues, les interrupteurs Sport et Chaleur, le cache de température, les choix du jour sur les bonus, `programWorkout` et la suggestion de défi restent sur l'appareil (`DeviceOnlyKeys`).
- **Langue.** Commentaires, documentation et messages de commit en français.
- **Commits.** Un commit par tâche, message en français qui se termine par une ligne vide puis `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- **Confidentialité.** Ne jamais afficher la valeur de `DEVELOPMENT_TEAM` (ni dans une commande, ni dans un rapport, ni dans un document).
- **Simulateur.** iPhone 18 Pro, UDID `51015D1B-BDC8-4FD9-9B92-CD63B9A5E9E0`. Les captures vont dans `build/t<N>-*.png` (dossier non versionné) et se lisent avec l'outil Read. Le simulateur n'a ni HealthKit signé ni WeatherKit : les captures passent par les arguments de debug (`-HBBonus`, `-HBChallenge`, `-HBSettings`).
- **App Mac réelle.** Ne **pas** lancer l'app Mac Debug : elle partage les données réelles d'Antoine (conteneur et App Group de la HydroBar installée). Aucune capture Mac ; les écrans Mac vont dans la liste de recette (Task 9).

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
  -only-testing:'HydroBarTests/goalBonusSportNeedsTwentyMinutesAndRoundsToFiftyMl()' \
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

# LINT_NEW — avertissements sur les fichiers touchés par la tâche (aucune sortie attendue)
git diff --name-only HEAD -- '*.swift' | xargs -I{} swiftlint lint --config src/HydroBar/.swiftlint.yml --quiet {} | grep ": warning:"

# SIM — simulateur iPhone 18 Pro, app installée
DEV=51015D1B-BDC8-4FD9-9B92-CD63B9A5E9E0
xcrun simctl boot $DEV 2>/dev/null; xcrun simctl bootstatus $DEV -b >/dev/null
xcrun simctl ui $DEV appearance dark
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl install $DEV build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app

# SHOT — lance l'app avec des arguments (build Debug) et capture l'écran
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo -HBBonus workout && sleep 5
xcrun simctl io $DEV screenshot build/t6-exemple.png

# STRINGS — clés sans leurs 8 traductions (aucune sortie attendue)
for f in src/HydroBar/HydroBarShared/Localizable.xcstrings src/HydroBar/HydroBarWidget/Localizable.xcstrings src/HydroBar/HydroBariOS/InfoPlist.xcstrings; do
[ -f "$f" ] || continue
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

- **ADD_STRINGS.** Chaque tâche qui crée des chaînes donne un tableau JSON à écrire dans `build/strings-tN.json`, puis à passer ainsi (le script garde ce qui existe et refuse une entrée incomplète) :

```bash
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBarShared/Localizable.xcstrings < build/strings-tN.json
```

- **Commit.** Chaque bloc « Commit » d'une tâche commence par la vérification de branche :

```bash
test "$(git branch --show-current)" = "aedhx/ios-sante" || { echo "✗ Mauvaise branche"; exit 1; }
```

- **Lanceurs Debug existants :** `-HBScreen today|log|stats|settings|onboarding`, `-HBLog form|undo`, `-HBDrinks demo|year`, `-HBSync off`, `-HBSyncState <état>`, `-HBTodayAnchor log`, `-HBPage dashboard`, `-HBDashboard "<requête>"`, `-HBDayDetail -N`, `-HBStatsAnchor calendar|always`, `-HBSettings drinks|newDrink|data`. Ce plan ajoute `-HBBonus workout|heat` (Task 6), `-HBSettings health` (Task 5), `-HBSettings adaptive` (Task 6), `-HBSettings programs` (Task 7), `-HBSettings challenges`, `-HBChallenge <id>:<jour>` ou `-HBChallenge end:<jours validés>` et `-HBTodayAnchor challenge` (Task 8).

## File Structure

| Fichier | Rôle | Tâche |
|---|---|---|
| `HydroBarCore/ActiveWindow.swift` | Plage active d'un jour en dates, heure murale, repli 8 h – 22 h | 1 |
| `HydroBarCore/GoalBonus.swift` | Séances, réglages, items, calcul, plafond, garde de fin de journée, textes de proposition | 1 |
| `HydroBarCore/GoalBonusState.swift` | `GoalBonusState` (réglage synchronisé `goalBonus`), `GoalBonusDecisions` (choix locaux du jour) | 1 |
| `HydroBarCore/UsageReasonGate.swift` | Lecture défensive de `usageReason == "medical"` | 1 |
| `HydroBarCore/HeatCache.swift` | Température maximale du jour en cache local, une requête par jour | 1 |
| `HydroBarCore/ServiceGate.swift` | Drapeau Info.plist `YES` et hors tests → service autorisé | 1 |
| `HydroBarCore/DeviceOnlyKeys.swift` | Clés locales du sous-projet, jamais synchronisées | 1 |
| `src/scripts/check-core-imports.sh` | Refus explicite de HealthKit, WeatherKit, CoreLocation hors `HydroBariOS/` | 1 |
| `HydroBarCore/Challenge.swift` | `ChallengeID`, `ChallengeDayState`, `ChallengePhase`, `ChallengeProgress`, `Challenge` (règles, évaluation, phase, bilan) | 2 |
| `HydroBarCore/ChallengeState.swift` | `ActiveChallenge` (`challengeActive`), `ChallengeRecord`, `ChallengeHistory` (`challengeHistory`) | 2 |
| `HydroBarCore/HealthReconciler.swift` | Échantillons voulus, version, différence avec le registre, lots de 100 | 3 |
| `HydroBarCore/ReminderPlanner+Programs.swift` | `ReminderPrograms` (réglages), `wakeDate`, `bedtimeDate` | 3 |
| `HydroBarCore/ReminderSchedule.swift` | Genres `.wake` et `.bedtime`, entrée `programs`, intégration au plan | 3 |
| `HydroBarCore/ReminderContent.swift` | Textes « Au réveil » et « Avant de dormir » | 3 |
| `HydroBarCore/SyncedSettings.swift` | Registre à 24 clés, `directKeys` | 4 |
| `HydroBarShared/SyncedSettingsStorage.swift` | Entrées « directes » des six nouvelles clés | 4 |
| `HydroBarShared/HydrationManager+GoalBonus.swift` | Bonus du jour, choix, profil médical, plage active du jour | 4 |
| `HydroBarShared/HydrationManager+Programs.swift` | Programmes (réglages, première prise du jour), `programWorkout` local | 4 |
| `HydroBarShared/HydrationManager+Challenges.swift` | Défi actif, progression, démarrer, abandonner, fermer, historique, suggestion | 4 |
| `HydroBarShared/HydrationManager+Days.swift` | `scheduledGoal(on:)` (ancien corps), `plannedGoal(on:)` avec bonus | 4 |
| `HydroBarShared/HydrationManager+Notifications.swift` | Programmes dans `scheduleNotifications`, identifiants retirés ; catégories et catégorie partagée (Task 7) | 4, 7 |
| `HydroBariOS/HealthAccess.swift` | Magasin HealthKit, disponibilité, autorisations | 5 |
| `HydroBariOS/HealthWriter.swift` | Réconciliation (lots, registre, retrait de tout) | 5 |
| `HydroBariOS/SanteRefresh.swift` | Point d'entrée unique (lancement, premier plan, arrière-plan) | 5, 6, 7 |
| `HydroBariOS/SantePage.swift` | Pages de réglages Santé et leur ouverture par `-HBSettings` | 5, 6, 7, 8 |
| `HydroBariOS/HealthSettingsForm.swift` | Réglages › Santé | 5 |
| `HydroBariOS/InfoPlist.xcstrings` | Textes d'autorisation en 8 langues (nouveau) | 5, 6 |
| `HydroBariOS/WorkoutObserver.swift` | Séances du jour (Task 6) ; observateur, livraison en arrière-plan, ancre, notification (Task 7) | 6, 7 |
| `HydroBariOS/HeatService.swift` | Position approximative, WeatherKit, cache | 6 |
| `HydroBariOS/GoalBonusCenter.swift` | Proposition du moment, accepter, écarter | 6 |
| `HydroBariOS/GoalBonusPlate.swift` | Plaque de proposition et marque Météo (`WeatherAttributionView`) | 6 |
| `HydroBariOS/AdaptiveGoalSettingsForm.swift` | Réglages › Objectif adaptatif | 6 |
| `HydroBarUI/GoalBonusMention.swift` | « dont +40 cl aujourd'hui » et « Retirer » (iPhone et Mac) | 6 |
| `HydroBarCore/SanteDebug.swift` | `-HBBonus` (Task 6), `-HBChallenge` (Task 8) | 6, 8 |
| `HydroBarCore/WorkoutReminder.swift` | Texte, bonus, catégories et registre de la notification après le sport | 7 |
| `HydroBariOS/ProgramsSettingsForm.swift` | Réglages › Programmes (iPhone) | 7 |
| `HydroBar/ProgramsSettingsCard.swift` | Carte Programmes de la page Rappels (Mac) | 7 |
| `HydroBarUI/ChallengeText.swift` | Noms, règles, bilans, VoiceOver, réussites | 8 |
| `HydroBarUI/ChallengeDots.swift` | Les 7 pastilles (iPhone et Mac) | 8 |
| `HydroBariOS/ChallengeCard.swift` | Carte Défi d'Aujourd'hui, carte suggestion | 8 |
| `HydroBariOS/ChallengeDetailSheet.swift` | Détail, abandon, bilan | 8 |
| `HydroBariOS/ChallengesSettingsForm.swift` | Réglages › Défis (iPhone) | 8 |
| `HydroBar/ChallengeCardMac.swift` | Carte compacte du popover et son détail dépliable | 8 |
| `HydroBar/ChallengesSettingsCard.swift` | Carte Défis de la page Hydratation (Mac) | 8 |
| `PRIVACY.md`, `docs/PRIVACY.fr.md`, `HydroBariOS/PrivacyInfo.xcprivacy`, `README.md`, `docs/*.md` | Confidentialité, documentation, recette | 9 |

Tests (tous dans `src/HydroBar/HydroBarTests/`) : `GoalBonusTests.swift`, `GoalBonusStateTests.swift`, `SanteGatesTests.swift` (Task 1) ; `ChallengeTests.swift`, `ChallengeStateTests.swift` (Task 2) ; `HealthReconcilerTests.swift`, `ReminderProgramsTests.swift` (Task 3) ; `SanteSyncTests.swift` + `SyncedSettingsTests.swift` et `SyncReceptionTests.swift` modifiés (Task 4) ; `SanteDebugTests.swift` (Tasks 6 et 8) ; `WorkoutReminderTests.swift` (Task 7) ; `ChallengeTextTests.swift` (Task 8).

Compte attendu : 510 → 531 (T1) → 545 (T2) → 559 (T3) → 563 (T4) → 563 (T5) → 565 (T6) → 569 (T7) → 573 (T8) → 573 (T9).

---

## Task 1 : Core — bonus d'objectif, garde médicale, cache météo, plage active, garde des imports

**Files:**
- Create: `src/HydroBar/HydroBarCore/ActiveWindow.swift`
- Create: `src/HydroBar/HydroBarCore/GoalBonus.swift`
- Create: `src/HydroBar/HydroBarCore/GoalBonusState.swift`
- Create: `src/HydroBar/HydroBarCore/UsageReasonGate.swift`
- Create: `src/HydroBar/HydroBarCore/HeatCache.swift`
- Create: `src/HydroBar/HydroBarCore/ServiceGate.swift`
- Create: `src/HydroBar/HydroBarCore/DeviceOnlyKeys.swift`
- Modify: `src/scripts/check-core-imports.sh`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (2 clés)
- Test: `src/HydroBar/HydroBarTests/GoalBonusTests.swift`, `GoalBonusStateTests.swift`, `SanteGatesTests.swift`

**Interfaces:**
- Consumes: `IntakeLog.dayKey(for:calendar:) -> String`, `HydrationPace.defaultStartHour/defaultEndHour` (8, 22), `SyncedSettings.keys`.
- Produces:
  - `struct ActiveWindow: Equatable { let start: Date; let end: Date; init(start: Date, end: Date); init?(on: Date, startHour: Int, endHour: Int, calendar: Calendar); static func resolved(on: Date, startHour: Int, endHour: Int, calendar: Calendar) -> ActiveWindow; static func wallClock(hour: Int, on day: Date, calendar: Calendar) -> Date?; var duration: TimeInterval }`
  - `enum GoalBonus` : `struct Workout { id: String; kind: Kind (.walking, .other); minutes: Int }`, `struct Settings { sport: Bool; heat: Bool; isMedical: Bool }`, `enum Source { case workout(id: String, kind: Workout.Kind, minutes: Int); case heat(celsius: Int); var key: String }`, `struct Item: Identifiable { source: Source; amountMl: Double; id: String }`, `static let capMl: Double = 1_000`, `static func compute(workouts: [Workout], temperatureMaxC: Double?, settings: Settings) -> [Item]`, `static func amountMl(for: Workout) -> Double?`, `static func proposals(from: [Item], acceptedMl: Double, decisions: GoalBonusDecisions) -> [Item]`, `static func isProposalTime(now: Date, window: ActiveWindow) -> Bool`, `static func durationText(minutes: Int) -> String`, `static func temperatureText(celsius: Double) -> String`, `static func prompt(for: Item, format: (Double) -> String) -> String`.
  - `struct GoalBonusState: Codable { static let key = "goalBonus"; var day: String; var ml: Double; static func decode(_: String) -> GoalBonusState?; func encoded() -> String; static func ml(in: String, on: Date, calendar: Calendar) -> Double; static func adding(_: Double, to: String, on: Date, calendar: Calendar) -> String; static func adjustedGoal(_: Double, raw: String, on: Date, calendar: Calendar) -> Double }`
  - `struct GoalBonusDecisions: Codable { static let key = "goalBonusDecisions"; var day: String; var keys: [String]; var closed: Bool; static func load(_: String?, on: Date, calendar: Calendar) -> GoalBonusDecisions; mutating func insert(_: String); func encoded() -> String }`
  - `enum UsageReasonGate { static let key = "usageReason"; static func isMedical(defaults: UserDefaults) -> Bool }`
  - `struct HeatCache: Codable { static let key = "heatCache"; var day: String; var celsius: Double?; static func today(_: String?, now: Date, calendar: Calendar) -> HeatCache?; static func needsFetch(_: String?, now: Date, window: ActiveWindow, calendar: Calendar) -> Bool; func encoded() -> String }`
  - `enum ServiceGate { static func isEnabled(flag: Any?, environment: [String: String]) -> Bool }`
  - `enum DeviceOnlyKeys { healthWriteEnabled, healthActivatedAt, healthWritten, workoutAnchor, workoutSeenIDs, adaptiveSport, adaptiveHeat, heatCache, goalBonusDecisions, programWorkout, challengeSuggestion: String; static let all: Set<String> }`

- [ ] **Step 1: Écrire les tests qui échouent**

`src/HydroBar/HydroBarTests/GoalBonusTests.swift` :

```swift
//
//  GoalBonusTests.swift
//  HydroBarTests
//
//  Objectif adaptatif (spec Santé § 4.1 et 4.2) : seuils, arrondis, chaleur,
//  plafond, idempotence, profil médical, garde de fin de journée.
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

private let allOn = GoalBonus.Settings(sport: true, heat: true, isMedical: false)
private let fresh = GoalBonusDecisions(day: "2026-12-14", keys: [], closed: false)

private func sport(_ minutes: Int, id: String = "w1") -> GoalBonus.Workout {
    GoalBonus.Workout(id: id, kind: .other, minutes: minutes)
}

@Test func goalBonusSportNeedsTwentyMinutesAndRoundsToFiftyMl() {
    #expect(GoalBonus.amountMl(for: sport(19)) == nil)
    #expect(GoalBonus.amountMl(for: sport(20)) == 150)   // 166,7 ml → 150
    #expect(GoalBonus.amountMl(for: sport(45)) == 400)   // 375 ml → 400 (« Séance de 45 min · +40 cl »)
    #expect(GoalBonus.amountMl(for: sport(60)) == 500)
}

@Test func goalBonusWalkingAndHikingUseTheirOwnRate() {
    let walk = { (minutes: Int) in GoalBonus.Workout(id: "walk", kind: .walking, minutes: minutes) }
    #expect(GoalBonus.amountMl(for: walk(44)) == nil)
    #expect(GoalBonus.amountMl(for: walk(45)) == 200)    // 187,5 ml → 200
    #expect(GoalBonus.amountMl(for: walk(90)) == 400)    // 375 ml → 400
    #expect(GoalBonus.amountMl(for: sport(240)) == 1_000) // 2 000 ml, ramené au plafond
}

@Test func goalBonusHeatStepsAtTwentyEightAndThirtyTwo() {
    let heatOnly = GoalBonus.Settings(sport: false, heat: true, isMedical: false)
    func amount(_ celsius: Double) -> Double? {
        GoalBonus.compute(workouts: [], temperatureMaxC: celsius, settings: heatOnly).first?.amountMl
    }
    #expect(amount(27.4) == nil)
    #expect(amount(27.6) == 250)   // arrondie à 28 °C, comme l'affichage
    #expect(amount(31) == 250)
    #expect(amount(32) == 500)
    #expect(GoalBonus.compute(workouts: [], temperatureMaxC: 35, settings: heatOnly).first?.source == .heat(celsius: 35))
}

@Test func goalBonusSwitchesOffEachSource() {
    let sportOnly = GoalBonus.Settings(sport: true, heat: false, isMedical: false)
    let heatOnly = GoalBonus.Settings(sport: false, heat: true, isMedical: false)
    #expect(GoalBonus.compute(workouts: [sport(45)], temperatureMaxC: 33, settings: sportOnly).map(\.id) == ["workout:w1"])
    #expect(GoalBonus.compute(workouts: [sport(45)], temperatureMaxC: 33, settings: heatOnly).map(\.id) == ["heat"])
    #expect(GoalBonus.compute(workouts: [sport(45)], temperatureMaxC: nil, settings: allOn).map(\.id) == ["workout:w1"])
}

@Test func goalBonusMedicalProfileGetsNothing() {
    let medical = GoalBonus.Settings(sport: true, heat: true, isMedical: true)
    #expect(GoalBonus.compute(workouts: [sport(60)], temperatureMaxC: 34, settings: medical).isEmpty)
}

@Test func goalBonusSameWorkoutGivesOneItem() {
    let items = GoalBonus.compute(workouts: [sport(45), sport(45), sport(30, id: "w2")], temperatureMaxC: nil, settings: allOn)
    #expect(items.map(\.id) == ["workout:w1", "workout:w2"])
}

@Test func goalBonusProposalsStayUnderTheCap() {
    // Chaleur 500 ml, séance de 45 min 400 ml, séance de 30 min 250 ml.
    let items = GoalBonus.compute(workouts: [sport(45), sport(30, id: "w2")], temperatureMaxC: 33, settings: allOn)
    #expect(GoalBonus.proposals(from: items, acceptedMl: 0, decisions: fresh).map(\.amountMl) == [500, 400, 100])
    // 800 ml déjà acceptés : il reste 200 ml, pour le plus ancien seulement.
    let late = GoalBonus.proposals(from: items, acceptedMl: 800, decisions: fresh)
    #expect(late.map(\.id) == ["heat"])
    #expect(late.first?.amountMl == 200)
    #expect(GoalBonus.proposals(from: items, acceptedMl: 1_000, decisions: fresh).isEmpty)
}

@Test func goalBonusDecidedItemsDoNotComeBack() {
    let items = GoalBonus.compute(workouts: [sport(45)], temperatureMaxC: 30, settings: allOn)
    var decisions = fresh
    decisions.insert("heat")
    #expect(GoalBonus.proposals(from: items, acceptedMl: 250, decisions: decisions).map(\.id) == ["workout:w1"])
    // « Retirer » : plus rien ce jour-là.
    decisions.closed = true
    #expect(GoalBonus.proposals(from: items, acceptedMl: 0, decisions: decisions).isEmpty)
}

@Test func goalBonusNoProposalInTheLastTwoActiveHours() throws {
    let window = try #require(ActiveWindow(on: at(12), startHour: 8, endHour: 22, calendar: paris))
    #expect(!GoalBonus.isProposalTime(now: at(7, 59), window: window))
    #expect(GoalBonus.isProposalTime(now: at(8), window: window))
    #expect(GoalBonus.isProposalTime(now: at(19, 59), window: window))
    #expect(!GoalBonus.isProposalTime(now: at(20), window: window))
    #expect(!GoalBonus.isProposalTime(now: at(22, 30), window: window))
}

@Test func goalBonusPromptsNameTheAmount() {
    let format: (Double) -> String = { "\(Int($0)) ml" }
    let workout = GoalBonus.Item(source: .workout(id: "w1", kind: .other, minutes: 45), amountMl: 400)
    let heat = GoalBonus.Item(source: .heat(celsius: 31), amountMl: 250)
    #expect(GoalBonus.prompt(for: workout, format: format).contains("400 ml"))
    #expect(GoalBonus.prompt(for: heat, format: format).contains("250 ml"))
    #expect(GoalBonus.prompt(for: workout, format: format) != GoalBonus.prompt(for: heat, format: format))
}
```

`src/HydroBar/HydroBarTests/GoalBonusStateTests.swift` :

```swift
//
//  GoalBonusStateTests.swift
//  HydroBarTests
//
//  Réglage synchronisé `goalBonus` et choix locaux du jour (spec Santé § 4.3).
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

@Test func goalBonusStateCountsOnlyItsOwnDay() {
    let raw = GoalBonusState(day: "2026-12-14", ml: 400).encoded()
    #expect(GoalBonusState.ml(in: raw, on: at(9), calendar: paris) == 400)
    #expect(GoalBonusState.ml(in: raw, on: at(9, day: 15), calendar: paris) == 0)
    #expect(GoalBonusState.ml(in: "", on: at(9), calendar: paris) == 0)
    #expect(GoalBonusState.ml(in: "pas du JSON", on: at(9), calendar: paris) == 0)
}

@Test func goalBonusStateAddsUpToTheCap() {
    var raw = GoalBonusState.adding(600, to: "", on: at(9), calendar: paris)
    #expect(GoalBonusState.ml(in: raw, on: at(9), calendar: paris) == 600)
    raw = GoalBonusState.adding(600, to: raw, on: at(10), calendar: paris)
    #expect(GoalBonusState.ml(in: raw, on: at(10), calendar: paris) == 1_000)
    // Le bonus d'hier ne compte plus : le cumul repart du jour.
    raw = GoalBonusState.adding(250, to: raw, on: at(9, day: 15), calendar: paris)
    #expect(GoalBonusState.ml(in: raw, on: at(9, day: 15), calendar: paris) == 250)
}

@Test func goalBonusStateEncodesTheSpecFormat() {
    #expect(GoalBonusState(day: "2026-12-14", ml: 400).encoded() == #"{"day":"2026-12-14","ml":400}"#)
    #expect(GoalBonusState.decode(#"{"day":"2026-12-14","ml":400}"#) == GoalBonusState(day: "2026-12-14", ml: 400))
    #expect(GoalBonusState.decode(#"{"day":"2026-12-14","ml":-5}"#) == nil)
}

@Test func goalBonusStateAdjustsThePlannedGoal() {
    let raw = GoalBonusState(day: "2026-12-14", ml: 400).encoded()
    #expect(GoalBonusState.adjustedGoal(2_000, raw: raw, on: at(9), calendar: paris) == 2_400)
    #expect(GoalBonusState.adjustedGoal(2_000, raw: raw, on: at(9, day: 13), calendar: paris) == 2_000)
    #expect(GoalBonusState.adjustedGoal(2_000, raw: "", on: at(9), calendar: paris) == 2_000)
}

@Test func goalBonusDecisionsStartFreshEachDay() {
    var decisions = GoalBonusDecisions.load(nil, on: at(9), calendar: paris)
    #expect(decisions == GoalBonusDecisions(day: "2026-12-14", keys: [], closed: false))
    decisions.insert("heat")
    decisions.insert("heat")
    #expect(decisions.keys == ["heat"])
    let raw = decisions.encoded()
    #expect(GoalBonusDecisions.load(raw, on: at(20), calendar: paris).keys == ["heat"])
    #expect(GoalBonusDecisions.load(raw, on: at(9, day: 15), calendar: paris).keys.isEmpty)
}
```

`src/HydroBar/HydroBarTests/SanteGatesTests.swift` :

```swift
//
//  SanteGatesTests.swift
//  HydroBarTests
//
//  Garde médicale, cache météo, plage active à l'heure murale, drapeaux de
//  service et clés locales (spec Santé § 4.2, 4.4, 7).
//

import Testing
import Foundation
@testable import HydroBar

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private func at(_ hour: Int, _ minute: Int = 0, day: Int = 14, month: Int = 12) -> Date {
    paris.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
}

private func freshDefaults() -> UserDefaults {
    let name = "HydroBarTests.sante.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

@Test func usageReasonReadsTheRawKeyDefensively() {
    let defaults = freshDefaults()
    #expect(!UsageReasonGate.isMedical(defaults: defaults))
    defaults.set("sport", forKey: UsageReasonGate.key)
    #expect(!UsageReasonGate.isMedical(defaults: defaults))
    defaults.set(3, forKey: UsageReasonGate.key)
    #expect(!UsageReasonGate.isMedical(defaults: defaults))
    defaults.set("medical", forKey: UsageReasonGate.key)
    #expect(UsageReasonGate.isMedical(defaults: defaults))
}

@Test func heatCacheFetchesOnceADayAfterTheStart() throws {
    let window = try #require(ActiveWindow(on: at(12), startHour: 8, endHour: 22, calendar: paris))
    #expect(!HeatCache.needsFetch(nil, now: at(7), window: window, calendar: paris))
    #expect(HeatCache.needsFetch(nil, now: at(8, 5), window: window, calendar: paris))
    // Un échec du jour est gardé : pas de nouvelle requête, pas de bonus Chaleur.
    let failedToday = HeatCache(day: "2026-12-14", celsius: nil).encoded()
    #expect(!HeatCache.needsFetch(failedToday, now: at(15), window: window, calendar: paris))
    #expect(HeatCache.today(failedToday, now: at(15), calendar: paris) != nil)
    let yesterday = HeatCache(day: "2026-12-13", celsius: 30).encoded()
    #expect(HeatCache.needsFetch(yesterday, now: at(9), window: window, calendar: paris))
    #expect(HeatCache.today(HeatCache(day: "2026-12-14", celsius: 30.5).encoded(), now: at(9), calendar: paris)?.celsius == 30.5)
}

@Test func activeWindowKeepsWallClockHoursAcrossDST() throws {
    // 29 mars 2026 : passage à l'heure d'été à Paris (2 h → 3 h).
    let day = at(12, day: 29, month: 3)
    let window = try #require(ActiveWindow(on: day, startHour: 8, endHour: 22, calendar: paris))
    #expect(paris.component(.hour, from: window.start) == 8)
    #expect(paris.component(.hour, from: window.end) == 22)
    let toMidnight = try #require(ActiveWindow(on: day, startHour: 8, endHour: 24, calendar: paris))
    #expect(toMidnight.end == paris.date(from: DateComponents(year: 2026, month: 3, day: 30)))
}

@Test func activeWindowFallsBackToTheDefaultHours() {
    #expect(ActiveWindow(on: at(12), startHour: 22, endHour: 8, calendar: paris) == nil)
    #expect(ActiveWindow(on: at(12), startHour: 8, endHour: 25, calendar: paris) == nil)
    let fallback = ActiveWindow.resolved(on: at(12), startHour: 22, endHour: 8, calendar: paris)
    #expect(fallback.start == at(8))
    #expect(fallback.end == at(22))
}

@Test func serviceGateNeedsTheFlagAndNoTests() {
    #expect(ServiceGate.isEnabled(flag: "YES", environment: [:]))
    #expect(!ServiceGate.isEnabled(flag: "NO", environment: [:]))
    #expect(!ServiceGate.isEnabled(flag: nil, environment: [:]))
    #expect(!ServiceGate.isEnabled(flag: "YES", environment: ["XCTestConfigurationFilePath": "/tmp/x"]))
}

@Test func deviceOnlyKeysAreNeverSynced() {
    #expect(SyncedSettings.keys.isDisjoint(with: DeviceOnlyKeys.all))
    #expect(DeviceOnlyKeys.all.count == 11)
}
```

- [ ] **Step 2: Vérifier qu'ils échouent**

Run: TEST
Expected: FAIL à la compilation (`cannot find 'GoalBonus' in scope`, `ActiveWindow`, `GoalBonusState`, `UsageReasonGate`, `HeatCache`, `ServiceGate`, `DeviceOnlyKeys`).

- [ ] **Step 3: `ActiveWindow`**

`src/HydroBar/HydroBarCore/ActiveWindow.swift` :

```swift
//
//  ActiveWindow.swift
//  HydroBar
//
//  La plage active d'une journée en dates, à l'heure murale : 8 h reste 8 h
//  le jour d'un changement d'heure. Sert à l'objectif adaptatif (pas de
//  proposition en fin de journée), à la météo (une requête après le début
//  de la journée) et aux défis.
//

import Foundation

struct ActiveWindow: Equatable {
    let start: Date
    let end: Date

    init(start: Date, end: Date) {
        self.start = start
        self.end = end
    }

    /// `nil` si la plage est invalide (vide, hors bornes ou à cheval sur minuit).
    init?(on date: Date, startHour: Int, endHour: Int, calendar: Calendar) {
        guard (0..<24).contains(startHour), (1...24).contains(endHour), startHour < endHour else { return nil }
        let day = calendar.startOfDay(for: date)
        guard let start = Self.wallClock(hour: startHour, on: day, calendar: calendar),
              let end = Self.wallClock(hour: endHour, on: day, calendar: calendar),
              start < end
        else { return nil }
        self.init(start: start, end: end)
    }

    /// La plage du jour, ou celle du repère d'allure par défaut (8 h – 22 h)
    /// quand la plage réglée est invalide.
    static func resolved(on date: Date, startHour: Int, endHour: Int, calendar: Calendar) -> ActiveWindow {
        if let window = ActiveWindow(on: date, startHour: startHour, endHour: endHour, calendar: calendar) {
            return window
        }
        if let window = ActiveWindow(on: date, startHour: HydrationPace.defaultStartHour,
                                     endHour: HydrationPace.defaultEndHour, calendar: calendar) {
            return window
        }
        let day = calendar.startOfDay(for: date)
        return ActiveWindow(start: day, end: calendar.date(byAdding: .day, value: 1, to: day) ?? day.addingTimeInterval(86_400))
    }

    /// `hour` heures à l'horloge du jour `day` (début de journée) ; 24 donne
    /// le minuit suivant.
    static func wallClock(hour: Int, on day: Date, calendar: Calendar) -> Date? {
        hour == 24
            ? calendar.date(byAdding: .day, value: 1, to: day)
            : calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day)
    }

    var duration: TimeInterval { end.timeIntervalSince(start) }
}
```

- [ ] **Step 4: `GoalBonus`**

`src/HydroBar/HydroBarCore/GoalBonus.swift` :

```swift
//
//  GoalBonus.swift
//  HydroBar
//
//  Objectif adaptatif (spec Santé § 4.1) : ce que le sport et la chaleur du
//  jour proposent d'ajouter à l'objectif. Pur : les séances et la
//  température arrivent de l'iPhone (HealthKit, WeatherKit), jamais d'ici.
//  Rien ne s'applique sans geste : ce calcul ne fait que proposer.
//

import Foundation

enum GoalBonus {
    /// Une séance terminée aujourd'hui, réduite à ce dont le calcul a besoin.
    struct Workout: Equatable {
        enum Kind: Equatable, Hashable {
            /// Marche et randonnée : seuil et débit plus bas.
            case walking
            case other
        }

        let id: String
        let kind: Kind
        let minutes: Int
    }

    struct Settings: Equatable {
        var sport: Bool
        var heat: Bool
        /// Raison d'utilisation « médical » : ni calcul ni proposition.
        var isMedical: Bool
    }

    enum Source: Equatable, Hashable {
        case workout(id: String, kind: Workout.Kind, minutes: Int)
        case heat(celsius: Int)

        /// Clé stable dans la journée : une séance, ou la chaleur, ne donne
        /// qu'un item, accepté ou écarté une seule fois.
        var key: String {
            switch self {
            case .workout(let id, _, _): "workout:\(id)"
            case .heat: "heat"
            }
        }
    }

    struct Item: Equatable, Identifiable {
        let source: Source
        let amountMl: Double
        var id: String { source.key }
    }

    /// Plafond du jour, toutes sources confondues, acceptées et proposées.
    static let capMl: Double = 1_000
    static let stepMl: Double = 50
    static let walkingMinimumMinutes = 45
    static let walkingMlPerHour: Double = 250
    static let sportMinimumMinutes = 20
    static let sportMlPerHour: Double = 500
    static let warmCelsius = 28
    static let hotCelsius = 32
    static let warmBonusMl: Double = 250
    static let hotBonusMl: Double = 500
    /// Pas de proposition dans les deux dernières heures actives : on ne
    /// pousse jamais à rattraper le soir.
    static let quietEnd: TimeInterval = 2 * 3_600

    // MARK: - Calcul

    /// Items du jour, chaleur d'abord (connue dès le matin), puis les
    /// séances dans l'ordre reçu (de la plus ancienne à la plus récente).
    static func compute(workouts: [Workout], temperatureMaxC: Double?, settings: Settings) -> [Item] {
        guard !settings.isMedical else { return [] }
        var items: [Item] = []
        if settings.heat, let temperatureMaxC, let item = heatItem(celsius: temperatureMaxC) {
            items.append(item)
        }
        if settings.sport {
            var seen: Set<String> = []
            for workout in workouts where seen.insert(workout.id).inserted {
                guard let amount = amountMl(for: workout) else { continue }
                items.append(Item(source: .workout(id: workout.id, kind: workout.kind, minutes: workout.minutes),
                                  amountMl: amount))
            }
        }
        return items
    }

    /// Montant d'une séance, arrondi aux 50 ml les plus proches ; `nil` sous
    /// le seuil.
    static func amountMl(for workout: Workout) -> Double? {
        let walking = workout.kind == .walking
        guard workout.minutes >= (walking ? walkingMinimumMinutes : sportMinimumMinutes) else { return nil }
        let raw = Double(workout.minutes) / 60 * (walking ? walkingMlPerHour : sportMlPerHour)
        let rounded = (raw / stepMl).rounded() * stepMl
        return rounded > 0 ? min(rounded, capMl) : nil
    }

    /// La maximale prévue, arrondie au degré comme à l'affichage.
    private static func heatItem(celsius: Double) -> Item? {
        guard celsius.isFinite else { return nil }
        let degrees = Int(celsius.rounded())
        let amount: Double
        if degrees >= hotCelsius {
            amount = hotBonusMl
        } else if degrees >= warmCelsius {
            amount = warmBonusMl
        } else {
            return nil
        }
        return Item(source: .heat(celsius: degrees), amountMl: amount)
    }

    // MARK: - Proposition

    /// Items encore à proposer : ni acceptés ni écartés, réduits pour que
    /// le bonus accepté plus les propositions ne dépassent pas le plafond.
    static func proposals(from items: [Item], acceptedMl: Double, decisions: GoalBonusDecisions) -> [Item] {
        guard !decisions.closed else { return [] }
        var room = max(capMl - acceptedMl, 0)
        var result: [Item] = []
        for item in items where !decisions.keys.contains(item.id) {
            let amount = min(item.amountMl, room)
            guard amount > 0 else { continue }
            result.append(Item(source: item.source, amountMl: amount))
            room -= amount
        }
        return result
    }

    /// Une proposition (plaque ou notification) n'a lieu qu'entre le début
    /// des heures actives et deux heures avant leur fin.
    static func isProposalTime(now: Date, window: ActiveWindow) -> Bool {
        now >= window.start && now < window.end.addingTimeInterval(-quietEnd)
    }

    // MARK: - Textes

    /// « 45 min », « 1 h 15 min » selon la langue.
    static func durationText(minutes: Int) -> String {
        Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }

    /// « 31° » (ou en °F selon la région).
    static func temperatureText(celsius: Double) -> String {
        Measurement(value: celsius, unit: UnitTemperature.celsius)
            .formatted(.measurement(width: .narrow, usage: .weather))
    }

    /// « Séance de 45 min · +40 cl aujourd'hui ? », « Il fera 31° · +25 cl aujourd'hui ? »
    static func prompt(for item: Item, format: (Double) -> String) -> String {
        switch item.source {
        case .workout(_, _, let minutes):
            return String(format: String(localized: "%@ workout · +%@ today?",
                                         comment: "Goal bonus proposal; first %@ is a duration (45 min), second an amount"),
                          durationText(minutes: minutes), format(item.amountMl))
        case .heat(let celsius):
            return String(format: String(localized: "It'll be %@ · +%@ today?",
                                         comment: "Goal bonus proposal; first %@ is the day's highest temperature, second an amount"),
                          temperatureText(celsius: Double(celsius)), format(item.amountMl))
        }
    }
}
```

- [ ] **Step 5: `GoalBonusState` et `GoalBonusDecisions`**

`src/HydroBar/HydroBarCore/GoalBonusState.swift` :

```swift
//
//  GoalBonusState.swift
//  HydroBar
//
//  Le bonus accepté du jour (réglage synchronisé `goalBonus`, spec Santé
//  § 4.3) et les choix du jour sur les propositions (local à l'appareil).
//  Une valeur d'un autre jour est ignorée : le bonus s'éteint de lui-même.
//

import Foundation

/// `{"day":"yyyy-MM-dd","ml":Double}`. Seul l'objectif accepté d'un geste
/// part dans iCloud : ni séance, ni durée, ni température.
struct GoalBonusState: Codable, Equatable {
    static let key = "goalBonus"

    var day: String
    var ml: Double

    static func decode(_ raw: String) -> GoalBonusState? {
        guard let data = raw.data(using: .utf8),
              let state = try? JSONDecoder().decode(GoalBonusState.self, from: data),
              state.ml.isFinite, state.ml >= 0
        else { return nil }
        return state
    }

    func encoded() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(self)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }

    /// Bonus accepté pour le jour de `date`, 0 si la valeur est d'un autre jour.
    static func ml(in raw: String, on date: Date, calendar: Calendar) -> Double {
        guard let state = decode(raw), state.day == IntakeLog.dayKey(for: date, calendar: calendar) else { return 0 }
        return min(state.ml, GoalBonus.capMl)
    }

    /// La valeur à écrire après avoir accepté `amountMl`, dans la limite du plafond.
    static func adding(_ amountMl: Double, to raw: String, on date: Date, calendar: Calendar) -> String {
        let total = min(ml(in: raw, on: date, calendar: calendar) + max(amountMl, 0), GoalBonus.capMl)
        return GoalBonusState(day: IntakeLog.dayKey(for: date, calendar: calendar), ml: total).encoded()
    }

    /// Objectif prévu d'une journée, bonus accepté compris.
    static func adjustedGoal(_ plannedMl: Double, raw: String, on date: Date, calendar: Calendar) -> Double {
        plannedMl + ml(in: raw, on: date, calendar: calendar)
    }
}

/// Items acceptés ou écartés aujourd'hui (clé de source), et « Retirer »,
/// qui ferme les propositions jusqu'au lendemain. Local à l'appareil.
struct GoalBonusDecisions: Codable, Equatable {
    static let key = "goalBonusDecisions"

    var day: String
    var keys: [String]
    var closed: Bool

    /// Les choix du jour de `date` ; vides pour un nouveau jour.
    static func load(_ raw: String?, on date: Date, calendar: Calendar) -> GoalBonusDecisions {
        let today = IntakeLog.dayKey(for: date, calendar: calendar)
        guard let data = raw?.data(using: .utf8),
              let decisions = try? JSONDecoder().decode(GoalBonusDecisions.self, from: data),
              decisions.day == today
        else { return GoalBonusDecisions(day: today, keys: [], closed: false) }
        return decisions
    }

    mutating func insert(_ key: String) {
        if !keys.contains(key) { keys.append(key) }
    }

    func encoded() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(self)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }
}
```

- [ ] **Step 6: garde médicale, cache météo, drapeaux de service, clés locales**

`src/HydroBar/HydroBarCore/UsageReasonGate.swift` :

```swift
//
//  UsageReasonGate.swift
//  HydroBar
//
//  Raison d'utilisation « médical » (branche ios-onboarding-why, clé
//  `usageReason`, valeur brute "medical"). Lue de façon défensive : la clé
//  peut manquer (avant la fusion) ou avoir un autre type.
//

import Foundation

enum UsageReasonGate {
    static let key = "usageReason"
    static let medical = "medical"

    static func isMedical(defaults: UserDefaults) -> Bool {
        (defaults.object(forKey: key) as? String) == medical
    }
}
```

`src/HydroBar/HydroBarCore/HeatCache.swift` :

```swift
//
//  HeatCache.swift
//  HydroBar
//
//  La température maximale du jour, gardée sur l'appareil (spec Santé § 4.4).
//  Une requête par jour, après le début des heures actives ; un échec est
//  gardé aussi (`celsius == nil`) : pas de bonus Chaleur ce jour-là, sans
//  nouvel essai. La position n'est jamais stockée, ici ni ailleurs.
//

import Foundation

struct HeatCache: Codable, Equatable {
    static let key = "heatCache"

    var day: String
    var celsius: Double?

    /// Le cache s'il est du jour de `now`.
    static func today(_ raw: String?, now: Date, calendar: Calendar) -> HeatCache? {
        guard let data = raw?.data(using: .utf8),
              let cache = try? JSONDecoder().decode(HeatCache.self, from: data),
              cache.day == IntakeLog.dayKey(for: now, calendar: calendar)
        else { return nil }
        return cache
    }

    /// Faut-il interroger la météo maintenant ?
    static func needsFetch(_ raw: String?, now: Date, window: ActiveWindow, calendar: Calendar) -> Bool {
        today(raw, now: now, calendar: calendar) == nil && now >= window.start
    }

    func encoded() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(self)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }
}
```

`src/HydroBar/HydroBarCore/ServiceGate.swift` :

```swift
//
//  ServiceGate.swift
//  HydroBar
//
//  HealthKit et WeatherKit demandent un entitlement : dans un build non
//  signé (CI, simulateur), aucun appel n'est tenté. L'Info.plist iPhone porte
//  `HBHealthKitEnabled` et `HBWeatherKitEnabled` = `$(CODE_SIGNING_ALLOWED)`,
//  comme `HBCloudKitEnabled` (AppSync.gate). Jamais pendant les tests.
//

import Foundation

enum ServiceGate {
    static func isEnabled(flag: Any?, environment: [String: String]) -> Bool {
        (flag as? String) == "YES" && environment["XCTestConfigurationFilePath"] == nil
    }
}
```

`src/HydroBar/HydroBarCore/DeviceOnlyKeys.swift` :

```swift
//
//  DeviceOnlyKeys.swift
//  HydroBar
//
//  Les clés UserDefaults du sous-projet Santé qui restent sur l'appareil.
//  Rien de ce qui vient de Santé ou de la météo ne part dans iCloud (règle
//  App Store 5.1.3) : un test vérifie qu'aucune n'est synchronisée.
//

import Foundation

enum DeviceOnlyKeys {
    /// « Écrire l'eau dans Santé ».
    static let healthWriteEnabled = "healthWriteEnabled"
    /// Seules les prises datées après l'activation sont écrites.
    static let healthActivatedAt = "healthActivatedAt"
    /// Registre UUID → version des échantillons écrits.
    static let healthWritten = "healthWritten"
    /// Ancre de la requête des entraînements.
    static let workoutAnchor = "healthWorkoutAnchor"
    /// Séances déjà notifiées (« Après le sport »).
    static let workoutSeenIDs = "workoutSeenIDs"
    static let adaptiveSport = "adaptiveSport"
    static let adaptiveHeat = "adaptiveHeat"
    static let heatCache = HeatCache.key
    static let goalBonusDecisions = GoalBonusDecisions.key
    /// « Après le sport » : iPhone seulement.
    static let programWorkout = "programWorkout"
    /// « Afficher une suggestion de défi sur Aujourd'hui ».
    static let challengeSuggestion = "challengeSuggestionShown"

    static let all: Set<String> = [
        healthWriteEnabled, healthActivatedAt, healthWritten, workoutAnchor, workoutSeenIDs,
        adaptiveSport, adaptiveHeat, heatCache, goalBonusDecisions, programWorkout, challengeSuggestion,
    ]
}
```

- [ ] **Step 7: garde des imports**

Dans `src/scripts/check-core-imports.sh`, remplacer la ligne `allowed='^(Foundation|Combine|UserNotifications|os)$'` par :

```bash
allowed='^(Foundation|Combine|UserNotifications|os)$'
# Santé, météo et position : seulement dans l'app iPhone (spec Santé § 7).
ios_only='^(HealthKit|WeatherKit|CoreLocation)$'
```

Remplacer le bloc :

```bash
    if ! [[ "$module" =~ $allowed ]]; then
      echo "$file:$line: import $module interdit dans HydroBarCore" >&2
      status=1
    fi
```

par :

```bash
    if ! [[ "$module" =~ $allowed ]]; then
      if [[ "$module" =~ $ios_only ]]; then
        echo "$file:$line: import $module interdit dans HydroBarCore (réservé à HydroBariOS/)" >&2
      else
        echo "$file:$line: import $module interdit dans HydroBarCore" >&2
      fi
      status=1
    fi
```

Et insérer, juste avant la dernière ligne `exit $status` :

```bash
# Appel sans argument : HealthKit, WeatherKit et CoreLocation n'apparaissent
# nulle part ailleurs que dans HydroBariOS/ (ni Shared, ni UI, ni Mac).
if [[ $# -eq 0 ]]; then
  ios_imports="$(grep -rnE '^[[:space:]]*(@[A-Za-z_]+[[:space:]]+)*import[[:space:]]+(HealthKit|WeatherKit|CoreLocation)([[:space:]]|$)' src/HydroBar --include='*.swift' || true)"
  while IFS= read -r match; do
    [[ -z "$match" || "$match" == src/HydroBar/HydroBariOS/* ]] && continue
    echo "${match%%:*}: HealthKit, WeatherKit et CoreLocation sont réservés à HydroBariOS/" >&2
    status=1
  done <<<"$ios_imports"
fi
```

Vérifier le refus puis le passage :

```bash
mkdir -p build/guard-test && printf 'import HealthKit\n' > build/guard-test/Probe.swift
bash src/scripts/check-core-imports.sh build/guard-test; echo "exit $?"
rm -rf build/guard-test
bash src/scripts/check-core-imports.sh; echo "exit $?"
```

Expected : `build/guard-test/Probe.swift:1: import HealthKit interdit dans HydroBarCore (réservé à HydroBariOS/)` puis `exit 1` ; ensuite `exit 0` sans message.

- [ ] **Step 8: chaînes**

`build/strings-t1.json` :

```json
[
  {"key": "%@ workout · +%@ today?", "comment": "Goal bonus proposal; first %@ is a duration (45 min), second an amount",
   "de": "%@ Training · heute +%@?", "es": "Entreno de %@ · ¿+%@ hoy?", "fr": "Séance de %@ · +%@ aujourd'hui ?",
   "it": "Allenamento di %@ · +%@ oggi?", "ja": "%@のワークアウト · 今日は+%@？", "nl": "Training van %@ · vandaag +%@?",
   "pt": "Treino de %@ · +%@ hoje?", "zh-Hans": "%@ 的锻炼 · 今天 +%@？"},
  {"key": "It'll be %@ · +%@ today?", "comment": "Goal bonus proposal; first %@ is the day's highest temperature, second an amount",
   "de": "Es wird %@ · heute +%@?", "es": "Hará %@ · ¿+%@ hoy?", "fr": "Il fera %@ · +%@ aujourd'hui ?",
   "it": "Ci saranno %@ · +%@ oggi?", "ja": "最高気温%@ · 今日は+%@？", "nl": "Het wordt %@ · vandaag +%@?",
   "pt": "Vai fazer %@ · +%@ hoje?", "zh-Hans": "今天最高 %@ · 今天 +%@？"}
]
```

Run: ADD_STRINGS avec `build/strings-t1.json`, puis STRINGS (aucune sortie).

- [ ] **Step 9: Vérifier que tout passe**

Run: TEST puis COUNT
Expected: `TEST SUCCEEDED`, **531** tests (510 + 21).
Run: GUARDS, LINT, LINT_NEW — aucune erreur, aucun avertissement.

- [ ] **Step 10: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sante" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/ActiveWindow.swift src/HydroBar/HydroBarCore/GoalBonus.swift \
  src/HydroBar/HydroBarCore/GoalBonusState.swift src/HydroBar/HydroBarCore/UsageReasonGate.swift \
  src/HydroBar/HydroBarCore/HeatCache.swift src/HydroBar/HydroBarCore/ServiceGate.swift \
  src/HydroBar/HydroBarCore/DeviceOnlyKeys.swift src/scripts/check-core-imports.sh \
  src/HydroBar/HydroBarShared/Localizable.xcstrings \
  src/HydroBar/HydroBarTests/GoalBonusTests.swift src/HydroBar/HydroBarTests/GoalBonusStateTests.swift \
  src/HydroBar/HydroBarTests/SanteGatesTests.swift
git commit -m "$(cat <<'EOF'
Santé : calcul du bonus d'objectif, garde médicale, cache météo et garde des imports

Le Core calcule le bonus Sport et Chaleur (seuils, arrondi à 50 ml, plafond
de 1 L), le code du réglage goalBonus, les choix locaux du jour et la plage
active à l'heure murale. check-core-imports refuse HealthKit, WeatherKit et
CoreLocation hors de HydroBariOS/.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Task 2 : Core — catalogue et évaluation des défis, état synchronisé

**Files:**
- Create: `src/HydroBar/HydroBarCore/Challenge.swift`
- Create: `src/HydroBar/HydroBarCore/ChallengeState.swift`
- Test: `src/HydroBar/HydroBarTests/ChallengeTests.swift`, `src/HydroBar/HydroBarTests/ChallengeStateTests.swift`

**Interfaces:**
- Consumes: `ActiveWindow.resolved(on:startHour:endHour:calendar:)`, `ActiveWindow.wallClock(hour:on:calendar:)`, `ActiveWindow.duration` (Task 1) ; `IntakeLog.events(on:calendar:)`, `IntakeLog.dayKey(for:calendar:)`, `[IntakeEvent].totalHydratedMl`, `DayPlan.date(fromKey:calendar:)`, `DrinkCatalog.waterID`.
- Produces:
  - `enum ChallengeID: String, CaseIterable, Codable, Identifiable { wakeGlass, waterFirst, spread, noEveningCatchUp, lessAfternoonCoffee, regularDays }`
  - `enum ChallengeDayState: Equatable { done, open, future, missed }`
  - `enum ChallengePhase: Equatable { case running(dayIndex: Int); case summary; case over }`
  - `struct ChallengeProgress: Equatable { let id: ChallengeID; let start: Date; let days: [ChallengeDayState]; let phase: ChallengePhase; var validated: Int; var succeeded: Bool; var dayNumber: Int? }`
  - `enum Challenge { struct Day { var startHour: Int; var endHour: Int; var goalMl: Double }; static let length = 7; static let successDays = 5; static let regularFraction = 0.5; static let eveningHour = 18; static let eveningShareLimit = 0.4; static let afternoonHour = 14; static func evaluate(_: ChallengeID, log: IntakeLog, start: Date, now: Date, activeHours: (Date) -> Day, calendar: Calendar) -> [ChallengeDayState]; static func phase(start: Date, now: Date, calendar: Calendar) -> ChallengePhase; static func progress(of: ActiveChallenge, log: IntakeLog, now: Date, activeHours: (Date) -> Day, calendar: Calendar) -> ChallengeProgress?; static func record(for: ChallengeProgress, calendar: Calendar) -> ChallengeRecord? }`
  - `struct ActiveChallenge: Codable, Equatable { static let key = "challengeActive"; let id: ChallengeID; let start: String; init(id: ChallengeID, start: Date, calendar: Calendar); static func decode(_: String) -> ActiveChallenge?; func encoded() -> String; func startDate(calendar: Calendar) -> Date? }`
  - `struct ChallengeRecord: Codable, Equatable { let id: String; let end: String; let days: Int }`
  - `enum ChallengeHistory { static let key = "challengeHistory"; static let limit = 20; static func decode(_: String) -> [ChallengeRecord]; static func encode(_: [ChallengeRecord]) -> String; static func appending(_: ChallengeRecord, to: [ChallengeRecord]) -> [ChallengeRecord]; static func successCount(of: ChallengeID, in: [ChallengeRecord]) -> Int }`

- [ ] **Step 1: Écrire les tests qui échouent**

`src/HydroBar/HydroBarTests/ChallengeTests.swift` :

```swift
//
//  ChallengeTests.swift
//  HydroBarTests
//
//  Les 6 défis jour par jour (spec Santé § 6.1) : règles, jours manqués
//  neutres, journée en cours, changement d'heure, boissons perso ignorées.
//

import Testing
import Foundation
@testable import HydroBar

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private func at(_ hour: Int, _ minute: Int = 0, day: Int = 14, month: Int = 12) -> Date {
    paris.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
}

private let workDay = Challenge.Day(startHour: 8, endHour: 22, goalMl: 2_000)

private func drink(_ date: Date, _ ml: Double = 250, _ drinkID: String? = nil, aggregate: Bool = false) -> IntakeEvent {
    IntakeEvent(date: date, amountMl: ml, isAggregate: aggregate, drinkID: drinkID)
}

private func states(_ id: ChallengeID, _ events: [IntakeEvent], start: Date = at(0), now: Date) -> [ChallengeDayState] {
    Challenge.evaluate(id, log: IntakeLog(events: events), start: start, now: now,
                       activeHours: { _ in workDay }, calendar: paris)
}

/// État du premier jour (14 décembre), vu le lendemain.
private func firstDay(_ id: ChallengeID, _ events: [IntakeEvent]) -> ChallengeDayState {
    states(id, events, now: at(9, day: 15))[0]
}

@Test func challengeWakeGlassNeedsADrinkInTheFirstActiveHour() {
    #expect(firstDay(.wakeGlass, [drink(at(8, 40))]) == .done)
    #expect(firstDay(.wakeGlass, [drink(at(9))]) == .missed)
    #expect(firstDay(.wakeGlass, [drink(at(7, 50))]) == .missed)
}

@Test func challengeWaterFirstAcceptsSparklingButNotCoffee() {
    #expect(firstDay(.waterFirst, [drink(at(9)), drink(at(10), 200, "coffee")]) == .done)
    #expect(firstDay(.waterFirst, [drink(at(9), 250, "sparkling")]) == .done)
    #expect(firstDay(.waterFirst, [drink(at(9), 200, "coffee"), drink(at(10))]) == .missed)
    #expect(firstDay(.waterFirst, []) == .missed)
}

@Test func challengeSpreadNeedsEachThirdOfTheDay() {
    // 8 h – 22 h : tiers 8 h – 12 h 40, 12 h 40 – 17 h 20, 17 h 20 – 22 h.
    #expect(firstDay(.spread, [drink(at(9)), drink(at(14)), drink(at(19))]) == .done)
    #expect(firstDay(.spread, [drink(at(9)), drink(at(12)), drink(at(19))]) == .missed)
}

@Test func challengeNoEveningCatchUpStaysUnderFortyPercent() {
    // 600 ml avant 18 h, 300 ml après : 33 %.
    #expect(firstDay(.noEveningCatchUp, [drink(at(10), 600), drink(at(19), 300)]) == .done)
    // 500 ml avant, 500 ml à 18 h pile : 50 %.
    #expect(firstDay(.noEveningCatchUp, [drink(at(10), 500), drink(at(18), 500)]) == .missed)
    #expect(firstDay(.noEveningCatchUp, []) == .missed)
}

@Test func challengeLessAfternoonCoffeeIgnoresCustomDrinks() {
    // Une boisson perso n'est pas classée caféinée en v1.
    #expect(firstDay(.lessAfternoonCoffee, [drink(at(9), 200, "coffee"), drink(at(15), 300, "custom-1")]) == .done)
    #expect(firstDay(.lessAfternoonCoffee, [drink(at(9)), drink(at(14, 30), 200, "tea")]) == .missed)
    #expect(firstDay(.lessAfternoonCoffee, []) == .missed)
}

@Test func challengeRegularDaysNeedHalfTheGoal() {
    #expect(firstDay(.regularDays, [drink(at(9), 1_000)]) == .done)
    #expect(firstDay(.regularDays, [drink(at(9), 999)]) == .missed)
    // Part comptée : 1 250 ml de café à 0,8 font 1 000 ml.
    #expect(firstDay(.regularDays, [IntakeEvent(date: at(9), amountMl: 1_250, drinkID: "coffee", factor: 0.8)]) == .done)
}

@Test func challengeWeekShowsDoneMissedOpenAndFuture() {
    // Commencé le 14 et regardé le 16 : le 15, sans verre au réveil, reste « missed » (affiché neutre).
    let events = [drink(at(8, 30)), drink(at(11, day: 15)), drink(at(9, 30, day: 16))]
    #expect(states(.wakeGlass, events, now: at(10, day: 16)) == [.done, .missed, .done, .future, .future, .future, .future])
    #expect(states(.wakeGlass, [drink(at(8, 30))], now: at(7, day: 16)) == [.done, .missed, .open, .future, .future, .future, .future])
}

@Test func challengeEveningRulesWaitForTheEndOfTheDay() {
    let events = [drink(at(10), 600)]
    #expect(states(.noEveningCatchUp, events, now: at(16))[0] == .open)
    #expect(states(.noEveningCatchUp, events, now: at(22, 5))[0] == .done)
    #expect(states(.lessAfternoonCoffee, events, now: at(16))[0] == .open)
    #expect(states(.regularDays, [drink(at(10), 1_000)], now: at(16))[0] == .done)
}

@Test func challengeIgnoresAggregatesAndEmptyDays() {
    // Une journée reprise de la v1 n'est pas une prise réelle.
    #expect(firstDay(.regularDays, [drink(at(12), 2_000, aggregate: true)]) == .missed)
    #expect(firstDay(.wakeGlass, [drink(at(8, 10), 250, aggregate: true)]) == .missed)
}

@Test func challengeKeepsWallClockHoursAcrossDST() {
    // 29 mars 2026 : la journée ne dure que 23 h, 8 h reste 8 h.
    let log = IntakeLog(events: [drink(at(8, 30, day: 29, month: 3))])
    let week = Challenge.evaluate(.wakeGlass, log: log, start: at(0, day: 29, month: 3), now: at(12, day: 30, month: 3),
                                  activeHours: { _ in workDay }, calendar: paris)
    #expect(week[0] == .done)
    #expect(week[1] == .open)
}

@Test func challengePhaseRunsSevenDaysThenSummaryThenOver() {
    let start = at(15)
    #expect(Challenge.phase(start: start, now: at(9), calendar: paris) == .running(dayIndex: 0))
    #expect(Challenge.phase(start: start, now: at(23, day: 20), calendar: paris) == .running(dayIndex: 6))
    #expect(Challenge.phase(start: start, now: at(8, day: 21), calendar: paris) == .summary)
    #expect(Challenge.phase(start: start, now: at(8, day: 22), calendar: paris) == .over)
}
```

`src/HydroBar/HydroBarTests/ChallengeStateTests.swift` :

```swift
//
//  ChallengeStateTests.swift
//  HydroBarTests
//
//  Réglages synchronisés `challengeActive` et `challengeHistory` (spec Santé § 6.2).
//

import Testing
import Foundation
@testable import HydroBar

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private func at(_ hour: Int, day: Int = 14) -> Date {
    paris.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
}

@Test func challengeActiveRoundTripsAndRejectsGarbage() throws {
    let active = ActiveChallenge(id: .spread, start: at(15), calendar: paris)
    #expect(active.encoded() == #"{"id":"spread","start":"2026-12-14"}"#)
    #expect(ActiveChallenge.decode(active.encoded()) == active)
    #expect(try #require(active.startDate(calendar: paris)) == paris.startOfDay(for: at(15)))
    #expect(ActiveChallenge.decode("") == nil)
    #expect(ActiveChallenge.decode(#"{"id":"juggling","start":"2026-12-14"}"#) == nil)
}

@Test func challengeHistoryKeepsTheLastTwentyWithoutDuplicates() {
    var records: [ChallengeRecord] = []
    for index in 1...25 {
        let end = "2026-01-" + String(format: "%02d", index)
        records = ChallengeHistory.appending(ChallengeRecord(id: "spread", end: end, days: 5), to: records)
    }
    #expect(records.count == 20)
    #expect(records.first?.end == "2026-01-06")
    #expect(ChallengeHistory.appending(ChallengeRecord(id: "spread", end: "2026-01-25", days: 6), to: records) == records)
    #expect(ChallengeHistory.decode(ChallengeHistory.encode(records)) == records)
    #expect(ChallengeHistory.decode("").isEmpty)
    #expect(ChallengeHistory.successCount(of: .spread, in: records) == 20)
    #expect(ChallengeHistory.successCount(of: .waterFirst, in: records) == 0)
}

@Test func challengeRecordOnlyForASucceededFinishedWeek() {
    let start = at(0)
    let five = Array(repeating: ChallengeDayState.done, count: 5) + Array(repeating: ChallengeDayState.missed, count: 2)
    let summary = ChallengeProgress(id: .waterFirst, start: start, days: five, phase: .summary)
    #expect(summary.succeeded)
    #expect(Challenge.record(for: summary, calendar: paris) == ChallengeRecord(id: "waterFirst", end: "2026-12-20", days: 5))
    let running = ChallengeProgress(id: .waterFirst, start: start, days: five, phase: .running(dayIndex: 6))
    #expect(Challenge.record(for: running, calendar: paris) == nil)
    let four = Array(repeating: ChallengeDayState.done, count: 4) + Array(repeating: ChallengeDayState.missed, count: 3)
    let over = ChallengeProgress(id: .waterFirst, start: start, days: four, phase: .over)
    #expect(!over.succeeded)
    #expect(Challenge.record(for: over, calendar: paris) == nil)
}
```

- [ ] **Step 2: Vérifier qu'ils échouent**

Run: TEST
Expected: FAIL à la compilation (`cannot find 'Challenge' in scope`, `ChallengeID`, `ActiveChallenge`, `ChallengeHistory`).

- [ ] **Step 3: `Challenge`**

`src/HydroBar/HydroBarCore/Challenge.swift` :

```swift
//
//  Challenge.swift
//  HydroBar
//
//  Défis calmes (spec Santé § 6.1) : six défis d'une semaine, réussis à
//  5 jours sur 7. Pur : la règle d'un jour se juge sur les prises réelles
//  du jour (les journées reprises de la v1 sont ignorées), aux heures de
//  l'horloge. Un jour passé non validé est « missed », affiché neutre :
//  jamais d'échec, jamais de rouge.
//

import Foundation

enum ChallengeID: String, CaseIterable, Codable, Identifiable {
    case wakeGlass, waterFirst, spread, noEveningCatchUp, lessAfternoonCoffee, regularDays

    var id: String { rawValue }
}

enum ChallengeDayState: Equatable {
    /// Validé.
    case done
    /// Aujourd'hui, pas encore validé.
    case open
    /// À venir.
    case future
    /// Jour passé non validé : neutre.
    case missed
}

enum ChallengePhase: Equatable {
    /// Jour 1 à 7 (`dayIndex` 0 à 6).
    case running(dayIndex: Int)
    /// Le lendemain du 7e jour : bilan doux.
    case summary
    /// Au-delà : le défi n'est plus affiché.
    case over
}

struct ChallengeProgress: Equatable {
    let id: ChallengeID
    let start: Date
    let days: [ChallengeDayState]
    let phase: ChallengePhase

    var validated: Int { days.filter { $0 == .done }.count }
    var succeeded: Bool { validated >= Challenge.successDays }

    /// Numéro du jour en cours (1 à 7), `nil` après la semaine.
    var dayNumber: Int? {
        guard case .running(let index) = phase else { return nil }
        return index + 1
    }
}

enum Challenge {
    /// Ce qu'un jour demande : sa plage active et son objectif.
    struct Day: Equatable {
        var startHour: Int
        var endHour: Int
        var goalMl: Double
    }

    static let length = 7
    static let successDays = 5
    /// Duplique `StreakEngine.regularFraction` de la branche ios-gamification.
    /// À la fusion, `regularDays` lira cette constante-là.
    static let regularFraction = 0.5
    static let wakeWindow: TimeInterval = 3_600
    static let eveningHour = 18
    static let eveningShareLimit = 0.4
    static let afternoonHour = 14
    /// Boissons caféinées du catalogue intégré ; les boissons perso ne sont
    /// pas classées en v1.
    static let caffeinatedDrinks: Set<String> = ["coffee", "tea"]
    static let waterDrinks: Set<String> = [DrinkCatalog.waterID, "sparkling"]

    // MARK: - Évaluation

    /// Les 7 jours du défi commencé le jour de `start`, vus à `now`.
    static func evaluate(_ id: ChallengeID, log: IntakeLog, start: Date, now: Date,
                         activeHours: (Date) -> Day, calendar: Calendar) -> [ChallengeDayState] {
        let firstDay = calendar.startOfDay(for: start)
        let today = calendar.startOfDay(for: now)
        return (0..<length).map { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: firstDay), day <= today else { return .future }
            let rules = activeHours(day)
            let window = ActiveWindow.resolved(on: day, startHour: rules.startHour, endHour: rules.endHour, calendar: calendar)
            let events = log.events(on: day, calendar: calendar).filter { !$0.isAggregate }
            let met = isMet(id, events: events, day: day, window: window, goalMl: rules.goalMl, calendar: calendar)
            guard day == today else { return met ? .done : .missed }
            // Une prise plus tardive pourrait encore défaire ces deux règles.
            let settled = !waitsForEndOfDay(id) || now >= window.end
            return met && settled ? .done : .open
        }
    }

    static func waitsForEndOfDay(_ id: ChallengeID) -> Bool {
        id == .noEveningCatchUp || id == .lessAfternoonCoffee
    }

    /// La règle du défi pour les prises réelles d'un jour (`day` : début du jour).
    static func isMet(_ id: ChallengeID, events: [IntakeEvent], day: Date, window: ActiveWindow,
                      goalMl: Double, calendar: Calendar) -> Bool {
        switch id {
        case .wakeGlass:
            let limit = window.start.addingTimeInterval(wakeWindow)
            return events.contains { $0.date >= window.start && $0.date < limit }
        case .waterFirst:
            guard let first = events.min(by: { $0.date < $1.date }) else { return false }
            return waterDrinks.contains(first.drinkID ?? DrinkCatalog.waterID)
        case .spread:
            let third = window.duration / 3
            return (0..<3).allSatisfy { part in
                let from = window.start.addingTimeInterval(third * Double(part))
                let until = from.addingTimeInterval(third)
                return events.contains { $0.date >= from && $0.date < until }
            }
        case .noEveningCatchUp:
            let total = events.totalHydratedMl
            guard total > 0, let evening = ActiveWindow.wallClock(hour: eveningHour, on: day, calendar: calendar) else { return false }
            return events.filter { $0.date >= evening }.totalHydratedMl < total * eveningShareLimit
        case .lessAfternoonCoffee:
            guard !events.isEmpty,
                  let afternoon = ActiveWindow.wallClock(hour: afternoonHour, on: day, calendar: calendar)
            else { return false }
            return !events.contains { $0.date >= afternoon && caffeinatedDrinks.contains($0.drinkID ?? "") }
        case .regularDays:
            return goalMl > 0 && events.totalHydratedMl >= goalMl * regularFraction
        }
    }

    // MARK: - Cycle de vie

    static func phase(start: Date, now: Date, calendar: Calendar) -> ChallengePhase {
        let index = calendar.dateComponents([.day], from: calendar.startOfDay(for: start),
                                            to: calendar.startOfDay(for: now)).day ?? 0
        switch index {
        case ..<length: return .running(dayIndex: max(index, 0))
        case length: return .summary
        default: return .over
        }
    }

    static func progress(of active: ActiveChallenge, log: IntakeLog, now: Date,
                         activeHours: (Date) -> Day, calendar: Calendar) -> ChallengeProgress? {
        guard let start = active.startDate(calendar: calendar) else { return nil }
        return ChallengeProgress(id: active.id, start: start,
                                 days: evaluate(active.id, log: log, start: start, now: now,
                                                activeHours: activeHours, calendar: calendar),
                                 phase: phase(start: start, now: now, calendar: calendar))
    }

    /// La ligne d'historique d'une semaine terminée et réussie ; `nil` sinon.
    /// Un essai abandonné ou en dessous de 5 jours ne laisse rien.
    static func record(for progress: ChallengeProgress, calendar: Calendar) -> ChallengeRecord? {
        if case .running = progress.phase { return nil }
        guard progress.succeeded,
              let last = calendar.date(byAdding: .day, value: length - 1, to: calendar.startOfDay(for: progress.start))
        else { return nil }
        return ChallengeRecord(id: progress.id.rawValue, end: IntakeLog.dayKey(for: last, calendar: calendar),
                               days: progress.validated)
    }
}
```

- [ ] **Step 4: `ChallengeState`**

`src/HydroBar/HydroBarCore/ChallengeState.swift` :

```swift
//
//  ChallengeState.swift
//  HydroBar
//
//  Codage des réglages synchronisés des défis (spec Santé § 6.2) :
//  `challengeActive` = `{"id":…,"start":"yyyy-MM-dd"}` ou vide,
//  `challengeHistory` = tableau de `{"id","end","days"}`, 20 au plus.
//  Dernier écrit gagne, comme les autres réglages.
//

import Foundation

struct ActiveChallenge: Codable, Equatable {
    static let key = "challengeActive"

    let id: ChallengeID
    /// Premier jour, `yyyy-MM-dd` dans le calendrier local.
    let start: String

    init(id: ChallengeID, start: Date, calendar: Calendar) {
        self.id = id
        self.start = IntakeLog.dayKey(for: start, calendar: calendar)
    }

    /// `nil` pour une chaîne vide, illisible, ou un défi inconnu (écrit par
    /// une version plus récente).
    static func decode(_ raw: String) -> ActiveChallenge? {
        guard !raw.isEmpty, let data = raw.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(ActiveChallenge.self, from: data)
    }

    func encoded() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(self)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }

    func startDate(calendar: Calendar) -> Date? {
        DayPlan.date(fromKey: start, calendar: calendar)
    }
}

/// Un défi réussi. L'identifiant reste une chaîne : une ligne venue d'une
/// version plus récente, au défi inconnu ici, n'est pas perdue en réécrivant.
struct ChallengeRecord: Codable, Equatable {
    let id: String
    /// Dernier jour de la semaine, `yyyy-MM-dd`.
    let end: String
    let days: Int
}

enum ChallengeHistory {
    static let key = "challengeHistory"
    static let limit = 20

    static func decode(_ raw: String) -> [ChallengeRecord] {
        guard let data = raw.data(using: .utf8) else { return [] }
        return (try? JSONDecoder().decode([ChallengeRecord].self, from: data)) ?? []
    }

    static func encode(_ records: [ChallengeRecord]) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(records)).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
    }

    /// Ajoute une réussite, sans doublon (même défi, même fin), en gardant
    /// les 20 dernières.
    static func appending(_ record: ChallengeRecord, to records: [ChallengeRecord]) -> [ChallengeRecord] {
        guard !records.contains(where: { $0.id == record.id && $0.end == record.end }) else { return records }
        return Array((records + [record]).suffix(limit))
    }

    static func successCount(of id: ChallengeID, in records: [ChallengeRecord]) -> Int {
        records.filter { $0.id == id.rawValue }.count
    }
}
```

- [ ] **Step 5: Vérifier que tout passe**

Run: TEST puis COUNT
Expected: `TEST SUCCEEDED`, **545** tests (531 + 14).
Run: GUARDS, LINT, LINT_NEW — aucune erreur, aucun avertissement (`isMet` reste sous la complexité 15 ; sinon, sortir chaque règle dans une fonction privée `isWakeGlassMet(…)` etc.).

- [ ] **Step 6: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sante" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/Challenge.swift src/HydroBar/HydroBarCore/ChallengeState.swift \
  src/HydroBar/HydroBarTests/ChallengeTests.swift src/HydroBar/HydroBarTests/ChallengeStateTests.swift
git commit -m "$(cat <<'EOF'
Défis calmes : catalogue, évaluation jour par jour et état synchronisé

Six défis d'une semaine réussis à 5 jours sur 7, jugés sur les prises
réelles à l'heure murale. Un jour manqué reste neutre ; les règles du soir
attendent la fin de la journée. challengeActive et challengeHistory (20
réussites au plus) se codent dans le Core.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Task 3 : Core — réconciliation Santé et programmes de rappels

**Files:**
- Create: `src/HydroBar/HydroBarCore/HealthReconciler.swift`
- Create: `src/HydroBar/HydroBarCore/ReminderPlanner+Programs.swift`
- Modify: `src/HydroBar/HydroBarCore/ReminderSchedule.swift` (réécrit en entier ci-dessous)
- Modify: `src/HydroBar/HydroBarCore/ReminderContent.swift` (après `lastCallBody`)
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (2 clés)
- Test: `src/HydroBar/HydroBarTests/HealthReconcilerTests.swift`, `src/HydroBar/HydroBarTests/ReminderProgramsTests.swift`

**Interfaces:**
- Consumes: `IntakeLog.events`, `IntakeEvent.hydratedMl/isAggregate/restoredAt/drinkID`, `ReminderPlanner.Context` (`now`, `goalReachedToday`, `notBefore`, `calendar`, `rules(on:)`), `ReminderPlanner.upcoming(_:limit:)`, `ReminderContent.lastCallDate/lastCallBody/message`.
- Produces:
  - `enum HealthReconciler { struct Sample: Equatable { id: UUID; version: Int; date: Date; ml: Double; drinkID: String? }; struct Diff: Equatable { toWrite: [Sample]; toDelete: [UUID]; unchanged: Int }; static let batchSize = 100; static func version(of: IntakeEvent) -> Int; static func wanted(from: IntakeLog, since: Date) -> [Sample]; static func diff(wanted: [Sample], written: [String: Int]) -> Diff; static func batches<Element>(_: [Element]) -> [[Element]]; static func decodeRegistry(_: String?) -> [String: Int]; static func encodeRegistry(_: [String: Int]) -> String }`
  - `struct ReminderPrograms: Equatable { static let wakeKey = "programWake"; static let bedtimeKey = "programBedtime"; static let bedtimeLeadKey = "programBedtimeLeadMinutes"; static let leadChoices = [30, 45, 60]; static let defaultLead = 45; var wake = false; var bedtime = false; var bedtimeLeadMinutes = 45; var lead: TimeInterval; static func load(from: UserDefaults) -> ReminderPrograms }`
  - `extension ReminderPlanner { static func wakeDate(_: Context, firstIntakeToday: Date?) -> Date?; static func bedtimeDate(_: Context, lead: TimeInterval) -> Date? }`
  - `PlannedReminder.Kind` gagne `.wake` et `.bedtime` ; `ReminderSchedule.wakeIdentifier = "HYDRATION_REMINDER_WAKE"`, `ReminderSchedule.bedtimeIdentifier = "HYDRATION_REMINDER_BEDTIME"`, `ReminderSchedule.bedtimeWindow = 3_600` ; `ReminderSchedule.Input` gagne `var programs = ReminderPrograms()` et `var firstIntakeToday: Date?` (en fin de struct : les appels existants compilent toujours).
  - `ReminderContent.wakeBody: String`, `ReminderContent.bedtimeBody: String`.

- [ ] **Step 1: Écrire les tests qui échouent**

`src/HydroBar/HydroBarTests/HealthReconcilerTests.swift` :

```swift
//
//  HealthReconcilerTests.swift
//  HydroBarTests
//
//  Voulu contre écrit (spec Santé § 3.3) : à écrire, à supprimer, version
//  changée, date d'activation, lots.
//

import Testing
import Foundation
@testable import HydroBar

private let activation = Date(timeIntervalSince1970: 1_790_000_000)

private func drink(_ offset: TimeInterval, _ ml: Double = 250, id: UUID = UUID(), factor: Double? = nil,
                   restoredAt: Date? = nil, aggregate: Bool = false) -> IntakeEvent {
    IntakeEvent(id: id, date: activation.addingTimeInterval(offset), amountMl: ml, isAggregate: aggregate,
                factor: factor, restoredAt: restoredAt)
}

@Test func healthReconcilerWritesWhatIsMissing() {
    let first = drink(60)
    let second = drink(120)
    let wanted = HealthReconciler.wanted(from: IntakeLog(events: [first, second]), since: activation)
    let diff = HealthReconciler.diff(wanted: wanted, written: [first.id.uuidString: 1])
    #expect(diff.toWrite.map(\.id) == [second.id])
    #expect(diff.toDelete.isEmpty)
    #expect(diff.unchanged == 1)
}

@Test func healthReconcilerDeletesWhatIsNoLongerWanted() {
    let kept = drink(60)
    let removed = UUID()
    let wanted = HealthReconciler.wanted(from: IntakeLog(events: [kept]), since: activation)
    let diff = HealthReconciler.diff(wanted: wanted, written: [kept.id.uuidString: 1, removed.uuidString: 1, "pas-un-uuid": 1])
    #expect(diff.toDelete == [removed])
    #expect(diff.toWrite.isEmpty)
}

@Test func healthReconcilerRewritesARestoredDrink() {
    let id = UUID()
    let restored = drink(60, id: id, restoredAt: activation.addingTimeInterval(3_600))
    #expect(HealthReconciler.version(of: drink(60, id: id)) == 1)
    #expect(HealthReconciler.version(of: restored) > 1)
    let wanted = HealthReconciler.wanted(from: IntakeLog(events: [restored]), since: activation)
    #expect(HealthReconciler.diff(wanted: wanted, written: [id.uuidString: 1]).toWrite.map(\.id) == [id])
    let current = HealthReconciler.version(of: restored)
    #expect(HealthReconciler.diff(wanted: wanted, written: [id.uuidString: current]).toWrite.isEmpty)
}

@Test func healthReconcilerStartsAtActivationAndSkipsEmptyParts() {
    let before = drink(-60)
    let zero = drink(60, 250, factor: 0)
    let aggregate = drink(90, 1_500, aggregate: true)
    let coffee = drink(120, 250, factor: 0.8)
    let wanted = HealthReconciler.wanted(from: IntakeLog(events: [before, zero, aggregate, coffee]), since: activation)
    #expect(wanted.map(\.id) == [coffee.id])
    #expect(wanted.first?.ml == 200)
}

@Test func healthReconcilerSplitsIntoBatchesOfAHundred() {
    #expect(HealthReconciler.batches(Array(0..<250)).map(\.count) == [100, 100, 50])
    #expect(HealthReconciler.batches([Int]()).isEmpty)
    let registry = ["A": 1, "B": 2]
    #expect(HealthReconciler.decodeRegistry(HealthReconciler.encodeRegistry(registry)) == registry)
    #expect(HealthReconciler.decodeRegistry(nil).isEmpty)
}
```

`src/HydroBar/HydroBarTests/ReminderProgramsTests.swift` :

```swift
//
//  ReminderProgramsTests.swift
//  HydroBarTests
//
//  Programmes « Au réveil » et « Avant de dormir » (spec Santé § 5.1, 5.2)
//  dans le planificateur et le plan des rappels.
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

private func freshDefaults() -> UserDefaults {
    let name = "HydroBarTests.programs.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

private func context(now: Date, goalReached: Bool = false, notBefore: Date? = nil,
                     rules: ((Date) -> DayRules)? = nil) -> ReminderPlanner.Context {
    ReminderPlanner.Context(now: now, lastDrink: now, intervalMinutes: 60, activeStartHour: 8, activeEndHour: 22,
                            goalReachedToday: goalReached, behindPace: false, notBefore: notBefore,
                            calendar: paris, dayRules: rules)
}

private func input(now: Date, programs: ReminderPrograms) -> ReminderSchedule.Input {
    ReminderSchedule.Input(context: context(now: now),
                           day: ReminderContent.Day(currentMl: 500, targetMl: 2_000, startHour: 8, endHour: 22),
                           lastCallEnabled: true, remindersEnabledToday: true, snoozedUntil: nil,
                           maxPlanned: 24, programs: programs)
}

private let format: (Double) -> String = { "\(Int($0)) ml" }

private func isRegular(_ reminder: PlannedReminder) -> Bool {
    if case .regular = reminder.kind { return true }
    return false
}

@Test func programWakeFallsAtTheStartOfActiveHours() {
    #expect(ReminderPlanner.wakeDate(context(now: at(6)), firstIntakeToday: nil) == at(8))
    // Après 8 h : le réveil de demain.
    #expect(ReminderPlanner.wakeDate(context(now: at(9)), firstIntakeToday: nil) == at(8, day: 15))
}

@Test func programWakeIsSkippedAfterAnEarlyDrink() {
    #expect(ReminderPlanner.wakeDate(context(now: at(7)), firstIntakeToday: at(6, 30)) == at(8, day: 15))
}

@Test func programWakeSkipsDaysWithoutReminders() {
    // Le 15 est un jour off sans rappels : on passe au 16.
    let rules: (Date) -> DayRules = { date in
        let off = paris.component(.day, from: date) == 15
        return DayRules(kind: off ? .off : .work, startHour: 8, endHour: 22, intervalMinutes: 60, remindersEnabled: !off)
    }
    #expect(ReminderPlanner.wakeDate(context(now: at(9), rules: rules), firstIntakeToday: nil) == at(8, day: 16))
}

@Test func programWakeWaitsForTheSnooze() {
    // En pause jusqu'à 8 h 30 : le réveil de 8 h est sauté, pas décalé.
    #expect(ReminderPlanner.wakeDate(context(now: at(7), notBefore: at(8, 30)), firstIntakeToday: nil) == at(8, day: 15))
}

@Test func programBedtimeComesLeadMinutesBeforeTheEnd() {
    #expect(ReminderPlanner.bedtimeDate(context(now: at(12)), lead: 45 * 60) == at(21, 15))
    #expect(ReminderPlanner.bedtimeDate(context(now: at(21, 30)), lead: 45 * 60) == nil)
    #expect(ReminderPrograms(bedtime: true, bedtimeLeadMinutes: 30).lead == 30 * 60)
    // Une valeur hors des choix (30, 45, 60) revient à 45 min.
    #expect(ReminderPrograms(bedtime: true, bedtimeLeadMinutes: 50).lead == 45 * 60)
}

@Test func programBedtimeNotWhenTheGoalIsReached() {
    #expect(ReminderPlanner.bedtimeDate(context(now: at(12), goalReached: true), lead: 45 * 60) == nil)
}

@Test func programBedtimeReplacesTheLastRemindersAndTheLastCall() {
    let plan = ReminderSchedule.plan(input(now: at(12), programs: ReminderPrograms(bedtime: true)), format: format)
    let bedtime = plan.first { $0.kind == .bedtime }
    #expect(bedtime?.date == at(21, 15))
    #expect(bedtime?.identifier == "HYDRATION_REMINDER_BEDTIME")
    #expect(bedtime?.playsSound == true)
    #expect(!plan.contains { $0.kind == .lastCall })
    // Rappels d'aujourd'hui toutes les heures depuis midi ; celui de 21 h tombe dans l'heure avant 21 h 15.
    let today = plan.filter { isRegular($0) && paris.isDate($0.date, inSameDayAs: at(12)) }.map(\.date)
    #expect(today == (13...20).map { at($0) })
}

@Test func programWakeJoinsThePlanWithoutDoubling() {
    let off = ReminderSchedule.plan(input(now: at(12), programs: ReminderPrograms()), format: format)
    #expect(off.contains { $0.kind == .lastCall && $0.date == at(21) })
    #expect(!off.contains { $0.kind == .wake || $0.kind == .bedtime })
    #expect(off.contains { isRegular($0) && $0.date == at(8, day: 15) })
    let wake = ReminderSchedule.plan(input(now: at(12), programs: ReminderPrograms(wake: true)), format: format)
    #expect(wake.first { $0.kind == .wake }?.date == at(8, day: 15))
    #expect(wake.first { $0.kind == .wake }?.identifier == "HYDRATION_REMINDER_WAKE")
    // Le rappel ordinaire de 8 h le 15 laisse la place au réveil.
    #expect(!wake.contains { isRegular($0) && $0.date == at(8, day: 15) })
}

@Test func programSettingsLoadWithDefaults() {
    let defaults = freshDefaults()
    #expect(ReminderPrograms.load(from: defaults) == ReminderPrograms())
    #expect(ReminderPrograms().bedtimeLeadMinutes == 45)
    defaults.set(true, forKey: "programWake")
    defaults.set(true, forKey: "programBedtime")
    defaults.set(60, forKey: "programBedtimeLeadMinutes")
    #expect(ReminderPrograms.load(from: defaults) == ReminderPrograms(wake: true, bedtime: true, bedtimeLeadMinutes: 60))
}
```

- [ ] **Step 2: Vérifier qu'ils échouent**

Run: TEST
Expected: FAIL à la compilation (`cannot find 'HealthReconciler' in scope`, `ReminderPrograms`, `type 'PlannedReminder.Kind' has no member 'bedtime'`).

- [ ] **Step 3: `HealthReconciler`**

`src/HydroBar/HydroBarCore/HealthReconciler.swift` :

```swift
//
//  HealthReconciler.swift
//  HydroBar
//
//  Santé (spec § 3.3) : on compare ce qui devrait être dans Santé (les
//  prises non supprimées depuis l'activation) à ce que HydroBar y a écrit
//  (registre local UUID → version), au lieu de suivre chaque événement.
//  Pur : l'écriture (HealthKit) est dans HydroBariOS/HealthWriter.
//

import Foundation

enum HealthReconciler {
    struct Sample: Equatable {
        let id: UUID
        let version: Int
        let date: Date
        /// Part comptée, en ml.
        let ml: Double
        let drinkID: String?
    }

    struct Diff: Equatable {
        var toWrite: [Sample]
        var toDelete: [UUID]
        var unchanged: Int
    }

    static let batchSize = 100

    /// Version d'une prise. Une prise ne change ni de quantité ni de date ni
    /// de boisson : seule une restauration la fait renaître, avec un
    /// `restoredAt` plus récent. Santé ne remplace un échantillon de même
    /// identifiant de synchro que par une version **plus grande** : la
    /// version suit donc `restoredAt`, toujours croissante.
    static func version(of event: IntakeEvent) -> Int {
        1 + (event.restoredAt.map { Int($0.timeIntervalSince1970.rounded(.down)) } ?? 0)
    }

    /// Les prises à refléter dans Santé : réelles, datées de l'activation ou
    /// après, avec une part comptée.
    static func wanted(from log: IntakeLog, since activation: Date) -> [Sample] {
        log.events.compactMap { event in
            guard !event.isAggregate, event.date >= activation, event.hydratedMl > 0 else { return nil }
            return Sample(id: event.id, version: version(of: event), date: event.date,
                          ml: event.hydratedMl, drinkID: event.drinkID)
        }
    }

    static func diff(wanted: [Sample], written: [String: Int]) -> Diff {
        var toWrite: [Sample] = []
        var unchanged = 0
        for sample in wanted {
            if let version = written[sample.id.uuidString], version >= sample.version {
                unchanged += 1
            } else {
                toWrite.append(sample)
            }
        }
        let wantedIDs = Set(wanted.map(\.id.uuidString))
        let toDelete = written.keys.filter { !wantedIDs.contains($0) }.sorted().compactMap(UUID.init(uuidString:))
        return Diff(toWrite: toWrite, toDelete: toDelete, unchanged: unchanged)
    }

    static func batches<Element>(_ items: [Element]) -> [[Element]] {
        stride(from: 0, to: items.count, by: batchSize).map { Array(items[$0..<min($0 + batchSize, items.count)]) }
    }

    static func decodeRegistry(_ raw: String?) -> [String: Int] {
        guard let data = raw?.data(using: .utf8) else { return [:] }
        return (try? JSONDecoder().decode([String: Int].self, from: data)) ?? [:]
    }

    static func encodeRegistry(_ registry: [String: Int]) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(registry)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
    }
}
```

- [ ] **Step 4: `ReminderPrograms` et dates des programmes**

`src/HydroBar/HydroBarCore/ReminderPlanner+Programs.swift` :

```swift
//
//  ReminderPlanner+Programs.swift
//  HydroBar
//
//  Programmes de rappels (spec Santé § 5) : « Au réveil » au début des
//  heures actives, « Avant de dormir » N minutes avant leur fin. Ce sont des
//  rappels : ils suivent les jours sans rappels, la pause et l'objectif
//  atteint, comme les autres. Réglages synchronisés, éteints par défaut.
//

import Foundation

struct ReminderPrograms: Equatable {
    static let wakeKey = "programWake"
    static let bedtimeKey = "programBedtime"
    static let bedtimeLeadKey = "programBedtimeLeadMinutes"
    static let leadChoices = [30, 45, 60]
    static let defaultLead = 45

    var wake = false
    var bedtime = false
    var bedtimeLeadMinutes = ReminderPrograms.defaultLead

    /// L'avance du coucher ; une valeur hors des choix revient à 45 min.
    var lead: TimeInterval {
        TimeInterval((Self.leadChoices.contains(bedtimeLeadMinutes) ? bedtimeLeadMinutes : Self.defaultLead) * 60)
    }

    static func load(from defaults: UserDefaults) -> ReminderPrograms {
        ReminderPrograms(wake: defaults.bool(forKey: wakeKey),
                         bedtime: defaults.bool(forKey: bedtimeKey),
                         bedtimeLeadMinutes: (defaults.object(forKey: bedtimeLeadKey) as? Int) ?? defaultLead)
    }
}

extension ReminderPlanner {
    /// Jours examinés pour le prochain réveil (une semaine de jours off, plus un).
    static let programLookahead = 8

    /// Le prochain « Au réveil » : début des heures actives du premier jour
    /// qui a des rappels, après `now`. Sauté aujourd'hui si une prise existe
    /// déjà ou si l'objectif est atteint ; sauté (pas décalé) si une pause
    /// le couvre.
    static func wakeDate(_ context: Context, firstIntakeToday: Date?) -> Date? {
        let calendar = context.calendar
        let today = calendar.startOfDay(for: context.now)
        for offset in 0..<programLookahead {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { return nil }
            let rules = context.rules(on: day)
            guard rules.remindersEnabled, (0..<24).contains(rules.startHour), rules.startHour < rules.endHour,
                  let start = calendar.date(byAdding: .hour, value: rules.startHour, to: day),
                  start > context.now
            else { continue }
            // `start > now` : une prise d'aujourd'hui est forcément avant lui.
            if offset == 0, context.goalReachedToday || firstIntakeToday != nil { continue }
            if let notBefore = context.notBefore, start < notBefore { continue }
            return start
        }
        return nil
    }

    /// « Avant de dormir » aujourd'hui, `lead` avant la fin des heures
    /// actives ; `nil` si l'objectif est atteint, si l'heure est passée ou
    /// si la journée n'a pas de rappels.
    static func bedtimeDate(_ context: Context, lead: TimeInterval) -> Date? {
        let calendar = context.calendar
        let today = calendar.startOfDay(for: context.now)
        let rules = context.rules(on: today)
        guard rules.remindersEnabled, !context.goalReachedToday,
              (0..<24).contains(rules.startHour), (1...24).contains(rules.endHour), rules.startHour < rules.endHour,
              let start = calendar.date(byAdding: .hour, value: rules.startHour, to: today),
              let end = calendar.date(byAdding: .hour, value: rules.endHour, to: today)
        else { return nil }
        let date = end.addingTimeInterval(-lead)
        guard date > context.now, date > start, context.notBefore.map({ date >= $0 }) ?? true else { return nil }
        return date
    }
}
```

- [ ] **Step 5: intégrer les programmes au plan des rappels**

Remplacer tout le contenu de `src/HydroBar/HydroBarCore/ReminderSchedule.swift` par :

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
        /// Programme « Au réveil » (spec Santé § 5.1).
        case wake
        /// Programme « Avant de dormir » (spec Santé § 5.2).
        case bedtime
    }

    let kind: Kind
    let date: Date
    let body: String
    /// Seulement quand le rappel compte (retard, dernier appel, programmes) ;
    /// dans les temps, il s'affiche sans bruit.
    let playsSound: Bool

    var identifier: String {
        switch kind {
        case .regular(let index): return "\(ReminderSchedule.identifierPrefix)_\(index)"
        case .lastCall: return ReminderSchedule.lastCallIdentifier
        case .wake: return ReminderSchedule.wakeIdentifier
        case .bedtime: return ReminderSchedule.bedtimeIdentifier
        }
    }
}

enum ReminderSchedule {

    static let identifierPrefix = "HYDRATION_REMINDER"
    static let lastCallIdentifier = "LAST_CALL"
    static let wakeIdentifier = "\(identifierPrefix)_WAKE"
    static let bedtimeIdentifier = "\(identifierPrefix)_BEDTIME"
    static let maxPlanned = 6
    /// Pas deux notifications à quelques minutes d'écart.
    static let lastCallSpacing: TimeInterval = 20 * 60
    /// « Avant de dormir » remplace les rappels ordinaires de l'heure qui le précède.
    static let bedtimeWindow: TimeInterval = 3_600

    struct Input {
        var context: ReminderPlanner.Context
        var day: ReminderContent.Day
        var lastCallEnabled: Bool
        /// Les rappels sont-ils actifs aujourd'hui (jour off sans rappels) ?
        var remindersEnabledToday: Bool
        var snoozedUntil: Date?
        /// Nombre maximal de rappels ordinaires programmés d'un coup. Six sur
        /// Mac, où le minuteur reprogramme au fil de la journée ; davantage
        /// sur iPhone, où l'app suspendue ne reprogramme rien.
        var maxPlanned: Int = ReminderSchedule.maxPlanned
        /// Programmes « Au réveil » et « Avant de dormir ».
        var programs = ReminderPrograms()
        /// Première prise réelle d'aujourd'hui : le réveil est alors sauté.
        var firstIntakeToday: Date?
    }

    /// Rappels réguliers, puis réveil, dernier appel et coucher s'il y en a.
    static func plan(_ input: Input, format: (Double) -> String) -> [PlannedReminder] {
        let now = input.context.now
        let calendar = input.context.calendar
        var dates = ReminderPlanner.upcoming(input.context, limit: input.maxPlanned)

        var bedtime: Date?
        if input.programs.bedtime, input.remindersEnabledToday,
           let date = ReminderPlanner.bedtimeDate(input.context, lead: input.programs.lead) {
            bedtime = date
            // Il remplace le dernier rappel ordinaire s'il tombe dans l'heure
            // avant lui, et tout ce qui suivrait ce soir.
            dates.removeAll { calendar.isDate($0, inSameDayAs: date) && $0 >= date.addingTimeInterval(-bedtimeWindow) }
        }

        // Le coucher tient lieu de dernier appel : un seul message du soir,
        // qui ne demande jamais de quantité.
        var lastCall: Date?
        if bedtime == nil, input.lastCallEnabled, input.remindersEnabledToday,
           let date = ReminderContent.lastCallDate(now: now, day: input.day, calendar: calendar),
           input.snoozedUntil.map({ date > $0 }) ?? true {
            lastCall = date
            dates.removeAll { abs($0.timeIntervalSince(date)) < lastCallSpacing }
        }

        var wake: Date?
        if input.programs.wake,
           let date = ReminderPlanner.wakeDate(input.context, firstIntakeToday: input.firstIntakeToday) {
            wake = date
            dates.removeAll { abs($0.timeIntervalSince(date)) < lastCallSpacing }
        }

        var planned = dates.enumerated().map { index, date in
            let message = ReminderContent.message(at: date, now: now, day: input.day,
                                                  calendar: calendar, format: format)
            return PlannedReminder(kind: .regular(index: index), date: date,
                                   body: message.body, playsSound: message.isBehind)
        }
        if let wake {
            planned.append(PlannedReminder(kind: .wake, date: wake, body: ReminderContent.wakeBody, playsSound: true))
        }
        if let lastCall {
            planned.append(PlannedReminder(kind: .lastCall, date: lastCall,
                                           body: ReminderContent.lastCallBody(day: input.day, format: format),
                                           playsSound: true))
        }
        if let bedtime {
            planned.append(PlannedReminder(kind: .bedtime, date: bedtime, body: ReminderContent.bedtimeBody, playsSound: true))
        }
        return planned
    }
}
```

Dans `src/HydroBar/HydroBarCore/ReminderContent.swift`, juste après la fonction `lastCallBody(day:format:)`, ajouter :

```swift

    // MARK: Programmes

    /// « Au réveil » : un verre, jamais une quantité.
    static var wakeBody: String {
        String(localized: "A glass of water to start the day.", comment: "Wake-up program reminder")
    }

    /// « Avant de dormir » : un verre, pas un rattrapage.
    static var bedtimeBody: String {
        String(localized: "One last glass before bed.", comment: "Bedtime program reminder; never asks for an amount")
    }
```

- [ ] **Step 6: chaînes**

`build/strings-t3.json` :

```json
[
  {"key": "A glass of water to start the day.", "comment": "Wake-up program reminder",
   "de": "Ein Glas Wasser für den Start in den Tag.", "es": "Un vaso de agua para empezar el día.",
   "fr": "Un verre d'eau pour commencer la journée.", "it": "Un bicchiere d'acqua per iniziare la giornata.",
   "ja": "一日の始まりに、水を一杯。", "nl": "Een glas water om de dag te beginnen.",
   "pt": "Um copo de água para começar o dia.", "zh-Hans": "用一杯水开启新的一天。"},
  {"key": "One last glass before bed.", "comment": "Bedtime program reminder; never asks for an amount",
   "de": "Ein letztes Glas vor dem Schlafengehen.", "es": "Un último vaso antes de dormir.",
   "fr": "Un dernier verre avant de dormir.", "it": "Un ultimo bicchiere prima di dormire.",
   "ja": "寝る前に、最後の一杯を。", "nl": "Nog één glas voor het slapengaan.",
   "pt": "Um último copo antes de dormir.", "zh-Hans": "睡前再喝最后一杯。"}
]
```

Run: ADD_STRINGS avec `build/strings-t3.json`, puis STRINGS.

- [ ] **Step 7: Vérifier que tout passe**

Run: TEST puis COUNT
Expected: `TEST SUCCEEDED`, **559** tests (545 + 14). `ReminderScheduleTests` et `ReminderPlannerTests` restent verts sans modification (programmes éteints par défaut).
Run: GUARDS, LINT, LINT_NEW — aucune erreur, aucun avertissement (si `plan` dépasse la complexité cyclomatique 15 ou 50 lignes, sortir le bloc « coucher » dans `private static func bedtime(_ input: Input, dates: inout [Date]) -> Date?`).

- [ ] **Step 8: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sante" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/HealthReconciler.swift src/HydroBar/HydroBarCore/ReminderPlanner+Programs.swift \
  src/HydroBar/HydroBarCore/ReminderSchedule.swift src/HydroBar/HydroBarCore/ReminderContent.swift \
  src/HydroBar/HydroBarShared/Localizable.xcstrings \
  src/HydroBar/HydroBarTests/HealthReconcilerTests.swift src/HydroBar/HydroBarTests/ReminderProgramsTests.swift
git commit -m "$(cat <<'EOF'
Santé : réconciliation voulu/écrit et programmes Au réveil et Avant de dormir

HealthReconciler compare les prises depuis l'activation au registre local
(version qui suit restoredAt, lots de 100). Le plan des rappels intègre le
réveil (sauté après une première prise) et le coucher, qui remplace le
dernier appel et les rappels de l'heure qui le précède.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Task 4 : Shared — six réglages synchronisés, bonus dans l'objectif, programmes dans les rappels, défis du manager

**Files:**
- Modify: `src/HydroBar/HydroBarCore/SyncedSettings.swift` (registre, `directKeys`)
- Modify: `src/HydroBar/HydroBarShared/SyncedSettingsStorage.swift` (entrées directes)
- Modify: `src/HydroBar/HydroBarShared/HydrationManager+Days.swift` (`scheduledGoal`, `plannedGoal`)
- Modify: `src/HydroBar/HydroBarShared/HydrationManager+Notifications.swift` (`scheduleNotifications`, `removePendingReminders`)
- Create: `src/HydroBar/HydroBarShared/HydrationManager+GoalBonus.swift`
- Create: `src/HydroBar/HydroBarShared/HydrationManager+Programs.swift`
- Create: `src/HydroBar/HydroBarShared/HydrationManager+Challenges.swift`
- Modify (tests existants, seule exception de ce plan) : `src/HydroBar/HydroBarTests/SyncedSettingsTests.swift` (compte 18 → 24), `src/HydroBar/HydroBarTests/SyncReceptionTests.swift` (six valeurs reçues de plus)
- Test: `src/HydroBar/HydroBarTests/SanteSyncTests.swift`

**Interfaces:**
- Consumes: Tasks 1 à 3 (`GoalBonusState`, `GoalBonusDecisions`, `UsageReasonGate`, `ActiveWindow`, `DeviceOnlyKeys`, `ReminderPrograms`, `ActiveChallenge`, `ChallengeHistory`, `ChallengeRecord`, `Challenge.progress/record`) ; manager : `dayRules(on:)`, `clampedGoal(_:)`, `goalDidChange()`, `isLogReadOnly`, `log`, `objectWillChange`.
- Produces (extensions de `HydrationManager`, utilisées par les Tasks 5 à 8) :
  - `SyncedSettings.directKeys: Set<String>`
  - `func scheduledGoal(on: Date) -> Double` (objectif prévu sans bonus) ; `plannedGoal(on:)` = `scheduledGoal` + bonus du jour.
  - `var goalBonusRaw: String`, `func goalBonusMl(on: Date) -> Double`, `var todayGoalBonusMl: Double`, `var isMedicalProfile: Bool`, `func todayActiveWindow(_ now: Date = Date()) -> ActiveWindow`, `func goalBonusDecisions(now: Date = Date()) -> GoalBonusDecisions`, `func acceptGoalBonus(key: String, amountMl: Double, now: Date = Date())`, `func dismissGoalBonus(key: String, now: Date = Date())`, `func removeTodayGoalBonus(now: Date = Date())`
  - `var reminderPrograms: ReminderPrograms`, `func setWakeProgram(_: Bool)`, `func setBedtimeProgram(_: Bool)`, `func setBedtimeLead(minutes: Int)`, `var workoutProgramEnabled: Bool { get set }`, `func firstIntakeToday(now: Date) -> Date?`
  - `var activeChallenge: ActiveChallenge?`, `var challengeHistory: [ChallengeRecord]`, `func challengeDay(on: Date) -> Challenge.Day`, `func challengeProgress(now: Date = Date()) -> ChallengeProgress?`, `func isChallengeRunning(now: Date = Date()) -> Bool`, `func startChallenge(_: ChallengeID, now: Date = Date())`, `func abandonChallenge()`, `func closeChallengeSummary(now: Date = Date())`, `func recordFinishedChallenge(now: Date = Date())`, `func challengeSuccessCount(_: ChallengeID) -> Int`, `var showsChallengeSuggestion: Bool { get set }`

- [ ] **Step 1: Écrire le test qui échoue et adapter les deux tests du registre**

`src/HydroBar/HydroBarTests/SanteSyncTests.swift` :

```swift
//
//  SanteSyncTests.swift
//  HydroBarTests
//
//  Les six réglages synchronisés du sous-projet Santé, et l'absence de toute
//  donnée de Santé ou de météo dans la synchro (spec Santé § 3.4, 4.3, 5, 6.2).
//

import Testing
import Foundation
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)

private func freshDefaults() -> UserDefaults {
    let name = "HydroBarTests.santeSync.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

@Test func santeSyncAddsTheSixSharedKeys() {
    let added: [String: SyncedSettings.ValueType] = [
        "goalBonus": .string, "programWake": .bool, "programBedtime": .bool,
        "programBedtimeLeadMinutes": .int, "challengeActive": .string, "challengeHistory": .string,
    ]
    for (key, type) in added {
        #expect(SyncedSettings.registry[key] == type, "\(key)")
    }
    #expect(SyncedSettings.directKeys == Set(added.keys))
    #expect(SyncedSettings.keys.count == 24)
}

@Test func santeSyncCarriesNoHealthNorWeatherKey() {
    #expect(SyncedSettings.keys.isDisjoint(with: DeviceOnlyKeys.all))
    let forbidden = ["health", "workout", "weather", "heat", "temperature", "celsius", "location"]
    for key in SyncedSettings.keys {
        let lowered = key.lowercased()
        #expect(!forbidden.contains { lowered.contains($0) }, "\(key)")
    }
}

@Test func santeSyncDirectKeysAreReadWithoutAProperty() {
    let defaults = freshDefaults()
    let direct = SyncedStorage.entries(for: HydrationManager.self).filter { SyncedSettings.directKeys.contains($0.key) }
    #expect(Set(direct.map(\.key)) == SyncedSettings.directKeys)
    defaults.set("x", forKey: GoalBonusState.key)
    // Lues à la demande dans UserDefaults : rien à recharger.
    for entry in direct {
        #expect(!entry.reload(HydrationManager.shared, defaults), "\(entry.key)")
    }
}

@Test @MainActor func santeSyncNewKeysTravelAsJSON() throws {
    let source = freshDefaults()
    let bonus = GoalBonusState(day: "2026-12-14", ml: 400).encoded()
    source.set(bonus, forKey: GoalBonusState.key)
    source.set(60, forKey: ReminderPrograms.bedtimeLeadKey)
    source.set(true, forKey: ReminderPrograms.wakeKey)
    let bonusJSON = try #require(SyncedSettings.json(forKey: GoalBonusState.key, in: source))
    #expect(SyncedSettings.json(forKey: ReminderPrograms.bedtimeLeadKey, in: source) == "60")
    #expect(SyncedSettings.json(forKey: ReminderPrograms.wakeKey, in: source) == "true")

    let target = freshDefaults()
    let settings = SettingsSyncStore(defaults: target, now: { t0 })
    settings.startObserving()
    #expect(settings.applyRemote(.init(key: GoalBonusState.key, json: bonusJSON, modifiedAt: t0)))
    #expect(settings.applyRemote(.init(key: ReminderPrograms.bedtimeLeadKey, json: "60", modifiedAt: t0)))
    #expect(target.string(forKey: GoalBonusState.key) == bonus)
    #expect(ReminderPrograms.load(from: target).bedtimeLeadMinutes == 60)
}
```

Dans `src/HydroBar/HydroBarTests/SyncedSettingsTests.swift`, fonction `theRegistryHoldsTheSharedSettingsOnly`, remplacer `#expect(SyncedSettings.keys.count == 18)` par :

```swift
    #expect(SyncedSettings.keys.count == 24)
```

Dans `src/HydroBar/HydroBarTests/SyncReceptionTests.swift`, fonction `everyReceivedSettingReachesItsPropertyWithItsValue` :
- remplacer la dernière ligne du dictionnaire `received` (`"weeklySummaryEnabled": "false", "hiddenDrinks": "\"h1\"",`) par :

```swift
        "weeklySummaryEnabled": "false", "hiddenDrinks": "\"h1\"",
        "goalBonus": "\"g1\"", "programWake": "true", "programBedtime": "true",
        "programBedtimeLeadMinutes": "30", "challengeActive": "\"a1\"", "challengeHistory": "\"c1\"",
```

- et, après la dernière assertion `#expect(model.hiddenDrinksRaw == "h1")`, ajouter :

```swift
    // Les six réglages du sous-projet Santé n'ont pas de propriété : lus dans UserDefaults.
    #expect(defaults.string(forKey: "goalBonus") == "g1")
    #expect(defaults.bool(forKey: "programWake"))
    #expect(defaults.bool(forKey: "programBedtime"))
    #expect(defaults.integer(forKey: "programBedtimeLeadMinutes") == 30)
    #expect(defaults.string(forKey: "challengeActive") == "a1")
    #expect(defaults.string(forKey: "challengeHistory") == "c1")
```

- [ ] **Step 2: Vérifier qu'ils échouent**

Run: TEST
Expected: FAIL à la compilation (`type 'SyncedSettings' has no member 'directKeys'`).

- [ ] **Step 3: registre et entrées directes**

Dans `src/HydroBar/HydroBarCore/SyncedSettings.swift`, remplacer le commentaire et la fin du registre :

```swift
    /// Les 18 réglages partagés par l'iPhone et le Mac (spec § 6.2). Les
    /// réglages de la gamification arriveront avec la fusion de sa branche.
```

par :

```swift
    /// Les 24 réglages partagés par l'iPhone et le Mac (spec § 6.2, et spec
    /// Santé pour les six derniers). Les réglages de la gamification
    /// arriveront avec la fusion de sa branche. Rien de ce qui vient de Santé
    /// ou de la météo n'y entre (`DeviceOnlyKeys`).
```

et

```swift
        // Boissons
        "hiddenDrinks": .string,
    ]
```

par :

```swift
        // Boissons
        "hiddenDrinks": .string,
        // Objectif adaptatif : seul le bonus accepté du jour (spec Santé § 4.3)
        "goalBonus": .string,
        // Programmes (spec Santé § 5)
        "programWake": .bool,
        "programBedtime": .bool,
        "programBedtimeLeadMinutes": .int,
        // Défis (spec Santé § 6.2)
        "challengeActive": .string,
        "challengeHistory": .string,
    ]

    /// Réglages sans `@AppStorage` : les extensions du manager les lisent et
    /// les écrivent directement dans `UserDefaults.standard` (le manager n'est
    /// pas modifié). Une réception n'a rien à recharger.
    static let directKeys: Set<String> = [
        "goalBonus", "programWake", "programBedtime", "programBedtimeLeadMinutes", "challengeActive", "challengeHistory",
    ]
```

Dans `src/HydroBar/HydroBarShared/SyncedSettingsStorage.swift`, fonction `entries(for:)`, remplacer :

```swift
            entry("hiddenDrinks", \Root.hiddenDrinksRaw),
        ]
    }
```

par :

```swift
            entry("hiddenDrinks", \Root.hiddenDrinksRaw),
        ] + SyncedSettings.directKeys.sorted().map { key in
            // Lus à la demande (`SyncedSettings.directKeys`) : rien à recharger.
            Entry<Root>(key: key) { _, _ in false }
        }
    }
```

- [ ] **Step 4: le bonus dans l'objectif du jour**

Dans `src/HydroBar/HydroBarShared/HydrationManager+Days.swift`, remplacer :

```swift
    /// Objectif prévu pour une journée : celui des jours off s'il est fixé,
    /// sinon l'objectif du jour de la semaine, sinon l'objectif par défaut.
    func plannedGoal(on date: Date) -> Double {
```

par :

```swift
    /// Objectif prévu pour une journée, bonus accepté du jour compris (spec
    /// Santé § 4.3). Un bonus d'un autre jour ne compte pas.
    func plannedGoal(on date: Date) -> Double {
        GoalBonusState.adjustedGoal(scheduledGoal(on: date), raw: goalBonusRaw, on: date, calendar: .current)
    }

    /// Objectif prévu sans bonus : celui des jours off s'il est fixé, sinon
    /// l'objectif du jour de la semaine, sinon l'objectif par défaut.
    func scheduledGoal(on date: Date) -> Double {
```

(le corps de l'ancienne fonction reste tel quel, il devient celui de `scheduledGoal`). Vérifier qu'aucun autre appelant ne dépend de l'objectif sans bonus :

```bash
grep -rn "plannedGoal(on:" src/HydroBar --include='*.swift'
```

Expected : la définition et `HydrationManager.swift:414` (`targetMl`) seulement.

`src/HydroBar/HydroBarShared/HydrationManager+GoalBonus.swift` :

```swift
//
//  HydrationManager+GoalBonus.swift
//  HydroBar
//
//  Objectif adaptatif côté manager (spec Santé § 4.3) : le bonus accepté du
//  jour (réglage synchronisé `goalBonus`), les choix du jour (locaux) et le
//  profil médical. Le calcul des propositions est dans le Core ; les
//  sources (Santé, météo) sont sur iPhone seulement.
//

import Foundation

extension HydrationManager {

    var goalBonusRaw: String { UserDefaults.standard.string(forKey: GoalBonusState.key) ?? "" }

    func goalBonusMl(on date: Date) -> Double {
        GoalBonusState.ml(in: goalBonusRaw, on: date, calendar: .current)
    }

    /// Le bonus accepté aujourd'hui, 0 sans bonus.
    var todayGoalBonusMl: Double { goalBonusMl(on: Date()) }

    /// Raison d'utilisation « médical » : ni calcul, ni proposition.
    var isMedicalProfile: Bool { UsageReasonGate.isMedical(defaults: .standard) }

    /// La plage active d'aujourd'hui en dates (repli 8 h – 22 h).
    func todayActiveWindow(_ now: Date = Date()) -> ActiveWindow {
        let rules = dayRules(on: now)
        return ActiveWindow.resolved(on: now, startHour: rules.startHour, endHour: rules.endHour, calendar: .current)
    }

    func goalBonusDecisions(now: Date = Date()) -> GoalBonusDecisions {
        GoalBonusDecisions.load(UserDefaults.standard.string(forKey: GoalBonusDecisions.key), on: now, calendar: .current)
    }

    /// « Ajouter » : le montant rejoint le bonus du jour (plafonné) et
    /// l'objectif du jour est noté dans le journal (`goalDidChange`).
    func acceptGoalBonus(key: String, amountMl: Double, now: Date = Date()) {
        var decisions = goalBonusDecisions(now: now)
        guard !isLogReadOnly, !isMedicalProfile, !decisions.closed, !decisions.keys.contains(key), amountMl > 0 else { return }
        decisions.insert(key)
        UserDefaults.standard.set(decisions.encoded(), forKey: GoalBonusDecisions.key)
        objectWillChange.send()
        UserDefaults.standard.set(GoalBonusState.adding(amountMl, to: goalBonusRaw, on: now, calendar: .current),
                                  forKey: GoalBonusState.key)
        goalDidChange()
    }

    /// « Non merci » : l'item est écarté pour la journée.
    func dismissGoalBonus(key: String, now: Date = Date()) {
        var decisions = goalBonusDecisions(now: now)
        decisions.insert(key)
        objectWillChange.send()
        UserDefaults.standard.set(decisions.encoded(), forKey: GoalBonusDecisions.key)
    }

    /// « Retirer » : le bonus revient à 0 et plus rien n'est proposé ce jour-là.
    func removeTodayGoalBonus(now: Date = Date()) {
        var decisions = goalBonusDecisions(now: now)
        decisions.closed = true
        UserDefaults.standard.set(decisions.encoded(), forKey: GoalBonusDecisions.key)
        objectWillChange.send()
        UserDefaults.standard.set("", forKey: GoalBonusState.key)
        goalDidChange()
    }
}
```

- [ ] **Step 5: les programmes dans les rappels**

`src/HydroBar/HydroBarShared/HydrationManager+Programs.swift` :

```swift
//
//  HydrationManager+Programs.swift
//  HydroBar
//
//  Programmes de rappels (spec Santé § 5). « Au réveil » et « Avant de
//  dormir » sont synchronisés (iPhone et Mac) ; « Après le sport » est
//  propre à l'iPhone. Changer un programme reprogramme les rappels.
//

import Foundation

extension HydrationManager {

    var reminderPrograms: ReminderPrograms { ReminderPrograms.load(from: .standard) }

    func setWakeProgram(_ isOn: Bool) {
        updatePrograms { $0.set(isOn, forKey: ReminderPrograms.wakeKey) }
    }

    func setBedtimeProgram(_ isOn: Bool) {
        updatePrograms { $0.set(isOn, forKey: ReminderPrograms.bedtimeKey) }
    }

    func setBedtimeLead(minutes: Int) {
        guard ReminderPrograms.leadChoices.contains(minutes) else { return }
        updatePrograms { $0.set(minutes, forKey: ReminderPrograms.bedtimeLeadKey) }
    }

    private func updatePrograms(_ write: (UserDefaults) -> Void) {
        objectWillChange.send()
        write(.standard)
        scheduleNotifications()
    }

    /// « Après le sport » : iPhone seulement, jamais synchronisé.
    var workoutProgramEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: DeviceOnlyKeys.programWorkout) }
        set {
            objectWillChange.send()
            UserDefaults.standard.set(newValue, forKey: DeviceOnlyKeys.programWorkout)
        }
    }

    /// Première prise réelle d'aujourd'hui : « Au réveil » est alors sauté.
    func firstIntakeToday(now: Date) -> Date? {
        log.events(on: now, calendar: .current).first { !$0.isAggregate }?.date
    }
}
```

Dans `src/HydroBar/HydroBarShared/HydrationManager+Notifications.swift`, fonction `scheduleNotifications()`, remplacer :

```swift
                                   snoozedUntil: remindersSnoozedUntil,
                                   maxPlanned: Self.plannedReminderCount),
```

par :

```swift
                                   snoozedUntil: remindersSnoozedUntil,
                                   maxPlanned: Self.plannedReminderCount,
                                   programs: reminderPrograms,
                                   firstIntakeToday: firstIntakeToday(now: now)),
```

et dans `removePendingReminders()`, remplacer :

```swift
        let ids = [Self.reminderIdentifierPrefix, NotificationID.lastCall, NotificationID.afterCall]
```

par :

```swift
        let ids = [Self.reminderIdentifierPrefix, NotificationID.lastCall, NotificationID.afterCall,
                   ReminderSchedule.wakeIdentifier, ReminderSchedule.bedtimeIdentifier]
```

(Les identifiants `HYDRATION_REMINDER_WAKE` et `…_BEDTIME` commencent par le préfixe des rappels : `isReminder` les range déjà avec les autres pour le ménage.)

- [ ] **Step 6: les défis côté manager**

`src/HydroBar/HydroBarShared/HydrationManager+Challenges.swift` :

```swift
//
//  HydrationManager+Challenges.swift
//  HydroBar
//
//  Défis calmes (spec Santé § 6) côté manager : défi actif et historique
//  (réglages synchronisés, lus dans UserDefaults), progression du jour,
//  démarrer, abandonner, fermer le bilan. Un seul défi à la fois.
//  L'historique s'écrit à la fin d'une semaine réussie, au premier passage
//  qui la voit finie (`recordFinishedChallenge`), jamais pendant un rendu.
//

import Foundation

extension HydrationManager {

    var activeChallenge: ActiveChallenge? {
        ActiveChallenge.decode(UserDefaults.standard.string(forKey: ActiveChallenge.key) ?? "")
    }

    var challengeHistory: [ChallengeRecord] {
        ChallengeHistory.decode(UserDefaults.standard.string(forKey: ChallengeHistory.key) ?? "")
    }

    /// Ce qu'un jour demande : sa plage active et son objectif (celui noté
    /// dans le journal s'il existe, sinon l'objectif prévu sans bonus).
    func challengeDay(on date: Date) -> Challenge.Day {
        let rules = dayRules(on: date)
        let goal = log.goal(on: date, calendar: .current) ?? clampedGoal(scheduledGoal(on: date))
        return Challenge.Day(startHour: rules.startHour, endHour: rules.endHour, goalMl: goal)
    }

    func challengeProgress(now: Date = Date()) -> ChallengeProgress? {
        guard let active = activeChallenge else { return nil }
        return Challenge.progress(of: active, log: log, now: now, activeHours: challengeDay(on:), calendar: .current)
    }

    func isChallengeRunning(now: Date = Date()) -> Bool {
        guard case .running? = challengeProgress(now: now)?.phase else { return false }
        return true
    }

    /// Commence aujourd'hui. Refusé tant qu'un défi est en cours ; depuis un
    /// bilan, la semaine finie est d'abord rangée dans l'historique.
    func startChallenge(_ id: ChallengeID, now: Date = Date()) {
        recordFinishedChallenge(now: now)
        guard !isChallengeRunning(now: now) else { return }
        objectWillChange.send()
        UserDefaults.standard.set(ActiveChallenge(id: id, start: now, calendar: .current).encoded(), forKey: ActiveChallenge.key)
    }

    /// Abandon libre : rien n'est gardé de l'essai.
    func abandonChallenge() {
        objectWillChange.send()
        UserDefaults.standard.set("", forKey: ActiveChallenge.key)
    }

    /// « Fermer » le bilan.
    func closeChallengeSummary(now: Date = Date()) {
        recordFinishedChallenge(now: now)
        abandonChallenge()
    }

    /// Range une semaine réussie dans l'historique (sans doublon) ; efface le
    /// défi quand son bilan est passé. Appelée au démarrage d'un défi, à la
    /// fermeture du bilan, au retour au premier plan (iPhone) et à
    /// l'ouverture du popover (Mac).
    func recordFinishedChallenge(now: Date = Date()) {
        guard let progress = challengeProgress(now: now) else { return }
        if case .running = progress.phase { return }
        if let record = Challenge.record(for: progress, calendar: .current) {
            let history = challengeHistory
            let updated = ChallengeHistory.appending(record, to: history)
            if updated != history {
                objectWillChange.send()
                UserDefaults.standard.set(ChallengeHistory.encode(updated), forKey: ChallengeHistory.key)
            }
        }
        if progress.phase == .over { abandonChallenge() }
    }

    func challengeSuccessCount(_ id: ChallengeID) -> Int {
        ChallengeHistory.successCount(of: id, in: challengeHistory)
    }

    /// « Afficher une suggestion de défi sur Aujourd'hui » : local, éteint par défaut.
    var showsChallengeSuggestion: Bool {
        get { UserDefaults.standard.bool(forKey: DeviceOnlyKeys.challengeSuggestion) }
        set {
            objectWillChange.send()
            UserDefaults.standard.set(newValue, forKey: DeviceOnlyKeys.challengeSuggestion)
        }
    }
}
```

- [ ] **Step 7: Vérifier que tout passe**

Run: TEST puis COUNT
Expected: `TEST SUCCEEDED`, **563** tests (559 + 4). `everySyncedSettingIsReloadedByTheManager` et `theTestModelReadsTheSameKeysAsTheManager` restent verts sans modification.
Run: GUARDS, LINT, LINT_NEW, BUILD_IOS, BUILD_APPSTORE — aucune erreur, aucun avertissement nouveau.

- [ ] **Step 8: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sante" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/SyncedSettings.swift src/HydroBar/HydroBarShared/SyncedSettingsStorage.swift \
  src/HydroBar/HydroBarShared/HydrationManager+Days.swift src/HydroBar/HydroBarShared/HydrationManager+Notifications.swift \
  src/HydroBar/HydroBarShared/HydrationManager+GoalBonus.swift src/HydroBar/HydroBarShared/HydrationManager+Programs.swift \
  src/HydroBar/HydroBarShared/HydrationManager+Challenges.swift \
  src/HydroBar/HydroBarTests/SanteSyncTests.swift src/HydroBar/HydroBarTests/SyncedSettingsTests.swift \
  src/HydroBar/HydroBarTests/SyncReceptionTests.swift
git commit -m "$(cat <<'EOF'
Santé : six réglages synchronisés, bonus dans l'objectif du jour, programmes et défis du manager

goalBonus, programWake, programBedtime, programBedtimeLeadMinutes,
challengeActive et challengeHistory rejoignent le registre, lus et écrits
directement dans UserDefaults. plannedGoal ajoute le bonus accepté du jour ;
les rappels intègrent les programmes. Un test garantit qu'aucune clé de
Santé ou de météo n'est synchronisée.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Task 5 : iPhone — écrire l'eau dans Santé

**Files:**
- Create: `src/HydroBar/HydroBariOS/HealthAccess.swift`
- Create: `src/HydroBar/HydroBariOS/HealthWriter.swift`
- Create: `src/HydroBar/HydroBariOS/SanteRefresh.swift`
- Create: `src/HydroBar/HydroBariOS/SantePage.swift`
- Create: `src/HydroBar/HydroBariOS/HealthSettingsForm.swift`
- Create: `src/HydroBar/HydroBariOS/InfoPlist.xcstrings`
- Modify: `src/HydroBar/HydroBariOS/SettingsSheet.swift` (section Santé, `-HBSettings`)
- Modify: `src/HydroBar/HydroBariOS/HydroBariOSApp.swift` (lancement, premier plan, arrière-plan)
- Modify: `src/HydroBar/HydroBariOS/Info.plist`, `src/HydroBar/HydroBariOS/HydroBariOS.entitlements`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (11 clés)

**Interfaces:**
- Consumes: `HealthReconciler` (Task 3), `ServiceGate`, `DeviceOnlyKeys` (Task 1), `HydrationManager.shared.$log`, `log`, `drink(withID:)`, `drinkName(_:)`, `Theme.warning`.
- Produces:
  - `@MainActor enum HealthAccess { static let store: HKHealthStore; static let water: HKQuantityType; static var isAvailable: Bool; static func requestWaterAccess() async -> Bool; static func requestWorkoutAccess() async -> Bool; static func openHealthApp() }`
  - `@MainActor final class HealthWriter { static let shared; var isEnabled: Bool; func enable() async -> Bool; func disable(); func startObserving(); func scheduleReconcile(); func reconcile() async; func removeAllFromHealth() async -> Bool }`
  - `@MainActor enum SanteRefresh { static func run() async }` (complété en Tasks 6 et 7)
  - `enum SantePage: String, CaseIterable, Hashable, Identifiable { case health }` avec `label` et `destination(manager:)` (complété en Tasks 6, 7 et 8)
  - `struct HealthSettingsForm: View`

Cette tâche n'ajoute pas de test : tout ce qui est testable (version, voulu, différence, lots, registre) l'est en Task 3 ; HealthKit ne tourne pas dans l'hôte de test Mac. La vérification passe par BUILD_IOS, la localisation de l'Info.plist et une capture.

- [ ] **Step 1: accès à Santé**

`src/HydroBar/HydroBariOS/HealthAccess.swift` :

```swift
//
//  HealthAccess.swift
//  HydroBariOS
//
//  Le magasin HealthKit et les autorisations (spec Santé § 3.1, 3.4). Rien
//  n'est tenté dans un build non signé (`HBHealthKitEnabled`), ni sur un
//  appareil sans Santé.
//

import HealthKit
import UIKit

@MainActor
enum HealthAccess {
    static let store = HKHealthStore()
    static let water = HKQuantityType(.dietaryWater)

    static var isAvailable: Bool {
        ServiceGate.isEnabled(flag: Bundle.main.object(forInfoDictionaryKey: "HBHealthKitEnabled"),
                              environment: ProcessInfo.processInfo.environment)
            && HKHealthStore.isHealthDataAvailable()
    }

    /// À l'activation de Santé : écriture de l'eau, lecture des entraînements.
    /// `true` si l'écriture est autorisée.
    static func requestWaterAccess() async -> Bool {
        guard isAvailable else { return false }
        do {
            try await store.requestAuthorization(toShare: [water], read: [HKObjectType.workoutType()])
        } catch {
            return false
        }
        return store.authorizationStatus(for: water) == .sharingAuthorized
    }

    /// Lecture des entraînements (bonus Sport, « Après le sport »). iOS ne dit
    /// jamais si une lecture est refusée : `true` dès que la demande aboutit.
    static func requestWorkoutAccess() async -> Bool {
        guard isAvailable else { return false }
        do {
            try await store.requestAuthorization(toShare: [], read: [HKObjectType.workoutType()])
            return true
        } catch {
            return false
        }
    }

    static func openHealthApp() {
        guard let url = URL(string: "x-apple-health://") else { return }
        UIApplication.shared.open(url)
    }
}
```

- [ ] **Step 2: la réconciliation**

`src/HydroBar/HydroBariOS/HealthWriter.swift` :

```swift
//
//  HealthWriter.swift
//  HydroBariOS
//
//  Écrit l'eau dans Santé (spec Santé § 3.2, 3.3) : compare le voulu au
//  registre local `healthWritten` (HealthReconciler), écrit et supprime par
//  lots de 100, et ne met le registre à jour qu'après chaque succès. Un
//  échec est retenté au passage suivant. Désactiver ne supprime rien.
//

import Combine
import HealthKit
import os

@MainActor
final class HealthWriter {
    static let shared = HealthWriter()
    private static let logger = Logger(subsystem: "com.adxcool.HydroBar", category: "health")

    private let defaults = UserDefaults.standard
    private var observation: AnyCancellable?
    private var pending: Task<Void, Never>?
    private var isRunning = false
    private var needsAnotherPass = false

    var isEnabled: Bool { defaults.bool(forKey: DeviceOnlyKeys.healthWriteEnabled) }

    private var activationDate: Date? { defaults.object(forKey: DeviceOnlyKeys.healthActivatedAt) as? Date }

    /// Active l'écriture après autorisation. La date d'activation est gardée
    /// d'une activation à l'autre : le registre reste juste, et une prise
    /// notée pendant la coupure est écrite au retour.
    func enable() async -> Bool {
        guard await HealthAccess.requestWaterAccess() else { return false }
        if activationDate == nil { defaults.set(Date(), forKey: DeviceOnlyKeys.healthActivatedAt) }
        defaults.set(true, forKey: DeviceOnlyKeys.healthWriteEnabled)
        startObserving()
        await reconcile()
        return true
    }

    /// N'efface rien dans Santé ; le registre est gardé pour une réactivation.
    func disable() {
        pending?.cancel()
        defaults.set(false, forKey: DeviceOnlyKeys.healthWriteEnabled)
    }

    /// Chaque changement du journal (ajout, suppression, annulation,
    /// réception de la synchro) relance un passage.
    func startObserving() {
        guard observation == nil else { return }
        observation = HydrationManager.shared.$log.dropFirst().sink { [weak self] _ in
            self?.scheduleReconcile()
        }
    }

    /// Regroupe les changements : un passage 2 s après le dernier.
    func scheduleReconcile() {
        guard isEnabled else { return }
        pending?.cancel()
        pending = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            await self?.reconcile()
        }
    }

    func reconcile() async {
        guard isEnabled, HealthAccess.isAvailable, let activation = activationDate else { return }
        guard !isRunning else {
            needsAnotherPass = true
            return
        }
        isRunning = true
        repeat {
            needsAnotherPass = false
            await reconcileOnce(since: activation)
        } while needsAnotherPass && isEnabled
        isRunning = false
    }

    private func reconcileOnce(since activation: Date) async {
        let manager = HydrationManager.shared
        var written = HealthReconciler.decodeRegistry(defaults.string(forKey: DeviceOnlyKeys.healthWritten))
        let diff = HealthReconciler.diff(wanted: HealthReconciler.wanted(from: manager.log, since: activation),
                                         written: written)
        for batch in HealthReconciler.batches(diff.toWrite) {
            do {
                try await HealthAccess.store.save(batch.map { sample(for: $0, manager: manager) })
                for item in batch { written[item.id.uuidString] = item.version }
                saveRegistry(written)
            } catch {
                Self.logger.error("Écriture dans Santé : \(error.localizedDescription, privacy: .public)")
                return
            }
        }
        for batch in HealthReconciler.batches(diff.toDelete) {
            let predicate = HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncIdentifier,
                                                        allowedValues: batch.map(\.uuidString))
            do {
                _ = try await HealthAccess.store.deleteObjects(of: HealthAccess.water, predicate: predicate)
                for id in batch { written[id.uuidString] = nil }
                saveRegistry(written)
            } catch {
                Self.logger.error("Suppression dans Santé : \(error.localizedDescription, privacy: .public)")
                return
            }
        }
    }

    /// Un échantillon « Eau » : la part comptée, à la date de la prise, avec
    /// l'identifiant et la version de synchro (Santé remplace l'ancien) et le
    /// nom de la boisson.
    private func sample(for item: HealthReconciler.Sample, manager: HydrationManager) -> HKQuantitySample {
        HKQuantitySample(type: HealthAccess.water,
                         quantity: HKQuantity(unit: .literUnit(with: .milli), doubleValue: item.ml),
                         start: item.date, end: item.date,
                         metadata: [HKMetadataKeySyncIdentifier: item.id.uuidString,
                                    HKMetadataKeySyncVersion: item.version,
                                    HKMetadataKeyFoodType: manager.drinkName(manager.drink(withID: item.drinkID))])
    }

    private func saveRegistry(_ registry: [String: Int]) {
        defaults.set(HealthReconciler.encodeRegistry(registry), forKey: DeviceOnlyKeys.healthWritten)
    }

    /// « Retirer les données HydroBar de Santé » : toute l'eau écrite par
    /// HydroBar, puis registre et date d'activation effacés, écriture coupée.
    func removeAllFromHealth() async -> Bool {
        guard HealthAccess.isAvailable else { return false }
        pending?.cancel()
        do {
            _ = try await HealthAccess.store.deleteObjects(of: HealthAccess.water,
                                                           predicate: HKQuery.predicateForObjects(from: HKSource.default()))
        } catch {
            Self.logger.error("Retrait de Santé : \(error.localizedDescription, privacy: .public)")
            return false
        }
        defaults.removeObject(forKey: DeviceOnlyKeys.healthWritten)
        defaults.removeObject(forKey: DeviceOnlyKeys.healthActivatedAt)
        defaults.set(false, forKey: DeviceOnlyKeys.healthWriteEnabled)
        return true
    }
}
```

- [ ] **Step 3: point d'entrée et branchements**

`src/HydroBar/HydroBariOS/SanteRefresh.swift` :

```swift
//
//  SanteRefresh.swift
//  HydroBariOS
//
//  Un seul point d'entrée pour Santé (et, aux Tasks 6 et 7, la météo, le
//  bonus et les entraînements) : au lancement, au retour au premier plan et
//  à l'actualisation en arrière-plan. Deux appels rapprochés n'en font qu'un.
//

import Foundation

@MainActor
enum SanteRefresh {
    private static var isRunning = false

    static func run() async {
        guard !isRunning else { return }
        isRunning = true
        defer { isRunning = false }
        HealthWriter.shared.startObserving()
        await HealthWriter.shared.reconcile()
    }
}
```

Dans `src/HydroBar/HydroBariOS/HydroBariOSApp.swift` :
- dans `.backgroundTask(.appRefresh(BackgroundRefresh.identifier)) { … }`, remplacer :

```swift
            await MainActor.run {
                HydrationManager.shared.catchUp()
                HydrationManager.shared.flushPendingWrites()
            }
            BackgroundRefresh.schedule()
```

par :

```swift
            await MainActor.run {
                HydrationManager.shared.catchUp()
                HydrationManager.shared.flushPendingWrites()
            }
            await SanteRefresh.run()
            BackgroundRefresh.schedule()
```

- dans `RootView.body`, juste avant `.onChange(of: scenePhase) { _, phase in`, insérer :

```swift
            .task { await SanteRefresh.run() }
```

- et dans ce même `onChange`, cas `.active`, après `AppSync.coordinator.requestFetchIfStale()`, ajouter :

```swift
                    Task { await SanteRefresh.run() }
```

- [ ] **Step 4: réglages Santé**

`src/HydroBar/HydroBariOS/HealthSettingsForm.swift` :

```swift
//
//  HealthSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Santé (spec Santé § 3.1, 3.3) : écrire l'eau dans Santé
//  (éteint par défaut), et retirer d'un coup tout ce qu'HydroBar y a écrit.
//

import SwiftUI

struct HealthSettingsForm: View {
    @AppStorage(DeviceOnlyKeys.healthWriteEnabled) private var isEnabled = false
    @State private var isWorking = false
    @State private var denied = false
    @State private var confirmsRemoval = false
    @State private var removalFailed = false

    var body: some View {
        Form {
            Section {
                Toggle(isOn: Binding(get: { isEnabled }, set: setEnabled)) {
                    Text("Write water to Health", comment: "Toggle: write each drink to Apple Health")
                    Text("Each drink becomes a Water entry in Health, with the part that counts toward your goal. Drinks logged before you turn this on are not added.",
                         comment: "Explanation of writing water to Apple Health")
                }
                .disabled(!HealthAccess.isAvailable || isWorking)
                if denied {
                    Button {
                        HealthAccess.openHealthApp()
                    } label: {
                        Text("HydroBar can't write to Health. Allow it in the Health app: Sharing › Apps › HydroBar.",
                             comment: "Shown when Health write access is denied")
                            .foregroundStyle(Theme.warning)
                    }
                }
            } footer: {
                if HealthAccess.isAvailable {
                    Text("HydroBar never reads water logged by other apps, and nothing from Health goes to iCloud.",
                         comment: "Health settings footer")
                } else {
                    Text("Health isn't available in this version of HydroBar.",
                         comment: "Health settings footer in builds without HealthKit")
                }
            }

            Section {
                Button(role: .destructive) {
                    confirmsRemoval = true
                } label: {
                    Text("Remove HydroBar Data from Health", comment: "Button: delete all water HydroBar wrote to Health")
                }
                .disabled(!HealthAccess.isAvailable || isWorking)
                if removalFailed {
                    Text("The data couldn't be removed. Try again later.", comment: "Shown when removing Health data failed")
                        .foregroundStyle(Theme.warning)
                }
            }
        }
        .confirmationDialog(Text("Remove all the water HydroBar wrote to Health?",
                                 comment: "Confirmation title before deleting HydroBar data from Health"),
                            isPresented: $confirmsRemoval, titleVisibility: .visible) {
            Button(String(localized: "Remove", comment: "Button: remove data or today's goal bonus"), role: .destructive) {
                Task { await remove() }
            }
        } message: {
            Text("Your HydroBar log stays as it is. Writing to Health turns off.",
                 comment: "Confirmation message before deleting HydroBar data from Health")
        }
        .navigationTitle(Text("Health", comment: "Settings section: Apple Health"))
    }

    private func setEnabled(_ newValue: Bool) {
        denied = false
        guard newValue else {
            HealthWriter.shared.disable()
            return
        }
        isWorking = true
        Task {
            denied = !(await HealthWriter.shared.enable())
            isWorking = false
        }
    }

    private func remove() async {
        isWorking = true
        removalFailed = !(await HealthWriter.shared.removeAllFromHealth())
        isWorking = false
    }
}

#Preview {
    NavigationStack { HealthSettingsForm() }
}
```

`src/HydroBar/HydroBariOS/SantePage.swift` :

```swift
//
//  SantePage.swift
//  HydroBariOS
//
//  Les pages de réglages du sous-projet Santé, dans l'ordre de leur section.
//  `-HBSettings health|adaptive|programs|challenges` (Debug) en ouvre une
//  directement, pour les captures.
//

import SwiftUI

enum SantePage: String, CaseIterable, Hashable, Identifiable {
    case health

    var id: String { rawValue }

    @MainActor @ViewBuilder
    var label: some View {
        switch self {
        case .health:
            Label { Text("Health", comment: "Settings section: Apple Health") } icon: { Image(systemName: "heart.fill") }
        }
    }

    @MainActor @ViewBuilder
    func destination(manager: HydrationManager) -> some View {
        switch self {
        case .health: HealthSettingsForm()
        }
    }
}
```

Dans `src/HydroBar/HydroBariOS/SettingsSheet.swift` :
- en tête, remplacer la ligne `//  Réglages en listes iOS (spec § 3). Programmes, Apple Santé et HydroBar+` et la suivante `//  arrivent aux phases 2 et 3.` par :

```swift
//  Réglages en listes iOS (spec § 3). Santé, objectif adaptatif, programmes
//  et défis forment une seconde section (spec Santé, `SantePage`).
```

- après `@State private var opensDebugData = false`, ajouter :

```swift
    /// Debug `-HBSettings health|adaptive|programs|challenges` : ouvre la page.
    @State private var debugSantePage: SantePage?
```

- dans `init(manager:)`, après `_opensDebugData = State(initialValue: debug == "data")`, ajouter :

```swift
        _debugSantePage = State(initialValue: debug.flatMap(SantePage.init(rawValue:)))
```

- dans le `Form`, entre la première `Section { … }` (Hydratation … Données) et la `Section` de la version, insérer :

```swift
                Section {
                    ForEach(SantePage.allCases) { page in
                        NavigationLink { page.destination(manager: manager) } label: { page.label }
                    }
                }
```

- après `.navigationDestination(isPresented: $opensDebugData) { DataSettingsForm(manager: manager) }`, ajouter :

```swift
            .navigationDestination(item: $debugSantePage) { page in
                page.destination(manager: manager)
            }
```

- [ ] **Step 5: Info.plist, textes d'autorisation et entitlements**

Dans `src/HydroBar/HydroBariOS/Info.plist`, avant `</dict>` final (après `HBCloudKitEnabled`), ajouter :

```xml
	<key>HBHealthKitEnabled</key>
	<string>$(CODE_SIGNING_ALLOWED)</string>
	<key>NSHealthShareUsageDescription</key>
	<string>HydroBar reads your workouts to suggest a higher goal on active days and to remind you to drink after exercise.</string>
	<key>NSHealthUpdateUsageDescription</key>
	<string>HydroBar writes the water you log to Health.</string>
```

Créer `src/HydroBar/HydroBariOS/InfoPlist.xcstrings` (vide) puis y ajouter les traductions :

```bash
printf '{\n  "sourceLanguage" : "en",\n  "strings" : {\n\n  },\n  "version" : "1.0"\n}' > src/HydroBar/HydroBariOS/InfoPlist.xcstrings
cat > build/infoplist-t5.json <<'EOF'
[
  {"key": "NSHealthShareUsageDescription", "comment": "Info.plist: why HydroBar reads Health (workouts)",
   "de": "HydroBar liest deine Trainings, um an aktiven Tagen ein höheres Ziel vorzuschlagen und dich nach dem Sport ans Trinken zu erinnern.",
   "es": "HydroBar lee tus entrenamientos para proponerte un objetivo más alto los días activos y recordarte beber después del ejercicio.",
   "fr": "HydroBar lit vos entraînements pour proposer un objectif plus haut les jours actifs et vous rappeler de boire après le sport.",
   "it": "HydroBar legge i tuoi allenamenti per proporti un obiettivo più alto nei giorni attivi e ricordarti di bere dopo lo sport.",
   "ja": "HydroBarはワークアウトを読み取り、活動的な日に高めの目標を提案し、運動後に水分補給をお知らせします。",
   "nl": "HydroBar leest je trainingen om op actieve dagen een hoger doel voor te stellen en je na het sporten aan drinken te herinneren.",
   "pt": "O HydroBar lê seus treinos para sugerir uma meta maior nos dias ativos e lembrar você de beber depois do exercício.",
   "zh-Hans": "HydroBar 读取你的体能训练，以便在活跃的日子建议更高的目标，并在运动后提醒你喝水。"},
  {"key": "NSHealthUpdateUsageDescription", "comment": "Info.plist: why HydroBar writes to Health (water)",
   "de": "HydroBar schreibt das Wasser, das du einträgst, in Health.",
   "es": "HydroBar escribe en Salud el agua que anotas.",
   "fr": "HydroBar écrit dans Santé l'eau que vous notez.",
   "it": "HydroBar scrive in Salute l'acqua che registri.",
   "ja": "HydroBarは記録した水分をヘルスケアに書き込みます。",
   "nl": "HydroBar schrijft het water dat je noteert naar Gezondheid.",
   "pt": "O HydroBar grava no Saúde a água que você registra.",
   "zh-Hans": "HydroBar 会将你记录的饮水写入“健康”。"}
]
EOF
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBariOS/InfoPlist.xcstrings < build/infoplist-t5.json
```

Dans `src/HydroBar/HydroBariOS/HydroBariOS.entitlements`, avant `</dict>`, ajouter :

```xml
	<key>com.apple.developer.healthkit</key>
	<true/>
	<key>com.apple.developer.healthkit.background-delivery</key>
	<true/>
```

- [ ] **Step 6: chaînes**

`build/strings-t5.json` (« Remove » sert aussi à la mention du bonus, Task 6) :

```json
[
  {"key": "Health", "comment": "Settings section: Apple Health",
   "de": "Health", "es": "Salud", "fr": "Santé", "it": "Salute", "ja": "ヘルスケア", "nl": "Gezondheid", "pt": "Saúde", "zh-Hans": "健康"},
  {"key": "Write water to Health", "comment": "Toggle: write each drink to Apple Health",
   "de": "Wasser in Health schreiben", "es": "Escribir el agua en Salud", "fr": "Écrire l'eau dans Santé",
   "it": "Scrivi l'acqua in Salute", "ja": "水分をヘルスケアに書き込む", "nl": "Water naar Gezondheid schrijven",
   "pt": "Registrar a água no Saúde", "zh-Hans": "将饮水写入“健康”"},
  {"key": "Each drink becomes a Water entry in Health, with the part that counts toward your goal. Drinks logged before you turn this on are not added.",
   "comment": "Explanation of writing water to Apple Health",
   "de": "Jedes Getränk wird ein Wassereintrag in Health, mit dem Anteil, der für dein Ziel zählt. Getränke von vor dem Einschalten werden nicht übertragen.",
   "es": "Cada bebida se convierte en un registro de Agua en Salud, con la parte que cuenta para tu objetivo. Las bebidas anotadas antes de activarlo no se añaden.",
   "fr": "Chaque prise devient une entrée Eau dans Santé, avec la part qui compte pour votre objectif. Les prises notées avant l'activation ne sont pas ajoutées.",
   "it": "Ogni bevanda diventa una voce Acqua in Salute, con la parte che conta per il tuo obiettivo. Le bevande registrate prima dell'attivazione non vengono aggiunte.",
   "ja": "飲み物ごとに、目標に数えられる分量が「水分」としてヘルスケアに記録されます。オンにする前の記録は追加されません。",
   "nl": "Elk drankje wordt een Water-item in Gezondheid, met het deel dat meetelt voor je doel. Drankjes van vóór het inschakelen worden niet toegevoegd.",
   "pt": "Cada bebida vira um registro de Água no Saúde, com a parte que conta para sua meta. Bebidas registradas antes de ativar não são adicionadas.",
   "zh-Hans": "每次饮水都会以“水”记录写入“健康”，数值为计入目标的部分。开启前记录的饮水不会添加。"},
  {"key": "HydroBar can't write to Health. Allow it in the Health app: Sharing › Apps › HydroBar.",
   "comment": "Shown when Health write access is denied",
   "de": "HydroBar darf nicht in Health schreiben. Erlaube es in der Health-App: Teilen › Apps › HydroBar.",
   "es": "HydroBar no puede escribir en Salud. Permítelo en la app Salud: Compartir › Apps › HydroBar.",
   "fr": "HydroBar ne peut pas écrire dans Santé. Autorisez-le dans l'app Santé : Partage › Apps › HydroBar.",
   "it": "HydroBar non può scrivere in Salute. Consentilo nell'app Salute: Condivisione › App › HydroBar.",
   "ja": "HydroBarはヘルスケアに書き込めません。ヘルスケアAppの「共有」›「App」›「HydroBar」で許可してください。",
   "nl": "HydroBar kan niet naar Gezondheid schrijven. Sta het toe in de Gezondheid-app: Deel › Apps › HydroBar.",
   "pt": "O HydroBar não pode gravar no Saúde. Permita no app Saúde: Compartilhar › Apps › HydroBar.",
   "zh-Hans": "HydroBar 无法写入“健康”。请在“健康” App 中允许：共享 › App › HydroBar。"},
  {"key": "HydroBar never reads water logged by other apps, and nothing from Health goes to iCloud.", "comment": "Health settings footer",
   "de": "HydroBar liest nie Wasser aus anderen Apps, und nichts aus Health geht in die iCloud.",
   "es": "HydroBar nunca lee el agua anotada por otras apps, y nada de Salud va a iCloud.",
   "fr": "HydroBar ne lit jamais l'eau notée par d'autres apps, et rien de Santé ne part dans iCloud.",
   "it": "HydroBar non legge mai l'acqua registrata da altre app, e niente di Salute va su iCloud.",
   "ja": "HydroBarが他のAppの水分記録を読むことはなく、ヘルスケアのデータがiCloudに送られることもありません。",
   "nl": "HydroBar leest nooit water van andere apps, en niets uit Gezondheid gaat naar iCloud.",
   "pt": "O HydroBar nunca lê a água registrada por outros apps, e nada do Saúde vai para o iCloud.",
   "zh-Hans": "HydroBar 从不读取其他 App 记录的饮水，“健康”中的数据也不会上传到 iCloud。"},
  {"key": "Health isn't available in this version of HydroBar.", "comment": "Health settings footer in builds without HealthKit",
   "de": "Health ist in dieser Version von HydroBar nicht verfügbar.", "es": "Salud no está disponible en esta versión de HydroBar.",
   "fr": "Santé n'est pas disponible dans cette version de HydroBar.", "it": "Salute non è disponibile in questa versione di HydroBar.",
   "ja": "このバージョンのHydroBarではヘルスケアを利用できません。", "nl": "Gezondheid is niet beschikbaar in deze versie van HydroBar.",
   "pt": "O Saúde não está disponível nesta versão do HydroBar.", "zh-Hans": "此版本的 HydroBar 无法使用“健康”。"},
  {"key": "Remove HydroBar Data from Health", "comment": "Button: delete all water HydroBar wrote to Health",
   "de": "HydroBar-Daten aus Health entfernen", "es": "Quitar los datos de HydroBar de Salud", "fr": "Retirer les données HydroBar de Santé",
   "it": "Rimuovi i dati di HydroBar da Salute", "ja": "HydroBarのデータをヘルスケアから削除", "nl": "HydroBar-gegevens uit Gezondheid verwijderen",
   "pt": "Remover os dados do HydroBar do Saúde", "zh-Hans": "从“健康”中移除 HydroBar 数据"},
  {"key": "Remove all the water HydroBar wrote to Health?", "comment": "Confirmation title before deleting HydroBar data from Health",
   "de": "Alles Wasser entfernen, das HydroBar in Health geschrieben hat?", "es": "¿Quitar toda el agua que HydroBar escribió en Salud?",
   "fr": "Retirer toute l'eau écrite par HydroBar dans Santé ?", "it": "Rimuovere tutta l'acqua scritta da HydroBar in Salute?",
   "ja": "HydroBarがヘルスケアに書き込んだ水分をすべて削除しますか？", "nl": "Al het water verwijderen dat HydroBar naar Gezondheid schreef?",
   "pt": "Remover toda a água que o HydroBar gravou no Saúde?", "zh-Hans": "移除 HydroBar 写入“健康”的所有饮水记录？"},
  {"key": "Your HydroBar log stays as it is. Writing to Health turns off.", "comment": "Confirmation message before deleting HydroBar data from Health",
   "de": "Dein HydroBar-Verlauf bleibt, wie er ist. Das Schreiben in Health wird ausgeschaltet.",
   "es": "Tu registro de HydroBar no cambia. La escritura en Salud se desactiva.",
   "fr": "Votre journal HydroBar ne change pas. L'écriture dans Santé est désactivée.",
   "it": "Il tuo registro di HydroBar resta com'è. La scrittura in Salute si disattiva.",
   "ja": "HydroBarの記録はそのままです。ヘルスケアへの書き込みはオフになります。",
   "nl": "Je HydroBar-logboek blijft zoals het is. Schrijven naar Gezondheid gaat uit.",
   "pt": "Seu registro do HydroBar continua igual. A gravação no Saúde é desativada.",
   "zh-Hans": "HydroBar 中的记录保持不变。写入“健康”将关闭。"},
  {"key": "Remove", "comment": "Button: remove data or today's goal bonus",
   "de": "Entfernen", "es": "Quitar", "fr": "Retirer", "it": "Rimuovi", "ja": "削除", "nl": "Verwijder", "pt": "Remover", "zh-Hans": "移除"},
  {"key": "The data couldn't be removed. Try again later.", "comment": "Shown when removing Health data failed",
   "de": "Die Daten konnten nicht entfernt werden. Versuch es später erneut.", "es": "No se pudieron quitar los datos. Inténtalo más tarde.",
   "fr": "Les données n'ont pas pu être retirées. Réessayez plus tard.", "it": "Impossibile rimuovere i dati. Riprova più tardi.",
   "ja": "データを削除できませんでした。後でもう一度お試しください。", "nl": "De gegevens konden niet worden verwijderd. Probeer het later opnieuw.",
   "pt": "Não foi possível remover os dados. Tente mais tarde.", "zh-Hans": "无法移除数据。请稍后再试。"}
]
```

Run: ADD_STRINGS avec `build/strings-t5.json`, puis STRINGS (aucune sortie, `InfoPlist.xcstrings` compris).

- [ ] **Step 7: compiler, vérifier la localisation de l'Info.plist, capturer**

Run: BUILD_IOS — `BUILD SUCCEEDED`, aucun `error:`.

```bash
APP=build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app
plutil -p "$APP/fr.lproj/InfoPlist.strings" | grep NSHealth
/usr/libexec/PlistBuddy -c 'Print :HBHealthKitEnabled' "$APP/Info.plist"
```

Expected : les deux clés `NSHealth…` en français ; `HBHealthKitEnabled` vaut `NO` (build non signé). Si `fr.lproj/InfoPlist.strings` manque, s'arrêter et le signaler sans toucher au pbxproj (voir « Points non vérifiés »).

Run: SIM, puis :

```bash
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBScreen settings -HBSettings health && sleep 5
xcrun simctl io $DEV screenshot build/t5-health.png
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBScreen settings && sleep 5
xcrun simctl io $DEV screenshot build/t5-settings.png
```

Lire les deux captures : la page Santé (interrupteur grisé, pied « Health isn't available in this version of HydroBar. », bouton de retrait grisé) et la nouvelle section avec « Health ».

- [ ] **Step 8: Vérifier que rien ne régresse**

Run: TEST puis COUNT — **563** tests. GUARDS (le script vérifie qu'HealthKit n'est importé que dans `HydroBariOS/`), LINT, LINT_NEW, BUILD_APPSTORE.

- [ ] **Step 9: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sante" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBariOS/HealthAccess.swift src/HydroBar/HydroBariOS/HealthWriter.swift \
  src/HydroBar/HydroBariOS/SanteRefresh.swift src/HydroBar/HydroBariOS/SantePage.swift \
  src/HydroBar/HydroBariOS/HealthSettingsForm.swift src/HydroBar/HydroBariOS/InfoPlist.xcstrings \
  src/HydroBar/HydroBariOS/SettingsSheet.swift src/HydroBar/HydroBariOS/HydroBariOSApp.swift \
  src/HydroBar/HydroBariOS/Info.plist src/HydroBar/HydroBariOS/HydroBariOS.entitlements \
  src/HydroBar/HydroBarShared/Localizable.xcstrings
git commit -m "$(cat <<'EOF'
Santé : écrire l'eau dans Santé depuis l'iPhone

Réglages › Santé active l'écriture (éteinte par défaut) après autorisation.
HealthWriter réconcilie le journal avec Santé au lancement, au retour au
premier plan, en arrière-plan et 2 s après chaque changement, par lots de
100. Retirer les données HydroBar de Santé efface tout ce qu'elle y a écrit.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Task 6 : iPhone — objectif adaptatif (sport, chaleur, plaque, mention)

**Files:**
- Create: `src/HydroBar/HydroBarCore/SanteDebug.swift`
- Create: `src/HydroBar/HydroBariOS/WorkoutObserver.swift`
- Create: `src/HydroBar/HydroBariOS/HeatService.swift`
- Create: `src/HydroBar/HydroBariOS/GoalBonusCenter.swift`
- Create: `src/HydroBar/HydroBariOS/GoalBonusPlate.swift`
- Create: `src/HydroBar/HydroBariOS/AdaptiveGoalSettingsForm.swift`
- Create: `src/HydroBar/HydroBarUI/GoalBonusMention.swift`
- Modify: `src/HydroBar/HydroBariOS/SanteRefresh.swift`, `src/HydroBar/HydroBariOS/SantePage.swift`, `src/HydroBar/HydroBariOS/TodayView.swift`, `src/HydroBar/HydroBar/MainView.swift`
- Modify: `src/HydroBar/HydroBariOS/Info.plist`, `src/HydroBar/HydroBariOS/InfoPlist.xcstrings`, `src/HydroBar/HydroBariOS/HydroBariOS.entitlements`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (12 clés)
- Test: `src/HydroBar/HydroBarTests/SanteDebugTests.swift`

**Interfaces:**
- Consumes: `GoalBonus`, `GoalBonusDecisions`, `HeatCache`, `ServiceGate`, `DeviceOnlyKeys`, `ActiveWindow` (Task 1) ; `HydrationManager.todayGoalBonusMl`, `isMedicalProfile`, `todayActiveWindow(_:)`, `goalBonusDecisions(now:)`, `acceptGoalBonus(key:amountMl:)`, `dismissGoalBonus(key:)`, `removeTodayGoalBonus()` (Task 4) ; `HealthAccess` (Task 5) ; `DashboardDebug.value(after:in:)`.
- Produces:
  - `enum SanteDebug { static func bonusItem(arguments: [String]) -> GoalBonus.Item? }` (complété en Task 8)
  - `@MainActor final class WorkoutObserver { static let shared; func todayWorkouts(now: Date = Date()) async -> [GoalBonus.Workout]; static func bonusWorkout(_: HKWorkout) -> GoalBonus.Workout }` (complété en Task 7)
  - `@MainActor final class HeatService: NSObject, ObservableObject, CLLocationManagerDelegate { static let shared; static var isAvailable: Bool; @Published private(set) var authorization: CLAuthorizationStatus; var isDenied: Bool; func requestAuthorization(); func todayMaxCelsius(now: Date, window: ActiveWindow) async -> Double? }`
  - `@MainActor final class GoalBonusCenter: ObservableObject { static let shared; @Published private(set) var proposal: GoalBonus.Item?; func refresh(now: Date = Date()) async; func update(now: Date = Date()); func accept(_: GoalBonus.Item); func dismiss(_: GoalBonus.Item) }`
  - `struct GoalBonusPlate: View { init(item: GoalBonus.Item, format: @escaping (Double) -> String, onAdd: @escaping () -> Void, onDismiss: @escaping () -> Void) }`, `struct WeatherAttributionView: View`
  - `struct GoalBonusMention: View { @ObservedObject var manager: HydrationManager }` (HydroBarUI, iPhone et Mac)
  - `struct AdaptiveGoalSettingsForm: View { @ObservedObject var manager: HydrationManager }` ; `SantePage.adaptive`

- [ ] **Step 1: Écrire les tests qui échouent**

`src/HydroBar/HydroBarTests/SanteDebugTests.swift` :

```swift
//
//  SanteDebugTests.swift
//  HydroBarTests
//
//  Arguments de lancement des captures du sous-projet Santé.
//

import Testing
import Foundation
@testable import HydroBar

@Test func santeDebugBonusItems() {
    #expect(SanteDebug.bonusItem(arguments: ["app", "-HBBonus", "workout"])?.amountMl == 400)
    #expect(SanteDebug.bonusItem(arguments: ["app", "-HBBonus", "workout"])?.source
            == .workout(id: "debug", kind: .other, minutes: 45))
    #expect(SanteDebug.bonusItem(arguments: ["app", "-HBBonus", "heat"])?.source == .heat(celsius: 31))
}

@Test func santeDebugIgnoresUnknownBonus() {
    #expect(SanteDebug.bonusItem(arguments: ["app", "-HBBonus", "rain"]) == nil)
    #expect(SanteDebug.bonusItem(arguments: ["app"]) == nil)
}
```

- [ ] **Step 2: Vérifier qu'ils échouent**

Run: TEST
Expected: FAIL à la compilation (`cannot find 'SanteDebug' in scope`).

- [ ] **Step 3: `SanteDebug`**

`src/HydroBar/HydroBarCore/SanteDebug.swift` :

```swift
//
//  SanteDebug.swift
//  HydroBar
//
//  Arguments de lancement Debug des captures du sous-projet Santé (le
//  simulateur n'a ni Santé signé ni WeatherKit). Lus seulement en Debug par
//  les appelants.
//

import Foundation

enum SanteDebug {
    /// `-HBBonus workout|heat` : une proposition fixe sur Aujourd'hui.
    static func bonusItem(arguments: [String]) -> GoalBonus.Item? {
        switch DashboardDebug.value(after: "-HBBonus", in: arguments) {
        case "workout": GoalBonus.Item(source: .workout(id: "debug", kind: .other, minutes: 45), amountMl: 400)
        case "heat": GoalBonus.Item(source: .heat(celsius: 31), amountMl: 250)
        default: nil
        }
    }
}
```

Run: TEST_ONE avec `-only-testing:'HydroBarTests/santeDebugBonusItems()' -only-testing:'HydroBarTests/santeDebugIgnoresUnknownBonus()'` — 2 ✔.

- [ ] **Step 4: séances du jour et météo**

`src/HydroBar/HydroBariOS/WorkoutObserver.swift` :

```swift
//
//  WorkoutObserver.swift
//  HydroBariOS
//
//  Les entraînements de Santé (spec Santé § 3.4) : seules les séances
//  terminées aujourd'hui comptent, réduites à leur type et leur durée.
//  Aucune n'est stockée ni synchronisée.
//

import HealthKit

@MainActor
final class WorkoutObserver {
    static let shared = WorkoutObserver()

    /// Séances terminées aujourd'hui, de la plus ancienne à la plus récente.
    func todayWorkouts(now: Date = Date()) async -> [GoalBonus.Workout] {
        guard HealthAccess.isAvailable else { return [] }
        let start = Calendar.current.startOfDay(for: now)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: now, options: [.strictEndDate])
        let descriptor = HKSampleQueryDescriptor(predicates: [.workout(predicate)],
                                                 sortDescriptors: [SortDescriptor(\.endDate)])
        guard let workouts = try? await descriptor.result(for: HealthAccess.store) else { return [] }
        return workouts.map(Self.bonusWorkout)
    }

    static func bonusWorkout(_ workout: HKWorkout) -> GoalBonus.Workout {
        let type = workout.workoutActivityType
        return GoalBonus.Workout(id: workout.uuid.uuidString,
                                 kind: type == .walking || type == .hiking ? .walking : .other,
                                 minutes: Int(workout.duration / 60))
    }
}
```

`src/HydroBar/HydroBariOS/HeatService.swift` :

```swift
//
//  HeatService.swift
//  HydroBariOS
//
//  La température maximale du jour (spec Santé § 4.4) : une requête
//  WeatherKit par jour, à la position approximative du moment, lue au
//  moment de la requête et jamais stockée. Seule la température est gardée
//  (HeatCache), et jamais synchronisée. Une erreur supprime le bonus
//  Chaleur du jour, sans message.
//

import CoreLocation
import UIKit
import WeatherKit

@MainActor
final class HeatService: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = HeatService()

    /// Sans entitlement WeatherKit (build non signé), aucun appel.
    static var isAvailable: Bool {
        ServiceGate.isEnabled(flag: Bundle.main.object(forInfoDictionaryKey: "HBWeatherKitEnabled"),
                              environment: ProcessInfo.processInfo.environment)
    }

    @Published private(set) var authorization: CLAuthorizationStatus = .notDetermined
    private let locator = CLLocationManager()
    private var pendingLocation: CheckedContinuation<CLLocation?, Never>?

    override init() {
        super.init()
        locator.delegate = self
        locator.desiredAccuracy = kCLLocationAccuracyReduced
        authorization = locator.authorizationStatus
    }

    var isDenied: Bool { authorization == .denied || authorization == .restricted }

    private var isAuthorized: Bool { authorization == .authorizedWhenInUse || authorization == .authorizedAlways }

    /// Demandée seulement à l'activation de Chaleur, « Quand l'app est active ».
    func requestAuthorization() {
        guard authorization == .notDetermined else { return }
        locator.requestWhenInUseAuthorization()
    }

    /// La maximale du jour en °C : le cache du jour, sinon une requête si la
    /// journée a commencé ; `nil` sans autorisation, sans réseau ou en erreur.
    func todayMaxCelsius(now: Date, window: ActiveWindow) async -> Double? {
        let calendar = Calendar.current
        let raw = UserDefaults.standard.string(forKey: HeatCache.key)
        if let cached = HeatCache.today(raw, now: now, calendar: calendar) { return cached.celsius }
        guard HeatCache.needsFetch(raw, now: now, window: window, calendar: calendar),
              Self.isAvailable, isAuthorized
        else { return nil }
        let celsius = await fetchMaxCelsius(now: now)
        UserDefaults.standard.set(HeatCache(day: IntakeLog.dayKey(for: now, calendar: calendar), celsius: celsius).encoded(),
                                  forKey: HeatCache.key)
        return celsius
    }

    private func fetchMaxCelsius(now: Date) async -> Double? {
        guard let location = await currentLocation() else { return nil }
        do {
            let daily = try await WeatherService.shared.weather(for: location, including: .daily)
            let today = daily.forecast.first { Calendar.current.isDate($0.date, inSameDayAs: now) }
            return today?.highTemperature.converted(to: .celsius).value
        } catch {
            return nil
        }
    }

    /// Premier plan : une position fraîche. Arrière-plan : la dernière connue
    /// du système, sans nouvelle demande.
    private func currentLocation() async -> CLLocation? {
        guard UIApplication.shared.applicationState == .active else { return locator.location }
        guard pendingLocation == nil else { return nil }
        return await withCheckedContinuation { continuation in
            pendingLocation = continuation
            locator.requestLocation()
        }
    }

    private func finishLocation(_ location: CLLocation?) {
        pendingLocation?.resume(returning: location)
        pendingLocation = nil
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let location = locations.last
        Task { @MainActor in self.finishLocation(location) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.finishLocation(nil) }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorization = status
            await GoalBonusCenter.shared.refresh()
        }
    }
}
```

- [ ] **Step 5: la proposition du moment**

`src/HydroBar/HydroBariOS/GoalBonusCenter.swift` :

```swift
//
//  GoalBonusCenter.swift
//  HydroBariOS
//
//  La proposition affichée sur Aujourd'hui (spec Santé § 4.2) : un item à
//  la fois, le plus ancien d'abord, entre le début des heures actives et
//  deux heures avant leur fin. Rien pour le profil médical ni en lecture
//  seule. Les séances et la température restent en mémoire.
//

import Foundation

@MainActor
final class GoalBonusCenter: ObservableObject {
    static let shared = GoalBonusCenter()

    @Published private(set) var proposal: GoalBonus.Item?
    private var workouts: [GoalBonus.Workout] = []
    private var celsius: Double?

    private var settings: GoalBonus.Settings {
        GoalBonus.Settings(sport: UserDefaults.standard.bool(forKey: DeviceOnlyKeys.adaptiveSport),
                           heat: UserDefaults.standard.bool(forKey: DeviceOnlyKeys.adaptiveHeat),
                           isMedical: HydrationManager.shared.isMedicalProfile)
    }

    /// Relit les séances du jour et la température (cache du jour), puis
    /// recalcule. Les sources éteintes ne sont pas lues.
    func refresh(now: Date = Date()) async {
        let current = settings
        let window = HydrationManager.shared.todayActiveWindow(now)
        workouts = current.sport && !current.isMedical ? await WorkoutObserver.shared.todayWorkouts(now: now) : []
        celsius = current.heat && !current.isMedical
            ? await HeatService.shared.todayMaxCelsius(now: now, window: window)
            : nil
        update(now: now)
    }

    /// Recalcule la proposition sans rien relire.
    func update(now: Date = Date()) {
        let manager = HydrationManager.shared
        #if DEBUG
        if let debug = SanteDebug.bonusItem(arguments: ProcessInfo.processInfo.arguments) {
            proposal = manager.goalBonusDecisions(now: now).keys.contains(debug.id) ? nil : debug
            return
        }
        #endif
        guard !manager.isLogReadOnly, GoalBonus.isProposalTime(now: now, window: manager.todayActiveWindow(now)) else {
            proposal = nil
            return
        }
        let items = GoalBonus.compute(workouts: workouts, temperatureMaxC: celsius, settings: settings)
        proposal = GoalBonus.proposals(from: items, acceptedMl: manager.todayGoalBonusMl,
                                       decisions: manager.goalBonusDecisions(now: now)).first
    }

    func accept(_ item: GoalBonus.Item) {
        HydrationManager.shared.acceptGoalBonus(key: item.id, amountMl: item.amountMl)
        update()
    }

    func dismiss(_ item: GoalBonus.Item) {
        HydrationManager.shared.dismissGoalBonus(key: item.id)
        update()
    }
}
```

Compléter `src/HydroBar/HydroBariOS/SanteRefresh.swift` : remplacer le corps de `run()` par :

```swift
    static func run() async {
        guard !isRunning else { return }
        isRunning = true
        defer { isRunning = false }
        HealthWriter.shared.startObserving()
        await HealthWriter.shared.reconcile()
        await GoalBonusCenter.shared.refresh()
    }
```

- [ ] **Step 6: plaque, marque Météo et mention**

`src/HydroBar/HydroBariOS/GoalBonusPlate.swift` :

```swift
//
//  GoalBonusPlate.swift
//  HydroBariOS
//
//  La plaque calme de proposition (spec Santé § 4.2), au style des plaques
//  du site : icône, texte, « Non merci » et « Ajouter ». La plaque Chaleur
//  porte la marque Météo d'Apple et son lien légal, comme Apple l'exige.
//

import SwiftUI
import WeatherKit

struct GoalBonusPlate: View {
    let item: GoalBonus.Item
    let format: (Double) -> String
    let onAdd: () -> Void
    let onDismiss: () -> Void

    private var isHeat: Bool {
        if case .heat = item.source { return true }
        return false
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: isHeat ? "thermometer.sun.fill" : "figure.run")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Brand.waterLight)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Brand.pillFill))
                    .accessibilityHidden(true)
                Text(verbatim: GoalBonus.prompt(for: item, format: format))
                    .font(BrandFonts.text(15, weight: .medium, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack(spacing: 10) {
                if isHeat { WeatherAttributionView() }
                Spacer(minLength: 0)
                Button(String(localized: "No Thanks", comment: "Preset suggestion: dismiss"), action: onDismiss)
                    .buttonStyle(PlatePill(prominent: false))
                Button(String(localized: "Add", comment: "Past drink form: confirm"), action: onAdd)
                    .buttonStyle(PlatePill(prominent: true))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassPane(.plate, cornerRadius: 18)
    }
}

private struct PlatePill: ButtonStyle {
    let prominent: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(BrandFonts.text(14, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(prominent ? Brand.labelOnDark : Brand.labelOnDark2)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Capsule().fill(prominent ? Brand.action : Brand.pillFill))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Marque « Météo » combinée et lien vers les sources des données. Rien
/// dans un build sans WeatherKit (l'appel n'est pas tenté).
struct WeatherAttributionView: View {
    @State private var attribution: WeatherAttribution?
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 8) {
            if let attribution {
                AsyncImage(url: colorScheme == .dark ? attribution.combinedMarkDarkURL : attribution.combinedMarkLightURL) { image in
                    image.resizable().scaledToFit()
                } placeholder: {
                    Text(verbatim: attribution.serviceName)
                }
                .frame(height: 12)
                .accessibilityLabel(Text(verbatim: attribution.serviceName))
                Link(destination: attribution.legalPageURL) {
                    Text("Weather data sources", comment: "Link to the legal attribution of weather data")
                }
                .font(.caption)
            }
        }
        .task {
            guard HeatService.isAvailable, attribution == nil else { return }
            attribution = try? await WeatherService.shared.attribution
        }
    }
}
```

`src/HydroBar/HydroBarUI/GoalBonusMention.swift` :

```swift
//
//  GoalBonusMention.swift
//  HydroBar
//
//  Sous l'anneau, une mention discrète du bonus accepté du jour (spec
//  Santé § 4.3) : « dont +40 cl aujourd'hui », et « Retirer ». iPhone et
//  Mac : le Mac reçoit le bonus par la synchro sans savoir d'où il vient.
//

import SwiftUI

struct GoalBonusMention: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        let bonus = manager.todayGoalBonusMl
        if bonus > 0 {
            HStack(spacing: 8) {
                Text(verbatim: String(format: String(localized: "including %@ today",
                                                     comment: "Under the ring: today's accepted goal bonus; %@ is like +40 cl"),
                                      "+" + manager.displayValue(for: bonus)))
                Button(String(localized: "Remove", comment: "Button: remove data or today's goal bonus")) {
                    manager.removeTodayGoalBonus()
                }
                .buttonStyle(.borderless)
                .disabled(manager.isLogReadOnly)
            }
            .modifier(GoalBonusMentionStyle())
        }
    }
}

private struct GoalBonusMentionStyle: ViewModifier {
    func body(content: Content) -> some View {
        #if os(iOS)
        content
            .font(BrandFonts.text(13, weight: .medium, relativeTo: .footnote))
            .foregroundStyle(Brand.labelOnDark2)
            .tint(Brand.waterLight)
        #else
        content
            .font(Theme.Font.caption)
            .foregroundStyle(.secondary)
        #endif
    }
}
```

Dans `src/HydroBar/HydroBariOS/TodayView.swift` :
- après `@StateObject private var celebrator = GoalCelebrator()`, ajouter :

```swift
    /// La proposition d'objectif adaptatif (spec Santé § 4.2).
    @ObservedObject private var bonusCenter: GoalBonusCenter
```

- dans `init(manager:initialSheet:isCovered:onShowDashboard:)`, après `self.onShowDashboard = onShowDashboard`, ajouter :

```swift
        _bonusCenter = ObservedObject(wrappedValue: GoalBonusCenter.shared)
```

- dans `pane`, remplacer :

```swift
                        ring
                        caption
```

par :

```swift
                        ring
                        caption
                        GoalBonusMention(manager: manager)
                        if let proposal = bonusCenter.proposal {
                            GoalBonusPlate(item: proposal, format: manager.displayValue(for:),
                                           onAdd: { bonusCenter.accept(proposal) },
                                           onDismiss: { bonusCenter.dismiss(proposal) })
                        }
```

- dans `pane`, après `.environment(\.colorScheme, .dark)`, ajouter :

```swift
        .task { bonusCenter.update() }
        // « Retirer » (ici ou sur le Mac) ferme les propositions du jour.
        .onChange(of: manager.todayGoalBonusMl) { _, _ in bonusCenter.update() }
```

Dans `src/HydroBar/HydroBar/MainView.swift`, `MainContentView.body`, remplacer :

```swift
            ProgressRingView(manager: manager)
                .padding(.top, 20)
```

par :

```swift
            ProgressRingView(manager: manager)
                .padding(.top, 20)

            // Bonus d'objectif accepté sur l'iPhone (synchronisé).
            GoalBonusMention(manager: manager)
                .padding(.top, -12)
```

- [ ] **Step 7: réglages Objectif adaptatif**

`src/HydroBar/HydroBariOS/AdaptiveGoalSettingsForm.swift` :

```swift
//
//  AdaptiveGoalSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Objectif adaptatif (spec Santé § 4.3) : Sport et Chaleur,
//  éteints par défaut. Montants et seuils non réglables en v1. Profil
//  médical : les deux interrupteurs sont remplacés par un rappel.
//

import SwiftUI
import UIKit

struct AdaptiveGoalSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    @ObservedObject private var heatService = HeatService.shared
    @AppStorage(DeviceOnlyKeys.adaptiveSport) private var sport = false
    @AppStorage(DeviceOnlyKeys.adaptiveHeat) private var heat = false

    var body: some View {
        Form {
            if manager.isMedicalProfile {
                Section {
                    Text("Follow your doctor's goal.", comment: "Adaptive goal settings with a medical reason")
                } footer: {
                    Text("With a medical reason, HydroBar never changes your goal on its own.",
                         comment: "Adaptive goal settings footer with a medical reason")
                }
            } else {
                sportSection
                heatSection
            }
        }
        .navigationTitle(Text("Adaptive Goal", comment: "Settings section: adaptive goal"))
    }

    private var sportSection: some View {
        Section {
            Toggle(isOn: Binding(get: { sport }, set: setSport)) {
                Text("Exercise", comment: "Toggle: goal bonus after workouts")
                Text(verbatim: String(format: String(localized: "About %@ more per hour of exercise from 20 minutes, %@ per hour of walking or hiking from 45 minutes.",
                                                     comment: "Exercise bonus explanation; %@ are amounts"),
                                      manager.displayValue(for: GoalBonus.sportMlPerHour),
                                      manager.displayValue(for: GoalBonus.walkingMlPerHour)))
            }
            .disabled(!HealthAccess.isAvailable)
            if !HealthAccess.isAvailable {
                Text("Health isn't available in this version of HydroBar.",
                     comment: "Health settings footer in builds without HealthKit")
                    .foregroundStyle(.secondary)
            }
        } footer: {
            Text(verbatim: String(format: String(localized: "HydroBar suggests, you decide: nothing changes without a tap. Up to %@ a day.",
                                                 comment: "Adaptive goal footer; %@ is the daily cap"),
                                  manager.displayValue(for: GoalBonus.capMl)))
        }
    }

    private var heatSection: some View {
        Section {
            Toggle(isOn: Binding(get: { heat }, set: setHeat)) {
                Text("Heat", comment: "Toggle: goal bonus on hot days")
                Text(verbatim: String(format: String(localized: "%1$@ from %2$@, %3$@ from %4$@. HydroBar uses your approximate location once a day and never stores it.",
                                                     comment: "Heat bonus explanation; amounts and temperatures"),
                                      "+" + manager.displayValue(for: GoalBonus.warmBonusMl),
                                      GoalBonus.temperatureText(celsius: Double(GoalBonus.warmCelsius)),
                                      "+" + manager.displayValue(for: GoalBonus.hotBonusMl),
                                      GoalBonus.temperatureText(celsius: Double(GoalBonus.hotCelsius))))
            }
            .disabled(!HeatService.isAvailable)
            if heat && heatService.isDenied {
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                } label: {
                    Text("Location is turned off for HydroBar in Settings.",
                         comment: "Shown when the heat bonus is on but location access is denied")
                        .foregroundStyle(Theme.warning)
                }
            }
            if !HeatService.isAvailable {
                Text("Weather isn't available in this version of HydroBar.",
                     comment: "Adaptive goal settings in builds without WeatherKit")
                    .foregroundStyle(.secondary)
            }
        } footer: {
            WeatherAttributionView()
        }
    }

    /// Sport demande la lecture des entraînements au moment où on l'active.
    private func setSport(_ isOn: Bool) {
        guard isOn else {
            sport = false
            GoalBonusCenter.shared.update()
            return
        }
        Task {
            sport = await HealthAccess.requestWorkoutAccess()
            await GoalBonusCenter.shared.refresh()
        }
    }

    /// Chaleur demande la position « Quand l'app est active », en précision
    /// réduite. Le cache du jour est vidé : la météo est relue tout de suite.
    private func setHeat(_ isOn: Bool) {
        heat = isOn
        UserDefaults.standard.removeObject(forKey: DeviceOnlyKeys.heatCache)
        if isOn { heatService.requestAuthorization() }
        Task { await GoalBonusCenter.shared.refresh() }
    }
}

#Preview {
    NavigationStack { AdaptiveGoalSettingsForm(manager: .shared) }
}
```

Remplacer tout le contenu de `src/HydroBar/HydroBariOS/SantePage.swift` par :

```swift
//
//  SantePage.swift
//  HydroBariOS
//
//  Les pages de réglages du sous-projet Santé, dans l'ordre de leur section.
//  `-HBSettings health|adaptive|programs|challenges` (Debug) en ouvre une
//  directement, pour les captures.
//

import SwiftUI

enum SantePage: String, CaseIterable, Hashable, Identifiable {
    case health
    case adaptive

    var id: String { rawValue }

    @MainActor @ViewBuilder
    var label: some View {
        switch self {
        case .health:
            Label { Text("Health", comment: "Settings section: Apple Health") } icon: { Image(systemName: "heart.fill") }
        case .adaptive:
            Label { Text("Adaptive Goal", comment: "Settings section: adaptive goal") }
                icon: { Image(systemName: "chart.line.uptrend.xyaxis") }
        }
    }

    @MainActor @ViewBuilder
    func destination(manager: HydrationManager) -> some View {
        switch self {
        case .health: HealthSettingsForm()
        case .adaptive: AdaptiveGoalSettingsForm(manager: manager)
        }
    }
}
```

- [ ] **Step 8: Info.plist, texte de localisation, entitlement WeatherKit**

Dans `src/HydroBar/HydroBariOS/Info.plist`, après la clé `NSHealthUpdateUsageDescription` et sa valeur, ajouter :

```xml
	<key>HBWeatherKitEnabled</key>
	<string>$(CODE_SIGNING_ALLOWED)</string>
	<key>NSLocationWhenInUseUsageDescription</key>
	<string>HydroBar uses your approximate location once a day to get the day's highest temperature. Your location is never stored.</string>
	<key>NSLocationDefaultAccuracyReduced</key>
	<true/>
```

```bash
cat > build/infoplist-t6.json <<'EOF'
[
  {"key": "NSLocationWhenInUseUsageDescription", "comment": "Info.plist: why HydroBar uses the approximate location (heat bonus)",
   "de": "HydroBar nutzt einmal am Tag deinen ungefähren Standort, um die Höchsttemperatur des Tages abzurufen. Dein Standort wird nie gespeichert.",
   "es": "HydroBar usa tu ubicación aproximada una vez al día para obtener la temperatura máxima. Tu ubicación nunca se guarda.",
   "fr": "HydroBar utilise votre position approximative une fois par jour pour connaître la température maximale. Votre position n'est jamais enregistrée.",
   "it": "HydroBar usa la tua posizione approssimativa una volta al giorno per conoscere la temperatura massima. La tua posizione non viene mai salvata.",
   "ja": "HydroBarは1日1回おおよその位置情報を使って、その日の最高気温を取得します。位置情報が保存されることはありません。",
   "nl": "HydroBar gebruikt één keer per dag je geschatte locatie om de hoogste temperatuur van de dag op te halen. Je locatie wordt nooit bewaard.",
   "pt": "O HydroBar usa sua localização aproximada uma vez por dia para obter a temperatura máxima. Sua localização nunca é salva.",
   "zh-Hans": "HydroBar 每天使用一次你的大致位置来获取当天的最高气温。你的位置从不会被保存。"}
]
EOF
python3 -I src/scripts/add-strings.py src/HydroBar/HydroBariOS/InfoPlist.xcstrings < build/infoplist-t6.json
```

Dans `src/HydroBar/HydroBariOS/HydroBariOS.entitlements`, avant `</dict>`, ajouter :

```xml
	<key>com.apple.developer.weatherkit</key>
	<true/>
```

- [ ] **Step 9: chaînes**

Clés réutilisées : « Add », « No Thanks », « Remove » (Task 5), « Health isn't available in this version of HydroBar. » (Task 5). `build/strings-t6.json` :

```json
[
  {"key": "Adaptive Goal", "comment": "Settings section: adaptive goal",
   "de": "Adaptives Ziel", "es": "Objetivo adaptable", "fr": "Objectif adaptatif", "it": "Obiettivo adattivo",
   "ja": "目標の自動調整", "nl": "Aanpasbaar doel", "pt": "Meta adaptável", "zh-Hans": "自适应目标"},
  {"key": "Exercise", "comment": "Toggle: goal bonus after workouts",
   "de": "Sport", "es": "Ejercicio", "fr": "Sport", "it": "Sport", "ja": "運動", "nl": "Sport", "pt": "Exercício", "zh-Hans": "运动"},
  {"key": "About %@ more per hour of exercise from 20 minutes, %@ per hour of walking or hiking from 45 minutes.",
   "comment": "Exercise bonus explanation; %@ are amounts",
   "de": "Etwa %@ mehr pro Stunde Sport ab 20 Minuten, %@ pro Stunde Gehen oder Wandern ab 45 Minuten.",
   "es": "Unos %@ más por hora de ejercicio a partir de 20 minutos, %@ por hora de caminata o senderismo a partir de 45 minutos.",
   "fr": "Environ %@ de plus par heure de sport dès 20 minutes, %@ par heure de marche ou de randonnée dès 45 minutes.",
   "it": "Circa %@ in più per ora di sport da 20 minuti, %@ per ora di camminata o escursione da 45 minuti.",
   "ja": "運動20分以上で1時間あたり約%@、ウォーキングやハイキング45分以上で1時間あたり約%@を追加します。",
   "nl": "Ongeveer %@ extra per uur sport vanaf 20 minuten, %@ per uur wandelen of hiken vanaf 45 minuten.",
   "pt": "Cerca de %@ a mais por hora de exercício a partir de 20 minutos, %@ por hora de caminhada ou trilha a partir de 45 minutos.",
   "zh-Hans": "运动 20 分钟起，每小时约多 %@；步行或徒步 45 分钟起，每小时约多 %@。"},
  {"key": "Heat", "comment": "Toggle: goal bonus on hot days",
   "de": "Hitze", "es": "Calor", "fr": "Chaleur", "it": "Caldo", "ja": "暑さ", "nl": "Hitte", "pt": "Calor", "zh-Hans": "高温"},
  {"key": "%1$@ from %2$@, %3$@ from %4$@. HydroBar uses your approximate location once a day and never stores it.",
   "comment": "Heat bonus explanation; amounts and temperatures",
   "de": "%1$@ ab %2$@, %3$@ ab %4$@. HydroBar nutzt einmal am Tag deinen ungefähren Standort und speichert ihn nie.",
   "es": "%1$@ desde %2$@, %3$@ desde %4$@. HydroBar usa tu ubicación aproximada una vez al día y nunca la guarda.",
   "fr": "%1$@ dès %2$@, %3$@ dès %4$@. HydroBar utilise votre position approximative une fois par jour et ne l'enregistre jamais.",
   "it": "%1$@ da %2$@, %3$@ da %4$@. HydroBar usa la tua posizione approssimativa una volta al giorno e non la salva mai.",
   "ja": "%2$@以上で%1$@、%4$@以上で%3$@。HydroBarは1日1回おおよその位置情報を使い、保存はしません。",
   "nl": "%1$@ vanaf %2$@, %3$@ vanaf %4$@. HydroBar gebruikt één keer per dag je geschatte locatie en bewaart die nooit.",
   "pt": "%1$@ a partir de %2$@, %3$@ a partir de %4$@. O HydroBar usa sua localização aproximada uma vez por dia e nunca a salva.",
   "zh-Hans": "%2$@ 起 %1$@，%4$@ 起 %3$@。HydroBar 每天使用一次你的大致位置，且从不保存。"},
  {"key": "HydroBar suggests, you decide: nothing changes without a tap. Up to %@ a day.", "comment": "Adaptive goal footer; %@ is the daily cap",
   "de": "HydroBar schlägt vor, du entscheidest: Ohne Tippen ändert sich nichts. Höchstens %@ pro Tag.",
   "es": "HydroBar propone y tú decides: nada cambia sin un toque. Hasta %@ al día.",
   "fr": "HydroBar propose, vous décidez : rien ne change sans un geste. Jusqu'à %@ par jour.",
   "it": "HydroBar propone, tu decidi: niente cambia senza un tocco. Fino a %@ al giorno.",
   "ja": "HydroBarは提案するだけで、決めるのはあなたです。タップしない限り何も変わりません。1日最大%@。",
   "nl": "HydroBar stelt voor, jij beslist: niets verandert zonder een tik. Maximaal %@ per dag.",
   "pt": "O HydroBar sugere, você decide: nada muda sem um toque. Até %@ por dia.",
   "zh-Hans": "HydroBar 只提建议，由你决定：不点按就不会有任何改变。每天最多 %@。"},
  {"key": "Follow your doctor's goal.", "comment": "Adaptive goal settings with a medical reason",
   "de": "Folge dem Ziel, das dir deine Ärztin oder dein Arzt gegeben hat.", "es": "Sigue el objetivo de tu médico.",
   "fr": "Suivez l'objectif de votre médecin.", "it": "Segui l'obiettivo del tuo medico.", "ja": "医師が示した目標に従ってください。",
   "nl": "Volg het doel van je arts.", "pt": "Siga a meta do seu médico.", "zh-Hans": "请遵循医生给你的目标。"},
  {"key": "With a medical reason, HydroBar never changes your goal on its own.", "comment": "Adaptive goal settings footer with a medical reason",
   "de": "Bei einem medizinischen Grund ändert HydroBar dein Ziel nie von selbst.",
   "es": "Con un motivo médico, HydroBar nunca cambia tu objetivo por su cuenta.",
   "fr": "Pour une raison médicale, HydroBar ne propose jamais de changer votre objectif.",
   "it": "Per un motivo medico, HydroBar non cambia mai l'obiettivo da solo.",
   "ja": "医療上の理由がある場合、HydroBarが目標を自動で変えることはありません。",
   "nl": "Bij een medische reden past HydroBar je doel nooit zelf aan.",
   "pt": "Com um motivo médico, o HydroBar nunca muda sua meta sozinho.",
   "zh-Hans": "如因医疗原因使用，HydroBar 绝不会自行更改你的目标。"},
  {"key": "Location is turned off for HydroBar in Settings.", "comment": "Shown when the heat bonus is on but location access is denied",
   "de": "Die Ortung ist für HydroBar in den Einstellungen ausgeschaltet.", "es": "La ubicación está desactivada para HydroBar en Ajustes.",
   "fr": "La localisation est désactivée pour HydroBar dans Réglages.", "it": "La localizzazione è disattivata per HydroBar in Impostazioni.",
   "ja": "設定でHydroBarの位置情報がオフになっています。", "nl": "Locatie staat uit voor HydroBar in Instellingen.",
   "pt": "A localização está desativada para o HydroBar nos Ajustes.", "zh-Hans": "已在“设置”中关闭 HydroBar 的定位权限。"},
  {"key": "Weather isn't available in this version of HydroBar.", "comment": "Adaptive goal settings in builds without WeatherKit",
   "de": "Wetter ist in dieser Version von HydroBar nicht verfügbar.", "es": "El tiempo no está disponible en esta versión de HydroBar.",
   "fr": "La météo n'est pas disponible dans cette version de HydroBar.", "it": "Il meteo non è disponibile in questa versione di HydroBar.",
   "ja": "このバージョンのHydroBarでは天気を利用できません。", "nl": "Weer is niet beschikbaar in deze versie van HydroBar.",
   "pt": "O clima não está disponível nesta versão do HydroBar.", "zh-Hans": "此版本的 HydroBar 无法使用天气。"},
  {"key": "including %@ today", "comment": "Under the ring: today's accepted goal bonus; %@ is like +40 cl",
   "de": "davon %@ heute", "es": "incluidos %@ hoy", "fr": "dont %@ aujourd'hui", "it": "di cui %@ oggi",
   "ja": "うち今日の追加分 %@", "nl": "waarvan %@ vandaag", "pt": "incluindo %@ hoje", "zh-Hans": "含今日追加 %@"},
  {"key": "Weather data sources", "comment": "Link to the legal attribution of weather data",
   "de": "Quellen der Wetterdaten", "es": "Fuentes de datos meteorológicos", "fr": "Sources des données météo",
   "it": "Fonti dei dati meteo", "ja": "気象データの提供元", "nl": "Bronnen van weergegevens", "pt": "Fontes dos dados meteorológicos",
   "zh-Hans": "天气数据来源"}
]
```

Run: ADD_STRINGS avec `build/strings-t6.json`, puis STRINGS.

- [ ] **Step 10: compiler et capturer**

Run: BUILD_IOS, BUILD_APPSTORE — `BUILD SUCCEEDED` (la mention compile aussi sur Mac). Puis SIM et :

```bash
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo -HBBonus workout && sleep 5
xcrun simctl io $DEV screenshot build/t6-plate-workout.png
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBDrinks demo -HBBonus heat && sleep 5
xcrun simctl io $DEV screenshot build/t6-plate-heat.png
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBScreen settings -HBSettings adaptive && sleep 5
xcrun simctl io $DEV screenshot build/t6-adaptive.png
```

Lire les trois captures : plaque sous la légende de l'anneau (« 45 min workout · +40 cl today? » ou équivalent selon la langue du simulateur), « Non merci » et « Ajouter » lisibles ; la plaque Chaleur n'a pas de marque Météo (build non signé, attendu) ; les réglages montrent Sport et Chaleur grisés avec leurs messages « n'est pas disponible ». Toucher « Ajouter » au simulateur (facultatif) : la mention « including +40 cl today » apparaît sous l'anneau et l'objectif passe de 2 L à 2,4 L.

- [ ] **Step 11: Vérifier que tout passe**

Run: TEST puis COUNT — **565** tests (563 + 2). GUARDS (WeatherKit et CoreLocation seulement dans `HydroBariOS/`), LINT, LINT_NEW, STRINGS.

- [ ] **Step 12: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sante" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/SanteDebug.swift src/HydroBar/HydroBariOS/WorkoutObserver.swift \
  src/HydroBar/HydroBariOS/HeatService.swift src/HydroBar/HydroBariOS/GoalBonusCenter.swift \
  src/HydroBar/HydroBariOS/GoalBonusPlate.swift src/HydroBar/HydroBariOS/AdaptiveGoalSettingsForm.swift \
  src/HydroBar/HydroBarUI/GoalBonusMention.swift src/HydroBar/HydroBariOS/SanteRefresh.swift \
  src/HydroBar/HydroBariOS/SantePage.swift src/HydroBar/HydroBariOS/TodayView.swift src/HydroBar/HydroBar/MainView.swift \
  src/HydroBar/HydroBariOS/Info.plist src/HydroBar/HydroBariOS/InfoPlist.xcstrings \
  src/HydroBar/HydroBariOS/HydroBariOS.entitlements src/HydroBar/HydroBarShared/Localizable.xcstrings \
  src/HydroBar/HydroBarTests/SanteDebugTests.swift
git commit -m "$(cat <<'EOF'
Objectif adaptatif : bonus Sport et Chaleur proposés d'un geste

Les séances du jour (Santé) et la maximale du jour (WeatherKit, position
approximative jamais stockée) alimentent une plaque calme sur Aujourd'hui,
avec Ajouter et Non merci. Le bonus accepté s'affiche sous l'anneau sur
iPhone et Mac, avec Retirer. Réglages › Objectif adaptatif, éteint par
défaut, masqué pour le profil médical.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Task 7 : Programmes — réglages iPhone et Mac, « Après le sport » et sa notification

**Files:**
- Create: `src/HydroBar/HydroBarCore/WorkoutReminder.swift`
- Modify: `src/HydroBar/HydroBarCore/ReminderPlanner+Programs.swift` (`leadText`)
- Modify: `src/HydroBar/HydroBariOS/WorkoutObserver.swift` (réécrit en entier ci-dessous)
- Modify: `src/HydroBar/HydroBarShared/HydrationManager+Notifications.swift` (catégories « Après le sport », `reminderCategory` interne)
- Modify: `src/HydroBar/HydroBariOS/AppDelegate.swift` (observateur au lancement, action « Ajouter … à l'objectif du jour »)
- Modify: `src/HydroBar/HydroBariOS/AdaptiveGoalSettingsForm.swift` (`setSport` relance l'observation)
- Modify: `src/HydroBar/HydroBariOS/SanteRefresh.swift`, `src/HydroBar/HydroBariOS/SantePage.swift`
- Create: `src/HydroBar/HydroBariOS/ProgramsSettingsForm.swift`
- Create: `src/HydroBar/HydroBar/ProgramsSettingsCard.swift`
- Modify: `src/HydroBar/HydroBar/RemindersSettingsPage.swift`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (12 clés)
- Test: `src/HydroBar/HydroBarTests/WorkoutReminderTests.swift`

**Interfaces:**
- Consumes: `GoalBonus.amountMl/compute/proposals/isProposalTime/durationText`, `GoalBonusDecisions`, `ActiveWindow`, `DeviceOnlyKeys` (Task 1) ; `ReminderSchedule.identifierPrefix`, `ReminderPrograms` (Task 3) ; `reminderPrograms`, `setWakeProgram`, `setBedtimeProgram`, `setBedtimeLead(minutes:)`, `workoutProgramEnabled`, `todayActiveWindow`, `isMedicalProfile`, `todayGoalBonusMl`, `goalBonusDecisions(now:)`, `acceptGoalBonus(key:amountMl:)` (Task 4) ; `HealthAccess` (Task 5) ; `GoalBonusCenter`, `WorkoutObserver.todayWorkouts/bonusWorkout` (Task 6) ; manager : `remindersActive`, `isQuietMode`, `remindersSnoozedUntil`, `displayValue(for:)`, `NotificationID.thread`, `presetVolumesMl`.
- Produces:
  - `enum WorkoutReminder { struct Content: Equatable { let body: String; let bonus: GoalBonus.Item? }; static let identifierPrefix = "HYDRATION_REMINDER_WORKOUT_"; static let bonusAction = "ADD_GOAL_BONUS"; static let bonusCategoryPrefix = "WORKOUT_BONUS_"; static let bonusKeyInfo = "bonusKey"; static let bonusMlInfo = "bonusMl"; static let seenLimit = 50; static let bonusAmounts: [Double]; static func categoryIdentifier(bonusMl: Double) -> String; static func content(for: GoalBonus.Workout, now: Date, window: ActiveWindow, sportBonusOn: Bool, isMedical: Bool, acceptedMl: Double, decisions: GoalBonusDecisions, format: (Double) -> String) -> Content?; static func remember(_: String, in: [String]) -> [String] }`
  - `ReminderPrograms.leadText(minutes: Int) -> String`
  - `WorkoutObserver.isNeeded: Bool`, `WorkoutObserver.updateObservation()`, `WorkoutObserver.workoutsDidChange(now: Date = Date()) async`
  - `HydrationManager.reminderCategory: String` (n'est plus `private`)
  - `struct ProgramsSettingsForm: View` (iPhone), `struct ProgramsSettingsCard: View` (Mac) ; `SantePage.programs`

- [ ] **Step 1: Écrire les tests qui échouent**

`src/HydroBar/HydroBarTests/WorkoutReminderTests.swift` :

```swift
//
//  WorkoutReminderTests.swift
//  HydroBarTests
//
//  « Après le sport » (spec Santé § 5.3) : séance éligible, garde de fin de
//  journée, bonus seulement si Sport est actif, profil médical, registre.
//

import Testing
import Foundation
@testable import HydroBar

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private func at(_ hour: Int, _ minute: Int = 0) -> Date {
    paris.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: hour, minute: minute))!
}

private let window = ActiveWindow(start: at(8), end: at(22))
private let fresh = GoalBonusDecisions(day: "2026-12-14", keys: [], closed: false)
private let format: (Double) -> String = { "\(Int($0)) ml" }
private let run45 = GoalBonus.Workout(id: "w1", kind: .other, minutes: 45)

private func content(_ workout: GoalBonus.Workout = run45, now: Date = at(12), sport: Bool = true, medical: Bool = false,
                     accepted: Double = 0, decisions: GoalBonusDecisions = fresh) -> WorkoutReminder.Content? {
    WorkoutReminder.content(for: workout, now: now, window: window, sportBonusOn: sport, isMedical: medical,
                            acceptedMl: accepted, decisions: decisions, format: format)
}

@Test func workoutReminderSkipsShortAndLateWorkouts() {
    #expect(content(GoalBonus.Workout(id: "w2", kind: .other, minutes: 15)) == nil)
    #expect(content(now: at(20, 30)) == nil)
    #expect(content(now: at(7)) == nil)
    #expect(content()?.body.contains("400 ml") == true)
}

@Test func workoutReminderOffersTheBonusWhenSportIsOn() {
    #expect(content()?.bonus == GoalBonus.Item(source: .workout(id: "w1", kind: .other, minutes: 45), amountMl: 400))
    #expect(content(sport: false)?.bonus == nil)
    #expect(content(accepted: 800)?.bonus?.amountMl == 200)
    var decided = fresh
    decided.insert("workout:w1")
    #expect(content(decisions: decided)?.bonus == nil)
    #expect(WorkoutReminder.categoryIdentifier(bonusMl: 400) == "WORKOUT_BONUS_400")
    #expect(WorkoutReminder.bonusAmounts.count == 20)
}

@Test func workoutReminderMedicalGetsTheDrinkWithoutBonus() {
    // Un verre, pas un objectif : le rappel « buvez » reste envoyé.
    let medical = content(medical: true)
    #expect(medical != nil)
    #expect(medical?.bonus == nil)
}

@Test func workoutReminderRemembersFiftySeenWorkouts() {
    var seen: [String] = []
    for index in 0..<60 {
        seen = WorkoutReminder.remember("w\(index)", in: seen)
    }
    #expect(seen.count == 50)
    #expect(seen.first == "w10")
    #expect(WorkoutReminder.remember("w59", in: seen) == seen)
    #expect(WorkoutReminder.identifierPrefix == "HYDRATION_REMINDER_WORKOUT_")
}
```

- [ ] **Step 2: Vérifier qu'ils échouent**

Run: TEST
Expected: FAIL à la compilation (`cannot find 'WorkoutReminder' in scope`).

- [ ] **Step 3: `WorkoutReminder` et le texte de l'avance du coucher**

`src/HydroBar/HydroBarCore/WorkoutReminder.swift` :

```swift
//
//  WorkoutReminder.swift
//  HydroBar
//
//  La notification « Après le sport » (spec Santé § 5.3) : « Belle séance de
//  45 min · buvez 40 cl », avec l'action « Ajouter 40 cl à l'objectif du
//  jour » si le bonus Sport est actif. Ni dans les deux dernières heures
//  actives, ni hors des heures actives. Profil médical : le rappel de boire
//  part, sans bonus. Le texte ne dit jamais « tout de suite » : iOS ne
//  garantit pas l'heure de la livraison en arrière-plan.
//

import Foundation

enum WorkoutReminder {
    struct Content: Equatable {
        let body: String
        /// Bonus proposé en action, `nil` sans bonus.
        let bonus: GoalBonus.Item?
    }

    /// Commence par le préfixe des rappels : le ménage des rappels livrés le
    /// range avec les autres.
    static let identifierPrefix = "\(ReminderSchedule.identifierPrefix)_WORKOUT_"
    static let bonusAction = "ADD_GOAL_BONUS"
    static let bonusCategoryPrefix = "WORKOUT_BONUS_"
    static let bonusKeyInfo = "bonusKey"
    static let bonusMlInfo = "bonusMl"
    static let seenLimit = 50
    /// Montants possibles d'un bonus (multiples de 50 ml jusqu'au plafond) :
    /// une catégorie par montant, dont l'action porte le montant dans son titre.
    static let bonusAmounts: [Double] = Array(stride(from: GoalBonus.stepMl, through: GoalBonus.capMl, by: GoalBonus.stepMl))

    static func categoryIdentifier(bonusMl: Double) -> String {
        bonusCategoryPrefix + String(Int(bonusMl))
    }

    /// `nil` si la séance n'est pas éligible ou si l'heure ne s'y prête pas.
    static func content(for workout: GoalBonus.Workout, now: Date, window: ActiveWindow, sportBonusOn: Bool,
                        isMedical: Bool, acceptedMl: Double, decisions: GoalBonusDecisions,
                        format: (Double) -> String) -> Content? {
        guard let amount = GoalBonus.amountMl(for: workout), GoalBonus.isProposalTime(now: now, window: window) else {
            return nil
        }
        var bonus: GoalBonus.Item?
        if sportBonusOn {
            let items = GoalBonus.compute(workouts: [workout], temperatureMaxC: nil,
                                          settings: GoalBonus.Settings(sport: true, heat: false, isMedical: isMedical))
            bonus = GoalBonus.proposals(from: items, acceptedMl: acceptedMl, decisions: decisions).first
        }
        let body = String(format: String(localized: "Nice %@ workout · drink %@.",
                                         comment: "After-workout reminder; first %@ is a duration (45 min), second an amount"),
                          GoalBonus.durationText(minutes: workout.minutes), format(amount))
        return Content(body: body, bonus: bonus)
    }

    /// Registre des séances déjà vues : une séance ne donne qu'une notification.
    static func remember(_ id: String, in seen: [String]) -> [String] {
        guard !seen.contains(id) else { return seen }
        return Array((seen + [id]).suffix(seenLimit))
    }
}
```

À la fin de `src/HydroBar/HydroBarCore/ReminderPlanner+Programs.swift`, ajouter :

```swift

extension ReminderPrograms {
    /// « 45 min avant la fin de la journée », pour le choix de l'avance.
    static func leadText(minutes: Int) -> String {
        String(format: String(localized: "%@ before the end of the day",
                              comment: "Bedtime program lead choice; %@ is a duration (45 min)"),
               GoalBonus.durationText(minutes: minutes))
    }
}
```

Run: TEST_ONE avec les 4 fonctions `workoutReminder…()` — 4 ✔.

- [ ] **Step 4: l'observateur des entraînements**

Remplacer tout le contenu de `src/HydroBar/HydroBariOS/WorkoutObserver.swift` par :

```swift
//
//  WorkoutObserver.swift
//  HydroBariOS
//
//  Les entraînements de Santé (spec Santé § 3.4, 5.3). Seules les séances
//  terminées aujourd'hui comptent, réduites à leur type et leur durée ;
//  aucune n'est stockée ni synchronisée. Une `HKObserverQuery` avec
//  livraison immédiate en arrière-plan réveille l'app à la fin d'une séance ;
//  une requête ancrée lit alors les nouvelles séances (ancre gardée sur
//  l'appareil). Lues seulement si Sport ou « Après le sport » est actif.
//

import HealthKit
import UserNotifications

@MainActor
final class WorkoutObserver {
    static let shared = WorkoutObserver()

    private let defaults = UserDefaults.standard
    private var observerQuery: HKObserverQuery?

    var isNeeded: Bool {
        defaults.bool(forKey: DeviceOnlyKeys.adaptiveSport) || defaults.bool(forKey: DeviceOnlyKeys.programWorkout)
    }

    // MARK: - Séances du jour

    /// Séances terminées aujourd'hui, de la plus ancienne à la plus récente.
    func todayWorkouts(now: Date = Date()) async -> [GoalBonus.Workout] {
        guard HealthAccess.isAvailable else { return [] }
        let start = Calendar.current.startOfDay(for: now)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: now, options: [.strictEndDate])
        let descriptor = HKSampleQueryDescriptor(predicates: [.workout(predicate)],
                                                 sortDescriptors: [SortDescriptor(\.endDate)])
        guard let workouts = try? await descriptor.result(for: HealthAccess.store) else { return [] }
        return workouts.map(Self.bonusWorkout)
    }

    static func bonusWorkout(_ workout: HKWorkout) -> GoalBonus.Workout {
        let type = workout.workoutActivityType
        return GoalBonus.Workout(id: workout.uuid.uuidString,
                                 kind: type == .walking || type == .hiking ? .walking : .other,
                                 minutes: Int(workout.duration / 60))
    }

    // MARK: - Observation

    /// Au lancement (y compris un lancement en arrière-plan par Santé) et
    /// quand Sport ou « Après le sport » change.
    func updateObservation() {
        guard HealthAccess.isAvailable else { return }
        if isNeeded { start() } else { stop() }
    }

    private func start() {
        guard observerQuery == nil else { return }
        let query = HKObserverQuery(sampleType: HKObjectType.workoutType(), predicate: nil) { @Sendable _, completion, error in
            Task { @MainActor in
                if error == nil { await WorkoutObserver.shared.workoutsDidChange() }
                completion()
            }
        }
        HealthAccess.store.execute(query)
        observerQuery = query
        Task {
            try? await HealthAccess.store.enableBackgroundDelivery(for: HKObjectType.workoutType(), frequency: .immediate)
        }
    }

    private func stop() {
        guard let query = observerQuery else { return }
        HealthAccess.store.stop(query)
        observerQuery = nil
        Task { try? await HealthAccess.store.disableBackgroundDelivery(for: HKObjectType.workoutType()) }
    }

    /// Nouvelles séances depuis l'ancre. Au premier passage, l'historique
    /// existant fixe l'ancre sans rien notifier.
    func workoutsDidChange(now: Date = Date()) async {
        guard HealthAccess.isAvailable else { return }
        let anchor = loadAnchor()
        let today = HKQuery.predicateForSamples(withStart: Calendar.current.startOfDay(for: now), end: nil, options: [])
        let descriptor = HKAnchoredObjectQueryDescriptor(predicates: [.workout(today)], anchor: anchor)
        guard let result = try? await descriptor.result(for: HealthAccess.store) else { return }
        saveAnchor(result.newAnchor)
        if anchor != nil {
            for workout in result.addedSamples { notifyIfEligible(workout, now: now) }
        }
        await GoalBonusCenter.shared.refresh(now: now)
    }

    // MARK: - « Après le sport »

    private func notifyIfEligible(_ workout: HKWorkout, now: Date) {
        let manager = HydrationManager.shared
        let id = workout.uuid.uuidString
        let seen = defaults.stringArray(forKey: DeviceOnlyKeys.workoutSeenIDs) ?? []
        guard !seen.contains(id) else { return }
        defaults.set(WorkoutReminder.remember(id, in: seen), forKey: DeviceOnlyKeys.workoutSeenIDs)
        // Un rappel comme les autres : coupé avec les rappels, en mode
        // silencieux et pendant une pause.
        guard manager.workoutProgramEnabled, manager.remindersActive, !manager.isQuietMode,
              manager.remindersSnoozedUntil == nil,
              Calendar.current.isDate(workout.endDate, inSameDayAs: now),
              let content = WorkoutReminder.content(for: Self.bonusWorkout(workout), now: now,
                                                    window: manager.todayActiveWindow(now),
                                                    sportBonusOn: defaults.bool(forKey: DeviceOnlyKeys.adaptiveSport),
                                                    isMedical: manager.isMedicalProfile,
                                                    acceptedMl: manager.todayGoalBonusMl,
                                                    decisions: manager.goalBonusDecisions(now: now),
                                                    format: manager.displayValue(for:))
        else { return }

        let notification = UNMutableNotificationContent()
        notification.title = "HydroBar"
        notification.body = content.body
        notification.sound = .default
        notification.threadIdentifier = HydrationManager.NotificationID.thread
        if let bonus = content.bonus, WorkoutReminder.bonusAmounts.contains(bonus.amountMl) {
            notification.categoryIdentifier = WorkoutReminder.categoryIdentifier(bonusMl: bonus.amountMl)
            notification.userInfo = [WorkoutReminder.bonusKeyInfo: bonus.id, WorkoutReminder.bonusMlInfo: bonus.amountMl]
        } else {
            // Toujours les touches rapides.
            notification.categoryIdentifier = manager.reminderCategory
        }
        let request = UNNotificationRequest(identifier: WorkoutReminder.identifierPrefix + id,
                                            content: notification, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    private func loadAnchor() -> HKQueryAnchor? {
        guard let data = defaults.data(forKey: DeviceOnlyKeys.workoutAnchor) else { return nil }
        return try? NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: data)
    }

    private func saveAnchor(_ anchor: HKQueryAnchor) {
        guard let data = try? NSKeyedArchiver.archivedData(withRootObject: anchor, requiringSecureCoding: true) else { return }
        defaults.set(data, forKey: DeviceOnlyKeys.workoutAnchor)
    }
}
```

- [ ] **Step 5: catégories, action et branchements**

Dans `src/HydroBar/HydroBarShared/HydrationManager+Notifications.swift` :
- remplacer `private var reminderCategory: String {` par `var reminderCategory: String {` ;
- dans `refreshNotificationCategories()`, remplacer :

```swift
        UNUserNotificationCenter.current().setNotificationCategories([reminder, bottle])
    }
```

par :

```swift
        var categories: Set<UNNotificationCategory> = [reminder, bottle]
        #if os(iOS)
        categories.formUnion(workoutBonusCategories(presets: presets, snooze: snooze))
        #endif
        UNUserNotificationCenter.current().setNotificationCategories(categories)
    }

    #if os(iOS)
    /// « Après le sport » avec bonus (spec Santé § 5.3) : une catégorie par
    /// montant possible, avec « Ajouter 40 cl à l'objectif du jour » puis les
    /// touches rapides. Reconstruites avec les autres (unité, presets).
    private func workoutBonusCategories(presets: [UNNotificationAction],
                                        snooze: UNNotificationAction) -> [UNNotificationCategory] {
        WorkoutReminder.bonusAmounts.map { amount in
            let add = UNNotificationAction(
                identifier: WorkoutReminder.bonusAction,
                title: String(format: String(localized: "Add %@ to Today's Goal",
                                             comment: "Notification action: add the workout bonus to today's goal; %@ is an amount"),
                              displayValue(for: amount)),
                options: [])
            return UNNotificationCategory(identifier: WorkoutReminder.categoryIdentifier(bonusMl: amount),
                                          actions: [add] + presets + [snooze], intentIdentifiers: [], options: [])
        }
    }
    #endif
```

Dans `src/HydroBar/HydroBariOS/AppDelegate.swift` :
- dans `application(_:didFinishLaunchingWithOptions:)`, avant `return true`, ajouter :

```swift
        // Santé ne réveille l'app pour une séance que si l'observateur est
        // posé pendant le lancement (spec Santé § 3.4).
        MainActor.assumeIsolated { WorkoutObserver.shared.updateObservation() }
```

- remplacer tout `userNotificationCenter(_:didReceive:)` par :

```swift
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        let typedText = (response as? UNTextInputNotificationResponse)?.userText
        let action = response.actionIdentifier
        let userInfo = response.notification.request.content.userInfo
        let bonusKey = userInfo[WorkoutReminder.bonusKeyInfo] as? String
        let bonusMl = userInfo[WorkoutReminder.bonusMlInfo] as? Double
        await MainActor.run {
            if action == WorkoutReminder.bonusAction, let bonusKey, let bonusMl {
                // « Ajouter 40 cl à l'objectif du jour » (après le sport).
                HydrationManager.shared.acceptGoalBonus(key: bonusKey, amountMl: bonusMl)
                GoalBonusCenter.shared.update()
            } else {
                HydrationManager.shared.handleNotificationAction(action, typedText: typedText)
            }
            HydrationManager.shared.flushPendingWrites()
        }
    }
```

Dans `src/HydroBar/HydroBariOS/AdaptiveGoalSettingsForm.swift`, remplacer la fonction `setSport(_:)` par :

```swift
    /// Sport demande la lecture des entraînements au moment où on l'active.
    private func setSport(_ isOn: Bool) {
        guard isOn else {
            sport = false
            WorkoutObserver.shared.updateObservation()
            GoalBonusCenter.shared.update()
            return
        }
        Task {
            sport = await HealthAccess.requestWorkoutAccess()
            WorkoutObserver.shared.updateObservation()
            await GoalBonusCenter.shared.refresh()
        }
    }
```

Dans `src/HydroBar/HydroBariOS/SanteRefresh.swift`, remplacer le corps de `run()` par :

```swift
    static func run() async {
        guard !isRunning else { return }
        isRunning = true
        defer { isRunning = false }
        HealthWriter.shared.startObserving()
        await HealthWriter.shared.reconcile()
        WorkoutObserver.shared.updateObservation()
        await GoalBonusCenter.shared.refresh()
    }
```

- [ ] **Step 6: réglages Programmes (iPhone et Mac)**

`src/HydroBar/HydroBariOS/ProgramsSettingsForm.swift` :

```swift
//
//  ProgramsSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Programmes (spec Santé § 5) : « Au réveil » et « Avant de
//  dormir » (synchronisés avec le Mac), « Après le sport » (iPhone). Tous
//  éteints par défaut.
//

import SwiftUI

struct ProgramsSettingsForm: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        let programs = manager.reminderPrograms
        Form {
            Section {
                Toggle(isOn: Binding(get: { programs.wake }, set: { manager.setWakeProgram($0) })) {
                    Text("When you wake up", comment: "Program toggle: reminder at the start of active hours")
                    Text("A glass of water at the start of your active hours, unless you've already had a drink.",
                         comment: "Explanation of the wake-up program")
                }
                Toggle(isOn: Binding(get: { programs.bedtime }, set: { manager.setBedtimeProgram($0) })) {
                    Text("Before bed", comment: "Program toggle: reminder before the end of active hours")
                    Text("One last glass before your day ends, unless your goal is already reached.",
                         comment: "Explanation of the bedtime program")
                }
                if programs.bedtime {
                    Picker(selection: Binding(get: { programs.bedtimeLeadMinutes },
                                              set: { manager.setBedtimeLead(minutes: $0) })) {
                        ForEach(ReminderPrograms.leadChoices, id: \.self) { minutes in
                            Text(verbatim: ReminderPrograms.leadText(minutes: minutes)).tag(minutes)
                        }
                    } label: {
                        Text("Time", comment: "Picker label: when the bedtime reminder comes")
                    }
                }
            } footer: {
                if !manager.remindersActive {
                    Text("Programs are reminders: turn on reminders to receive them.",
                         comment: "Programs footer when reminders are off")
                }
            }

            Section {
                Toggle(isOn: Binding(get: { manager.workoutProgramEnabled }, set: setWorkout)) {
                    Text("After a workout", comment: "Program toggle: reminder after a workout from Health")
                    Text("When a workout from Health ends, a reminder to drink. iOS may deliver it a little later.",
                         comment: "Explanation of the after-workout program")
                }
                .disabled(!HealthAccess.isAvailable)
                if !HealthAccess.isAvailable {
                    Text("Health isn't available in this version of HydroBar.",
                         comment: "Health settings footer in builds without HealthKit")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(Text("Programs", comment: "Settings section: reminder programs"))
    }

    /// « Après le sport » demande la lecture des entraînements à l'activation.
    private func setWorkout(_ isOn: Bool) {
        guard isOn else {
            manager.workoutProgramEnabled = false
            WorkoutObserver.shared.updateObservation()
            return
        }
        Task {
            manager.workoutProgramEnabled = await HealthAccess.requestWorkoutAccess()
            WorkoutObserver.shared.updateObservation()
        }
    }
}

#Preview {
    NavigationStack { ProgramsSettingsForm(manager: .shared) }
}
```

`src/HydroBar/HydroBar/ProgramsSettingsCard.swift` :

```swift
//
//  ProgramsSettingsCard.swift
//  HydroBar
//
//  Carte « Programmes » de la page Rappels (Mac, spec Santé § 5) : « Au
//  réveil » et « Avant de dormir », synchronisés avec l'iPhone. « Après le
//  sport » n'existe que sur iPhone.
//

import SwiftUI

struct ProgramsSettingsCard: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        let programs = manager.reminderPrograms
        SettingsCard(title: Text("Programs", comment: "Settings section: reminder programs"),
                     footer: manager.remindersActive ? nil
                         : Text("Programs are reminders: turn on reminders to receive them.",
                                comment: "Programs footer when reminders are off")) {
            Toggle(isOn: Binding(get: { programs.wake }, set: { manager.setWakeProgram($0) })) {
                Text("When you wake up", comment: "Program toggle: reminder at the start of active hours")
                Text("A glass of water at the start of your active hours, unless you've already had a drink.",
                     comment: "Explanation of the wake-up program")
            }
            Toggle(isOn: Binding(get: { programs.bedtime }, set: { manager.setBedtimeProgram($0) })) {
                Text("Before bed", comment: "Program toggle: reminder before the end of active hours")
                Text("One last glass before your day ends, unless your goal is already reached.",
                     comment: "Explanation of the bedtime program")
            }
            if programs.bedtime {
                LabeledContent {
                    Picker(selection: Binding(get: { programs.bedtimeLeadMinutes },
                                              set: { manager.setBedtimeLead(minutes: $0) })) {
                        ForEach(ReminderPrograms.leadChoices, id: \.self) { minutes in
                            Text(verbatim: ReminderPrograms.leadText(minutes: minutes)).tag(minutes)
                        }
                    } label: {
                        EmptyView()
                    }
                    .labelsHidden()
                    .fixedSize()
                } label: {
                    Text("Time", comment: "Picker label: when the bedtime reminder comes")
                }
            }
        }
    }
}
```

Dans `src/HydroBar/HydroBar/RemindersSettingsPage.swift`, `body`, remplacer :

```swift
            if manager.remindersActive {
                smartCard
                quietCard
            }
            DaysSettingsSection(manager: manager)
```

par :

```swift
            if manager.remindersActive {
                smartCard
                quietCard
            }
            ProgramsSettingsCard(manager: manager)
            DaysSettingsSection(manager: manager)
```

Remplacer tout le contenu de `src/HydroBar/HydroBariOS/SantePage.swift` par :

```swift
//
//  SantePage.swift
//  HydroBariOS
//
//  Les pages de réglages du sous-projet Santé, dans l'ordre de leur section.
//  `-HBSettings health|adaptive|programs|challenges` (Debug) en ouvre une
//  directement, pour les captures.
//

import SwiftUI

enum SantePage: String, CaseIterable, Hashable, Identifiable {
    case health
    case adaptive
    case programs

    var id: String { rawValue }

    @MainActor @ViewBuilder
    var label: some View {
        switch self {
        case .health:
            Label { Text("Health", comment: "Settings section: Apple Health") } icon: { Image(systemName: "heart.fill") }
        case .adaptive:
            Label { Text("Adaptive Goal", comment: "Settings section: adaptive goal") }
                icon: { Image(systemName: "chart.line.uptrend.xyaxis") }
        case .programs:
            Label { Text("Programs", comment: "Settings section: reminder programs") } icon: { Image(systemName: "alarm.fill") }
        }
    }

    @MainActor @ViewBuilder
    func destination(manager: HydrationManager) -> some View {
        switch self {
        case .health: HealthSettingsForm()
        case .adaptive: AdaptiveGoalSettingsForm(manager: manager)
        case .programs: ProgramsSettingsForm(manager: manager)
        }
    }
}
```

- [ ] **Step 7: chaînes**

Clé réutilisée : « Health isn't available in this version of HydroBar. » (Task 5). `build/strings-t7.json` :

```json
[
  {"key": "Programs", "comment": "Settings section: reminder programs",
   "de": "Programme", "es": "Programas", "fr": "Programmes", "it": "Programmi", "ja": "プログラム", "nl": "Programma's", "pt": "Programas", "zh-Hans": "提醒计划"},
  {"key": "When you wake up", "comment": "Program toggle: reminder at the start of active hours",
   "de": "Beim Aufwachen", "es": "Al despertar", "fr": "Au réveil", "it": "Al risveglio", "ja": "起床時", "nl": "Bij het opstaan", "pt": "Ao acordar", "zh-Hans": "起床时"},
  {"key": "A glass of water at the start of your active hours, unless you've already had a drink.", "comment": "Explanation of the wake-up program",
   "de": "Ein Glas Wasser zu Beginn deiner aktiven Stunden, außer du hast schon etwas getrunken.",
   "es": "Un vaso de agua al empezar tus horas activas, salvo que ya hayas bebido.",
   "fr": "Un verre d'eau au début de vos heures actives, sauf si vous avez déjà bu.",
   "it": "Un bicchiere d'acqua all'inizio delle tue ore attive, a meno che tu non abbia già bevuto.",
   "ja": "アクティブな時間の始まりに水を一杯。すでに飲んでいれば通知しません。",
   "nl": "Een glas water aan het begin van je actieve uren, tenzij je al iets gedronken hebt.",
   "pt": "Um copo de água no início das suas horas ativas, a menos que você já tenha bebido.",
   "zh-Hans": "在活跃时段开始时提醒喝一杯水，如果你已经喝过则不提醒。"},
  {"key": "Before bed", "comment": "Program toggle: reminder before the end of active hours",
   "de": "Vor dem Schlafengehen", "es": "Antes de dormir", "fr": "Avant de dormir", "it": "Prima di dormire", "ja": "寝る前", "nl": "Voor het slapengaan", "pt": "Antes de dormir", "zh-Hans": "睡前"},
  {"key": "One last glass before your day ends, unless your goal is already reached.", "comment": "Explanation of the bedtime program",
   "de": "Ein letztes Glas vor dem Ende deines Tages, außer dein Ziel ist schon erreicht.",
   "es": "Un último vaso antes de que acabe tu día, salvo que ya hayas alcanzado tu objetivo.",
   "fr": "Un dernier verre avant la fin de votre journée, sauf si votre objectif est déjà atteint.",
   "it": "Un ultimo bicchiere prima della fine della giornata, a meno che tu non abbia già raggiunto l'obiettivo.",
   "ja": "1日の終わりの前に最後の一杯。目標を達成済みなら通知しません。",
   "nl": "Nog één glas voor het einde van je dag, tenzij je doel al bereikt is.",
   "pt": "Um último copo antes do fim do seu dia, a menos que sua meta já tenha sido atingida.",
   "zh-Hans": "在一天结束前提醒最后一杯，如果已达成目标则不提醒。"},
  {"key": "%@ before the end of the day", "comment": "Bedtime program lead choice; %@ is a duration (45 min)",
   "de": "%@ vor Tagesende", "es": "%@ antes del final del día", "fr": "%@ avant la fin de la journée", "it": "%@ prima della fine della giornata",
   "ja": "1日の終わりの%@前", "nl": "%@ voor het einde van de dag", "pt": "%@ antes do fim do dia", "zh-Hans": "一天结束前 %@"},
  {"key": "Time", "comment": "Picker label: when the bedtime reminder comes",
   "de": "Zeitpunkt", "es": "Momento", "fr": "Moment", "it": "Momento", "ja": "タイミング", "nl": "Moment", "pt": "Momento", "zh-Hans": "时间"},
  {"key": "After a workout", "comment": "Program toggle: reminder after a workout from Health",
   "de": "Nach dem Training", "es": "Después de entrenar", "fr": "Après le sport", "it": "Dopo l'allenamento", "ja": "ワークアウト後", "nl": "Na het sporten", "pt": "Depois do treino", "zh-Hans": "运动后"},
  {"key": "When a workout from Health ends, a reminder to drink. iOS may deliver it a little later.", "comment": "Explanation of the after-workout program",
   "de": "Wenn ein Training aus Health endet, eine Erinnerung zu trinken. iOS kann sie etwas später zustellen.",
   "es": "Cuando termina un entrenamiento de Salud, un recordatorio para beber. iOS puede entregarlo un poco más tarde.",
   "fr": "Quand un entraînement de Santé se termine, un rappel de boire. iOS peut le livrer un peu plus tard.",
   "it": "Quando finisce un allenamento di Salute, un promemoria per bere. iOS potrebbe consegnarlo un po' più tardi.",
   "ja": "ヘルスケアのワークアウトが終わると、水分補給をお知らせします。iOSにより少し遅れて届くことがあります。",
   "nl": "Als een training uit Gezondheid eindigt, een herinnering om te drinken. iOS kan die iets later bezorgen.",
   "pt": "Quando um treino do Saúde termina, um lembrete para beber. O iOS pode entregá-lo um pouco depois.",
   "zh-Hans": "当“健康”中的体能训练结束时，提醒你喝水。iOS 可能会稍晚送达。"},
  {"key": "Programs are reminders: turn on reminders to receive them.", "comment": "Programs footer when reminders are off",
   "de": "Programme sind Erinnerungen: Schalte die Erinnerungen ein, um sie zu erhalten.",
   "es": "Los programas son recordatorios: activa los recordatorios para recibirlos.",
   "fr": "Les programmes sont des rappels : activez les rappels pour les recevoir.",
   "it": "I programmi sono promemoria: attiva i promemoria per riceverli.",
   "ja": "プログラムはリマインダーの一種です。受け取るにはリマインダーをオンにしてください。",
   "nl": "Programma's zijn herinneringen: zet herinneringen aan om ze te ontvangen.",
   "pt": "Programas são lembretes: ative os lembretes para recebê-los.",
   "zh-Hans": "提醒计划也是提醒：请开启提醒以接收。"},
  {"key": "Nice %@ workout · drink %@.", "comment": "After-workout reminder; first %@ is a duration (45 min), second an amount",
   "de": "Starkes Training von %@ · trink %@.", "es": "Buen entreno de %@ · bebe %@.", "fr": "Belle séance de %@ · buvez %@.",
   "it": "Bell'allenamento di %@ · bevi %@.", "ja": "%@のワークアウトお疲れさま · %@飲みましょう。", "nl": "Mooie training van %@ · drink %@.",
   "pt": "Belo treino de %@ · beba %@.", "zh-Hans": "%@ 的锻炼很棒 · 喝 %@ 吧。"},
  {"key": "Add %@ to Today's Goal", "comment": "Notification action: add the workout bonus to today's goal; %@ is an amount",
   "de": "%@ zum heutigen Ziel hinzufügen", "es": "Añadir %@ al objetivo de hoy", "fr": "Ajouter %@ à l'objectif du jour",
   "it": "Aggiungi %@ all'obiettivo di oggi", "ja": "今日の目標に%@を追加", "nl": "%@ aan het doel van vandaag toevoegen",
   "pt": "Adicionar %@ à meta de hoje", "zh-Hans": "将 %@ 加入今日目标"}
]
```

Run: ADD_STRINGS avec `build/strings-t7.json`, puis STRINGS.

- [ ] **Step 8: compiler et capturer**

Run: BUILD_IOS, BUILD_APPSTORE — `BUILD SUCCEEDED`. Puis SIM et :

```bash
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBScreen settings -HBSettings programs && sleep 5
xcrun simctl io $DEV screenshot build/t7-programs.png
```

Lire la capture : « When you wake up », « Before bed » (avec, s'il est allumé, le choix « 45 min before the end of the day »), « After a workout » grisé (build non signé) et son message. La carte Mac (page Rappels) ne se capture pas : elle va dans la liste de recette (Task 9).

- [ ] **Step 9: Vérifier que tout passe**

Run: TEST puis COUNT — **569** tests (565 + 4). GUARDS, LINT, LINT_NEW (le fichier `HydrationManager+Notifications.swift` reste sous 600 lignes).

- [ ] **Step 10: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sante" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/WorkoutReminder.swift src/HydroBar/HydroBarCore/ReminderPlanner+Programs.swift \
  src/HydroBar/HydroBariOS/WorkoutObserver.swift src/HydroBar/HydroBarShared/HydrationManager+Notifications.swift \
  src/HydroBar/HydroBariOS/AppDelegate.swift src/HydroBar/HydroBariOS/AdaptiveGoalSettingsForm.swift \
  src/HydroBar/HydroBariOS/SanteRefresh.swift src/HydroBar/HydroBariOS/SantePage.swift \
  src/HydroBar/HydroBariOS/ProgramsSettingsForm.swift src/HydroBar/HydroBar/ProgramsSettingsCard.swift \
  src/HydroBar/HydroBar/RemindersSettingsPage.swift src/HydroBar/HydroBarShared/Localizable.xcstrings \
  src/HydroBar/HydroBarTests/WorkoutReminderTests.swift
git commit -m "$(cat <<'EOF'
Programmes : Au réveil, Avant de dormir et Après le sport

Réglages › Programmes sur iPhone et carte Programmes sur Mac (réveil et
coucher synchronisés). Après le sport, iPhone seulement : une séance
terminée, lue par un observateur Santé avec livraison en arrière-plan,
donne une notification avec les touches rapides et, si Sport est actif,
l'action Ajouter … à l'objectif du jour.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Task 8 : Défis calmes — cartes iPhone et Mac, détail, réglages

**Files:**
- Modify: `src/HydroBar/HydroBarCore/SanteDebug.swift` (`challengeProgress`)
- Create: `src/HydroBar/HydroBarUI/ChallengeText.swift`, `src/HydroBar/HydroBarUI/ChallengeDots.swift`
- Modify: `src/HydroBar/HydroBarShared/HydrationManager+Challenges.swift` (`cardChallengeProgress`)
- Create: `src/HydroBar/HydroBariOS/ChallengeCard.swift`, `src/HydroBar/HydroBariOS/ChallengeDetailSheet.swift`, `src/HydroBar/HydroBariOS/ChallengesSettingsForm.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift`, `src/HydroBar/HydroBariOS/SantePage.swift`, `src/HydroBar/HydroBariOS/SanteRefresh.swift`
- Create: `src/HydroBar/HydroBar/ChallengeCardMac.swift`, `src/HydroBar/HydroBar/ChallengesSettingsCard.swift`
- Modify: `src/HydroBar/HydroBar/MainView.swift`, `src/HydroBar/HydroBar/HydrationSettingsPage.swift`
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (38 clés)
- Test: `src/HydroBar/HydroBarTests/SanteDebugTests.swift` (+2), `src/HydroBar/HydroBarTests/ChallengeTextTests.swift` (2)

**Interfaces:**
- Consumes: `ChallengeID`, `ChallengeDayState`, `ChallengePhase`, `ChallengeProgress`, `Challenge.length/successDays/eveningHour/eveningShareLimit/afternoonHour` (Task 2) ; `activeChallenge`, `challengeProgress(now:)`, `isChallengeRunning(now:)`, `startChallenge(_:now:)`, `abandonChallenge()`, `closeChallengeSummary(now:)`, `recordFinishedChallenge(now:)`, `challengeSuccessCount(_:)`, `showsChallengeSuggestion` (Task 4) ; `SanteDebug` (Task 6), `SanteRefresh`, `SantePage` (Tasks 5–7) ; `DashboardDebug.value(after:in:)`, `Brand`, `BrandFonts`, `Theme`, `SettingsCard`.
- Produces:
  - `SanteDebug.challengeProgress(arguments: [String], now: Date, calendar: Calendar) -> ChallengeProgress?`
  - `enum ChallengeText { static func name(_: ChallengeID) -> String; static func rule(_: ChallengeID) -> String; static func summary(validated: Int) -> String; static func status(_: ChallengeProgress) -> String; static func accessibility(_: ChallengeProgress) -> String; static func dayState(_: ChallengeDayState) -> String; static func successCount(_: Int) -> String? }`
  - `struct ChallengeDots: View { init(days: [ChallengeDayState], size: CGFloat = 12) }`
  - `HydrationManager.cardChallengeProgress(now: Date = Date()) -> ChallengeProgress?`
  - iPhone : `ChallengeCard`, `ChallengeDetailSheet`, `ChallengesSettingsForm` (tous `init(manager:)`), `SantePage.challenges` ; Mac : `ChallengeCardMac`, `ChallengesSettingsCard` (`init(manager:)`).

- [ ] **Step 1: Écrire les tests qui échouent**

À la fin de `src/HydroBar/HydroBarTests/SanteDebugTests.swift`, ajouter :

```swift

private let debugParis: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private let debugNow = debugParis.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 15))!

@Test func santeDebugRunningChallenge() {
    let progress = SanteDebug.challengeProgress(arguments: ["app", "-HBChallenge", "wakeGlass:3"],
                                                now: debugNow, calendar: debugParis)
    #expect(progress?.id == .wakeGlass)
    #expect(progress?.days == [.done, .done, .open, .future, .future, .future, .future])
    #expect(progress?.dayNumber == 3)
    #expect(progress?.start == debugParis.date(from: DateComponents(year: 2026, month: 12, day: 12)))
}

@Test func santeDebugChallengeSummary() {
    let progress = SanteDebug.challengeProgress(arguments: ["app", "-HBChallenge", "end:6"],
                                                now: debugNow, calendar: debugParis)
    #expect(progress?.phase == .summary)
    #expect(progress?.validated == 6)
    #expect(progress?.days.last == .missed)
    #expect(SanteDebug.challengeProgress(arguments: ["app", "-HBChallenge", "rain:2"], now: debugNow, calendar: debugParis) == nil)
    #expect(SanteDebug.challengeProgress(arguments: ["app", "-HBChallenge", "spread:9"], now: debugNow, calendar: debugParis) == nil)
    #expect(SanteDebug.challengeProgress(arguments: ["app"], now: debugNow, calendar: debugParis) == nil)
}
```

`src/HydroBar/HydroBarTests/ChallengeTextTests.swift` :

```swift
//
//  ChallengeTextTests.swift
//  HydroBarTests
//
//  Textes des défis (spec Santé § 6.2) : chaque défi a un nom et une règle,
//  le bilan ne parle jamais d'échec, les réussites se comptent sans pluriel.
//

import Testing
import Foundation
@testable import HydroBar

@Test func challengeTextNamesEveryChallenge() {
    let names = Set(ChallengeID.allCases.map(ChallengeText.name))
    #expect(names.count == ChallengeID.allCases.count)
    #expect(ChallengeID.allCases.allSatisfy { !ChallengeText.rule($0).isEmpty })
    // Indépendant de la langue du Mac hôte (les tests tournent aussi en français).
    #expect(ChallengeText.successCount(0) == nil)
    #expect(ChallengeText.successCount(1) != nil)
    #expect(ChallengeText.successCount(2)?.contains("2") == true)
    #expect(ChallengeText.successCount(1) != ChallengeText.successCount(2)?.replacingOccurrences(of: "2", with: "1"))
}

@Test func challengeTextSummaryNeverSaysFailure() {
    // Indépendant de la langue du Mac hôte : on compare les clés entre elles.
    let texts = (0...7).map { ChallengeText.summary(validated: $0) }
    #expect(Set(texts).count == 8)
    #expect(texts[6].contains("6") && texts[4].contains("4") && texts[1].contains("1"))
    // 5 et plus : la clé « réussi » ; 4 : la clé « une autre semaine ».
    #expect(texts[5].replacingOccurrences(of: "5", with: "6") == texts[6])
    #expect(texts[4].replacingOccurrences(of: "4", with: "5") != texts[5])
    #expect(texts[3].replacingOccurrences(of: "3", with: "4") == texts[4])
    #expect(texts.allSatisfy { !$0.localizedCaseInsensitiveContains("fail") && !$0.localizedCaseInsensitiveContains("échec") })
}
```

- [ ] **Step 2: Vérifier qu'ils échouent**

Run: TEST
Expected: FAIL à la compilation (`type 'SanteDebug' has no member 'challengeProgress'`, `cannot find 'ChallengeText' in scope`).

- [ ] **Step 3: arguments de debug et textes**

À la fin de `src/HydroBar/HydroBarCore/SanteDebug.swift`, ajouter :

```swift

extension SanteDebug {
    /// `-HBChallenge <id>:<jour>` : défi en cours au jour 1 à 7, les jours
    /// précédents validés. `-HBChallenge end:<n>` : bilan de « Un verre au
    /// réveil » avec `n` jours validés sur 7, les autres neutres.
    static func challengeProgress(arguments: [String], now: Date, calendar: Calendar) -> ChallengeProgress? {
        guard let value = DashboardDebug.value(after: "-HBChallenge", in: arguments) else { return nil }
        let parts = value.split(separator: ":").map(String.init)
        guard parts.count == 2, let number = Int(parts[1]) else { return nil }
        let today = calendar.startOfDay(for: now)
        if parts[0] == "end" {
            guard (0...Challenge.length).contains(number),
                  let start = calendar.date(byAdding: .day, value: -Challenge.length, to: today) else { return nil }
            let days = (0..<Challenge.length).map { $0 < number ? ChallengeDayState.done : .missed }
            return ChallengeProgress(id: .wakeGlass, start: start, days: days, phase: .summary)
        }
        guard let id = ChallengeID(rawValue: parts[0]), (1...Challenge.length).contains(number),
              let start = calendar.date(byAdding: .day, value: 1 - number, to: today) else { return nil }
        let days = (0..<Challenge.length).map { index -> ChallengeDayState in
            index < number - 1 ? .done : (index == number - 1 ? .open : .future)
        }
        return ChallengeProgress(id: id, start: start, days: days, phase: .running(dayIndex: number - 1))
    }
}
```

`src/HydroBar/HydroBarUI/ChallengeText.swift` :

```swift
//
//  ChallengeText.swift
//  HydroBar
//
//  Les textes des défis calmes (spec Santé § 6), communs à l'iPhone et au
//  Mac. Le bilan ne dit jamais « échec » ; pas de pluriels dans le
//  catalogue : chaque nombre qui change l'accord a sa clé.
//

import Foundation

enum ChallengeText {
    static func name(_ id: ChallengeID) -> String {
        switch id {
        case .wakeGlass: String(localized: "A Glass When You Wake Up", comment: "Challenge name")
        case .waterFirst: String(localized: "Water First", comment: "Challenge name")
        case .spread: String(localized: "Spread It Over the Day", comment: "Challenge name")
        case .noEveningCatchUp: String(localized: "No Evening Catch-Up", comment: "Challenge name")
        case .lessAfternoonCoffee: String(localized: "Less Afternoon Coffee", comment: "Challenge name")
        case .regularDays: String(localized: "5 Steady Days", comment: "Challenge name")
        }
    }

    /// Ce qui valide un jour.
    static func rule(_ id: ChallengeID) -> String {
        switch id {
        case .wakeGlass:
            String(localized: "A drink within an hour of the start of your active hours.", comment: "Challenge rule")
        case .waterFirst:
            String(localized: "Your first drink of the day is water or sparkling water.", comment: "Challenge rule")
        case .spread:
            String(localized: "At least one drink in each third of your active hours.", comment: "Challenge rule")
        case .noEveningCatchUp:
            String(format: String(localized: "Less than %1$@ of the day's volume after %2$@, with at least one drink during the day.",
                                  comment: "Challenge rule; %1$@ is a percentage (40%), %2$@ an hour (6 PM)"),
                   Challenge.eveningShareLimit.formatted(.percent), hourText(Challenge.eveningHour))
        case .lessAfternoonCoffee:
            String(format: String(localized: "No coffee or tea after %@, with at least one drink during the day.",
                                  comment: "Challenge rule; %@ is an hour (2 PM)"),
                   hourText(Challenge.afternoonHour))
        case .regularDays:
            String(localized: "At least half of the day's goal.", comment: "Challenge rule")
        }
    }

    /// Le bilan doux du lendemain du 7e jour.
    static func summary(validated: Int) -> String {
        switch validated {
        case Challenge.successDays...:
            String(format: String(localized: "Challenge completed · %lld days out of 7",
                                  comment: "Challenge summary, 5 days or more; %lld is the number of days"), validated)
        case 2...:
            String(format: String(localized: "%lld days out of 7 · another week?",
                                  comment: "Challenge summary, 2 to 4 days; %lld is the number of days"), validated)
        case 1:
            String(localized: "1 day out of 7 · another week?", comment: "Challenge summary, 1 day")
        default:
            String(localized: "Another week?", comment: "Challenge summary, no day")
        }
    }

    /// Sous les pastilles : « Jour 4 sur 7 », ou le bilan.
    static func status(_ progress: ChallengeProgress) -> String {
        guard let day = progress.dayNumber else { return summary(validated: progress.validated) }
        return String(format: String(localized: "Day %lld of 7", comment: "Challenge card: current day; %lld is 1 to 7"), day)
    }

    /// « Défi Un verre au réveil, jours validés : 3 sur 7, jour 4 en cours ».
    static func accessibility(_ progress: ChallengeProgress) -> String {
        guard let day = progress.dayNumber else {
            return String(format: String(localized: "Challenge %@, %@",
                                         comment: "VoiceOver: challenge card after the week; first %@ is the name, second the summary"),
                          name(progress.id), summary(validated: progress.validated))
        }
        return String(format: String(localized: "Challenge %@, days completed: %lld of 7, day %lld in progress",
                                     comment: "VoiceOver: challenge card; %@ is the name, then completed days, then current day"),
                      name(progress.id), progress.validated, day)
    }

    static func dayState(_ state: ChallengeDayState) -> String {
        switch state {
        case .done: String(localized: "Completed", comment: "Challenge day state")
        case .open: String(localized: "In progress", comment: "Challenge day state, or the challenge being followed")
        case .future: String(localized: "Upcoming", comment: "Challenge day state")
        case .missed: String(localized: "Not counted", comment: "Challenge day state: a past day not completed, shown neutral")
        }
    }

    /// « Réussi 2 fois » dans Réglages › Défis ; rien avant la première réussite.
    static func successCount(_ count: Int) -> String? {
        switch count {
        case ...0: nil
        case 1: String(localized: "Completed once", comment: "Challenge completed one time")
        default: String(format: String(localized: "Completed %lld times",
                                       comment: "Challenge completed several times; %lld is 2 or more"), count)
        }
    }

    /// « 18 h », « 6 PM » : l'heure dans le format de l'appareil.
    private static func hourText(_ hour: Int) -> String {
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
        return date.formatted(.dateTime.hour())
    }
}
```

Run: TEST_ONE avec les 4 nouvelles fonctions (`santeDebugRunningChallenge`, `santeDebugChallengeSummary`, `challengeTextNamesEveryChallenge`, `challengeTextSummaryNeverSaysFailure`) — 4 ✔.

- [ ] **Step 4: pastilles et progression des cartes**

`src/HydroBar/HydroBarUI/ChallengeDots.swift` :

```swift
//
//  ChallengeDots.swift
//  HydroBar
//
//  Les 7 jours d'un défi (spec Santé § 6.3). Les états se distinguent par le
//  remplissage et le contour, jamais par du rouge : validé plein, aujourd'hui
//  cerclé, à venir en contour fin, jour non compté gris pâle.
//

import SwiftUI

struct ChallengeDots: View {
    let days: [ChallengeDayState]
    var size: CGFloat = 12

    var body: some View {
        HStack(spacing: size * 0.6) {
            ForEach(Array(days.enumerated()), id: \.offset) { _, state in
                dot(state).frame(width: size, height: size)
            }
        }
        // La carte porte la phrase VoiceOver complète.
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func dot(_ state: ChallengeDayState) -> some View {
        switch state {
        case .done: Circle().fill(accent)
        case .open: Circle().strokeBorder(accent, lineWidth: 2)
        case .future: Circle().strokeBorder(muted, lineWidth: 1)
        case .missed: Circle().fill(muted.opacity(0.35))
        }
    }

    private var accent: Color {
        #if os(iOS)
        Brand.waterLight
        #else
        Theme.water
        #endif
    }

    private var muted: Color {
        #if os(iOS)
        Brand.labelOnDark2
        #else
        Color.secondary
        #endif
    }
}
```

À la fin de l'extension de `src/HydroBar/HydroBarShared/HydrationManager+Challenges.swift` (avant la dernière `}`), ajouter :

```swift

    /// Ce qu'affichent les cartes : le défi en cours ou son bilan, rien
    /// au-delà. Debug : `-HBChallenge` impose une progression (captures).
    func cardChallengeProgress(now: Date = Date()) -> ChallengeProgress? {
        #if DEBUG
        if let debug = SanteDebug.challengeProgress(arguments: ProcessInfo.processInfo.arguments,
                                                    now: now, calendar: .current) {
            return debug
        }
        #endif
        guard let progress = challengeProgress(now: now), progress.phase != .over else { return nil }
        return progress
    }
```

Dans `src/HydroBar/HydroBariOS/SanteRefresh.swift`, `run()`, après `defer { isRunning = false }`, ajouter :

```swift
        // Une semaine finie entre dans l'historique au lancement, au retour
        // au premier plan et en arrière-plan (jamais pendant un rendu).
        HydrationManager.shared.recordFinishedChallenge()
```

- [ ] **Step 5: iPhone — carte, détail, réglages**

`src/HydroBar/HydroBariOS/ChallengeCard.swift` :

```swift
//
//  ChallengeCard.swift
//  HydroBariOS
//
//  Sur Aujourd'hui, la carte discrète du défi en cours (spec Santé § 6.3) :
//  son nom, 7 pastilles et le jour en cours, ou le bilan. Toucher ouvre le
//  détail. Sans défi, rien, sauf si la suggestion est demandée dans
//  Réglages › Défis. Dernière de la vitre : juste au-dessus des touches.
//

import SwiftUI

struct ChallengeCard: View {
    @ObservedObject var manager: HydrationManager
    @State private var showsDetail = false
    @State private var showsChooser = false

    var body: some View {
        Group {
            if let progress = manager.cardChallengeProgress() {
                Button { showsDetail = true } label: { card(progress) }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: ChallengeText.accessibility(progress)))
                    .accessibilityAddTraits(.isButton)
            } else if manager.showsChallengeSuggestion {
                Button { showsChooser = true } label: { suggestion }
                    .buttonStyle(.plain)
            }
        }
        .sheet(isPresented: $showsDetail) { ChallengeDetailSheet(manager: manager) }
        .sheet(isPresented: $showsChooser) {
            NavigationStack {
                ChallengesSettingsForm(manager: manager)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button { showsChooser = false } label: { Text("Done", comment: "Button to close a sheet") }
                        }
                    }
            }
        }
    }

    private func card(_ progress: ChallengeProgress) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(verbatim: ChallengeText.name(progress.id))
                    .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(BrandFonts.text(13, weight: .semibold, relativeTo: .footnote))
                    .foregroundStyle(Brand.labelOnDark2)
            }
            ChallengeDots(days: progress.days)
            Text(verbatim: ChallengeText.status(progress))
                .font(BrandFonts.text(13, weight: .medium, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
        }
        .modifier(ChallengeCardSurface())
    }

    private var suggestion: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label { Text("Choose a Challenge", comment: "Button: pick a calm challenge") }
                icon: { Image(systemName: "flag.fill") }
                .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
            Text("A calm one-week challenge, whenever you like.", comment: "Challenge suggestion card on Today")
                .font(BrandFonts.text(13, weight: .medium, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
        }
        .modifier(ChallengeCardSurface())
    }
}

/// La vitre intérieure, comme la gourde.
private struct ChallengeCardSurface: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Brand.inset))
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
```

`src/HydroBar/HydroBariOS/ChallengeDetailSheet.swift` :

```swift
//
//  ChallengeDetailSheet.swift
//  HydroBariOS
//
//  Le détail du défi (spec Santé § 6.2–6.3) : sa règle, ses 7 jours,
//  « Abandonner » avec une confirmation légère ; après la semaine, le bilan
//  avec « Recommencer », « En choisir un autre » et « Fermer ».
//

import SwiftUI

struct ChallengeDetailSheet: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) private var dismiss
    @State private var confirmsGiveUp = false
    @State private var showsChooser = false

    var body: some View {
        NavigationStack {
            Group {
                if let progress = manager.cardChallengeProgress() {
                    form(progress)
                } else {
                    Color.clear
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Text("Done", comment: "Button to close a sheet") }
                }
            }
            .navigationDestination(isPresented: $showsChooser) { ChallengesSettingsForm(manager: manager) }
        }
        .presentationDetents([.medium, .large])
    }

    private func form(_ progress: ChallengeProgress) -> some View {
        Form {
            Section {
                Text(verbatim: ChallengeText.rule(progress.id))
                ChallengeDots(days: progress.days, size: 16)
                    .padding(.vertical, 4)
                Text(verbatim: ChallengeText.status(progress))
                    .foregroundStyle(.secondary)
            }
            Section {
                ForEach(Array(progress.days.enumerated()), id: \.offset) { index, state in
                    LabeledContent {
                        Text(verbatim: ChallengeText.dayState(state))
                    } label: {
                        Text(dayDate(index, from: progress.start), format: .dateTime.weekday(.wide).day().month())
                    }
                }
            }
            Section {
                if progress.phase == .summary {
                    Button { manager.startChallenge(progress.id) } label: {
                        Text("Do It Again", comment: "Button: restart the same challenge")
                    }
                    Button { showsChooser = true } label: {
                        Text("Choose Another", comment: "Button: pick another challenge")
                    }
                    Button {
                        manager.closeChallengeSummary()
                        dismiss()
                    } label: {
                        Text("Close", comment: "Button: close the challenge summary")
                    }
                } else {
                    Button(role: .destructive) { confirmsGiveUp = true } label: {
                        Text("Give Up", comment: "Button: give up the current challenge")
                    }
                }
            }
        }
        .navigationTitle(Text(verbatim: ChallengeText.name(progress.id)))
        .confirmationDialog(Text("Give up this challenge?", comment: "Confirmation title before giving up a challenge"),
                            isPresented: $confirmsGiveUp, titleVisibility: .visible) {
            Button(role: .destructive) {
                manager.abandonChallenge()
                dismiss()
            } label: {
                Text("Give Up", comment: "Button: give up the current challenge")
            }
        } message: {
            Text("Nothing from this try is kept.", comment: "Confirmation message before giving up a challenge")
        }
    }

    private func dayDate(_ index: Int, from start: Date) -> Date {
        Calendar.current.date(byAdding: .day, value: index, to: start) ?? start
    }
}
```

`src/HydroBar/HydroBariOS/ChallengesSettingsForm.swift` :

```swift
//
//  ChallengesSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Défis (spec Santé § 6.2–6.3) : les six défis, leur règle et
//  « Réussi 2 fois » ; un seul défi à la fois. Et la suggestion sur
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
                ForEach(ChallengeID.allCases) { id in
                    row(id, running: running, isCurrent: running && current == id)
                }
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
                Text(verbatim: ChallengeText.rule(id))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if let count = ChallengeText.successCount(manager.challengeSuccessCount(id)) {
                    Text(verbatim: count)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            if isCurrent {
                Text("In progress", comment: "Challenge day state, or the challenge being followed")
                    .foregroundStyle(.secondary)
            } else {
                Button { manager.startChallenge(id) } label: {
                    Text("Start", comment: "Button: start a challenge today")
                }
                .buttonStyle(.bordered)
                .disabled(running)
            }
        }
    }
}

#Preview {
    NavigationStack { ChallengesSettingsForm(manager: .shared) }
}
```

Dans `src/HydroBar/HydroBariOS/TodayView.swift` :
- dans `pane`, remplacer :

```swift
                        PresetSuggestionBanner(manager: manager)
```

par :

```swift
                        PresetSuggestionBanner(manager: manager)
                        // Dernière de la vitre : juste au-dessus des touches.
                        ChallengeCard(manager: manager)
                            .id(Self.challengeAnchor)
```

- remplacer :

```swift
    /// Identifiant de l'aperçu du journal dans le défilement de la vitre.
    private static let logAnchor = "todayLog"

    #if DEBUG
    /// Debug : `-HBTodayAnchor log` fait défiler la vitre jusqu'à l'aperçu
    /// du journal (captures de recette aux grandes tailles de texte).
    private func debugScroll(_ reader: ScrollViewProxy) async {
        guard UserDefaults.standard.string(forKey: "HBTodayAnchor") == "log" else { return }
        try? await Task.sleep(for: .seconds(1.5))
        reader.scrollTo(Self.logAnchor, anchor: .bottom)
    }
    #endif
```

par :

```swift
    /// Identifiants de l'aperçu du journal et de la carte Défi dans le
    /// défilement de la vitre.
    private static let logAnchor = "todayLog"
    private static let challengeAnchor = "todayChallenge"

    #if DEBUG
    /// Debug : `-HBTodayAnchor log|challenge` fait défiler la vitre jusqu'à
    /// l'aperçu du journal ou la carte Défi (captures de recette).
    private func debugScroll(_ reader: ScrollViewProxy) async {
        let anchor: String
        switch UserDefaults.standard.string(forKey: "HBTodayAnchor") {
        case "log": anchor = Self.logAnchor
        case "challenge": anchor = Self.challengeAnchor
        default: return
        }
        try? await Task.sleep(for: .seconds(1.5))
        reader.scrollTo(anchor, anchor: .bottom)
    }
    #endif
```

Remplacer tout le contenu de `src/HydroBar/HydroBariOS/SantePage.swift` par :

```swift
//
//  SantePage.swift
//  HydroBariOS
//
//  Les pages de réglages du sous-projet Santé, dans l'ordre de leur section.
//  `-HBSettings health|adaptive|programs|challenges` (Debug) en ouvre une
//  directement, pour les captures.
//

import SwiftUI

enum SantePage: String, CaseIterable, Hashable, Identifiable {
    case health
    case adaptive
    case programs
    case challenges

    var id: String { rawValue }

    @MainActor @ViewBuilder
    var label: some View {
        switch self {
        case .health:
            Label { Text("Health", comment: "Settings section: Apple Health") } icon: { Image(systemName: "heart.fill") }
        case .adaptive:
            Label { Text("Adaptive Goal", comment: "Settings section: adaptive goal") }
                icon: { Image(systemName: "chart.line.uptrend.xyaxis") }
        case .programs:
            Label { Text("Programs", comment: "Settings section: reminder programs") } icon: { Image(systemName: "alarm.fill") }
        case .challenges:
            Label { Text("Challenges", comment: "Settings section: calm challenges") } icon: { Image(systemName: "flag.fill") }
        }
    }

    @MainActor @ViewBuilder
    func destination(manager: HydrationManager) -> some View {
        switch self {
        case .health: HealthSettingsForm()
        case .adaptive: AdaptiveGoalSettingsForm(manager: manager)
        case .programs: ProgramsSettingsForm(manager: manager)
        case .challenges: ChallengesSettingsForm(manager: manager)
        }
    }
}
```

- [ ] **Step 6: Mac — carte du popover et carte de réglages**

`src/HydroBar/HydroBar/ChallengeCardMac.swift` :

```swift
//
//  ChallengeCardMac.swift
//  HydroBar
//
//  Sous l'anneau du popover, la carte compacte du défi (spec Santé § 6.3).
//  Un clic déplie le détail dans le popover : la règle, puis « Abandonner »
//  ou, après la semaine, « Recommencer », « En choisir un autre » et
//  « Fermer ». Sans défi, la suggestion (si demandée) est un menu.
//

import SwiftUI

struct ChallengeCardMac: View {
    @ObservedObject var manager: HydrationManager
    @State private var isExpanded = false
    @State private var confirmsGiveUp = false

    var body: some View {
        if let progress = manager.cardChallengeProgress() {
            VStack(alignment: .leading, spacing: 10) {
                Button { isExpanded.toggle() } label: { header(progress) }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: ChallengeText.accessibility(progress)))
                    .accessibilityAddTraits(.isButton)
                if isExpanded { detail(progress) }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.primary.opacity(0.05)))
            .padding(.horizontal, 20)
            .confirmationDialog(Text("Give up this challenge?", comment: "Confirmation title before giving up a challenge"),
                                isPresented: $confirmsGiveUp) {
                Button(role: .destructive) { manager.abandonChallenge() } label: {
                    Text("Give Up", comment: "Button: give up the current challenge")
                }
            } message: {
                Text("Nothing from this try is kept.", comment: "Confirmation message before giving up a challenge")
            }
        } else if manager.showsChallengeSuggestion {
            chooser { Label { Text("Choose a Challenge", comment: "Button: pick a calm challenge") } icon: { Image(systemName: "flag") } }
                .menuStyle(.borderlessButton)
                .fixedSize()
        }
    }

    private func header(_ progress: ChallengeProgress) -> some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: ChallengeText.name(progress.id))
                    .font(Theme.Font.bodyMedium)
                ChallengeDots(days: progress.days, size: 9)
            }
            Spacer(minLength: 6)
            Text(verbatim: ChallengeText.status(progress))
                .font(Theme.Font.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
            Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                .font(Theme.Font.caption)
                .foregroundStyle(.secondary)
        }
        .contentShape(Rectangle())
    }

    private func detail(_ progress: ChallengeProgress) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: ChallengeText.rule(progress.id))
                .font(Theme.Font.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                if progress.phase == .summary {
                    Button { manager.startChallenge(progress.id) } label: {
                        Text("Do It Again", comment: "Button: restart the same challenge")
                    }
                    chooser { Text("Choose Another", comment: "Button: pick another challenge") }
                        .fixedSize()
                    Button { manager.closeChallengeSummary() } label: {
                        Text("Close", comment: "Button: close the challenge summary")
                    }
                } else {
                    Button { confirmsGiveUp = true } label: {
                        Text("Give Up", comment: "Button: give up the current challenge")
                    }
                }
            }
            .controlSize(.small)
        }
    }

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
}
```

`src/HydroBar/HydroBar/ChallengesSettingsCard.swift` :

```swift
//
//  ChallengesSettingsCard.swift
//  HydroBar
//
//  Carte « Défis » de la page Hydratation (Mac, spec Santé § 6.2–6.3) : les
//  six défis, « Commencer » (un seul à la fois), « Réussi 2 fois », et la
//  suggestion dans le popover. Le défi est synchronisé avec l'iPhone.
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
            ForEach(ChallengeID.allCases) { id in
                LabeledContent {
                    if running && current == id {
                        Text("In progress", comment: "Challenge day state, or the challenge being followed")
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
                    }
                }
            }
            Toggle(isOn: Binding(get: { manager.showsChallengeSuggestion },
                                 set: { manager.showsChallengeSuggestion = $0 })) {
                Text("Show a Challenge Suggestion on Today", comment: "Toggle: show a challenge suggestion card")
            }
        }
    }
}
```

Dans `src/HydroBar/HydroBar/HydrationSettingsPage.swift`, `body`, remplacer :

```swift
            weekdayGoalsCard
            bottleCard
        }
```

par :

```swift
            weekdayGoalsCard
            bottleCard
            ChallengesSettingsCard(manager: manager)
        }
```

Dans `src/HydroBar/HydroBar/MainView.swift` :
- dans `MainContentView.body`, remplacer (bloc ajouté en Task 6) :

```swift
            // Bonus d'objectif accepté sur l'iPhone (synchronisé).
            GoalBonusMention(manager: manager)
                .padding(.top, -12)
```

par :

```swift
            // Bonus d'objectif accepté sur l'iPhone (synchronisé).
            GoalBonusMention(manager: manager)
                .padding(.top, -12)

            // Défi calme en cours, ou sa suggestion (spec Santé § 6.3).
            ChallengeCardMac(manager: manager)
```

- dans `MainView.body`, après le bloc `.onChange(of: navigation.pendingRequest) { … }`, ajouter :

```swift
        // Une semaine finie entre dans l'historique à l'ouverture du popover.
        .onAppear { manager.recordFinishedChallenge() }
```

- [ ] **Step 7: chaînes**

Clés réutilisées : « Done », « Health », « Adaptive Goal », « Programs ». `build/strings-t8.json` :

```json
[
  {"key": "A Glass When You Wake Up", "comment": "Challenge name",
   "de": "Ein Glas nach dem Aufwachen", "es": "Un vaso al despertar", "fr": "Un verre au réveil", "it": "Un bicchiere al risveglio", "ja": "起きたら一杯", "nl": "Een glas bij het opstaan", "pt": "Um copo ao acordar", "zh-Hans": "起床一杯水"},
  {"key": "Water First", "comment": "Challenge name",
   "de": "Zuerst Wasser", "es": "Primero agua", "fr": "De l'eau d'abord", "it": "Prima l'acqua", "ja": "まずは水から", "nl": "Eerst water", "pt": "Água primeiro", "zh-Hans": "先喝水"},
  {"key": "Spread It Over the Day", "comment": "Challenge name",
   "de": "Über den Tag verteilen", "es": "Repartir durante el día", "fr": "Répartir sur la journée", "it": "Distribuire nella giornata", "ja": "1日に分けて飲む", "nl": "Over de dag verdelen", "pt": "Distribuir ao longo do dia", "zh-Hans": "分散到全天"},
  {"key": "No Evening Catch-Up", "comment": "Challenge name",
   "de": "Kein Nachholen am Abend", "es": "Sin recuperar por la noche", "fr": "Pas de rattrapage du soir", "it": "Niente recupero serale", "ja": "夜にまとめ飲みしない", "nl": "Niet 's avonds inhalen", "pt": "Sem compensar à noite", "zh-Hans": "不在晚上补喝"},
  {"key": "Less Afternoon Coffee", "comment": "Challenge name",
   "de": "Weniger Kaffee am Nachmittag", "es": "Menos café por la tarde", "fr": "Moins de café l'après-midi", "it": "Meno caffè il pomeriggio", "ja": "午後のコーヒーを控える", "nl": "Minder koffie in de middag", "pt": "Menos café à tarde", "zh-Hans": "下午少喝咖啡"},
  {"key": "5 Steady Days", "comment": "Challenge name",
   "de": "5 regelmäßige Tage", "es": "5 días regulares", "fr": "5 jours réguliers", "it": "5 giorni regolari", "ja": "規則正しい5日間", "nl": "5 regelmatige dagen", "pt": "5 dias regulares", "zh-Hans": "规律的 5 天"},
  {"key": "A drink within an hour of the start of your active hours.", "comment": "Challenge rule",
   "de": "Ein Getränk in der ersten Stunde deiner aktiven Stunden.", "es": "Una bebida en la primera hora de tus horas activas.",
   "fr": "Une prise dans l'heure qui suit le début de vos heures actives.", "it": "Una bevuta entro un'ora dall'inizio delle tue ore attive.",
   "ja": "アクティブな時間が始まってから1時間以内に1回飲む。", "nl": "Iets drinken binnen een uur na het begin van je actieve uren.",
   "pt": "Uma bebida na primeira hora das suas horas ativas.", "zh-Hans": "在活跃时段开始后一小时内喝一次。"},
  {"key": "Your first drink of the day is water or sparkling water.", "comment": "Challenge rule",
   "de": "Dein erstes Getränk des Tages ist Wasser oder Sprudel.", "es": "Tu primera bebida del día es agua o agua con gas.",
   "fr": "Votre première prise du jour est de l'eau ou de l'eau gazeuse.", "it": "La prima bevuta della giornata è acqua o acqua frizzante.",
   "ja": "その日最初の1杯を水か炭酸水にする。", "nl": "Je eerste drankje van de dag is water of bruiswater.",
   "pt": "Sua primeira bebida do dia é água ou água com gás.", "zh-Hans": "每天第一次喝的是水或气泡水。"},
  {"key": "At least one drink in each third of your active hours.", "comment": "Challenge rule",
   "de": "Mindestens ein Getränk in jedem Drittel deiner aktiven Stunden.", "es": "Al menos una bebida en cada tercio de tus horas activas.",
   "fr": "Au moins une prise dans chaque tiers de vos heures actives.", "it": "Almeno una bevuta in ogni terzo delle tue ore attive.",
   "ja": "アクティブな時間の3つの区切りそれぞれで1回以上飲む。", "nl": "Minstens één drankje in elk derde van je actieve uren.",
   "pt": "Pelo menos uma bebida em cada terço das suas horas ativas.", "zh-Hans": "活跃时段的每三分之一里至少喝一次。"},
  {"key": "Less than %1$@ of the day's volume after %2$@, with at least one drink during the day.", "comment": "Challenge rule; %1$@ is a percentage (40%), %2$@ an hour (6 PM)",
   "de": "Weniger als %1$@ der Tagesmenge nach %2$@, mit mindestens einem Getränk tagsüber.",
   "es": "Menos del %1$@ del volumen del día después de las %2$@, con al menos una bebida durante el día.",
   "fr": "Moins de %1$@ du volume du jour après %2$@, avec au moins une prise dans la journée.",
   "it": "Meno del %1$@ del volume della giornata dopo le %2$@, con almeno una bevuta durante il giorno.",
   "ja": "%2$@以降の量を1日の%1$@未満にし、日中に1回以上飲む。",
   "nl": "Minder dan %1$@ van de dagelijkse hoeveelheid na %2$@, met minstens één drankje overdag.",
   "pt": "Menos de %1$@ do volume do dia depois das %2$@, com pelo menos uma bebida durante o dia.",
   "zh-Hans": "%2$@以后喝的量少于全天的 %1$@，且白天至少喝一次。"},
  {"key": "No coffee or tea after %@, with at least one drink during the day.", "comment": "Challenge rule; %@ is an hour (2 PM)",
   "de": "Kein Kaffee oder Tee nach %@, mit mindestens einem Getränk tagsüber.",
   "es": "Nada de café ni té después de las %@, con al menos una bebida durante el día.",
   "fr": "Ni café ni thé après %@, avec au moins une prise dans la journée.",
   "it": "Niente caffè né tè dopo le %@, con almeno una bevuta durante il giorno.",
   "ja": "%@以降はコーヒーと紅茶を飲まず、日中に1回以上飲む。",
   "nl": "Geen koffie of thee na %@, met minstens één drankje overdag.",
   "pt": "Nada de café ou chá depois das %@, com pelo menos uma bebida durante o dia.",
   "zh-Hans": "%@以后不喝咖啡或茶，且白天至少喝一次。"},
  {"key": "At least half of the day's goal.", "comment": "Challenge rule",
   "de": "Mindestens die Hälfte des Tagesziels.", "es": "Al menos la mitad del objetivo del día.", "fr": "Au moins la moitié de l'objectif du jour.",
   "it": "Almeno metà dell'obiettivo della giornata.", "ja": "1日の目標の半分以上。", "nl": "Minstens de helft van het dagdoel.",
   "pt": "Pelo menos metade da meta do dia.", "zh-Hans": "至少达到当天目标的一半。"},
  {"key": "Challenge completed · %lld days out of 7", "comment": "Challenge summary, 5 days or more; %lld is the number of days",
   "de": "Challenge geschafft · %lld von 7 Tagen", "es": "Reto superado · %lld días de 7", "fr": "Défi réussi · %lld jours sur 7",
   "it": "Sfida riuscita · %lld giorni su 7", "ja": "チャレンジ達成 · 7日中%lld日", "nl": "Uitdaging gehaald · %lld van de 7 dagen",
   "pt": "Desafio concluído · %lld de 7 dias", "zh-Hans": "挑战完成 · 7 天中 %lld 天"},
  {"key": "%lld days out of 7 · another week?", "comment": "Challenge summary, 2 to 4 days; %lld is the number of days",
   "de": "%lld von 7 Tagen · noch eine Woche?", "es": "%lld días de 7 · ¿otra semana?", "fr": "%lld jours sur 7 · une autre semaine ?",
   "it": "%lld giorni su 7 · un'altra settimana?", "ja": "7日中%lld日 · もう1週間やってみる？", "nl": "%lld van de 7 dagen · nog een week?",
   "pt": "%lld de 7 dias · mais uma semana?", "zh-Hans": "7 天中 %lld 天 · 再来一周？"},
  {"key": "1 day out of 7 · another week?", "comment": "Challenge summary, 1 day",
   "de": "1 von 7 Tagen · noch eine Woche?", "es": "1 día de 7 · ¿otra semana?", "fr": "1 jour sur 7 · une autre semaine ?",
   "it": "1 giorno su 7 · un'altra settimana?", "ja": "7日中1日 · もう1週間やってみる？", "nl": "1 van de 7 dagen · nog een week?",
   "pt": "1 de 7 dias · mais uma semana?", "zh-Hans": "7 天中 1 天 · 再来一周？"},
  {"key": "Another week?", "comment": "Challenge summary, no day",
   "de": "Noch eine Woche?", "es": "¿Otra semana?", "fr": "Une autre semaine ?", "it": "Un'altra settimana?", "ja": "もう1週間やってみる？", "nl": "Nog een week?", "pt": "Mais uma semana?", "zh-Hans": "再来一周？"},
  {"key": "Day %lld of 7", "comment": "Challenge card: current day; %lld is 1 to 7",
   "de": "Tag %lld von 7", "es": "Día %lld de 7", "fr": "Jour %lld sur 7", "it": "Giorno %lld di 7", "ja": "7日中%lld日目", "nl": "Dag %lld van 7", "pt": "Dia %lld de 7", "zh-Hans": "第 %lld 天，共 7 天"},
  {"key": "Challenge %@, days completed: %lld of 7, day %lld in progress", "comment": "VoiceOver: challenge card; %@ is the name, then completed days, then current day",
   "de": "Challenge %@, geschaffte Tage: %lld von 7, Tag %lld läuft", "es": "Reto %@, días superados: %lld de 7, día %lld en curso",
   "fr": "Défi %@, jours validés : %lld sur 7, jour %lld en cours", "it": "Sfida %@, giorni riusciti: %lld su 7, giorno %lld in corso",
   "ja": "チャレンジ %@、達成した日: 7日中%lld日、%lld日目に挑戦中", "nl": "Uitdaging %@, gehaalde dagen: %lld van 7, dag %lld bezig",
   "pt": "Desafio %@, dias concluídos: %lld de 7, dia %lld em andamento", "zh-Hans": "挑战 %@，已完成天数：%lld/7，第 %lld 天进行中"},
  {"key": "Challenge %@, %@", "comment": "VoiceOver: challenge card after the week; first %@ is the name, second the summary",
   "de": "Challenge %@, %@", "es": "Reto %@, %@", "fr": "Défi %@, %@", "it": "Sfida %@, %@", "ja": "チャレンジ %@、%@", "nl": "Uitdaging %@, %@", "pt": "Desafio %@, %@", "zh-Hans": "挑战 %@，%@"},
  {"key": "Completed once", "comment": "Challenge completed one time",
   "de": "Einmal geschafft", "es": "Superado una vez", "fr": "Réussi une fois", "it": "Riuscita una volta", "ja": "1回達成", "nl": "Eén keer gehaald", "pt": "Concluído uma vez", "zh-Hans": "完成过 1 次"},
  {"key": "Completed %lld times", "comment": "Challenge completed several times; %lld is 2 or more",
   "de": "%lld-mal geschafft", "es": "Superado %lld veces", "fr": "Réussi %lld fois", "it": "Riuscita %lld volte", "ja": "%lld回達成", "nl": "%lld keer gehaald", "pt": "Concluído %lld vezes", "zh-Hans": "完成过 %lld 次"},
  {"key": "Completed", "comment": "Challenge day state",
   "de": "Geschafft", "es": "Superado", "fr": "Validé", "it": "Riuscito", "ja": "達成", "nl": "Gehaald", "pt": "Concluído", "zh-Hans": "已完成"},
  {"key": "In progress", "comment": "Challenge day state, or the challenge being followed",
   "de": "Läuft", "es": "En curso", "fr": "En cours", "it": "In corso", "ja": "挑戦中", "nl": "Bezig", "pt": "Em andamento", "zh-Hans": "进行中"},
  {"key": "Upcoming", "comment": "Challenge day state",
   "de": "Kommt noch", "es": "Próximo", "fr": "À venir", "it": "In arrivo", "ja": "これから", "nl": "Nog te gaan", "pt": "Por vir", "zh-Hans": "未开始"},
  {"key": "Not counted", "comment": "Challenge day state: a past day not completed, shown neutral",
   "de": "Nicht gezählt", "es": "No contado", "fr": "Non compté", "it": "Non contato", "ja": "カウントなし", "nl": "Niet geteld", "pt": "Não contado", "zh-Hans": "未计入"},
  {"key": "Start", "comment": "Button: start a challenge today",
   "de": "Starten", "es": "Empezar", "fr": "Commencer", "it": "Inizia", "ja": "始める", "nl": "Starten", "pt": "Começar", "zh-Hans": "开始"},
  {"key": "Give Up", "comment": "Button: give up the current challenge",
   "de": "Aufgeben", "es": "Abandonar", "fr": "Abandonner", "it": "Abbandona", "ja": "やめる", "nl": "Stoppen", "pt": "Desistir", "zh-Hans": "放弃"},
  {"key": "Give up this challenge?", "comment": "Confirmation title before giving up a challenge",
   "de": "Diese Challenge aufgeben?", "es": "¿Abandonar este reto?", "fr": "Abandonner ce défi ?", "it": "Abbandonare questa sfida?", "ja": "このチャレンジをやめますか？", "nl": "Deze uitdaging stoppen?", "pt": "Desistir deste desafio?", "zh-Hans": "放弃这个挑战？"},
  {"key": "Nothing from this try is kept.", "comment": "Confirmation message before giving up a challenge",
   "de": "Von diesem Versuch wird nichts gespeichert.", "es": "No se guarda nada de este intento.", "fr": "Rien n'est gardé de cet essai.",
   "it": "Di questo tentativo non resta nulla.", "ja": "今回の記録は残りません。", "nl": "Er wordt niets van deze poging bewaard.",
   "pt": "Nada desta tentativa é guardado.", "zh-Hans": "这次尝试不会保留任何记录。"},
  {"key": "Do It Again", "comment": "Button: restart the same challenge",
   "de": "Noch einmal", "es": "Repetir", "fr": "Recommencer", "it": "Rifalla", "ja": "もう一度", "nl": "Opnieuw", "pt": "Repetir", "zh-Hans": "再来一次"},
  {"key": "Choose Another", "comment": "Button: pick another challenge",
   "de": "Eine andere wählen", "es": "Elegir otro", "fr": "En choisir un autre", "it": "Scegline un'altra", "ja": "別のを選ぶ", "nl": "Een andere kiezen", "pt": "Escolher outro", "zh-Hans": "换一个"},
  {"key": "Close", "comment": "Button: close the challenge summary",
   "de": "Schließen", "es": "Cerrar", "fr": "Fermer", "it": "Chiudi", "ja": "閉じる", "nl": "Sluiten", "pt": "Fechar", "zh-Hans": "关闭"},
  {"key": "Choose a Challenge", "comment": "Button: pick a calm challenge",
   "de": "Challenge wählen", "es": "Elegir un reto", "fr": "Choisir un défi", "it": "Scegli una sfida", "ja": "チャレンジを選ぶ", "nl": "Kies een uitdaging", "pt": "Escolher um desafio", "zh-Hans": "选择一个挑战"},
  {"key": "A calm one-week challenge, whenever you like.", "comment": "Challenge suggestion card on Today",
   "de": "Eine ruhige Challenge für eine Woche, wann du willst.", "es": "Un reto tranquilo de una semana, cuando quieras.",
   "fr": "Un défi calme d'une semaine, quand vous voulez.", "it": "Una sfida tranquilla di una settimana, quando vuoi.",
   "ja": "好きなときに、1週間のゆるやかなチャレンジ。", "nl": "Een rustige uitdaging van een week, wanneer je wilt.",
   "pt": "Um desafio tranquilo de uma semana, quando quiser.", "zh-Hans": "随时开始一个为期一周的轻松挑战。"},
  {"key": "Show a Challenge Suggestion on Today", "comment": "Toggle: show a challenge suggestion card",
   "de": "Challenge-Vorschlag unter „Heute“ zeigen", "es": "Mostrar una sugerencia de reto en Hoy", "fr": "Afficher une suggestion de défi sur Aujourd'hui",
   "it": "Mostra un suggerimento di sfida in Oggi", "ja": "「今日」にチャレンジの提案を表示", "nl": "Toon een uitdagingssuggestie bij Vandaag",
   "pt": "Mostrar uma sugestão de desafio em Hoje", "zh-Hans": "在“今天”中显示挑战建议"},
  {"key": "One challenge at a time, for a week: 5 days out of 7 and it's done.", "comment": "Challenges footer",
   "de": "Eine Challenge nach der anderen, eine Woche lang: 5 von 7 Tagen, und sie ist geschafft.",
   "es": "Un reto a la vez, durante una semana: 5 días de 7 y está superado.",
   "fr": "Un défi à la fois, pendant une semaine : 5 jours sur 7 et il est réussi.",
   "it": "Una sfida alla volta, per una settimana: 5 giorni su 7 ed è riuscita.",
   "ja": "チャレンジは1つずつ、1週間。7日中5日で達成です。",
   "nl": "Eén uitdaging tegelijk, een week lang: 5 van de 7 dagen en hij is gehaald.",
   "pt": "Um desafio por vez, durante uma semana: 5 de 7 dias e está concluído.",
   "zh-Hans": "一次一个挑战，为期一周：7 天中完成 5 天即成功。"},
  {"key": "Give up the current challenge to choose another.", "comment": "Challenges footer while a challenge runs",
   "de": "Gib die laufende Challenge auf, um eine andere zu wählen.", "es": "Abandona el reto actual para elegir otro.",
   "fr": "Abandonnez le défi en cours pour en choisir un autre.", "it": "Abbandona la sfida in corso per sceglierne un'altra.",
   "ja": "別のチャレンジを選ぶには、今のチャレンジをやめてください。", "nl": "Stop de huidige uitdaging om een andere te kiezen.",
   "pt": "Desista do desafio atual para escolher outro.", "zh-Hans": "放弃当前挑战后才能选择其他挑战。"},
  {"key": "Challenges", "comment": "Settings section: calm challenges",
   "de": "Challenges", "es": "Retos", "fr": "Défis", "it": "Sfide", "ja": "チャレンジ", "nl": "Uitdagingen", "pt": "Desafios", "zh-Hans": "挑战"}
]
```

Run: ADD_STRINGS avec `build/strings-t8.json`, puis STRINGS.

- [ ] **Step 8: compiler et capturer**

Run: BUILD_IOS, BUILD_APPSTORE — `BUILD SUCCEEDED`. Puis SIM et :

```bash
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBScreen today -HBChallenge wakeGlass:3 -HBTodayAnchor challenge && sleep 5
xcrun simctl io $DEV screenshot build/t8-challenge-day3.png
xcrun simctl terminate $DEV com.adxcool.HydroBar
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBScreen today -HBChallenge end:6 -HBTodayAnchor challenge && sleep 5
xcrun simctl io $DEV screenshot build/t8-challenge-summary.png
xcrun simctl terminate $DEV com.adxcool.HydroBar
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBScreen settings -HBSettings challenges && sleep 5
xcrun simctl io $DEV screenshot build/t8-challenges.png
```

Lire les trois captures : « A Glass When You Wake Up », deux pastilles pleines, une cerclée, quatre en contour, « Day 3 of 7 » ; le bilan « Challenge completed · 6 days out of 7 » avec une pastille grise pâle (jamais rouge) ; la liste des six défis avec « Start » et l'interrupteur de suggestion. Le détail (toucher la carte) et les écrans Mac vont dans la liste de recette (Task 9).

- [ ] **Step 9: Vérifier que tout passe**

Run: TEST puis COUNT — **573** tests (569 + 4). GUARDS, LINT, LINT_NEW (`TodayView.swift` et `MainView.swift` restent sous 600 lignes).

- [ ] **Step 10: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sante" || { echo "✗ Mauvaise branche"; exit 1; }
git add src/HydroBar/HydroBarCore/SanteDebug.swift src/HydroBar/HydroBarUI/ChallengeText.swift \
  src/HydroBar/HydroBarUI/ChallengeDots.swift src/HydroBar/HydroBarShared/HydrationManager+Challenges.swift \
  src/HydroBar/HydroBariOS/ChallengeCard.swift src/HydroBar/HydroBariOS/ChallengeDetailSheet.swift \
  src/HydroBar/HydroBariOS/ChallengesSettingsForm.swift src/HydroBar/HydroBariOS/TodayView.swift \
  src/HydroBar/HydroBariOS/SantePage.swift src/HydroBar/HydroBariOS/SanteRefresh.swift \
  src/HydroBar/HydroBar/ChallengeCardMac.swift src/HydroBar/HydroBar/ChallengesSettingsCard.swift \
  src/HydroBar/HydroBar/MainView.swift src/HydroBar/HydroBar/HydrationSettingsPage.swift \
  src/HydroBar/HydroBarShared/Localizable.xcstrings \
  src/HydroBar/HydroBarTests/SanteDebugTests.swift src/HydroBar/HydroBarTests/ChallengeTextTests.swift
git commit -m "$(cat <<'EOF'
Défis calmes : cartes, détail et réglages sur iPhone et Mac

Carte discrète sur Aujourd'hui (iPhone) et sous l'anneau du popover
(Mac) : nom, sept pastilles sans rouge, jour en cours ou bilan doux.
Détail avec la règle, abandon confirmé, Recommencer, En choisir un autre
et Fermer. Réglages › Défis : un seul défi à la fois, réussites
comptées, suggestion sur Aujourd'hui éteinte par défaut.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Task 9 : Confidentialité, documentation, vérifications finales

**Files:**
- Modify: `PRIVACY.md`, `docs/PRIVACY.fr.md`, `README.md`
- Modify: `src/HydroBar/HydroBariOS/PrivacyInfo.xcprivacy` (commentaires seulement)
- Modify: `docs/README.md`, `docs/ROADMAP_FONCTIONNALITES.md`, `docs/BACKLOG.md`, `docs/TESTFLIGHT_IOS.md`

**Interfaces:**
- Consumes: tout ce qui précède (aucun code nouveau).
- Produces: la politique de confidentialité à jour, la liste de recette sur appareil, les étapes manuelles d'Antoine (spec § 8).

- [ ] **Step 1: Politique de confidentialité**

Dans `PRIVACY.md`, juste avant `## Weight`, insérer :

```markdown
## Apple Health (iPhone)

If you turn on **Write to Health** in Settings › Health, HydroBar writes the water you log to Apple Health, on your iPhone. It writes only the water part of each drink and only drinks logged after you turned it on. **Remove** deletes everything HydroBar wrote to Health.

If you turn on **Workouts** in Settings › Adaptive Goal, or **After a workout** in Settings › Programs, HydroBar reads your workouts from Health to suggest a higher goal or to remind you to drink. It keeps only a workout's type and duration, for today, on your iPhone.

Health data never leaves your iPhone through HydroBar: it is not synced to iCloud, not sent to your Mac, not sent to us. Only the goal bonus you accept (an amount, like +40 cl today) is synced, like your goal.

## Weather and location (iPhone)

If you turn on **Heat** in Settings › Adaptive Goal, HydroBar asks for your approximate location, at most once a day, to get today's highest temperature from Apple Weather. Your location is sent to Apple's weather service for that request only. HydroBar keeps only today's temperature, on your iPhone, and never your location. Weather data is provided by Apple Weather.
```

La date « Last updated » de `PRIVACY.md` et « Dernière mise à jour » de `docs/PRIVACY.fr.md` sont déjà au 14 décembre 2026 : ne pas les changer si l'exécution a lieu ce jour-là, sinon mettre la date du jour dans les deux.

Dans `docs/PRIVACY.fr.md`, juste avant la ligne `Désinstaller HydroBar supprime ses données.`, insérer :

```markdown
**Apple Santé (iPhone).** Avec **Écrire dans Santé** (Réglages › Santé), HydroBar écrit l'eau que vous enregistrez dans Apple Santé, sur votre iPhone : seulement la part d'eau de chaque prise, et seulement les prises enregistrées après l'activation. **Retirer** supprime tout ce que HydroBar a écrit dans Santé. Avec **Sport** (Réglages › Objectif adaptatif) ou **Après le sport** (Réglages › Programmes), HydroBar lit vos entraînements dans Santé pour proposer un objectif plus haut ou vous rappeler de boire ; il n'en garde que le type et la durée, pour la journée, sur votre iPhone. Les données de Santé ne quittent jamais votre iPhone par HydroBar : ni iCloud, ni Mac, ni nous. Seul le bonus d'objectif que vous acceptez (une quantité, par exemple +40 cl aujourd'hui) est synchronisé, comme votre objectif.

**Météo et localisation (iPhone).** Avec **Chaleur** (Réglages › Objectif adaptatif), HydroBar demande votre position approximative, au plus une fois par jour, pour obtenir la température maximale du jour auprès d'Apple Météo. Votre position est envoyée au service météo d'Apple pour cette seule requête. HydroBar ne garde que la température du jour, sur votre iPhone, jamais votre position.

```

Dans `README.md`, section `## Privacy`, après la ligne qui commence par `- **Hold during calls**`, insérer :

```markdown
- **Apple Health (iPhone)**, if you turn it on: HydroBar writes your water to Health and can read your workouts. Health data stays on your iPhone and is never synced. **Heat** asks for your approximate location once a day for Apple Weather; HydroBar keeps only the temperature.
```

Dans `README.md`, remplacer la phrase :

```markdown
HydroBar is a macOS app; an iOS version isn't planned for now. Apple Health isn't either: HealthKit isn't available to Mac apps. The [detailed roadmap](docs/ROADMAP_FONCTIONNALITES.md) has the rest.
```

par :

```markdown
An iPhone app is in progress, with Apple Health on iPhone only (HealthKit isn't available to Mac apps). The [detailed roadmap](docs/ROADMAP_FONCTIONNALITES.md) has the rest.
```

Dans `src/HydroBar/HydroBariOS/PrivacyInfo.xcprivacy`, remplacer :

```xml
	<key>NSPrivacyCollectedDataTypes</key>
	<array/>
```

par :

```xml
	<!-- Santé : l'eau écrite et les entraînements lus restent sur l'iPhone, jamais
	     envoyés au développeur ni synchronisés : pas de donnée collectée au sens
	     d'Apple. Météo : la position approximative part vers Apple Météo pour une
	     requête par jour, n'est pas gardée ; déclarée « non collectée » dans App
	     Store Connect (spec Santé § 8). -->
	<key>NSPrivacyCollectedDataTypes</key>
	<array/>
```

Run : `plutil -lint src/HydroBar/HydroBariOS/PrivacyInfo.xcprivacy` — `OK`.

- [ ] **Step 2: Documentation**

Dans `docs/ROADMAP_FONCTIONNALITES.md` :
- sous la puce `- **Objectif adaptatif selon la météo ou l'activité.** …` (fin de son paragraphe, ligne `gain d'exactitude marginal face à un objectif fixe bien choisi.`), ajouter :

```markdown
  - *Révisé le 14 décembre 2026 : fait sur iPhone, sous forme de proposition à accepter (sport, chaleur), jamais automatique, désactivé pour un profil médical — voir `docs/superpowers/specs/2026-12-14-sante-programmes-defis-design.md`.*
```

- remplacer la ligne `    3. *Santé, objectif adaptatif (activité, météo), programmes, défis calmes, série avec gels ;*` par :

```markdown
    3. *Santé, objectif adaptatif (activité, météo), programmes, défis calmes — livrés en local le 14 décembre 2026 (sous-projet 4) ; la série avec gels est sur la branche ios-gamification ;*
```

Dans `docs/BACKLOG.md`, remplacer :

```markdown
- **Pas d'objectif calculé d'après la météo ou l'activité** : des permissions et
  une API externe pour un gain marginal.
```

par :

```markdown
- **Pas d'objectif changé sans vous** : le sport et la chaleur proposent un bonus
  du jour, à accepter (iPhone, sous-projet 4) ; rien n'est appliqué seul.
```

Dans `docs/README.md` :
- après la puce `- **Sous-projet 3 (tableau de bord) livré en local** …` (fin : `` `superpowers/specs/2026-12-14-tableau-de-bord-design.md`. ``), ajouter :

```markdown
   - **Sous-projet 4 (Santé, objectif adaptatif, programmes, défis calmes) livré
     en local** sur la branche `aedhx/ios-sante` : l'eau écrite dans Apple Santé,
     bonus d'objectif proposé après le sport ou par forte chaleur, programmes Au
     réveil / Avant de dormir / Après le sport, six défis d'une semaine. Étapes
     manuelles (HealthKit, WeatherKit, profil) dans [`TESTFLIGHT_IOS.md`](TESTFLIGHT_IOS.md).
     Voir `superpowers/specs/2026-12-14-sante-programmes-defis-design.md`.
```

- remplacer `     3. Santé, objectif adaptatif (activité, météo), programmes, défis calmes, série` et la ligne suivante `        avec gels ;` par :

```markdown
     3. ~~Santé, objectif adaptatif, programmes, défis calmes~~ (livré en local,
        sous-projet 4) ; série avec gels (branche ios-gamification) ;
```

Dans `docs/TESTFLIGHT_IOS.md` :
- juste avant `## Arguments de lancement de débogage`, insérer :

```markdown
## 8. Santé, Météo et défis (sous-projet 4)

**Étapes manuelles d'Antoine, avant tout build signé** (sinon la signature échoue ;
les builds non signés et la CI ignorent Santé et Météo) :

1. App ID `com.adxcool.HydroBar` (iPhone) : activer **HealthKit**, avec la
   livraison en arrière-plan (*Background Delivery*).
2. Activer **WeatherKit** dans les Capabilities de l'App ID **et** dans l'onglet
   App Services.
3. Régénérer le profil de l'iPhone.
4. App Store Connect › Confidentialité de l'app : santé (non liée à l'identité,
   non utilisée pour le pistage) ; localisation approximative : non collectée.

**Vérifications sur un vrai iPhone :**

- **Écrire dans Santé** : activer, boire 25 cl d'eau puis un café ; dans Santé ›
  Eau, la prise apparaît sous HydroBar (le café pour sa part d'eau seulement).
  Supprimer la prise dans HydroBar : elle disparaît de Santé. Les prises
  d'avant l'activation n'y sont pas. **Retirer** vide tout et éteint.
- **Restauration** : restaurer une sauvegarde JSON ; Santé suit sans doublon.
- **Sport** : une séance de 45 min sur la Watch ou dans Forme ; au retour sur
  Aujourd'hui, la plaque « Séance de 45 min · +40 cl aujourd'hui ? ». Ajouter :
  la mention « dont +40 cl aujourd'hui » sous l'anneau, sur l'iPhone et le Mac ;
  « Retirer » l'enlève. « Non merci » : plus de proposition pour cette séance.
- **Chaleur** : autorisation de position approximative, plaque au-delà de 28 °C,
  marque Apple Météo et lien légal visibles. Position refusée : message dans
  Réglages › Objectif adaptatif.
- **Profil médical** (« raison médicale » à l'accueil) : aucune plaque, rappel
  « Suivez l'objectif de votre médecin » dans les réglages.
- **Garde de fin de journée** : aucune proposition dans les deux dernières heures
  actives.
- **Au réveil / Avant de dormir** : notifications au début des heures actives
  (sautée si une prise existe) et 45 min avant la fin (ou 30 / 60) ; le dernier
  rappel régulier est remplacé. Rien si les rappels sont coupés ou en pause.
- **Après le sport** : fin d'une séance, notification « Belle séance de 45 min ·
  buvez 40 cl » (parfois en retard : iOS décide). Avec Sport actif, l'action
  « Ajouter 40 cl à l'objectif du jour » relève l'objectif sans ouvrir l'app.
  Une seule notification par séance, même après relance.
- **Défis** : en commencer un dans Réglages › Défis ; la carte apparaît en bas
  de la vitre d'Aujourd'hui et sous l'anneau du popover Mac ; VoiceOver lit
  « Défi …, jours validés : 3 sur 7, jour 4 en cours ». Toucher : détail,
  « Abandonner » avec confirmation. Un jour manqué reste gris, jamais rouge.
  Le lendemain du 7e jour : bilan, « Recommencer », « En choisir un autre »,
  « Fermer » ; une réussite affiche « Réussi une fois » dans les réglages des
  deux appareils.
- **Mac (pas de capture : l'app Debug partage les vraies données)** : carte
  Programmes de Réglages › Rappels (réveil, coucher, moment) ; carte Défis de
  Réglages › Hydratation ; carte Défi du popover, dépliée au clic, menu « Choisir
  un défi » quand la suggestion est active.
- **Synchro** : programmes et défi changés sur un appareil, retrouvés sur l'autre ;
  aucune donnée de Santé ni de météo dans iCloud.
```

- dans la liste `## Arguments de lancement de débogage`, après la puce `-HBSyncState …` (fin : `fige l'état affiché dans Réglages › Données, pour les captures.`), ajouter :

```markdown
- `-HBBonus workout|heat` : montre la plaque d'objectif adaptatif (séance de 45 min,
  ou 31 °C) ;
- `-HBSettings health|adaptive|programs|challenges` : ouvre une page de réglages Santé ;
- `-HBChallenge <id>:<jour>` (par exemple `wakeGlass:3`) : carte Défi au jour 3, les
  jours précédents validés ; `-HBChallenge end:<n>` : bilan avec n jours validés ;
- `-HBTodayAnchor challenge` : fait défiler Aujourd'hui jusqu'à la carte Défi.
```

- [ ] **Step 3: Vérifications finales**

Run, dans l'ordre : STRINGS (aucune sortie), GUARDS (les deux scripts passent ; la garde refuse bien HealthKit hors `HydroBariOS/`), LINT (0 erreur), LINT_NEW (aucun avertissement nouveau par rapport à `main`), BUILD_APPSTORE et BUILD_IOS (`BUILD SUCCEEDED`), TEST puis COUNT — **573** tests, 0 échec.

Vérifier aussi qu'aucun fichier Santé ne fuit dans le Mac :

```bash
grep -rln "import HealthKit\|import WeatherKit\|import CoreLocation" src/HydroBar | grep -v "/HydroBariOS/" && echo "✗ import hors HydroBariOS" || echo "✓ imports Santé confinés"
```

Puis SIM et les captures de recette groupées (aucune nouvelle fonctionnalité ; relire les captures des Tasks 5 à 8 si elles ont plus d'une tâche de retard) :

```bash
for page in health adaptive programs challenges; do
  xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
  xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBScreen settings -HBSettings $page && sleep 5
  xcrun simctl io $DEV screenshot build/t9-settings-$page.png
done
xcrun simctl terminate $DEV com.adxcool.HydroBar
xcrun simctl launch $DEV com.adxcool.HydroBar -HBSync off -HBScreen today -HBBonus workout -HBChallenge wakeGlass:3 && sleep 5
xcrun simctl io $DEV screenshot build/t9-today.png
```

Lire `build/t9-today.png` : la plaque et la carte Défi cohabitent sans chevauchement.

- [ ] **Step 4: Commit**

```bash
test "$(git branch --show-current)" = "aedhx/ios-sante" || { echo "✗ Mauvaise branche"; exit 1; }
git add PRIVACY.md docs/PRIVACY.fr.md README.md src/HydroBar/HydroBariOS/PrivacyInfo.xcprivacy \
  docs/README.md docs/ROADMAP_FONCTIONNALITES.md docs/BACKLOG.md docs/TESTFLIGHT_IOS.md
git commit -m "$(cat <<'EOF'
Santé : confidentialité, documentation et recette

Politique de confidentialité (anglais et français) et README : Santé
reste sur l'iPhone, la position approximative ne sert qu'à Apple Météo.
Étapes manuelles (HealthKit, WeatherKit, profil, App Store Connect),
liste de recette sur appareil et nouveaux arguments de debug.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

---

## Décisions prises pendant la rédaction du plan

1. **Bonus dans l'objectif.** Le bonus passe par `plannedGoal(on:)` (ancien corps renommé `scheduledGoal(on:)` dans `+Days`) : l'objectif du jour, l'anneau, le journal et les widgets le voient sans toucher `HydrationManager.swift`. Le bonus n'est jamais écrit comme objectif personnalisé.
2. **Six réglages « directs ».** Les nouvelles clés vivent dans `UserDefaults` sans propriété du manager : `SyncedSettings.directKeys` et des entrées `Entry` qui ne décodent rien. Les deux tests existants qui comptent les clés (18 → 24) sont mis à jour, c'est la seule exception à « tests existants intacts ».
3. **Version des échantillons Santé.** La spec parlait d'un hachage ; HealthKit ne remplace un échantillon que si `HKMetadataKeySyncVersion` est **plus grande**. Version = 1 + secondes de `restoredAt` : monotone, elle force la réécriture après une restauration.
4. **Échantillons non écrits.** Les prises « agrégat » (import) et les prises sans part d'eau (café compté à 0) ne sont pas écrites.
5. **« Retirer » de Santé.** Supprime toute l'eau écrite par HydroBar (`HKSource.default()`), vide le registre et la date d'activation, et éteint. Couper simplement l'interrupteur garde la date d'activation.
6. **Garde de fin de journée.** Une proposition n'est faite que dans `[début, fin − 2 h)` des heures actives (heure murale, repli 8 h – 22 h).
7. **Programmes dans le plan de rappels.** « Avant de dormir » remplace entièrement le dernier rappel et retire les rappels réguliers du jour à partir de coucher − 60 min ; « Au réveil » retire les rappels réguliers à moins de 20 min. Une seule date de réveil planifiée (prochain jour éligible, 8 jours au plus) ; la pause saute le réveil ; les programmes sonnent comme les rappels.
8. **Défis.** Heures murales ; les agrégats sont ignorés ; heures invalides → 8 h – 22 h ; les règles du soir ne valident aujourd'hui qu'après la fin de la plage. Phases `running` / `summary` / `over`. L'historique s'écrit paresseusement (démarrage, fermeture, `SanteRefresh`, ouverture du popover), sans doublon `(id, end)`, 20 derniers ; `id` stocké en chaîne pour lire les ids futurs. `Challenge.Day` porte aussi l'objectif du jour (la signature `activeHours:` de la spec renvoie donc un `Day`).
9. **Pas de pluriels dans le catalogue.** Bilan en quatre clés (≥ 5, 2–4, 1, 0), VoiceOver « jours validés : 3 sur 7 », « Réussi une fois » / « Réussi %lld fois ».
10. **Après le sport.** Catégories `WORKOUT_BONUS_50` … `WORKOUT_BONUS_1000` préenregistrées (le titre d'une action est fixe), action `ADD_GOAL_BONUS` puis touches rapides ; montant et clé dans `userInfo`. Respecte rappels coupés, mode silencieux et pause. Le premier passage de la requête ancrée ne notifie rien ; registre des séances vues limité à 50. Français « buvez » (vouvoiement).
11. **Mac.** Carte Programmes dans Réglages › Rappels, carte Défis dans Réglages › Hydratation, carte Défi dépliable sous l'anneau du popover, suggestion en menu ; la mention du bonus (avec « Retirer ») s'affiche aussi sur le Mac.
12. **Place de la carte Défi sur iPhone.** La spec dit « sous les touches rapides » ; les touches sont dans la zone fixe sous le pouce. La carte est la dernière de la vitre qui défile, donc juste au-dessus des touches, sans réduire l'anneau. `-HBTodayAnchor challenge` y fait défiler.
13. **Un défi à la fois.** « Commencer » est désactivé pendant un défi, avec « Abandonnez le défi en cours pour en choisir un autre. » ; depuis un bilan, commencer range d'abord la semaine finie.
14. **Garde des imports.** Message explicite pour HealthKit, WeatherKit et CoreLocation, et contrôle sur tout le dépôt quand le script est lancé sans argument.
15. **Cache météo.** Une requête par jour, échecs compris ; cache vidé quand Chaleur change ; en arrière-plan, seule une position déjà connue sert.
16. **Réglages iPhone.** `SantePage` (enum) et `navigationDestination(item:)` pour `-HBSettings` ; `SanteRefresh.run()` est le point d'entrée unique (lancement, premier plan, arrière-plan).
17. **PrivacyInfo.** `NSPrivacyCollectedDataTypes` reste vide, avec un commentaire ; les déclarations vont dans App Store Connect (spec § 8).
18. **Détails.** La chaleur s'applique à la température arrondie au degré ; l'item chaleur vient avant les séances ; `challengeSuggestionShown` et `programWorkout` restent locaux.

## Points non vérifiés

- `InfoPlist.xcstrings` dans un dossier synchronisé : compilé en `*.lproj/InfoPlist.strings` sans toucher au pbxproj (contrôlé en Task 5, Step 7 ; sinon s'arrêter et le signaler).
- HealthKit : comportement exact avec une version de synchro égale ou plus petite, et après suppression d'un échantillon puis réécriture du même identifiant.
- `x-apple-health://` pour ouvrir Santé depuis les réglages.
- Position en arrière-plan avec une autorisation « pendant l'utilisation » (on n'utilise alors que la position en cache).
- Délai réel de l'observateur et de la livraison en arrière-plan des entraînements ; `disableBackgroundDelivery(for:)` en `async`.
- `HKSamplePredicate.workout(_:)` avec son paramètre par défaut, et `HKAnchoredObjectQueryDescriptor(predicates:anchor:)`.
- Noms des propriétés de `WeatherAttribution` et rendu de la marque (nulle dans un build non signé).
- Sortie de `Duration.formatted(.units)` (« 45 min ») et de `Measurement.formatted(… usage: .weather)`.
- Isolation : `MainActor.assumeIsolated` dans `AppDelegate.didFinishLaunching` ; gestionnaire `@Sendable` de `HKObserverQuery`.
- Nombre d'actions de notification réellement affichées sur iOS (action bonus + presets + pause).
- Entitlement `com.apple.developer.healthkit.access` non ajouté (pas de dossiers médicaux).
- `JSONEncoder` qui écrit `400` pour `400.0` (tests de Task 4 écrits pour s'en accommoder).
- `onAppear` de `MainView` à chaque ouverture du popover Mac (sinon la semaine finie est rangée au prochain lancement d'iPhone ou au démarrage d'un défi : rien n'est perdu tant que la phase `over` n'a pas été effacée).
- `confirmationDialog` dans le popover Mac (présentation en feuille attendue).
- WeatherKit : la position envoyée à Apple Météo est déclarée « non collectée » comme le demande la spec ; à confirmer au moment de remplir App Store Connect.

## Auto-revue

**Couverture de la spec.**
- § 3 Santé : activation, échantillons, réconciliation, lots, registre (Tasks 3, 5) ; entraînements (Tasks 6, 7).
- § 4 Objectif adaptatif : calcul, plafond, médical, garde (Task 1) ; proposition, application, mention, Mac (Tasks 4, 6) ; météo (Task 6).
- § 5 Programmes : réveil et coucher (Tasks 3, 4, 7), après le sport (Task 7).
- § 6 Défis : catalogue et évaluation (Task 2), cycle de vie et synchro (Task 4), interface iPhone, Mac, accessibilité (Task 8).
- § 7 Fichiers, gardes, entitlements, Info.plist, PrivacyInfo, PRIVACY.md (Tasks 1, 5, 6, 9).
- § 8 Étapes manuelles (Task 9, `TESTFLIGHT_IOS.md`).
- § 9 Tests Core, manager, visuels (`-HBBonus`, `-HBChallenge wakeGlass:3`, `end:6`, `-HBSettings …`), non-régression (Tasks 1–4, 6–9).
- § 10 Hors périmètre : rien de ces points n'est construit.
- Contrainte de synchro : seules `goalBonus`, `programWake`, `programBedtime`, `programBedtimeLeadMinutes`, `challengeActive`, `challengeHistory` entrent dans `SyncedSettings` ; `santeSyncCarriesNoHealthNorWeatherKey` (Task 4) le vérifie.

**Placeholders.** Aucun « TBD » ni « à compléter » ; chaque étape de code donne le code complet ; Task 5 Step 7 dit quoi faire si la localisation de l'Info.plist manque.

**Cohérence des types.** `GoalBonus.Item`, `GoalBonusDecisions.insert(_:)`, `ActiveWindow(start:end:)`, `ReminderPrograms.leadChoices/leadText`, `ChallengeProgress(id:start:days:phase:)`, `ChallengeText.status/accessibility`, `cardChallengeProgress(now:)`, `SantePage` (`health`, `adaptive`, `programs`, `challenges`) et `DeviceOnlyKeys.workoutAnchor/workoutSeenIDs/adaptiveSport/programWorkout/challengeSuggestion` gardent les mêmes noms d'une tâche à l'autre. Comptes : 510 → 531 → 545 → 559 → 563 → 563 → 565 → 569 → 573 → 573.

**Langue des tests.** Le Mac hôte des tests peut être en français : les tests de textes (`ChallengeTextTests`, `WorkoutReminderTests`) comparent des nombres, des montants injectés ou des clés entre elles, jamais une phrase anglaise.
