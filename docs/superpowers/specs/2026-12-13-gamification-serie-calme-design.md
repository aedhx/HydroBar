# HydroBar : la série calme (gamification, tranche 1)

Date : 2026-12-13. Branche : `aedhx/ios-gamification`, partie d'`aedhx/ios-site-identity`.
Recherche de référence : `docs/research/reports/Gamification app hydratation.md`.

## 1. Pourquoi

HydroBar est gratuit : l'engagement ne rapporte rien, seule compte l'habitude de l'utilisateur. La recherche montre trois choses.
- Une série aide tant qu'elle tient. Cassée, elle fait moins revenir que pas de série du tout.
- Le meilleur levier publié est d'en abaisser l'exigence : Duolingo a découplé la série de l'objectif complet.
- Pour l'eau, l'indulgence est aussi une règle de sécurité. Le comportement à risque est le rattrapage du soir.

Cette tranche remplace donc la série actuelle (« objectif atteint chaque jour ») par une **série de jours réguliers**, protégée et sans punition. Elle ajoute des jalons informatifs et un plafond de sécurité.

## 2. Décisions (validées le 2026-12-13)

| Sujet | Décision |
|---|---|
| Jour de série | Un jour est **régulier** dès que l'eau bue atteint **50 % de l'objectif de ce jour-là** |
| Protection | 2 jours de grâce en réserve et une pause déclarée de 1 à 90 jours, gratuite |
| Surfaces | iPhone (Aujourd'hui, feuille Série, Statistiques, Réglages), widgets iPhone, popover Mac |
| Jamais | Points, monnaie, ligues, classements, réparation payante, Game Center, relance « tu nous manques » |

La règle vit dans le code partagé : le Mac change donc lui aussi. C'est voulu, et cela lève la contrainte « Mac inchangé » du sous-projet 1 pour les seuls éléments listés au § 6.

## 3. Les règles de la série (Core, pur)

Un nouveau moteur `StreakEngine` (dans `HydroBarCore/`) **dérive** tout l'état du journal à chaque calcul. Il ne stocke aucun compteur. Ses entrées :
- les jours du journal (`IntakeLog.dailyEntries`), avec le total et l'objectif figé de chaque jour ;
- les pauses (§ 4) et les jours de congé de `DayPlan` ;
- la date du jour et un calendrier injecté.

**Jours pris en compte.** Le calcul part du premier jour du journal qui contient une prise. Il parcourt ensuite chaque jour calendaire jusqu'à aujourd'hui. Un jour sans prise vaut 0 ml.

**Classement d'un jour passé** (avant aujourd'hui), dans cet ordre :
1. **régulier** si `objectif > 0` et `total ≥ 0,5 × objectif`. Cela vaut même pendant une pause : la pause protège, elle n'empêche rien ;
2. **en pause** si le jour est couvert par une pause, ou par un congé de `DayPlan` (quand les jours off sont activés). Ce jour est neutre : la série ne bouge pas et aucune grâce n'est consommée ;
3. **grâce** si une série est en cours (`current > 0`) et que la réserve contient au moins un jour. Sans série en cours, il n'y a rien à protéger : le jour est **manqué**. Le jour en consomme un, et la série continue sans s'allonger ;
4. **manqué** sinon : la série retombe à 0 et la réserve est remise à 2, en guise de nouveau départ.

**Aujourd'hui** est soit **régulier** (il compte dans la série), soit **en pause**, soit **en cours**. Un jour en cours ne casse jamais rien et ne consomme pas de grâce.

**Réserve de grâce.** Elle démarre à 2 et ne dépasse jamais 2. Chaque jour régulier incrémente un compteur. Tous les 7 jours réguliers, la réserve gagne 1 si elle n'est pas pleine, et le compteur repart à 0. La consommation est silencieuse : aucune notification.

**Sortie** : `StreakStatus`.
- `current` : jours réguliers de la série en cours, aujourd'hui compris s'il est régulier.
- `best` : record de jours réguliers.
- `totalRegularDays` : total cumulé.
- `graceBank` : 0, 1 ou 2.
- `today` : `.regular`, `.inProgress` ou `.paused`.
- `activePause` : la pause en cours, ou `nil`.
- `recentDays` : les 7 derniers jours, aujourd'hui compris, chacun marqué `regular`, `grace`, `paused`, `missed`, `inProgress`, ou `beforeStart` pour un jour antérieur à la première prise (affiché en pastille estompée).

