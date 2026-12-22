# Apple Watch — plan de réalisation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development. Steps use checkbox (`- [ ]`) syntax.

**Goal :** une app Apple Watch qui note une prise d'un tap et affiche la progression, reliée à l'iPhone.

**Architecture :** la montre garde `WatchState` (reçu) et `WatchOutbox` (à envoyer) ; toute la logique est pure, dans HydroBarCore, testée sur Mac. Deux ponts WatchConnectivity minces, un par appareil. L'iPhone applique les ajouts par la file `PendingDrinkQueue` des widgets.

**Tech stack :** SwiftUI, WatchConnectivity, WidgetKit, App Intents, watchOS 11, Swift Testing.

Spec : `docs/superpowers/specs/2026-12-23-apple-watch-design.md`.

## Global Constraints

- Dossier `/Users/antoinedx/orca/workspaces/HydroBar/watch`, branche `aedhx/watch` ; `test "$(git branch --show-current)" = "aedhx/watch"` avant chaque commit. Pas de push. Jamais de `git stash` nu.
- HydroBarCore n'importe que Foundation, Combine, UserNotifications, os. WatchConnectivity seulement dans HydroBariOS et HydroBarWatch. L'app de la montre compile HydroBarCore, HydroBarBrand et HydroBarWatch ; jamais HydroBarShared ni HydroBarSync.
- `project.pbxproj` ne change que dans la Task 3. Dossiers synchronisés : un fichier créé rejoint ses cibles.
- Identifiants : `com.adxcool.HydroBar.watchkitapp`, `com.adxcool.HydroBar.watchkitapp.widget`. App Group `group.com.adxcool.HydroBar`. `WATCHOS_DEPLOYMENT_TARGET = 11.0`.
- Chaque chaîne visible en 9 langues (en, de, es, fr, it, ja, nl, pt, zh-Hans), clé en anglais, vouvoiement en français, U+202F avant `;` `:` `?` `!` `%`, apostrophe droite.
- Fichier 600 lignes, type 400, ligne 160. `HydrationManager.swift` et `IntakeLog.swift` sont au plafond : ne rien y ajouter.
- La montre ne programme aucune notification.
- Ne jamais afficher `DEVELOPMENT_TEAM`. Ne pas committer `.superpowers/` ni `build/`. Ne jamais lancer l'app Mac Debug. Aucun simulateur à démarrer, aucun runtime à télécharger.
- Commits terminés par `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>` (ou le nom du modèle qui committe).

---

### Task 1: Une prise en attente garde son identifiant (Core)

**Files:** Modify `HydroBarCore/AppGroupStore.swift` (`PendingDrink`, `PendingDrinkQueue`), `HydroBarCore/HydrationStore.swift` (`addPending`). Test : `HydroBarTests/PendingDrinkIdentityTests.swift` (nouveau).

**Interfaces — Produces :**
- `PendingDrink.id: UUID?`, **hors** `storedValue` : l'identifiant est le suffixe de la clé (`widget_pending_drink.<UUID>`), relu par `waiting` et `consume`. Paramètre `id: UUID? = nil` ajouté en dernier à `init(date:amountMl:drinkID:bottle:bottleCapacityMl:)`.
- `PendingDrinkQueue.enqueue(_:)` : la clé prend `drink.id ?? UUID()`. `PendingDrinkQueue.remove(id: UUID) -> Bool`.
- `HydrationStore.addPending` : la prise créée porte `drink.id` s'il existe ; renvoie `nil`, sans rien changer, si le journal contient déjà cet identifiant ou l'a dans `deletedIDs`.

Règles :
- Une clé dont le suffixe n'est pas un UUID donne `id == nil` et s'applique comme avant.
- `PendingDrink` reste `Equatable` ; les comparaisons des tests existants ne doivent pas dépendre d'un identifiant aléatoire : si des tests existants comparent des `PendingDrink` relus de la file, compare `date`, `amountMl`, `drinkID` dans ces tests plutôt que d'exclure `id` de l'égalité.

- [ ] Tests d'abord : l'identifiant fait l'aller-retour par la file ; enfiler deux fois le même identifiant ne laisse qu'une prise ; `remove(id:)` retire et répond vrai, puis faux ; la prise du journal porte l'identifiant ; appliquer deux fois ne compte qu'une fois ; une prise supprimée ne revient pas ; une clé ancienne sans UUID valide s'applique ; un niveau de gourde garde son identifiant.
- [ ] Échec constaté, code, vert, `vert`, commit « Prises en attente : l'identifiant du tap devient celui de la prise ».

