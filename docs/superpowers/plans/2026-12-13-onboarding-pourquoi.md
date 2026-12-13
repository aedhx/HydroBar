# Mini-accueil « Qu'est-ce qui vous amène ? » : plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ajouter une première étape à l'accueil (iPhone et Mac) qui demande en un tap pourquoi la personne utilise HydroBar, s'en servir pour préremplir les étapes suivantes, puis la rappeler dans la feuille Série, sous le médaillon de jalon et dans les Réglages, avec une carte unique sur Aujourd'hui (iPhone) pour les personnes déjà installées.

**Architecture:**
- **Core.** `UsageReason` porte les effets de chaque raison et la suggestion d'objectif ajustée. `UsageReasonStore` lit et écrit les deux clés de préférences, et décide de la série à la fin de l'accueil. `UsageReasonCard.isNeeded` dit quand montrer la carte. Tout est pur et testé sur Mac.
- **Manager.** `HydrationManager+UsageReason.swift` branche le store : lecture, écriture avec `objectWillChange`, fin de l'accueil qui masque la série pour `track`. `HydrationManager.swift` ne change pas.
- **Vues.** Les textes, le sélecteur des Réglages et l'étape 1 commune vivent dans `HydroBarUI/`. La carte d'Aujourd'hui, la feuille Série et le médaillon sont dans `HydroBariOS/`. La page Hydratation du Mac est dans `HydroBar/`.

**Tech Stack:** Swift 5, SwiftUI (iOS 18, macOS 15.1), Swift Testing, SwiftLint.

**Spec:** `docs/superpowers/specs/2026-12-13-onboarding-pourquoi-design.md`, à lire en entier avant toute tâche.

## Global Constraints

- **Dépôt.** Le worktree est `/Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification`, sur la branche `aedhx/ios-onboarding-why`. Ne pas créer de branche. Ne jamais écrire dans `/Users/antoinedx/orca/workspaces/HydroBar/damselfish` : une autre session y travaille.
- **Git.** Chaque commande git est une commande seule, de la forme `git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification …`. Pas de `cd … &&`, pas de commandes git enchaînées.
- **Périmètre.** 5 raisons, un seul choix, plus « Passer ». L'étape est la première de l'accueil, qui passe de 3 à 4 étapes sur iPhone et sur Mac. La carte d'Aujourd'hui n'existe que sur iPhone. Aucune statistique, rien n'est envoyé, pas de synchronisation iPhone/Mac : chaque appareil a sa raison. Pas de bouton « réappliquer les réglages suggérés », pas de second questionnaire.
- **Jamais à la place de la personne.**
  - On n'active jamais les rappels : « Recommandé pour vous » n'est qu'une mention. L'autorisation iOS/macOS ne se demande qu'à son geste.
  - Les + 500 ml restent une suggestion que la personne applique ou non.
  - Pour `medical`, aucun calcul n'est proposé, et rien ne pousse à boire plus.
  - La série n'est masquée (`track`) qu'au moment de « Terminé », jamais au simple tap sur la raison.
  - « Passer » n'enregistre aucune raison, et la carte ne sera jamais proposée.
  - Un choix sur la carte ou dans les Réglages ne change que la phrase de rappel, jamais un réglage, même pour `track`.
- **Core pur.** `HydroBarCore/*.swift` n'importe que `Foundation`, `Combine`, `UserNotifications` et `os`. `UserDefaults` est injecté (défaut `.standard`). Les nouveaux fichiers Core doivent compiler seuls (`check-core-standalone.sh`). Aucun texte affiché dans Core.
- **Ajout de fichiers.** Les dossiers sont synchronisés (`PBXFileSystemSynchronizedRootGroup`). Un nouveau fichier est compilé par les cibles de son dossier, sans toucher au `project.pbxproj` :
  - `HydroBarCore/`, `HydroBarUI/` et `HydroBarShared/` : Mac et iPhone ;
  - `HydroBariOS/` : iPhone seulement ;
  - `HydroBar/` : Mac seulement ;
  - `HydroBarTests/` : la cible de tests, avec `@testable import HydroBar`.

  `HydroBarBrand` (`Brand`, `BrandFonts`, `PressableStyle`) n'existe que sur iOS. Dans `HydroBarUI/`, on n'y fait appel que sous `#if os(iOS)`.
- **Tailles de fichiers.** `HydrationManager.swift` fait 1 341 lignes, et la limite `file_length` est une erreur à 1 400. Ce plan ne le modifie pas : tout va dans `HydrationManager+UsageReason.swift`. `OnboardingView+iOS.swift` passe d'environ 600 à 690 lignes. C'est un avertissement, pas une erreur, et l'étape reste dans ce fichier : elle s'appuie sur `stepLayout` et les autres utilitaires `private`.
- **Polices iPhone.** Bricolage (`BrandFonts.display`) pour les titres, Instrument Sans (`BrandFonts.text`) pour le texte, toujours avec `relativeTo:`.
- **Accessibilité.**
  - La raison choisie porte le trait `.isSelected` sur iPhone. Sur Mac, le groupe radio l'annonce tout seul.
  - Les cibles tactiles font au moins 44 pt.
  - Mouvement par `Brand.uiCurve(d)`, coupé par « Réduire les animations ».
- **Chaînes.**
  - La source est en anglais, avec `String(localized:comment:)`.
  - L'app vouvoie en français.
  - On réutilise une clé existante si elle a le même sens. C'est le cas de « Later », déjà au catalogue, en français « Plus tard ».
  - `STRING_CATALOG_GENERATE_SYMBOLS` vaut `NO` dans tout le projet : pas de symboles générés.
  - Les ajouts au catalogue sont purement additifs, avec `"extractionState" : "manual"` et 8 traductions (de, es, fr, it, ja, nl, pt, zh-Hans). Ils se font au Task 5.
- **Swift.** `SWIFT_VERSION = 5.0`. Commentaires et documentation en français.
- **Tests.** Swift Testing (`import Testing`, `@Test`, `#expect`) avec `@testable import HydroBar`. Les tests existants restent verts à chaque commit. Aucun test existant ne change.
- **Commits.** Message en français. La ligne `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` passe en second `-m`.
- **Confidentialité.** Ne jamais afficher la valeur de `DEVELOPMENT_TEAM`.

## Choix d'interprétation (là où la spec laisse ouvert)

1. **Test « Manager » (spec § 8).** `HydrationManager` est un singleton (`private init(store:)`). Ses préférences passent par `@AppStorage` sur `UserDefaults.standard`, et aucun test ne l'instancie. On ne peut donc pas le tester avec des `UserDefaults` injectés sans toucher à un fichier au bord de sa limite de taille. La décision de fin d'accueil vit donc dans `UsageReasonStore.completeOnboarding(with:showStreak:)` : elle écrit la raison et `usageReasonAsked`, puis renvoie la visibilité de la série. Elle est testée avec des `UserDefaults` injectés. `HydrationManager.completeOnboarding(with:)` ne fait que l'appeler, puis `setShowStreak`.
2. **« Publié ».** `usageReason` et `usageReasonAsked` sont des propriétés calculées, lues dans le store. Leurs écritures envoient `objectWillChange` avant de changer, sur le modèle de `safetyNote` et `dismissSafetyNote`. Il n'y a donc pas de propriété stockée à ajouter dans `HydrationManager.swift`.
3. **« Accueil terminé » pour la carte.** Sur iPhone, `RootView` n'écrit jamais `hasCompletedOnboarding` quand `OnboardingGate` juge l'accueil inutile, par exemple parce que l'app a déjà des prises, un objectif ou des presets. Avec le seul drapeau, ces personnes déjà installées ne verraient jamais la carte. On passe donc à `UsageReasonCard.isNeeded` la valeur `onboardingCompleted = !OnboardingGate.isNeeded(…)`, exposée comme `manager.onboardingIsSettled`. `RootView` s'en sert aussi, ce qui garantit que la carte et l'accueil ne se contredisent jamais.
4. **Sous-titre de l'étape 1.** La spec le donne en français seulement (§ 5). Sa source anglaise est « Your answer sets up the next steps. You can change it in Settings. »
5. **Avertissement sous la suggestion.** Le texte « About 30 ml per kilogram… » reste tel quel. Pour `active`, une précision s'ajoute juste au-dessus, sur iPhone (`suggestionCard`) et sur Mac (`weightSuggestion`) : « Includes 500 ml more for exercise or heat. » (« Inclut 500 ml de plus pour le sport ou la chaleur. »). C'est un ajout à la spec § 6, demandé après sa rédaction. Elle s'affiche dès que la raison est `active`, qu'un poids soit saisi ou non.
6. **Pas de désélection.** Une raison choisie ne se « décoche » pas, comme dans un groupe radio. On peut toujours en choisir une autre, revenir à « Non précisé » dans les Réglages, et « Suivant » reste actif.
7. **Style de la carte.** Elle reprend le contenant de `PresetSuggestionBanner` : `padding(10)`, fond `Theme.presetFill`, rayon `Theme.Radius.control`, icône `sparkles` en `Theme.water`. Les polices sont celles du site (`BrandFonts`, `relativeTo:`) et non les `Theme.Font` fixes de la bannière : la carte n'existe que sur iPhone, où le Dynamic Type est de règle. Elle se place juste au-dessus de la bannière.
8. **Rappel du médaillon.** La phrase passe juste sous le titre, avant le sous-titre. `MilestoneShareCard` ne change pas.
9. **Validation médicale.** « La liste des seuils à faire valider » n'existe que comme commentaire dans `IntakeSafety.swift` et comme ligne de la ROADMAP. Les + 500 ml sont notés dans `UsageReason.swift` et dans la ligne ROADMAP du Task 5.

## Structure des fichiers

