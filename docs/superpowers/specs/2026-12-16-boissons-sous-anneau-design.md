# HydroBar : « Boissons du jour » sous l'anneau, une plaque à la fois

Date : 16 décembre 2026. Branche : `aedhx/ios-sensations` (au-dessus de `6af960d`). iPhone seulement. Option A choisie par Antoine le 16 décembre (contre des repères colorés sur l'arc, un arc segmenté ou le statu quo), puis la règle « une seule plaque à la fois », proposée et acceptée le même jour. Les choix faits à la rédaction sont listés au § 8.

## 1. L'anneau reste d'une seule couleur

L'anneau garde la teinte de l'eau, quelles que soient les boissons. Les teintes des boissons restent sur les pastilles, les icônes et les statistiques (spec Synchro et boissons § 3.1). Raisons :
- le vert est réservé à l'objectif atteint ;
- de petits segments d'arc sont illisibles (un café de 0,2 L fait 10 % de l'arc) ;
- une information ne doit pas reposer sur la seule couleur ;
- les thèmes d'anneau à venir (branche du pack Soutien, `@Environment(\.ringColors)`) entreraient en conflit avec les teintes des boissons.

## 2. La ligne « Boissons du jour »

**Quand.** Seulement les jours où au moins une prise porte une autre boisson que l'eau (même règle que la carte « Boissons » des statistiques, `DrinkBreakdown.slices`). L'eau gazeuse est une autre boisson. Un jour d'eau seule, la ligne n'existe pas et ne laisse aucun vide.

**Quoi.** Pour chaque boisson du jour : sa pastille (`DrinkBadge`, glyphe blanc sur la teinte assombrie), son nom, puis sa **part comptée**. Par exemple : « Eau 1,2 L · Café 0,3 L · Thé 0,2 L ».

**Pourquoi la part comptée** (lu dans le code) :
- La légende « 1,8 L / 2 L » affiche `manager.currentMl` : c'est `log.total(on:)`, la somme des `hydratedMl` du jour (`IntakeLog.swift`).
- `IntakeEvent.hydratedMl` le dit lui-même : « c'est elle qu'additionnent l'objectif, l'anneau, l'allure, les rappels, la série et les statistiques. Jamais `amountMl` ».
- La carte « Boissons » du tableau de bord (`DrinkBreakdownView`) montre déjà `hydratedMl`.

La ligne fait donc la somme de la légende : elle explique l'anneau. Le volume bu reste dans le journal (« +0,38 L · compte 0,3 L », `logAmountText`), que la ligne ouvre. La voix le précise (§ 2, VoiceOver). Arrondi : chaque part est arrondie par l'unité. Leur somme affichée peut donc différer de la légende d'un pas d'arrondi. C'est accepté (le tableau de bord fait de même).

**Ordre et plafond.**
- L'eau d'abord, si elle a été bue, quelle que soit sa part.
- Les autres boissons ensuite, de la plus grande part comptée à la plus petite. À égalité, par identifiant (ordre stable).
- **4 segments au plus.** Jusqu'à 4 boissons, toutes sont montrées. Au-delà, les 3 premières puis « Autres », qui fait la somme du reste.
- Jamais d'« Autres » pour une seule boisson : on montrerait son nom à la place.
- Le libellé « Autres » reprend la clé `Others` de la ligne de partage du mois. Son pictogramme est des points de suspension sur un disque neutre.

**Logique (Core, pure).** `TodayDrinks.parts(of:)` (nouveau, `HydroBarCore/TodayDrinks.swift`) prend les prises du jour et rend les parts ordonnées. La somme des parts est égale à `totalHydratedMl` des prises : prise reprise de la v1 (« Plus tôt ») et boisson inconnue (version plus récente) comprises.

