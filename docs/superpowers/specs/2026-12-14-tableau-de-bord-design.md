# HydroBar : tableau de bord (sous-projet 3)

Date : 14 décembre 2026. Branche : `aedhx/ios-dashboard`, partie de `aedhx/ios-sync-boissons` à `33adb05`. Le sous-projet 2 attend sa recette sur appareil. Ordre de fusion prévu : `ios-site-identity`, puis `ios-gamification`, puis `ios-sync-boissons`, puis cette branche, rebasée à chaque étape.

## 1. Pourquoi

Les statistiques actuelles sont une liste figée de blocs : cette semaine, heures, boissons sur 30 jours, régularité sur 30 jours, bilan du mois, année, série. On ne peut ni changer de période, ni filtrer, ni ouvrir un jour pour le corriger. Le sous-projet 3 en fait un vrai tableau de bord. Le calcul est le même sur iPhone et sur Mac ; seule la mise en page s'adapte à chaque écran.

## 2. Décisions (validées par Antoine le 14 décembre)

| Sujet | Décision |
|---|---|
| Appareils | iPhone et Mac, avec un calcul commun dans le Core et des cartes partagées dans `HydroBarUI`. |
| Accès sur iPhone | **Deux pages côte à côte** : « Aujourd'hui » et « Tableau de bord ». On passe de l'une à l'autre d'un geste latéral ; un indicateur de page est affiché et le fond d'écran du site reste continu. Le bouton Statistiques de l'écran Aujourd'hui fait glisser vers la page 2. La feuille Statistiques disparaît sur iPhone. |
| Mac | **Pas de nouvelle fenêtre** : Antoine estime qu'elle dégraderait l'expérience. Tout se passe dans la vue Statistiques du popover, qui garde ses 320 pt de large et gagne le sélecteur de période, les filtres et le détail d'un jour. Le Mac garde son apparence native. |
| Contenu | **Sélecteur de période**, avec comparaison à la période précédente. **Filtres** par boisson et par jour de la semaine. **Détail d'un jour.** Pas de « faits marquants ». |
| Correction | Depuis le détail d'un jour passé, on peut **ajouter ou supprimer** une prise, avec « Annuler ». L'objectif de ce jour reste celui de l'époque. Tout se synchronise par les chemins existants. |
| Validation | Construction en autonomie ; Antoine fait la recette à la fin. |

## 3. Le calcul (Core)

### 3.1 La requête

`DashboardQuery` réunit :
- **`period`** : `.week` (7 jours), `.month` (30 jours), `.quarter` (90 jours), `.half` (180 jours) ou `.year` (365 jours). Chaque période est glissante et inclut aujourd'hui, de minuit du premier jour à maintenant.
- **`drinkIDs`** : un ensemble d'identifiants de boisson. Vide veut dire toutes les boissons. Les boissons archivées restent filtrables si elles ont des prises dans la période.
- **`weekdays`** : un ensemble de jours de la semaine (`Calendar.weekday`, de 1 à 7). Vide ou complet veut dire tous les jours. Raccourcis proposés : « Jours ouvrés » (lundi à vendredi), « Week-end » (samedi et dimanche), ou un choix libre.

La requête est `Codable` et `Equatable`. Elle est mémorisée **sur l'appareil**, dans les UserDefaults standard, sous la clé `dashboardQuery`, et **n'est pas synchronisée** : c'est une préférence d'affichage.

### 3.2 L'instantané

`Dashboard.snapshot(log:query:now:calendar:defaultGoalMl:) -> DashboardSnapshot` est une fonction pure. Elle lit les prises non supprimées et les objectifs par jour du journal v3 (`IntakeLog`). Toutes les sommes utilisent la **part comptée** (`hydratedMl`).

