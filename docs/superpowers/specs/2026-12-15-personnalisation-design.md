# HydroBar : personnalisation et retour arrière (sous-projet 5)

Date : 15 décembre 2026. Branche : `aedhx/ios-perso`, partie de `aedhx/ios-sante` à `006f169` (recette du sous-projet 4 faite, correctifs inclus). Ordre de fusion prévu : `ios-site-identity`, `ios-gamification` (puis `ios-onboarding-why`), `ios-sync-boissons`, `ios-dashboard`, `ios-sante`, puis cette branche, rebasée à chaque étape.

## 1. Pourquoi

Après quatre sous-projets, l'écran Aujourd'hui de l'iPhone porte beaucoup de choses : anneau, pastille du défi, plaques de bonus, journal, touches et « Maintenir pour ajouter ». Chacun boit à sa façon. Ce sous-projet laisse chacun :
- **choisir ce qu'il voit** sur Aujourd'hui et dans l'ordre qui lui convient ;
- **régler ses touches sur place**, de 3 à 6, sans passer par les Réglages ;
- **régler le widget** de l'écran d'accueil indépendamment de l'app ;
- **revenir en arrière** sans crainte : annuler un ajout juste fait, ou toute la journée.

Rien ne change pour qui ne touche à rien : sans réglage, l'écran, les touches et le widget restent ceux d'aujourd'hui (à deux boutons de widget près, § 2.3).

## 2. Décisions (validées par Antoine le 15 décembre)

| Sujet | Décision |
|---|---|
| A. Widget configurable | Appui long sur le widget, « Modifier le widget » : on choisit les boutons de **ce** widget, une boisson et une quantité pour chacun, indépendamment des touches de l'app. Sans réglage, il reprend les touches de l'app. 2 boutons en petit format, 4 en moyen. Les widgets d'écran verrouillé ne changent pas. |
| B. Aujourd'hui personnalisable (iPhone) | Un mode « Modifier » ouvert depuis l'écran Aujourd'hui, en trois volets : touches modifiables sur place (B1), blocs affichés (B2), boisson de « Maintenir pour ajouter » (B3). |
| B1. Touches | De 3 à 6, chacune avec sa boisson et sa quantité, ajoutées, retirées et modifiées sur l'écran. Réglage **synchronisé** (`quickPresets`). Le popover Mac affiche toutes les touches (jusqu'à 6, sur deux rangées) et ses réglages acceptent aussi 3 à 6 touches. Les notifications ne reprennent que les 3 premières. Le widget, par défaut, prend les premières. |
| B2. Blocs | Montrer, masquer, réordonner : pastille du défi, plaques de bonus, aperçu du journal, bouton « Maintenir pour ajouter ». L'anneau reste en tête, la rangée des touches en bas. Réglage **local à l'iPhone**. « Rétablir la disposition par défaut ». |
| B3. Boisson du maintien | Choisie (aujourd'hui toujours l'eau) ; le libellé du bouton la nomme quand ce n'est pas de l'eau. Réglage **local à l'iPhone**. |
| C. Réinitialiser ma journée (iPhone) | Comme « Reset my day » sur le Mac. Bouton en bas du Journal du jour, confirmation avec un Annuler explicite, puis plaque « Annuler » d'environ 5 s qui rétablit les prises. Même chemin de suppression que le journal (synchro et pierres tombales, Santé, plaque `DrinkDeletionUndo`). |
| D. Annuler un ajout (iPhone) | Après chaque ajout fait sur Aujourd'hui (toucher une touche, appui long et choix d'une boisson, « Maintenir pour ajouter ») : « +20 cl · Annuler » sous l'anneau pendant environ 5 s. Annuler supprime la prise par le chemin normal (synchro, Santé). VoiceOver l'annonce. Rien pour les ajouts faits depuis le widget ou une notification. |
| Validation | Construction en autonomie ; Antoine fait la recette à la fin. |

### 2.1 Ce qui ne doit pas casser

- L'appui long sur une touche ouvre le menu des boissons visibles (`HydroBariOS/PresetKey.swift`) et ajoute le même volume dans la boisson choisie.
- La pastille du défi sous l'anneau (`ChallengeCard`) et son actualisation silencieuse de 400 ms.
- Les plaques de bonus (`GoalBonusPlate`) et la mention « dont +40 cl aujourd'hui » (`GoalBonusMention`).
- Le popover Mac reste un popover : aucune nouvelle fenêtre.