**Apparence.** C'est une capsule de verre, comme la pastille du défi juste dessous : `Brand.glassControl`, liseré `Brand.keyRim`, chevron à droite, centrée sous la légende. Les segments sont séparés par le point de 3 pt de la légende. Le texte est en 14 pt (`relativeTo: .footnote`), chiffres tabulaires. Les quantités sont en blanc, les noms en gris secondaire. Aucune teinte d'anneau n'est utilisée.

**Dynamic Type.** `ViewThatFits` essaie, dans l'ordre :
1. la ligne avec les noms ;
2. la ligne avec pastilles et quantités seulement (les noms restent pour VoiceOver) ;
3. les mêmes segments **à la ligne** (`ChipFlowLayout`), aux tailles d'accessibilité.

Rien n'est tronqué. La surface est un rectangle aux coins de 22 pt : c'est une capsule sur une ligne, et elle reste propre sur deux.

**Toucher.** Toute la capsule est un bouton (`PressableStyle`, au moins 44 pt de haut) qui ouvre la feuille « Journal du jour » (`TodayLogSheet`), comme « Journal du jour (n) ».

**VoiceOver.** Un seul élément, de type bouton :
- libellé « Boissons du jour » ;
- valeur « Eau 1,2 L, Café 0,3 L, Thé 0,2 L » (noms toujours lus, « Autres » compris) ;
- indice « Part comptée pour l'objectif. Ouvre le journal du jour. »

Les pastilles sont masquées pour VoiceOver. L'information ne tient jamais à la seule couleur : il y a le glyphe de la pastille, le nom à l'écran (ou lu) et la quantité.

**Mouvement.** La ligne n'a pas d'animation propre. Quand elle apparaît après un ajout sur Aujourd'hui, elle suit la courbe de la plaque « Annuler » déjà posée sur la vitre (`plateCurve`) : fondu, et les blocs du dessous glissent. Avec « Réduire les animations », tout est instantané. Les quantités changent en `numericText`, dans la même transaction.

**Pendant « Maintenir pour ajouter ».** La ligne suit le journal. La légende, elle, compte aussi le maintien en cours. Elles se rejoignent au relâcher. La vue reçoit des valeurs, pas le manager (`Equatable`, `.equatable()`) : elle ne se redessine pas 20 fois par seconde.

## 3. Un bloc du mode Modifier