Champs :
- **`days`** : un `DashboardDay` par jour retenu de la période (filtre de jours appliqué), contenant la date (début de journée), le total compté, le total bu, l'objectif du jour et `reachedGoal`. L'objectif d'un jour est celui noté pour ce jour (`log.goal(on:)`), sinon `defaultGoalMl`. Aujourd'hui en fait partie.
- **`buckets`** : la série du graphique. Elle est **par jour** pour `.week` et `.month`, **par semaine** pour `.quarter` et `.half` (semaines du calendrier de l'utilisateur, en respectant `firstWeekday`), et **par mois** pour `.year`. Chaque groupe contient sa date de début, la **moyenne quotidienne** comptée sur les jours retenus du groupe, le nombre de jours retenus et un `isPartial` (vrai pour un groupe que la période coupe, ou pour le groupe en cours).
- **`totals`** :
  - `averageDailyMl`, la moyenne sur les jours retenus **écoulés**. Aujourd'hui n'entre dans la moyenne que s'il contient au moins une prise : une matinée vide ne doit pas faire baisser la moyenne.
  - `totalMl`.
  - `trackedDays`, le nombre de jours avec au moins une prise.
  - `goalDays`, le nombre de jours où l'objectif est atteint, sur `eligibleDays`.
- **`comparison`** : le même calcul sur la période précédente, de même longueur et avec les mêmes filtres. Elle fournit `averageDailyDeltaPercent` (arrondi à l'entier), ou `nil` si la période précédente n'a aucune prise.
- **`hourly`** : la moyenne par heure sur les jours retenus. Elle réutilise la logique de `HydrationStats.hourlyAverages`, étendue aux filtres.
- **`drinks`** : la répartition par boisson (`DrinkBreakdown`, étendue à une plage de dates et aux filtres). Elle est vide si seule l'eau apparaît.
- **`goalMetricsAvailable`** : faux dès qu'un filtre de boisson est actif. Atteindre l'objectif n'a pas de sens pour « seulement le café ». Les cartes masquent alors les jours réussis, la ligne d'objectif et la coloration par rapport à l'objectif.

Le Core reste pur : Foundation uniquement. Les scripts de garde (`check-core-imports.sh`, `check-core-standalone.sh`) doivent passer.

### 3.3 Performance

Un an de prises (environ 3 000 événements) doit se calculer en moins de 50 ms sur le simulateur. Les événements sont parcourus une seule fois, puis rangés par jour. L'interface calcule l'instantané hors du `body` : un `@State` est recalculé quand la requête change, quand le journal change (`journal.changes`) et au changement de jour. Les vues ne refont aucun calcul à chaque rendu.

### 3.4 Le détail d'un jour

`DayDetail.make(log:day:calendar:defaultGoalMl:)` renvoie les prises non supprimées du jour, triées par heure, avec leur boisson résolue (`DrinkCatalog` ou boisson perso, puis repli « boisson inconnue » si l'identifiant n'est connu ni de l'un ni de l'autre), ainsi que les totaux compté et bu et l'objectif du jour.

Corriger réutilise `HydrationStore` :
- **Ajouter** : `addPast(amountMl:at:drink:goalMl:)`. Le formulaire limite l'heure à ce jour-là, sans dépasser maintenant. Si le jour n'a pas d'objectif noté, `addPast` note l'objectif par défaut, comme aujourd'hui.
- **Supprimer** : `remove(id:)`. Il marque la suppression, empile l'annulation et émet `.removed`, que la synchro envoie déjà.
- **Annuler** : la pile d'annulation existante.
- En **lecture seule**, ajouter et supprimer sont désactivés et `ReadOnlyNotice` s'affiche.

Aucun nouveau type d'enregistrement n'est créé, et la synchro n'est pas modifiée.

## 4. Les cartes (HydroBarUI, partagées)

De haut en bas :

1. **Barre de requête.**
   - Un contrôle segmenté « 7 j · 30 j · 3 m · 6 m · 1 an ».
   - Un bouton « Filtres », qui affiche un badge quand un filtre est actif.
   - Sous la barre, des pastilles résument les filtres actifs (« Café, Thé », « Jours ouvrés »), avec un bouton « Tout afficher » pour les réinitialiser.
   - Le menu Filtres comporte deux sections : Boissons, à choix multiple avec la pastille `DrinkBadge`, et Jours (Tous, Jours ouvrés, Week-end, puis les 7 jours à cocher).
2. **Chiffres clés.**
   - La moyenne par jour et sa comparaison (« +8 % vs période précédente »). La comparaison est en vert si elle monte, en neutre si elle baisse : jamais de rouge ni de jugement.
   - Le total.
   - Les jours avec objectif atteint (« 18 / 30 »), seulement si `goalMetricsAvailable`.
3. **Volume.** Un graphique en barres (Swift Charts) des `buckets` :
   - une ligne pointillée pour l'objectif moyen, si `goalMetricsAvailable` ;
   - les groupes partiels en opacité réduite ;
   - en série quotidienne, toucher (iPhone) ou cliquer (Mac) une barre ouvre le détail du jour ;
   - en série par semaine ou par mois, la sélection affiche la valeur, sans navigation.
4. **Calendrier.** Une case par jour de la période, pour voir la régularité :
   - 7 jours : une rangée ;
   - 30 jours : la grille actuelle de `MonthlyHeatmapView`, généralisée ;
   - 3, 6 et 12 mois : une grille compacte en colonnes de semaines, avec les noms des mois au-dessus.
   La couleur suit le pourcentage de l'objectif, ou, si `goalMetricsAvailable` est faux, le volume rapporté au maximum de la période. Les jours exclus par le filtre sont estompés. Toucher une case ouvre le détail du jour.
5. **Quand je bois** : la carte horaire existante, sur la période et les filtres.
6. **Boissons** : la répartition existante, sur la période. Elle est masquée si seule l'eau apparaît.
7. **Ce mois-ci** (bilan partageable) et **Série** : inchangés, hors période et hors filtres. Ils sont précédés d'un intertitre discret, « Toujours », pour que l'utilisateur comprenne qu'ils ne suivent pas le sélecteur.

Les cartes « Cette semaine » et « Votre année » disparaissent : la carte Volume, sur 7 jours et sur 1 an, les remplace. `StatsHeaderView` laisse la place aux chiffres clés.

**États vides.** Une période sans aucune prise affiche `StatsEmptyState` (« Rien de noté sur cette période ») à la place des cartes 2 à 6. Un filtre qui ne retient rien affiche le même état, avec le bouton « Tout afficher ».

**Accessibilité.**
- Le contrôle de période et les filtres ont des libellés VoiceOver complets.
- Les barres et les cases annoncent la date, le volume et l'objectif.
- Le Dynamic Type est respecté sur iPhone.
- « Réduire les animations » coupe les transitions de période.

**Langues** : toutes les nouvelles chaînes en 9 langues, via `src/scripts/add-strings.py`.

## 5. iPhone

- **Pager.**
  - `RootView` affiche un `TabView` de style `.page`, avec la page 0 « Aujourd'hui » (`TodayView`) et la page 1 « Tableau de bord » (`DashboardPage`).
  - Un indicateur discret est affiché en bas, au-dessus du bord de la vitre.
  - Le fond d'écran (`WallpaperView`) se trouve **derrière** le pager, pas dans chaque page, pour rester continu pendant le geste.
  - La page courante n'est pas mémorisée : l'app s'ouvre toujours sur « Aujourd'hui ».
- **Bouton Statistiques** de l'écran Aujourd'hui : il fait glisser vers la page 1 avec l'animation du pager. La feuille `StatisticsSheet` est supprimée.
- **Page Tableau de bord.**
  - Elle a un titre en Bricolage et les cartes du § 4 sur des vitres (`statCardBackground`), avec les chiffres en Bricolage.
  - Le défilement est vertical ; le geste horizontal reste au pager.
  - Le contrôle de période doit rester utilisable sans déclencher le changement de page : c'est un contrôle segmenté, pas un geste de glissement.
- **Détail d'un jour.**
  - Il s'ouvre en feuille `.medium`/`.large`, sur le fond d'écran avec une vitre `matDeep`, comme le journal du jour.
  - Il montre la date en titre et un petit anneau avec le total et l'objectif de l'époque.
  - Les prises sont des lignes fines (heure, `DrinkBadge`, volume bu et part comptée), supprimées par balayage.
  - La plaque « Annuler » est celle du journal.
  - « Ajouter une prise » ouvre `PastDrinkForm`, avec la plage de dates limitée à ce jour.
- **Liens et debug.**
  - `hydrobar://open/statistics` ouvre la page 1, s'il est déjà géré par `DeepLink.open(.statistics)`.
  - Les arguments de lancement de debug, pour les captures de recette :
    - `-HBPage dashboard` ;
    - `-HBDashboard "period=quarter;drinks=coffee,tea;days=weekdays"` ;
    - `-HBDayDetail -3`, qui ouvre le détail d'il y a 3 jours.

## 6. Mac (popover)

- La vue Statistiques du popover garde sa largeur de 320 pt et la marge de défilement de `StatisticsScrollView`. Elle reçoit les cartes du § 4 dans leur mise en page compacte :
  - un contrôle segmenté à petite taille ;
  - le menu Filtres en `Menu` natif, avec cases à cocher ;
  - les grilles du calendrier calculées pour 288 pt de contenu.
- **Détail d'un jour** : il s'ouvre **dans le popover**, comme le journal du jour. La vue Statistiques est remplacée par `DayDetailView`, avec un bouton retour. La navigation est interne à la vue Statistiques (un `@State` de jour sélectionné) : `ViewType` ne change pas.
  - La suppression se fait par un bouton au survol de la ligne et par un menu contextuel.
  - L'ajout se fait par `PastDrinkForm` en ligne, limité au jour.
  - L'annulation passe par ⌘Z et la plaque existante.
- La hauteur du popover suit déjà le contenu par son mécanisme actuel, à vérifier sur les nouvelles vues.
- Pas de nouvelle fenêtre ni de nouvel élément de menu.

## 7. Conflits de fusion à prévoir

- **`ios-gamification`** modifie la section Série de `StatisticsView.swift` (série calme, pauses). Ce sous-projet garde la carte Série telle quelle et la déplace sous l'intertitre « Toujours ». À la fusion, c'est la version de gamification de la carte qui l'emporte, placée au même endroit.
- **`ios-onboarding-why`** est empilée sur gamification. Aucun conflit n'est attendu avec ce sous-projet.

## 8. Tests

- **Core**, en Swift Testing :
  - les bornes de chaque période ;
  - les groupes par jour, semaine (avec `firstWeekday` = lundi et dimanche) et mois ;
  - les groupes partiels ;
  - la moyenne qui exclut un aujourd'hui vide ;
  - la comparison, nulle si la période précédente est vide ;
  - les filtres de boisson et de jour, seuls et combinés ;
  - `goalMetricsAvailable` ;
  - l'objectif de l'époque contre l'objectif par défaut ;
  - les prises supprimées ignorées ;
  - un changement d'heure (DST) en mars et en octobre (fuseau Europe/Paris) ;
  - le codage et le décodage de la requête, avec une valeur inconnue qui retombe sur `.month` ;
  - le test de performance (un an, environ 3 000 prises, budget large pour l'intégration continue).
- **Détail d'un jour** :
  - le tri par heure et la résolution des boissons, y compris une boisson inconnue ;
  - ajouter limité au jour ;
  - supprimer une prise passée puis annuler, avec l'émission de `.removed` ;
  - l'objectif de l'époque conservé ;
  - la lecture seule qui refuse.
- **Interface** : la logique non visuelle est extraite en fonctions pures testées :
  - le texte des pastilles de filtre ;
  - le texte de comparaison ;
  - la plage de dates du formulaire limitée au jour ;
  - l'analyse de `-HBDashboard`.
- **Recette visuelle** : captures iPhone sur le simulateur, en sombre :
  - la page 2 sur 7 j, 30 j, 3 m et 1 an ;
  - les filtres actifs ;
  - l'état vide ;
  - le détail d'un jour ;
  - le Dynamic Type agrandi.
  Captures Mac du popover si l'environnement le permet ; sinon, la liste de recette le signale.
- **Non-régression** : tous les tests existants, les gardes, la compilation iOS, la compilation App Store et SwiftLint sans erreur.

## 9. Hors périmètre

- Fenêtre Mac dédiée (F16 / B-31) : écartée par Antoine.
- Faits marquants, records, corrélations (1.1).
- Modifier une prise existante, ou changer l'objectif d'un jour passé.
- Export filtré.
- Widgets du tableau de bord.
- Santé et objectif adaptatif (sous-projet 4).