| Fichier | Rôle |
|---|---|
| `HydroBarCore/UsageReason.swift` (nouveau) | `UsageReason` (effets, suggestion), `UsageReasonCard` |
| `HydroBarCore/UsageReasonStore.swift` (nouveau) | les deux clés, et la décision de fin d'accueil |
| `HydroBarCore/GoalSuggestion.swift` | `goalMl(forWeightKg:extraMl:)`, paramètre par défaut `0` |
| `HydroBarTests/UsageReasonTests.swift` (nouveau) | tests Core et fin d'accueil |
| `HydroBarShared/HydrationManager+UsageReason.swift` (nouveau) | branchement côté app |
| `HydroBarUI/UsageReasonText.swift` (nouveau) | libellés, phrases de rappel, textes de l'étape |
| `HydroBarUI/UsageReasonPicker.swift` (nouveau) | sélecteur « Pourquoi HydroBar », iPhone et Mac |
| `HydroBarUI/OnboardingView.swift` | étape 1 Mac, état `reason` commun, `stepCount = 4`, « Passer », fin |
| `HydroBarUI/OnboardingView+iOS.swift` | étape 1 iPhone, note du médecin, mention « Recommandé » |
| `HydroBariOS/UsageReasonPrompt.swift` (nouveau) | carte d'Aujourd'hui |
| `HydroBariOS/TodayView.swift` | place de la carte, ancre Debug, rappel passé au médaillon |
| `HydroBariOS/HydroBariOSApp.swift` | `RootView` lit `onboardingIsSettled` |
| `HydroBariOS/StreakSheet.swift` | phrase de rappel sous l'explication |
| `HydroBariOS/MilestoneOverlay.swift` | phrase de rappel sous le titre |
| `HydroBariOS/HydrationSettingsForm.swift`, `HydroBar/HydrationSettingsPage.swift` | sélecteur |
| `HydroBarShared/Localizable.xcstrings` | 17 clés nouvelles |
| `docs/TESTFLIGHT_IOS.md`, `docs/ROADMAP_FONCTIONNALITES.md` | recette et feuille de route |

## Commandes de référence

Elles se lancent depuis `/Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification`, avec la signature désactivée.

```bash
# TEST — tous les tests unitaires Mac (≈ 2 min). Seulement HydroBarTests :
# le lanceur des tests d'interface plante sans signature.
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd \
  -only-testing:HydroBarTests CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|TEST (SUCCEEDED|FAILED)"

# TEST_ONE — une suite
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Debug -destination 'platform=macOS' -derivedDataPath build/dd \
  -only-testing:HydroBarTests/<Suite> CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|✔|TEST (SUCCEEDED|FAILED)"

# GUARDS — deux commandes
bash src/scripts/check-core-imports.sh
bash src/scripts/check-core-standalone.sh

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

# SIM — UNIQUEMENT l'iPhone 18 Pro Max (iOS 27.0). Le 18 Pro sert à une autre session.
DEV=0F6CB3BD-C3FA-448E-8335-DA52F0F680CE
xcrun simctl boot $DEV 2>/dev/null; xcrun simctl bootstatus $DEV -b >/dev/null
xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
xcrun simctl install $DEV build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app

# SHOT — lance l'app en français avec des arguments et capture l'écran.
# La fonction ne survit pas d'un appel Bash à l'autre : la définir dans la
# même commande que ses appels, avec DEV.
shot() { local name=$1; shift
  xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
  xcrun simctl launch $DEV com.adxcool.HydroBar "$@" -AppleLanguages "(fr)" -AppleLocale fr_FR >/dev/null
  sleep 4
  xcrun simctl io $DEV screenshot "build/shot-$name.png"; }
```

**Arguments Debug.** `-HBScreen onboarding` force l'accueil, quel que soit `hasCompletedOnboarding` (`RootView`). `-HBOnboardingStep N` l'ouvre à l'étape N, de 1 à `stepCount`, donc de 1 à 4 après ce plan. Ce plan ajoute deux arguments :
- `-HBUsageReason <raw>` présélectionne une raison dans l'accueil ;
- `-HBTodayAnchor reason` fait défiler Aujourd'hui jusqu'à la carte.

Pour les captures, l'état des préférences se force aussi par le domaine des arguments, sans rien écrire sur le simulateur : `-hasCompletedOnboarding YES -usageReason "" -usageReasonAsked NO` fait apparaître la carte, et `-usageReason habit` fournit une raison enregistrée. Dans ce mode, un tap n'a pas d'effet visible, puisque l'argument masque la valeur écrite. C'est sans importance pour une capture.

Les captures vont dans `build/`, qui n'est pas versionné. On les lit avec l'outil Read.

---

### Task 1: Raisons, store et carte (Core)

**Files:**
- Create: `src/HydroBar/HydroBarCore/UsageReason.swift`
- Create: `src/HydroBar/HydroBarCore/UsageReasonStore.swift`
- Modify: `src/HydroBar/HydroBarCore/GoalSuggestion.swift:23-29` (`goalMl` reçoit `extraMl`)
- Test: `src/HydroBar/HydroBarTests/UsageReasonTests.swift`

**Interfaces:**
- Consumes: `GoalSuggestion.goalMl(forWeightKg:)` (`HydroBarCore/GoalSuggestion.swift`) et `HydrationLimits.goal` (`HydroBarCore/DeepLink.swift`).
- Produces:
  - `enum UsageReason: String, CaseIterable, Codable { case forget, habit, active, medical, track; var suggestsReminders: Bool; var hidesStreak: Bool; var offersWeightSuggestion: Bool; var goalSuggestionExtraMl: Double; func goalSuggestion(forWeightKg weight: Double) -> Double? }`
  - `enum UsageReasonCard { static func isNeeded(onboardingCompleted: Bool, reason: UsageReason?, asked: Bool) -> Bool }`
  - `struct UsageReasonStore { static let reasonKey = "usageReason"; static let askedKey = "usageReasonAsked"; init(defaults: UserDefaults = .standard); var reason: UsageReason? { get }; var asked: Bool { get }; func setReason(_ reason: UsageReason?); func markAsked(); func completeOnboarding(with reason: UsageReason?, showStreak: Bool) -> Bool }`
  - `GoalSuggestion.goalMl(forWeightKg weight: Double, extraMl: Double = 0) -> Double?`

- [ ] **Step 1: Tests qui échouent**

`src/HydroBar/HydroBarTests/UsageReasonTests.swift` :

```swift
//
//  UsageReasonTests.swift
//  HydroBarTests
//
//  « Qu'est-ce qui vous amène ? » : effets des raisons, suggestion
//  d'objectif, carte d'Aujourd'hui, stockage et fin de l'accueil.
//

import Foundation
import Testing
@testable import HydroBar

struct UsageReasonTests {
    func freshDefaults() -> UserDefaults {
        UserDefaults(suiteName: "UsageReasonTests-\(UUID())") ?? .standard
    }

    // MARK: Raisons et effets

    @Test func rawValuesAreStable() {
        // Stockées dans les préférences : ne jamais les renommer.
        #expect(UsageReason.allCases.map(\.rawValue) == ["forget", "habit", "active", "medical", "track"])
    }

    @Test func effectsFollowTheSpecTable() {
        #expect(UsageReason.allCases.filter(\.suggestsReminders) == [.forget, .habit])
        #expect(UsageReason.allCases.filter(\.hidesStreak) == [.track])
        #expect(UsageReason.allCases.filter { !$0.offersWeightSuggestion } == [.medical])
        #expect(UsageReason.allCases.filter { $0.goalSuggestionExtraMl != 0 } == [.active])
        #expect(UsageReason.active.goalSuggestionExtraMl == 500)
    }

    // MARK: Suggestion d'objectif

    @Test(arguments: [UsageReason.forget, .habit, .track])
    func plainReasonsKeepTheWeightRule(reason: UsageReason) {
        #expect(reason.goalSuggestion(forWeightKg: 70) == 2100)
        #expect(reason.goalSuggestion(forWeightKg: 62) == GoalSuggestion.goalMl(forWeightKg: 62))
    }

    @Test func activeAdds500BeforeRounding() {
        #expect(UsageReason.active.goalSuggestion(forWeightKg: 70) == 2600)
        #expect(UsageReason.active.goalSuggestion(forWeightKg: 62) == 2350)   // 1 860 + 500 = 2 360 → 2 350
        #expect(UsageReason.active.goalSuggestion(forWeightKg: 300) == 9500)
    }

    @Test func extraStaysWithinTheGoalBounds() {
        #expect(GoalSuggestion.goalMl(forWeightKg: 300, extraMl: 5_000) == HydrationLimits.goal.upperBound)
        #expect(GoalSuggestion.goalMl(forWeightKg: 70, extraMl: 0) == GoalSuggestion.goalMl(forWeightKg: 70))
    }

    @Test func medicalNeverSuggests() {
        #expect(UsageReason.medical.goalSuggestion(forWeightKg: 70) == nil)
    }

    @Test func implausibleWeightGivesNothing() {
        #expect(UsageReason.active.goalSuggestion(forWeightKg: 5) == nil)
        #expect(UsageReason.forget.goalSuggestion(forWeightKg: .nan) == nil)
        #expect(UsageReason.habit.goalSuggestion(forWeightKg: 900) == nil)
    }

    // MARK: Carte d'Aujourd'hui

    @Test func cardOnlyAfterOnboardingAndWithoutAnswer() {
        #expect(UsageReasonCard.isNeeded(onboardingCompleted: true, reason: nil, asked: false))
        #expect(!UsageReasonCard.isNeeded(onboardingCompleted: false, reason: nil, asked: false))
        #expect(!UsageReasonCard.isNeeded(onboardingCompleted: true, reason: .habit, asked: false))
        #expect(!UsageReasonCard.isNeeded(onboardingCompleted: true, reason: nil, asked: true))
    }

    // MARK: Stockage

    @Test func emptyStore() {
        let store = UsageReasonStore(defaults: freshDefaults())
        #expect(store.reason == nil)
        #expect(!store.asked)
    }

    @Test func roundTrip() {
        let defaults = freshDefaults()
        UsageReasonStore(defaults: defaults).setReason(.active)
        let reread = UsageReasonStore(defaults: defaults)
        #expect(reread.reason == .active)
        #expect(reread.asked)
        #expect(defaults.string(forKey: UsageReasonStore.reasonKey) == "active")
    }

    @Test func unknownRawValueReadsAsNil() {
        let defaults = freshDefaults()
        defaults.set("dehydrated", forKey: UsageReasonStore.reasonKey)
        #expect(UsageReasonStore(defaults: defaults).reason == nil)
    }

    @Test func notSpecifiedClearsTheReasonButStaysAsked() {
        let defaults = freshDefaults()
        let store = UsageReasonStore(defaults: defaults)
        store.setReason(.habit)
        store.setReason(nil)
        #expect(store.reason == nil)
        #expect(defaults.object(forKey: UsageReasonStore.reasonKey) == nil)
        #expect(store.asked)
    }

    @Test func laterOnlyMarksAsked() {
        let store = UsageReasonStore(defaults: freshDefaults())
        store.markAsked()
        #expect(store.reason == nil)
        #expect(store.asked)
    }

    // MARK: Fin de l'accueil

    @Test(arguments: UsageReason.allCases)
    func finishingRecordsTheReason(reason: UsageReason) {
        let store = UsageReasonStore(defaults: freshDefaults())
        let streakVisible = store.completeOnboarding(with: reason, showStreak: true)
        // Seul `track` masque la série ; les autres raisons n'y touchent pas.
        #expect(streakVisible == (reason != .track))
        #expect(store.reason == reason)
        #expect(store.asked)
    }

    @Test func finishingNeverShowsAHiddenStreak() {
        let store = UsageReasonStore(defaults: freshDefaults())
        #expect(store.completeOnboarding(with: .habit, showStreak: false) == false)
    }

    @Test func skippingRecordsNoReason() {
        let store = UsageReasonStore(defaults: freshDefaults())
        #expect(store.completeOnboarding(with: nil, showStreak: true))
        #expect(store.reason == nil)
        #expect(store.asked)
        // « Passer » : la carte ne sera jamais proposée.
        #expect(!UsageReasonCard.isNeeded(onboardingCompleted: true, reason: store.reason, asked: store.asked))
    }
}
```