La ligne devient le bloc **« Boissons du jour »** (`TodayBlock.drinks`) de `TodayLayout`. On peut la masquer et la déplacer comme le défi, les plaques de bonus et l'aperçu du journal. L'anneau reste en haut, les touches en bas.
- **Place par défaut** : en tête des blocs, juste sous la légende (et sous la mention « dont +40 cl aujourd'hui »), avant la pastille du défi : la ligne prolonge la légende. L'ordre par défaut devient `drinks, challenge, bonus, log`.
- **Dispositions déjà enregistrées.** La lecture tolérante existante (`TodayLayout.normalized`) insère le bloc manquant juste avant le premier bloc qui le suit dans l'ordre par défaut. Une disposition standard le reçoit donc en tête. Rien ne se perd.
- **Mode Modifier.** La ligne « Boissons du jour » (symbole `cup.and.saucer.fill`) apparaît d'elle-même dans le panneau. Une seconde note sous la liste dit : « Les boissons du jour n'apparaissent que les jours où vous buvez autre chose que de l'eau. » Sans cette note, on pourrait croire l'interrupteur cassé un jour d'eau seule.
- **Extensible.** Le bloc « Série » de la branche gamification s'ajoutera de la même façon, sans migration. Sa place prévue est « juste avant la pastille du défi », soit entre `drinks` et `challenge`. Un stockage qui contient `streak` est déjà ignoré proprement (test existant).

## 4. Une seule plaque à la fois

**Inventaire** (ce qui s'affiche entre l'anneau et les touches) :

| Élément | Nature | Décision |
|---|---|---|
| `GoalBonusPlate` (chaleur, sport, « Ajouter ») | ponctuel, lié à l'heure, bloc `bonus` | arbitré |
| `PresetSuggestionBanner` (« En faire un preset ? ») | ponctuel, sans échéance, en fin de vitre | arbitré |
| `AddUndoPlate` (« +20 cl · Annuler ») | retour d'un geste, 5 s (10 s avec VoiceOver) | emplacement propre, hors arbitrage |
| `ChallengeCard` (défi, ou « Choisir un défi ») | bloc durable (7 jours, ou suggestion demandée dans Réglages) | pas une plaque |
| `GoalBonusMention` (« dont +40 cl · Retirer ») | état du jour | pas une plaque |
| `ReadOnlyNotice` | état, au-dessus des touches | pas une plaque |
| `NotificationPlate` | **absente d'Aujourd'hui** : elle sert au bandeau « Annuler » du journal et à l'aperçu de l'accueil | — |
| Demande d'autorisation des notifications | n'existe pas sur Aujourd'hui | — |
| Rappel du « pourquoi » (`UsageReasonPrompt`) | branche `aedhx/ios-onboarding-why`, pas encore fusionnée | note de fusion |

**Règle.** Au plus une plaque ponctuelle est visible. Les autres attendent leur tour : leurs sources ne changent pas (proposition de `GoalBonusCenter`, `manager.presetSuggestion`). Dès que la plaque montrée est acceptée, refusée ou périmée, la suivante prend sa place.

**Priorité** (de la plus forte à la plus faible) :
1. « Annuler » : hors arbitrage, dans son propre emplacement au-dessus des touches. C'est la conséquence immédiate du geste de l'utilisateur et elle dure quelques secondes. L'arbitrer cacherait une plaque de bonus à chaque prise, puis la ferait revenir : un clignotement. Elle ne prend pas de place dans la zone qui défile.
2. **Objectif adaptatif** (chaleur, sport). Liée à l'heure, elle s'éteint deux heures avant la fin des heures actives : si elle attend, elle peut se perdre.
3. *(réservé)* Une demande de notifications, si elle apparaît un jour.
4. *(note de fusion)* Le rappel du « pourquoi » : une seule fois, sans échéance.
5. **Touche suggérée.** Elle peut attendre des jours sans rien perdre.

**Note de sécurité** (amendé le 22 décembre 2026, spec Cartes en feutrine § 2.5) : « Doucement » et « Objectif largement dépassé » restent dans leur emplacement au-dessus des touches, mais tant que l'une d'elles est à l'écran, plaques ponctuelles et astuces attendent. Elles reviennent, par priorité, quand la note est fermée. « Annuler » n'est pas concernée. Aux tailles de texte d'accessibilité, la note passe en haut de la partie qui défile. Pendant « Maintenir pour ajouter », elle attend le relâchement.

**Stabilité.** Une plaque à l'écran ne cède jamais sa place à une plus prioritaire tant qu'elle attend encore : rien ne saute sous le doigt. La priorité est réappliquée au retour sur l'écran (app au premier plan, feuille refermée, retour du tableau de bord). Ainsi la plaque de bonus ne reste jamais bloquée derrière une suggestion ignorée.

**Bloc masqué.** Si le bloc « Plaques de bonus » est masqué, la proposition de bonus n'est pas candidate. Elle ne retient donc pas la suggestion.

**Places.** Elles ne changent pas : la plaque de bonus à la place de son bloc, la suggestion en fin de vitre, au-dessus de « Modifier Aujourd'hui ».

**Logique (Core, pure).** `TodayPlate` (un cas par plaque, l'ordre des cas est la priorité) et `TodayPlates.shown(current:candidates:awaitingFresh:safetyNoteShown:)` (nouveau, `HydroBarCore/TodayPlates.swift`). `TodayView` calcule les candidates, garde la plaque montrée en état et la met à jour à chaque changement des candidates (la courbe `plateCurve`, rien avec « Réduire les animations »), puis de zéro au retour sur l'écran.

## 5. Debug

`-HBSuggestion on` (nouveau, Debug seulement) force la suggestion « 33 cl d'eau », à la place de la dernière touche, tant qu'elle n'est pas refusée. Avec `-HBBonus heat` (existant), les deux plaques sont candidates : on voit la première, puis la seconde après « Non merci ». Cela vaut au simulateur comme sur l'iPhone (`devicectl … -- -HBBonus heat -HBSuggestion on`). `-HBDrinks demo` donne un jour à quatre boissons (eau, eau gazeuse, jus, thé).

## 6. Tests

**Core (Swift Testing) :**
- `TodayDrinks` : rien pour un jour d'eau seule ou vide ; l'eau d'abord puis les parts comptées décroissantes ; égalités par identifiant ; 4 boissons montrées, 5 → 3 + « Autres » ; somme égale à `totalHydratedMl` (prise « Plus tôt » et boisson inconnue comprises). 4 tests.
- `TodayPlates` : l'ordre des cas est la priorité ; la première candidate l'emporte ; la plaque à l'écran garde sa place ; la suivante prend le relais. 4 tests.
- `TodayLayout` : bloc `drinks` en tête par défaut, ajouté aux dispositions enregistrées ; tests existants mis à jour. 1 test de plus.

**Visuel (simulateur iPhone 18 Pro, en français) :** Aujourd'hui avec `-HBDrinks demo` aux tailles normale, xxLarge et accessibility-medium ; le mode Modifier ; le bloc masqué ; `-HBBonus heat -HBSuggestion on` (une seule plaque), puis sans `-HBBonus` (la suggestion) et bloc de bonus masqué (la suggestion). VoiceOver, le toucher et le relais après « Non merci » sont dans la recette (`docs/TESTFLIGHT_IOS.md` § 12).

**Non-régression.** 703 tests au départ, **712** à l'arrivée. Gardes du Core, compilation iOS et App Store Mac, SwiftLint sans erreur ni nouvel avertissement. `HydrationManager.swift` n'est pas touché.

## 7. Hors périmètre

- Mac (popover, fenêtres) et widget : inchangés. Le popover n'a pas de plaque de bonus, donc rien à arbitrer.
- Couleurs de l'anneau par boisson (option rejetée) et thèmes d'anneau (pack Soutien).
- Nouvelle apparence de `PresetSuggestionBanner` : elle garde son style natif (`Theme.presetFill`, petits boutons), qui détonne sur la vitre (voir § 8, point 10).
- Ligne « Boissons du jour » dans le détail d'un jour passé.
- Volume bu (au lieu de compté) dans la ligne.

## 8. Décisions prises à la rédaction

1. **Part comptée**, pas volume bu : la ligne fait la somme de la légende de l'anneau et de la carte « Boissons » (§ 2). Le volume bu reste dans le journal.
2. **Apparition** dès qu'une prise porte une autre boisson que l'eau ; l'eau gazeuse compte comme une autre boisson.
3. **Plafond de 4 segments**, « Autres » seulement pour 2 boissons ou plus, avec la clé `Others` existante.
4. **Repli de mise en page** : noms, puis pastilles seules, puis à la ligne. Les noms sont toujours lus par VoiceOver.
5. **Bloc du mode Modifier**, en tête par défaut, masquable et déplaçable, avec une note sur l'apparition conditionnelle.
6. **Style de la pastille du défi**, coins de 22 pt plutôt qu'une capsule, pour la mise à la ligne.
7. **Plaques** : arbitrage pur dans le Core, priorité bonus > suggestion, stabilité tant que l'écran reste visible, priorité réappliquée au retour. Bloc de bonus masqué = pas candidat. Places inchangées.
8. **« Annuler »** reste hors arbitrage, dans son emplacement.
9. **Debug** : `-HBSuggestion on`, plutôt que de dépendre du journal de démonstration et des refus déjà enregistrés au simulateur.
10. **Non traité** : le style Mac de la bannière de suggestion sur iPhone. À décider en recette, la reprendre dans l'identité du site (vitre `plate`, pastilles comme `GoalBonusPlate`).