**Seuil.** `StreakEngine.regularFraction = 0.5`, une constante, sans réglage dans cette tranche.

**Saisie rétroactive.** Comme la série est dérivée, une boisson oubliée ajoutée pour un jour passé recalcule tout. La limite actuelle de 365 jours reste. Correction associée : `addPastDrink` fige désormais l'objectif **prévu ce jour-là** (`plannedGoal(on:)`), et non celui d'aujourd'hui. Ce point figurait dans le backlog de la phase 2.

## 4. Pause déclarée

- `StreakPause { id: UUID, startDay: String, endDay: String, reason: .sick | .travel | .rest }`. Les jours sont des clés `yyyy-MM-dd`, bornes incluses.
- Les pauses sont stockées en JSON dans `UserDefaults` (clé `streakPauses`) par `StreakPauseStore`, qui reçoit ses `UserDefaults` en injection.
- **Déclarer une pause.** Le début est aujourd'hui ou hier : déclarer hier rattrape un jour manqué. La durée va de 1 à 90 jours, et une seule pause peut être active à la fois.
- **« Reprendre ».** La fin est ramenée à hier. Si la pause commençait aujourd'hui, elle est supprimée.
- **Logique pure.** `StreakPauses.declare(...)` et `StreakPauses.resume(...)` sont dans Core et testées. Elles valident la durée et le chevauchement.
- **Pas de synchronisation ni d'export** dans cette tranche. Le sous-projet 2 (CKSyncEngine) les reprendra.

## 5. Jalons et paliers de célébration

**Jalons :** le premier anneau fermé, puis 7, 30, 100 et 365 jours réguliers.
- Le premier anneau fermé est le premier jour du journal où `total ≥ objectif`.
- Les jalons de jours se mesurent sur `best`.
- Un jalon atteint est acquis pour toujours.
- Logique pure : `Milestones.reached(status:log:) -> Set<Milestone>`.

**« Célébré » reste local.** Le suivi (`MilestoneTracker`, clé `celebratedMilestones`) n'est pas synchronisé.
- Au premier lancement de cette version, tous les jalons déjà atteints sont marqués célébrés **sans rien jouer** (clé `milestonesSeeded`). Un utilisateur ancien n'a pas cinq médaillons d'un coup.
- Ensuite, un jalon atteint mais pas encore célébré déclenche une seule célébration de palier 2.

**Paliers :**

| Palier | Déclencheur | iPhone | Mac |
|---|---|---|---|
| 0 | Chaque prise | Inchangé : l'anneau se remplit, `DropEffect` | Inchangé |
| 0,5 | Le jour devient régulier (passage à 50 %) | La puce de série passe de « en cours » à « régulier ». Le chiffre s'incrémente avec `contentTransition(.numericText())` et une haptique légère. Pas d'overlay | La ligne de série se met à jour |
| 1 | Anneau fermé, une fois par jour | Inchangé : gerbe et `.success` | Inchangé |
| 2 | Nouveau jalon | Overlay **médaillon** (§ 7.3) avec gerbe, bouton Partager et Fermer | Bandeau jalon en haut du popover, avec un bouton pour le fermer |
| — | Au-delà de 100 % | Rien de plus | Rien de plus |

**Réduire les animations.** Le médaillon apparaît en fondu, sans gerbe ni effet d'échelle, et les haptiques restent. VoiceOver annonce « Jalon atteint : 30 jours réguliers » (`AccessibilityNotification.Announcement`).

**Ordre.** Si l'anneau se ferme le jour d'un jalon, la gerbe du palier 1 joue d'abord, puis le médaillon s'ouvre 1,2 s plus tard.

## 6. Plafond de sécurité et rappels