- [ ] **Step 2: Lancer et voir l'échec**

Run: TEST_ONE avec `<Suite>` = `UsageReasonTests`
Expected : erreur de compilation, `UsageReason` introuvable.

- [ ] **Step 3: Implémentation**

Dans `src/HydroBar/HydroBarCore/GoalSuggestion.swift`, remplacer :

```swift
    /// Objectif suggéré, arrondi aux 50 ml et borné comme toute saisie
    /// d'objectif ; `nil` pour un poids invraisemblable.
    static func goalMl(forWeightKg weight: Double) -> Double? {
        guard weight.isFinite, plausibleWeightKg.contains(weight) else { return nil }
        let rounded = (weight * millilitersPerKilogram / 50).rounded() * 50
        return min(max(rounded, HydrationLimits.goal.lowerBound), HydrationLimits.goal.upperBound)
    }
```

par :

```swift
    /// Objectif suggéré, arrondi aux 50 ml et borné comme toute saisie
    /// d'objectif ; `nil` pour un poids invraisemblable. `extraMl` s'ajoute
    /// avant l'arrondi (cf. UsageReason : + 500 ml pour le sport ou la chaleur).
    static func goalMl(forWeightKg weight: Double, extraMl: Double = 0) -> Double? {
        guard weight.isFinite, plausibleWeightKg.contains(weight) else { return nil }
        let rounded = ((weight * millilitersPerKilogram + extraMl) / 50).rounded() * 50
        return min(max(rounded, HydrationLimits.goal.lowerBound), HydrationLimits.goal.upperBound)
    }
```

`src/HydroBar/HydroBarCore/UsageReason.swift` :

```swift
//
//  UsageReason.swift
//  HydroBar
//
//  « Qu'est-ce qui vous amène ? » (spec onboarding-pourquoi). La raison
//  préremplit l'accueil (suggestion d'objectif, mention des rappels, série
//  masquée pour « juste voir »), puis sert de phrase de rappel. Les textes
//  vivent dans HydroBarUI (UsageReasonText.swift). Pur.
//
//  Le supplément de 500 ml (`active`) est une valeur de départ, à faire
//  valider par un clinicien avec les seuils d'IntakeSafety.
//

import Foundation

enum UsageReason: String, CaseIterable, Codable {
    // Valeurs brutes stockées dans les préférences : ne pas les renommer.
    case forget, habit, active, medical, track

    /// L'étape Rappels affiche « Recommandé pour vous ». Rien n'est activé
    /// à la place de la personne.
    var suggestsReminders: Bool {
        self == .forget || self == .habit
    }

    /// La série est masquée à la fin de l'accueil, jamais au simple choix.
    var hidesStreak: Bool {
        self == .track
    }

    /// Avis médical : aucun calcul, l'objectif vient du médecin.
    var offersWeightSuggestion: Bool {
        self != .medical
    }

    /// Ajouté à la suggestion d'après le poids, avant l'arrondi.
    var goalSuggestionExtraMl: Double {
        self == .active ? 500 : 0
    }

    /// La suggestion de l'étape Objectif : poids × 30 ml, plus le
    /// supplément, arrondie et bornée comme `GoalSuggestion.goalMl`. `nil`
    /// pour `medical` ou pour un poids invraisemblable.
    func goalSuggestion(forWeightKg weight: Double) -> Double? {
        guard offersWeightSuggestion else { return nil }
        return GoalSuggestion.goalMl(forWeightKg: weight, extraMl: goalSuggestionExtraMl)
    }
}

/// La carte d'Aujourd'hui (iPhone) : une seule fois, pour qui a passé
/// l'accueil sans répondre. « Passer » et « Plus tard » comptent comme posée.
enum UsageReasonCard {
    static func isNeeded(onboardingCompleted: Bool, reason: UsageReason?, asked: Bool) -> Bool {
        onboardingCompleted && reason == nil && !asked
    }
}
```

`src/HydroBar/HydroBarCore/UsageReasonStore.swift` :

```swift
//
//  UsageReasonStore.swift
//  HydroBar
//
//  La raison choisie et le fait que la question a été posée. Local à
//  l'appareil : rien n'est synchronisé ni envoyé. Les préférences sont
//  injectées (défaut : `.standard`).
//

import Foundation

struct UsageReasonStore {
    /// Valeur brute de `UsageReason`, absente si aucune raison n'a été choisie.
    static let reasonKey = "usageReason"
    /// Vrai dès que la question a reçu une réponse, a été passée ou écartée.
    static let askedKey = "usageReasonAsked"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// `nil` sans raison, ou pour une valeur brute inconnue.
    var reason: UsageReason? {
        defaults.string(forKey: Self.reasonKey).flatMap(UsageReason.init(rawValue:))
    }

    var asked: Bool {
        defaults.bool(forKey: Self.askedKey)
    }

    /// Carte, Réglages, fin de l'accueil. `nil` (« Non précisé ») efface la
    /// raison ; dans tous les cas, la question est marquée posée.
    func setReason(_ reason: UsageReason?) {
        if let reason {
            defaults.set(reason.rawValue, forKey: Self.reasonKey)
        } else {
            defaults.removeObject(forKey: Self.reasonKey)
        }
        markAsked()
    }

    /// « Plus tard » ou « Passer » : la carte ne reviendra pas.
    func markAsked() {
        defaults.set(true, forKey: Self.askedKey)
    }

    /// « Terminé » de l'accueil : enregistre la raison (« Passer » n'en
    /// enregistre aucune) et renvoie la visibilité de la série à appliquer.
    /// Seul `track` la masque ; une série déjà masquée le reste.
    func completeOnboarding(with reason: UsageReason?, showStreak: Bool) -> Bool {
        if let reason {
            setReason(reason)
        } else {
            markAsked()
        }
        return reason?.hidesStreak == true ? false : showStreak
    }
}
```

- [ ] **Step 4: Lancer et voir passer**

Run: TEST_ONE avec `<Suite>` = `UsageReasonTests`, puis TEST et GUARDS.
Expected : la suite passe, `TEST SUCCEEDED`, et les deux scripts de GUARDS sortent sans erreur. `GoalSuggestionTests` reste vert : le paramètre par défaut garde les appels existants.

- [ ] **Step 5: Commit**

```bash
git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification add src/HydroBar/HydroBarCore/UsageReason.swift src/HydroBar/HydroBarCore/UsageReasonStore.swift src/HydroBar/HydroBarCore/GoalSuggestion.swift src/HydroBar/HydroBarTests/UsageReasonTests.swift
```

```bash
git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification commit -m "Core : raisons d'usage, suggestion ajustée et store" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Manager, textes partagés et sélecteur des Réglages

**Files:**
- Create: `src/HydroBar/HydroBarShared/HydrationManager+UsageReason.swift`
- Create: `src/HydroBar/HydroBarUI/UsageReasonText.swift`
- Create: `src/HydroBar/HydroBarUI/UsageReasonPicker.swift`
- Modify: `src/HydroBar/HydroBariOS/HydroBariOSApp.swift:61-65` (`RootView` lit `onboardingIsSettled`)
- Modify: `src/HydroBar/HydroBariOS/HydrationSettingsForm.swift:65-78` (section du sélecteur)
- Modify: `src/HydroBar/HydroBar/HydrationSettingsPage.swift:18-26, 67-73` (carte du sélecteur)

**Interfaces:**
- Consumes: Task 1 (`UsageReason`, `UsageReasonStore`). Côté manager : `showStreak`, `setShowStreak(_:)` (`HydrationManager+Streak.swift`), `log.events`, et `OnboardingGate.isNeeded(completed:hasEvents:hasStoredGoal:hasStoredPresets:)`.
- Produces :
  - sur `HydrationManager` :
    - `var usageReason: UsageReason? { get }`
    - `var usageReasonAsked: Bool { get }`
    - `func setUsageReason(_ reason: UsageReason?)`
    - `func markUsageReasonAsked()`
    - `func completeOnboarding(with reason: UsageReason?)`
    - `var onboardingIsSettled: Bool { get }`
  - `extension UsageReason { var label: String { get }; var recall: String? { get } }`
  - `enum UsageReasonText { static var question: String; static var onboardingSubtitle: String; static var skip: String; static var recommended: String; static var doctorNote: String; static var activeExtraNote: String; static var settingsLabel: String; static var notSpecified: String; static var later: String }`
  - `struct UsageReasonPicker: View { @ObservedObject var manager: HydrationManager }`

- [ ] **Step 1: Le manager**

`src/HydroBar/HydroBarShared/HydrationManager+UsageReason.swift` :

```swift
//
//  HydrationManager+UsageReason.swift
//  HydroBar
//
//  « Qu'est-ce qui vous amène ? » côté app. La logique vit dans Core
//  (UsageReason, UsageReasonStore) ; ce fichier la branche. Seule la fin de
//  l'accueil touche un réglage : `track` y masque la série. La carte et les
//  Réglages ne changent que la phrase de rappel.
//

import Foundation