### 2.2 Le mode Modifier n'entre jamais par un appui long

L'appui long sur une touche appartient au menu des boissons. Le mode Modifier s'ouvre par un bouton : **« Modifier Aujourd'hui »**, une capsule de verre en bas de la vitre qui défile (après les blocs). Il se ferme par **« Terminé »**, qui prend la place de la roue des Réglages dans l'en-tête, ou en quittant l'écran (page du tableau de bord, accueil). En mode Modifier, une touche ne fait plus rien d'autre qu'ouvrir son éditeur : ni ajout, ni menu d'appui long, ni « Maintenir pour ajouter ».

### 2.3 Ce que l'utilisateur voit changer sans rien régler

- Le petit widget de l'iPhone passe de 1 à 2 boutons, le moyen de 3 à 4 (s'il y a 4 touches dans l'app ; avec 3 touches, il en garde 3).
- Un bouton « Modifier Aujourd'hui » apparaît en bas de la vitre d'Aujourd'hui.
- Une plaque « Annuler » suit chaque ajout fait sur Aujourd'hui.
- Un bouton « Réinitialiser ma journée » apparaît en bas du Journal du jour quand il contient des prises.

## 3. Touches de 3 à 6 (B1)

### 3.1 Règles (Core, pur)

- `QuickPresetStorage.countRange = 3...6`. Seuls les gestes d'édition respectent ces bornes ; une liste reçue hors bornes (ancienne version, import, synchro) s'affiche telle quelle.
- **Ajouter** une touche : une touche d'**eau**, à la fin, au premier volume libre de la liste 25 cl, 33 cl, 15 cl, 1 L, 40 cl, 60 cl, 10 cl. Refusé à 6 touches.
- **Retirer** une touche : refusé à 3 touches.
- Les autres touches restent telles qu'écrites, même si leur boisson n'est pas encore arrivée par la synchro (même principe que `storedQuickPresets`).
- **Rangées** (`QuickPresetLayout.rows`) : une seule rangée jusqu'à 4 touches sur iPhone et 3 dans le popover Mac (320 pt) ; au-delà, des rangées équilibrées, la plus longue en haut. Mac : 4 touches = 2 + 2, 5 = 3 + 2, 6 = 3 + 3. iPhone : 5 = 3 + 2, 6 = 3 + 3.

### 3.2 iPhone, sur place

- En mode Modifier, chaque touche porte un petit crayon. La toucher ouvre son **éditeur** (feuille à mi-hauteur) : quantité (`AmountRow`), boisson (toutes les boissons, masquées comprises, comme les Réglages), « Retirer cette touche » (désactivé à 3 touches, avec la ligne « Gardez au moins trois touches. »).
- Une touche « + » en pointillés suit les touches tant qu'il y en a moins de 6. Elle ajoute la touche et ouvre aussitôt son éditeur.
- Les touches ne se réordonnent pas.
- Réglages › Hydratation accepte aussi 3 à 6 touches : « Ajouter une touche » en bas de la section, balayage pour retirer.

### 3.3 Mac

- **Popover** : toutes les touches, sur une ou deux rangées (§ 3.1). Rien d'autre ne change.
- **Réglages › Hydratation** (fenêtre de réglages existante) : la carte des touches passe en rangées de 3 au plus, chaque touche reçoit un bouton « − » (« Retirer cette touche », désactivé à 3), et « Ajouter une touche » suit la grille (désactivé à 6).
- Raccourcis clavier globaux, menu de la barre et `LogPresetIntent` suivent déjà le nombre de touches : rien à changer.

### 3.4 Notifications et widget

- Les actions des rappels ne reprennent que les **3 premières** touches : c'est déjà le cas (`presetActionCount = 3` dans `HydrationManager+Notifications.swift`). Avec « Après le sport », une notification porte au plus 7 actions ; rien ne change.
- Le widget prend par défaut les premières touches (§ 6).

## 4. Écran Aujourd'hui personnalisable (B2, B3)

### 4.1 Blocs