1. **Note de sécurité.** Une note calme s'affiche quand les prises enregistrées dépassent 1 000 ml sur les 60 dernières minutes (`fastIntake`), ou quand le total du jour dépasse 150 % de l'objectif (`wellAboveGoal`).
   - Logique pure : `IntakeSafety.note(events:goalMl:now:) -> SafetyNote?`. Si les deux conditions sont vraies, `fastIntake` l'emporte.
   - **iPhone :** une plaque dans le style de `NotificationPlate`, au-dessus des contrôles d'Aujourd'hui, avec un bouton Fermer. Une fois fermée, elle ne revient pas de la journée (clé `safetyNoteDismissedDay`).
   - **Mac :** une ligne secondaire sous l'anneau, qu'on peut fermer de la même façon.
   - Ces deux seuils sont des valeurs de départ, à faire valider par un clinicien (rapport, § « Le plafond de sécurité »).
2. **Rien n'est célébré au-delà de 100 %.** C'est déjà le cas, et aucune nouvelle surface ne doit l'enfreindre. L'anneau garde son tour de dépassement : c'est une information, pas une récompense.
3. **Rappels.** Ils s'arrêtent déjà une fois l'objectif atteint (`ReminderPlanner`). Le **Last Call** ne chiffre plus le retard : son texte devient « Un verre avant la fin de la journée ? Selon votre soif. » au lieu de « Encore %@ pour atteindre votre objectif du jour ». Le message d'allure de journée ne change pas.
4. **Avis médical.** Le réglage de l'objectif (`HydrationSettingsForm`, partagé) gagne une note de bas de section : « En cas de traitement ou de restriction hydrique, demandez l'avis de votre médecin. »

## 7. Écrans

### 7.1 iPhone : Aujourd'hui

**Puce de série**, entre la légende et `DayKindChip` dans `TodayView.pane` :
- une goutte (SF Symbol `drop.fill`, ou `drop` quand le jour est en cours), puis « 12 jours réguliers » en Instrument Sans medium, avec le chiffre en Bricolage tabulaire ;
- en pause : `pause.circle` et « En pause jusqu'au 20 déc. » ;
- série à 0 avec aujourd'hui en cours : « Premier jour régulier à 50 % ». Jamais de « série perdue » ;
- la puce est en verre (`glassControl`) et se touche pour ouvrir la feuille Série ;
- VoiceOver lit un seul élément : « Série : 12 jours réguliers. Aujourd'hui en cours. »

Couleurs : bleu d'eau. Le vert reste réservé à l'objectif atteint (règle des deux eaux).

### 7.2 iPhone : feuille Série

Une feuille en vitre sombre, comme Journal et Statistiques, ouverte depuis la puce (`-HBScreen streak` pour les captures). De haut en bas :
1. **Le chiffre** `current` en grand (Bricolage), sous-titré « jours réguliers ».
2. **Les 7 derniers jours :** sept pastilles.
   - régulier : goutte pleine bleue ;
   - grâce : goutte neutre `labelOnDark2` ;
   - pause : trait ;
   - manqué : cercle vide gris, jamais rouge ;
   - en cours : contour.