extension HydrationManager {
    var usageReason: UsageReason? {
        UsageReasonStore().reason
    }

    var usageReasonAsked: Bool {
        UsageReasonStore().asked
    }

    /// Carte d'Aujourd'hui et Réglages. Aucun réglage ne bouge, même pour
    /// `track`.
    func setUsageReason(_ reason: UsageReason?) {
        objectWillChange.send()
        UsageReasonStore().setReason(reason)
    }

    /// « Plus tard » sur la carte : elle ne revient plus.
    func markUsageReasonAsked() {
        objectWillChange.send()
        UsageReasonStore().markAsked()
    }

    /// « Terminé » de l'accueil, avant que l'hôte ne le ferme : la raison
    /// est enregistrée, la question marquée posée, et la série masquée pour
    /// `track`. Jamais au simple tap sur une raison.
    func completeOnboarding(with reason: UsageReason?) {
        objectWillChange.send()
        let streakVisible = UsageReasonStore().completeOnboarding(with: reason, showStreak: showStreak)
        if streakVisible != showStreak { setShowStreak(streakVisible) }
    }

    /// L'accueil n'a plus lieu d'être : il est terminé, ou l'app était déjà
    /// réglée (OnboardingGate). Sur iPhone, `hasCompletedOnboarding` reste
    /// faux dans ce second cas : le drapeau seul ne suffit pas.
    var onboardingIsSettled: Bool {
        let defaults = UserDefaults.standard
        return !OnboardingGate.isNeeded(
            completed: defaults.bool(forKey: OnboardingGate.completedKey),
            hasEvents: !log.events.isEmpty,
            hasStoredGoal: defaults.object(forKey: "targetMl") != nil,
            hasStoredPresets: defaults.object(forKey: "presetsMl") != nil)
    }
}
```

Dans `src/HydroBar/HydroBariOS/HydroBariOSApp.swift`, remplacer :

```swift
                let needsOnboarding = Self.debugScreen == "onboarding" || OnboardingGate.isNeeded(
                    completed: UserDefaults.standard.bool(forKey: OnboardingGate.completedKey),
                    hasEvents: !manager.log.events.isEmpty,
                    hasStoredGoal: UserDefaults.standard.object(forKey: "targetMl") != nil,
                    hasStoredPresets: UserDefaults.standard.object(forKey: "presetsMl") != nil)
```

par :

```swift
                // Même règle que la carte « Qu'est-ce qui vous amène ? »
                // (HydrationManager+UsageReason.swift).
                let needsOnboarding = Self.debugScreen == "onboarding" || !manager.onboardingIsSettled
```

- [ ] **Step 2: Les textes**

`src/HydroBar/HydroBarUI/UsageReasonText.swift` :

```swift
//
//  UsageReasonText.swift
//  HydroBar
//
//  Les textes de « Qu'est-ce qui vous amène ? » : libellés des raisons,
//  phrases de rappel, titre et boutons. Core n'en porte aucun.
//

import Foundation

extension UsageReason {
    /// Le choix, dans l'accueil, la carte d'Aujourd'hui et les Réglages.
    var label: String {
        switch self {
        case .forget:
            String(localized: "I forget to drink", comment: "Usage reason: the user forgets to drink")
        case .habit:
            String(localized: "I want to build a habit", comment: "Usage reason: the user wants a drinking habit")
        case .active:
            String(localized: "I exercise or it's hot", comment: "Usage reason: sport or hot weather")
        case .medical:
            String(localized: "I follow medical advice", comment: "Usage reason: the user follows a doctor's goal")
        case .track:
            String(localized: "I just want to see what I drink", comment: "Usage reason: tracking only")
        }
    }

    /// Phrase de rappel (feuille Série, médaillon) ; aucune pour « juste voir ».
    var recall: String? {
        switch self {
        case .forget:
            String(localized: "You wanted to stop forgetting to drink.",
                   comment: "Usage reason reminder line (Streak sheet, milestone)")
        case .habit:
            String(localized: "You wanted to make it a habit.",
                   comment: "Usage reason reminder line (Streak sheet, milestone)")
        case .active:
            String(localized: "You wanted to drink well on sports or hot days.",
                   comment: "Usage reason reminder line (Streak sheet, milestone)")
        case .medical:
            String(localized: "You're following your doctor's goal.",
                   comment: "Usage reason reminder line (Streak sheet, milestone)")
        case .track:
            nil
        }
    }
}

enum UsageReasonText {
    static var question: String {
        String(localized: "What brings you here?",
               comment: "Usage reason question: onboarding step title and Today card title")
    }

    static var onboardingSubtitle: String {
        String(localized: "Your answer sets up the next steps. You can change it in Settings.",
               comment: "Onboarding: subtitle of the usage reason step")
    }

    static var skip: String {
        String(localized: "Skip", comment: "Onboarding navigation: skip the usage reason question")
    }

    static var recommended: String {
        String(localized: "Recommended for you",
               comment: "Onboarding: shown next to the reminders toggle when the usage reason suggests reminders")
    }

    static var doctorNote: String {
        String(localized: "Use the goal your doctor gave you.",
               comment: "Onboarding: replaces the weight-based goal suggestion when the usage reason is medical advice")
    }

    /// Sous la suggestion de l'étape Objectif, pour `active` seulement.
    static var activeExtraNote: String {
        String(localized: "Includes 500 ml more for exercise or heat.",
               comment: "Onboarding: shown under the goal suggestion when the usage reason is sport or heat")
    }

    static var settingsLabel: String {
        String(localized: "Why HydroBar", comment: "Settings picker: the usage reason")
    }

    static var notSpecified: String {
        String(localized: "Not specified", comment: "Settings picker: no usage reason")
    }

    /// Clé existante (« Plus tard »), même sens.
    static var later: String {
        String(localized: "Later", comment: "Apply the new language at next launch")
    }
}
```

Le commentaire de « Later » reprend celui du catalogue : la clé est partagée, et une extraction future ne créera pas de conflit de commentaire.

- [ ] **Step 3: Le sélecteur**

`src/HydroBar/HydroBarUI/UsageReasonPicker.swift` :

```swift
//
//  UsageReasonPicker.swift
//  HydroBar
//
//  « Pourquoi HydroBar » dans les Réglages, sur iPhone et sur Mac : les 5
//  raisons et « Non précisé ». Ne change que la phrase de rappel.
//

import SwiftUI

struct UsageReasonPicker: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        Picker(selection: Binding(get: { manager.usageReason }, set: { manager.setUsageReason($0) })) {
            Text(verbatim: UsageReasonText.notSpecified).tag(UsageReason?.none)
            ForEach(UsageReason.allCases, id: \.self) { reason in
                Text(verbatim: reason.label).tag(UsageReason?.some(reason))
            }
        } label: {
            Text(verbatim: UsageReasonText.settingsLabel)
        }
    }
}
```

Dans `src/HydroBar/HydroBariOS/HydrationSettingsForm.swift`, après la `Section` du mode gourde (elle se termine juste avant `}` puis `.modifier(KeyboardDoneToolbar())`), ajouter :

```swift

            Section {
                UsageReasonPicker(manager: manager)
            }
```

Dans `src/HydroBar/HydroBar/HydrationSettingsPage.swift` :

1. Dans `body`, remplacer `streakCard` par deux lignes :

```swift
            streakCard
            reasonCard
```

2. Juste après la propriété `streakCard`, ajouter :

```swift

    private var reasonCard: some View {
        SettingsCard {
            UsageReasonPicker(manager: manager)
        }
    }
```

- [ ] **Step 4: Vérifier**

Run: BUILD_IOS, puis BUILD_APPSTORE, TEST, GUARDS et LINT.
Expected : `BUILD SUCCEEDED` deux fois, `TEST SUCCEEDED`, aucune erreur de lint. `HydrationManager.swift` n'a pas changé : `git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification diff --stat` ne le cite pas.

- [ ] **Step 5: Commit**

```bash
git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification add src/HydroBar/HydroBarShared/HydrationManager+UsageReason.swift src/HydroBar/HydroBarUI/UsageReasonText.swift src/HydroBar/HydroBarUI/UsageReasonPicker.swift src/HydroBar/HydroBariOS/HydroBariOSApp.swift src/HydroBar/HydroBariOS/HydrationSettingsForm.swift src/HydroBar/HydroBar/HydrationSettingsPage.swift
```

```bash
git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification commit -m "Partagé : raison d'usage dans le manager et sélecteur des Réglages" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: L'étape 1 de l'accueil, iPhone et Mac

**Files:**
- Modify: `src/HydroBar/HydroBarUI/OnboardingView.swift` (en-tête, état, `stepCount`, `body` Mac, étape objectif Mac, étape rappels Mac, pied de page Mac, `suggestedGoal`, `iosBody`, `applyDebugStep`)
- Modify: `src/HydroBar/HydroBarUI/OnboardingView+iOS.swift` (propriétés, `init`, `body`, anneau, étape 1, étape objectif, précision `active` dans `suggestionCard`, étape rappels, pied de page, commentaire de `stepLayout`)

**Interfaces:**
- Consumes: Task 1 (`UsageReason`, `goalSuggestion(forWeightKg:)`, `suggestsReminders`) et Task 2 (`UsageReasonText`, dont `activeExtraNote`, `UsageReason.label`, `HydrationManager.completeOnboarding(with:)`).
- Produces:
  - `OnboardingView.nextTitle(step: Int, reason: UsageReason?) -> String` (statique) ;
  - `PhoneOnboardingView.init(…)` reçoit `reason: Binding<UsageReason?>` juste après `remindersDenied:`.

  Les hôtes ne changent pas : `OnboardingView(manager:onFinish:)` garde sa signature, et `onFinish` est appelé après `completeOnboarding(with:)`.

- [ ] **Step 1: L'état commun et le Mac (`OnboardingView.swift`)**

1. En-tête : remplacer les lignes 9 à 11 du commentaire (« Trois écrans : … demandée. ») par :

```swift
//  Quatre écrans : la raison (« Qu'est-ce qui vous amène ? »), l'objectif
//  (avec la suggestion de F21, ajustée par la raison), les presets, les
//  rappels. C'est au quatrième, et seulement si l'utilisateur active les
//  rappels, que l'autorisation des notifications est demandée.
```

2. États : sous `@State private var remindersDenied = false`, ajouter :