| Bloc (`TodayBlock`) | Contenu | Déplaçable | Masquable |
|---|---|---|---|
| `challenge` | La pastille du défi (`ChallengeCard`) | oui | oui |
| `bonus` | La plaque de proposition de bonus (`GoalBonusPlate`) | oui | oui |
| `log` | L'aperçu du journal : les trois dernières prises (`TodayLogPreview`) | oui | oui |
| `holdButton` | « Maintenir pour ajouter » (`HoldToAddButton`) | non : il reste sous les touches | oui |

Ordre par défaut : défi, bonus, journal ; tout est visible. C'est exactement l'écran d'aujourd'hui.

**Ce qui reste hors édition, à sa place :**
- en tête : l'anneau, sa légende et la mention de bonus (`GoalBonusMention`, collée à la légende) ; la plaque « Annuler » (§ 7) a son propre emplacement, entre le contenu défilant et la rangée des touches ;
- l'état du jour, `DayKindChip` et `BottleView` : toujours juste avant l'aperçu du journal, où qu'il soit ;
- les bannières ponctuelles (`PresetSuggestionBanner`) : en fin de vitre ;
- en bas : la rangée des touches.

**Journal masqué.** Masquer l'aperçu retire les trois lignes, mais la ligne « Journal du jour (n) › » reste : c'est le seul accès au journal complet et à « Réinitialiser ma journée ». Le panneau le dit.

**Bonus masqué.** Masquer les plaques n'éteint pas l'objectif adaptatif : la notification « Après le sport » propose toujours son bonus, et la mention « dont +40 cl » reste. Le bonus Chaleur, qui n'arrive que par la plaque, n'est alors plus proposé.

### 4.2 Le panneau du mode Modifier

En mode Modifier, les blocs de la vitre laissent la place à un panneau (`TodayEditPanel`) :
- **Blocs affichés** : une ligne par bloc, dans l'ordre courant : symbole, nom, interrupteur « montrer », puis « Monter » et « Descendre » (flèches, désactivées en bout de liste) pour les blocs déplaçables. « Maintenir pour ajouter » vient en dernier, sans flèches.
- La phrase « La ligne du journal reste toujours, pour ouvrir le journal complet. »
- **Maintenir pour ajouter › Boisson** : un menu des boissons visibles (eau comprise), plus la boisson actuelle si elle est masquée.
- « Touchez une touche en bas pour la modifier, ou + pour en ajouter une. »
- **« Rétablir la disposition par défaut »** : ordre et visibilité des blocs seulement. Les touches (synchronisées) et la boisson du maintien ne changent pas. Désactivé quand la disposition est déjà celle par défaut.

Réordonner se fait par flèches, pas par glisser-déposer : c'est accessible à VoiceOver sans geste particulier, et la vitre défile déjà.

### 4.3 Boisson de « Maintenir pour ajouter » (B3)

- Réglage local `holdDrinkID` ; vide ou absent = l'eau. Une boisson perso archivée ou inconnue revient à l'eau (même règle que les touches).
- Libellé au repos : « Maintenir pour ajouter » pour l'eau, « Maintenir pour ajouter · Café » sinon. Pendant l'appui : « +20 cl » ou « +20 cl · Café ».
- La prise porte la boisson et son coefficient, comme une touche typée. Pendant l'appui, l'anneau suit la **part comptée**.
- Sur le Mac, le maintien reste de l'eau.

### 4.4 Stockage

- `todayLayout` : chaîne JSON `{"hidden":[…],"order":[…]}` (clés triées), vide pour la disposition par défaut. `holdDrinkID` : identifiant de boisson, vide pour l'eau.
- Ces deux clés restent sur l'iPhone : elles n'entrent pas dans `SyncedSettings` (un test le vérifie).
- **Lecture tolérante** (préparée pour la fusion, § 12) : une valeur illisible donne la disposition par défaut ; un bloc inconnu est ignoré ; un bloc manquant est inséré à sa place par défaut, juste avant le premier bloc qui le suit dans l'ordre par défaut et qui est présent, sinon à la fin.

## 5. Réinitialiser ma journée (C, iPhone)

