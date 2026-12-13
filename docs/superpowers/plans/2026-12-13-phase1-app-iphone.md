# Phase 1 — App iPhone locale : plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** une app iPhone HydroBar locale (sans synchro ni achat) qui reprend l'écran du popover Mac, les statistiques, les réglages, l'onboarding, les rappels avec actions, les widgets d'accueil et d'écran verrouillé et la commande du Centre de contrôle, prête pour un TestFlight interne — sans aucun changement visible pour l'utilisateur Mac.

**Architecture:** la phase 0 a créé `HydroBarCore` (logique pure) et `HydroBarUI` (`Theme`). La phase 1 ajoute deux dossiers synchronisés partagés par les deux apps : `HydroBarShared/` (`HydrationManager` et ses extensions, le catalogue de chaînes) et `HydroBarIntents/` (App Intents, Raccourcis, filtre de concentration). Les vues portables rejoignent `HydroBarUI`. Ce qui n'existe que sur Mac (`CallDetector`, `FocusModeMonitor`, `NSWorkspace`, `NSScroller`, `NSPasteboard`…) est isolé par `#if os(macOS)` : sur Mac, le code compilé reste identique. Deux nouvelles cibles : `HydroBariOS` (app, dossier `HydroBariOS/`) et `HydroBariOSWidgetExtension`, qui partage le dossier `HydroBarWidget/` avec le widget Mac.

**Tech Stack:** Swift 5, SwiftUI (iOS 18), WidgetKit, App Intents, UserNotifications, BackgroundTasks, Swift Testing, Xcode 27 (projet `objectVersion = 77`), GitHub Actions.

## Écarts assumés par rapport à la spec (§ 2 et § 3)

