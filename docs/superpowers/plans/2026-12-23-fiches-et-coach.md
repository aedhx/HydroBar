# Fiches et coach : plan (lot A de la version 2)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** HydroBar explique ce qu'elle affirme, source à l'appui, et donne au plus un conseil à la fois, tiré des habitudes de la personne, sans IA et sans rien envoyer.

**Architecture:** trois modules purs dans HydroBarCore (`KnowledgeCard`, `Coach`, `HabitCue` + `Caffeine`), une extension du manager qui leur donne les données, puis les écrans. Le conseil entre dans l'arbitrage existant des plaques (`TodayPlates`). Trois réglages synchronisés s'ajoutent au registre.

**Tech Stack:** Swift, SwiftUI, Swift Testing hébergé dans l'app Mac.

**Spécification:** `docs/superpowers/specs/2026-12-22-coach-assistant-design.md`, partie A. Faits et garde-fous : `docs/research/2026-12-22-vision-360/sante.md`. La partie B (assistant) aura son propre plan et se servira des fiches.

## Précisions apportées à la spécification

- **Synchronisation** : un conseil refusé sur un appareil l'est sur l'autre. Le registre gagne `coachEnabled` (bool, allumé par défaut), `coachLog` (string, JSON) et `habitCue` (string, JSON) : 28 → 31 réglages.
- **Ignorer n'est pas refuser.** ✕ ou le balayage : refus. Le geste proposé : accepté. Dans les deux cas, ce conseil ne revient pas le même jour. Laissé à l'écran jusqu'à la fin de son créneau : rien n'est noté.
- **Trois refus de suite** d'un même conseil l'arrêtent ; un accepté remet le compte à zéro. Le réglage dit lesquels sont arrêtés et permet de les rallumer.
- **Quantité habituelle** : la quantité d'eau notée le plus souvent sur 28 jours parmi celles de 100 à 300 ml ; à égalité la plus récente ; sinon la plus petite touche d'eau, ramenée entre 100 et 300 ml ; sinon 250 ml.
- **« Rattraper » ne se dit jamais.** Le conseil « creux » ne parle ni de retard ni de quantité manquante.
- **Thé et infusions** partagent une boisson : la caféine d'un jour avec du thé s'écrit « jusqu'à environ 120 mg », sinon « environ 120 mg ».
- **Le rythme de la journée** a déjà sa carte (« Quand je bois ») : « Vos habitudes » n'ajoute que le déclic, juste après elle.
- **Après relecture du moteur (l'emporte sur les tableaux ci-dessous et sur la spécification A2–A3)** :
  - creux : rien si le créneau dépasse 6 h (saisie en une fois le soir, travail de nuit) ;
  - café : rien si la limite tombe avant midi, si un café date de moins d'une heure, si la caféine du jour + 80 mg dépasse 400 mg, ou si un défi limite le café (`Inputs.limitsCoffee`) ; attente de 7 jours aussi après « Compris » ;
  - jour faible : rien si une prise date de moins de 60 min ;
  - un refus fait taire tout le coach jusqu'au lendemain ; « Rallumer » lève aussi l'attente de 7 jours ;
  - le texte libre du déclic reste sur l'appareil (`habitCueText`, clé locale) : l'autre appareil n'affiche que l'heure ;
  - avant la Task 3, fusionner `aedhx/ios-integration` : « médical » n'y est plus synchronisé, `isMedical` se nourrit aussi de `goalSuggestionsOff`.
- **Mots-clés des fiches** : reportés au plan de l'assistant, seul à s'en servir.

## Global Constraints

- Worktree `/Users/antoinedx/orca/workspaces/HydroBar/coach`, branche `aedhx/coach`. Avant **chaque** commit : `test "$(git branch --show-current)" = "aedhx/coach"`. Pas de push. Jamais de `git stash` nu. Ne jamais se déplacer dans un autre checkout.
- Ne jamais éditer `project.pbxproj` : les dossiers sont synchronisés (`HydroBarUI`, `HydroBarShared`, `HydroBarCore` : Mac et iPhone ; `HydroBariOS` : iPhone seul ; `HydroBar` : Mac seul).
- HydroBarCore n'importe que Foundation, Combine, UserNotifications, os. TipKit seulement dans HydroBariOS.
- Au plus 300 ml proposés ; aucun conseil dans les deux dernières heures actives ; aucun avec la raison d'usage « médical » ; aucun tant qu'une note de sécurité est à l'écran ou que le journal est en lecture seule.
- Il faut 10 jours avec des prises datées parmi les 28 derniers jours complets. Les totaux repris de la v1 (`isAggregate`) ne comptent pas.
- Pas de promesse de santé. Une affirmation générale vient d'une fiche vérifiée sur la page de sa source. Interdits : « rattraper », « en retard », « il faut », toute maladie nommée, tout compte de jours manqués.
- Mac : jamais une nouvelle fenêtre ; le popover ou la fenêtre des réglages existante.
- Toute nouvelle chaîne est traduite dans les 9 langues (en, de, es, fr, it, ja, nl, pt, zh-Hans) : clé en anglais, vouvoiement en français, U+202F avant `;` `:` `?` `!` `%` et dans les guillemets, apostrophe droite. Passer par `src/scripts/add-strings.py`.
- SwiftLint : fichier 600, type 400, ligne 160. `HydroBariOS` n'est pas dans `included` : y tenir les mêmes limites à la main. `HydrationManager.swift` (597 lignes) et `IntakeLog.swift` (598) ne grossissent pas : passer par des extensions dans d'autres fichiers.
- Ne jamais lancer l'app Mac Debug : elle partage les données de l'app installée. Simulateur « HydroBar Shots » (UDID D2051930-9294-4937-9AC0-B0D2280F6423) uniquement ; n'en éteindre ni effacer aucun.
- Ne jamais afficher `DEVELOPMENT_TEAM`. Ne pas committer `.superpowers/`, `build/`, `src/marketing/node_modules/`.
- Test d'abord, vu échouer, puis le code. Commits terminés par : `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`

Commandes, depuis la racine du worktree : `. build/coach.sh`, puis `suite NomDeSuite` (une suite), `vert` (tout, avant chaque commit : `TEST 0`, `IOS 0`, `GARDES 0`, `LINT 0`, aucune ligne d'erreur), `compte` (nombre de tests réellement passés : le plus petit chiffre). Les tests hors d'un type ne sont pas pris par `suite`, qui répond pourtant SUCCEEDED : vérifier avec `compte`.

---

### Task 1: Les fiches « Comprendre »

**Files:**
- Create: `src/HydroBar/HydroBarCore/KnowledgeCard.swift` (identifiants, sources, ordre), `HydroBarCore/KnowledgeCard+Text.swift` (titres et réponses), `HydroBarUI/KnowledgeCardsView.swift` (liste et détail, partagés), `HydroBarTests/KnowledgeCardTests.swift`
- Modify: `HydroBariOS/SettingsSheet.swift` (ligne « Comprendre », section de Santé), `HydroBar/HydrationSettingsPage.swift` (même contenu, dépliant, dans la fenêtre des réglages), l'écran d'objectif des deux apps et de l'accueil là où l'objectif conseillé est montré (lien « D'où vient ce chiffre ? »), `HydroBarShared/Localizable.xcstrings`
- Create: `docs/research/2026-12-22-vision-360/fiches-sources.md` (pour chaque fiche : la phrase exacte lue sur la page de la source, l'adresse, la date de lecture)

**Interfaces — Produces:**

```swift
struct KnowledgeCard: Identifiable, Equatable {
    enum ID: String, CaseIterable {
        case needs, pregnancy, foodShare, coffeeTea, caffeineLimit, coffeeSleep, sugaryDrinks, alcohol, milk
        case sparkling, sport, heat, tooMuch, noCatchUp, beforeBed, thirst, urine, weight, skinDetox
        case headacheFocus, habitTime, goalMethod, drinkShare
    }
    struct Source: Equatable { let organisation: String; let year: Int?; let url: URL }
    let id: ID
    /// Vide pour `goalMethod` et `drinkShare` : la source est l'app elle-même.
    let sources: [Source]
    var title: String { get }
    var answer: String { get }
    static let all: [KnowledgeCard]
    static func card(_ id: ID) -> KnowledgeCard?
}
```

Règles des textes : une question courte en titre, deux phrases au plus en réponse, la limite de la preuve dite quand elle est faible (« Un seul essai », « On ne sait pas »). Ne rien écrire qui figure dans « Never say » de `sante.md`. Pour `urine` : dire que ce repère ne vaut pas après 65 ans. Pour `needs` et `pregnancy` : dire que ces totaux comprennent l'eau des aliments. Pour `goalMethod` et `drinkShare` : décrire ce que font `GoalSuggestion.swift`, `GoalPlanning.swift` et `DrinkCatalog` aujourd'hui, lu dans le code. En bas de l'écran : « Ces fiches informent. Elles ne remplacent pas un avis médical. »

- [ ] **Étape 1.** Ouvrir la page de chaque source. Noter la phrase lue dans `fiches-sources.md`. Une source illisible ou qui ne dit pas ce que `sante.md` rapporte : chercher une autre source officielle ; sinon retirer le cas de `ID` et le dire dans le rapport.
- [ ] **Étape 2.** Écrire les tests, les voir échouer : `all` contient chaque `ID` une fois, dans l'ordre de `ID.allCases` ; toute fiche sauf `goalMethod` et `drinkShare` a au moins une source en https ; dans chacune des 9 langues (même procédé que `LocalizationCatalogTests`), titre et réponse existent, la réponse tient en 260 caractères et ne contient aucun mot interdit (liste par langue dans le test, au moins « rattraper », « catch up », « detox » hors de la fiche `skinDetox`).
- [ ] **Étape 3.** Écrire le code et les textes, tests au vert.
- [ ] **Étape 4.** Écrans. iPhone : dans le style des autres formulaires de réglages, une ligne par fiche, réponse et source dépliées au toucher, lien vers la source. Mac : même liste dans la page Hydratation, repliée par défaut. « D'où vient ce chiffre ? » ouvre la fiche `goalMethod`. VoiceOver lit titre, réponse, source ; tailles de texte d'accessibilité sans coupure.
- [ ] **Étape 5.** Captures de l'écran iPhone au simulateur dédié, en français et en allemand, taille normale et AX3 ; les regarder. `vert`, `compte`, commit « Fiches « Comprendre » : … réponses sourcées, iPhone et Mac ».

### Task 2: Le moteur du coach

**Files:**
- Create: `HydroBarCore/Coach.swift`, `HydroBarCore/CoachLog.swift`, `HydroBarCore/Caffeine.swift`, `HydroBarCore/HabitCue.swift`
- Modify: `HydroBarCore/SyncedSettings.swift` (registre 31, `directKeys`), `HydroBarTests/SyncedSettingsTests.swift` (28 → 31)
- Test: `HydroBarTests/CoachTests.swift`, `CoachLogTests.swift`, `CaffeineTests.swift`, `HabitCueTests.swift`

**Interfaces — Consumes:** `IntakeEvent` (`date`, `hydratedMl`, `amountMl`, `drinkID`, `isAggregate`), `HydrationStats.hourlyAverages`, `HydrationStats.quietestStretch`, `ActiveWindow`, `DrinkCatalog.traits(of:custom:)`, `IntakeLog.dayKey(for:calendar:)`, `QuickPreset`.

**Interfaces — Produces:**

```swift
enum CoachAdviceKind: String, CaseIterable, Codable { case dip, coffee, weakDay }   // l'ordre est la priorité

struct CoachAdvice: Equatable {
    enum Detail: Equatable {
        case dip(startHour: Int, endHour: Int)
        case coffee
        case weakDay(weekday: Int)          // 1 = dimanche, comme Calendar
    }
    let detail: Detail
    /// Quantité à noter d'un geste ; `nil` pour le café (« Compris »).
    let amountMl: Double?
    var kind: CoachAdviceKind { get }
}

enum Coach {
    static let historyDays = 28, minimumTrackedDays = 10, maxAmountMl = 300.0
    struct Inputs {
        let now: Date
        let window: ActiveWindow
        let startHour: Int
        let endHour: Int
        /// Prises non supprimées des 28 derniers jours complets et d'aujourd'hui.
        let events: [IntakeEvent]
        let customDrinks: [DrinkKind]
        let presets: [QuickPreset]
        let currentMl: Double
        let goalMl: Double
        let isEnabled: Bool
        let isMedical: Bool
        let isReadOnly: Bool
        let log: CoachLog
        let calendar: Calendar
    }
    static func advice(_ inputs: Inputs) -> CoachAdvice?
    static func usualAmountMl(events: [IntakeEvent], presets: [QuickPreset]) -> Double
}

struct CoachLog: Codable, Equatable {
    static let key = "coachLog"
    static func decode(_ raw: String) -> CoachLog                 // illisible : journal vide
    func encoded() -> String                                      // clés triées
    mutating func noteAccepted(_ kind: CoachAdviceKind, day: String)
    mutating func noteDismissed(_ kind: CoachAdviceKind, day: String)
    mutating func resume(_ kind: CoachAdviceKind)
    func isStopped(_ kind: CoachAdviceKind) -> Bool               // trois refus de suite
    func allows(_ kind: CoachAdviceKind, on date: Date, calendar: Calendar) -> Bool
}

enum Caffeine {
    static let adultReferenceMg = 400.0
    struct DayEstimate: Equatable { let mg: Double; let includesTea: Bool }
    static func milligrams(drinkID: String?, amountMl: Double, custom: [DrinkKind]) -> Double
    /// `nil` sans boisson caféinée. Arrondi à la dizaine.
    static func estimate(events: [IntakeEvent], custom: [DrinkKind]) -> DayEstimate?
}

struct HabitCue: Codable, Equatable {
    static let key = "habitCue", maxTextLength = 60, toleranceMinutes = 60, shownDays = 7
    enum Moment: String, CaseIterable, Codable {
        case wakeUp, breakfast, arriveWork, afterLunch, coffeeBreak, beforeMeeting, backHome, dinner, brushTeeth, afterSport, custom
    }
    var moment: Moment
    var text: String?          // seulement `custom`
    var minuteOfDay: Int       // 0..<1440, heure murale
    var startDay: String       // yyyy-MM-dd
    struct Progress: Equatable { let kept: Int; let of: Int }
    func isKept(on day: Date, events: [IntakeEvent], calendar: Calendar) -> Bool
    /// Sept derniers jours au plus, depuis `startDay`. Aujourd'hui compte dès qu'il est tenu, sinon seulement une fois l'heure et la tolérance passées.
    func progress(now: Date, events: [IntakeEvent], calendar: Calendar) -> Progress
    static func decode(_ raw: String) -> HabitCue?
    func encoded() -> String
}
```

Règles exactes :

| Conseil | Conditions, toutes requises |
|---|---|
| `dip` | `quietestStretch` sur les moyennes horaires des 28 jours complets donne un créneau d'au moins 2 h ; maintenant est entre 15 min avant son début et 30 min avant sa fin ; aucune prise depuis 60 min ; objectif non atteint |
| `coffee` | la limite est la fin des heures actives moins 8 h ; maintenant est dans l'heure qui la précède ; au moins 3 des 14 derniers jours complets ont un café (boisson `coffee` ou perso caféinée ; le thé ne compte pas) noté après cette limite |
| `weakDay` | maintenant est entre le début des heures actives et midi ; la moyenne de ce jour de semaine (4 occurrences avec prises) est ≤ 70 % de la moyenne des autres jours suivis ; objectif non atteint |

Communes : coach allumé, pas « médical », pas en lecture seule, au moins 10 jours suivis, maintenant dans les heures actives et avant leurs deux dernières heures, `log.allows(kind)`. `allows` : pas arrêté, pas déjà accepté ni refusé ce jour, dernier refus vieux d'au moins 7 jours. Une prise à venir (horloge en avance) est ignorée. Heures murales partout : 8 h reste 8 h un jour de changement d'heure.

`milligrams` : café et perso caféinée, 80 mg jusqu'à 80 ml puis `max(80, 0,45 × ml)` ; thé `0,22 × ml` ; 0 sinon ou si la quantité est ≤ 0.

- [ ] **Étape 1.** Tests du moteur, vus échouer. Pour chaque conseil : le cas qui le donne, puis chaque condition cassée une par une (bornes exactes comprises : 15 min avant, 30 min avant la fin, 60 min pile, 70 % pile, 10 jours et 9 jours, 7 jours après un refus). Priorité creux, café, jour faible. « Médical », éteint, lecture seule, deux dernières heures : rien. Changement d'heure d'octobre et de mars (Europe/Paris). Calendrier bouddhiste : mêmes réponses. Une prise de la v1 ne compte pas. Aucune quantité proposée hors de 100–300 ml.
- [ ] **Étape 2.** `CoachLog`, `Caffeine`, `HabitCue` : tests puis code. Un JSON d'une version plus récente (conseil inconnu, champ en plus) se lit sans perdre le reste. Texte libre rogné, vide refusé.
- [ ] **Étape 3.** Registre à 31. Test : `coachLog`, `coachEnabled`, `habitCue` voyagent et reviennent identiques ; une valeur illisible reçue ne fait pas tomber l'app.
- [ ] **Étape 4.** `vert`, `compte`, commit « Moteur du coach : creux, café, jour faible ; déclic et caféine ».

### Task 3: Le manager et l'iPhone

**Files:**
- Create: `HydroBarShared/HydrationManager+Coach.swift`, `HydroBarUI/CoachText.swift`, `HydroBarUI/HabitCueCard.swift`, `HydroBarUI/HabitCueEditor.swift`, `HydroBariOS/CoachPlate.swift`, `HydroBariOS/CoachSettingsForm.swift`
- Modify: `HydroBarCore/TodayPlates.swift` (cas `coach` après `goalBonus`), `HydroBariOS/TodayView+Pane.swift` ou un nouveau `TodayView+Coach.swift`, `HydroBariOS/SettingsSheet.swift`, `HydroBariOS/TodayLogSheet.swift` (ligne de caféine), `HydroBarUI/StatisticsView.swift` (section « Vos habitudes », iPhone d'abord), `Localizable.xcstrings`
- Test: `HydroBarTests/TodayPlatesTests.swift`, `CoachManagerTests.swift`, `CoachTextTests.swift`

**Interfaces — Consumes:** Task 2. **Produces:**

```swift
extension HydrationManager {
    var coachEnabled: Bool { get }                 // absent = allumé
    func setCoachEnabled(_ on: Bool)
    func coachAdvice(now: Date = Date()) -> CoachAdvice?
    /// Note la quantité proposée (eau) et l'acceptation. Rend la prise pour la plaque « Annuler ».
    @discardableResult func acceptCoachAdvice(_ advice: CoachAdvice, now: Date = Date()) -> IntakeEvent?
    func dismissCoachAdvice(_ advice: CoachAdvice, now: Date = Date())
    var stoppedCoachKinds: [CoachAdviceKind] { get }
    func resumeCoach(_ kind: CoachAdviceKind)
    var habitCue: HabitCue? { get }
    func setHabitCue(_ cue: HabitCue?)
    var todayCaffeine: Caffeine.DayEstimate? { get }
}
enum CoachText {
    static func title(_ advice: CoachAdvice) -> String
    static func message(_ advice: CoachAdvice, calendar: Calendar, locale: Locale) -> String
    static func action(_ advice: CoachAdvice, format: (Double) -> String) -> String   // « Boire 25 cl » ou « Compris »
    static func caffeine(_ estimate: Caffeine.DayEstimate) -> String
    static func cueSentence(_ cue: HabitCue) -> String                                // « Quand je me lève, je bois un verre. »
    static func cueProgress(_ progress: HabitCue.Progress) -> String                  // « 4 jours sur 5 »
}
```

Textes français (les autres langues disent la même chose, naturellement) :
- creux : « Votre creux, c'est 14:00 – 17:00. Un verre maintenant, et la soirée sera tranquille. »
- jour faible : « Le mercredi, vous buvez souvent moins. Commencer tôt aide. »
- café : « Un café vous tente ? C'est le bon moment : plus tard, il peut gêner le sommeil. »
- caféine : « Environ 270 mg de caféine · repère 400 mg » ; avec du thé : « Jusqu'à environ 270 mg de caféine · repère 400 mg ».

- [ ] **Étape 1.** Tests : ordre des plaques ; accepter un creux ajoute une seule prise d'eau, de la quantité annoncée, et le conseil ne revient pas le jour même ; refuser n'ajoute rien ; annuler la prise ne ramène pas le conseil ; éteint, aucun calcul. Le conseil se calcule hors du `body` : au retour sur l'écran, à chaque changement du journal, et à la minute déjà diffusée par le manager (`displayedNow`) ; jamais une nouvelle minuterie.
- [ ] **Étape 2.** La plaque, avec `PlateView` et la fenêtre de priorité existante. Après un « creux » accepté, et sans déclic déjà choisi, la plaque suivante propose « En faire une habitude ? » une seule fois par conseil accepté, et ouvre l'éditeur du déclic.
- [ ] **Étape 3.** Le déclic : éditeur en feuille (onze moments, texte libre pour « Autre », heure proposée selon le moment et la plage active), carte « Vos habitudes » après « Quand je bois ». Jamais les jours manqués, jamais de rouge.
- [ ] **Étape 4.** La caféine dans le journal du jour, avec un lien vers la fiche `caffeineLimit`. Au-dessus de 400 mg : même ligne, même couleur, aucun reproche.
- [ ] **Étape 5.** Réglage « Coach » : l'interrupteur, ce qu'il fait en deux phrases, les conseils arrêtés avec « Rallumer ». Avec la raison « médical » : l'interrupteur est remplacé par « Le coach se tait, car vous suivez l'avis d'un médecin. »
- [ ] **Étape 6.** Captures au simulateur dédié (arguments Debug `-HBCoach dip|coffee|weak|cue`), Essentiel et Complet, français, allemand, AX3 ; les regarder. `vert`, `compte`, commit « Coach sur l'iPhone : … ».

### Task 4: Le Mac

**Files:**
- Create: `HydroBar/CoachCardMac.swift`, `HydroBar/CoachSettingsCard.swift`
- Modify: `HydroBar/MainView.swift` (la carte à la place des plaques ponctuelles, avant `PresetSuggestionBanner`, une seule des deux à la fois), `HydroBar/HydrationSettingsPage.swift`, `HydroBarUI/TodayLogView.swift` (caféine), `HydroBarUI/StatisticsView.swift` (« Vos habitudes » sur Mac), `docs/TESTFLIGHT_IOS.md` n'est pas touché ; Create: `docs/TESTFLIGHT_COACH.md`
- Test: `HydroBarTests/CoachCardMacTests.swift` (même procédé que les tests de vues Mac existants)

**Interfaces — Consumes:** Task 3.

- [ ] **Étape 1.** Tests : le conseil passe avant la suggestion de touche, jamais les deux ; la carte n'existe pas sans conseil (aucun vide dans le popover) ; le popover tient dans 320 pt dans les 9 langues (`LabelFitTests` comme modèle).
- [ ] **Étape 2.** La carte, le réglage, la caféine, « Vos habitudes ». L'éditeur du déclic s'ouvre dans le popover, à la place du contenu, jamais dans une fenêtre ni une feuille.
- [ ] **Étape 3.** Rendus hors écran (clair et sombre) comme `SettingsPreviews` ou les tests de pixels existants : les regarder. Ne pas lancer l'app.
- [ ] **Étape 4.** `docs/TESTFLIGHT_COACH.md` : la liste d'essais d'Antoine, courte, ★ sur l'essentiel, et une note de fusion (fichiers touchés en commun avec `aedhx/watch`).
- [ ] **Étape 5.** `vert`, `compte`, commit « Coach sur le Mac : … ».

## Critères de réussite
- Chaque affirmation d'une fiche se retrouve dans `fiches-sources.md`, avec la phrase lue.
- Un conseil au plus à l'écran, jamais deux fois le même jour pour un même type, jamais dans les deux dernières heures actives.
- Rien de nouveau ne quitte l'appareil, hors les trois réglages dans l'iCloud de la personne.