- En bas du Journal du jour (`TodayLogSheet`), sous « Ajouter une boisson oubliée… » : « Réinitialiser ma journée » (symbole flèche circulaire), discret. Visible seulement s'il y a des prises aujourd'hui et que le journal n'est pas en lecture seule.
- Confirmation (`.alert`, qui montre toujours les deux boutons) : « Réinitialiser votre journée ? », « Les 5 boissons notées aujourd'hui seront retirées. Vous pourrez annuler juste après. » (pluriel xcstrings), un bouton destructif « Réinitialiser ma journée » et un **« Annuler » explicite**.
- La réinitialisation passe par `HydrationManager.resetDay()` : `HydrationStore.resetToday()` pose une pierre tombale par prise (synchro), et la réconciliation Santé retire les échantillons.
- Puis la plaque du journal (`DrinkDeletionUndo`) : « Journée réinitialisée · 1,2 L » (part comptée du jour) et « Annuler », 5 s (10 s avec VoiceOver), annoncée. Annuler appelle `manager.undo()`, qui rend toutes les prises (`restoredAt`, la synchro et Santé suivent).
- Le Mac garde son bouton sans confirmation.

## 6. Widget configurable (A, iPhone)

### 6.1 Réglage

- Le widget `HydroBarWidget` passe, **sur iPhone seulement**, de `StaticConfiguration` à `AppIntentConfiguration`, avec le même `kind` : les widgets déjà posés restent et prennent la configuration par défaut. Le Mac garde `StaticConfiguration`.
- « Modifier le widget » montre :
  - **Touches de l'app** (interrupteur, allumé par défaut) ;
  - éteint : **Quantité 1**, **Boisson 1**, **Quantité 2**, **Boisson 2** en petit format, jusqu'à **4** en moyen.
- Sur l'écran verrouillé, aucun champ (`Switch(.widgetFamily)` dans le résumé des paramètres).

### 6.2 Résolution des boutons (pure, testée)

Pour le rang i (0 à 1 en petit, 0 à 3 en moyen), avec la touche i de l'app si elle existe :
- interrupteur allumé : la touche i de l'app ;
- éteint : la quantité choisie, sinon celle de la touche i ; la boisson choisie, sinon celle de la touche i, sinon l'eau. Un rang sans quantité choisie ni touche de l'app n'a pas de bouton.

Les quantités proposées dépendent de l'unité : 10, 15, 20, 25, 33, 40, 50, 75 cl et 1 L (ml, cl et L), ou 4 à 32 oz (oz US et UK), plus les volumes des touches de l'app, triés, sans doublon. Une boisson inconnue du widget garde son identifiant : l'app la résout (inconnue : l'eau).

### 6.3 Affichage

- Une seule rangée de boutons, de la hauteur actuelle : la place du libellé de série du widget (§ 12) reste libre.
- Petit : l'anneau, puis 2 boutons. Moyen : la quantité, la semaine, puis 4 boutons au plus.
- Les boutons restent `AddWaterIntent` (quantité, boisson) : la file du widget transporte déjà `[t, ml, drinkID]`.
- Un ajout depuis le widget ne montre aucune plaque « Annuler » dans l'app.

## 7. Plaque « Annuler » après un ajout (D, iPhone)

- **Déclencheurs** : toucher une touche, choisir une boisson dans le menu d'appui long, relâcher « Maintenir pour ajouter ». Jamais pour le widget, une notification, Raccourcis, la synchro ni le journal.
- **Forme** : une capsule de verre dans son propre emplacement, entre le contenu défilant et la rangée des touches (elle ne recouvre ni la légende, ni la pastille du défi, ni la puce de série), « +20 cl » (« +20 cl · Café » hors eau) et le bouton « Annuler ». Elle apparaît en fondu (sans animation avec « Réduire les animations »).
- **Durée** : 5 s, 10 s avec VoiceOver (même règle que la plaque du journal, partagée : `UndoPlateTiming`). Un nouvel ajout remplace la plaque et relance la durée.
- **Annuler** supprime cette prise par `removeEvent(id:)` : le chemin normal de suppression (pierre tombale synchronisée, échantillon Santé retiré). Une prise déjà supprimée entre-temps ne fait rien.
- **Retrait** : la plaque disparaît quand une feuille, l'accueil ou le tableau de bord couvre l'écran, et à l'entrée du mode Modifier.
- **VoiceOver** : à l'apparition, l'annonce « Ajouté : +20 cl ». Le bouton « Annuler » est un bouton ordinaire.