```swift
    /// La raison choisie à l'étape 1 ; `nil` tant que rien n'est choisi.
    /// Elle n'est enregistrée qu'à « Terminé » (`finishOnboarding`).
    @State private var reason: UsageReason?
```

et remplacer `private let stepCount = 3` par `private let stepCount = 4`.

3. `body` Mac : remplacer le `switch` par :

```swift
                switch step {
                case 0: reasonStep
                case 1: goalStep
                case 2: presetsStep
                default: remindersStep
                }
```

4. Juste avant `// MARK: Étape 1 — objectif`, ajouter l'étape 1 Mac, et renommer les trois marques suivantes en « Étape 2 — objectif », « Étape 3 — presets » et « Étape 4 — rappels » :

```swift
    // MARK: Étape 1 — raison

    #if os(macOS)
    /// Une liste de choix : le groupe radio annonce la raison choisie à VoiceOver.
    private var reasonStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            header(title: UsageReasonText.question, subtitle: UsageReasonText.onboardingSubtitle)

            Picker(UsageReasonText.question, selection: $reason) {
                ForEach(UsageReason.allCases, id: \.self) { item in
                    Text(verbatim: item.label).tag(UsageReason?.some(item))
                }
            }
            .pickerStyle(.radioGroup)
            .labelsHidden()
        }
    }
    #endif

```

5. Étape objectif Mac : dans `goalStep`, remplacer tout le bloc qui va de `Divider()` à la fin de l'avertissement (le `Text("About 30 ml per kilogram…")` et ses quatre modificateurs) par :

```swift
            Divider()

            if reason == .medical {
                // Avis médical : aucun calcul, l'objectif vient du médecin.
                Label(UsageReasonText.doctorNote, systemImage: "stethoscope")
                    .font(Theme.Font.calloutMedium)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                weightSuggestion
            }
```

Puis ajouter, juste après la fermeture de `goalStep` et avant son `#endif` :

```swift

    /// Suggestion d'après le poids (F21), ajustée par la raison.
    private var weightSuggestion: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Not sure? Get a suggestion from your weight.",
                 comment: "Onboarding: goal suggestion prompt")
                .font(Theme.Font.calloutMedium)
            HStack(spacing: 8) {
                TextField("", text: $weightText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 80)
                Text(verbatim: GoalSuggestion.prefersPounds() ? "lb" : "kg")
                    .foregroundColor(.secondary)
                if let suggestion = suggestedGoal {
                    Button(String(format: String(localized: "Use %@", comment: "Onboarding: apply the suggested goal; %@ is an amount"),
                                  manager.displayValue(for: suggestion))) {
                        manager.targetMl = suggestion
                    }
                }
            }
            // Sport ou chaleur : la suggestion compte 500 ml de plus, et le dit.
            if reason == .active {
                Text(verbatim: UsageReasonText.activeExtraNote)
                    .font(Theme.Font.caption)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("About 30 ml per kilogram. A starting point, not medical advice: activity, heat and diet change your needs. Your weight is not saved.",
                 comment: "Onboarding: goal suggestion disclaimer")
                .font(Theme.Font.caption)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
```

6. `suggestedGoal` : remplacer la propriété par :

```swift
    private var suggestedGoal: Double? {
        guard let value = NumberInput.parse(weightText) else { return nil }
        let kilograms = GoalSuggestion.prefersPounds() ? GoalSuggestion.kilograms(fromPounds: value) : value
        // La raison ajuste la suggestion : + 500 ml pour le sport ou la
        // chaleur, aucune pour un avis médical. Sans raison, la règle de F21.
        guard let reason else { return GoalSuggestion.goalMl(forWeightKg: kilograms) }
        return reason.goalSuggestion(forWeightKg: kilograms)
    }
```

7. Étape rappels Mac : dans `remindersStep`, remplacer le `Toggle(String(localized: "Enable reminders", …))` et son `.toggleStyle(.switch)` par :

```swift
            HStack(spacing: 8) {
                Toggle(String(localized: "Enable reminders", comment: "Toggle label to enable reminders"),
                       isOn: Binding(
                        get: { manager.notificationsEnabled },
                        set: { newValue in
                            manager.setRemindersEnabled(newValue) { granted in
                                remindersDenied = newValue && !granted
                            }
                        }))
                    .toggleStyle(.switch)
                // Une mention seulement : rien n'est activé à la place de la personne.
                if reason?.suggestsReminders == true {
                    Text(verbatim: UsageReasonText.recommended)
                        .font(Theme.Font.caption)
                        .foregroundColor(.secondary)
                }
            }
```

8. Pied de page Mac : remplacer le bloc `if step < stepCount - 1 { … } else { … }` par :

```swift
            if step < stepCount - 1 {
                Button(Self.nextTitle(step: step, reason: reason)) { step += 1 }
                    .keyboardShortcut(.defaultAction)
            } else {
                Button(String(localized: "Done", comment: "Onboarding navigation")) { finishOnboarding() }
                    .keyboardShortcut(.defaultAction)
            }
```

9. Sous `// MARK: Utilitaires`, avant `#if os(macOS)` et `header(title:subtitle:)`, ajouter (hors de tout `#if`) :

```swift
    /// « Skip » à l'étape 1 tant que rien n'est choisi, « Next » sinon. Les
    /// deux avancent ; « Skip » n'enregistre aucune raison.
    static func nextTitle(step: Int, reason: UsageReason?) -> String {
        step == 0 && reason == nil
            ? UsageReasonText.skip
            : String(localized: "Next", comment: "Onboarding navigation")
    }

    /// « Done » : la raison est enregistrée et `track` masque la série,
    /// puis l'hôte ferme l'accueil (et écrit hasCompletedOnboarding).
    private func finishOnboarding() {
        manager.completeOnboarding(with: reason)
        onFinish()
    }

```

10. `iosBody` : ajouter `reason: $reason,` juste après `remindersDenied: $remindersDenied,`, et remplacer `onFinish: onFinish)` par `onFinish: finishOnboarding)`.

11. `applyDebugStep` : remplacer la fonction et son commentaire par :

```swift
    /// Debug : `-HBOnboardingStep 1…4` ouvre l'accueil à une étape donnée, et
    /// `-HBUsageReason forget|habit|active|medical|track` y présélectionne une
    /// raison, pour les captures au simulateur.
    private func applyDebugStep() {
        #if DEBUG
        let requested = UserDefaults.standard.integer(forKey: "HBOnboardingStep")
        if (1...stepCount).contains(requested) { step = requested - 1 }
        if let raw = UserDefaults.standard.string(forKey: "HBUsageReason"),
           let preset = UsageReason(rawValue: raw) {
            reason = preset
        }
        #endif
    }
```

- [ ] **Step 2: L'iPhone (`OnboardingView+iOS.swift`)**

1. Propriétés : sous `@Binding var remindersDenied: Bool`, ajouter :

```swift
    /// La raison de l'étape 1, partagée avec OnboardingView.
    @Binding var reason: UsageReason?
```

2. `init` : remplacer la première ligne de la signature par

```swift
    init(manager: HydrationManager, step: Binding<Int>, weightText: Binding<String>, remindersDenied: Binding<Bool>,
         reason: Binding<UsageReason?>,
```

et ajouter `_reason = reason` juste après `_remindersDenied = remindersDenied`.

3. `body` : remplacer le `switch` par :

```swift
                        switch step {
                        case 0: iosReasonStep
                        case 1: iosGoalStep
                        case 2: iosPresetsStep
                        default: iosRemindersStep
                        }
```

4. Anneau : remplacer le commentaire `/// Le petit anneau d'eau, rempli d'un tiers par étape, et « Step 1 of 3 ».` par `/// Le petit anneau d'eau, rempli d'un quart par étape, et « Step 1 of 4 ».` Le calcul (`Double(step + 1) / Double(stepCount)`) ne change pas.

5. Remplacer la marque `// MARK: Étape 1 — objectif` par l'étape 1 suivie de la nouvelle marque. Renommer aussi « Étape 2 — presets » en « Étape 3 — presets » et « Étape 3 — rappels » en « Étape 4 — rappels ».

```swift
    // MARK: Étape 1 — raison

    /// « Qu'est-ce qui vous amène ? » : cinq boutons pleine largeur, un seul
    /// choix. Le choix ne règle rien tout de suite (spec § 3) ; il prépare
    /// les étapes suivantes et n'est enregistré qu'à « Terminé ».
    private var iosReasonStep: some View {
        stepLayout(title: UsageReasonText.question, subtitle: UsageReasonText.onboardingSubtitle) {
            VStack(spacing: 10) {
                ForEach(UsageReason.allCases, id: \.self) { item in
                    reasonButton(item)
                }
            }
            .sensoryFeedback(.selection, trigger: reason)
        }
    }

    /// Une touche du site : `inset` au repos, `waterTint` et liseré d'eau
    /// claire une fois choisie, avec une coche. VoiceOver l'annonce
    /// « sélectionné ».
    private func reasonButton(_ item: UsageReason) -> some View {
        let isSelected = reason == item
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return Button {
            withAnimation(reduceMotion ? nil : Brand.uiCurve(0.25)) { reason = item }
        } label: {
            HStack(spacing: 12) {
                Text(verbatim: item.label)
                    .font(BrandFonts.text(17, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(Brand.labelOnDark)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(isSelected ? Brand.waterLight : Brand.labelOnDark2.opacity(0.6))
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(shape.fill(isSelected ? Brand.waterTint : Brand.inset))
            .overlay {
                if isSelected {
                    shape.strokeBorder(Brand.waterLight.opacity(0.85), lineWidth: 2)
                } else {
                    shape.strokeBorder(Brand.keyRim, lineWidth: 1)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: Étape 2 — objectif
```

6. Étape objectif : remplacer `iosGoalStep` par :

```swift
    private var iosGoalStep: some View {
        stepLayout(title: String(localized: "Your daily goal", comment: "Onboarding step title"),
                   subtitle: goalSubtitle) {
            unitPicker
            goalField
            if reason == .medical {
                doctorNoteCard
            } else {
                suggestionCard
            }
        }
    }

    /// Avis médical : la suggestion d'après le poids laisse place à la note
    /// sur le médecin. Aucun calcul, rien ne pousse à boire plus.
    private var doctorNoteCard: some View {
        Label {
            Text(verbatim: UsageReasonText.doctorNote)
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .callout))
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "stethoscope")
                .foregroundStyle(Brand.waterLight)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Brand.inset))
    }
```