3. **Trois chiffres :** Record, Total, et Jours de grâce (« 2 sur 2 », avec deux petites gouttes).
4. **Explication** en deux phrases : « Un jour compte dès la moitié de votre objectif. Si vous en manquez un, un jour de grâce le couvre, sans rien vous demander. »
5. **Pause :** le bouton « Mettre en pause… » ouvre un formulaire avec la raison (Malade, En voyage, Repos), le début (Aujourd'hui ou Hier) et la durée (1 à 90 jours, en `Stepper`). Pendant une pause, le bouton devient « Reprendre maintenant ».
6. **Jalons :** une grille de cinq médaillons. Les jalons acquis sont en verre plein avec leur chiffre. Les autres sont en verre atténué, avec le chiffre en `labelOnDark2`. On ne montre ni barre de progression ni compte à rebours.

### 7.3 iPhone : médaillon de jalon

Un overlay plein écran sur `Brand.matDeep` à 85 %. Au centre, un disque en verre de 180 pt avec un liseré et un dégradé `waterGradient` intérieur.
- **Chiffre** en Bricolage heavy, puis le titre (« 30 jours réguliers », ou « Premier anneau fermé ») et une phrase.
  - 7 : « Une semaine d'eau. »
  - 30 : « Un mois de régularité. »
  - 100 : « Cent jours, sans forcer. »
  - 365 : « Une année d'eau. »
  - Premier anneau : « La première fois que l'anneau se ferme. »
- **Animation :** le disque passe de l'échelle 0,6 à 1 sur la courbe d'interface en 0,5 s. Une `CelebrationBurst` part derrière, avec `.sensoryFeedback(.success)`.
- **Boutons :** `ShareLink` avec une carte rendue par `ImageRenderer` (fond d'écran, médaillon, « HydroBar », échelle 3 explicite), et « Fermer ». Un toucher hors du disque ferme aussi.

### 7.4 iPhone : Statistiques et Réglages

**Statistiques** (`StatisticsView`, partagée) :
- La ligne « Current streak: %lld days 🔥 » et « You're unstoppable! » est remplacée par trois KPI : Série, Record et Jours réguliers au total. Les deux plateformes l'affichent.
- `MonthlyRecapCard` reçoit la nouvelle série.

**Réglages** : une nouvelle entrée « Série » dans `SettingsSheet`, qui ouvre `StreakSettingsForm`, partagé et réutilisable sur Mac. Elle contient :
- **« Afficher la série et les jalons »** (`showStreak`, activé par défaut). Désactivé, toutes les surfaces se taisent : la puce, la feuille, le médaillon, les KPI, le widget, la ligne Mac et la mention de série dans les notifications. Le calcul continue, rien n'est perdu ;
- un rappel des règles ;
- l'état de la pause, avec le bouton Reprendre.

### 7.5 Widgets iPhone

- `HydrationSnapshot` gagne un champ optionnel `streak: StreakSnapshot?` contenant `current: Int`, `todayRegular: Bool` et `paused: Bool`. Il vaut `nil` si `showStreak` est désactivé ou si la série vaut 0. Les anciens snapshots se décodent toujours.
- **Petit widget :** une goutte et le chiffre sous l'anneau.
- **Moyen :** « 12 j » à côté de « montant / objectif ».
- **Rectangulaire d'écran verrouillé :** une deuxième ligne, « 💧 12 jours ».
- L'état « en cours » reste neutre et ne s'intensifie pas à l'approche de minuit.
- Les widgets Mac ne changent pas.

### 7.6 Mac : popover

Dans `MainContentView`, juste après le bloc `DayKindChip` :
- **Ligne de série :** une goutte et « 12 jours réguliers », en style `Theme` secondaire. Un clic ouvre la vue Statistiques, où figurent les KPI et une section Série qui reprend le § 7.2 sans les médaillons.
- **Bandeau jalon** quand un jalon n'a pas encore été célébré : un médaillon de 28 pt, le titre et un bouton ✕. Pas de gerbe.
- **Ligne de sécurité** (§ 6).

Les réglages Mac gagnent le même interrupteur `showStreak`, à travers `StreakSettingsForm` intégré à la fenêtre de réglages.

### 7.7 Notifications

- La notification d'objectif atteint et le résumé hebdomadaire citent la nouvelle série, sous la même condition qu'avant (« > 1 »), et seulement si `showStreak` est activé.
- Le mot reste « jours d'affilée » dans les clés existantes : les 50 % sont expliqués dans la feuille, pas dans la notification.

## 8. Architecture

**Core** (`HydroBarCore/`, pur, testé, sans `Date()` ni `UserDefaults` en direct) :
- `StreakEngine.swift` : `StreakStatus`, `DayMark`, `StreakEngine.status(entries:pauses:leaveDays:today:calendar:)`.
- `StreakPause.swift` : le modèle et `StreakPauses` (declare, resume, active, covers).
- `Milestones.swift` : `Milestone` (`firstRing`, `days7`, `days30`, `days100`, `days365`) et `Milestones.reached`.
- `MilestoneTracker.swift` : `ObservableObject` avec `UserDefaults` injecté. Il gère l'amorçage silencieux et expose `pending: Milestone?` et `markCelebrated(_:)`.
- `IntakeSafety.swift` : `SafetyNote` et `IntakeSafety.note`.
- `StreakPauseStore.swift` : la persistance JSON, avec `UserDefaults` injecté.

**Partagé** (`HydroBarShared/`) :
- `HydrationManager+Streak.swift` : `@Published streakStatus` recalculé dans `refreshDerivedState()`, plus `declarePause`, `resumeStreak` et `showStreak`.
- `HydrationManager.swift` est à 1 330 lignes pour une limite à 1 400 : n'y ajouter que l'appel de recalcul et le champ publié.
- `HydrationStats.streak` et ses tests sont supprimés. Tous les appelants passent à `streakStatus.current`.

**UI partagée** (`HydroBarUI/`) :
- `StreakSettingsForm.swift`, `StreakKPIs.swift` (les KPI des statistiques) et `MilestoneBadge.swift` (le dessin du médaillon) ;
- les branches iOS utilisent `Brand`, les branches Mac utilisent `Theme`, sous `#if os(iOS)`.

**iPhone** (`HydroBariOS/`) : `StreakChip.swift`, `StreakSheet.swift`, `PauseForm.swift`, `MilestoneOverlay.swift`, `MilestoneShareCard.swift` et `SafetyPlate.swift`.

**Mac** (`HydroBar/`) : la ligne de série, le bandeau et la ligne de sécurité, dans `MainView.swift` ou dans un nouveau `StreakLine.swift`.

**Widget** : `StreakSnapshot` dans `AppGroupStore.swift`, déjà compilé par les deux widgets, puis l'affichage dans `HydroBarWidget.swift` et `AccessoryWidgetViews.swift`.

**Ton et langue source.** L'app vouvoie, comme le reste du catalogue. Le catalogue est en anglais : les textes français de cette spec sont les traductions fr, et le plan fixe les clés anglaises.

## 9. Tests et vérifications

**Tests en tableau de `StreakEngine`**, avec un calendrier UTC et un calendrier Europe/Paris :
- un jour à 49 % puis à 50 % ;
- un objectif à 0 ;
- un jour vide au milieu ;
- consommation puis épuisement de la grâce, et sa remise à 2 après une rupture ;
- le gain d'un jour tous les 7 jours réguliers, plafonné à 2 ;
- une pause qui couvre un jour manqué ;
- un jour régulier pendant une pause ;
- un congé `DayPlan` ;
- aujourd'hui en cours qui ne casse rien ;
- la saisie rétroactive qui répare un jour ;
- le passage à l'heure d'été (29 mars 2026, Paris) et à l'heure d'hiver (25 oct. 2026) ;
- un journal vide ;
- 3 ans d'historique, en moins de 50 ms.

**Autres tests unitaires :**
- `StreakPauses` : début hier ou aujourd'hui, bornes 1 et 90, chevauchement refusé, reprise ;
- `Milestones` et `MilestoneTracker` : amorçage silencieux, un seul jalon en attente à la fois, le plus petit d'abord ;
- `IntakeSafety` : 1 000 ml exactement (pas de note), 1 001 ml (note), fenêtre glissante, 150 % ;
- `HydrationSnapshot` : décodage d'un ancien JSON sans `streak` ;
- `addPastDrink` fige l'objectif prévu du jour passé.

**Commandes** (TEST, GUARDS, LINT, BUILD_IOS, BUILD_APPSTORE, du plan du sous-projet 1) : toutes vertes à chaque commit.

**Captures simulateur :**
- Aujourd'hui avec la puce, la feuille Série, le médaillon (via un argument de débogage `-HBMilestone days7`), la plaque de sécurité, le widget moyen ;
- les mêmes écrans avec « Réduire les animations ».

**Traductions :** les nouvelles clés sont traduites en de, es, fr, it, ja, nl, pt et zh-Hans.

## 10. Hors périmètre

- La synchronisation et l'export des pauses (sous-projet 2).
- Les objectifs adaptatifs, les programmes et les défis (sous-projet 4, suite).
- La Watch et les Live Activities (sous-projet 5).
- La mascotte (sous-projet 6).
- Un seuil de série réglable, et les séries partagées.
- Les médaillons de saison.
- Le partage sur Mac.

## 11. Risques

- **Conflits avec `aedhx/ios-site-identity`.** Sa revue finale peut encore toucher `TodayView`, `StatisticsView` et le widget. Il faudra rebaser avant de fusionner.
- **Changement de règle pour les utilisateurs existants.** La série augmente souvent, puisque 50 % suffit et que la grâce s'applique à l'historique. Aucun message n'en parle : c'est un gain silencieux.
- **Performance.** Le moteur recalcule tout à chaque prise. Le coût est linéaire en jours (environ 1 000), ce qui est négligeable ; un test de temps le borne.
- **Seuils de sécurité.** Ils ne sont pas validés cliniquement, et la spec le dit.