## 8. Fichiers et cibles

- **Core (pur, testé).**
  - `QuickPresetEditing.swift` : bornes, ajout, retrait, rangées (`QuickPresetLayout`) ;
  - `TodayLayout.swift` : `TodayBlock`, `TodayLayout` (ordre, visibilité, codage tolérant), boisson du maintien ;
  - `UndoPlateTiming.swift` ;
  - `AppGroupStore.swift` (compilé seul dans les widgets) : `HydrationSnapshot.widgetPresets(limit:)`, `WidgetKeyChoice`, `WidgetKeys`.
- **Shared.** `HydrationManager.swift`, retouché au minimum : `addDrink`, `addWater` et `endHoldSession` rendent la prise ajoutée, et `beginHoldSession(drink:)` prend la boisson du geste. `HydrationManager+TodayEdit.swift` : édition des touches, boisson du maintien, texte de la plaque.
- **HydroBariOS.** `AddUndoPlate.swift`, `TodayEditPanel.swift`, `TodayLogPreview.swift` (sorti de `TodayView.swift`), `PresetKeyRows.swift`, `PresetKeyEditor.swift` ; `TodayView`, `PresetKey`, `HoldToAddButton`, `TodayLogSheet`, `DrinkSheetParts`, `HydrationSettingsForm` modifiés.
- **HydroBar (Mac).** `MainView` (rangées), `HydrationSettingsPage` (3 à 6 touches).
- **HydroBarWidget.** `WidgetKeysConfiguration.swift` (iPhone seulement) : intention de configuration, entité Quantité, fournisseur de chronologie ; `HydroBarWidget.swift` modifié.

## 9. Tests

**Core :**
- Touches : ajout (volume libre, eau), plafond de 6, plancher de 3, autres touches inchangées, rangées une ou deux, chaque touche placée une fois.
- `TodayLayout` : défaut, aller-retour du codage, lecture tolérante (bloc inconnu ignoré, bloc manquant inséré à sa place), valeur illisible, déplacements bornés, masquer et montrer, défaut codé en chaîne vide, boisson du maintien (eau par défaut, archivée ou inconnue → eau), clés hors de `SyncedSettings`.
- `UndoPlateTiming`.
- Widget : touches de l'app sans choix, champs repris un par un, boisson inconnue gardée, rangs vides sautés, ancien défaut de 3 touches inchangé, quantités selon l'unité.

**Visuel :** captures iPhone au simulateur avec `-HBToday edit|undo`, `-HBLog reset`, `-todayLayout '<json>'`, `-holdDrinkID coffee`. Le widget et le Mac vont dans la liste de recette.

**Non-régression :** tous les tests existants (623 au départ), les gardes, la compilation iOS et App Store, SwiftLint sans erreur.

## 10. Hors périmètre

- Réordonner les touches, glisser-déposer des blocs.
- Disposition du popover Mac (hors touches) ; boisson du maintien sur Mac.
- Synchroniser la disposition ou la boisson du maintien.
- Widgets d'écran verrouillé configurables, widget Mac configurable.
- Plaque « Annuler » pour les ajouts du widget, des notifications ou de Raccourcis.
- Confirmation de « Reset my day » sur le Mac.

## 11. Décisions prises à la rédaction