1. **`HydroBarShared/`**, un dossier que la spec ne listait pas : `HydrationManager` dépend de SwiftUI (`@AppStorage`) et de WidgetKit, il ne peut pas aller dans Core. Le partager tel quel (avec quelques `#if os(macOS)`) est la seule voie tenable en cinq jours ; le découper davantage reste possible plus tard.
2. **Pas de dossier `HydroBariOSWidget/`** : le widget iOS compile le dossier `HydroBarWidget/` du Mac (mêmes vues, même intent, même `Info.plist`), avec les familles d'écran verrouillé derrière `#if os(iOS)`. Seul son fichier de droits est propre (`src/HydroBar/HydroBariOSWidgetExtension.entitlements`).
3. **Reportés hors phase 1** : deep links `hydrobar://` sur iPhone, choix de la langue dans l'app (iOS le fait dans Réglages › HydroBar), raccourcis clavier, pause pendant les appels, filtre « mode Concentration » par `INFocusStatusCenter` (le filtre de concentration App Intents, lui, est partagé). L'allure sur le widget rectangulaire (non présente dans l'instantané du widget) : le widget affiche quantité et objectif.
4. **Reportés en phase 4 (finitions)** : Dynamic Type pour les vues partagées (leurs polices fixes viennent de `Theme.Font` ; les rendre adaptatives toucherait le Mac) et tests unitaires exécutés sur simulateur iOS (la CI compile l'app iPhone ; les tests de la logique partagée tournent sur Mac).
5. **Prises ajoutées depuis un widget ou le Centre de contrôle** : comme sur Mac, l'intent du widget écrit un delta en attente ; sur iPhone il est appliqué au prochain retour au premier plan ou au prochain rafraîchissement en arrière-plan (Task 7), pas instantanément.

## Global Constraints

- iPhone : **iOS 18.0 minimum**, iPhone seul (`TARGETED_DEVICE_FAMILY = 1`), portrait, bundle **`com.adxcool.HydroBar`** (achat universel, même identifiant que le Mac), widget `com.adxcool.HydroBar.HydroBarWidget`, App Group **`group.com.adxcool.HydroBar`**, `MARKETING_VERSION = 1.0`, `CURRENT_PROJECT_VERSION = 1`.
- Mac : `MACOSX_DEPLOYMENT_TARGET = 15.1`, bundle et réglages inchangés. **Aucun changement visible** pour l'utilisateur Mac : tout ce qui change dans un fichier compilé pour Mac est soit un déplacement de fichier, soit un `#if os(macOS)` dont la branche Mac est le code d'avant, à l'octet près.
- `HydroBarCore/*.swift` n'importe que `Foundation`, `Combine`, `UserNotifications`, `os` (scripts `check-core-imports.sh` et `check-core-standalone.sh`).
- Les 196 tests existants restent verts à chaque commit ; aucun test existant n'est modifié pour passer.
- Chaînes : avant d'écrire une nouvelle chaîne localisée, chercher dans `Localizable.xcstrings` une clé existante de même sens et la réutiliser à l'identique (même clé, même commentaire). `Localizable.xcstrings` ne perd aucune chaîne ni aucune traduction. 9 langues : de, en, es, fr, it, ja, nl, pt, zh-Hans.
- Accessibilité : pas de taille de police fixe dans les vues **nouvelles** (utiliser les styles de texte : `.body`, `.headline`…), libellés VoiceOver sur tout bouton à icône seule, `Theme.motion` pour les animations.
- `SWIFT_VERSION = 5.0` sur les nouvelles cibles, pas de `SWIFT_DEFAULT_ACTOR_ISOLATION` (comme les cibles Mac).
- Commentaires et documentation en français, comme le reste du code.
- Fin de chaque message de commit : ligne vide puis la ligne `Co-Authored-By:` fournie par l'environnement.

## Commandes de référence

Exécutées depuis la racine du dépôt (`/Users/antoinedx/orca/workspaces/HydroBar/damselfish`). La signature est désactivée en local (`CODE_SIGNING_ALLOWED=NO`).

```bash
# TEST — tous les tests unitaires Mac (≈ 2 min)
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Debug -destination 'platform=macOS' \
  -derivedDataPath build/dd -skip-testing:HydroBarUITests \
  CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|TEST (SUCCEEDED|FAILED)"

# TEST_ONE — une suite
xcodebuild test -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Debug -destination 'platform=macOS' \
  -derivedDataPath build/dd -only-testing:HydroBarTests/<Suite> \
  CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|✔|TEST (SUCCEEDED|FAILED)"

# COUNT
xcrun xcresulttool get test-results summary \
  --path "$(ls -td build/dd/Logs/Test/*.xcresult | head -1)" | grep -E '"(passed|failed)Tests"'

# BUILD_APPSTORE — variante App Store Mac (comme la CI)
xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBar \
  -configuration Release -destination 'platform=macOS' -derivedDataPath build/dd-appstore \
  CODE_SIGNING_ALLOWED=NO SWIFT_ACTIVE_COMPILATION_CONDITIONS=APP_STORE \
  ENABLE_OUTGOING_NETWORK_CONNECTIONS=NO 2>&1 | grep -E "error:|BUILD (SUCCEEDED|FAILED)"

# BUILD_IOS — app iPhone pour le simulateur (à partir de la Task 3)
xcodebuild build -project src/HydroBar/HydroBar.xcodeproj -scheme HydroBariOS \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/dd-ios CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|warning: .*deprecated|BUILD (SUCCEEDED|FAILED)"

# SMOKE_IOS — installe et lance l'app sur un simulateur iPhone, capture l'écran
DEV=$(xcrun simctl list devices available -j | python3 -I -c "import json,sys;d=json.load(sys.stdin)['devices'];print(next(x['udid'] for k,v in d.items() if 'iOS' in k for x in v if x['name'].startswith('iPhone')))")
xcrun simctl boot "$DEV" 2>/dev/null; xcrun simctl bootstatus "$DEV" -b >/dev/null
xcrun simctl install "$DEV" build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app
xcrun simctl launch "$DEV" com.adxcool.HydroBar && sleep 4
xcrun simctl io "$DEV" screenshot "build/smoke-$(date +%s).png" && echo "smoke ok"

# TYPECHECK_IOS — fichiers partagés seuls, pour iOS (Tasks 1–2, avant que la cible iOS existe)
xcrun --sdk iphonesimulator swiftc -typecheck -swift-version 5 \
  -target arm64-apple-ios18.0-simulator <fichiers .swift>

# LINT
swiftlint lint --config src/HydroBar/.swiftlint.yml --quiet | grep ": error:" ; echo "lint exit: done"

# GUARDS
bash src/scripts/check-core-imports.sh && bash src/scripts/check-core-standalone.sh
```

## Carte des fichiers

| Dossier | Contenu après la phase 1 | Cibles |
|---|---|---|
| `HydroBarCore/` | + `NotificationInterval.swift`, `OnboardingGate.swift`, `HoldToAdd.swift` | Mac, iOS |
| `HydroBarShared/` (nouveau) | `HydrationManager*.swift` (4), `Localizable.xcstrings` | Mac, iOS |
| `HydroBarIntents/` (nouveau) | `HydroBarIntents.swift` | Mac, iOS |
| `HydroBarUI/` | + `ProgressRingView`, `BottleView`, `TodayLogView`, `StatsComponents`, `StatisticsView`, `HourlyPatternView`, `YearAndMonthViews`, `PastDrinkForm`, `ValidatedNumberField`, `PresetSuggestionBanner`, `TodayComponents` (`DayKindChip`, `PresetSurface`), `HourRangePicker`, `OnboardingView` | Mac, iOS |
| `HydroBar/` | coquille Mac (+ `OnboardingWindowController.swift`) | Mac |
| `HydroBariOS/` (nouveau) | coquille iPhone : app, écran Aujourd'hui, feuilles, réglages, rafraîchissement de fond | iOS |
| `HydroBarWidget/` | widget + commande, familles iOS sous `#if os(iOS)` | widget Mac, widget iOS |

---

### Task 1: Couche app partagée (`HydroBarShared`, `HydroBarIntents`)

**Files:**
- Move: `src/HydroBar/HydroBar/HydrationManager.swift`, `HydrationManager+Notifications.swift`, `HydrationManager+Days.swift`, `HydrationManager+Features.swift` → `src/HydroBar/HydroBarShared/`
- Move: `src/HydroBar/HydroBar/HydroBarIntents.swift` → `src/HydroBar/HydroBarIntents/HydroBarIntents.swift`
- Create: `src/HydroBar/HydroBarCore/NotificationInterval.swift` (enum sorti de `HydroBar/SettingsView.swift`)
- Modify: `src/HydroBar/HydroBar/SettingsView.swift` (retirer l'enum), `src/HydroBar/HydroBarShared/HydrationManager.swift` (barrières `#if os(macOS)`, méthode `catchUp()`)
- Modify: `src/HydroBar/HydroBar.xcodeproj/project.pbxproj` (deux dossiers synchronisés, membres de la cible `HydroBar`)

**Interfaces:**
- Consumes: tout `HydroBarCore`.
- Produces: `HydrationManager.shared` compilable pour iOS ; `func catchUp()` ; `NotificationInterval` dans Core (mêmes cas, mêmes valeurs brutes `"30 min"`, `"2 h"`, `"Perso"`, même `localizedString`).

- [ ] **Step 1: Déplacer les fichiers**

```bash
cd src/HydroBar
mkdir -p HydroBarShared HydroBarIntents
git mv HydroBar/HydrationManager.swift HydroBar/HydrationManager+Notifications.swift \
       HydroBar/HydrationManager+Days.swift HydroBar/HydrationManager+Features.swift HydroBarShared/
git mv HydroBar/HydroBarIntents.swift HydroBarIntents/
```

Sortir `enum NotificationInterval` (bloc entier, `localizedString` compris, à l'identique) de `HydroBar/SettingsView.swift` vers `HydroBarCore/NotificationInterval.swift`, avec cet en-tête :

```swift
//
//  NotificationInterval.swift
//  HydroBarCore
//
//  Intervalle des rappels choisi dans les réglages. Les valeurs brutes sont
//  stockées dans les préférences : ne pas les renommer.
//

import Foundation
```

- [ ] **Step 2: Déclarer les dossiers dans le projet**

Dans `project.pbxproj`, ajouter deux `PBXFileSystemSynchronizedRootGroup` sur le modèle de `7E1C00000000000000000001 /* HydroBarCore */` (même forme, sans exceptions) :

```
		7E1C00000000000000000003 /* HydroBarShared */ = {
			isa = PBXFileSystemSynchronizedRootGroup;
			path = HydroBarShared;
			sourceTree = "<group>";
		};
		7E1C00000000000000000004 /* HydroBarIntents */ = {
			isa = PBXFileSystemSynchronizedRootGroup;
			path = HydroBarIntents;
			sourceTree = "<group>";
		};
```

Les ajouter (a) aux `children` du groupe principal, à côté de `HydroBarCore` et `HydroBarUI` ; (b) aux `fileSystemSynchronizedGroups` de la cible `7E79EE3C2F1683FE00D2D070 /* HydroBar */`. Ajouter les deux chemins à `included:` de `src/HydroBar/.swiftlint.yml`, comme pour `HydroBarCore`.

- [ ] **Step 3: Vérifier que le Mac compile et que les tests passent**

Run: TEST puis COUNT. Expected: `** TEST SUCCEEDED **`, 196 passés.

- [ ] **Step 4: Isoler ce qui n'existe que sur Mac dans `HydrationManager.swift`**

Chaque barrière garde, dans sa branche Mac, le code d'avant à l'identique.

1. Imports (en tête de fichier) :

```swift
import Foundation
import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif
import UserNotifications
import WidgetKit
import Combine
import os
```

(conserver l'ordre et les imports existants ; seule la ligne `import AppKit` est entourée, et la branche `#else import UIKit` ajoutée).

2. `openNotificationSettings()` :

```swift
    /// Ouvre les réglages de notifications de HydroBar dans Réglages Système
    /// (Mac) ou dans Réglages (iPhone).
    func openNotificationSettings() {
        #if os(macOS)
        let bundleID = Bundle.main.bundleIdentifier ?? ""
        if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=\(bundleID)") {
            NSWorkspace.shared.open(url)
        }
        #else
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
            UIApplication.shared.open(url)
        }
        #endif
    }
```

3. Dans `setupTimers()`, entourer de `#if os(macOS)` … `#endif` tout le bloc qui commence à `let workspaceCenter = NSWorkspace.shared.notificationCenter` et se termine après l'observateur `NSWorkspace.didWakeNotification` (le `checkReminderStatus()` final reste hors barrière).

4. Appels à `CallDetector` et `FocusModeMonitor` :

```swift
    #if os(macOS)
    var isInCall: Bool { holdRemindersDuringCalls && CallDetector.shared.isInCall }

    /// La détection ne tourne que si elle sert.
    func updateCallDetector() {
        if notificationsEnabled && holdRemindersDuringCalls {
            CallDetector.shared.start()
        } else {
            CallDetector.shared.stop()
        }
    }
    #else
    /// iOS ne permet pas de savoir si un appel est en cours : jamais.
    var isInCall: Bool { false }
    func updateCallDetector() {}
    #endif
```

Dans le `didSet` de `focusModeAutoSync`, entourer la seule ligne `FocusModeMonitor.shared.setAutoSync(focusModeAutoSync)` de `#if os(macOS)` / `#endif`. Dans `init`, entourer de `#if os(macOS)` / `#endif` : (a) les 4 lignes `CallDetector.shared.onChange = … updateCallDetector()` ; (b) le bloc `FocusModeMonitor.shared.startMonitoring(manager: self)` … `FocusModeMonitor.shared.setAutoSync(true) }`.

5. Ajouter, dans la section `// MARK: - Minuteurs`, la méthode de rattrapage utilisée par l'iPhone :

```swift
    /// iPhone : l'app revient au premier plan, ou une tâche de fond la
    /// réveille. Rattrape ce que le minuteur n'a pas pu faire pendant la
    /// suspension : changement de jour, fin de pause, prises ajoutées depuis
    /// un widget, rappels à reprogrammer. Le Mac, toujours actif, ne s'en
    /// sert pas.
    func catchUp() {
        rollOverIfNewDay()
        resumeRemindersIfSnoozeEnded()
        applyPendingWidgetDelta()
        if notificationsEnabled { scheduleNotifications() }
        checkReminderStatus()
    }
```

- [ ] **Step 5: Vérifier les autres fichiers partagés**

Run:

```bash
cd src/HydroBar
grep -n "NSWorkspace\|NSApp\b\|NSAlert\|NSSound\|CallDetector\|FocusModeMonitor\|DeepLinkRouter\|AppNavigation\|import AppKit" \
  HydroBarShared/*.swift HydroBarIntents/*.swift
```

Expected: uniquement des lignes à l'intérieur des barrières posées au Step 4. Toute autre occurrence reçoit le même traitement (barrière `#if os(macOS)` dont la branche Mac est le code d'avant ; sur iOS, l'équivalent le plus simple ou rien).

- [ ] **Step 6: Typecheck iOS de la couche partagée**

Run:

```bash
cd src/HydroBar
xcrun --sdk iphonesimulator swiftc -typecheck -swift-version 5 -target arm64-apple-ios18.0-simulator \
  $(find HydroBarCore HydroBarUI HydroBarShared HydroBarIntents -name '*.swift')
```

Expected: aucune erreur. Corriger toute erreur par une barrière comme au Step 4, jamais en modifiant le comportement Mac.

- [ ] **Step 7: Vérifier le Mac et commiter**

Run: GUARDS, TEST, COUNT (196), BUILD_APPSTORE, LINT. Expected: tout vert.

```bash
git add -A src/HydroBar src/HydroBar/.swiftlint.yml
git commit -m "Partage : HydrationManager et les intents compilent pour iOS

HydroBarShared et HydroBarIntents rejoignent les dossiers partagés.
Ce qui n'existe que sur Mac (appels, Concentration, NSWorkspace) est
isolé par #if os(macOS), à l'identique. catchUp() pour l'iPhone."
```

---

### Task 2: Vues partagées dans `HydroBarUI`, accueil partagé

**Files:**
- Move to `src/HydroBar/HydroBarUI/`: `ProgressRingView.swift`, `BottleView.swift`, `TodayLogView.swift`, `StatsComponents.swift`, `StatisticsView.swift`, `HourlyPatternView.swift`, `YearAndMonthViews.swift`, `PastDrinkForm.swift`, `ValidatedNumberField.swift`, `PresetSuggestionBanner.swift`
- Create: `src/HydroBar/HydroBarUI/TodayComponents.swift` (`DayKindChip` et `PresetSurface`, sortis de `HydroBar/MainView.swift`)
- Create: `src/HydroBar/HydroBarUI/HourRangePicker.swift` (sorti de `HydroBar/SettingsView.swift`)
- Create: `src/HydroBar/HydroBarUI/OnboardingView.swift` (la vue) et `src/HydroBar/HydroBar/OnboardingWindowController.swift` (la fenêtre), à partir de `HydroBar/OnboardingView.swift`
- Create: `src/HydroBar/HydroBarCore/OnboardingGate.swift`
- Test: `src/HydroBar/HydroBarTests/OnboardingGateTests.swift`

**Interfaces:**
- Consumes: `HydrationManager` (Task 1).
- Produces: les vues ci-dessus, inchangées dans leur API ; `OnboardingView(manager:onFinish:)` ; `enum OnboardingGate { static let completedKey = "hasCompletedOnboarding"; static func isNeeded(completed: Bool, hasEvents: Bool, hasStoredGoal: Bool, hasStoredPresets: Bool) -> Bool }` ; `HourRangePicker(start:end:)`.

- [ ] **Step 1: Test de `OnboardingGate` (qui échoue)**

```swift
//
//  OnboardingGateTests.swift
//  HydroBarTests
//
//  Quand montrer l'accueil : au premier lancement seulement, jamais à un
//  utilisateur qui a déjà réglé l'app.
//

import Testing
@testable import HydroBar

@Test func aFreshInstallShowsTheOnboarding() {
    #expect(OnboardingGate.isNeeded(completed: false, hasEvents: false, hasStoredGoal: false, hasStoredPresets: false))
}

@Test func aCompletedOnboardingIsNeverShownAgain() {
    #expect(!OnboardingGate.isNeeded(completed: true, hasEvents: false, hasStoredGoal: false, hasStoredPresets: false))
}

@Test func anExistingUserSkipsTheOnboarding() {
    #expect(!OnboardingGate.isNeeded(completed: false, hasEvents: true, hasStoredGoal: false, hasStoredPresets: false))
    #expect(!OnboardingGate.isNeeded(completed: false, hasEvents: false, hasStoredGoal: true, hasStoredPresets: false))
    #expect(!OnboardingGate.isNeeded(completed: false, hasEvents: false, hasStoredGoal: false, hasStoredPresets: true))
}
```

Run: TEST_ONE avec `OnboardingGateTests`. Expected: échec de compilation, `cannot find 'OnboardingGate' in scope`.

- [ ] **Step 2: `OnboardingGate`**

```swift
//
//  OnboardingGate.swift
//  HydroBarCore
//
//  Quand montrer l'accueil, sur Mac comme sur iPhone.
//

import Foundation

enum OnboardingGate {
    /// Clé des préférences, partagée avec la 2.0 : ne pas la renommer.
    static let completedKey = "hasCompletedOnboarding"

    /// Au premier lancement seulement. Un utilisateur qui a déjà des prises,
    /// un objectif ou des presets enregistrés a réglé son app : on ne lui
    /// impose pas l'accueil.
    static func isNeeded(completed: Bool, hasEvents: Bool, hasStoredGoal: Bool, hasStoredPresets: Bool) -> Bool {
        !completed && !hasEvents && !hasStoredGoal && !hasStoredPresets
    }
}
```

Run: TEST_ONE `OnboardingGateTests`. Expected: 3 tests passent.

- [ ] **Step 3: Séparer la fenêtre d'accueil Mac de la vue**

Créer `HydroBar/OnboardingWindowController.swift` avec la classe `OnboardingWindowController` telle quelle (AppKit), sauf `showIfNeeded()` qui passe par `OnboardingGate` sans changer son comportement :

```swift
    func showIfNeeded() {
        guard !isCompleted else { return }
        let defaults = UserDefaults.standard
        let needed = OnboardingGate.isNeeded(
            completed: false,
            hasEvents: !HydrationManager.shared.log.events.isEmpty,
            hasStoredGoal: defaults.object(forKey: "targetMl") != nil,
            hasStoredPresets: defaults.object(forKey: "presetsMl") != nil)
        if !needed {
            isCompleted = true
            return
        }
        show()
    }
```

et `private static let completedKey = OnboardingGate.completedKey`. `git mv HydroBar/OnboardingView.swift HydroBarUI/OnboardingView.swift` puis retirer la classe du fichier déplacé. Dans `OnboardingView` (HydroBarUI), poser ces barrières, branche Mac identique :

```swift
    #if os(macOS)
    @ObservedObject private var launchAtLogin = LaunchAtLoginManager.shared
    #endif
```

- le `Toggle` « Launch at login » et son `.onAppear { launchAtLogin.refresh() }` : sous `#if os(macOS)` ;
- `.frame(width: 440, height: 400)` : `#if os(macOS)` … `#else` `.frame(maxWidth: 500, maxHeight: .infinity)` `#endif` ;
- `.buttonStyle(.link)` : `#if os(macOS)` `.buttonStyle(.link)` `#else` `.buttonStyle(.borderless)` `#endif`.

Les barrières en milieu de chaîne de modificateurs s'écrivent ainsi (Swift 5.5+) :

```swift
        .padding(24)
        #if os(macOS)
        .frame(width: 440, height: 400)
        #else
        .frame(maxWidth: 500, maxHeight: .infinity)
        #endif
```

- [ ] **Step 4: Déplacer les vues et poser leurs barrières**

```bash
cd src/HydroBar
git mv HydroBar/ProgressRingView.swift HydroBar/BottleView.swift HydroBar/TodayLogView.swift \
       HydroBar/StatsComponents.swift HydroBar/StatisticsView.swift HydroBar/HourlyPatternView.swift \
       HydroBar/YearAndMonthViews.swift HydroBar/PastDrinkForm.swift HydroBar/ValidatedNumberField.swift \
       HydroBar/PresetSuggestionBanner.swift HydroBarUI/
```

Puis, dans les fichiers déplacés :

1. Remplacer chaque `import AppKit` par `#if os(macOS)` / `import AppKit` / `#endif`.
2. `StatisticsView.swift`, `scrollerGutter` : la branche `NSScroller` sous `#if os(macOS)`, `#else return 0 #endif`.
3. `YearAndMonthViews.swift` : le bouton « Copy Image » (`NSPasteboard`) sous `#if os(macOS)`. La fonction de rendu devient multiplateforme ; la branche Mac reste celle d'aujourd'hui :

```swift
    #if os(macOS)
    // … render() -> NSImage? actuel, inchangé …
    #else
    /// Image du récap, pour le partage.
    @MainActor
    private func render() -> UIImage? {
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        return renderer.uiImage
    }
    #endif
```

(adapter le nom de la vue rendue, `card` ci-dessus, à celui du fichier ; si le `ShareLink` consomme `render()`, lui fournir sur iOS `Image(uiImage:)` construit à partir du résultat).

4. `ValidatedNumberField.swift` : sur iPhone, pavé numérique décimal. Dans `styledField`, après le `TextField` :

```swift
            #if os(iOS)
            .keyboardType(.decimalPad)
            #endif
```

5. Sortir de `HydroBar/MainView.swift` les types `PresetSurface` et `DayKindChip` (tels quels) vers `HydroBarUI/TodayComponents.swift` (`import SwiftUI`). Dans `PresetSurface`, `if #available(macOS 26.0, *)` devient `if #available(macOS 26.0, iOS 26.0, *)`. Dans `DayKindChip` :

```swift
        #if os(macOS)
        .menuStyle(.borderlessButton)
        #endif
```

6. Sortir `HourRangePicker` (tel quel) de `HydroBar/SettingsView.swift` vers `HydroBarUI/HourRangePicker.swift` (`import SwiftUI`).

- [ ] **Step 5: Typecheck iOS de toute la partie partagée**

Run: la commande du Task 1 Step 6 (elle inclut maintenant les vues). Expected: aucune erreur. Corriger par barrières uniquement.

- [ ] **Step 6: Vérifier le Mac et commiter**

Run: GUARDS, TEST, COUNT (199 = 196 + 3), BUILD_APPSTORE, LINT, puis `git diff HEAD --stat -- '*.xcstrings'` (vide).

```bash
git add -A src/HydroBar
git commit -m "Partage : les vues du popover et l'accueil rejoignent HydroBarUI

Anneau, gourde, journal, statistiques, formulaire de prise oubliée,
champs numériques, accueil : compilés pour Mac et iPhone. La décision
d'afficher l'accueil passe dans OnboardingGate (Core, testé)."
```

---

### Task 3: Cible iPhone `HydroBariOS`, coquille de l'app

**Files:**
- Move: `src/HydroBar/HydroBar/Localizable.xcstrings` → `src/HydroBar/HydroBarShared/Localizable.xcstrings`
- Create: `src/HydroBar/HydroBariOS/HydroBariOSApp.swift`, `HydroBariOS/AppDelegate.swift`, `HydroBariOS/TodayView.swift` (provisoire, remplacé en Task 4), `HydroBariOS/Info.plist`, `HydroBariOS/HydroBariOS.entitlements`, `HydroBariOS/PrivacyInfo.xcprivacy`, `HydroBariOS/Assets.xcassets/` (`Contents.json`, `AccentColor.colorset`, `AppIcon.appiconset`)
- Create: `src/HydroBar/HydroBar.xcodeproj/xcshareddata/xcschemes/HydroBariOS.xcscheme`
- Modify: `src/HydroBar/HydroBar.xcodeproj/project.pbxproj`, `.github/workflows/ci.yml`

**Interfaces:**
- Consumes: `HydrationManager.shared`, `catchUp()`, `flushPendingWrites()`, `handleNotificationAction(_:typedText:)`, `OnboardingGate`, `OnboardingView`.
- Produces: `struct HydroBariOSApp: App` (racine `RootView`), `final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate`, `struct TodayView: View { init(manager: HydrationManager) }`.

- [ ] **Step 1: Partager le catalogue de chaînes**

```bash
cd src/HydroBar && git mv HydroBar/Localizable.xcstrings HydroBarShared/Localizable.xcstrings
```

Run: TEST (le Mac le trouve par le dossier synchronisé `HydroBarShared`). Expected: `** TEST SUCCEEDED **`. Vérifier qu'une chaîne traduite s'affiche toujours : `strings build/dd/Build/Products/Debug/HydroBar.app/Contents/Resources/fr.lproj/Localizable.strings | grep -c "Objectif"` > 0 (ou `plutil -p` sur ce fichier s'il est binaire).

- [ ] **Step 2: Fichiers de la coquille iPhone**

`HydroBariOS/HydroBariOSApp.swift` :

```swift
//
//  HydroBariOSApp.swift
//  HydroBariOS
//
//  Point d'entrée de l'app iPhone : un seul écran, comme le popover Mac.
//

import SwiftUI

@main
struct HydroBariOSApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            RootView(manager: .shared)
        }
    }
}

/// Écran Aujourd'hui, accueil au premier lancement, rattrapage au retour au
/// premier plan et écriture sur disque au départ en arrière-plan.
struct RootView: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.scenePhase) private var scenePhase
    @State private var showsOnboarding = false

    var body: some View {
        TodayView(manager: manager)
            .fullScreenCover(isPresented: $showsOnboarding) {
                OnboardingView(manager: manager) {
                    UserDefaults.standard.set(true, forKey: OnboardingGate.completedKey)
                    showsOnboarding = false
                }
            }
            .onAppear {
                let defaults = UserDefaults.standard
                showsOnboarding = OnboardingGate.isNeeded(
                    completed: defaults.bool(forKey: OnboardingGate.completedKey),
                    hasEvents: !manager.log.events.isEmpty,
                    hasStoredGoal: defaults.object(forKey: "targetMl") != nil,
                    hasStoredPresets: defaults.object(forKey: "presetsMl") != nil)
            }
            .onChange(of: scenePhase) { _, phase in
                switch phase {
                case .active: manager.catchUp()
                case .background: manager.flushPendingWrites()
                default: break
                }
            }
    }
}
```

`HydroBariOS/AppDelegate.swift` :

```swift
//
//  AppDelegate.swift
//  HydroBariOS
//
//  Délégué des notifications : il doit être en place avant la fin du
//  lancement, sinon une action choisie app fermée (« Ajouter 25 cl ») se perd.
//

import UIKit
import UserNotifications

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        _ = HydrationManager.shared
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        let typedText = (response as? UNTextInputNotificationResponse)?.userText
        await MainActor.run {
            HydrationManager.shared.handleNotificationAction(response.actionIdentifier, typedText: typedText)
            HydrationManager.shared.flushPendingWrites()
        }
    }

    /// Comme sur Mac : les rappels s'affichent même app ouverte.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .badge]
    }
}
```

`HydroBariOS/TodayView.swift` (provisoire, remplacé en Task 4) :

```swift
import SwiftUI

struct TodayView: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        ProgressRingView(manager: manager)
    }
}
```

`HydroBariOS/Info.plist` :

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>ITSAppUsesNonExemptEncryption</key>
	<false/>
</dict>
</plist>
```

`HydroBariOS/HydroBariOS.entitlements` :

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>com.apple.security.application-groups</key>
	<array>
		<string>group.com.adxcool.HydroBar</string>
	</array>
</dict>
</plist>
```

`HydroBariOS/PrivacyInfo.xcprivacy` : copie de `HydroBar/PrivacyInfo.xcprivacy` (mêmes raisons d'accès à `UserDefaults`).

`HydroBariOS/Assets.xcassets` : `Contents.json` (`{"info":{"author":"xcode","version":1}}`), `AccentColor.colorset` copié de `HydroBar/Assets.xcassets/AccentColor.colorset`, et `AppIcon.appiconset` au format iOS « une seule taille » :

```json
{
  "images" : [
    { "filename" : "AppIcon-1024.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024" }
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
```

`AppIcon-1024.png` : icône **provisoire**, carrée, sans transparence (iOS refuse le canal alpha). La générer à partir de `HydroBar/Assets.xcassets/AppIcon.appiconset/icon_1024x1024.png` avec un petit script Swift (CoreGraphics) écrit dans le dossier scratch, hors dépôt : recadrer le carré central de 824 px (le dessin Mac occupe ce carré, marges transparentes autour), le redimensionner en 1024 px, l'aplatir sur la couleur opaque lue au centre du bord supérieur du carré recadré, et l'exporter en PNG sans alpha. Vérifier : `sips -g hasAlpha -g pixelWidth HydroBariOS/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` → `hasAlpha: no`, `pixelWidth: 1024`. Le signaler dans le rapport : Antoine fournira l'icône définitive.

- [ ] **Step 3: Déclarer la cible dans `project.pbxproj`**

Ajouter les objets suivants (identifiants fixes, à garder tels quels ; `DEVELOPMENT_TEAM` : recopier la valeur de la cible Mac `HydroBar`, sans l'écrire ailleurs).

Dossier synchronisé et exception (l'`Info.plist` n'est pas une ressource) :

```
		7E2A00000000000000000010 /* Exceptions for "HydroBariOS" folder in "HydroBariOS" target */ = {
			isa = PBXFileSystemSynchronizedBuildFileExceptionSet;
			membershipExceptions = (
				Info.plist,
			);
			target = 7E2A00000000000000000001 /* HydroBariOS */;
		};
		7E2A00000000000000000011 /* HydroBariOS */ = {
			isa = PBXFileSystemSynchronizedRootGroup;
			exceptions = (
				7E2A00000000000000000010 /* Exceptions for "HydroBariOS" folder in "HydroBariOS" target */,
			);
			path = HydroBariOS;
			sourceTree = "<group>";
		};
```

Produit, phases, cible :

```
		7E2A00000000000000000002 /* HydroBar.app */ = {isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = HydroBar.app; sourceTree = BUILT_PRODUCTS_DIR; };

		7E2A00000000000000000003 /* Sources */ = {
			isa = PBXSourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		};
		7E2A00000000000000000004 /* Frameworks */ = {
			isa = PBXFrameworksBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		};
		7E2A00000000000000000005 /* Resources */ = {
			isa = PBXResourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		};

		7E2A00000000000000000001 /* HydroBariOS */ = {
			isa = PBXNativeTarget;
			buildConfigurationList = 7E2A00000000000000000006 /* Build configuration list for PBXNativeTarget "HydroBariOS" */;
			buildPhases = (
				7E2A00000000000000000003 /* Sources */,
				7E2A00000000000000000004 /* Frameworks */,
				7E2A00000000000000000005 /* Resources */,
			);
			buildRules = (
			);
			dependencies = (
			);
			fileSystemSynchronizedGroups = (
				7E1C00000000000000000001 /* HydroBarCore */,
				7E1C00000000000000000002 /* HydroBarUI */,
				7E1C00000000000000000003 /* HydroBarShared */,
				7E1C00000000000000000004 /* HydroBarIntents */,
				7E2A00000000000000000011 /* HydroBariOS */,
			);
			name = HydroBariOS;
			packageProductDependencies = (
			);
			productName = HydroBariOS;
			productReference = 7E2A00000000000000000002 /* HydroBar.app */;
			productType = "com.apple.product-type.application";
		};
```

Configurations (Debug et Release identiques sauf mention) :

```
		7E2A00000000000000000007 /* Debug */ = {
			isa = XCBuildConfiguration;
			buildSettings = {
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
				CODE_SIGN_ENTITLEMENTS = HydroBariOS/HydroBariOS.entitlements;
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_TEAM = <valeur de la cible Mac>;
				ENABLE_PREVIEWS = YES;
				GENERATE_INFOPLIST_FILE = YES;
				INFOPLIST_FILE = HydroBariOS/Info.plist;
				INFOPLIST_KEY_CFBundleDisplayName = HydroBar;
				INFOPLIST_KEY_LSApplicationCategoryType = "public.app-category.healthcare-fitness";
				INFOPLIST_KEY_NSHumanReadableCopyright = <même valeur que la cible Mac>;
				INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
				INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;
				INFOPLIST_KEY_UILaunchScreen_Generation = YES;
				INFOPLIST_KEY_UISupportedInterfaceOrientations = UIInterfaceOrientationPortrait;
				IPHONEOS_DEPLOYMENT_TARGET = 18.0;
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/Frameworks",
				);
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = com.adxcool.HydroBar;
				PRODUCT_NAME = HydroBar;
				SDKROOT = iphoneos;
				SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
				SUPPORTS_MACCATALYST = NO;
				SWIFT_EMIT_LOC_STRINGS = YES;
				SWIFT_VERSION = 5.0;
				TARGETED_DEVICE_FAMILY = 1;
			};
			name = Debug;
		};
```

`7E2A00000000000000000008 /* Release */` : mêmes réglages, `name = Release`. Liste :

```
		7E2A00000000000000000006 /* Build configuration list for PBXNativeTarget "HydroBariOS" */ = {
			isa = XCConfigurationList;
			buildConfigurations = (
				7E2A00000000000000000007 /* Debug */,
				7E2A00000000000000000008 /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		};
```

Enfin : `7E2A00000000000000000011` dans les `children` du groupe principal ; `7E2A00000000000000000002` dans le groupe `Products` ; `7E2A00000000000000000001` dans `targets` du `PBXProject` (après la cible widget) et dans `TargetAttributes` (`CreatedOnToolsVersion = 27.0;`). Le `MACOSX_DEPLOYMENT_TARGET` de projet ne bouge pas ; aucune ligne `MACOSX_DEPLOYMENT_TARGET` ne doit apparaître avant la première existante (`check-core-standalone.sh` lit la première).

Schéma partagé `HydroBariOS.xcscheme` :

```xml
<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion = "2700" version = "1.7">
   <BuildAction parallelizeBuildables = "YES" buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting = "YES" buildForRunning = "YES" buildForProfiling = "YES" buildForArchiving = "YES" buildForAnalyzing = "YES">
            <BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "7E2A00000000000000000001"
               BuildableName = "HydroBar.app" BlueprintName = "HydroBariOS" ReferencedContainer = "container:HydroBar.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <LaunchAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle = "0" useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO" debugDocumentVersioning = "YES" debugServiceExtension = "internal" allowLocationSimulation = "YES">
      <BuildableProductRunnable runnableDebuggingMode = "0">
         <BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "7E2A00000000000000000001"
            BuildableName = "HydroBar.app" BlueprintName = "HydroBariOS" ReferencedContainer = "container:HydroBar.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction buildConfiguration = "Release" shouldUseLaunchSchemeArgsEnv = "YES" savedToolIdentifier = "" useCustomWorkingDirectory = "NO" debugDocumentVersioning = "YES">
   </ProfileAction>
   <AnalyzeAction buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction buildConfiguration = "Release" revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
```

- [ ] **Step 4: Compiler et lancer**

Run: BUILD_IOS. Expected: `** BUILD SUCCEEDED **`. Puis SMOKE_IOS. Expected: `smoke ok`, et la capture montre l'anneau (ou l'accueil, au premier lancement). Regarder la capture avec l'outil de lecture d'image.

- [ ] **Step 5: Compilation iOS en CI**

Dans `.github/workflows/ci.yml`, job `app`, après l'étape de compilation de la variante App Store, ajouter :

```yaml
      - name: Compile iPhone app (simulator)
        run: |
          set -o pipefail
          xcodebuild build -project "$PROJECT" -scheme HydroBariOS \
            -configuration Debug -destination 'generic/platform=iOS Simulator' \
            -derivedDataPath build/dd-ios CODE_SIGNING_ALLOWED=NO | tee build/ios-build.log | grep -E "error:|BUILD (SUCCEEDED|FAILED)"
```

(reprendre la forme exacte des étapes voisines : même gestion des journaux, même `set -o pipefail` si elles l'ont).

- [ ] **Step 6: Vérifier le Mac et commiter**

Run: GUARDS, TEST, COUNT (199), BUILD_APPSTORE, LINT.

```bash
git add -A src/HydroBar .github/workflows/ci.yml
git commit -m "iPhone : la cible HydroBariOS compile et se lance

Coquille SwiftUI, délégué des notifications, rattrapage au retour au
premier plan, accueil au premier lancement. Le catalogue de chaînes
rejoint HydroBarShared. La CI compile l'app iPhone pour le simulateur."
```

---

### Task 4: Écran Aujourd'hui et statistiques

**Files:**
- Create: `src/HydroBar/HydroBarCore/HoldToAdd.swift`, `src/HydroBar/HydroBarTests/HoldToAddTests.swift`
- Replace: `src/HydroBar/HydroBariOS/TodayView.swift`
- Create: `src/HydroBar/HydroBariOS/HoldToAddButton.swift`, `HydroBariOS/TodayLogSheet.swift`, `HydroBariOS/StatisticsSheet.swift`, `HydroBariOS/SettingsSheet.swift` (provisoire, complété en Task 5)

**Interfaces:**
- Consumes: `ProgressRingView`, `BottleView`, `DayKindChip`, `PresetSurface`, `PresetSuggestionBanner`, `PastDrinkForm(manager:onDone:)`, `StatisticsView(manager:currentView:)` ; `manager.todayEvents`, `addWater(amount:)`, `removeEvent(id:)`, `undo() -> Bool`, `beginHoldSession()`, `addHeldWater(_:)`, `endHoldSession()`, `holdTotalMl`, `displayValue(for:)`, `presetsMl`, `dayPlan.enabled`, `bottleModeEnabled`.
- Produces: `enum HoldToAdd { static let gulpMl: Double; static let tickInterval: TimeInterval; static let fullFillMl: Double; static let hapticStepMl: Double; static func stepsCrossed(from:to:step:) -> Int }` ; `struct SettingsSheet: View { init(manager:) }`.

- [ ] **Step 1: Tests de `HoldToAdd` (qui échouent)**

```swift
//
//  HoldToAddTests.swift
//  HydroBarTests
//
//  Paliers du « Maintenir pour ajouter » sur iPhone : un retour haptique
//  par palier franchi, ni plus ni moins.
//

import Testing
@testable import HydroBar

@Test func noStepIsCrossedWithinTheSameHundred() {
    #expect(HoldToAdd.stepsCrossed(from: 110, to: 190, step: 100) == 0)
}

@Test func crossingAHundredCountsOneStep() {
    #expect(HoldToAdd.stepsCrossed(from: 90, to: 100, step: 100) == 1)
}

@Test func aLargeJumpCountsEveryStepCrossed() {
    #expect(HoldToAdd.stepsCrossed(from: 0, to: 350, step: 100) == 3)
}

@Test func goingBackOrStandingStillCountsNothing() {
    #expect(HoldToAdd.stepsCrossed(from: 300, to: 300, step: 100) == 0)
    #expect(HoldToAdd.stepsCrossed(from: 300, to: 0, step: 100) == 0)
}

@Test func theMacPaceIsKept() {
    // 10 ml toutes les 50 ms : 200 ml/s, comme sur Mac (AUDIT § P2-3).
    #expect(HoldToAdd.gulpMl / HoldToAdd.tickInterval == 200)
}
```

Run: TEST_ONE `HoldToAddTests`. Expected: échec, `cannot find 'HoldToAdd' in scope`.

- [ ] **Step 2: `HoldToAdd`**

```swift
//
//  HoldToAdd.swift
//  HydroBarCore
//
//  Rythme du « Maintenir pour ajouter », partagé par l'iPhone. Le Mac garde
//  ses propres constantes, de mêmes valeurs (MainView).
//

import Foundation

enum HoldToAdd {
    /// 10 ml toutes les 50 ms : 200 ml par seconde (AUDIT § P2-3).
    static let gulpMl: Double = 10
    static let tickInterval: TimeInterval = 0.05
    /// Le bouton est plein à 750 ml, la taille d'une grande bouteille.
    static let fullFillMl: Double = 750
    /// Un retour haptique tous les 100 ml.
    static let hapticStepMl: Double = 100

    /// Nombre de paliers franchis en passant de `previous` à `current`.
    static func stepsCrossed(from previous: Double, to current: Double, step: Double = hapticStepMl) -> Int {
        guard step > 0, current > previous else { return 0 }
        return Int((current / step).rounded(.down)) - Int((previous / step).rounded(.down))
    }
}
```

Run: TEST_ONE `HoldToAddTests`. Expected: 5 tests passent.

- [ ] **Step 3: Bouton « Maintenir pour ajouter »**

`HydroBariOS/HoldToAddButton.swift` :

```swift
//
//  HoldToAddButton.swift
//  HydroBariOS
//
//  Le pendant iPhone du HoldButton Mac : on maintient le doigt, le bouton se
//  remplit comme un verre, un retour haptique marque chaque palier. Une seule
//  prise, une seule entrée d'annulation à la fin (endHoldSession).
//

import SwiftUI

struct HoldToAddButton: View {
    @ObservedObject var manager: HydrationManager
    @State private var isHolding = false
    @State private var timer: Timer?
    @State private var lastTotal: Double = 0
    @State private var steps = 0

    private var label: String {
        isHolding
            ? "+" + manager.displayValue(for: manager.holdTotalMl)
            : String(localized: "Hold to Add", comment: "Button to add water continuously while pressed")
    }

    var body: some View {
        let fill = min(manager.holdTotalMl / HoldToAdd.fullFillMl, 1)
        RoundedRectangle(cornerRadius: Theme.Radius.control)
            .fill(Theme.water)
            .overlay(alignment: .bottom) {
                GeometryReader { proxy in
                    Rectangle()
                        .fill(Color.cyan.opacity(0.85))
                        .frame(height: isHolding ? proxy.size.height * fill : 0)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                }
            }
            .overlay {
                Text(verbatim: label)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .monospacedDigit()
            }
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.control))
            .frame(height: 56)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in if !isHolding { start() } }
                    .onEnded { _ in stop() }
            )
            .sensoryFeedback(.increase, trigger: steps)
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: label))
            .accessibilityAddTraits(.isButton)
            // VoiceOver : un « appui » équivaut à maintenir une seconde, comme sur Mac.
            .accessibilityAction {
                start()
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) { stop() }
            }
            .onDisappear { stop() }
    }

    private func start() {
        isHolding = true
        lastTotal = 0
        manager.beginHoldSession()
        timer = Timer.scheduledTimer(withTimeInterval: HoldToAdd.tickInterval, repeats: true) { _ in
            guard isHolding else { return }
            manager.addHeldWater(HoldToAdd.gulpMl)
            let total = manager.holdTotalMl
            steps += HoldToAdd.stepsCrossed(from: lastTotal, to: total)
            lastTotal = total
        }
    }

    private func stop() {
        guard isHolding else { return }
        isHolding = false
        timer?.invalidate()
        timer = nil
        manager.endHoldSession()
    }
}
```

- [ ] **Step 4: Écran Aujourd'hui**

`HydroBariOS/TodayView.swift` (remplace la version provisoire) :

```swift
//
//  TodayView.swift
//  HydroBariOS
//
//  Écran unique, comme le popover Mac (spec § 3, maquette A) : l'anneau en
//  haut, le journal au milieu, les presets et « Maintenir pour ajouter » en
//  bas, sous le pouce. Statistiques et réglages s'ouvrent en feuilles.
//

import SwiftUI

struct TodayView: View {
    @ObservedObject var manager: HydrationManager
    @State private var showsStatistics = false
    @State private var showsSettings = false
    @State private var showsLog = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    ProgressRingView(manager: manager)
                        .padding(.top, 8)
                    if manager.dayPlan.enabled {
                        DayKindChip(manager: manager)
                    }
                    if manager.bottleModeEnabled {
                        BottleView(manager: manager)
                    }
                    LogPreview(manager: manager) { showsLog = true }
                    PresetSuggestionBanner(manager: manager)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
            .safeAreaInset(edge: .bottom) {
                AddControls(manager: manager)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(.bar)
            }
            .navigationTitle(Text("Today", comment: "Title for today's view"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showsStatistics = true } label: {
                        Label(String(localized: "Statistics", comment: "Title for statistics view"),
                              systemImage: "chart.bar.fill")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showsSettings = true } label: {
                        Label(String(localized: "Settings", comment: "Title for settings view"),
                              systemImage: "gearshape.fill")
                    }
                }
            }
            .sheet(isPresented: $showsStatistics) { StatisticsSheet(manager: manager) }
            .sheet(isPresented: $showsSettings) { SettingsSheet(manager: manager) }
            .sheet(isPresented: $showsLog) { TodayLogSheet(manager: manager) }
        }
    }
}

/// Les trois presets puis « Maintenir pour ajouter ».
private struct AddControls: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ForEach(manager.presetsMl, id: \.self) { preset in
                    Button {
                        manager.addWater(amount: preset)
                    } label: {
                        Text(verbatim: manager.displayValue(for: preset))
                            .font(.body.weight(.medium))
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .modifier(PresetSurface())
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.success, trigger: manager.log.events.count)
                    .accessibilityLabel(String(format: String(localized: "Add %@", comment: "Context menu item; %@ is an amount"),
                                               manager.displayValue(for: preset)))
                }
            }
            HoldToAddButton(manager: manager)
        }
    }
}

/// Les trois dernières prises du jour, et l'accès au journal complet.
private struct LogPreview: View {
    @ObservedObject var manager: HydrationManager
    let onShowAll: () -> Void

    var body: some View {
        let events = manager.todayEvents
        VStack(alignment: .leading, spacing: 8) {
            ForEach(events.prefix(3)) { event in
                HStack {
                    Text(event.date, style: .time)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(verbatim: manager.displayValue(for: event.amountMl))
                        .monospacedDigit()
                }
                .font(.subheadline)
            }
            Button(action: onShowAll) {
                HStack {
                    Text(String(format: String(localized: "Today's Log (%lld)",
                                               comment: "Button opening the full log of today's drinks; %lld is the count"),
                                events.count))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundStyle(.tertiary)
                }
                .font(.subheadline.weight(.medium))
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(.thinMaterial))
    }
}
```

- [ ] **Step 5: Journal du jour (feuille)**

`HydroBariOS/TodayLogSheet.swift` :

```swift
//
//  TodayLogSheet.swift
//  HydroBariOS
//
//  Journal complet du jour : balayer pour supprimer, bandeau « Annuler »
//  pour restaurer, prise oubliée en bas.
//

import SwiftUI

struct TodayLogSheet: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) private var dismiss
    @State private var showsUndo = false
    @State private var undoToken = 0
    @State private var addsPastDrink = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(manager.todayEvents) { event in
                        HStack {
                            Text(event.date, style: .time)
                            Spacer()
                            Text(verbatim: manager.displayValue(for: event.amountMl))
                                .monospacedDigit()
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                manager.removeEvent(id: event.id)
                                offerUndo()
                            } label: {
                                Label(String(localized: "Delete", comment: "Delete a drink from today's log"),
                                      systemImage: "trash")
                            }
                        }
                    }
                }
                Section {
                    if addsPastDrink {
                        PastDrinkForm(manager: manager) { addsPastDrink = false }
                    } else {
                        Button(String(localized: "Add a Forgotten Drink…",
                                      comment: "Button opening the form to log a past drink")) {
                            addsPastDrink = true
                        }
                    }
                }
            }
            .navigationTitle(Text("Today", comment: "Title for today's view"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done", comment: "Onboarding navigation")) { dismiss() }
                }
            }
            .overlay(alignment: .bottom) {
                if showsUndo {
                    Button {
                        _ = manager.undo()
                        showsUndo = false
                    } label: {
                        Label(String(localized: "Undo", comment: "Undo the last change"),
                              systemImage: "arrow.uturn.backward")
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(Capsule().fill(.regularMaterial))
                    }
                    .padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(Theme.Motion.snappy, value: showsUndo)
        }
    }

    /// Le bandeau reste cinq secondes ; une nouvelle suppression le relance.
    private func offerUndo() {
        showsUndo = true
        undoToken += 1
        let token = undoToken
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            if token == undoToken { showsUndo = false }
        }
    }
}
```

(Vérifier dans le catalogue les clés existantes pour « Delete », « Undo », « Add a Forgotten Drink… » et les réutiliser ; `Theme.Motion.snappy` existe dans `Theme`. Si le Mac a déjà un libellé de prise oubliée, reprendre sa clé.)

- [ ] **Step 6: Statistiques (feuille) et réglages provisoires**

`HydroBariOS/StatisticsSheet.swift` :

```swift
//
//  StatisticsSheet.swift
//  HydroBariOS
//
//  Les statistiques du Mac, en feuille grande hauteur.
//

import SwiftUI

struct StatisticsSheet: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) private var dismiss
    /// `StatisticsView` revient à l'écran principal en changeant cette valeur
    /// (bouton retour du Mac) : sur iPhone, la feuille se ferme.
    @State private var currentView: ViewType = .statistics

    var body: some View {
        NavigationStack {
            ScrollView {
                StatisticsView(manager: manager, currentView: $currentView)
                    .padding(Theme.Spacing.inset)
            }
            .navigationTitle(Text("Statistics", comment: "Title for statistics view"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done", comment: "Onboarding navigation")) { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
        .onChange(of: currentView) { _, view in
            if view != .statistics { dismiss() }
        }
    }
}
```

`HydroBariOS/SettingsSheet.swift` (provisoire) :

```swift
import SwiftUI

struct SettingsSheet: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        NavigationStack {
            Form {}
                .navigationTitle(Text("Settings", comment: "Title for settings view"))
        }
    }
}
```

- [ ] **Step 7: Vérifier et commiter**

Run: BUILD_IOS, SMOKE_IOS (regarder la capture : anneau, aperçu du journal, presets et bouton en bas), GUARDS, TEST, COUNT (204 = 199 + 5), BUILD_APPSTORE, LINT.

```bash
git add -A src/HydroBar
git commit -m "iPhone : écran Aujourd'hui, journal et statistiques

Anneau, type de jour, gourde, aperçu du journal, presets et « Maintenir
pour ajouter » sous le pouce, avec un retour haptique tous les 100 ml
(HoldToAdd, Core, testé). Journal en feuille avec suppression par
balayage et annulation, statistiques du Mac en feuille."
```

---

### Task 5: Réglages iPhone

**Files:**
- Replace: `src/HydroBar/HydroBariOS/SettingsSheet.swift`
- Create: `src/HydroBar/HydroBariOS/AmountRow.swift`, `HydroBariOS/HydrationSettingsForm.swift`, `HydroBariOS/RemindersSettingsForm.swift`, `HydroBariOS/DaysSettingsForm.swift`, `HydroBariOS/DataSettingsForm.swift`

**Interfaces:**
- Consumes: `defaultTargetMl`, `weekdayGoals: WeekdayGoals`, `selectedUnit: AppUnit`, `presetsMl: [Double]`, `bottleModeEnabled`, `bottleCapacityMl`, `notificationsEnabled`, `setRemindersEnabled(_:completion:)`, `openNotificationSettings()`, `notificationInterval: NotificationInterval`, `customNotificationMinutes`, `activeHoursStart`, `activeHoursEnd`, `adaptiveReminders`, `lastCallEnabled`, `weeklySummaryEnabled`, `doNotDisturb`, `remindersSnoozedUntil: Date?`, `snoozeReminders(_:)`, `resumeReminders()`, `dayPlan: DayPlan`, `log`, `targetMl`, `importBackup(_:) -> Int` ; `DataPortability.dailyCSV(from:calendar:defaultGoal:)`, `backupJSON(from:)`, `readBackup(_:calendar:defaultGoal:)`, `suggestedFileName(extension:date:calendar:)`, `ImportError.invalidAmounts` ; `HydrationLimits.goal`, `.single`, `.reminderMinutes` ; `HourRangePicker` ; `ValidatedNumberField` ; `NumberInput.fieldText(_:fractionDigits:)`.
- Produces: `struct SettingsSheet: View { init(manager:) }` (même signature que la version provisoire).

Règle pour toutes les chaînes de cette tâche : chercher d'abord la clé utilisée par la page Mac correspondante (`HydrationSettingsPage.swift`, `RemindersSettingsPage.swift`, `DaysSettingsSection.swift`, `DataSettingsSection.swift`, `GeneralSettingsPage.swift`) et la reprendre à l'identique ; les libellés ci-dessous sont ceux à viser.

- [ ] **Step 1: Champ de quantité**

`HydroBariOS/AmountRow.swift` :

```swift
//
//  AmountRow.swift
//  HydroBariOS
//
//  Ligne de réglage avec une quantité dans l'unité choisie, validée et
//  bornée par ValidatedNumberField. Le pendant iPhone d'AmountField (Mac).
//

import SwiftUI

struct AmountRow: View {
    @ObservedObject var manager: HydrationManager
    let title: Text
    let valueMl: Double?
    let rangeMl: ClosedRange<Double>
    var placeholderMl: Double?
    var onClear: (() -> Void)?
    let onCommit: (Double) -> Void

    var body: some View {
        let unit = manager.selectedUnit
        LabeledContent {
            ValidatedNumberField(
                value: valueMl.map(unit.fromMl),
                range: unit.fromMl(rangeMl.lowerBound)...unit.fromMl(rangeMl.upperBound),
                format: { NumberInput.fieldText($0, fractionDigits: unit.inputFractionDigits) },
                alignment: .trailing,
                fieldWidth: 90,
                suffix: unit.symbol,
                placeholder: placeholderMl.map { NumberInput.fieldText(unit.fromMl($0), fractionDigits: unit.inputFractionDigits) },
                onClear: onClear,
                onCommit: { onCommit(manager.mlValue(from: $0)) }
            )
        } label: {
            title
        }
    }
}

/// Bouton « OK » au-dessus du pavé numérique, qui n'a pas de touche Entrée :
/// la perte du focus valide la saisie.
struct KeyboardDoneToolbar: ViewModifier {
    func body(content: Content) -> some View {
        content.toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(String(localized: "Done", comment: "Onboarding navigation")) {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            }
        }
    }
}
```

(Si la signature réelle de `ValidatedNumberField` diffère — ordre des paramètres par défaut —, suivre celle du fichier.)

- [ ] **Step 2: Hydratation**

`HydroBariOS/HydrationSettingsForm.swift` :

```swift
//
//  HydrationSettingsForm.swift
//  HydroBariOS
//
//  Objectif, objectifs par jour de semaine, unité, presets, mode gourde.
//

import SwiftUI

struct HydrationSettingsForm: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        Form {
            Section {
                AmountRow(manager: manager, title: Text("Daily goal", comment: "Settings: daily goal"),
                          valueMl: manager.defaultTargetMl, rangeMl: HydrationLimits.goal) {
                    manager.defaultTargetMl = $0
                }
                Picker(selection: Binding(get: { manager.selectedUnit }, set: { manager.selectedUnit = $0 })) {
                    ForEach(AppUnit.allCases, id: \.self) { unit in
                        Text(verbatim: unit.pickerLabel).tag(unit)
                    }
                } label: {
                    Text("Unit", comment: "Settings: volume unit")
                }
            }

            Section {
                ForEach(1...7, id: \.self) { weekday in
                    AmountRow(manager: manager,
                              title: Text(verbatim: Calendar.current.weekdaySymbols[weekday - 1].capitalized),
                              valueMl: manager.weekdayGoals.overrides[weekday],
                              rangeMl: HydrationLimits.goal,
                              placeholderMl: manager.defaultTargetMl,
                              onClear: { setWeekdayGoal(nil, for: weekday) }) {
                        setWeekdayGoal($0, for: weekday)
                    }
                }
            } header: {
                Text("Goal by day of the week", comment: "Settings section: per-weekday goals")
            }

            Section {
                ForEach(manager.presetsMl.indices, id: \.self) { index in
                    AmountRow(manager: manager,
                              title: Text(String(format: String(localized: "Preset %lld", comment: "Settings: preset number"), index + 1)),
                              valueMl: manager.presetsMl[index], rangeMl: HydrationLimits.single) { value in
                        var presets = manager.presetsMl
                        presets[index] = value
                        manager.presetsMl = presets
                    }
                }
            } header: {
                Text("Presets", comment: "Settings section: preset amounts")
            }

            Section {
                Toggle(isOn: Binding(get: { manager.bottleModeEnabled }, set: { manager.bottleModeEnabled = $0 })) {
                    Text("Bottle mode", comment: "Settings: bottle mode toggle")
                }
                if manager.bottleModeEnabled {
                    AmountRow(manager: manager, title: Text("Bottle size", comment: "Settings: bottle capacity"),
                              valueMl: manager.bottleCapacityMl, rangeMl: HydrationLimits.single) {
                        manager.bottleCapacityMl = $0
                    }
                }
            }
        }
        .modifier(KeyboardDoneToolbar())
        .navigationTitle(Text("Hydration", comment: "Settings tab"))
    }

    private func setWeekdayGoal(_ value: Double?, for weekday: Int) {
        var goals = manager.weekdayGoals
        goals.overrides[weekday] = value
        manager.weekdayGoals = goals
    }
}
```

- [ ] **Step 3: Rappels**

`HydroBariOS/RemindersSettingsForm.swift` :

```swift
//
//  RemindersSettingsForm.swift
//  HydroBariOS
//
//  Rappels : activation, intervalle, heures actives, rappels adaptés à
//  l'allure, dernier rappel, bilan hebdomadaire, silence, pause.
//

import SwiftUI

struct RemindersSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    @State private var denied = false

    var body: some View {
        Form {
            Section {
                Toggle(isOn: Binding(get: { manager.notificationsEnabled }, set: { enabled in
                    manager.setRemindersEnabled(enabled) { granted in denied = enabled && !granted }
                })) {
                    Text("Enable reminders", comment: "Toggle label to enable reminders")
                }
                if denied {
                    Button(String(localized: "Notifications are turned off for HydroBar in System Settings.",
                                  comment: "Onboarding: reminders denied, opens System Settings")) {
                        manager.openNotificationSettings()
                    }
                }
            }

            if manager.notificationsEnabled {
                Section {
                    Picker(selection: Binding(get: { manager.notificationInterval },
                                              set: { manager.notificationInterval = $0 })) {
                        ForEach(NotificationInterval.allCases, id: \.self) { interval in
                            Text(verbatim: interval.localizedString).tag(interval)
                        }
                    } label: {
                        Text("Interval", comment: "Settings: reminder interval")
                    }
                    if manager.notificationInterval == .custom {
                        Stepper(value: Binding(get: { manager.customNotificationMinutes },
                                               set: { manager.customNotificationMinutes = $0 }),
                                in: HydrationLimits.reminderMinutes, step: 5) {
                            Text(String(format: String(localized: "%lld min", comment: "Duration in minutes"),
                                        manager.customNotificationMinutes))
                        }
                    }
                    LabeledContent {
                        HourRangePicker(start: Binding(get: { manager.activeHoursStart }, set: { manager.activeHoursStart = $0 }),
                                        end: Binding(get: { manager.activeHoursEnd }, set: { manager.activeHoursEnd = $0 }))
                    } label: {
                        Text("Active hours", comment: "Settings: active hours")
                    }
                }

                Section {
                    Toggle(isOn: Binding(get: { manager.adaptiveReminders }, set: { manager.adaptiveReminders = $0 })) {
                        Text("Remind me more often when I'm behind", comment: "Toggle: remind more often when behind schedule")
                    }
                    Toggle(isOn: Binding(get: { manager.lastCallEnabled }, set: { manager.lastCallEnabled = $0 })) {
                        Text("Last call", comment: "Settings: last call reminder toggle")
                    }
                    Toggle(isOn: Binding(get: { manager.weeklySummaryEnabled }, set: { manager.weeklySummaryEnabled = $0 })) {
                        Text("Weekly summary", comment: "Settings: weekly summary toggle")
                    }
                    Toggle(isOn: Binding(get: { manager.doNotDisturb }, set: { manager.doNotDisturb = $0 })) {
                        Text("Do Not Disturb", comment: "Settings: silence reminders toggle")
                    }
                }

                Section {
                    if let until = manager.remindersSnoozedUntil, until > Date() {
                        LabeledContent {
                            Text(until, style: .time)
                        } label: {
                            Text("Paused until", comment: "Settings: reminders paused until a time")
                        }
                        Button(String(localized: "Resume Reminders", comment: "Button: end the reminder pause")) {
                            manager.resumeReminders()
                        }
                    } else {
                        Menu {
                            ForEach(SnoozeOption.allCases) { option in
                                Button(option.title) { manager.snoozeReminders(option) }
                            }
                        } label: {
                            Text("Pause Reminders", comment: "Menu: pause reminders")
                        }
                    }
                }
            }
        }
        .navigationTitle(Text("Reminders", comment: "Settings tab"))
    }
}
```

- [ ] **Step 4: Jours**

`HydroBariOS/DaysSettingsForm.swift` :

```swift
//
//  DaysSettingsForm.swift
//  HydroBariOS
//
//  Jours de travail et jours off, congés. Même modèle que le Mac (DayPlan).
//

import SwiftUI

struct DaysSettingsForm: View {
    @ObservedObject var manager: HydrationManager

    private func plan<T>(_ keyPath: WritableKeyPath<DayPlan, T>) -> Binding<T> {
        Binding(get: { manager.dayPlan[keyPath: keyPath] },
                set: { var plan = manager.dayPlan; plan[keyPath: keyPath] = $0; manager.dayPlan = plan })
    }

    var body: some View {
        Form {
            Section {
                Toggle(isOn: plan(\.enabled)) {
                    Text("Days off have their own settings", comment: "Settings: enable day-off rules")
                }
            }
            if manager.dayPlan.enabled {
                Section {
                    ForEach(orderedWeekdays, id: \.self) { weekday in
                        Toggle(isOn: Binding(
                            get: { manager.dayPlan.offWeekdays.contains(weekday) },
                            set: { isOff in
                                var plan = manager.dayPlan
                                if isOff { plan.offWeekdays.insert(weekday) } else { plan.offWeekdays.remove(weekday) }
                                manager.dayPlan = plan
                            })) {
                            Text(verbatim: Calendar.current.weekdaySymbols[weekday - 1].capitalized)
                        }
                    }
                } header: {
                    Text("Days off", comment: "Settings section: which weekdays are days off")
                }

                Section {
                    LabeledContent {
                        HourRangePicker(start: plan(\.offStartHour), end: plan(\.offEndHour))
                    } label: {
                        Text("Active hours", comment: "Settings: active hours")
                    }
                    Picker(selection: plan(\.offIntervalMinutes)) {
                        ForEach(DayPlan.selectableIntervals, id: \.self) { minutes in
                            Text(String(format: String(localized: "%lld min", comment: "Duration in minutes"), minutes)).tag(minutes)
                        }
                    } label: {
                        Text("Interval", comment: "Settings: reminder interval")
                    }
                    Toggle(isOn: plan(\.offRemindersEnabled)) {
                        Text("Enable reminders", comment: "Toggle label to enable reminders")
                    }
                    AmountRow(manager: manager, title: Text("Daily goal", comment: "Settings: daily goal"),
                              valueMl: manager.dayPlan.offGoalMl, rangeMl: HydrationLimits.goal,
                              placeholderMl: manager.defaultTargetMl,
                              onClear: { plan(\.offGoalMl).wrappedValue = nil }) {
                        plan(\.offGoalMl).wrappedValue = $0
                    }
                } header: {
                    Text("Day Off", comment: "Day type")
                }

                Section {
                    Toggle(isOn: Binding(get: { manager.dayPlan.leaveStart != nil },
                                         set: { on in setLeave(on ? (Date(), Date()) : nil) })) {
                        Text("Time off", comment: "Settings row: leave period")
                    }
                    if let start = date(manager.dayPlan.leaveStart), let end = date(manager.dayPlan.leaveEnd) {
                        DatePicker(selection: Binding(get: { start }, set: { setLeave(($0, max($0, end))) }),
                                   displayedComponents: .date) {
                            Text("From", comment: "Leave period start")
                        }
                        DatePicker(selection: Binding(get: { end }, set: { setLeave((min(start, $0), $0)) }),
                                   in: start..., displayedComponents: .date) {
                            Text("To", comment: "Leave period end")
                        }
                    }
                }
            }
        }
        .modifier(KeyboardDoneToolbar())
        .navigationTitle(Text("Days", comment: "Settings section: days"))
    }

    /// Les jours de la semaine dans l'ordre du calendrier de l'utilisateur.
    private var orderedWeekdays: [Int] {
        let first = Calendar.current.firstWeekday
        return (0..<7).map { (first - 1 + $0) % 7 + 1 }
    }

    private func date(_ key: String?) -> Date? {
        guard let key else { return nil }
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: key)
    }

    private func setLeave(_ range: (Date, Date)?) {
        var plan = manager.dayPlan
        plan.leaveStart = range.map { IntakeLog.dayKey(for: $0.0, calendar: .current) }
        plan.leaveEnd = range.map { IntakeLog.dayKey(for: $0.1, calendar: .current) }
        manager.dayPlan = plan
    }
}
```

(Comparer avec `HydroBar/DaysSettingsSection.swift` : si le Mac applique d'autres règles aux congés — durée par défaut, bornes —, reprendre les siennes.)

- [ ] **Step 5: Données**

`HydroBariOS/DataSettingsForm.swift` :

```swift
//
//  DataSettingsForm.swift
//  HydroBariOS
//
//  Export CSV, sauvegarde et restauration JSON, comme sur Mac. La logique est
//  dans DataPortability ; seuls les panneaux changent (fichiers iOS).
//

import SwiftUI
import UniformTypeIdentifiers

/// Un fichier prêt à exporter.
struct ExportFile: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText, .json] }
    var data: Data

    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct DataSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    @State private var export: (file: ExportFile, type: UTType, name: String)?
    @State private var importing = false
    @State private var message: String?

    var body: some View {
        Form {
            Section {
                Button(String(localized: "Export as CSV…", comment: "Button: export daily totals as CSV")) {
                    let csv = DataPortability.dailyCSV(from: manager.log, calendar: .current, defaultGoal: manager.targetMl)
                    export = (ExportFile(data: Data(csv.utf8)), .commaSeparatedText, fileName("csv"))
                }
                Button(String(localized: "Back Up (JSON)…", comment: "Button: export the full intake log as JSON")) {
                    do {
                        export = (ExportFile(data: try DataPortability.backupJSON(from: manager.log)), .json, fileName("json"))
                    } catch {
                        message = error.localizedDescription
                    }
                }
                Button(String(localized: "Restore from Backup…", comment: "Button: import a JSON backup")) {
                    importing = true
                }
            } footer: {
                Text("Restoring adds the entries you don't have yet: importing the same backup twice changes nothing.",
                     comment: "Explanation under the data import button")
            }
        }
        .navigationTitle(Text("Data", comment: "Settings section title for data export and import"))
        .fileExporter(isPresented: Binding(get: { export != nil }, set: { if !$0 { export = nil } }),
                      document: export?.file, contentType: export?.type ?? .json,
                      defaultFilename: export?.name) { _ in export = nil }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            if case .success(let url) = result { restore(from: url) }
        }
        .alert(Text(verbatim: message ?? ""), isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button(String(localized: "OK", comment: "OK button")) { message = nil }
        }
    }

    private func fileName(_ ext: String) -> String {
        DataPortability.suggestedFileName(extension: ext, date: Date(), calendar: .current)
    }

    private func restore(from url: URL) {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            let backup = try DataPortability.readBackup(data, calendar: .current, defaultGoal: manager.targetMl)
            let added = manager.importBackup(backup)
            message = String(format: String(localized: "%lld entries restored.",
                                            comment: "Import result; %lld is the number of entries added"), added)
        } catch DataPortability.ImportError.invalidAmounts {
            message = String(localized: "This file contains invalid amounts. Nothing was imported.",
                             comment: "Import error: amounts out of range")
        } catch {
            message = String(localized: "This file is not a HydroBar backup. Nothing was imported.",
                             comment: "Import error: unrecognized file")
        }
    }
}
```

(`suggestedFileName` renvoie-t-il le nom avec ou sans extension ? `fileExporter` ajoute l'extension du type : retirer l'extension si elle est déjà présente.)

- [ ] **Step 6: Feuille des réglages**

`HydroBariOS/SettingsSheet.swift` (remplace la version provisoire) :

```swift
//
//  SettingsSheet.swift
//  HydroBariOS
//
//  Réglages en listes iOS (spec § 3). Programmes, Apple Santé et HydroBar+
//  arrivent aux phases 2 et 3.
//

import SwiftUI

struct SettingsSheet: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink { HydrationSettingsForm(manager: manager) } label: {
                        Label { Text("Hydration", comment: "Settings tab") } icon: { Image(systemName: "drop.fill") }
                    }
                    NavigationLink { RemindersSettingsForm(manager: manager) } label: {
                        Label { Text("Reminders", comment: "Settings tab") } icon: { Image(systemName: "bell.fill") }
                    }
                    NavigationLink { DaysSettingsForm(manager: manager) } label: {
                        Label { Text("Days", comment: "Settings section: days") } icon: { Image(systemName: "calendar") }
                    }
                    NavigationLink { DataSettingsForm(manager: manager) } label: {
                        Label { Text("Data", comment: "Settings section title for data export and import") }
                            icon: { Image(systemName: "externaldrive.fill") }
                    }
                }
                Section {
                    LabeledContent {
                        Text(verbatim: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                    } label: {
                        Text("Version", comment: "Settings: app version")
                    }
                }
            }
            .navigationTitle(Text("Settings", comment: "Title for settings view"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done", comment: "Onboarding navigation")) { dismiss() }
                }
            }
        }
    }
}
```

- [ ] **Step 7: Vérifier et commiter**

Run: BUILD_IOS, SMOKE_IOS, GUARDS, TEST, COUNT (204), BUILD_APPSTORE, LINT. Ouvrir les réglages dans le simulateur n'est pas automatisable ici : vérifier au moins par un `#Preview` de chaque formulaire que la compilation des vues passe, et le noter dans le rapport.

```bash
git add -A src/HydroBar
git commit -m "iPhone : réglages en listes iOS

Hydratation (objectif, jours de semaine, unité, presets, gourde),
rappels (intervalle, heures, allure, dernier rappel, bilan, silence,
pause), jours off et congés, données (CSV, sauvegarde, restauration)."
```

---

### Task 6: Accueil iPhone, vérifié de bout en bout

**Files:**
- Modify: `src/HydroBar/HydroBarUI/OnboardingView.swift` (mise en page iPhone uniquement, sous `#if os(iOS)`)

**Interfaces:**
- Consumes: `OnboardingView(manager:onFinish:)`, `OnboardingGate`, `RootView` (Task 3).
- Produces: rien de nouveau.

- [ ] **Step 1: Mise en page iPhone**

Sur iPhone l'accueil occupe tout l'écran : sous `#if os(iOS)`, envelopper le contenu dans un `ScrollView` (Dynamic Type aux grandes tailles), boutons « Back / Next / Done » en `.buttonStyle(.borderedProminent)` pour « Next » et « Done », `.controlSize(.large)`, marges `.padding(.horizontal, 24)`. Les champs numériques de l'étape objectif ont le pavé décimal (Task 2) : ajouter `.modifier(KeyboardDoneToolbar())` — ce modificateur vit dans `HydroBariOS`, non visible depuis `HydroBarUI` : le déplacer dans `HydroBarUI/KeyboardDoneToolbar.swift` sous `#if os(iOS)` et le retirer de `AmountRow.swift`.

- [ ] **Step 2: Vérifier l'accueil au premier lancement**

Run: BUILD_IOS, puis réinitialiser le simulateur et lancer :

```bash
xcrun simctl uninstall "$DEV" com.adxcool.HydroBar
xcrun simctl install "$DEV" build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app
xcrun simctl launch "$DEV" com.adxcool.HydroBar && sleep 4
xcrun simctl io "$DEV" screenshot build/onboarding.png
```

Expected: la capture montre l'étape « Your daily goal », en plein écran. Puis :

```bash
xcrun simctl spawn "$DEV" defaults write com.adxcool.HydroBar hasCompletedOnboarding -bool YES
xcrun simctl terminate "$DEV" com.adxcool.HydroBar; xcrun simctl launch "$DEV" com.adxcool.HydroBar && sleep 4
xcrun simctl io "$DEV" screenshot build/today.png
```

Expected: l'écran Aujourd'hui.

- [ ] **Step 3: Vérifier le Mac et commiter**

Run: GUARDS, TEST, COUNT (204), BUILD_APPSTORE, LINT.

```bash
git add -A src/HydroBar
git commit -m "iPhone : accueil en plein écran au premier lancement"
```

---

### Task 7: Rappels sur iPhone

**Files:**
- Modify: `src/HydroBar/HydroBarCore/ReminderSchedule.swift` (paramètre `maxPlanned` dans `Input`)
- Modify: `src/HydroBar/HydroBarShared/HydrationManager+Notifications.swift` (nombre de rappels programmés selon la plateforme)
- Create: `src/HydroBar/HydroBariOS/BackgroundRefresh.swift`
- Modify: `src/HydroBar/HydroBariOS/HydroBariOSApp.swift`, `HydroBariOS/Info.plist`
- Test: `src/HydroBar/HydroBarTests/ReminderScheduleTests.swift` (tests ajoutés, aucun modifié)

**Interfaces:**
- Consumes: `ReminderSchedule.plan(_:format:)`, `catchUp()`.
- Produces: `ReminderSchedule.Input.maxPlanned: Int` (défaut `ReminderSchedule.maxPlanned`, soit 6) ; `HydrationManager.plannedReminderCount` (6 sur Mac, 24 sur iPhone) ; `enum BackgroundRefresh { static let identifier = "com.adxcool.HydroBar.refresh"; static func schedule() }`.

Pourquoi : sur Mac, le minuteur d'une minute reprogramme les rappels au fil de la journée ; six suffisent. Sur iPhone, l'app suspendue ne reprogramme rien : il faut programmer d'avance le reste de la journée (24 rappels au plus, sous la limite iOS de 64 notifications en attente), et rafraîchir en arrière-plan quand iOS le permet.

- [ ] **Step 1: Tests (qui échouent)**

Ajouter à la fin de `ReminderScheduleTests.swift` (l'aide `input(now:lastDrink:…)`, `at(_:)` et `ml` existent déjà dans le fichier) :

```swift
@Test func theMacKeepsPlanningSixRemindersByDefault() {
    // Rappels toutes les 30 min de 8 h à 22 h : bien plus de six possibles.
    let planned = ReminderSchedule.plan(input(now: at(8), lastDrink: at(8), interval: 30, lastCall: false), format: ml)
    #expect(planned.count == 6)
}

@Test func theIPhonePlansTheRestOfTheDayAhead() {
    var long = input(now: at(8), lastDrink: at(8), interval: 30, lastCall: false)
    long.maxPlanned = 24
    let planned = ReminderSchedule.plan(long, format: ml)
    #expect(planned.count == 24)
    #expect(planned.first?.date == at(8, 30))
}
```

Run: TEST_ONE `ReminderScheduleTests`. Expected: échec de compilation, `value of type 'ReminderSchedule.Input' has no member 'maxPlanned'`.

- [ ] **Step 2: Paramètre `maxPlanned`**

Dans `ReminderSchedule.Input`, ajouter en dernier champ :

```swift
        /// Nombre maximal de rappels ordinaires programmés d'un coup. Six sur
        /// Mac, où le minuteur reprogramme au fil de la journée ; davantage
        /// sur iPhone, où l'app suspendue ne reprogramme rien.
        var maxPlanned: Int = ReminderSchedule.maxPlanned
```

et dans `plan(_:format:)` : `ReminderPlanner.upcoming(input.context, limit: input.maxPlanned)`. Si `Input` a un `init` explicite, lui ajouter le paramètre avec la même valeur par défaut (les appels existants ne changent pas).

Run: TEST_ONE `ReminderScheduleTests`. Expected: tous verts (anciens et nouveaux).

- [ ] **Step 3: Nombre de rappels selon la plateforme**

Dans `HydrationManager+Notifications.swift` :

```swift
    /// Rappels ordinaires programmés d'un coup (voir ReminderSchedule.Input).
    #if os(macOS)
    static let plannedReminderCount = ReminderSchedule.maxPlanned
    #else
    static let plannedReminderCount = 24
    #endif
```

et dans `scheduleNotifications()`, passer `maxPlanned: Self.plannedReminderCount` à `ReminderSchedule.Input(...)` (sur Mac, la valeur est 6 : comportement inchangé).

- [ ] **Step 4: Rafraîchissement en arrière-plan**

`HydroBariOS/BackgroundRefresh.swift` :

```swift
//
//  BackgroundRefresh.swift
//  HydroBariOS
//
//  Quand iOS réveille l'app en arrière-plan : prises ajoutées depuis un
//  widget, changement de jour, rappels reprogrammés. iOS décide du moment ;
//  on ne promet rien de plus précis.
//

import BackgroundTasks

enum BackgroundRefresh {
    static let identifier = "com.adxcool.HydroBar.refresh"

    /// Demande le prochain réveil, au plus tôt dans deux heures.
    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 2 * 3600)
        try? BGTaskScheduler.shared.submit(request)
    }
}
```

Dans `HydroBariOSApp` :

```swift
        WindowGroup {
            RootView(manager: .shared)
        }
        .backgroundTask(.appRefresh(BackgroundRefresh.identifier)) {
            await MainActor.run {
                HydrationManager.shared.catchUp()
                HydrationManager.shared.flushPendingWrites()
            }
            BackgroundRefresh.schedule()
        }
```

et dans `RootView`, au passage en `.background` : `BackgroundRefresh.schedule()` après `flushPendingWrites()`. `HydroBariOS/Info.plist` reçoit :

```xml
	<key>BGTaskSchedulerPermittedIdentifiers</key>
	<array>
		<string>com.adxcool.HydroBar.refresh</string>
	</array>
	<key>UIBackgroundModes</key>
	<array>
		<string>fetch</string>
	</array>
```

- [ ] **Step 5: Vérifier les notifications dans le simulateur**

Run: BUILD_IOS, installer, puis envoyer une notification de test avec la catégorie des rappels pour vérifier que l'app la reçoit sans planter :

```bash
cat > build/push.apns <<'EOF'
{"Simulator Target Bundle":"com.adxcool.HydroBar","aps":{"alert":{"title":"HydroBar","body":"Test"},"category":"HYDRATION_REMINDER"}}
EOF
xcrun simctl push "$DEV" com.adxcool.HydroBar build/push.apns
```

(lire l'identifiant réel de la catégorie dans `NotificationID` / `reminderCategory` et l'utiliser). Expected: commande sans erreur ; capture d'écran montrant la bannière.

- [ ] **Step 6: Vérifier le Mac et commiter**

Run: GUARDS, TEST, COUNT (206 = 204 + 2), BUILD_APPSTORE, LINT.

```bash
git add -A src/HydroBar
git commit -m "iPhone : rappels programmés pour la journée, rafraîchis en arrière-plan

ReminderSchedule accepte un nombre maximal de rappels (6 par défaut,
inchangé sur Mac). L'iPhone en programme 24 et demande un réveil en
arrière-plan pour appliquer les prises des widgets et reprogrammer."
```

---

### Task 8: Widgets iPhone et commande du Centre de contrôle

**Files:**
- Modify: `src/HydroBar/HydroBarWidget/HydroBarWidget.swift`, `HydroBarWidget/AddWaterControl.swift`
- Create: `src/HydroBar/HydroBarWidget/AccessoryWidgetViews.swift`, `src/HydroBar/HydroBariOSWidgetExtension.entitlements`
- Modify: `src/HydroBar/HydroBar.xcodeproj/project.pbxproj`

**Interfaces:**
- Consumes: `HydrationEntry`, `HydrationSnapshot` (`currentMl`, `targetMl`, `unit`, `progress`, `rawProgress`), `AppUnit.format(ml:)`, `AddWaterIntent`, `AppGroupStore`.
- Produces: cible `HydroBariOSWidgetExtension` intégrée à `HydroBariOS`.

- [ ] **Step 1: Familles d'écran verrouillé (iOS seulement)**

`HydroBarWidget/AccessoryWidgetViews.swift` :

```swift
//
//  AccessoryWidgetViews.swift
//  HydroBarWidget
//
//  Widgets de l'écran verrouillé de l'iPhone : circulaire (anneau),
//  rectangulaire (quantité et objectif), en ligne.
//

#if os(iOS)
import SwiftUI
import WidgetKit

struct AccessoryCircularView: View {
    let snapshot: HydrationSnapshot

    var body: some View {
        Gauge(value: snapshot.progress) {
            Image(systemName: "drop.fill")
        } currentValueLabel: {
            Text(verbatim: "\(Int((snapshot.rawProgress * 100).rounded()))%")
        }
        .gaugeStyle(.accessoryCircular)
        .widgetAccentable()
    }
}

struct AccessoryRectangularView: View {
    let snapshot: HydrationSnapshot

    var body: some View {
        let unit = AppUnit(rawValue: snapshot.unit) ?? .cl
        VStack(alignment: .leading, spacing: 2) {
            Label {
                Text(verbatim: unit.format(ml: snapshot.currentMl))
            } icon: {
                Image(systemName: "drop.fill")
            }
            .font(.headline)
            .widgetAccentable()
            Text(verbatim: "/ " + unit.format(ml: snapshot.targetMl))
                .font(.caption)
                .foregroundStyle(.secondary)
            Gauge(value: snapshot.progress) { EmptyView() }
                .gaugeStyle(.accessoryLinearCapacity)
        }
    }
}

struct AccessoryInlineView: View {
    let snapshot: HydrationSnapshot

    var body: some View {
        let unit = AppUnit(rawValue: snapshot.unit) ?? .cl
        Label {
            Text(verbatim: unit.format(ml: snapshot.currentMl) + " / " + unit.format(ml: snapshot.targetMl))
        } icon: {
            Image(systemName: "drop.fill")
        }
    }
}
#endif
```

Dans `HydroBarWidget.swift`, `HydroBarWidgetEntryView.body` (branche Mac inchangée) :

```swift
        switch family {
        case .systemSmall:
            SmallWidgetView(entry: entry)
        case .systemMedium:
            MediumWidgetView(entry: entry)
        #if os(iOS)
        case .accessoryCircular:
            AccessoryCircularView(snapshot: entry.snapshot)
        case .accessoryRectangular:
            AccessoryRectangularView(snapshot: entry.snapshot)
        case .accessoryInline:
            AccessoryInlineView(snapshot: entry.snapshot)
        #endif
        default:
            SmallWidgetView(entry: entry)
        }
```

et dans `HydroBarWidget.body` :

```swift
        #if os(iOS)
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
        #else
        .supportedFamilies([.systemSmall, .systemMedium])
        #endif
```

- [ ] **Step 2: Commande du Centre de contrôle sur iPhone**

`AddWaterControl.swift` : `@available(macOS 26.0, *)` devient `@available(macOS 26.0, iOS 18.0, *)`. `HydroBarWidgetBundle` : `if #available(macOS 26.0, *)` devient `if #available(macOS 26.0, iOS 18.0, *)`. Mettre à jour le commentaire d'en-tête (« macOS 26 et iOS 18 »).

- [ ] **Step 3: Cible `HydroBariOSWidgetExtension`**

`src/HydroBar/HydroBariOSWidgetExtension.entitlements` : même contenu que `HydroBariOS/HydroBariOS.entitlements`.

Dans `project.pbxproj`, sur le modèle de la cible `3CF5159F2F511B2100AD603E /* HydroBarWidgetExtension */` :

```
		7E2B00000000000000000001 /* HydroBariOSWidgetExtension */ = {
			isa = PBXNativeTarget;
			buildConfigurationList = 7E2B00000000000000000006 /* Build configuration list for PBXNativeTarget "HydroBariOSWidgetExtension" */;
			buildPhases = (
				7E2B00000000000000000003 /* Sources */,
				7E2B00000000000000000004 /* Frameworks */,
				7E2B00000000000000000005 /* Resources */,
			);
			buildRules = (
			);
			dependencies = (
			);
			fileSystemSynchronizedGroups = (
				3CF515A62F511B2100AD603E /* HydroBarWidget */,
			);
			name = HydroBariOSWidgetExtension;
			packageProductDependencies = (
			);
			productName = HydroBariOSWidgetExtension;
			productReference = 7E2B00000000000000000002 /* HydroBariOSWidgetExtension.appex */;
			productType = "com.apple.product-type.app-extension";
		};
```

avec :
- `7E2B00000000000000000002` : `PBXFileReference`, `explicitFileType = "wrapper.app-extension"`, `path = HydroBariOSWidgetExtension.appex`, `sourceTree = BUILT_PRODUCTS_DIR`, ajouté au groupe `Products` ;
- `7E2B00000000000000000003` (Sources) contenant un nouveau `PBXBuildFile` `7E2B00000000000000000020 /* AppGroupStore.swift in Sources */` avec `fileRef = 7E1A000200000001` (la référence existante de `HydroBarCore/AppGroupStore.swift`) ;
- `7E2B00000000000000000004` (Frameworks) et `7E2B00000000000000000005` (Resources) vides ;
- une exception `7E2B00000000000000000010 /* Exceptions for "HydroBarWidget" folder in "HydroBariOSWidgetExtension" target */` (`membershipExceptions = (Info.plist,)`, `target = 7E2B00000000000000000001`), ajoutée à la liste `exceptions` du groupe `3CF515A62F511B2100AD603E /* HydroBarWidget */` ;
- configurations Debug `7E2B00000000000000000007` et Release `7E2B00000000000000000008`, liste `7E2B00000000000000000006` :

```
				CODE_SIGN_ENTITLEMENTS = HydroBariOSWidgetExtension.entitlements;
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_TEAM = <valeur de la cible Mac>;
				GENERATE_INFOPLIST_FILE = YES;
				INFOPLIST_FILE = HydroBarWidget/Info.plist;
				INFOPLIST_KEY_CFBundleDisplayName = HydroBar;
				INFOPLIST_KEY_NSHumanReadableCopyright = <même valeur que la cible Mac>;
				IPHONEOS_DEPLOYMENT_TARGET = 18.0;
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/Frameworks",
					"@executable_path/../../Frameworks",
				);
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = com.adxcool.HydroBar.HydroBarWidget;
				PRODUCT_NAME = "$(TARGET_NAME)";
				SDKROOT = iphoneos;
				SKIP_INSTALL = YES;
				SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
				SUPPORTS_MACCATALYST = NO;
				SWIFT_APPROACHABLE_CONCURRENCY = YES;
				SWIFT_EMIT_LOC_STRINGS = YES;
				SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY = YES;
				SWIFT_VERSION = 5.0;
				TARGETED_DEVICE_FAMILY = 1;
				ASSETCATALOG_COMPILER_WIDGET_BACKGROUND_COLOR_NAME = WidgetBackground;
```

Intégration dans l'app (sur le modèle de `3CF515B72F511B2400AD603E /* Embed Foundation Extensions */` et de la dépendance Mac) :
- `PBXContainerItemProxy` `7E2B00000000000000000030` (`containerPortal` = l'objet projet, `proxyType = 1`, `remoteGlobalIDString = 7E2B00000000000000000001`, `remoteInfo = HydroBariOSWidgetExtension`) ;
- `PBXTargetDependency` `7E2B00000000000000000031` (`target = 7E2B00000000000000000001`, `targetProxy = 7E2B00000000000000000030`), ajoutée aux `dependencies` de `7E2A00000000000000000001 /* HydroBariOS */` ;
- `PBXBuildFile` `7E2B00000000000000000032 /* HydroBariOSWidgetExtension.appex in Embed Foundation Extensions */` (`fileRef = 7E2B00000000000000000002`, `settings = {ATTRIBUTES = (RemoveHeadersOnCopy, ); }`) ;
- `PBXCopyFilesBuildPhase` `7E2B00000000000000000033 /* Embed Foundation Extensions */` (`dstSubfolderSpec = 13`, `dstPath = ""`, `files = (7E2B00000000000000000032,)`), ajoutée en dernière phase de `HydroBariOS` ;
- la cible dans `targets` du projet et dans `TargetAttributes`.

- [ ] **Step 4: Vérifier**

Run: BUILD_IOS. Expected: `** BUILD SUCCEEDED **`, et `ls build/dd-ios/Build/Products/Debug-iphonesimulator/HydroBar.app/PlugIns/` liste `HydroBariOSWidgetExtension.appex`. Puis BUILD_APPSTORE et `ls build/dd-appstore/Build/Products/Release/HydroBar.app/Contents/PlugIns/` (le widget Mac est toujours là), TEST, COUNT (206), GUARDS, LINT.

- [ ] **Step 5: Commiter**

```bash
git add -A src/HydroBar
git commit -m "iPhone : widgets d'accueil et d'écran verrouillé, Centre de contrôle

Le widget iOS compile le dossier du widget Mac : petit et moyen avec
presets interactifs, et sur iPhone seulement les formats circulaire,
rectangulaire et en ligne. La commande du Centre de contrôle ajoute
le premier preset (iOS 18)."
```

---

### Task 9: Traductions, documentation, préparation TestFlight

**Files:**
- Modify: `src/HydroBar/HydroBarShared/Localizable.xcstrings`, `src/HydroBar/HydroBarWidget/Localizable.xcstrings`
- Create: `docs/TESTFLIGHT_IOS.md`
- Modify: `docs/README.md`, `docs/ROADMAP_FONCTIONNALITES.md`, `docs/superpowers/specs/2026-12-13-hydrobar-ios-design.md` (§ 2 : `HydroBarShared`, widget iOS partageant `HydroBarWidget/`, écarts de la phase 1)

- [ ] **Step 1: Repérer les chaînes à traduire**

Ouvrir le projet n'étant pas possible ici, faire extraire les chaînes par une compilation iOS **et** Mac avec `SWIFT_EMIT_LOC_STRINGS=YES` (déjà réglé), puis lister les clés du catalogue qui n'ont pas les 8 traductions :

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

Si les nouvelles chaînes (Tasks 4–7) n'apparaissent pas dans le catalogue faute d'extraction hors Xcode, les ajouter à la main : une entrée par clé, avec `"comment"` identique à celui du code, `"extractionState" : "manual"` et les 8 traductions.

- [ ] **Step 2: Traduire**

Pour chaque clé manquante, écrire les traductions dans les 8 langues, au ton des traductions existantes (relire 5 entrées voisines par langue avant d'écrire). Écrire le JSON avec `json.dump(data, f, ensure_ascii=False, indent=2, separators=(",", " : "))` pour rester proche du format d'Xcode ; vérifier ensuite que `git diff --stat` ne réécrit pas tout le fichier (si oui, ne garder que les ajouts). Relancer le script du Step 1 : Expected: aucune sortie. Même chose pour le catalogue du widget (`AccessoryWidgetViews` n'ajoute que du texte `verbatim` ; vérifier).

- [ ] **Step 3: Documentation**

`docs/TESTFLIGHT_IOS.md` : étapes manuelles pour Antoine, dans l'ordre :
1. App Store Connect › l'app HydroBar › ajouter la plateforme **iOS** à la fiche existante (achat universel, même bundle `com.adxcool.HydroBar`).
2. developer.apple.com › Identifiers : vérifier que `com.adxcool.HydroBar` et `com.adxcool.HydroBar.HydroBarWidget` ont la capacité App Groups avec `group.com.adxcool.HydroBar` (Xcode le fait en signature automatique).
3. Remplacer l'icône provisoire `HydroBariOS/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` par l'icône iPhone définitive (1024 × 1024, sans transparence).
4. Xcode : schéma **HydroBariOS**, destination « Any iOS Device », Product › Archive, puis Distribute App › App Store Connect › Upload.
5. App Store Connect › TestFlight : ajouter le build au groupe interne ; répondre au questionnaire de conformité (pas de chiffrement non exempté).
6. Fermeture d'App Store Connect pendant les fêtes (≈ 23–27 décembre) : envoyer le build avant.
7. Vérifications sur un vrai iPhone : notifications et leurs actions (dont « Autre quantité »), widgets d'accueil et d'écran verrouillé, commande du Centre de contrôle, prise ajoutée depuis un widget puis app rouverte, accueil au premier lancement, export et restauration.

Mettre à jour `docs/README.md` (lien vers `TESTFLIGHT_IOS.md`, état de la phase 1), `docs/ROADMAP_FONCTIONNALITES.md` (iPhone : phase 1 livrée en local) et la spec § 2 (arborescence : `HydroBarShared/`, pas de `HydroBariOSWidget/` ; renvoi vers les écarts du présent plan).

- [ ] **Step 4: Vérification finale et commit**

Run: GUARDS, TEST, COUNT (206), BUILD_APPSTORE (et `strings … | grep -c api.github.com` = 0 sur le binaire App Store, comme la CI), BUILD_IOS, SMOKE_IOS, LINT.

```bash
git add -A src/HydroBar docs
git commit -m "iPhone : traductions des nouvelles chaînes, guide TestFlight

Les chaînes de l'app iPhone en 9 langues. Étapes manuelles pour
l'envoi en TestFlight interne. Spec et feuille de route à jour."
```