Dans `suggestionCard`, entre la fermeture du `HStack(spacing: 10) { … }` (champ du poids, unité, `useSuggestionKey`) et le `Text("About 30 ml per kilogram…")`, ajouter la précision suivante. L'avertissement des 30 ml/kg reste tel quel.

```swift
            // Sport ou chaleur : la suggestion compte 500 ml de plus, et le dit.
            if reason == .active {
                Text(verbatim: UsageReasonText.activeExtraNote)
                    .font(BrandFonts.text(14, weight: .medium, relativeTo: .footnote))
                    .foregroundStyle(Brand.waterLight)
                    .fixedSize(horizontal: false, vertical: true)
            }
```

7. Étape rappels : dans `iosRemindersStep`, remplacer le libellé du `Toggle` :

```swift
                Text(String(localized: "Enable reminders", comment: "Toggle label to enable reminders"))
                    .font(BrandFonts.text(17, weight: .semibold, relativeTo: .body))
```

par :

```swift
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "Enable reminders", comment: "Toggle label to enable reminders"))
                        .font(BrandFonts.text(17, weight: .semibold, relativeTo: .body))
                    // Une mention seulement : l'autorisation ne se demande qu'au geste.
                    if reason?.suggestsReminders == true {
                        Text(verbatim: UsageReasonText.recommended)
                            .font(BrandFonts.text(14, weight: .medium, relativeTo: .footnote))
                            .foregroundStyle(Brand.waterLight)
                    }
                }
```

8. Pied de page : dans `iosFooter`, remplacer

```swift
                Text(isLast ? String(localized: "Done", comment: "Onboarding navigation")
                            : String(localized: "Next", comment: "Onboarding navigation"))
```

par :

```swift
                Text(isLast ? String(localized: "Done", comment: "Onboarding navigation")
                            : OnboardingView.nextTitle(step: step, reason: reason))
```

9. Dans le commentaire de `stepLayout`, remplacer « Mise en page commune aux trois étapes » par « Mise en page commune aux quatre étapes ».

`finish()` ne change pas : il appelle `onFinish`, qui est désormais `finishOnboarding` d'OnboardingView. La raison est enregistrée avant que `RootView` n'écrive `hasCompletedOnboarding` et ne ferme l'accueil, ce qui évite que la carte d'Aujourd'hui ne clignote.

- [ ] **Step 3: Vérifier**

Run: BUILD_IOS, puis BUILD_APPSTORE, TEST, GUARDS et LINT.
Expected : `BUILD SUCCEEDED` deux fois, `TEST SUCCEEDED`, aucune erreur de lint. `OnboardingView+iOS.swift` peut lever l'avertissement `file_length` (600), mais pas l'erreur (1 400).

- [ ] **Step 4: Captures de contrôle (en anglais, avant les traductions)**

Run: SIM, puis dans une seule commande Bash :

```bash
DEV=0F6CB3BD-C3FA-448E-8335-DA52F0F680CE
for args in "why-empty -HBOnboardingStep 1" "why-habit -HBOnboardingStep 1 -HBUsageReason habit" \
            "why-medical -HBOnboardingStep 2 -HBUsageReason medical" "why-active -HBOnboardingStep 2 -HBUsageReason active" \
            "why-reminders -HBOnboardingStep 4 -HBUsageReason forget"; do
  eval "set -- $args"; name=$1; shift   # eval : le shell de l'outil Bash peut être zsh, qui ne découpe pas $args
  xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
  xcrun simctl launch $DEV com.adxcool.HydroBar -HBScreen onboarding "$@" >/dev/null
  sleep 4
  xcrun simctl io $DEV screenshot "build/shot-$name.png"
done
```

Lire les 5 captures. Expected :
- `why-empty` : « Step 1 of 4 », l'anneau au quart, 5 boutons pleine largeur sans coche, « Skip » à la place de « Next », pas de « Back » ;
- `why-habit` : « I want to build a habit » coché, en `waterTint` avec liseré, et « Next » ;
- `why-medical` : la note « Use the goal your doctor gave you. » à la place de la carte du poids ;
- `why-active` : la carte du poids, avec « Includes 500 ml more for exercise or heat. » juste au-dessus de l'avertissement des 30 ml/kg, qui ne change pas ;
- `why-reminders` : « Recommended for you » sous « Enable reminders », et l'interrupteur éteint.

- [ ] **Step 5: Commit**

```bash
git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification add src/HydroBar/HydroBarUI/OnboardingView.swift src/HydroBar/HydroBarUI/OnboardingView+iOS.swift
```

```bash
git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification commit -m "Accueil : étape « Qu'est-ce qui vous amène ? » sur iPhone et Mac" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: iPhone, carte d'Aujourd'hui et phrase de rappel

**Files:**
- Create: `src/HydroBar/HydroBariOS/UsageReasonPrompt.swift`
- Modify: `src/HydroBar/HydroBariOS/TodayView.swift:79` (rappel passé au médaillon), `:155-178` (carte et animation), `:342-353` (ancre Debug)
- Modify: `src/HydroBar/HydroBariOS/StreakSheet.swift:129-135` (`explanation`)
- Modify: `src/HydroBar/HydroBariOS/MilestoneOverlay.swift:1-14, 35-38` (en-tête, `recall`, texte sous le titre)

**Interfaces:**
- Consumes:
  - Task 1 : `UsageReasonCard.isNeeded(onboardingCompleted:reason:asked:)` ;
  - Task 2 : `manager.usageReason`, `manager.usageReasonAsked`, `manager.setUsageReason(_:)`, `manager.markUsageReasonAsked()`, `manager.onboardingIsSettled`, `UsageReason.label`, `UsageReason.recall`, `UsageReasonText.question`, `UsageReasonText.later`.
- Produces:
  - `struct UsageReasonPrompt: View { @ObservedObject var manager: HydrationManager }` ;
  - `MilestoneOverlay(milestone: Milestone, recall: String?, onClose: () -> Void)`, qui remplace `MilestoneOverlay(milestone:onClose:)`.

- [ ] **Step 1: La carte**

`src/HydroBar/HydroBariOS/UsageReasonPrompt.swift` :

```swift
//
//  UsageReasonPrompt.swift
//  HydroBariOS
//
//  « Qu'est-ce qui vous amène ? » pour qui a passé l'accueil sans cette
//  question (spec onboarding-pourquoi § 5). Même place et même contenant que
//  PresetSuggestionBanner, avec les polices du site pour le Dynamic Type.
//  Un tap enregistre la raison et ne touche à aucun réglage, même pour
//  « juste voir » : elle ne sert qu'au rappel. « Plus tard » l'écarte pour
//  de bon ; la raison reste modifiable dans Réglages.
//

import SwiftUI

struct UsageReasonPrompt: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label {
                Text(verbatim: UsageReasonText.question)
                    .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "sparkles")
                    .foregroundStyle(Theme.water)
            }
            .accessibilityAddTraits(.isHeader)

            ForEach(UsageReason.allCases, id: \.self) { reason in
                Button {
                    manager.setUsageReason(reason)
                } label: {
                    Text(verbatim: reason.label)
                        .font(BrandFonts.text(15, weight: .medium, relativeTo: .subheadline))
                        .multilineTextAlignment(.leading)
                        // Avec la marge du style bordé, la touche dépasse 44 pt.
                        .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                }
                .buttonStyle(.bordered)
            }

            Button {
                manager.markUsageReasonAsked()
            } label: {
                Text(verbatim: UsageReasonText.later)
                    .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(Brand.waterLight)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
            .fill(Theme.presetFill))
        .accessibilityElement(children: .contain)
    }
}
```

- [ ] **Step 2: Aujourd'hui**

Dans `src/HydroBar/HydroBariOS/TodayView.swift` :

1. Sous `private var isHidden: Bool { … }`, ajouter :

```swift

    /// La carte « Qu'est-ce qui vous amène ? » : une fois, pour qui a passé
    /// l'accueil (ou n'en a pas eu besoin) sans répondre. Jamais sous l'accueil.
    private var showsReasonPrompt: Bool {
        !isCovered && UsageReasonCard.isNeeded(onboardingCompleted: manager.onboardingIsSettled,
                                               reason: manager.usageReason,
                                               asked: manager.usageReasonAsked)
    }
```

2. Dans `pane`, remplacer

```swift
                        TodayLogPreview(manager: manager) { showsLog = true }
                            .id(Self.logAnchor)
                        PresetSuggestionBanner(manager: manager)
                    }
```

par :

```swift
                        TodayLogPreview(manager: manager) { showsLog = true }
                            .id(Self.logAnchor)
                        if showsReasonPrompt {
                            UsageReasonPrompt(manager: manager)
                                .id(Self.reasonAnchor)
                                .transition(.opacity)
                        }
                        PresetSuggestionBanner(manager: manager)
                    }
                    .animation(reduceMotion ? nil : Brand.uiCurve(0.45), value: showsReasonPrompt)