1. **Entrée du mode Modifier.** Bouton « Modifier Aujourd'hui » en bas de la vitre, sortie par « Terminé » à la place de la roue ou en quittant l'écran (§ 2.2). Un troisième bouton dans l'en-tête aurait décentré le titre, et l'appui long appartient au menu des boissons.
2. **Réordonner par flèches** « Monter » / « Descendre », accessibles, plutôt que par glisser-déposer.
3. **« Maintenir pour ajouter » est masquable, pas déplaçable** : il reste sous les touches, à portée du pouce.
4. **Journal masqué = trois lignes masquées** ; la ligne « Journal du jour (n) » reste (seul accès au journal et à la réinitialisation).
5. **Hors édition** : la mention de bonus (collée à la légende), l'état du jour (`DayKindChip`, `BottleView`, toujours juste avant l'aperçu du journal) et les bannières ponctuelles.
6. **Masquer les plaques de bonus** n'éteint pas l'objectif adaptatif (§ 4.1).
7. **« Rétablir la disposition par défaut »** ne touche ni aux touches ni à la boisson du maintien.
8. **Nouvelle touche** : de l'eau, au premier volume libre (§ 3.1), et son éditeur s'ouvre aussitôt. Retrait dans l'éditeur, pas de badge « − » sur l'écran.
9. **Rangées** : 4 par rangée sur iPhone, 3 dans le popover Mac, puis deux rangées équilibrées.
10. **Listes hors bornes** reçues de la synchro : affichées telles quelles, seules les éditions respectent 3 à 6.
11. **Réglages** iPhone et Mac acceptent aussi l'ajout et le retrait.
12. **Notifications** : rien à changer, les 3 premières touches seulement (déjà en place).
13. **Boisson du maintien** : choix parmi les boissons visibles ; l'anneau suit la part comptée pendant l'appui ; Mac inchangé.
14. **Plaque après un ajout** : annule par `removeEvent(id:)` (pas par `undo()`, qui viserait la dernière action de la pile, peut-être une autre), se retire quand l'écran est couvert ; même durée que la plaque du journal.
15. **Réinitialiser** : bouton seulement s'il y a des prises et pas en lecture seule ; la plaque montre la part comptée retirée ; Annuler par `undo()`, juste après le geste, comme la plaque de suppression.
16. **Widget** : un interrupteur « Touches de l'app » (allumé par défaut) plutôt que des champs toujours visibles, et chaque champ vide reprend la touche de l'app au même rang. Même `kind`, pour garder les widgets posés. Quantités proposées selon l'unité.
17. **Clés locales** `todayLayout` et `holdDrinkID` : hors `SyncedSettings`, et hors `DeviceOnlyKeys`, qui reste la liste des clés de Santé (son test de comptage ne change pas).
18. **`HydrationManager.swift`** est retouché au minimum (prise rendue par les ajouts, boisson du maintien), sous la limite de 1 400 lignes ; le reste va dans `HydrationManager+TodayEdit.swift`.
19. **Arguments de debug** : `-HBToday edit|undo`, `-HBLog reset` ; la disposition et la boisson se forcent par le domaine des arguments (`-todayLayout '<json>'`, `-holdDrinkID coffee`).

## 12. Notes de fusion (gamification)

La branche `aedhx/ios-gamification` (puis `ios-onboarding-why`) ajoute à Aujourd'hui la puce de série `StreakChip`, sous la légende de l'anneau (la plaque « Annuler » est au-dessus de la rangée des touches : le bloc « Série » ou `StreakChip` n'est pas recouvert), et au widget le libellé `WidgetStreakLabel`. Ce code n'existe pas sur cette branche ; ce sous-projet prépare seulement la fusion.

- **Bloc Série.** À la fusion, `TodayBlock` reçoit `case streak`, masquable et déplaçable, placé par défaut **juste avant la pastille du défi** : `movableDefaultOrder = [.streak, .challenge, .bonus, .log]`. La lecture tolérante (§ 4.4) l'insère juste avant `challenge` dans les dispositions déjà enregistrées, et l'ignore tant qu'elle ne le connaît pas. `TodayView.blockView` gagne `case .streak` (le `switch` exhaustif le réclame) : la puce s'affiche si le bloc est visible **et** si le réglage de la gamification qui la montre (`manager.showStreak`) est allumé. `TodayEditPanel` ajoute son nom et son symbole.
- **Hors édition.** La carte ponctuelle « Pourquoi » (`UsageReasonPrompt`, branche `ios-onboarding-why`) reste hors de l'édition, comme `PresetSuggestionBanner` : en fin de vitre, une seule invitation à la fois, comme sur sa branche.
- **Widget.** Les boutons restent sur une seule rangée de la hauteur actuelle. `WidgetStreakLabel` garde sa place : entre l'anneau et la rangée dans le petit widget, sur la ligne de la quantité dans le moyen. La rangée est un sous-élément à part (`WidgetKeyRow`) : la fusion ne touche que la zone de l'anneau et de la quantité.
- **Conflits attendus.** `TodayView.swift` (la vitre est réécrite ici en blocs ; la puce de série entre dans `blockView`), `HydroBarWidget.swift` (`iosBody` des deux tailles).