### Task 2: Messages, file et état affiché (Core)

**Files:** Create `HydroBarCore/WatchLink.swift` (messages), `HydroBarCore/WatchLedger.swift` (état de la montre), `HydroBarCore/WatchInbox.swift` (application par l'iPhone). Test : `HydroBarTests/WatchLedgerTests.swift`, `HydroBarTests/WatchInboxTests.swift`.

**Interfaces — Produces :**

```swift
struct WatchDrink: Codable, Equatable, Identifiable {
    let id: UUID
    let date: Date
    let ml: Double
    /// Part comptée dans le total (eau : `ml`).
    let countedMl: Double
    let drinkID: String
    let name: String      // vide pour l'eau : la montre écrit « Eau » dans sa langue
    let symbol: String
    let tintHex: UInt32
}

struct WatchState: Codable {
    static let currentVersion = 1
    let version: Int
    let sentAt: Date
    let snapshot: HydrationSnapshot
    let drinks: [WatchDrink]          // prises du jour, la plus récente d'abord
    let acknowledged: [UUID]          // 200 derniers gestes reçus au plus
}

enum WatchCommand: Codable, Equatable, Identifiable {
    case add(id: UUID, date: Date, ml: Double, drinkID: String?)
    case remove(id: UUID, drink: UUID)
    var id: UUID { get }
}

struct WatchOutbox: Codable, Equatable { var commands: [WatchCommand] }

/// Dictionnaire de WatchConnectivity : une seule clé, du JSON.
enum WatchPayload {
    static func encode(_ state: WatchState) -> [String: Any]
    static func encode(_ outbox: WatchOutbox) -> [String: Any]
    static func state(from: [String: Any]) -> WatchState?      // nil : illisible, ou version > currentVersion
    static func outbox(from: [String: Any]) -> WatchOutbox?
}

/// Ce que la montre sait : pur, Codable, enregistré par l'app de la montre.
struct WatchLedger: Codable {
    private(set) var state: WatchState?
    private(set) var outbox: WatchOutbox
    mutating func receive(_ state: WatchState)                 // ignore un état plus ancien que le courant ; retire de la file ce qui est confirmé
    mutating func add(ml: Double, drinkID: String?, now: Date) -> UUID?    // nil sans état, ou volume refusé (0 < ml <= HydrationSnapshot.maxTapMl)
    mutating func remove(drink: UUID)                          // sans effet si inconnue ou déjà retirée
    func snapshot(at: Date, calendar: Calendar) -> HydrationSnapshot?
    func drinks(at: Date, calendar: Calendar) -> [WatchDrink]  // jour de `at`, gestes en file compris, la plus récente d'abord
    func isWaiting(_ drink: UUID) -> Bool
}

/// Côté iPhone : quoi faire de la file reçue. Pur.
enum WatchInbox {
    struct Plan: Equatable { var adds: [PendingDrink]; var removes: [UUID]; var acknowledged: [UUID] }
    /// `known` : prises du journal ; `deleted` : prises supprimées.
    static func plan(_ outbox: WatchOutbox, known: Set<UUID>, deleted: Set<UUID>) -> Plan
    /// Les derniers gestes reçus, les plus récents à la fin, `limit` au plus.
    static func remember(_ new: [UUID], in old: [UUID], limit: Int = 200) -> [UUID]
}
```

Règles :
- `snapshot(at:)` part de `state.snapshot.asOf(at)`, ajoute par `HydrationSnapshot.adding` chaque ajout en file du jour de `at` absent de `state.drinks`, et retranche la part comptée des prises retirées encore présentes dans `state.drinks`. Le total ne descend jamais sous zéro ; la case du jour de `weekHistory` suit le total. Après un retrait, la série affichée reste celle de l'état reçu, jamais négative ni recalculée.
- Un ajout puis son retrait encore en file s'annulent à l'affichage, mais restent tous deux dans la file jusqu'à confirmation.
- Un état reçu la veille : à `at` = aujourd'hui, total 0, aucune prise d'hier ; les ajouts en file d'hier ne comptent pas aujourd'hui.
- `receive` : un état dont `sentAt` est antérieur au courant est ignoré, sauf ses confirmations, toujours prises. Un état daté de plus de 24 h dans le futur du courant est accepté (l'horloge de l'iPhone a été corrigée) ; ne compare jamais à l'horloge de la montre.
- `plan` : un ajout connu ou supprimé n'est pas rejoué mais il est confirmé ; un ajout suivi de son retrait dans la même file ne produit ni ajout ni retrait **si** la prise n'est pas dans `known`, et les deux sont confirmés ; un retrait d'une prise inconnue est confirmé sans effet ; ajout au volume invalide confirmé sans effet.

- [ ] Tests d'abord, un par règle ci-dessus, plus : aller-retour des messages ; version future refusée ; un envoi rejoué donne un plan vide d'effets ; ancien envoi [ajout] arrivé après [ajout, retrait] ne ressuscite rien.
- [ ] Échec constaté, code, vert, `vert`, commit « Montre : messages, file et état affiché ».

### Task 3: Cibles Xcode de la montre et coquille qui se construit

**Files:** Modify `HydroBar.xcodeproj/project.pbxproj`, `.github/workflows/*.yml` seulement si la construction iOS de la CI l'exige. Create : `HydroBarWatch/` (`HydroBarWatchApp.swift`, `Info.plist`, `HydroBarWatch.entitlements`, `Assets.xcassets` avec l'icône 1024 px reprise de celle de l'iPhone, `PrivacyInfo.xcprivacy`, `Localizable.xcstrings`), `HydroBarWatchWidget/` (`HydroBarWatchWidget.swift`, `Info.plist`, `PrivacyInfo.xcprivacy`, `Localizable.xcstrings`), `HydroBarWatchWidgetExtension.entitlements`, scheme partagé `HydroBarWatch`.

- App : `com.apple.product-type.application`, `SDKROOT = watchos`, `SUPPORTED_PLATFORMS = "watchos watchsimulator"`, `TARGETED_DEVICE_FAMILY = 4`, `INFOPLIST_KEY_WKApplication = YES`, `INFOPLIST_KEY_WKCompanionAppBundleIdentifier = com.adxcool.HydroBar`, `WKRunsIndependentlyOfCompanionApp` absent ou `NO`, dossiers HydroBarCore, HydroBarBrand, HydroBarWatch.
- Extension : dossiers HydroBarWatchWidget et HydroBarBrand, plus les fichiers seuls AppGroupStore, RingFill, RingTheme, WallpaperStyle, comme l'extension iPhone.
- `MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`, équipe et signature : comme l'iPhone (Apple exige les mêmes versions).
- iPhone : phase « Embed Watch Content » (`dstSubfolderSpec = 16`, `dstPath = "$(CONTENTS_FOLDER_PATH)/Watch"`) et dépendance.
- Identifiants d'objets au style du projet : préfixes `7E2C…` (app) et `7E2D…` (extension).

- [ ] Construire : `HydroBarWatch` (`generic/platform=watchOS Simulator` et `generic/platform=watchOS`), puis `HydroBariOS` ; vérifier que `HydroBar.app/Watch/` contient l'app et son `PlugIns/`, et que l'app Mac et les tests ne changent pas.
- [ ] `build/watch.sh` : `vert` gagne une ligne `WATCH`. Commit « Montre : cibles, icône et coquille ».

### Task 4: Pont de l'iPhone

**Files:** Create `HydroBariOS/WatchBridge.swift`, `HydroBarShared/HydrationManager+Watch.swift`. Modify `HydroBarShared/HydrationManager+Widget.swift`, `HydroBariOS/AppDelegate.swift`. Test : `HydroBarTests/WatchHostTests.swift`.

**Interfaces — Consumes :** Tasks 1 et 2. **Produces :**
- `Notification.Name.hydrationSnapshotWritten`, postée à la fin de `writeWidgetSnapshot()`.
- `HydrationManager.watchState(now:) -> WatchState?` (`nil` : journal illisible), `HydrationManager.applyWatchOutbox(_:) -> WatchState?` (`nil` : rien confirmé, la montre renverra).
- `WatchBridge.shared.activate()`, appelé dans `didFinishLaunching` **avant** tout retour, car l'app peut être lancée par la montre en arrière-plan.

Règles :
- `applyWatchOutbox` : `prepareForOutsideAction()`, puis plan ; ajouts mis en file puis `applyPendingWidgetDrinks()` ; retraits par `removeEvent(id:)`, ou retirés de la file s'ils y attendent ; gestes reçus gardés dans UserDefaults (`watch.acknowledged`) ; écriture immédiate (`flushPendingWrites()`), puis l'état.
- Journal en lecture seule (`isLogReadOnly`) : rien n'est confirmé.
- Envoi d'état : regrouper à 0,5 s ; ne rien envoyer si `isPaired` ou `isWatchAppInstalled` est faux ; une complication active et un pourcentage changé : `transferCurrentComplicationUserInfo` tant qu'il en reste.
- Rappels de la session sur une file à part : revenir au fil principal.

- [ ] Tests sur la partie pure et sur l'hôte de test existant (cherche comment `OutsideActionTests` et `SyncReceptionTests` montent un manager) ; `vert` ; commit « iPhone : reçoit la montre et lui répond ».

### Task 5: Pont de la montre

**Files:** Create `HydroBarWatch/WatchStore.swift` (`@MainActor ObservableObject`, détient `WatchLedger`, l'enregistre en JSON dans l'App Group, écrit `AppGroupStore.write(snapshot)` et recharge la complication), `HydroBarWatch/PhoneLink.swift` (WCSession), `HydroBarWatch/WatchAppDelegate.swift` (`WKApplicationDelegate`, tâches de fond `WKWatchConnectivityRefreshBackgroundTask`).

**Interfaces — Produces :** `WatchStore.shared` avec `snapshot(at:)`, `drinks(at:)`, `add(ml:drinkID:) -> UUID?`, `remove(_:)`, `isWaiting(_:)`, `hasState: Bool`.

Règles : l'enregistrement précède l'envoi ; joignable : `sendMessage` avec réponse `WatchState`, échec ou injoignable : annuler les transferts en attente puis `transferUserInfo` ; renvoyer la file au retour à l'écran, à l'activation et quand l'iPhone redevient joignable ; terminer chaque tâche de fond ; jamais de travail perdu à la mise en veille de l'app.

- [ ] La file est déjà testée (Task 2) ; ici, construire et relire. `vert`, commit « Montre : envoie ses prises, garde ce qui attend ».

### Task 6: Écran Aujourd'hui

**Files:** Create `HydroBarWatch/TodayWatchView.swift`, `HydroBarWatch/AddKey.swift`, `HydroBarCore/WatchAmounts.swift`. Test : `HydroBarTests/WatchAmountsTests.swift`.

**Interfaces — Produces :** `WatchAmounts.choices(snapshot:) -> [Double]`, `WatchAmounts.startIndex(snapshot:choices:) -> Int` (volume exact de la première touche).

Spec § 4.1. `digitalCrownRotation` par crans sur l'index, vibration système ; `.handGestureShortcut(.primaryAction)` ; `isLuminanceReduced` ; annulation 5 s ; vibration `.success` à l'ajout, `.notification` quand l'objectif est atteint par ce geste ; VoiceOver : la touche annonce quantité et boisson, réglable par balayage ; tailles du plus petit (40 mm) au plus grand (49 mm) sans rien couper, texte dynamique compris.

- [ ] Tests des quantités, `vert`, commit « Montre : écran Aujourd'hui ».

### Task 7: Boissons, journal, premier lancement

**Files:** Create `HydroBarWatch/DrinksWatchView.swift`, `HydroBarWatch/LogWatchView.swift`, `HydroBarWatch/WelcomeWatchView.swift` ; modify `HydroBarWatchApp.swift`, `TodayWatchView.swift`, catalogue.

Spec § 4.2, 4.3 et premier lancement. État vide du journal : « Rien de noté aujourd'hui. Touchez + pour commencer. »

- [ ] `vert`, contrôle des 9 langues, commit « Montre : boissons, journal et accueil ».

### Task 8: Complications

**Files:** `HydroBarWatchWidget/HydroBarWatchWidget.swift` et vues. Spec § 5. Sans état reçu : une goutte, jamais les chiffres d'exemple (`HydrationSnapshot.placeholder`), réservés à la galerie.

- [ ] `vert`, commit « Montre : complications ».

### Task 9: Siri et bouton Action

**Files:** Create `HydroBarWatch/WatchIntents.swift`, `HydroBarWatch/AppShortcuts.xcstrings`. Spec § 6. Sans état : l'intention répond « Ouvrez HydroBar sur votre iPhone pour commencer. »

- [ ] `vert`, commit « Montre : Siri et bouton Action ».

### Task 10: Recette et textes

**Files:** `docs/superpowers/recette-watch.md`, `PRIVACY.md` seulement si une phrase devient fausse. Recette pas à pas de la spec § 10, plus les étapes qu'Antoine doit faire dans le compte Apple.

- [ ] Commit « Montre : recette ».