```

3. Médaillon : remplacer `MilestoneOverlay(milestone: milestone) {` par :

```swift
                MilestoneOverlay(milestone: milestone, recall: manager.usageReason?.recall) {
```

4. Ancres : remplacer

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
    /// Identifiants de l'aperçu du journal et de la carte de la raison dans
    /// le défilement de la vitre.
    private static let logAnchor = "todayLog"
    private static let reasonAnchor = "reasonPrompt"

    #if DEBUG
    /// Debug : `-HBTodayAnchor log|reason` fait défiler la vitre jusqu'à
    /// l'aperçu du journal ou jusqu'à la carte de la raison (captures de
    /// recette).
    private func debugScroll(_ reader: ScrollViewProxy) async {
        let anchors = ["log": Self.logAnchor, "reason": Self.reasonAnchor]
        guard let requested = UserDefaults.standard.string(forKey: "HBTodayAnchor"),
              let anchor = anchors[requested] else { return }
        try? await Task.sleep(for: .seconds(1.5))
        reader.scrollTo(anchor, anchor: .bottom)
    }
    #endif
```

- [ ] **Step 3: Feuille Série et médaillon**

Dans `src/HydroBar/HydroBariOS/StreakSheet.swift`, remplacer `explanation` par :

```swift
    /// Les règles, puis la phrase de rappel de la raison, s'il y en a une
    /// (spec onboarding-pourquoi § 5).
    private var explanation: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("A day counts once you reach half of your goal. If you miss one, a grace day covers it, without asking anything of you.",
                 comment: "Streak rules, short explanation")
                .font(BrandFonts.text(15, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark2)
            if let recall = manager.usageReason?.recall {
                Text(verbatim: recall)
                    .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
```

Dans `src/HydroBar/HydroBariOS/MilestoneOverlay.swift` :

1. En tête, remplacer la ligne `//  Le palier 2 (spec § 7.3) : médaillon en verre, gerbe, Partager, Fermer.` par :

```swift
//  Le palier 2 (spec § 7.3) : médaillon en verre, gerbe, Partager, Fermer.
//  Sous le titre, la phrase de rappel de la raison d'usage, s'il y en a une ;
//  elle ne figure pas sur l'image partagée (MilestoneShareCard).
```

2. Sous `let milestone: Milestone`, ajouter :

```swift
    /// Phrase de rappel de la raison d'usage ; `nil` sans raison ou pour « juste voir ».
    let recall: String?
```

3. Juste après le `Text(verbatim: milestone.title)` et ses trois modificateurs, ajouter :

```swift
                if let recall {
                    Text(verbatim: recall)
                        .font(BrandFonts.text(16, weight: .medium, relativeTo: .callout))
                        .foregroundStyle(Brand.waterLight)
                        .multilineTextAlignment(.center)
                }
```

`shareImage = MilestoneShareCard.image(for: milestone)` ne change pas : l'image partagée n'a pas de rappel.

- [ ] **Step 4: Vérifier et capturer (en anglais)**

Run: BUILD_IOS, puis BUILD_APPSTORE, TEST et LINT. Puis SIM, et dans une seule commande Bash :

```bash
DEV=0F6CB3BD-C3FA-448E-8335-DA52F0F680CE
for args in "why-card -HBTodayAnchor reason -hasCompletedOnboarding YES -usageReason '' -usageReasonAsked NO" \
            "why-streak -HBScreen streak -usageReason habit" \
            "why-milestone -HBMilestone days30 -usageReason habit -showStreak YES"; do
  eval "set -- $args"; name=$1; shift
  xcrun simctl terminate $DEV com.adxcool.HydroBar 2>/dev/null
  xcrun simctl launch $DEV com.adxcool.HydroBar "$@" >/dev/null
  sleep 4
  xcrun simctl io $DEV screenshot "build/shot-$name.png"
done
```

Lire les 3 captures. Expected :
- `why-card` : la carte au-dessus de la bannière éventuelle, avec le titre, 5 boutons bordés d'au moins 44 pt de haut et « Later » ;
- `why-streak` : « You wanted to make it a habit. » sous l'explication ;
- `why-milestone` : la même phrase sous le titre du jalon, en bleu d'eau clair.

- [ ] **Step 5: Commit**

```bash
git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification add src/HydroBar/HydroBariOS/UsageReasonPrompt.swift src/HydroBar/HydroBariOS/TodayView.swift src/HydroBar/HydroBariOS/StreakSheet.swift src/HydroBar/HydroBariOS/MilestoneOverlay.swift
```

```bash
git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification commit -m "iPhone : carte de la raison d'usage et phrase de rappel" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: Traductions, documentation, captures françaises

**Files:**
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings` (17 clés ajoutées, aucune modifiée)
- Modify: `docs/TESTFLIGHT_IOS.md` (§ 7 et arguments de débogage)
- Modify: `docs/ROADMAP_FONCTIONNALITES.md` (ligne sous la tranche 1 de gamification)

**Interfaces:**
- Consumes: les chaînes des Tasks 2 et 3. Les clés et les commentaires sont recopiés à l'identique de `UsageReasonText.swift`.
- Produces: rien pour le code.

- [ ] **Step 1: Ajouter les clés au catalogue**

Le script insère chaque entrée sous forme de texte, à sa place alphabétique, au format de Xcode. Il ne réécrit pas le fichier, et le diff ne contient que des ajouts. Il refuse une clé déjà présente, et vérifie que les entrées existantes sont inchangées.

```bash
python3 -I - src/HydroBar/HydroBarShared/Localizable.xcstrings <<'EOF'
import json, sys
path = sys.argv[1]
raw = open(path, encoding="utf-8").read()
before = json.loads(raw)["strings"]
LANGS = ["de", "es", "fr", "it", "ja", "nl", "pt", "zh-Hans"]
RECALL = "Usage reason reminder line (Streak sheet, milestone)"
NEW = [
    ("What brings you here?", "Usage reason question: onboarding step title and Today card title",
     ["Was führt dich hierher?", "¿Qué te trae por aquí?", "Qu'est-ce qui vous amène ?", "Cosa ti porta qui?",
      "HydroBarを使う理由は？", "Wat brengt je hier?", "O que traz você aqui?", "是什么让你来到这里？"]),
    ("Your answer sets up the next steps. You can change it in Settings.", "Onboarding: subtitle of the usage reason step",
     ["Deine Antwort bereitet die nächsten Schritte vor. Du kannst sie in den Einstellungen ändern.",
      "Tu respuesta prepara los siguientes pasos. Puedes cambiarla en Ajustes.",
      "Votre réponse prépare les étapes suivantes. Vous pourrez la changer dans Réglages.",
      "La tua risposta prepara i passaggi successivi. Puoi cambiarla nelle Impostazioni.",
      "回答に合わせて次のステップを準備します。設定でいつでも変更できます。",
      "Je antwoord bereidt de volgende stappen voor. Je kunt het wijzigen in Instellingen.",
      "Sua resposta prepara as próximas etapas. Você pode alterá-la nos Ajustes.",
      "你的回答会用于准备接下来的步骤。你可以在设置中更改。"]),
    ("I forget to drink", "Usage reason: the user forgets to drink",
     ["Ich vergesse zu trinken", "Me olvido de beber", "J'oublie de boire", "Mi dimentico di bere",
      "飲むのを忘れがち", "Ik vergeet te drinken", "Eu esqueço de beber", "我常忘记喝水"]),
    ("I want to build a habit", "Usage reason: the user wants a drinking habit",
     ["Ich möchte es mir angewöhnen", "Quiero crear un hábito", "Je veux prendre l'habitude", "Voglio prendere l'abitudine",
      "習慣にしたい", "Ik wil er een gewoonte van maken", "Quero criar um hábito", "我想养成习惯"]),
    ("I exercise or it's hot", "Usage reason: sport or hot weather",
     ["Ich treibe Sport oder es ist heiß", "Hago deporte o hace calor", "Je fais du sport ou il fait chaud",
      "Faccio sport o fa caldo", "運動する・暑い", "Ik sport of het is warm", "Faço exercício ou está calor",
      "我运动或天气炎热"]),
    ("I follow medical advice", "Usage reason: the user follows a doctor's goal",
     ["Ich folge ärztlichem Rat", "Sigo un consejo médico", "Je suis un avis médical", "Seguo un consiglio medico",
      "医師の指示に従っている", "Ik volg medisch advies", "Sigo orientação médica", "我遵循医嘱"]),
    ("I just want to see what I drink", "Usage reason: tracking only",
     ["Ich will nur sehen, was ich trinke", "Solo quiero ver lo que bebo", "Je veux juste voir ce que je bois",
      "Voglio solo vedere quanto bevo", "飲んだ量を見たいだけ", "Ik wil gewoon zien wat ik drink",
      "Só quero ver o que eu bebo", "我只想看看自己喝了多少"]),
    ("Skip", "Onboarding navigation: skip the usage reason question",
     ["Überspringen", "Omitir", "Passer", "Salta", "スキップ", "Overslaan", "Pular", "跳过"]),
    ("Recommended for you", "Onboarding: shown next to the reminders toggle when the usage reason suggests reminders",
     ["Für dich empfohlen", "Recomendado para ti", "Recommandé pour vous", "Consigliato per te",
      "おすすめ", "Aanbevolen voor jou", "Recomendado para você", "为你推荐"]),
    ("Includes 500 ml more for exercise or heat.",
     "Onboarding: shown under the goal suggestion when the usage reason is sport or heat",
     ["Enthält 500 ml mehr für Sport oder Hitze.", "Incluye 500 ml más para el deporte o el calor.",
      "Inclut 500 ml de plus pour le sport ou la chaleur.", "Include 500 ml in più per lo sport o il caldo.",
      "運動や暑さの分として500 ml多く含みます。", "Inclusief 500 ml extra voor sport of warmte.",
      "Inclui 500 ml a mais para exercício ou calor.", "已额外包含 500 ml，用于运动或炎热天气。"]),
    ("Use the goal your doctor gave you.",
     "Onboarding: replaces the weight-based goal suggestion when the usage reason is medical advice",
     ["Nutze das Ziel, das dir dein Arzt gegeben hat.", "Usa el objetivo que te dio tu médico.",
      "Utilisez l'objectif donné par votre médecin.", "Usa l'obiettivo che ti ha dato il tuo medico.",
      "医師から指示された目標を使ってください。", "Gebruik het doel dat je arts je heeft gegeven.",
      "Use o objetivo que seu médico indicou.", "请使用医生给你的目标。"]),
    ("Why HydroBar", "Settings picker: the usage reason",
     ["Warum HydroBar", "Por qué HydroBar", "Pourquoi HydroBar", "Perché HydroBar",
      "HydroBarを使う理由", "Waarom HydroBar", "Por que HydroBar", "为何使用 HydroBar"]),
    ("Not specified", "Settings picker: no usage reason",
     ["Keine Angabe", "Sin especificar", "Non précisé", "Non specificato", "未指定", "Niet opgegeven",
      "Não especificado", "未指定"]),
    ("You wanted to stop forgetting to drink.", RECALL,
     ["Du wolltest nicht mehr vergessen zu trinken.", "Querías dejar de olvidarte de beber.",
      "Vous vouliez ne plus oublier de boire.", "Volevi smettere di dimenticarti di bere.",
      "飲み忘れをなくしたいと考えていました。", "Je wilde niet meer vergeten te drinken.",
      "Você queria parar de esquecer de beber.", "你希望不再忘记喝水。"]),
    ("You wanted to make it a habit.", RECALL,
     ["Du wolltest es dir zur Gewohnheit machen.", "Querías convertirlo en un hábito.",
      "Vous vouliez en faire une habitude.", "Volevi farne un'abitudine.",
      "習慣にしたいと考えていました。", "Je wilde er een gewoonte van maken.",
      "Você queria transformar isso em hábito.", "你希望把它变成习惯。"]),
    ("You wanted to drink well on sports or hot days.", RECALL,
     ["Du wolltest an Sport- und heißen Tagen genug trinken.", "Querías beber bien los días de deporte o de calor.",
      "Vous vouliez bien boire les jours de sport ou de chaleur.", "Volevi bere bene nei giorni di sport o di caldo.",
      "運動する日や暑い日にしっかり飲みたいと考えていました。", "Je wilde goed drinken op sportdagen of warme dagen.",
      "Você queria beber bem nos dias de exercício ou de calor.", "你希望在运动或炎热的日子里喝足水。"]),
    ("You're following your doctor's goal.", RECALL,
     ["Du folgst dem Ziel deines Arztes.", "Sigues el objetivo de tu médico.",
      "Vous suivez l'objectif de votre médecin.", "Segui l'obiettivo del tuo medico.",
      "医師の目標に沿っています。", "Je volgt het doel van je arts.",
      "Você segue o objetivo do seu médico.", "你正在遵循医生给出的目标。"]),
]

def entry_text(key, comment, values):
    entry = {"comment": comment, "extractionState": "manual",
             "localizations": {lang: {"stringUnit": {"state": "translated", "value": value}}
                               for lang, value in zip(LANGS, values)}}
    body = json.dumps(entry, ensure_ascii=False, indent=2, separators=(",", " : "))
    body = "\n".join(line if i == 0 else "    " + line for i, line in enumerate(body.split("\n")))
    return "    " + json.dumps(key, ensure_ascii=False) + " : " + body + ",\n"

present = list(before)
for key, comment, values in NEW:
    assert key not in present, f"clé déjà présente : {key!r}"
    assert len(values) == len(LANGS), key
    later = [k for k in present if k.casefold() > key.casefold()]
    assert later, key
    anchor = min(later, key=str.casefold)
    marker = "\n    " + json.dumps(anchor, ensure_ascii=False) + " : {"
    at = raw.index(marker) + 1
    raw = raw[:at] + entry_text(key, comment, values) + raw[at:]
    present.append(key)

after = json.loads(raw)["strings"]
assert all(after[k] == v for k, v in before.items()), "une entrée existante a changé"
assert len(after) == len(before) + len(NEW)
open(path, "w", encoding="utf-8").write(raw)
print("ajoutées :", len(NEW))
EOF
```

Expected : `ajoutées : 17`. Puis :

```bash
git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification diff --numstat src/HydroBar/HydroBarShared/Localizable.xcstrings
```

Expected : `918	0` (17 entrées × 54 lignes, 0 suppression). Si le nombre d'ajouts diffère, le lire avant de continuer : le diff ne doit contenir aucune suppression.

Relancer ensuite le contrôle des langues manquantes :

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

Expected : aucune sortie.

« Later » n'est pas ajouté : la clé existe déjà, avec « Plus tard » en français. Aucune clé de ce plan n'a de nombre variable, donc aucune variante de pluriel.

- [ ] **Step 2: Documentation**

Dans `docs/TESTFLIGHT_IOS.md`, ajouter à la fin de la liste du § 7 (après la ligne « **Last Call** : … ») :

```markdown
- **Accueil, étape 1** : VoiceOver annonce « sélectionné » sur la raison choisie ;
  « Passer » remplace « Suivant » tant que rien n'est choisi.
- **Raison `forget` ou `habit`** : « Recommandé pour vous » s'affiche à côté de
  l'interrupteur des rappels, qui reste éteint ; l'autorisation ne se demande qu'au geste.
- **Raison `track`** : la série n'est masquée qu'après « Terminé ». Revenir en arrière
  et changer de raison ne masque rien.
- **Carte d'Aujourd'hui** (iPhone déjà installé) : une raison ou « Plus tard » la fait
  disparaître pour de bon, sans changer aucun réglage ; Dynamic Type au maximum.
- **Médaillon** : la phrase de rappel s'affiche sous le titre, mais pas sur l'image
  partagée.
```

Dans la liste « Arguments de lancement de débogage », remplacer la ligne `- \`-HBOnboardingStep N\` : ouvre l'accueil à l'étape N ;` par :

```markdown
- `-HBOnboardingStep N` : ouvre l'accueil à l'étape N (1 à 4) ;
- `-HBUsageReason forget|habit|active|medical|track` : présélectionne une raison
  dans l'accueil ;
- `-HBTodayAnchor log|reason` : fait défiler Aujourd'hui jusqu'au journal ou jusqu'à
  la carte de la raison ;
```

Dans `docs/ROADMAP_FONCTIONNALITES.md`, juste sous la ligne `  - *Gamification, tranche 1 (« série calme ») livrée en local le 13 décembre 2026 : …*`, ajouter :

```markdown
  - *Mini-accueil « Qu'est-ce qui vous amène ? » livré en local le 13 décembre 2026 : 5 raisons en première étape de l'accueil (iPhone et Mac), suggestion d'objectif ajustée (+ 500 ml pour le sport ou la chaleur, à faire valider médicalement avec les seuils de la note de sécurité ; aucune suggestion pour un avis médical), série masquée pour « juste voir », phrase de rappel dans la feuille Série, sous le médaillon et dans les Réglages, carte unique sur Aujourd'hui pour les iPhone déjà installés. Voir la [spécification](superpowers/specs/2026-12-13-onboarding-pourquoi-design.md).*
```

- [ ] **Step 3: Vérification finale**

1. Lancer GUARDS, TEST, BUILD_APPSTORE, BUILD_IOS et LINT. Tout doit être vert.
2. Lancer SIM, puis, dans une seule commande Bash, définir `DEV` et la fonction `shot` de SHOT, et l'appeler :

```bash
shot fr-why-empty     -HBScreen onboarding -HBOnboardingStep 1
shot fr-why-habit     -HBScreen onboarding -HBOnboardingStep 1 -HBUsageReason habit
shot fr-why-medical   -HBScreen onboarding -HBOnboardingStep 2 -HBUsageReason medical
shot fr-why-active    -HBScreen onboarding -HBOnboardingStep 2 -HBUsageReason active
shot fr-why-reminders -HBScreen onboarding -HBOnboardingStep 4 -HBUsageReason forget
shot fr-why-card      -HBTodayAnchor reason -hasCompletedOnboarding YES -usageReason "" -usageReasonAsked NO
shot fr-why-streak    -HBScreen streak -usageReason habit
shot fr-why-milestone -HBMilestone days30 -usageReason habit -showStreak YES
```

3. Lire chaque capture. Expected, au vouvoiement :
   - `fr-why-empty` : « Étape 1 sur 4 », « Qu'est-ce qui vous amène ? », le sous-titre « Votre réponse prépare les étapes suivantes. Vous pourrez la changer dans Réglages. », 5 raisons sans coche, et « Passer » ;
   - `fr-why-habit` : « Je veux prendre l'habitude » coché, et « Suivant » ;
   - `fr-why-medical` : « Utilisez l'objectif donné par votre médecin. », sans champ de poids ;
   - `fr-why-active` : « Inclut 500 ml de plus pour le sport ou la chaleur. » au-dessus de l'avertissement des 30 ml/kg ;
   - `fr-why-reminders` : « Recommandé pour vous » ;
   - `fr-why-card` : la carte avec les 5 raisons et « Plus tard » ;
   - `fr-why-streak` : « Vous vouliez en faire une habitude. » sous l'explication ;
   - `fr-why-milestone` : la même phrase sous le titre du jalon.

   Aucun texte ne doit être coupé ni rester en anglais. Si c'est le cas, corriger et refaire la capture.
4. Le build Mac est couvert par TEST (Debug) et BUILD_APPSTORE (Release). On n'en fait pas de capture.

- [ ] **Step 4: Commit**

```bash
git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification add src/HydroBar/HydroBarShared/Localizable.xcstrings docs/TESTFLIGHT_IOS.md docs/ROADMAP_FONCTIONNALITES.md
```

```bash
git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification commit -m "Raison d'usage : traductions et guide de recette" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

Puis vérifier que l'arbre est propre :

```bash
git -C /Users/antoinedx/orca/workspaces/HydroBar/hydrobar-gamification status --short
```

Expected : aucune sortie.

---

## Couverture de la spec

| Spec | Task |
|---|---|
| § 2 5 raisons, un choix, « Passer » ; étape 1 sur iPhone et Mac ; carte iPhone seulement ; rien d'envoyé | 1, 3, 4 |
| § 3 table des effets (rappels, série, suggestion, phrase) | 1 (effets, `goalSuggestion`), 2 (phrases), 3 (application) |
| § 3 règles : mention seule, + 500 ml en suggestion arrondie et bornée, pas de calcul pour `medical`, `track` à « Terminé », « Passer », Réglages sans effet | 1 (`completeOnboarding`, `goalMl(extraMl:)`), 2 (`setUsageReason`), 3 |
| § 4 `UsageReason`, `goalSuggestion`, `UsageReasonStore` (deux clés), `UsageReasonCard.isNeeded`, textes hors de Core | 1, 2 |
| § 5 étape 1 : sous-titre, boutons pleine largeur, `.isSelected`, « Passer » / « Suivant », `stepLayout`, anneau en 4 quarts, Mac 440 × 400 avec 4 points, `-HBOnboardingStep 1…4` | 3 |
| § 5 étapes suivantes : objectif selon la raison, note du médecin, précision des + 500 ml pour `active` (ajout demandé après la spec), « Recommandé pour vous », fin | 2 (texte), 3, 5 (traductions) |
| § 5 carte d'Aujourd'hui : place et style, 5 boutons, « Plus tard », sans effet sur les réglages | 4 |
| § 5 rappel : feuille Série, médaillon (pas l'image partagée), sélecteur Réglages iPhone et Mac avec « Non précisé » | 2, 4 |
| § 6 textes en anglais, 8 langues, vouvoiement, ajouts seulement | 2, 3, 5 |
| § 7 hors périmètre : pas de stats, de synchro, de « réappliquer », de carte Mac, de second questionnaire | rien n'est ajouté |
| § 8 tests Core, fin d'accueil (`track` masque, les autres ne changent rien), captures fr 18 Pro Max, build Mac | 1, 5 |
